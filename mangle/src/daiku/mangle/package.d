/**
 * Name mangling for the generated SystemVerilog code.
 *
 * Names in a design are not necessarily valid identifiers in SystemVerilog. They can refer
 * to fields and array elements, such as `rx.valid` or `line[0]`, or can be identical to a
 * keyword. The function `mangle` converts such names to valid identifiers, and `demangle`
 * restores the original name. Different names are always converted to different
 * identifiers.
 *
 * Names which are already valid are not modified. All other names are encoded as the prefix
 * `Dk`, followed by one or more parts. The first letter specifies the kind of a part:
 *
 * $(TABLE
 *     $(TR $(TH Encoding) $(TH Description) $(TH Example))
 *     $(TR $(TD `M` $(I length) $(I type)) $(TD D type of a component, encoded using `mangleof`)
 *         $(TD `DkM10C3app4Uart`))
 *     $(TR $(TD `N` $(I length) $(I identifier)) $(TD variable or field) $(TD `DkN2rxN5valid`))
 *     $(TR $(TD `I` $(I number)) $(TD array index) $(TD `DkN4lineI0`))
 *     $(TR $(TD `P` $(I length) $(I identifier)) $(TD object which was added by a pass)
 *         $(TD `DkN5countP4tmr0`))
 * )
 *
 * Note:
 * The encoding of existing parts is stable. Future versions may introduce additional
 * letters. Names which contain unknown letters are not modified by `demangle`.
 */
module daiku.mangle;

import std.ascii : isAlpha, isAlphaNum, isDigit;
import std.conv : text, to;

public import daiku.mangle.keywords;

/**
 * Prefix of all mangled names. It can not conflict with mangled D symbols, which use the
 * prefix `_D`.
 */
enum manglePrefix = "Dk";

/**
 * Specifies the kind of a `Part`. The value is the letter which is used in the mangled
 * name.
 */
enum PartKind : char
{
    /// D type of a component
    type = 'M',
    /// Variable or field
    name = 'N',
    /// Array index
    index = 'I',
    /// Object which was added by a pass
    pass = 'P',
}

/// One part of a mangled name.
struct Part
{
    PartKind kind; ///

    /// Valid for all kinds except `PartKind.index`.
    string text;

    /// Only valid for `PartKind.index`.
    ulong index;

    ///
    this(PartKind kind, string text)
    {
        this.kind = kind;
        this.text = text;
    }

    ///
    this(ulong index)
    {
        kind = PartKind.index;
        this.index = index;
    }
}

/// Thrown if a string is not a valid name.
final class MangleException : Exception
{
    package this(string message, string file = __FILE__, size_t line = __LINE__)
    {
        super(message, file, line);
    }
}

/**
 * Convert a name to a valid SystemVerilog identifier.
 *
 * Params:
 *     name = an identifier, optionally followed by fields (`.valid`), array indices (`[0]`)
 *         and objects which were added by a pass (`$tmr0`)
 *
 * Returns:
 * The unmodified name if it is a valid identifier, or the mangled name otherwise.
 *
 * Throws:
 * `MangleException` if `name` is not valid.
 */
string mangle(string name)
{
    return isPlain(name) ? name : mangle(parsePath(name));
}

/// Encode a list of parts. In contrast to the other overload, the result is always mangled.
string mangle(const Part[] parts)
{
    string result = manglePrefix;
    foreach (part; parts)
    {
        result ~= part.kind;
        if (part.kind == PartKind.index)
        {
            result ~= text(part.index);
        }
        else
        {
            result ~= text(part.text.length, part.text);
        }
    }
    return result;
}

/**
 * Split a name into its parts.
 *
 * Params:
 *     name = the name in the format which is supported by `mangle`
 *
 * Throws:
 * `MangleException` if `name` is not valid.
 */
Part[] parsePath(string name)
{
    Part[] result;
    size_t position = 0;

    void fail()
    {
        throw new MangleException(text("\"", name, "\" is not a name"));
    }

    string takeIdentifier()
    {
        const start = position;
        while (position < name.length && isIdentifierPart(name[position]))
        {
            position++;
        }
        if (!isIdentifier(name[start .. position]))
        {
            fail();
        }
        return name[start .. position];
    }

    result ~= Part(PartKind.name, takeIdentifier());
    while (position < name.length)
    {
        switch (name[position++])
        {
            case '.':
                result ~= Part(PartKind.name, takeIdentifier());
                break;
            case '$':
                result ~= Part(PartKind.pass, takeIdentifier());
                break;
            case '[':
                ulong index;
                if (!takeNumber(name, position, index) || position == name.length
                    || name[position] != ']')
                {
                    fail();
                }
                position++;
                result ~= Part(index);
                break;
            default:
                fail();
        }
    }
    return result;
}

/// Returns true if a name does not have to be mangled.
private bool isPlain(const(char)[] name)
{
    import std.algorithm : startsWith;

    // Names starting with an underscore are generated by CIRCT, for example `_GEN`.
    return isIdentifier(name) && name[0] != '_' && !name.startsWith(manglePrefix)
        && !isKeyword(name);
}

/**
 * All non-ASCII characters are accepted and never modified. This matches the behavior of D.
 * Not all tools support such identifiers.
 */
private bool isIdentifierPart(char character)
{
    return isAlphaNum(character) || character == '_' || character >= 0x80;
}

private bool isIdentifier(const(char)[] name)
{
    if (name.length == 0 || isDigit(name[0]))
    {
        return false;
    }
    foreach (character; name)
    {
        if (!isIdentifierPart(character))
        {
            return false;
        }
    }
    return true;
}

/// Parse a number without leading zeros and advance `position`.
private bool takeNumber(const(char)[] source, ref size_t position, out ulong number)
{
    const start = position;
    while (position < source.length && isDigit(source[position]))
    {
        position++;
    }
    const digits = source[start .. position];

    // Numbers with up to 18 digits always fit into an ulong.
    if (digits.length == 0 || digits.length > 18 || (digits[0] == '0' && digits.length > 1))
    {
        return false;
    }
    number = digits.to!ulong;
    return true;
}

/**
 * Parse the mangled name at the beginning of `source`. Returns null if there is no valid
 * name.
 */
private Part[] parseMangled(const(char)[] source, out size_t length)
{
    import std.algorithm : startsWith;

    if (!source.startsWith(manglePrefix))
    {
        return null;
    }
    Part[] result;
    size_t position = manglePrefix.length;

    // Tools may append a suffix, which starts with an underscore.
    while (position < source.length && isAlphaNum(source[position]))
    {
        const letter = source[position++];
        ulong number;
        if (!takeNumber(source, position, number))
        {
            return null;
        }
        switch (letter)
        {
            case PartKind.index:
                result ~= Part(number);
                break;
            case PartKind.type:
            case PartKind.name:
            case PartKind.pass:
                if (number > source.length - position
                    || !isIdentifier(source[position .. position + number]))
                {
                    return null;
                }
                result ~= Part(cast(PartKind) letter,
                    source[position .. position + number].idup());
                position += number;
                break;
            default:
                return null;
        }
    }
    length = position;
    return result;
}

/**
 * Returns the original name for a mangled name. If `name` is not a valid mangled name, it
 * is returned without modification.
 */
string demangle(string name)
{
    size_t length;
    const parts = parseMangled(name, length);
    return parts.length == 0 || length != name.length ? name : toPath(parts);
}

/// Convert parts to the format which is supported by `mangle`.
private string toPath(const Part[] parts)
{
    static import core.demangle;

    string result;
    foreach (index, part; parts)
    {
        final switch (part.kind)
        {
            case PartKind.type:
                // Returns the mangled type if it is not supported by this version of
                // druntime.
                result ~= core.demangle.demangleType(part.text);
                break;
            case PartKind.name:
                result ~= index == 0 ? part.text : "." ~ part.text;
                break;
            case PartKind.index:
                result ~= text("[", part.index, "]");
                break;
            case PartKind.pass:
                result ~= "$" ~ part.text;
                break;
        }
    }
    return result;
}

/**
 * Demangle all names in a text, for example in the log file of a simulator.
 *
 * Mangled D symbols are supported as well. Names are also detected if a tool added a prefix
 * or a suffix which is separated by an underscore.
 *
 * Params:
 *     source = the text to process
 *
 * Returns:
 * A copy of the text which contains the original names.
 */
string demangleText(const(char)[] source)
{
    import std.algorithm : startsWith;

    static import core.demangle;

    string result;
    size_t position = 0;
    while (position < source.length)
    {
        const rest = source[position .. $];
        const isStart = position == 0 || !isIdentifierPart(source[position - 1])
            || source[position - 1] == '_';
        if (isStart && rest.startsWith(manglePrefix))
        {
            size_t length;
            const parts = parseMangled(rest, length);
            if (parts.length != 0)
            {
                result ~= toPath(parts);
                position += length;
                continue;
            }
        }
        if (isStart && rest.startsWith("_D") && !rest.startsWith("_" ~ manglePrefix))
        {
            size_t length = 0;
            while (length < rest.length && isIdentifierPart(rest[length]))
            {
                length++;
            }
            result ~= core.demangle.demangle(rest[0 .. length]);
            position += length;
            continue;
        }
        result ~= source[position];
        position++;
    }
    return result;
}

///
unittest
{
    assert(mangle("count") == "count");
    assert(mangle("line_0") == "line_0");
    assert(mangle("line[0]") == "DkN4lineI0");
    assert(mangle("grid[2][13]") == "DkN4gridI2I13");
    assert(mangle("lanes[0].valid") == "DkN5lanesI0N5valid");
    assert(mangle("count$tmr0") == "DkN5countP4tmr0");
    assert(mangle("reg") == "DkN3reg");
    assert(mangle("_GEN") == "DkN4_GEN");
    assert(mangle("Dkfoo") == "DkN5Dkfoo");

    assert(demangle("DkN4lineI0") == "line[0]");
    assert(demangle("line_0") == "line_0");
    assert(demangleText("uart/DkN5lanesI0/count_reg[3]") == "uart/lanes[0]/count_reg[3]");
}

// Components are identified by their D type.
unittest
{
    static class Local(int parameter)
    {
    }

    enum type = (Local!(-1)).mangleof;
    const name = mangle([Part(PartKind.type, type)]);
    assert(name == text("DkM", type.length, type));
    import std.algorithm : canFind;
    assert(demangle(name).canFind("Local!(-1)"), demangle(name));

    assert(demangle("DkM23C3app__T7CounterVki8ZQn") == "app.Counter!(8u).Counter");

    // Invalid or unknown D types
    assert(demangle("DkM5~3app") == "DkM5~3app");
    assert(demangle("DkM5L3app") == "L3app");
}

// Invalid names are rejected.
unittest
{
    import std.exception : assertThrown;

    foreach (bad; ["", "a b", "8bit", ".a", "a.", "a..b", "a[", "a[]", "a[0", "a[x]", "a[01]",
        "a]", "a$", "$a", "a-b", "Counter!8", "a[9999999999999999999]"])
    {
        assertThrown!MangleException(mangle(bad), bad);
    }
    assert(mangle("größe") == "größe");
}

// Strings which are not valid mangled names are not modified.
unittest
{
    foreach (other; ["", "Dk", "DkN", "DkN3", "DkN3re", "DkN03reg", "DkX3reg", "DkN3regX4more",
        "DkI", "DkN3regs", "DkN0", "DkN99999999999999999999a", "DkN2a.", "DkN18446744073709551615a",
        "Dk_N3reg", "_D", "_Dfoo", "aDkN3reg", "DkN18_D", "Dkfoo"])
    {
        assert(demangle(other) == other, other);
        assert(demangleText(other) == other, other);
    }
}

// Tools can add prefixes and suffixes.
unittest
{
    assert(demangleText("DkN2rxN5valid_reg[3]/D") == "rx.valid_reg[3]/D");
    assert(demangleText("_DkN5lanesI0_q") == "_lanes[0]_q");
    assert(demangleText("DkN4lineI0,DkN4lineI1\n") == "line[0],line[1]\n");
    assert(demangleText("VDkN3reg") == "VDkN3reg");
    assert(demangleText("at _D3app4Uart5counti!") == "at int app.Uart.count!");
}

// Mangled names are valid identifiers, are unique and can be converted back to the original
// name.
unittest
{
    import std.random : Mt19937, uniform;

    auto random = Mt19937(1);

    string randomIdentifier()
    {
        // Use only characters which are part of the grammar.
        static immutable characters = "DkNIPMC_a0149";
        string result;
        do
        {
            result = null;
            foreach (_; 0 .. uniform(1, 7, random))
            {
                result ~= characters[uniform(0, $, random)];
            }
        }
        while (!isIdentifier(result));
        return uniform(0, 10, random) == 0 ? keywords[uniform(0, $, random)] : result;
    }

    // Only used for lookup.
    string[string] sources;
    foreach (_; 0 .. 50_000)
    {
        string name = randomIdentifier();
        foreach (_2; 0 .. uniform(0, 4, random))
        {
            final switch (uniform(0, 3, random))
            {
                case 0:
                    name ~= "." ~ randomIdentifier();
                    break;
                case 1:
                    name ~= text("[", uniform(0, 200, random), "]");
                    break;
                case 2:
                    name ~= "$" ~ randomIdentifier();
                    break;
            }
        }
        const mangled = mangle(name);
        assert(isIdentifier(mangled) && mangled[0] != '_' && !isKeyword(mangled), mangled);
        assert(demangle(mangled) == name, name ~ " " ~ mangled);
        assert(sources.require(mangled, name) == name, mangled);
        assert(demangleText(mangled ~ "_reg[1]") == name ~ "_reg[1]"
            || mangled == name, mangled);
    }
}

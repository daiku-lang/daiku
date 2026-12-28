/**
 * Hardware types.
 *
 * The types in this module represent signals in a circuit. `UInt` and `Int` are numbers,
 * `Bits` is a vector of bits without a numeric meaning and `Bool` is a truth value. The
 * width is a part of the type, so the compiler detects if values of different widths are
 * mixed.
 *
 * Constants are converted automatically if they are used to initialize or assign a value,
 * or as an operand. An error is reported if the constant can not be represented.
 *
 * Note:
 * Members whose names start with `opHardware` are used by the Daiku compiler. They implement
 * operators which can not be overloaded in D, such as comparisons. Other types can also provide
 * them. For example, a struct with the function `opHardwareConstant` can be initialized with a
 * constant. If it also has the function `opHardwareConstantCheck`, constants are verified at
 * compile time.
 */
module daiku.core.types;

import std.conv : text;
import std.traits : isIntegral, Unqual;

import daiku.core.attribute;
import daiku.core.operators;
import daiku.core.value;
import daiku.ir;

/// Unsigned number which is `N` bits wide.
@hardware
struct UInt(uint N)
{
    mixin HardwareValue!(Scalar.unsigned(N));
    mixin Operators!true;

    /// The smallest value.
    static UInt min()
    {
        return UInt(0);
    }

    /// The largest value.
    static UInt max()
    {
        return fromNode(maximum(hardwareType));
    }
}

/// Signed number in two's complement which is `N` bits wide.
@hardware
struct Int(uint N)
{
    mixin HardwareValue!(Scalar.signed(N));
    mixin Operators!true;

    /// The smallest value.
    static Int min()
    {
        return fromNode(minimum(hardwareType));
    }

    /// The largest value.
    static Int max()
    {
        return fromNode(maximum(hardwareType));
    }

    /**
     * Returns the negated value.
     *
     * The result is one bit wider, as the negated minimum could not be represented
     * otherwise. For example, the range of `Int!8` is from -128 to 127.
     */
    Int!(N + 1) opUnary(string op : "-")(string file = __FILE__, size_t line = __LINE__) const
    {
        const location = locationOf(file, line);
        alias Result = Int!(N + 1);
        return Result.fromNode(widened(Operation.sub, Result.hardwareType,
            literalNode(hardwareType, 0, location), read(location), location));
    }
}

/// Vector which consists of `N` bits.
@hardware
struct Bits(uint N)
{
    mixin HardwareValue!(Scalar.bits(N));
    mixin Operators!false;
}

/// Truth value.
@hardware
struct Bool
{
    mixin HardwareValue!(Scalar.boolean);

    /// Called by the compiler to convert `true` and `false`.
    static Bool opHardwareConstant(bool value, string file = __FILE__, size_t line = __LINE__)
    {
        return Bool(value, file, line);
    }

    /// Called by the compiler for `!value`.
    Bool opHardwareUnary(string op : "!")(string file = __FILE__, size_t line = __LINE__) const
    {
        return negate(this, locationOf(file, line));
    }
}

/**
 * A pattern which can be compared to a vector, see `bits`.
 *
 * Params:
 *     digits = the digits of the pattern, starting with the highest bit
 */
struct Pattern(string digits)
{
    /// The number of bits.
    enum uint width = digits.length;

    // One for all bits which are compared.
    package enum long mask = numberOf!(digit => digit != '-');

    // The expected value of these bits.
    package enum long value = numberOf!(digit => digit == '1');

    private template numberOf(alias isOne)
    {
        enum long numberOf = {
            long result = 0;
            foreach (digit; digits)
            {
                result = result << 1 | isOne(digit);
            }
            return result;
        }();
    }
}

/**
 * Binary constants and patterns.
 *
 * The number of digits determines the width. The character `_` is ignored. If there is a `-`, the
 * result is a `Pattern`, which can only be used in a comparison or as the label of a `case`. It
 * matches if all other bits are equal. Without a `-`, the result is a value of type `Bits`.
 */
template bits(string pattern)
{
    private enum string digits = {
        string result;
        foreach (digit; pattern)
        {
            assert(digit == '0' || digit == '1' || digit == '-' || digit == '_',
                "a pattern can only contain `0`, `1`, `-` and `_`");
            if (digit != '_')
            {
                result ~= digit;
            }
        }
        return result;
    }();
    static assert(digits.length != 0, "a pattern needs at least one digit");
    static assert(digits.length < 64, "patterns with more than 63 digits are not supported");

    static if (hasWildcard(digits))
    {
        enum bits = Pattern!digits();
    }
    else
    {
        enum bits = Bits!(digits.length)(Pattern!(digits).value);
    }
}

private bool hasWildcard(string digits)
{
    foreach (digit; digits)
    {
        if (digit == '-')
        {
            return true;
        }
    }
    return false;
}

///
unittest
{
    import daiku;

    static assert(is(typeof(bits!"0000_0011") == Bits!8));
    static assert(bits!("1--").width == 3);
    static assert(!__traits(compiles, { Bits!3 value = bits!"1--"; }));
}

/// Clock signal. See `daiku.core.component.Clk`, which also contains a reset signal.
@hardware
struct ClockSignal
{
    mixin HardwareValue!(Scalar.clock);
}

///
unittest
{
    import daiku;

    // Different types and widths can not be mixed.
    static assert(!__traits(compiles, UInt!(8).init + Int!(8).init));
    static assert(!__traits(compiles, UInt!(8).init + UInt!(4).init));

    // The result of an addition is one bit wider.
    static assert(is(typeof(UInt!(8).init + UInt!(8).init) == UInt!9));
    static assert(is(typeof(UInt!(8).init + 1) == UInt!9));

    // The left operand provides the upper bits.
    static assert(is(typeof(Bits!(3).init ~ UInt!(5).init) == Bits!8));
}

/// True if `T` is one of the types in this module.
enum isHardware(T) = is(typeof(T.hardwareType) : const Scalar);

///
unittest
{
    import daiku;

    static assert(isHardware!(UInt!8) && isHardware!Bool);
    static assert(!isHardware!int);
}

/// True if `T` is `UInt` or `Int`.
enum isNumber(T) = is(T == UInt!N, uint N) || is(T == Int!N, uint N);

/// True if `T` is `UInt`, `Int` or `Bits`.
enum isVector(T) = isNumber!T || is(T == Bits!N, uint N);

/// The same kind of vector as `T`, but with the given width.
template Resized(T, uint width)
    if (isVector!T)
{
    static if (is(T == UInt!N, uint N))
    {
        alias Resized = UInt!width;
    }
    else static if (is(T == Int!N, uint N))
    {
        alias Resized = Int!width;
    }
    else
    {
        alias Resized = Bits!width;
    }
}

///
unittest
{
    import daiku;

    // A type which can represent the sum of `count` numbers.
    template Sum(T, uint count)
        if (isNumber!T)
    {
        alias Sum = Resized!(T, T.width + bitsFor(count - 1));
    }

    static assert(is(Sum!(UInt!8, 4) == UInt!10));
    static assert(is(Sum!(Int!8, 16) == Int!12));
    static assert(!__traits(compiles, Sum!(Bits!8, 4)));
}

/// True if `T` is a hardware type, or a struct or static array which only contains such types.
template isHardwareData(T)
{
    import std.meta : allSatisfy;
    import std.traits : Fields;

    static if (isHardware!T)
    {
        enum isHardwareData = true;
    }
    else static if (is(T : E[size], E, size_t size))
    {
        enum isHardwareData = size != 0 && isHardwareData!E;
    }
    else static if (is(T == struct))
    {
        enum isHardwareData = Fields!(T).length != 0 && allSatisfy!(.isHardwareData, Fields!T);
    }
    else
    {
        enum isHardwareData = false;
    }
}

///
unittest
{
    import daiku;

    static struct Request
    {
        UInt!32 address;
        Bool[4] mask;
    }

    static struct Mixed
    {
        UInt!32 address;
        int count;
    }

    static assert(isHardwareData!Request);
    static assert(!isHardwareData!Mixed);
}

/// True if a value of type `T` can be converted to the hardware type `Target`.
package template isLiteralFor(Target, T)
{
    static if (is(Target == Bool))
    {
        enum isLiteralFor = is(immutable T == immutable bool);
    }
    else
    {
        enum isLiteralFor = !is(Target == ClockSignal) && isIntegral!T;
    }
}

/// True if a value of type `T` can be used where the hardware type `Target` is expected.
package enum isOperandFor(Target, T) = is(immutable T == immutable Target)
    || isLiteralFor!(Target, T);

/// Functionality which is common to all hardware types.
private mixin template HardwareValue(Scalar type)
{
    static assert(type.width != 0, "a hardware value needs at least one bit");

    /// The number of bits.
    enum uint width = type.width;

    package(daiku) enum Scalar hardwareType = type;
    package Handle handle;

    // In a const function, `typeof(this)` is also const.
    private alias Self = typeof(this);

    /// Construct a constant.
    this(T)(T literal, string file = __FILE__, size_t line = __LINE__)
        if (isLiteralFor!(typeof(this), T))
    {
        handle.setLiteral(hardwareType, literal, locationOf(file, line));
    }

    // A generated copy constructor would hide the constructor above.
    this(ref return scope inout typeof(this) other) inout
    {
        handle = other.handle;
    }

    package(daiku) static typeof(this) fromNode(Value node)
    {
        typeof(this) result;
        result.handle.setNode(node);
        return result;
    }

    package(daiku) Value read(SourceLocation location) const
    {
        return handle.read(hardwareType, location);
    }

    /**
     * Assign a value.
     *
     * If this value is a register or a port, the assignment is part of the circuit.
     * Otherwise, it only affects this variable.
     */
    void opAssign(const typeof(this) value, string file = __FILE__, size_t line = __LINE__)
    {
        const location = locationOf(file, line);
        handle.assign(hardwareType, value.read(location), location);
    }

    /// ditto
    void opAssign(T)(T literal, string file = __FILE__, size_t line = __LINE__)
        if (isLiteralFor!(typeof(this), T))
    {
        opAssign(typeof(this)(literal, file, line), file, line);
    }

    /// Called by the compiler for comparisons, such as `this < right`, and for `&&` and `||`.
    Bool opHardwareBinary(string op, T)(T right, string file = __FILE__,
        size_t line = __LINE__) const
    {
        static if (op == "&&" || op == "||")
        {
            return logical!op(this, right, file, line);
        }
        else
        {
            return compare!op(this, right, file, line);
        }
    }

    /// Called by the compiler for the same operators if `left` does not support them.
    Bool opHardwareBinaryRight(string op, T)(T left, string file = __FILE__,
        size_t line = __LINE__) const
    {
        static if (op == "&&" || op == "||")
        {
            return logical!op(left, this, file, line);
        }
        else
        {
            return compare!op(left, this, file, line);
        }
    }

    // An unmodified D compiler would compare the handles without these functions.
    bool opEquals(T)(auto ref T other) const
    {
        static assert(false, "hardware values can only be compared by the Daiku compiler");
    }

    int opCmp(T)(auto ref T other) const
    {
        static assert(false, "hardware values can only be compared by the Daiku compiler");
    }
}

/// Conversion of constants and operators of all vectors. Only numbers can be added and subtracted.
private mixin template Operators(bool isNumber)
{
    /// Called by the compiler to convert a constant.
    static typeof(this) opHardwareConstant(long value, string file = __FILE__,
        size_t line = __LINE__)
    {
        return typeof(this)(value, file, line);
    }

    /**
     * Evaluated by the compiler to verify a constant at compile time.
     *
     * Returns:
     * An error message if the constant can not be represented, and null otherwise.
     */
    static string opHardwareConstantCheck(long value)
    {
        return literalError(hardwareType, value);
    }

    /// Used by the compiler for `$` in an index or a slice.
    enum size_t opHardwareDollar = N;

    /// Called by the compiler for `this[index]`.
    Bits!1 opHardwareIndex(uint index)(string file = __FILE__, size_t line = __LINE__) const
    {
        static assert(index < N, text("the index ", index, " is not valid for ", Self.stringof));
        return slice!(index, index + 1)(this, file, line);
    }

    /// Called by the compiler for `this[low .. high]`.
    Bits!(high - low) opHardwareSlice(uint low, uint high)(string file = __FILE__,
        size_t line = __LINE__) const
    {
        return slice!(low, high)(this, file, line);
    }

    /// Called by the compiler for `this << count` and `this >> count`.
    auto opHardwareShift(string op, uint count)(string file = __FILE__,
        size_t line = __LINE__) const
    {
        static if (op == "<<")
        {
            return shiftLeftBy!count(this, file, line);
        }
        else
        {
            static assert(op == ">>", "`" ~ op ~ "` is not supported");
            return shiftRightBy!count(this, file, line);
        }
    }

    /// Returns the value with all bits inverted.
    Self opUnary(string op : "~")(string file = __FILE__, size_t line = __LINE__) const
    {
        const location = locationOf(file, line);
        auto result = not(read(location));
        result.location = location;
        return fromNode(result);
    }

    /// Bitwise operators. Both operands need the same type.
    Self opBinary(string op, T)(T right, string file = __FILE__, size_t line = __LINE__) const
        if (op == "&" || op == "|" || op == "^")
    {
        enum operation = op == "&" ? Operation.and : op == "|" ? Operation.or : Operation.xor;
        const location = locationOf(file, line);
        return fromNode(operate(operation, hardwareType,
            [read(location), toOperand!(Self, op)(right, file, line)], location));
    }

    /// Concatenates two vectors. This value provides the upper bits of the result.
    auto opBinary(string op : "~", T)(T right, string file = __FILE__, size_t line = __LINE__) const
        if (isHardware!T && !is(T == Bool) && !is(T == ClockSignal))
    {
        const location = locationOf(file, line);
        alias Result = Bits!(N + T.width);
        return Result.fromNode(operate(Operation.concat, Result.hardwareType,
            [read(location), right.read(location)], location));
    }

    /// Add or subtract two numbers. The result is one bit wider than the operands.
    auto opBinary(string op, T)(T right, string file = __FILE__, size_t line = __LINE__) const
        if (isNumber && (op == "+" || op == "-"))
    {
        const location = locationOf(file, line);
        alias Result = Resized!(Self, N + 1);
        return Result.fromNode(widened(op == "+" ? Operation.add : Operation.sub,
            Result.hardwareType, read(location),
            toOperand!(Self, op)(right, file, line), location));
    }

    /// Operators with a constant as the left operand.
    auto opBinaryRight(string op, T)(T left, string file = __FILE__, size_t line = __LINE__) const
        if (op != "~" && isLiteralFor!(Self, T))
    {
        return Self(left, file, line).opBinary!op(this, file, line);
    }
}

/// The hardware type of an operation whose operands can also be constants.
package(daiku) template OperandType(string name, A, B)
{
    static if (isHardware!A)
    {
        alias OperandType = Unqual!A;
    }
    else
    {
        static assert(isHardware!B, "`" ~ name ~ "` needs at least one hardware value, not "
            ~ A.stringof ~ " and " ~ B.stringof);
        alias OperandType = Unqual!B;
    }
}

/**
 * Convert an operand to the type which is required by the other operand.
 *
 * Params:
 *     T = the required type
 *     name = the operator or the function, which is used for error messages
 */
package(daiku) Value toOperand(T, string name, U)(U operand, string file, size_t line)
{
    static if (is(immutable U == immutable T))
    {
        return operand.read(locationOf(file, line));
    }
    else
    {
        static assert(isLiteralFor!(T, U), "`" ~ name
            ~ "` needs two operands of the same type, not " ~ T.stringof ~ " and "
            ~ Unqual!(U).stringof);
        return T(operand, file, line).read(locationOf(file, line));
    }
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bits!8 b;
    Bool c;

    static assert(!__traits(compiles, u = i));
    static assert(!__traits(compiles, u = b));
    static assert(!__traits(compiles, u = UInt!(7).init));
    static assert(!__traits(compiles, u = c));
    static assert(!__traits(compiles, u = true));
    static assert(!__traits(compiles, c = 1));
    static assert(!__traits(compiles, { Bool x = 1; }));
    static assert(!__traits(compiles, { UInt!8 x = true; }));
    static assert(!__traits(compiles, { UInt!0 x; }));

    static assert(!__traits(compiles, b + b));
    static assert(!__traits(compiles, c + c));
    static assert(!__traits(compiles, c & c));
    static assert(!__traits(compiles, c ~ b));
    static assert(!__traits(compiles, u & b));
    static assert(!__traits(compiles, -u));

    static assert(!__traits(compiles, { if (c) {} }));
    static assert(!__traits(compiles, { if (u) {} }));
    version (Daiku)
    {
        static assert(is(typeof(u == u) == Bool) && is(typeof(u < 1) == Bool));
        static assert(!__traits(compiles, u == i));
        static assert(!__traits(compiles, b < b));
        static assert(!__traits(compiles, u && c));
        static assert(!__traits(compiles, !u));
        // All constants are verified at compile time.
        static assert(__traits(compiles, u = 255));
        static assert(!__traits(compiles, u = 256));
        static assert(!__traits(compiles, u + 256));
        static assert(!__traits(compiles, u == -1));
        static assert(!__traits(compiles, { UInt!8 x = 256; }));
    }
    else
    {
        // The operators can not be overloaded in D, and must not compare the handles.
        static assert(!__traits(compiles, u == u));
        static assert(!__traits(compiles, u != 1));
        static assert(!__traits(compiles, u < u));
    }
    static assert(!__traits(compiles, u += u));
    static assert(!__traits(compiles, u &= u));
    static assert(!__traits(compiles, u++));

    // A constant which does not fit is detected at compile time if the value is.
    static assert(__traits(compiles, { enum x = UInt!8(255); }));
    static assert(!__traits(compiles, { enum x = UInt!8(256); }));
    static assert(!__traits(compiles, { enum x = UInt!8(-1); }));
    static assert(__traits(compiles, { enum x = Int!8(-128); }));
    static assert(!__traits(compiles, { enum x = Int!8(128); }));
}

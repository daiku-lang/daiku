/**
 * Functions which are called by the compiler.
 *
 * The Daiku compiler replaces statements and declarations by the functions and types in this
 * module. It always uses this module, so there is no need to import it.
 *
 * Operators are implemented by members of the hardware types instead, see `daiku.core.types`.
 */
module daiku.core.hooks;

import std.conv : text;
import std.traits : Unqual;

import daiku.core.component;
import daiku.core.types;
import daiku.core.value;
import daiku.glue;
import daiku.ir;

/// Called for `if (condition)`.
void ifElse(Bool condition, scope void delegate() thenBody, scope void delegate() elseBody = null,
    string file = __FILE__, size_t line = __LINE__)
{
    const location = locationOf(file, line);
    when(condition.read(location), thenBody, elseBody, location);
}

/**
 * Called for `condition ? whenTrue : whenFalse`.
 *
 * Both values need the same type, which can also be a struct or a static array of hardware
 * values.
 *
 * Returns:
 * `whenTrue` if `condition` is true, `whenFalse` otherwise.
 */
auto select(A, B)(Bool condition, A whenTrue, B whenFalse, string file = __FILE__,
    size_t line = __LINE__)
{
    static if (isHardware!A || isHardware!B)
    {
        alias T = OperandType!("?:", A, B);
        static assert(isOperandFor!(T, A) && isOperandFor!(T, B),
            "both values of `?:` need the same type, not " ~ A.stringof ~ " and " ~ B.stringof);
        const location = locationOf(file, line);
        // The type of the operands can also be an enum.
        return cast(T) T.fromNode(operate(Operation.mux, T.hardwareType, [
            condition.read(location),
            toOperand!(T, "?:")(whenTrue, file, line), toOperand!(T, "?:")(whenFalse, file, line),
        ], location));
    }
    else
    {
        static assert(is(immutable A == immutable B) && isHardwareData!A,
            "`?:` needs two hardware values of the same type, not " ~ A.stringof ~ " and "
            ~ B.stringof);
        Unqual!A result;
        foreach (index, ref element; result.tupleof)
        {
            element = select(condition, whenTrue.tupleof[index], whenFalse.tupleof[index], file,
                line);
        }
        return result;
    }
}

/**
 * Called for `sink = source` if D would not call an assignment operator.
 *
 * This is the case for static arrays, enums and structs without their own operator. The signals of
 * a port which consists of multiple signals are connected according to their direction.
 */
void assign(Sink, Source)(ref Sink sink, auto ref Source source, string file = __FILE__,
    size_t line = __LINE__)
{
    static assert(is(immutable Source == immutable Sink),
        "can not assign " ~ Source.stringof ~ " to " ~ Sink.stringof);
    static if (containsBundle!Sink)
    {
        connect(sink, source, file, line);
    }
    else static if (isHardware!Sink)
    {
        sink.opAssign(source, file, line);
    }
    else
    {
        static assert(isHardwareData!Sink, "`=` can not be used for " ~ Sink.stringof
            ~ ", as it does not only contain hardware values");
        static if (is(Sink : E[size], E, size_t size))
        {
            foreach (index, ref element; sink)
            {
                assign(element, source[index], file, line);
            }
        }
        else
        {
            foreach (index, ref element; sink.tupleof)
            {
                assign(element, source.tupleof[index], file, line);
            }
        }
    }
}

/// Called for `sink = void`. The value of `sink` is not defined.
void assignUndefined(T)(ref T sink, string file = __FILE__, size_t line = __LINE__)
{
    static assert(isHardwareData!T, "`= void` can not be used for " ~ T.stringof);
    eachValue!((ref element)
    {
        alias Element = typeof(element);
        element.opAssign(Element.fromNode(dontCare(Element.hardwareType)), file, line);
    })(sink);
}

/// Called after the declaration of a local variable to set the name of all its values.
void setName(T)(ref T variable, string name)
{
    static if (isHardware!T)
    {
        variable.handle.setName(name);
    }
    else static if (is(T : E[size], E, size_t size))
    {
        foreach (index, ref element; variable)
        {
            setName(element, text(name, "[", index, "]"));
        }
    }
    else static if (isHardwareData!T)
    {
        foreach (index, ref element; variable.tupleof)
        {
            setName(element, name ~ "." ~ __traits(identifier, T.tupleof[index]));
        }
    }
}

/// Call a function for all hardware values in a struct or a static array.
private void eachValue(alias visit, T)(ref T value)
{
    static if (isHardware!T)
    {
        visit(value);
    }
    else static if (is(T : E[size], E, size_t size))
    {
        foreach (ref element; value)
        {
            eachValue!visit(element);
        }
    }
    else
    {
        foreach (ref element; value.tupleof)
        {
            eachValue!visit(element);
        }
    }
}

// The types of the results.
unittest
{
    UInt!8 u;
    Bool c;

    static assert(is(typeof(select(c, u, 1)) == UInt!8));
    static assert(__traits(compiles, ifElse(c, {})));
    static assert(__traits(compiles, assign(u, u)));
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bool c;

    static assert(!__traits(compiles, select(u, u, u)));
    static assert(!__traits(compiles, select(c, u, i)));
    static assert(!__traits(compiles, ifElse(u, {})));
    static assert(!__traits(compiles, assign(u, i)));
}

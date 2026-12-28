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
 * Only operators which D allows to overload are provided by the types. All other
 * operations, such as comparisons, are functions in `daiku.operations`.
 */
module daiku.core.types;

import std.traits : isIntegral;

import daiku.core.attribute;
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
    Int!(N + 1) opUnary(string op : "-")(string file = __FILE__, size_t line = __LINE__)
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

/// Functionality which is common to all hardware types.
private mixin template HardwareValue(Scalar type)
{
    static assert(type.width != 0, "a hardware value needs at least one bit");

    /// The number of bits.
    enum uint width = type.width;

    package(daiku) enum Scalar hardwareType = type;
    package Handle handle;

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

    package(daiku) Value read(SourceLocation location)
    {
        return handle.read(hardwareType, location);
    }

    /**
     * Assign a value.
     *
     * If this value is a register or a port, the assignment is part of the circuit.
     * Otherwise, it only affects this variable.
     */
    void opAssign(typeof(this) value, string file = __FILE__, size_t line = __LINE__)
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

    // Without these functions, D would compare the handles.
    bool opEquals(T)(auto ref T other) const
    {
        static assert(false, "use `eq(a, b)` or `ne(a, b)` to compare hardware values");
    }

    int opCmp(T)(auto ref T other) const
    {
        static assert(false, "use `lt(a, b)` and similar functions to compare hardware values");
    }
}

/// Operators of all vectors. Addition and subtraction are only defined for numbers.
private mixin template Operators(bool isNumber)
{
    /// Returns the value with all bits inverted.
    typeof(this) opUnary(string op : "~")(string file = __FILE__, size_t line = __LINE__)
    {
        const location = locationOf(file, line);
        auto result = not(read(location));
        result.location = location;
        return fromNode(result);
    }

    /// Bitwise operators. Both operands need the same type.
    typeof(this) opBinary(string op, T)(T right, string file = __FILE__, size_t line = __LINE__)
        if (op == "&" || op == "|" || op == "^")
    {
        enum operation = op == "&" ? Operation.and : op == "|" ? Operation.or : Operation.xor;
        const location = locationOf(file, line);
        return fromNode(operate(operation, hardwareType,
            [read(location), toOperand!(typeof(this))(right, op, file, line)], location));
    }

    /// Concatenates two vectors. This value provides the upper bits of the result.
    auto opBinary(string op : "~", T)(T right, string file = __FILE__, size_t line = __LINE__)
        if (isHardware!T && !is(T == Bool) && !is(T == ClockSignal))
    {
        const location = locationOf(file, line);
        alias Result = Bits!(N + T.width);
        return Result.fromNode(operate(Operation.concat, Result.hardwareType,
            [read(location), right.read(location)], location));
    }

    /// Add or subtract two numbers. The result is one bit wider than the operands.
    auto opBinary(string op, T)(T right, string file = __FILE__, size_t line = __LINE__)
        if (isNumber && (op == "+" || op == "-"))
    {
        const location = locationOf(file, line);
        alias Result = Resized!(typeof(this), N + 1);
        return Result.fromNode(widened(op == "+" ? Operation.add : Operation.sub,
            Result.hardwareType, read(location),
            toOperand!(typeof(this))(right, op, file, line), location));
    }

    /// Operators with a constant as the left operand.
    auto opBinaryRight(string op, T)(T left, string file = __FILE__, size_t line = __LINE__)
        if (op != "~" && isLiteralFor!(typeof(this), T))
    {
        return typeof(this)(left, file, line).opBinary!op(this, file, line);
    }
}

/// Convert an operand to the type which is required by the other operand.
package(daiku) Value toOperand(T, U)(U operand, string operation, string file, size_t line)
{
    static if (is(U == T))
    {
        return operand.read(locationOf(file, line));
    }
    else
    {
        static assert(isLiteralFor!(T, U), "both operands need the same type, not "
            ~ T.stringof ~ " and " ~ U.stringof);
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
    static assert(!__traits(compiles, u == u));
    static assert(!__traits(compiles, u != 1));
    static assert(!__traits(compiles, u < u));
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

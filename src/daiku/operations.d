/**
 * Operations on hardware values.
 *
 * This module provides all operations which can not be expressed using the operators of the
 * hardware types. If a function has two operands of the same type, one of them can be a
 * constant.
 */
module daiku.operations;

import std.conv : text;

import daiku.core.types;
import daiku.core.value;
import daiku.glue;
import daiku.ir;

/**
 * Add an assertion to the current component.
 *
 * The condition has to be true at every clock edge, except while the reset is active. If
 * this function is called in a branch of an `if` statement, the condition is only verified if the
 * branch is taken.
 */
void ensure(Bool condition, string message, string file = __FILE__, size_t line = __LINE__)
{
    const location = locationOf(file, line);
    if (currentDomain.clock is null)
    {
        reportError("an assertion needs a component which has a clock", location);
        return;
    }
    daiku.glue.ensure(currentDomain, condition.read(location), message, location);
}

/**
 * Add two values. The result has the type of the operands and wraps on overflow.
 */
auto addWrap(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return wrapping!("addWrap", Operation.add)(left, right, file, line);
}

/// Subtract `right` from `left`. The result has the type of the operands and wraps.
auto subWrap(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return wrapping!("subWrap", Operation.sub)(left, right, file, line);
}

private auto wrapping(string name, Operation operation, A, B)(A left, B right, string file,
    size_t line)
{
    alias T = OperandType!(name, A, B);
    static assert(isNumber!T, "`" ~ name ~ "` needs numbers, not " ~ T.stringof);
    return T.fromNode(operate(operation, T.hardwareType, [
        toOperand!(T, name)(left, file, line), toOperand!(T, name)(right, file, line),
    ], locationOf(file, line)));
}

/**
 * Multiply two numbers. They can have different widths, but need to be either both signed
 * or both unsigned.
 *
 * Returns:
 * The product. Its width is the sum of the widths of the operands.
 */
auto multiply(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
    if (isNumber!A && isNumber!B)
{
    static assert(is(Resized!(A, 1) == Resized!(B, 1)),
        "multiply can not mix signed and unsigned numbers");
    const location = locationOf(file, line);
    alias Result = Resized!(A, A.width + B.width);
    return Result.fromNode(widened(Operation.mul, Result.hardwareType, left.read(location),
        right.read(location), location));
}

/**
 * Shift by a number of bits which is a hardware value. The result has the type of `value`.
 *
 * If `value` is an `Int`, the sign is preserved when shifting to the right.
 */
T shiftLeft(T, uint M)(T value, UInt!M count, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    const location = locationOf(file, line);
    return T.fromNode(shifted(Operation.shiftLeft, value.read(location), count.read(location),
        location));
}

/// ditto
T shiftRight(T, uint M)(T value, UInt!M count, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    enum operation = is(T == Int!N, uint N)
        ? Operation.shiftRightArithmetic : Operation.shiftRightLogical;
    const location = locationOf(file, line);
    return T.fromNode(shifted(operation, value.read(location), count.read(location), location));
}

/// Shift a value by a variable number of bits. The result has the type of the value.
private Value shifted(Operation operation, Value value, Value amount,
    SourceLocation location)
{
    import std.algorithm : max;

    // Both operands need the same width. The value must not be truncated, as the amount can
    // be larger than the width of the value.
    const width = max(value.type.width, amount.type.width);
    auto wide = Scalar(value.type.kind, width);
    auto result = operate(operation, wide, [
        extended(value, wide, location),
        extended(amount, Scalar(amount.type.kind, width), location),
    ], location);
    return width == value.type.width ? result : extracted(result, 0, value.type, location);
}

/**
 * Combine all bits of a value.
 *
 * Params:
 *     operator = `"&"`, `"|"` or `"^"`
 */
Bits!1 reduce(string operator, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T && (operator == "&" || operator == "|" || operator == "^"))
{
    const location = locationOf(file, line);
    auto node = value.read(location);
    static if (operator == "^")
    {
        auto result = operate(Operation.parity, Scalar.bits(1), [node], location);
    }
    else static if (operator == "|")
    {
        auto result = operate(Operation.notEqual, Scalar.bits(1),
            [node, literalNode(T.hardwareType, 0, location)], location);
    }
    else
    {
        auto result = operate(Operation.equal, Scalar.bits(1),
            [node, (~T.fromNode(literalNode(T.hardwareType, 0, location))).read(location)],
            location);
    }
    return Bits!(1).fromNode(result);
}

/// Interpret the bits of a value as a signed number.
Int!(T.width) signed(T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    return reinterpret!(typeof(return))(value, file, line);
}

/// Interpret the bits of a value as an unsigned number.
UInt!(T.width) unsigned(T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    return reinterpret!(typeof(return))(value, file, line);
}

/// Returns the bits of a value.
Bits!(T.width) bits(T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T || is(T == Bool) || (is(T == enum) && isHardware!T))
{
    return reinterpret!(typeof(return))(value, file, line);
}

/**
 * Interpret bits as a value of type `T`, which needs to have the same width.
 *
 * If `T` is an enum, the bits are not verified. The result can therefore have a value which is
 * not a member of the enum.
 */
T as(T, uint N)(Bits!N value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T || is(T == Bool) || (is(T == enum) && isHardware!T))
{
    static assert(T.width == N,
        text(T.stringof, " does not have ", N, " bits"));
    return reinterpret!T(value, file, line);
}

/// Returns true if the bit is set.
Bool asBool(Bits!1 value, string file = __FILE__, size_t line = __LINE__)
{
    return reinterpret!Bool(value, file, line);
}

private T reinterpret(T, U)(U value, string file, size_t line)
{
    const location = locationOf(file, line);
    return cast(T) T.fromNode(reinterpreted(value.read(location), T.hardwareType, location));
}

/// Give a value a different type of the same width.
private Value reinterpreted(Value value, Scalar type, SourceLocation location)
{
    return value.type == type ? value : extracted(value, 0, type, location);
}

/// Convert a number to a wider type. The value does not change.
auto extend(uint width, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isNumber!T)
{
    static assert(width >= T.width,
        text(T.stringof, " can not be extended to ", width, " bits"));
    const location = locationOf(file, line);
    alias Result = Resized!(T, width);
    return Result.fromNode(extended(value.read(location), Result.hardwareType, location));
}

/// Remove the upper bits of a number.
auto truncate(uint width, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isNumber!T)
{
    static assert(width <= T.width,
        text(T.stringof, " can not be truncated to ", width, " bits"));
    const location = locationOf(file, line);
    alias Result = Resized!(T, width);
    return Result.fromNode(extracted(value.read(location), 0, Result.hardwareType, location));
}

/// Returns the number of bits which are required to represent `value`, but at least one.
uint bitsFor(ulong value)
{
    uint result = 1;
    while (result < 64 && value >> result != 0)
    {
        result++;
    }
    return result;
}

///
unittest
{
    import daiku;

    assert(bitsFor(0) == 1);
    assert(bitsFor(1) == 1);
    assert(bitsFor(255) == 8);
    assert(bitsFor(256) == 9);
    assert(bitsFor(ulong.max) == 64);
}

// The types of the results.
unittest
{
    static assert(is(typeof(multiply(UInt!(8).init, UInt!(4).init)) == UInt!12));
    static assert(is(typeof(shiftLeft(UInt!(8).init, UInt!(3).init)) == UInt!8));
    static assert(is(typeof(signed(Bits!(8).init)) == Int!8));
    static assert(is(typeof(as!(UInt!8)(Bits!(8).init)) == UInt!8));
    static assert(is(typeof(extend!10(Int!(8).init)) == Int!10));
    static assert(is(typeof(truncate!3(UInt!(8).init)) == UInt!3));
    static assert(is(typeof(addWrap(1, UInt!(8).init)) == UInt!8));
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bits!8 b;
    Bool c;

    static assert(!__traits(compiles, addWrap(b, 1)));
    static assert(!__traits(compiles, addWrap(u, i)));
    static assert(!__traits(compiles, multiply(u, i)));
    static assert(!__traits(compiles, extend!10(b)));
    static assert(!__traits(compiles, extend!4(u)));
    static assert(!__traits(compiles, truncate!10(u)));
    static assert(!__traits(compiles, as!(UInt!4)(b)));
    static assert(!__traits(compiles, asBool(b)));
    static assert(!__traits(compiles, signed(c)));
}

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
 * Logical operations on truth values.
 *
 * Both operands are always evaluated.
 */
Bool and(Bool left, Bool right, string file = __FILE__, size_t line = __LINE__)
{
    return logical(Operation.and, left, right, locationOf(file, line));
}

/// ditto
Bool or(Bool left, Bool right, string file = __FILE__, size_t line = __LINE__)
{
    return logical(Operation.or, left, right, locationOf(file, line));
}

/// ditto
Bool not(Bool value, string file = __FILE__, size_t line = __LINE__)
{
    return logical(Operation.xor, value, Bool(true), locationOf(file, line));
}

private Bool logical(Operation operation, Bool left, Bool right, SourceLocation location)
{
    return Bool.fromNode(operate(operation, Scalar.boolean,
        [left.read(location), right.read(location)], location));
}

/// Compare two values of the same type. `lt` means less than, `ge` greater or equal.
Bool eq(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("eq", Operation.equal, Operation.equal)(left, right, file, line);
}

/// ditto
Bool ne(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("ne", Operation.notEqual, Operation.notEqual)(left, right, file, line);
}

/// ditto
Bool lt(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("lt", Operation.lessUnsigned, Operation.lessSigned)(
        left, right, file, line);
}

/// ditto
Bool le(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("le", Operation.lessEqualUnsigned, Operation.lessEqualSigned)(
        left, right, file, line);
}

/// ditto
Bool gt(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("gt", Operation.greaterUnsigned, Operation.greaterSigned)(
        left, right, file, line);
}

/// ditto
Bool ge(A, B)(A left, B right, string file = __FILE__, size_t line = __LINE__)
{
    return compare!("ge", Operation.greaterEqualUnsigned, Operation.greaterEqualSigned)(
        left, right, file, line);
}

private Bool compare(string name, Operation unsignedOperation, Operation signedOperation, A, B)(
    A left, B right, string file, size_t line)
{
    alias T = OperandType!(name, A, B);
    // Only the comparisons for equality do not depend on the sign.
    static if (unsignedOperation != signedOperation)
    {
        static assert(isNumber!T, name ~ " needs numbers, not " ~ T.stringof);
    }
    enum operation = is(T == Int!N, uint N) ? signedOperation : unsignedOperation;
    return Bool.fromNode(operate(operation, Scalar.boolean, [
        toOperand!T(left, name, file, line), toOperand!T(right, name, file, line),
    ], locationOf(file, line)));
}

/// The hardware type of an operation whose operands can also be constants.
private template OperandType(string name, A, B)
{
    static if (isHardware!A)
    {
        alias OperandType = A;
    }
    else
    {
        static assert(isHardware!B, name ~ " needs at least one hardware value, not "
            ~ A.stringof ~ " and " ~ B.stringof);
        alias OperandType = B;
    }
}

/**
 * Select one of two values.
 *
 * Both values need the same type, which can also be a struct or a static array of hardware
 * values.
 *
 * Returns:
 * `whenTrue` if `condition` is true, `whenFalse` otherwise.
 */
auto select(A, B)(Bool condition, A whenTrue, B whenFalse, string file = __FILE__,
    size_t line = __LINE__)
    if (isHardware!A || isHardware!B)
{
    const location = locationOf(file, line);
    alias T = OperandType!("select", A, B);
    return T.fromNode(operate(Operation.mux, T.hardwareType, [
        condition.read(location),
        toOperand!T(whenTrue, "select", file, line), toOperand!T(whenFalse, "select", file, line),
    ], location));
}

/// ditto
T select(T)(Bool condition, T whenTrue, T whenFalse, string file = __FILE__,
    size_t line = __LINE__)
    if (!isHardware!T && isHardwareData!T)
{
    T result;
    foreach (index, ref element; result.tupleof)
    {
        element = select(condition, whenTrue.tupleof[index], whenFalse.tupleof[index], file, line);
    }
    return result;
}

/**
 * Assign a struct or a static array.
 *
 * D does not allow to overload the assignment operator of static arrays, and does not call
 * the operators of the elements if a struct is assigned. The operator can therefore only be
 * used for local variables which are assigned in the same branch. An error is reported for
 * all other cases, which have to use this function instead.
 *
 * Params:
 *     sink = the variable, register or port to assign to
 *     source = the new value
 */
void assign(T)(ref T sink, T source, string file = __FILE__, size_t line = __LINE__)
    if (isHardwareData!T)
{
    static if (isHardware!T)
    {
        sink.opAssign(source, file, line);
    }
    else static if (is(T : E[size], E, size_t size))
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

/**
 * Execute code depending on a hardware value.
 *
 * Both functions are always called when the circuit is built. Assignments in `thenBody`
 * only take effect if `condition` is true, assignments in `elseBody` if it is false.
 */
void when(Bool condition, scope void delegate() thenBody, scope void delegate() elseBody = null,
    string file = __FILE__, size_t line = __LINE__)
{
    const location = locationOf(file, line);
    daiku.glue.when(condition.read(location), thenBody, elseBody, location);
}

/**
 * Add an assertion to the current component.
 *
 * The condition has to be true at every clock edge, except while the reset is active. If
 * this function is called in a branch of `when`, the condition is only verified if the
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
    static assert(isNumber!T, name ~ " needs numbers, not " ~ T.stringof);
    return T.fromNode(operate(operation, T.hardwareType, [
        toOperand!T(left, name, file, line), toOperand!T(right, name, file, line),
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

/// Shift by a constant number of bits. The result is `count` bits wider.
auto shiftLeft(uint count, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    static if (count == 0)
    {
        return value;
    }
    else
    {
        const location = locationOf(file, line);
        alias Result = Resized!(T, T.width + count);
        return Result.fromNode(operate(Operation.concat, Result.hardwareType, [
            value.read(location), literalNode(Scalar.bits(count), 0, location),
        ], location));
    }
}

/// Shift by a constant number of bits. The result is `count` bits narrower.
auto shiftRight(uint count, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    static assert(count < T.width, "all bits would be removed");
    const location = locationOf(file, line);
    alias Result = Resized!(T, T.width - count);
    return Result.fromNode(
        extracted(value.read(location), count, Result.hardwareType, location));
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

/// Returns the bits from `low` to `high`, not including `high`.
Bits!(high - low) slice(uint low, uint high, T)(T value, string file = __FILE__,
    size_t line = __LINE__)
    if (isVector!T)
{
    static assert(low < high && high <= T.width,
        text("the range from ", low, " to ", high, " is not valid for ", T.stringof));
    const location = locationOf(file, line);
    return Bits!(high - low).fromNode(
        extracted(value.read(location), low, Scalar.bits(high - low), location));
}

/// Extract the bits starting at `low`. The number of bits is determined by the type.
private Value extracted(Value value, uint low, Scalar type, SourceLocation location)
{
    return operate(Operation.extract, type, [value], location, low);
}

/// Returns a single bit.
Bits!1 bit(uint index, T)(T value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T)
{
    return slice!(index, index + 1)(value, file, line);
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
    if (isVector!T || is(T == Bool))
{
    return reinterpret!(typeof(return))(value, file, line);
}

/// Interpret bits as a value of type `T`, which needs to have the same width.
T as(T, uint N)(Bits!N value, string file = __FILE__, size_t line = __LINE__)
    if (isVector!T || is(T == Bool))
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
    return T.fromNode(reinterpreted(value.read(location), T.hardwareType, location));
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

// The types of the results.
unittest
{
    static assert(is(typeof(multiply(UInt!(8).init, UInt!(4).init)) == UInt!12));
    static assert(is(typeof(shiftLeft!2(Int!(8).init)) == Int!10));
    static assert(is(typeof(shiftRight!2(UInt!(8).init)) == UInt!6));
    static assert(is(typeof(shiftLeft(UInt!(8).init, UInt!(3).init)) == UInt!8));
    static assert(is(typeof(slice!(0, 7)(UInt!(8).init)) == Bits!7));
    static assert(is(typeof(bit!3(UInt!(8).init)) == Bits!1));
    static assert(is(typeof(signed(Bits!(8).init)) == Int!8));
    static assert(is(typeof(as!(UInt!8)(Bits!(8).init)) == UInt!8));
    static assert(is(typeof(extend!10(Int!(8).init)) == Int!10));
    static assert(is(typeof(truncate!3(UInt!(8).init)) == UInt!3));
    static assert(is(typeof(select(Bool.init, UInt!(8).init, 1)) == UInt!8));
    static assert(is(typeof(addWrap(1, UInt!(8).init)) == UInt!8));
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bits!8 b;
    Bool c;

    static assert(!__traits(compiles, eq(u, i)));
    static assert(!__traits(compiles, eq(u, UInt!(4).init)));
    static assert(!__traits(compiles, eq(u, true)));
    static assert(!__traits(compiles, eq(c, 1)));
    static assert(!__traits(compiles, eq(1, 1)));
    static assert(!__traits(compiles, lt(b, b)));
    static assert(!__traits(compiles, lt(c, c)));
    static assert(!__traits(compiles, addWrap(b, 1)));
    static assert(!__traits(compiles, addWrap(u, i)));
    static assert(!__traits(compiles, multiply(u, i)));
    static assert(!__traits(compiles, and(c, u)));
    static assert(!__traits(compiles, not(b)));
    static assert(!__traits(compiles, select(u, u, u)));
    static assert(!__traits(compiles, select(c, u, i)));
    static assert(!__traits(compiles, when(u, {})));
    static assert(!__traits(compiles, extend!10(b)));
    static assert(!__traits(compiles, extend!4(u)));
    static assert(!__traits(compiles, truncate!10(u)));
    static assert(!__traits(compiles, slice!(4, 9)(u)));
    static assert(!__traits(compiles, slice!(4, 4)(u)));
    static assert(!__traits(compiles, as!(UInt!4)(b)));
    static assert(!__traits(compiles, asBool(b)));
    static assert(!__traits(compiles, signed(c)));
}

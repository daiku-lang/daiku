/**
 * Implementation of the operators of the hardware types.
 */
module daiku.core.operators;

import std.conv : text;
import std.traits : OriginalType;

import daiku.core.types;
import daiku.core.value;
import daiku.ir;

/// Perform the operation `&&` or `||`. Both operands are always evaluated.
package Bool logical(string op, A, B)(const A left, const B right, string file, size_t line)
{
    static assert(isOperandFor!(Bool, A) && isOperandFor!(Bool, B), "`" ~ op
        ~ "` needs two values of type Bool, not " ~ A.stringof ~ " and " ~ B.stringof);
    return Bool.fromNode(operate(op == "&&" ? Operation.and : Operation.or, Scalar.boolean,
        [toOperand!(Bool, op)(left, file, line), toOperand!(Bool, op)(right, file, line)],
        locationOf(file, line)));
}

/// Perform the operation `!`.
package Bool negate(const Bool value, SourceLocation location)
{
    return Bool.fromNode(operate(Operation.xor, Scalar.boolean,
        [value.read(location), literalNode(Scalar.boolean, 1, location)], location));
}

/**
 * Compare two values using an operator of D.
 *
 * One of them can also be a constant or a pattern. If the values are enums, the compiler verifies
 * that both have the same type.
 */
package Bool compare(string op, A, B)(const A left, const B right, string file, size_t line)
{
    static if (is(A == enum))
    {
        return compare!op(cast(const OriginalType!A) left, right, file, line);
    }
    else static if (is(B == enum))
    {
        return compare!op(left, cast(const OriginalType!B) right, file, line);
    }
    else static if (is(A == Pattern!digits, string digits))
    {
        return comparePattern!(op, A)(right, file, line);
    }
    else static if (is(B == Pattern!digits, string digits))
    {
        return comparePattern!(op, B)(left, file, line);
    }
    else
    {
        return compareValues!op(left, right, file, line);
    }
}

private Bool comparePattern(string op, P, T)(const T value, string file, size_t line)
{
    static assert(op == "==" || op == "!=", "a pattern can not be compared using `" ~ op ~ "`");
    static assert(isVector!T && T.width == P.width,
        text("a pattern with ", P.width, " digits can not be compared to ", T.stringof));
    const location = locationOf(file, line);
    enum type = Scalar.bits(P.width);
    auto relevant = operate(Operation.and, type,
        [value.read(location), literalNode(type, P.mask, location)], location);
    return Bool.fromNode(operate(op == "==" ? Operation.equal : Operation.notEqual,
        Scalar.boolean, [relevant, literalNode(type, P.value, location)], location));
}

private Bool compareValues(string op, A, B)(const A left, const B right, string file,
    size_t line)
{
    alias T = OperandType!(op, A, B);
    static if (op == "==" || op == "!=")
    {
        enum operation = op == "==" ? Operation.equal : Operation.notEqual;
    }
    else
    {
        static assert(isNumber!T, "`" ~ op ~ "` needs numbers, not " ~ T.stringof);
        enum isSigned = is(T == Int!N, uint N);
        static if (op == "<")
        {
            enum operation = isSigned ? Operation.lessSigned : Operation.lessUnsigned;
        }
        else static if (op == "<=")
        {
            enum operation = isSigned ? Operation.lessEqualSigned : Operation.lessEqualUnsigned;
        }
        else static if (op == ">")
        {
            enum operation = isSigned ? Operation.greaterSigned : Operation.greaterUnsigned;
        }
        else
        {
            enum operation = isSigned
                ? Operation.greaterEqualSigned : Operation.greaterEqualUnsigned;
        }
    }
    return Bool.fromNode(operate(operation, Scalar.boolean, [
        toOperand!(T, op)(left, file, line), toOperand!(T, op)(right, file, line),
    ], locationOf(file, line)));
}

/// Shift by a constant number of bits. The result is `count` bits wider.
package auto shiftLeftBy(uint count, T)(const T value, string file, size_t line)
    if (isVector!T)
{
    static if (count == 0)
    {
        return T.fromNode(value.read(locationOf(file, line)));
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
package auto shiftRightBy(uint count, T)(const T value, string file, size_t line)
    if (isVector!T)
{
    static assert(count < T.width, "all bits would be removed");
    const location = locationOf(file, line);
    alias Result = Resized!(T, T.width - count);
    return Result.fromNode(
        extracted(value.read(location), count, Result.hardwareType, location));
}

/// Returns the bits from `low` to `high`, not including `high`.
package Bits!(high - low) slice(uint low, uint high, T)(const T value, string file,
    size_t line)
    if (isVector!T)
{
    static assert(low < high && high <= T.width,
        text("the range from ", low, " to ", high, " is not valid for ", T.stringof));
    const location = locationOf(file, line);
    return Bits!(high - low).fromNode(
        extracted(value.read(location), low, Scalar.bits(high - low), location));
}

// The types of the results.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bits!8 b;
    Bool c;
    const kept = u;

    static assert(is(typeof(u.opHardwareBinary!"=="(u)) == Bool));
    static assert(is(typeof(i.opHardwareBinary!">"(1)) == Bool));
    static assert(is(typeof(kept.opHardwareBinary!"<"(kept)) == Bool));
    static assert(is(typeof(b.opHardwareBinary!"=="(bits!"1-------")) == Bool));
    static assert(is(typeof(c.opHardwareBinary!"&&"(true)) == Bool));
    static assert(is(typeof(i.opHardwareBinaryRight!"<"(1)) == Bool));
    static assert(is(typeof(kept.opHardwareBinaryRight!"<"(kept)) == Bool));
    static assert(is(typeof(b.opHardwareBinaryRight!"=="(bits!"1-------")) == Bool));
    static assert(is(typeof(c.opHardwareBinaryRight!"&&"(true)) == Bool));
    static assert(is(typeof(c.opHardwareUnary!"!"()) == Bool));
    static assert(is(typeof(i.opHardwareShift!("<<", 2)()) == Int!10));
    static assert(is(typeof(u.opHardwareShift!(">>", 2)()) == UInt!6));
    static assert(is(typeof(kept.opHardwareShift!("<<", 0)()) == UInt!8));
    static assert(is(typeof(u.opHardwareSlice!(0, 7)()) == Bits!7));
    static assert(is(typeof(kept.opHardwareIndex!3()) == Bits!1));
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bits!8 b;
    Bool c;

    static assert(!__traits(compiles, u.opHardwareBinary!"=="(i)));
    static assert(!__traits(compiles, u.opHardwareBinary!"=="(UInt!(4).init)));
    static assert(!__traits(compiles, u.opHardwareBinary!"=="(true)));
    static assert(!__traits(compiles, c.opHardwareBinary!"=="(1)));
    static assert(!__traits(compiles, b.opHardwareBinary!"<"(b)));
    static assert(!__traits(compiles, c.opHardwareBinary!"<"(c)));
    static assert(!__traits(compiles, b.opHardwareBinary!"<"(bits!"1-------")));
    static assert(!__traits(compiles, b.opHardwareBinary!"=="(bits!"1-")));
    static assert(!__traits(compiles, c.opHardwareBinary!"&&"(u)));
    static assert(!__traits(compiles, u.opHardwareBinary!"&&"(c)));
    static assert(!__traits(compiles, u.opHardwareBinaryRight!"=="(i)));
    static assert(!__traits(compiles, b.opHardwareBinaryRight!"<"(bits!"1-------")));
    static assert(!__traits(compiles, u.opHardwareBinaryRight!"&&"(true)));
    static assert(!__traits(compiles, b.opHardwareUnary!"!"()));
    static assert(!__traits(compiles, u.opHardwareSlice!(4, 9)()));
    static assert(!__traits(compiles, u.opHardwareSlice!(4, 4)()));
    static assert(!__traits(compiles, u.opHardwareIndex!8()));
    static assert(!__traits(compiles, u.opHardwareShift!(">>", 8)()));
}

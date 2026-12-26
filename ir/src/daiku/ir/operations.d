/**
 * Operations on the values of a circuit graph.
 *
 * Every function in this module creates a new value in the active design, see
 * `Design.activate`. As these are free functions, UFCS can be used to write `a.add(b)`
 * instead of `add(a, b)`, and other packages can provide additional operations which are
 * used in the same way.
 *
 * All operations on two values also accept an integer as the second operand. It is
 * converted to a constant which has the type of the first operand.
 *
 * Throws:
 * All functions throw an `IrException` if the types of the operands are not valid for the
 * operation.
 */
module daiku.ir.operations;

import std.algorithm : map, sum;
import std.bigint : BigInt;

import daiku.ir.design : activeDesign;
import daiku.ir.node : Const, Operation, Value;
import daiku.ir.types : Scalar, ScalarKind;

/// Create a constant. Negative values are encoded in two's complement.
Const constant(Scalar type, BigInt value)
{
    return activeDesign.constant(type, value);
}

/// ditto
Const constant(Scalar type, long value)
{
    return activeDesign.constant(type, value);
}

/// Create a constant with the smallest value which can be represented by a type.
Const minimum(Scalar type)
{
    return constant(type, isSigned(type) ? -(BigInt(1) << (type.width - 1)) : BigInt(0));
}

/// Create a constant with the largest value which can be represented by a type.
Const maximum(Scalar type)
{
    const bits = isSigned(type) ? type.width - 1 : type.width;
    return constant(type, (BigInt(1) << bits) - 1);
}

private bool isSigned(Scalar type)
{
    return type.kind == ScalarKind.signed;
}

// The value of a constant is stored without a sign.
unittest
{
    import daiku.ir.design : Design;

    new Design();
    assert(minimum(Scalar.unsigned(8)).value == 0);
    assert(maximum(Scalar.unsigned(8)).value == 255);
    assert(minimum(Scalar.signed(8)).value == 128);
    assert(maximum(Scalar.signed(8)).value == 127);
    assert(minimum(Scalar.signed(1)).value == 1);
    assert(maximum(Scalar.signed(1)).value == 0);
    assert(maximum(Scalar.boolean).value == 1);
    assert(maximum(Scalar.bits(100)).value == (BigInt(1) << 100) - 1);
}

/**
 * Create a value which is not specified. The actual value is unknown, but every use of the
 * returned object observes the same value.
 */
Const dontCare(Scalar type)
{
    return activeDesign.dontCare(type);
}

/**
 * An operation on two values of the same width. The result has the type of the first
 * operand.
 */
private template uniform(Operation operation)
{
    Value uniform(Value left, Value right)
    {
        return activeDesign.expression(operation, left.type, [left, right]);
    }

    Value uniform(Value left, long right)
    {
        return .uniform!operation(left, constant(left.type, right));
    }
}

/// A comparison of two values of the same width.
private template comparison(Operation operation)
{
    Value comparison(Value left, Value right)
    {
        return activeDesign.expression(operation, Scalar.boolean, [left, right]);
    }

    Value comparison(Value left, long right)
    {
        return .comparison!operation(left, constant(left.type, right));
    }
}

/// Add two values. The result has the width of the operands and wraps on overflow.
alias add = uniform!(Operation.add);

/// Subtract the second value from the first. The result wraps on underflow.
alias subtract = uniform!(Operation.sub);

/// Multiply two values. The result has the width of the operands and wraps on overflow.
alias multiply = uniform!(Operation.mul);

/// Bitwise operations.
alias and = uniform!(Operation.and);
/// ditto
alias or = uniform!(Operation.or);
/// ditto
alias xor = uniform!(Operation.xor);

/**
 * Shift the first value by the number of bits given by the second one. Both must have the
 * same width.
 */
alias shiftLeft = uniform!(Operation.shiftLeft);
/// ditto
alias shiftRightLogical = uniform!(Operation.shiftRightLogical);
/// ditto
alias shiftRightArithmetic = uniform!(Operation.shiftRightArithmetic);

alias equal = comparison!(Operation.equal); ///
alias notEqual = comparison!(Operation.notEqual); ///
alias lessUnsigned = comparison!(Operation.lessUnsigned); ///
alias lessEqualUnsigned = comparison!(Operation.lessEqualUnsigned); ///
alias greaterUnsigned = comparison!(Operation.greaterUnsigned); ///
alias greaterEqualUnsigned = comparison!(Operation.greaterEqualUnsigned); ///
alias lessSigned = comparison!(Operation.lessSigned); ///
alias lessEqualSigned = comparison!(Operation.lessEqualSigned); ///
alias greaterSigned = comparison!(Operation.greaterSigned); ///
alias greaterEqualSigned = comparison!(Operation.greaterEqualSigned); ///

/// Invert all bits of a value.
Value not(Value value)
{
    return activeDesign.inverted(value);
}

/**
 * Select one of two values. The result is `whenTrue` if `condition` is true, and
 * `whenFalse` otherwise.
 */
Value mux(Value condition, Value whenTrue, Value whenFalse)
{
    return activeDesign.expression(Operation.mux, whenTrue.type, [condition, whenTrue, whenFalse]);
}

/// Extract `width` adjacent bits of a value. The lowest extracted bit is `low`.
Value extract(Value value, uint low, uint width)
{
    return activeDesign.expression(Operation.extract, Scalar.bits(width), [value], low);
}

/// Concatenate values. The first value provides the most significant bits of the result.
Value concat(Value[] values...)
{
    // The array may have been allocated on the stack of the caller.
    auto operands = values.dup();
    const width = operands.map!(operand => operand.type.width).sum;
    return activeDesign.expression(Operation.concat, Scalar.bits(width), operands);
}

/// Concatenate `count` copies of a value.
Value replicate(Value value, uint count)
{
    return activeDesign.expression(Operation.replicate, Scalar.bits(value.type.width * count),
        [value]);
}

/// Returns a value which is true if and only if an odd number of bits in `value` is set.
Value parity(Value value)
{
    return activeDesign.expression(Operation.parity, Scalar.boolean, [value]);
}

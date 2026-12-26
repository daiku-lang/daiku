/// All operations which are supported by expressions.
module ir.operations;

import std.bigint : BigInt;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Operations");
    auto a = top.addInput("a", word);
    auto b = top.addInput("b", word);
    auto s = top.addInput("s", Scalar.boolean);

    void output(string name, Value value)
    {
        value.name = name ~ "Value";
        top.addOutput(name, value.type).driver = value;
    }

    output("sum", add(a, b));
    output("difference", subtract(a, b));
    output("product", multiply(a, b));
    output("bitAnd", and(a, b));
    output("bitOr", or(a, b));
    output("bitXor", xor(a, b));
    output("inverse", not(a));
    output("choice", mux(s, a, b));
    output("equal", equal(a, b));
    output("notEqual", notEqual(a, b));
    output("lessUnsigned", lessUnsigned(a, b));
    output("lessEqualUnsigned", lessEqualUnsigned(a, b));
    output("greaterUnsigned", greaterUnsigned(a, b));
    output("greaterEqualUnsigned", greaterEqualUnsigned(a, b));
    output("lessSigned", lessSigned(a, b));
    output("lessEqualSigned", lessEqualSigned(a, b));
    output("greaterSigned", greaterSigned(a, b));
    output("greaterEqualSigned", greaterEqualSigned(a, b));
    output("middle", extract(a, 2, 3));
    output("joined", concat(a, b, s));
    output("repeated", replicate(a, 3));
    output("shiftLeft", shiftLeft(a, b));
    output("shiftRightLogical", shiftRightLogical(a, b));
    output("shiftRightArithmetic", shiftRightArithmetic(a, b));
    output("odd", parity(a));
    output("wide", constant(Scalar.bits(100), (BigInt(1) << 99) + 7));
    output("anything", dontCare(word));
    return design;
}

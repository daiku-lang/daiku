/**
 * A purely combinational circuit. The component name should usually include the name of the
 * module, see `Design.addComponent`.
 */
module ir.and_gate;

import daiku.ir;

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("AndGate");
    auto a = top.addInput("a", Scalar.boolean);
    auto b = top.addInput("b", Scalar.boolean);
    auto y = top.addOutput("y", Scalar.boolean);
    y.driver = and(a, b);
    return design;
}

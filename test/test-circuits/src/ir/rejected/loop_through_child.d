/// A combinational loop which passes through an instance.
module ir.rejected.loop_through_child;

import daiku.ir;

private enum word = Scalar.unsigned(8);

/// A component whose output is directly connected to its input.
private Component addPass(Design design)
{
    auto pass = design.addComponent("Pass");
    auto a = pass.addInput("a", word);
    pass.addOutput("y", word).driver = a;
    return pass;
}

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto child = top.addInstance("child", design.addPass());
    child.input("a").driver = child.output("y");
    return design;
}

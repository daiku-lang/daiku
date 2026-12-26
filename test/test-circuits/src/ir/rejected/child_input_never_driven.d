/// An input of an instance which is not driven.
module ir.rejected.child_input_never_driven;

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
    top.addInstance("child", design.addPass());
    return design;
}

/// An instance and a port with the same name.
module ir.rejected.duplicate_child;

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
    auto d = top.addInput("d", word);
    top.addInstance("d", design.addPass()).input("a").driver = d;
    return design;
}

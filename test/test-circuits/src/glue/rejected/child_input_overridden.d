/**
 * A second, conditional assignment to an input of an instance.
 * ---
 * child.a = 1;
 * if (port.s) child.a = 2;
 * ---
 */
module glue.rejected.child_input_overridden;

import daiku.glue;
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
    return elaborateTop("Bad", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        auto child = top.addInstance("child", top.design.addPass());
        drive(child.input("a"), constant(word, 1));
        when(s, {
            drive(child.input("a"), constant(word, 2));
        });
    }).design;
}

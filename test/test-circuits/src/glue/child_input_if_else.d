/**
 * An input of an instance which is assigned once in each branch.
 * ---
 * if (port.s)
 * {
 *     child.a = 1;
 * }
 * else
 * {
 *     child.a = 2;
 * }
 * port.y = child.y;
 * ---
 */
module glue.child_input_if_else;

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
    return elaborateTop("ChildInputIfElse", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        auto child = top.addInstance("child", top.design.addPass());
        when(s, {
            drive(child.input("a"), constant(word, 1));
        }, {
            drive(child.input("a"), constant(word, 2));
        });
        drive(top.addOutput("y", word), child.output("y"));
    }).design;
}

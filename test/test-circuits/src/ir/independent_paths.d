/**
 * A connection from an output of an instance to one of its inputs. This is not a loop, as
 * the output does not depend on this input.
 */
module ir.independent_paths;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("IndependentPaths");
    auto twoPaths = design.addComponent("TwoPaths");
    auto first = twoPaths.addInput("first", word);
    auto second = twoPaths.addInput("second", word);
    twoPaths.addOutput("x", word).driver = first;
    twoPaths.addOutput("y", word).driver = second;

    auto child = top.addInstance("child", twoPaths);
    child.input("first").driver = top.addInput("a", word);
    child.input("second").driver = child.output("x");
    top.addOutput("y", word).driver = child.output("y");
    return design;
}

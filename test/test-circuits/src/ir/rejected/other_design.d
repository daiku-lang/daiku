/// A value which belongs to a different design.
module ir.rejected.other_design;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto other = new Design();
    auto a = other.addComponent("Other").addInput("a", word);
    top.addOutput("y", word).driver = a;
    return design;
}

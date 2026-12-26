/// An output which is not driven.
module ir.rejected.output_never_driven;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    top.addOutput("y", word);
    return design;
}

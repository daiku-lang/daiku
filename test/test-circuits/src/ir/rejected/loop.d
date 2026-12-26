/// A combinational loop in a single component.
module ir.rejected.loop;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto a = top.addInput("a", word);
    auto w = top.addWire("w", word);
    w.driver = add(w, a);
    return design;
}

/// A register which is not driven.
module ir.rejected.register_never_driven;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    top.addRegister("count", word, top.addClock(), 0);
    return design;
}

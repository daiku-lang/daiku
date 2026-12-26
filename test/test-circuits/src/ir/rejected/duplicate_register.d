/// Two registers with the same name.
module ir.rejected.duplicate_register;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto domain = top.addClock();
    foreach (_; 0 .. 2)
    {
        top.addRegister("r", word, domain).driver = constant(word, 0);
    }
    return design;
}

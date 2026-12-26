/// A preserved wire and a register with the same name.
module ir.rejected.duplicate_wire;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto register = top.addRegister("r", word, top.addClock());
    register.driver = register;
    top.addKeptWire("r", register);
    return design;
}

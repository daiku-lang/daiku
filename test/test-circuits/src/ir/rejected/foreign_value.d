/// A register which is accessed from outside of its component.
module ir.rejected.foreign_value;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto domain = top.addClock();
    auto hidden = design.addComponent("Hidden");
    auto data = hidden.addRegister("data", word, hidden.addClock());
    data.driver = data;
    auto child = top.addInstance("child", hidden);
    child.input("clk").driver = domain.clock;
    child.input("reset").driver = domain.reset;
    top.addOutput("y", word).driver = add(data, 1);
    return design;
}

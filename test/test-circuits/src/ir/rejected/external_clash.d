/// Conflicting names in a component with an external name.
module ir.rejected.external_clash;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    top.externalName = "bad";
    auto domain = top.addClock();
    top.addInput("rx.data", word);
    top.addInput("rx_data", word);
    top.addInput("start", word);
    top.addInput("Start", word);
    top.addInput("line[0]", word);
    top.addRegister("line_0", word, domain).driver = constant(word, 0);
    return design;
}

/// All register forms in a clock domain with an asynchronous reset.
module ir.registers_async;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("RegistersAsync");
    auto domain = top.addClock(ResetStyle.async);
    auto d = top.addInput("d", word);
    auto q = top.addOutput("q", word);

    auto a = top.addRegister("a", word, domain, 5);
    auto b = top.addInitOnlyRegister("b", word, domain, 200);
    auto c = top.addRegister("c", word, domain);
    a.driver = d;
    b.driver = a;
    c.driver = b;
    q.driver = c;
    return design;
}

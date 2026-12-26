/// Wires and registers which are preserved although their values are not used.
module ir.keep;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Keep");
    auto domain = top.addClock();
    auto a = top.addInput("a", word);
    auto b = top.addInput("b", word);
    auto y = top.addOutput("y", word);

    auto partial = top.addKeptWire("partial", add(a, b));
    y.driver = xor(partial, a);
    top.addKeptWire("unread", and(a, b));

    // One register for every form
    auto unreadReset = top.addRegister("unreadReset", word, domain, 0);
    auto unreadInit = top.addInitOnlyRegister("unreadInit", word, domain, 200);
    auto unreadBit = top.addInitOnlyRegister("unreadBit", Scalar.bits(1), domain, 1);
    auto unreadUndefined = top.addRegister("unreadUndefined", word, domain);
    foreach (register; [unreadReset, unreadInit, unreadBit, unreadUndefined])
    {
        register.keep = true;
        register.driver = extract(a, 0, register.type.width);
    }

    // This register is removed by CIRCT, as `keep` is not set.
    top.addRegister("dropped", word, domain).driver = a;
    return design;
}

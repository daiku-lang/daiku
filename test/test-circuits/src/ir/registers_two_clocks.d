/// Registers in different clock domains.
module ir.registers_two_clocks;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("RegistersTwoClocks");
    auto writeDomain = ClockDomain(top.addInput("writeClock", Scalar.clock));
    auto readDomain = ClockDomain(top.addInput("readClock", Scalar.clock),
        top.addInput("readReset", Scalar.boolean), ResetStyle.async);
    auto d = top.addInput("d", word);
    auto q = top.addOutput("q", word);

    auto written = top.addRegister("written", word, writeDomain);
    auto read = top.addRegister("read", word, readDomain, -1);
    written.driver = d;
    read.driver = written;
    q.driver = read;
    return design;
}

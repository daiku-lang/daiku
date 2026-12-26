/**
 * A feedback loop which contains a register in an instantiated component. This is not a
 * combinational loop.
 */
module ir.loop_through_register;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

/// A component which delays its input by one clock cycle.
private Component addStage(Design design)
{
    auto stage = design.addComponent("Stage");
    auto domain = stage.addClock();
    auto d = stage.addInput("d", word);
    auto q = stage.addOutput("q", word);
    auto data = stage.addRegister("data", word, domain, 0);
    data.driver = d;
    q.driver = data;
    return stage;
}

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("LoopThroughRegister");
    auto domain = top.addClock();
    auto stage = top.addInstance("stage", design.addStage());
    stage.input("clk").driver = domain.clock;
    stage.input("reset").driver = domain.reset;
    stage.input("d").driver = not(stage.output("q"));
    top.addOutput("q", word).driver = stage.output("q");
    return design;
}

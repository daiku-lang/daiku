/// A component which is instantiated twice. The component corresponds to a D type.
module ir.two_children;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

/// This class is only used to obtain a mangled type name.
private class Stage(uint width)
{
}

/// A component which delays its input by one clock cycle.
private Component addStage(Design design)
{
    auto stage = design.addComponent("Stage!8", (Stage!8).mangleof);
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
    auto top = design.addComponent("TwoChildren");
    auto domain = top.addClock();
    auto d = top.addInput("d", word);
    auto q = top.addOutput("q", word);

    auto stageComponent = design.addStage();
    auto first = top.addInstance("first", stageComponent);
    auto second = top.addInstance("second", stageComponent);
    foreach (stage; [first, second])
    {
        stage.input("clk").driver = domain.clock;
        stage.input("reset").driver = domain.reset;
    }
    first.input("d").driver = d;
    second.input("d").driver = first.output("q");
    q.driver = second.output("q");
    return design;
}

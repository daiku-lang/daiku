/// Registers with names which are reserved in SystemVerilog or used by CIRCT.
module ir.keywords;

import daiku.ir;
import daiku.mangle : keywords;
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
    auto top = design.addComponent("Keywords");
    auto domain = top.addClock();
    auto d = top.addInput("d", Scalar.bits(1));
    Value[] values;
    foreach (name; keywords ~ ["_GEN", "_stage_q"])
    {
        auto register = top.addRegister(name, Scalar.bits(1), domain);
        register.driver = d;
        values ~= register;
    }

    // CIRCT generates wires for expressions and outputs of instances which are used
    // multiple times.
    auto stage = top.addInstance("stage", design.addStage());
    stage.input("clk").driver = domain.clock;
    stage.input("reset").driver = domain.reset;
    stage.input("d").driver = replicate(d, 8);
    auto q = stage.output("q");
    auto sum = add(q, replicate(d, 8));
    values ~= [xor(sum, q), multiply(sum, sum)];

    auto joined = concat(values);
    top.addOutput("q", joined.type).driver = joined;
    return design;
}

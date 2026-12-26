/**
 * Names which are not valid in SystemVerilog. They must not conflict with names which only
 * differ in special characters.
 */
module ir.names;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

/// A component whose output is directly connected to its input.
private Component addLane(Design design)
{
    auto lane = design.addComponent("endmodule");
    auto a = lane.addInput("a", word);
    lane.addOutput("y", word).driver = a;
    return lane;
}

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("module");
    auto domain = top.addClock();
    auto valid = top.addInput("input.valid", Scalar.boolean);
    auto first = top.addInput("input.data[0]", word);
    auto second = top.addInput("input.data[1]", word);
    top.addOutput("output.valid", Scalar.boolean).driver = valid;

    Value value = first;
    foreach (name; ["input_data_0", "data[1][2]", "data$tmr0", "Dkdata"])
    {
        auto register = top.addRegister(name, word, domain);
        register.driver = value;
        value = register;
    }
    auto laneComponent = design.addLane();
    foreach (name; ["lanes[0]", "lanes[1]"])
    {
        auto lane = top.addInstance(name, laneComponent);
        lane.input("a").driver = value;
        value = lane.output("y");
    }
    top.addOutput("output.data[0]", word).driver = value;
    top.addOutput("output.data[1]", word).driver = top.addKeptWire("rx.last", second);
    return design;
}

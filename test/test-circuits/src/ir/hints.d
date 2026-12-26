/**
 * Local variables and assertions which have the same name as a register, a port or an
 * instance. The names of the latter must not be modified by CIRCT.
 */
module ir.hints;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Hints");
    auto domain = top.addClock();
    auto a = top.addInput("a", word);
    auto y = top.addOutput("y", word);

    /// The value is used twice, which causes CIRCT to generate a wire.
    Value local(string name, Value value)
    {
        auto sum = add(value, a);
        sum.name = name;
        return multiply(sum, sum);
    }

    auto value = local("a", local("child", local("count", local("GEN", local("rx.valid", a)))));

    // A local variable which is assigned three times
    foreach (_; 0 .. 3)
    {
        value = local("total", value);
    }
    top.addAssertion(domain, notEqual(value, 1), "count");
    top.addAssertion(domain, notEqual(value, 2), `say "child"`);
    auto wire = top.addWire("count", word);
    wire.driver = value;

    auto count = top.addRegister("count", word, domain);
    count.driver = wire;
    auto pass = design.addComponent("Pass");
    auto passed = pass.addInput("a", word);
    pass.addOutput("y", word).driver = passed;
    auto child = top.addInstance("child", pass);
    child.input("a").driver = count;
    y.driver = child.output("y");
    return design;
}

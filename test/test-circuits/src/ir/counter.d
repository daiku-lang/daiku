/// A counter with an enable input. It is simulated using the test bench in `counter.cpp`.
module ir.counter;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

/// This class is only used to obtain a mangled type name.
private class Counter(uint width)
{
}

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Counter!8", (Counter!8).mangleof);
    auto domain = top.addClock();
    auto enable = top.addInput("enable", Scalar.boolean);
    auto value = top.addOutput("value", word);
    auto wrap = top.addOutput("wrap", Scalar.boolean);

    auto count = top.addRegister("count", word, domain, 0);
    count.driver = mux(enable, add(count, 1), count);
    value.driver = count;
    wrap.driver = and(enable, equal(count, 255));
    return design;
}

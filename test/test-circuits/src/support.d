/// Functions which are used by multiple tests.
module support;

import daiku.ir;

/// Add a clock input `clk` and a reset input `reset`.
ClockDomain addClock(Component component, ResetStyle style = ResetStyle.sync)
{
    auto clock = component.addInput("clk", Scalar.clock);
    auto reset = component.addInput("reset", Scalar.boolean);
    return ClockDomain(clock, reset, style);
}

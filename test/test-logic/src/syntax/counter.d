/// The counter from the hardware examples. `counter.cpp` simulates it.
module syntax.counter;

import daiku;

/**
 * Counts up while `enable` is high. `wrap` is high in the cycle the counter is at its
 * maximum and about to wrap.
 */
@component class Counter(uint Width = 8)
{
    @port struct
    {
        // declared, then used implicitly
        @input  Clk clk;
        @input  Bool enable;

        // the output is the register
        @output @reg UInt!Width value;
        @output Bool wrap;
    }

    @logic override void update()
    {
        port.wrap = port.enable && (port.value == UInt!(Width).max);
        if (port.enable)
            port.value = addWrap(port.value, 1);
    }
}

Design build()
{
    auto design = elaborate!(Counter!8)();
    design.tops[0].externalName = "counter";
    return design;
}

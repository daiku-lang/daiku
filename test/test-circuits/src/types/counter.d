/// The counter from the hardware examples. `counter.cpp` simulates it.
module types.counter;

import daiku;
import daiku.core.hooks;

final class Counter(uint Width = 8) : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool enable;
        @output @reg UInt!Width value;
        @output Bool wrap;
    }

    Port port;

    override void update()
    {
        port.wrap = port.enable.opHardwareBinary!"&&"(
            port.value.opHardwareBinary!"=="(UInt!(Width).max));
        ifElse(port.enable, {
            port.value = addWrap(port.value, 1);
        });
    }
}

Design build()
{
    auto design = elaborate!(Counter!8)();
    design.tops[0].externalName = "counter";
    return design;
}

/**
 * Instances of other components, including an array of instances. Every component is only
 * built once.
 */
module types.children;

import daiku;
import daiku.ir : Design;

import types.counter : Counter;

final class Digits(uint Count) : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool enable;
        @output UInt!4[Count] digits;
        @output UInt!8 count;
    }

    Port port;

    Counter!4[Count] counters;
    Counter!8 cycles;

    override void update()
    {
        Bool carry = port.enable;
        foreach (index, counter; counters)
        {
            counter.port.clk = port.clk;
            counter.port.enable = carry;
            port.digits[index] = counter.port.value;
            carry = counter.port.wrap;
        }
        cycles.port.clk = port.clk;
        cycles.port.enable = true;
        port.count = cycles.port.value;
    }
}

Design build()
{
    return elaborate!(Digits!3)();
}

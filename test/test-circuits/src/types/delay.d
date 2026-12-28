/// A delay line, which is an array of registers.
module types.delay;

import daiku;
import daiku.core.hooks;

struct Sample
{
    Int!8 left;
    Int!8 right;
}

final class Delay(T, uint Stages) : Component
{
    struct Port
    {
        @input Clk clk;
        @input T data;
        @output T delayed;
    }

    Port port;

    @reg!noReset T[Stages] line;

    override void update()
    {
        assign(line[0], port.data);
        static foreach (i; 1 .. Stages)
        {
            assign(line[i], line[i - 1]);
        }
        assign(port.delayed, line[Stages - 1]);
    }
}

Design build()
{
    return elaborate!(Delay!(Sample, 3))();
}

/// An array of registers.
module syntax.delay;

import daiku;

/// A delay line. Data registers need no reset.
@component class Delay(T, uint Stages)
{
    @port struct
    {
        @input  Clk clk;
        @input  T input;
        @output T output;
    }

    @reg T[Stages] line = void;

    @logic override void update()
    {
        line[0] = port.input;
        static foreach (i; 1 .. Stages)
            // order does not matter: reads are stored values
            line[i] = line[i - 1];
        port.output = line[Stages - 1];
    }
}

Design build()
{
    return elaborate!(Delay!(UInt!8, 3))();
}

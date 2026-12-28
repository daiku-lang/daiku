/// Toggles an output at a fixed rate.
module syntax.blinky;

import daiku;

/// Toggles an LED at a fixed rate.
@component class Blinky(uint ClockHz = 100, uint BlinkHz = 2)
{
    enum Period = ClockHz / (2 * BlinkHz);
    alias Timer = UInt!(bitsFor(Period - 1));

    @port struct
    {
        @input  Clk clk;

        // one bit of data, not a condition
        @output Bits!1 led;
    }

    @reg Timer  timer;
    @reg Bits!1 level;

    @logic override void update()
    {
        if (timer == Period - 1)
        {
            timer = 0;
            level = ~level;
        }
        else
        {
            timer = addWrap(timer, 1);
        }
        port.led = level;
    }
}

Design build()
{
    auto design = elaborate!(Blinky!())();
    design.tops[0].externalName = "blinky";
    return design;
}

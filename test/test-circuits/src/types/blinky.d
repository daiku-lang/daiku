/// A timer which toggles an output, using a width which is computed from the parameters.
module types.blinky;

import daiku;
import daiku.core.hooks;

final class Blinky(uint ClockHz = 12_000_000, uint BlinkHz = 2) : Component
{
    enum Period = ClockHz / (2 * BlinkHz);
    alias Timer = UInt!(bitsFor(Period - 1));

    struct Port
    {
        @input Clk clk;
        @output Bits!1 led;
    }

    Port port;

    @reg Timer timer;
    @reg Bits!1 level;

    override void update()
    {
        ifElse(timer.opHardwareBinary!"=="(Period - 1), {
            timer = 0;
            level = ~level;
        }, {
            timer = addWrap(timer, 1);
        });
        port.led = level;
    }
}

Design build()
{
    return elaborate!(Blinky!())();
}

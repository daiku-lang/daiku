/// A receiver with a state machine. `uart.cpp` simulates it.
module syntax.uart;

import daiku;

@component class UartReceiver(uint ClockHz, uint Baud = 115_200)
{
    // clock cycles per bit
    enum Period = ClockHz / Baud;
    static assert(Period >= 8, "clock is too slow for this baud rate");

    alias Timer = UInt!(bitsFor(Period - 1));
    enum State : Bits!2 { idle, start, bits, stop }

    @port struct
    {
        @input  Clk clk;

        // asynchronous to our clock
        @input  Bits!1 rx;
        @output @reg Bits!8 data = void;

        // high for one cycle per byte
        @output @reg Bool valid;

        // the stop bit was low
        @output @reg Bool framingError;
    }

    // the line idles high
    @reg Bits!2 sync = 0b11;
    @reg State  state;
    @reg Timer  timer;
    @reg UInt!3 index;
    @reg Bits!8 shift = void;

    @logic override void update()
    {
        // two flops against metastability
        sync = port.rx ~ sync[1];
        Bool line = sync[0] == 1;

        // defaults; a state below may override
        port.valid        = false;
        port.framingError = false;

        Bool tick = timer == 0;
        if (!tick)
            timer = subWrap(timer, 1);

        final switch (state)
        {
            case State.idle:
                // start bit begins
                if (!line)
                {
                    timer = Period / 2;
                    state = State.start;
                }
                break;

            case State.start:
                // middle of the start bit
                if (tick)
                {
                    timer = Period - 1;
                    index = 0;
                    if (line)
                        // high again: it was a glitch
                        state = State.idle;
                    else
                        state = State.bits;
                }
                break;

            case State.bits:
                // middle of a data bit
                if (tick)
                {
                    // least significant bit first
                    shift = sync[0] ~ shift[1 .. 8];
                    timer = Period - 1;
                    index = addWrap(index, 1);

                    // reads the stored index
                    if (index == 7)
                        state = State.stop;
                }
                break;

            case State.stop:
                // middle of the stop bit
                if (tick)
                {
                    port.data         = shift;
                    port.valid        = line;
                    port.framingError = !line;
                    state             = State.idle;
                }
                break;
        }
    }
}

Design build()
{
    auto design = elaborate!(UartReceiver!(160, 10))();
    design.tops[0].externalName = "uart";
    return design;
}

/// The shift register from the hardware examples. `lfsr.cpp` simulates it.
module syntax.lfsr;

import daiku;

/// A Fibonacci shift register. `Steps` gives several shifts per clock.
@component class Lfsr(uint Width, ulong Taps, uint Steps = 1)
{
    alias State = Bits!Width;

    static assert(Taps >> Width == 0, "the tap mask is wider than the register");
    static if (Width <= 16)
        static assert(period(Width, Taps) == (1UL << Width) - 1, "the taps are not maximal length");

    @port struct
    {
        @input  Clk clk;
        @input  Bool enable;
        @output State value;
    }

    // any value except zero
    @reg State state = 1;

    @logic static State step(State s)
    {
        // Bits!1
        auto feedback = reduce!"^"(s & Taps);

        // shift right, feedback on top
        return feedback ~ s[1 .. $];
    }

    @logic override void update()
    {
        State next = state;
        static foreach (i; 0 .. Steps)
            next = step(next);

        if (port.enable)
            state = next;
        port.value = state;
    }
}

/// Plain D model, used only for the compile-time check above.
ulong period(uint width, ulong taps)
{
    ulong s = 1, count = 0;
    do
    {
        ulong parity = 0;
        foreach (b; 0 .. width)
            parity ^= (s & taps) >> b & 1;
        s = s >> 1 | parity << (width - 1);
        count++;
    }
    while (s != 1);
    return count;
}

/// Two registers with the same sequence. One of them performs three steps at once.
@component class Generators
{
    @port struct
    {
        @input  Clk clk;
        @input  Bool enable;
        @output Bits!16 serial;
        @output Bits!16 parallel;
    }

    Lfsr!(16, 0x002D) single;
    Lfsr!(16, 0x002D, 3) triple;

    @logic override void update()
    {
        single.clk = port.clk;
        single.enable = port.enable;
        triple.clk = port.clk;
        triple.enable = port.enable;
        port.serial = single.value;
        port.parallel = triple.value;
    }
}

Design build()
{
    auto design = elaborate!Generators();
    design.tops[0].externalName = "generators";
    return design;
}

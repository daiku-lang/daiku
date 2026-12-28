/// All forms of registers.
module syntax.register_forms;

import daiku;

@component class RegisterForms
{
    @port struct
    {
        @input  Clk clk;
        @input  UInt!8 input;

        // an output that is a register
        @output @reg UInt!8 registered;
        @output UInt!8 sum;
    }

    // reset to 0
    @reg UInt!8 a;

    // reset to 5
    @reg UInt!8 b = 5;

    // starts at 5; a reset during operation keeps it
    @reg!initOnly UInt!8 c = 5;

    // no defined value; random in simulation
    @reg UInt!8 d = void;

    @logic override void update()
    {
        a = port.input;

        // reads the stored value of a, not port.input
        b = a;
        c = b;
        d = c;

        // readable below, because it is a register
        port.registered = d;
        port.sum = addWrap(port.registered, a);
    }
}

Design build()
{
    return elaborate!(RegisterForms)();
}

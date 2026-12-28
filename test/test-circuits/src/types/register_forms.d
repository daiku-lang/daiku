/// All forms of registers, including a struct and an output.
module types.register_forms;

import daiku;
import daiku.core.hooks;

struct Pair
{
    UInt!8 number = 3;
    Bool flag = true;
}

final class RegisterForms : Component
{
    struct Port
    {
        @input Clk clk;
        @input UInt!8 data;
        @output @reg UInt!8 registered = 7;
        @output @reg Pair pair;
        @output UInt!8 sum;
    }

    Port port;

    @reg UInt!8 a;
    @reg UInt!8 b = 5;
    @reg!initOnly UInt!8 c = 5;
    @reg!noReset UInt!8 d;
    @reg Pair state;

    override void update()
    {
        a = port.data;
        // Reads the stored value of a.
        b = a;
        c = b;
        d = c;
        port.registered = d;
        port.sum = addWrap(port.registered, a);

        state.number = d;
        state.flag = d.opHardwareBinary!"=="(0);
        assign(port.pair, state);
    }
}

Design build()
{
    return elaborate!RegisterForms(ResetStyle.async);
}

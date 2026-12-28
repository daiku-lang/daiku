/**
 * Copies of registers and ports. Assigning to a copy must not affect the register. The value
 * 100 is only assigned to copies.
 */
module types.copies;

import daiku;
import daiku.core.hooks;

struct Pair
{
    UInt!8 left;
    Bool right;
}

UInt!8 change(UInt!8 x)
{
    x = 100;
    return x;
}

void readOnly(ref UInt!8 x)
{
    auto copy = x;
    copy = 100;
}

final class Copies : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool s;
        @output UInt!8 y;
    }

    Port port;

    @reg UInt!8 r;
    @reg UInt!8 q;
    @reg UInt!8[2] line;
    @reg Pair pair;

    UInt!8 byValue()
    {
        return r;
    }

    ref UInt!8 byReference()
    {
        return r;
    }

    override void update()
    {
        r = 1;
        q = 2;
        line[0] = 3;
        line[1] = 4;
        pair.left = 5;
        pair.right = port.s;

        auto a = r;
        a = 100;
        auto b = byValue();
        b = 100;
        auto c = byReference();
        c = 100;
        byValue() = 100;
        foreach (element; line)
        {
            element = 100;
        }
        foreach (index, element; line)
        {
            element = 100;
        }
        auto d = true ? r : q;
        d = 100;
        const e = r;
        auto f = change(r);
        f = 100;
        auto g = [r, q];
        g[0] = 100;
        auto h = pair;
        h.left = 100;
        auto i = (() => r)();
        i = 100;
        UInt!8[2] j = line;
        j[0] = 100;
        auto k = Pair(r, port.s);
        k.left = 100;
        UInt!8 l;
        l = r;
        l = 100;
        readOnly(r);
        ifElse(port.s, {
            auto m = r;
            m = 100;
        });
        auto n = port;
        n.s = false;

        port.y = r;
    }
}

Design build()
{
    return elaborate!Copies();
}

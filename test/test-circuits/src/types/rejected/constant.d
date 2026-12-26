/// Constants which can not be represented by the type.
module types.rejected.constant;

import daiku;
import daiku.ir : Design;

final class Constant : Component
{
    struct Port
    {
        @input UInt!8 a;
        @output UInt!8 y;
        @output UInt!9 z;
        @output Bool equal;
    }

    Port port;

    override void update()
    {
        port.y = 256;
        port.z = port.a
            + 300;
        port.equal = eq(port.a, -1);
    }
}

Design build()
{
    return elaborate!Constant();
}

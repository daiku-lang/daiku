/**
 * Numbers which can not be represented by the type.
 *
 * The Daiku compiler already rejects such constants at compile time. This test therefore uses
 * variables.
 */
module types.rejected.constant;

import daiku;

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
        int tooLarge = 256;
        int negative = -1;
        port.y = tooLarge;
        port.z = port.a
            + tooLarge;
        port.equal = port.a.opHardwareBinary!"=="(negative);
    }
}

Design build()
{
    return elaborate!Constant();
}

/// Assignments to inputs and reads of outputs.
module types.rejected.directions;

import daiku;

final class Directions : Component
{
    struct Port
    {
        @input Bool a;
        @output Bool x;
        @output Bool y;
    }

    Port port;

    override void update()
    {
        port.a = true;
        port.x = port.a;
        port.y = port.x.opHardwareUnary!"!"();
    }
}

Design build()
{
    return elaborate!Directions();
}

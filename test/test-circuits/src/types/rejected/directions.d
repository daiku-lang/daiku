/// Assignments to inputs and reads of outputs.
module types.rejected.directions;

import daiku;
import daiku.ir : Design;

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
        port.y = not(port.x);
    }
}

Design build()
{
    return elaborate!Directions();
}

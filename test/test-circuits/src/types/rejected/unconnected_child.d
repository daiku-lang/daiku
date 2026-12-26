/// An input of an instance which is not connected, and one which is connected twice.
module types.rejected.unconnected_child;

import daiku;
import daiku.ir : Design;

final class Gate : Component
{
    struct Port
    {
        @input Bool a;
        @input Bool b;
        @output Bool y;
    }

    Port port;

    override void update()
    {
        port.y = and(port.a, port.b);
    }
}

final class UnconnectedChild : Component
{
    struct Port
    {
        @input Bool a;
        @output Bool y;
    }

    Port port;

    Gate gate;

    override void update()
    {
        gate.port.a = port.a;
        gate.port.a = true;
        port.y = gate.port.y;
    }
}

Design build()
{
    return elaborate!UnconnectedChild();
}

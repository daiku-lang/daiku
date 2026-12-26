/// A ready signal which depends on itself, as it is read by a function of the bundle.
module types.rejected.handshake_loop;

import daiku;
import daiku.ir : Design;

import types.bundle_functions : Stream;

final class HandshakeLoop : Component
{
    struct Port
    {
        @input Stream!(UInt!8) source;
    }

    Port port;

    override void update()
    {
        port.source.ready = not(port.source.fire());
    }
}

Design build()
{
    return elaborate!HandshakeLoop();
}

/// Values which are not defined in some cases.
module syntax.undefined;

import daiku;

struct Request
{
    UInt!8  address;
    Bits!8  data;
    Bool    write;
}

/// Selects one of two sources. The outputs have no meaning if there is no request.
@component class Arbiter
{
    @port struct
    {
        @input  Bool read;
        @input  Bool write;
        @input  UInt!8 address;
        @input  Bits!8 data;
        @output Bool valid;
        @output Request request;
    }

    @logic override void update()
    {
        Request request = Request(port.address, port.data, port.write);
        // don't care on a read
        if (!port.write)
            request.data = void;

        port.valid = port.read || port.write;
        if (port.read || port.write)
            port.request = request;
        else
            // counts as an assignment, so the port is driven on every path
            port.request = void;
    }
}

Design build()
{
    return elaborate!Arbiter();
}

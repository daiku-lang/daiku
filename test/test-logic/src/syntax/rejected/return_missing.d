/// A function which does not return a value in every case.
module syntax.rejected.return_missing;

import daiku;

@logic UInt!8 incomplete(Bool a, Bool b, UInt!8 value)
{
    if (a)
        return value;
    else if (b)
        return 5;
}

@component class ReturnMissing
{
    @port struct
    {
        @input  Bool a;
        @input  Bool b;
        @input  UInt!8 value;
        @output UInt!8 result;
    }

    @logic override void update()
    {
        port.result = incomplete(port.a, port.b, port.value);
    }
}

Design build()
{
    return elaborate!ReturnMissing();
}

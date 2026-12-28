/// A register and a port which are assigned after a conditional `return`.
module syntax.rejected.return_and_assign;

import daiku;

@component class ReturnAndAssign
{
    @port struct
    {
        @input  Clk clk;
        @input  Bool stop;
        @input  UInt!8 a;
        @output UInt!8 b;
    }

    @reg UInt!8 register;

    @logic void assign()
    {
        register = port.a;
    }

    @logic override void update()
    {
        if (port.stop)
            return;
        port.b = port.a;

        // Also detected in functions.
        assign();
    }
}

Design build()
{
    return elaborate!ReturnAndAssign();
}

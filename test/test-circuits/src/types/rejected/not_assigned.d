/// Outputs, registers and variables which are not assigned in every case.
module types.rejected.not_assigned;

import daiku;
import daiku.core.hooks;

final class NotAssigned : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool s;
        @output Bool never;
        @output Bool sometimes;
        @output UInt!4[2] array;
    }

    Port port;

    @reg UInt!8 forgotten;

    override void update()
    {
        ifElse(port.s, {
            port.sometimes = true;
        });

        UInt!4 variable;
        port.array[0] = variable;
        ifElse(port.s, {
            variable = 1;
        });
        port.array[1] = addWrap(
            variable,
            1);
    }
}

Design build()
{
    return elaborate!NotAssigned();
}

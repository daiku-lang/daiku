/**
 * Structs and arrays which are assigned using the operator. This can not be supported in D, but
 * must not lead to an incorrect circuit.
 */
module types.rejected.aggregate_assignment;

import daiku;
import daiku.ir : Design;

struct Pair
{
    UInt!4 left;
    UInt!4 right;
}

final class AggregateAssignment : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool s;
        @input UInt!4[2] a;
        @output UInt!4[2] y;
    }

    Port port;

    @reg UInt!4[2] line;
    @reg Pair pair;

    override void update()
    {
        line = port.a;
        pair = Pair(port.a[0], port.a[1]);

        UInt!4[2] local;
        local.assign(port.a);
        when(port.s, {
            local = line;
        });
        port.y.assign(local);

        // A copy of a register which is stored in an array is not a register.
        local = line;
        local[0] = 5;
    }
}

Design build()
{
    return elaborate!AggregateAssignment();
}

/// Local variables which are assigned in branches.
module types.locals;

import daiku;
import daiku.core.hooks;

struct Result
{
    UInt!8 value;
    Bool valid;
}

/// Returns the larger number. Uses a variable which has no initial value.
UInt!8 maximum(UInt!8 a, UInt!8 b)
{
    UInt!8 result;
    ifElse(a.opHardwareBinary!">"(b), {
        result = a;
    }, {
        result = b;
    });
    return result;
}

final class Locals : Component
{
    struct Port
    {
        @input UInt!8 a;
        @input UInt!8 b;
        @input Bool s;
        @input Bool t;
        @output UInt!8 nested;
        @output UInt!8 larger;
        @output Result result;
        @output UInt!8[2] swapped;
    }

    Port port;

    override void update()
    {
        UInt!8 next = port.a;
        ifElse(port.s, {
            next = addWrap(next, 1);
            UInt!8 inner = next;
            ifElse(port.t, {
                inner = port.b;
            });
            next = addWrap(inner, 1);
        }, {
            ifElse(port.t, {
                next = 9;
            });
        });
        port.nested = next;

        port.larger = maximum(port.a, port.b);

        Result result = Result(UInt!8(4), Bool(false));
        ifElse(port.t, {
            result.value = port.a;
            result.valid = true;
        });
        assign(port.result,
            select(port.s, result, Result(port.b, port.t)));

        UInt!8[2] pair;
        pair[0] = port.a;
        pair[1] = port.b;
        ifElse(port.s, {
            // The operator can not be used here, as it is not called for arrays.
            UInt!8[2] reversed;
            reversed[0] = pair[1];
            reversed[1] = pair[0];
            assign(pair, reversed);
        });
        assign(port.swapped, pair);
    }
}

Design build()
{
    auto design = elaborate!Locals();
    design.tops[0].externalName = "locals";
    return design;
}

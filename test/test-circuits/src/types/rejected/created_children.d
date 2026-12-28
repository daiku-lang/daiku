/// Children which are not created correctly.
module types.rejected.created_children;

import daiku;
import daiku.core.hooks;

final class Inverter : Component
{
    struct Port
    {
        @input Bool a;
        @output Bool y;
    }

    Port port;

    mixin ComponentMembers;

    override void update()
    {
        port.y = port.a.opHardwareUnary!"!"();
    }
}

final class CreatedChildren : Component
{
    struct Port
    {
        @input Bool a;
    }

    Port port;

    Inverter replaced;
    @noInit Inverter missing;
    @noInit Inverter usedTooEarly;
    @noInit Inverter original;
    @noInit Inverter copy;
    @noInit Inverter conditional;

    override void update()
    {
        replaced = new Inverter();
        replaced.port.a = port.a;

        usedTooEarly.port.a = port.a;
        Bool value = usedTooEarly.port.y;
        usedTooEarly = new Inverter();
        usedTooEarly.port.a = value;

        original = new Inverter();
        original.port.a = port.a;
        copy = original;

        // This instance is not assigned to a child.
        auto local = new Inverter();
        local.port.a = port.a;

        ifElse(port.a, {
            conditional = new Inverter();
        });
        conditional.port.a = port.a;
    }
}

Design build()
{
    return elaborate!CreatedChildren();
}

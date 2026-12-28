/// A register of an instance which is used from outside of the component.
module types.rejected.child_register;

import daiku;

final class Inner : Component
{
    struct Port
    {
        @input Clk clk;
        @output Bool y;
    }

    Port port;

    @reg Bool state;

    override void update()
    {
        state = state.opHardwareUnary!"!"();
        port.y = state;
    }
}

final class ChildRegister : Component
{
    struct Port
    {
        @input Clk clk;
        @output Bool y;
    }

    Port port;

    Inner inner;

    override void update()
    {
        inner.port.clk = port.clk;
        port.y = inner.state.opHardwareUnary!"!"();
        inner.state = true;
    }
}

Design build()
{
    return elaborate!ChildRegister();
}

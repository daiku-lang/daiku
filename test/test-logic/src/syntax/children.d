/**
 * Children which are created automatically or in `update`, and components which implement an
 * interface. `children.cpp` simulates it.
 */
module syntax.children;

import daiku;
import syntax.counter : Counter;

@component abstract class Arbiter(uint Count)
{
    @port struct
    {
        @input  Clk clk;
        @input  Bits!Count request;
        @output Bits!Count grant;
    }
}

@component class FixedPriority(uint Count) : Arbiter!Count
{
    @logic override void update()
    {
        Bits!Count grant = 0;
        Bool taken = false;
        static foreach (i; 0 .. Count)
        {{
            Bool wants = port.request[i] == 1;

            // a compile-time constant, one bit set
            if (wants && !taken)
                grant = 1 << i;
            taken = taken || wants;
        }}
        port.grant = grant;
        ensure(taken == (grant != 0), "there is a grant if there is a request");
    }
}

/// The last input which was granted has the lowest priority.
@component class RoundRobin(uint Count) : Arbiter!Count
{
    // the bits above the last grant
    @reg Bits!Count allowed;

    FixedPriority!Count preferred;
    FixedPriority!Count others;

    @logic override void update()
    {
        preferred.connect(clk: port.clk, request: port.request & allowed);
        others.connect(clk: port.clk, request: port.request);

        Bits!Count grant = (preferred.grant != 0) ? preferred.grant : others.grant;
        port.grant = grant;

        if (grant != 0)
        {
            Bits!Count above = 0;
            Bool found = false;
            static foreach (i; 0 .. Count)
            {{
                if (found)
                    above = above | (1 << i);
                found = found || (grant[i] == 1);
            }}
            allowed = above;
        }
    }
}

@component class Bus(Arb : Arbiter!4 = FixedPriority!4)
{
    @port struct
    {
        @input  Clk clk;
        @input  Bits!4 request;
        @output Bits!4 grant;
    }

    // instantiated automatically
    Arb arbiter;

    @logic override void update()
    {
        arbiter.connect(clk: port.clk, request: port.request, grant: port.grant);
    }
}

enum Policy { fixed, roundRobin }

/// A generator: plain D, returns a component.
Arbiter!4 makeArbiter(Policy policy)
{
    final switch (policy)
    {
        case Policy.fixed:      return new FixedPriority!4();
        case Policy.roundRobin: return new RoundRobin!4();
    }
}

@component class Soc
{
    @port struct
    {
        @input  Clk clk;
        @input  Bool start;
        @input  Bits!4 request;
        @output Bits!4 grant;
        @output UInt!9 total;
    }

    // instantiated automatically
    Counter!8 a;

    // created in update()
    @noInit Counter!8 b;

    // declared by its interface, so it is also created in update()
    Arbiter!4 arb;

    @logic override void update()
    {
        // connect by assignment
        a.enable = port.start;
        a.connect(clk: port.clk);

        // connect by name
        b = new Counter!8();
        b.connect(clk: port.clk, enable: port.start);

        arb = makeArbiter(Policy.roundRobin);
        arb.connect(clk: port.clk, request: port.request);

        port.grant = arb.grant;
        port.total = a.value + b.value;
    }
}

/// A pass which does not modify the component.
T unchanged(T)(T component)
{
    return component;
}

@component class Children
{
    @port struct
    {
        @input  Clk clk;
        @input  Bool start;
        @input  Bits!4 request;
        @output Bits!4 fixed;
        @output Bits!4 fair;
        @output @reg Bits!4 registered;
        @output UInt!9 total;
    }

    Bus!() bus;
    Soc soc;

    @logic override void update()
    {
        soc = unchanged(soc);
        soc.connect(clk: port.clk, start: port.start, request: port.request, total: port.total);
        port.fair = soc.grant;

        // A local variable can also be the sink of an output.
        Bits!4 fixed;
        bus.connect(clk: port.clk, request: port.request, grant: fixed);
        port.fixed = fixed;
        port.registered = fixed;
    }
}

Design build()
{
    auto design = elaborate!Children();
    design.tops[0].externalName = "children";
    return design;
}

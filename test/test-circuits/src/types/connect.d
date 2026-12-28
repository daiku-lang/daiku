/**
 * Children which are created in `update` and connected using `connect`. The compiler usually adds
 * the mixin to every component.
 */
module types.connect;

import daiku;
import daiku.core.hooks;

struct Stream
{
    @output UInt!4 data;
    @input Bool ready;
}

struct Pair
{
    UInt!4 first;
    Bool second;
}

abstract class Interface : Component
{
    struct Port
    {
        @input Clk clk;
        @input UInt!4 a;
        @input Pair pair;
        @input Stream[2] streams;
        @output UInt!4 sum;
        @output Stream forwarded;
    }

    Port port;

    mixin ComponentMembers;
}

final class Add : Interface
{
    @reg UInt!4 last;

    mixin ComponentMembers;

    override void update()
    {
        last = port.a;
        port.sum = addWrap(last, port.pair.first);
        port.streams[0].ready = port.forwarded.ready;
        port.streams[1].ready = port.pair.second;
        port.forwarded.data = addWrap(port.streams[0].data, port.streams[1].data);
    }
}

final class Subtract : Interface
{
    mixin ComponentMembers;

    override void update()
    {
        port.sum = subWrap(port.a, port.pair.first);
        port.streams[0].ready = true;
        port.streams[1].ready = true;
        port.forwarded.data = port.streams[1].data;
    }
}

/// A function which selects the implementation while the circuit is built.
Interface choose(int operation)
{
    return operation == 0 ? new Add() : new Subtract();
}

/// A pass which returns the same object.
T unchanged(T)(T component)
{
    return component;
}

final class Connect : Component
{
    struct Port
    {
        @input Clk clk;
        @input UInt!4 a;
        @input Pair pair;
        @input Stream[2] streams;
        @output UInt!4[2] sums;
        @output @reg UInt!4 registered;
        @output Stream forwarded;
    }

    Port port;

    // Created automatically, as the type is not abstract.
    Add automatic;

    @noInit Subtract later;
    Interface[2] selected;

    override void update()
    {
        automatic = unchanged(automatic);
        automatic.connect(clk: port.clk, a: port.a, pair: port.pair, streams: port.streams,
            forwarded: port.forwarded);
        automatic.connect(sum: port.registered);

        later = new Subtract();
        later.port.a = port.a;
        UInt!4 local;
        later.connect(clk: port.clk, pair: Pair(UInt!4(3), Bool(true)), sum: local);

        foreach (index, ref child; selected)
        {
            child = choose(cast(int) index);
            child.connect(clk: port.clk, a: local, pair: port.pair, sum: port.sums[index]);
        }
        foreach (child; [cast(Interface) later, selected[0], selected[1]])
        {
            foreach (ref stream; child.port.streams)
            {
                stream.data = 1;
            }
            child.port.forwarded.ready = true;
        }
    }
}

Design build()
{
    auto design = elaborate!Connect();
    design.tops[0].externalName = "connect";
    return design;
}

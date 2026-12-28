/// The skid buffer from the hardware examples. `skid_buffer.cpp` simulates it.
module syntax.skid_buffer;

import daiku;

@port struct Stream(T)
{
    @output T    data;
    @output Bool valid;
    @input  Bool ready;

    /// A bundle may carry combinational helpers.
    @logic Bool fire() => valid && ready;
}

/// Registers a stream in both directions. One cycle of delay, full throughput.
@component class SkidBuffer(T)
{
    @port struct
    {
        @input  Clk clk;
        @input  Stream!T source;
        @output Stream!T sink;
    }

    // the output register holds a word
    @reg Bool valid;
    @reg T    data = void;

    // the spare register holds a word
    @reg Bool spare;
    @reg T    held = void;

    @logic override void update()
    {
        port.source.ready = !spare;
        port.sink.valid = valid;
        port.sink.data  = data;

        Bool accept  = port.source.valid && !spare;

        // the output register is free
        Bool advance = !valid || port.sink.ready;

        if (advance)
        {
            if (spare)
            {
                // drain the spare first
                data  = held;
                valid = true;
                spare = false;
            }
            else if (accept)
            {
                data  = port.source.data;
                valid = true;
            }
            else
            {
                valid = false;
            }
        }
        else if (accept)
        {
            // stalled: catch the word in flight
            held  = port.source.data;
            spare = true;
        }
    }
}

/// Two buffers which are connected to each other.
@component class Pipeline
{
    @port struct
    {
        @input  Clk clk;
        @input  Stream!(UInt!16) source;
        @output Stream!(UInt!16) sink;
    }

    SkidBuffer!(UInt!16) first;
    SkidBuffer!(UInt!16) second;

    @logic override void update()
    {
        first.clk     = port.clk;
        second.clk    = port.clk;
        first.source  = port.source;
        second.source = first.sink;
        port.sink     = second.sink;
    }
}

Design build()
{
    auto design = elaborate!(Pipeline)();
    design.tops[0].externalName = "pipeline";
    return design;
}

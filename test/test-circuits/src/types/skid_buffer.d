/// The skid buffer from the hardware examples. `skid_buffer.cpp` simulates it.
module types.skid_buffer;

import daiku;
import daiku.ir : Design;

struct Stream(T)
{
    @output T data;
    @output Bool valid;
    @input Bool ready;
}

/// Registers a stream in both directions. One cycle of delay, full throughput.
final class SkidBuffer(T) : Component
{
    struct Port
    {
        @input Clk clk;
        @input Stream!T source;
        @output Stream!T sink;
    }

    Port port;

    // The output register contains a word.
    @reg Bool valid;
    @reg!noReset T data;

    // The spare register contains a word.
    @reg Bool spare;
    @reg!noReset T held;

    override void update()
    {
        port.source.ready = not(spare);
        port.sink.valid = valid;
        port.sink.data = data;

        Bool accept = and(port.source.valid, not(spare));

        // The output register is free.
        Bool advance = or(not(valid), port.sink.ready);

        when(advance, {
            when(spare, {
                data = held;
                valid = true;
                spare = false;
            }, {
                when(accept, {
                    data = port.source.data;
                    valid = true;
                }, {
                    valid = false;
                });
            });
        }, {
            when(accept, {
                held = port.source.data;
                spare = true;
            });
        });

        ensure(or(not(spare), valid), "the spare register is only used if the output is full");
    }
}

/// Two buffers which are connected to each other.
final class Pipeline : Component
{
    struct Port
    {
        @input Clk clk;
        @input Stream!(UInt!16) source;
        @output Stream!(UInt!16) sink;
    }

    Port port;

    SkidBuffer!(UInt!16)[2] stages;

    override void update()
    {
        foreach (stage; stages)
        {
            stage.port.clk = port.clk;
        }
        stages[0].port.source.connect(port.source);
        stages[1].port.source.connect(stages[0].port.sink);
        port.sink.connect(stages[1].port.sink);
    }
}

Design build()
{
    auto design = elaborate!Pipeline();
    design.tops[0].externalName = "pipeline";
    return design;
}

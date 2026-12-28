/**
 * Functions of a bundle, which can be used by the producer, by the consumer and by the component
 * which connects them.
 */
module types.bundle_functions;

import daiku;
import daiku.core.hooks;

struct Stream(T)
{
    @output T data;
    @output Bool valid;
    @input Bool ready;

    /// Returns true if data is transferred at the next clock edge.
    Bool fire()
    {
        return valid.opHardwareBinary!"&&"(ready);
    }
}

/// Produces consecutive numbers.
final class Producer : Component
{
    struct Port
    {
        @input Clk clk;
        @output Stream!(UInt!8) numbers;
    }

    Port port;

    @reg UInt!8 next;

    override void update()
    {
        ifElse(port.numbers.fire(), {
            next = addWrap(next, 1);
        });
        // Assigned after the function is called.
        port.numbers.data = next;
        port.numbers.valid = next.opHardwareSlice!(0, 2)().opHardwareBinary!"!="(3);
        ifElse(next.opHardwareSlice!(0, 2)().opHardwareBinary!"=="(3), {
            next = addWrap(next, 1);
        });
    }
}

/// Computes the sum of all numbers.
final class Consumer : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool enable;
        @input Stream!(UInt!8) numbers;
        @output @reg UInt!8 sum;
    }

    Port port;

    override void update()
    {
        port.numbers.ready = port.enable;
        ifElse(port.numbers.fire(), {
            port.sum = addWrap(port.sum, port.numbers.data);
        });
    }
}

final class BundleFunctions : Component
{
    struct Port
    {
        @input Clk clk;
        @input Bool enable;
        @output UInt!8 sum;
        @output @reg UInt!8 count;
    }

    Port port;

    Producer producer;
    Consumer consumer;

    override void update()
    {
        producer.port.clk = port.clk;
        consumer.port.clk = port.clk;
        consumer.port.enable = port.enable;
        ifElse(consumer.port.numbers.fire(), {
            port.count = addWrap(port.count, 1);
        });
        assign(consumer.port.numbers, producer.port.numbers);
        port.sum = consumer.port.sum;
    }
}

Design build()
{
    auto design = elaborate!BundleFunctions();
    design.tops[0].externalName = "bundle_functions";
    return design;
}

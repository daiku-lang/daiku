/**
 * Functions of a bundle, which can be used by the producer, by the consumer and by the component
 * which connects them.
 */
module types.bundle_functions;

import daiku;
import daiku.ir : Design;

struct Stream(T)
{
    @output T data;
    @output Bool valid;
    @input Bool ready;

    /// Returns true if data is transferred at the next clock edge.
    Bool fire()
    {
        return and(valid, ready);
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
        when(port.numbers.fire(), {
            next = addWrap(next, 1);
        });
        // Assigned after the function is called.
        port.numbers.data = next;
        port.numbers.valid = ne(next.slice!(0, 2), 3);
        when(eq(next.slice!(0, 2), 3), {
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
        when(port.numbers.fire(), {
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
        when(consumer.port.numbers.fire(), {
            port.count = addWrap(port.count, 1);
        });
        consumer.port.numbers.connect(producer.port.numbers);
        port.sum = consumer.port.sum;
    }
}

Design build()
{
    auto design = elaborate!BundleFunctions();
    design.tops[0].externalName = "bundle_functions";
    return design;
}

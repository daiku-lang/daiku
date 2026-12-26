/**
 * Conditional assignments to a register, where the last one takes precedence, and an output
 * which is driven in every case.
 * ---
 * if (port.load) count = port.start;
 * if (port.clear) count = 0;
 * port.value = count;
 *
 * if (port.clear) port.source = 0;
 * else if (port.load) port.source = 1;
 * else port.source = 2;
 * ---
 */
module glue.conditional;

import daiku.glue;
import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Conditional", (top)
    {
        auto domain = top.addClock();
        auto load = top.addInput("load", Scalar.boolean);
        auto clear = top.addInput("clear", Scalar.boolean);
        auto start = top.addInput("start", word);
        auto value = top.addOutput("value", word);
        auto source = top.addOutput("source", Scalar.bits(2));

        auto count = top.addRegister("count", word, domain, 0);
        when(load, {
            drive(count, start);
        });
        when(clear, {
            drive(count, constant(word, 0));
        });
        drive(value, count);

        when(clear, {
            drive(source, constant(source.type, 0));
        }, {
            when(load, {
                drive(source, constant(source.type, 1));
            }, {
                drive(source, constant(source.type, 2));
            });
        });
    }).design;
}

/**
 * An output which is not driven if both conditions are false.
 * ---
 * if (port.s) port.y = 1;
 * else if (port.t) port.y = 2;
 * ---
 */
module glue.rejected.output_without_inner_else;

import daiku.glue;
import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Bad", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        auto t = top.addInput("t", Scalar.boolean);
        auto y = top.addOutput("y", word);
        when(s, {
            drive(y, constant(word, 1));
        }, {
            when(t, {
                drive(y, constant(word, 2));
            });
        });
    }).design;
}

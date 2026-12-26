/**
 * An output which is only driven if a condition is satisfied.
 * ---
 * if (port.s) port.y = 1;
 * ---
 */
module glue.rejected.output_without_else;

import daiku.glue;
import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Bad", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        auto y = top.addOutput("y", word);
        when(s, {
            drive(y, constant(word, 1));
        });
    }).design;
}

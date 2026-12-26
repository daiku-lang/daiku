/**
 * A register which is used, but never assigned.
 * ---
 * @reg UInt!8 count;
 *
 * port.value = count;
 * ---
 */
module glue.rejected.register_never_assigned;

import daiku.glue;
import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Bad", (top)
    {
        auto count = top.addRegister("count", word, top.addClock(), 0);
        drive(top.addOutput("value", word), count);
    }).design;
}

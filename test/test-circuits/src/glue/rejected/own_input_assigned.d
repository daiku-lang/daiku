/**
 * An assignment to an input of the current component.
 * ---
 * port.a = 0;
 * ---
 */
module glue.rejected.own_input_assigned;

import daiku.glue;
import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Bad", (top)
    {
        auto a = top.addInput("a", word);
        drive(a, constant(word, 0));
    }).design;
}

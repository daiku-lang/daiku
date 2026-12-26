/// An instance which is created in a branch of an `if` statement.
module glue.rejected.conditional_child;

import daiku.glue;
import daiku.ir;

Design build()
{
    return elaborateTop("Bad", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        when(s, {
            elaborateChild("child", "Empty", (child)
            {
            });
        });
    }).design;
}

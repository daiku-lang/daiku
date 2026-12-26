/**
 * Two instances of a component which is built only once.
 * ---
 * // Fields of the component.
 * Inverter first, second;
 *
 * first.x = port.a;
 * second.x = first.y;
 * port.y = second.y;
 * ---
 */
module glue.children_from_code;

import daiku.glue;
import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("ChildrenFromCode", (top)
    {
        auto a = top.addInput("a", word);
        Value value = a;
        foreach (name; ["first", "second"])
        {
            auto child = elaborateChild(name, "Inverter", (inverter)
            {
                auto x = inverter.addInput("x", word);
                drive(inverter.addOutput("y", word), not(x));
            });
            drive(child.input("x"), value);
            value = child.output("y");
        }
        drive(top.addOutput("y", word), value);
    }).design;
}

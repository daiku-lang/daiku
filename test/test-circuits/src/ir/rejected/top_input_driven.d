/// An input which is driven from inside of the component.
module ir.rejected.top_input_driven;

import daiku.ir;

private enum word = Scalar.unsigned(8);

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    auto a = top.addInput("a", word);
    a.driver = constant(word, 0);
    return design;
}

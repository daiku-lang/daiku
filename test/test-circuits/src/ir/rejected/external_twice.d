/**
 * Multiple components with the same external name. One pair only differs in case, the other
 * one consists of an external name and a regular name.
 */
module ir.rejected.external_twice;

import daiku.ir;

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    foreach (index, name; ["First", "Second"])
    {
        auto component = design.addComponent(name);
        component.externalName = ["common", "Common"][index];
        top.addInstance(["first", "second"][index], component);
    }
    top.addInstance("third", design.addComponent("common"));
    return design;
}

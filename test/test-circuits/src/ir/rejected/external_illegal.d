/// External names which are not valid in SystemVerilog or VHDL.
module ir.rejected.external_illegal;

import daiku.ir;

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Bad");
    top.externalName = "my module";
    top.addInput("reg", Scalar.boolean);
    top.addInput("Signal", Scalar.boolean);
    top.addInput("ready_", Scalar.boolean);

    // The resulting external name is `rx__valid`.
    top.addInput("rx_.valid", Scalar.boolean);
    return design;
}

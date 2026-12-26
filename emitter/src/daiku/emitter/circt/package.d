/**
 * Code generation using $(LINK2 https://circt.llvm.org, CIRCT).
 *
 * This package converts a design to MLIR text, which uses the `hw`, `comb`, `seq` and
 * `verif` dialects. The `firtool` program, which is part of CIRCT, can then be used to
 * generate SystemVerilog code.
 */
module daiku.emitter.circt;

///
unittest
{
    import std.typecons : No;

    import daiku.emitter.circt;
    import daiku.ir;

    auto design = new Design();
    auto inverter = design.addComponent("Inverter");
    auto a = inverter.addInput("a", Scalar.boolean);
    inverter.addOutput("y", Scalar.boolean).driver = not(a);

    assert(printMlir(design, No.locations) ==
`hw.module @Inverter(in %a : i1, out y : i1) {
  %0 = hw.constant true
  %1 = comb.xor %a, %0 : i1
  hw.output %1 : i1
}
`);
}

public import daiku.emitter.circt.names;
public import daiku.emitter.circt.printer;

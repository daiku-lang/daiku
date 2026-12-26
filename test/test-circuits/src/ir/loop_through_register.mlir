hw.module @Stage(in %clk : !seq.clock, in %reset : i1, in %d : i8, out q : i8) {
  %0 = hw.constant 0 : i8
  %data = seq.compreg sym @data %d, %clk reset %reset, %0 : i8
  hw.output %data : i8
}

hw.module @LoopThroughRegister(in %clk : !seq.clock, in %reset : i1, out q : i8) {
  %stage.q = hw.instance "stage" sym @stage @Stage(clk: %clk : !seq.clock, reset: %reset : i1, d: %1 : i8) -> (q: i8)
  %0 = hw.constant -1 : i8
  %1 = comb.xor %stage.q, %0 : i8
  hw.output %stage.q : i8
}

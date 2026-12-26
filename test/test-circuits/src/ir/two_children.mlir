hw.module @DkM34C2ir12two_children__T5StageVki8ZQl(in %clk : !seq.clock, in %reset : i1, in %d : i8, out q : i8) {
  %0 = hw.constant 0 : i8
  %data = seq.compreg sym @data %d, %clk reset %reset, %0 : i8
  hw.output %data : i8
}

hw.module @TwoChildren(in %clk : !seq.clock, in %reset : i1, in %d : i8, out q : i8) {
  %first.q = hw.instance "first" sym @first @DkM34C2ir12two_children__T5StageVki8ZQl(clk: %clk : !seq.clock, reset: %reset : i1, d: %d : i8) -> (q: i8)
  %second.q = hw.instance "second" sym @second @DkM34C2ir12two_children__T5StageVki8ZQl(clk: %clk : !seq.clock, reset: %reset : i1, d: %first.q : i8) -> (q: i8)
  hw.output %second.q : i8
}

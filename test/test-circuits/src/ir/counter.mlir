hw.module @DkM30C2ir7counter__T7CounterVki8ZQn(in %clk : !seq.clock, in %reset : i1, in %enable : i1, out value : i8, out wrap : i1) {
  %0 = hw.constant 0 : i8
  %count = seq.compreg sym @count %3, %clk reset %reset, %0 : i8
  %1 = hw.constant 1 : i8
  %2 = comb.add %count, %1 : i8
  %3 = comb.mux %enable, %2, %count : i8
  %4 = hw.constant -1 : i8
  %5 = comb.icmp eq %count, %4 : i8
  %6 = comb.and %enable, %5 : i1
  hw.output %count, %6 : i8, i1
}

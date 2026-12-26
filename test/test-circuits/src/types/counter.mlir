hw.module @counter(in %clk_clock : !seq.clock, in %clk_reset : i1, in %enable : i1, out value : i8, out wrap : i1) {
  %0 = hw.constant 0 : i8
  %DkN5valueP3reg = seq.compreg sym @DkN5valueP3reg %6, %clk_clock reset %clk_reset, %0 : i8
  %1 = hw.constant -1 : i8
  %2 = comb.icmp eq %DkN5valueP3reg, %1 : i8
  %3 = comb.and %enable, %2 : i1
  %4 = hw.constant 1 : i8
  %5 = comb.add %DkN5valueP3reg, %4 : i8
  %6 = comb.mux %enable, %5, %DkN5valueP3reg : i8
  hw.output %DkN5valueP3reg, %3 : i8, i1
}

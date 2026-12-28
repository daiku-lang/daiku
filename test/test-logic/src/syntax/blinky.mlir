hw.module @blinky(in %clk_clock : !seq.clock, in %clk_reset : i1, out led : i1) {
  %0 = hw.constant 0 : i5
  %timer = seq.compreg sym @timer %13, %clk_clock reset %clk_reset, %0 : i5
  %1 = hw.constant false
  %level = seq.compreg sym @level %8, %clk_clock reset %clk_reset, %1 : i1
  %2 = hw.constant -8 : i5
  %3 = comb.icmp eq %timer, %2 : i5
  %4 = hw.constant 0 : i5
  %5 = comb.mux %3, %4, %timer : i5
  %6 = hw.constant true
  %7 = comb.xor %level, %6 : i1
  %8 = comb.mux %3, %7, %level : i1
  %9 = hw.constant 1 : i5
  %10 = comb.add %timer, %9 : i5
  %11 = hw.constant true
  %12 = comb.xor %3, %11 : i1
  %13 = comb.mux %12, %10, %5 : i5
  hw.output %level : i1
}

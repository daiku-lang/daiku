hw.module @DkM42C5types6blinky__T6BlinkyVki12000000Vki2ZQx(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, out led : i1) {
  %0 = hw.constant 0 : i22
  %timer = seq.compreg sym @timer %13, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i22
  %1 = hw.constant false
  %level = seq.compreg sym @level %8, %DkN3clkN5clock reset %DkN3clkN5reset, %1 : i1
  %2 = hw.constant -1194305 : i22
  %3 = comb.icmp eq %timer, %2 : i22
  %4 = hw.constant 0 : i22
  %5 = comb.mux %3, %4, %timer : i22
  %6 = hw.constant true
  %7 = comb.xor %level, %6 : i1
  %8 = comb.mux %3, %7, %level : i1
  %9 = hw.constant 1 : i22
  %10 = comb.add %timer, %9 : i22
  %11 = hw.constant true
  %12 = comb.xor %3, %11 : i1
  %13 = comb.mux %12, %10, %5 : i22
  hw.output %level : i1
}

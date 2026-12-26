hw.module @DkM21C5types6copies6Copies(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %s : i1, out y : i8) {
  %0 = hw.constant 0 : i8
  %r = seq.compreg sym @r %6, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = hw.constant 0 : i8
  %q = seq.compreg sym @q %7, %DkN3clkN5clock reset %DkN3clkN5reset, %1 : i8
  %2 = hw.constant 0 : i8
  %DkN4lineI0 = seq.compreg sym @DkN4lineI0 %8, %DkN3clkN5clock reset %DkN3clkN5reset, %2 : i8
  %3 = hw.constant 0 : i8
  %DkN4lineI1 = seq.compreg sym @DkN4lineI1 %9, %DkN3clkN5clock reset %DkN3clkN5reset, %3 : i8
  %4 = hw.constant 0 : i8
  %DkN4pairN4left = seq.compreg sym @DkN4pairN4left %10, %DkN3clkN5clock reset %DkN3clkN5reset, %4 : i8
  %5 = hw.constant false
  %DkN4pairN5right = seq.compreg sym @DkN4pairN5right %s, %DkN3clkN5clock reset %DkN3clkN5reset, %5 : i1
  %6 = hw.constant 1 : i8
  %7 = hw.constant 2 : i8
  %8 = hw.constant 3 : i8
  %9 = hw.constant 4 : i8
  %10 = hw.constant 5 : i8
  hw.output %r : i8
}

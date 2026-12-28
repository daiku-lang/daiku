hw.module @DkM65C6syntax5delay__T5DelayTS5daiku4core5types__T4UIntVki8ZQkVki3ZQBt(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %DkN5input : i8, out DkN6output : i8) {
  %DkN4lineI0 = seq.compreg sym @DkN4lineI0 %DkN5input, %DkN3clkN5clock : i8
  %DkN4lineI1 = seq.compreg sym @DkN4lineI1 %DkN4lineI0, %DkN3clkN5clock : i8
  %DkN4lineI2 = seq.compreg sym @DkN4lineI2 %DkN4lineI1, %DkN3clkN5clock : i8
  hw.output %DkN4lineI2 : i8
}

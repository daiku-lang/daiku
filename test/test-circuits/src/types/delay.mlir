hw.module @DkM42C5types5delay__T5DelayTSQxQt6SampleVki3ZQy(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %DkN4dataN4left : i8, in %DkN4dataN5right : i8, out DkN7delayedN4left : i8, out DkN7delayedN5right : i8) {
  %DkN4lineI0N4left = seq.compreg sym @DkN4lineI0N4left %DkN4dataN4left, %DkN3clkN5clock : i8
  %DkN4lineI0N5right = seq.compreg sym @DkN4lineI0N5right %DkN4dataN5right, %DkN3clkN5clock : i8
  %DkN4lineI1N4left = seq.compreg sym @DkN4lineI1N4left %DkN4lineI0N4left, %DkN3clkN5clock : i8
  %DkN4lineI1N5right = seq.compreg sym @DkN4lineI1N5right %DkN4lineI0N5right, %DkN3clkN5clock : i8
  %DkN4lineI2N4left = seq.compreg sym @DkN4lineI2N4left %DkN4lineI1N4left, %DkN3clkN5clock : i8
  %DkN4lineI2N5right = seq.compreg sym @DkN4lineI2N5right %DkN4lineI1N5right, %DkN3clkN5clock : i8
  hw.output %DkN4lineI2N4left, %DkN4lineI2N5right : i8, i8
}

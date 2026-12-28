hw.module @DkM38C6syntax4lfsr__T4LfsrVki16Vmi45Vki1ZQu(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out value : i16) {
  %0 = hw.constant 1 : i16
  %state = seq.compreg sym @state %6, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i16
  %1 = hw.constant 45 : i16
  %2 = comb.and %state, %1 : i16
  %3 = comb.parity %2 {sv.namehint = "_feedback"} : i16
  %4 = comb.extract %state from 1 : (i16) -> i15
  %5 = comb.concat %3, %4 {sv.namehint = "_next"} : i1, i15
  %6 = comb.mux %enable, %5, %state : i16
  hw.output %state : i16
}

hw.module @DkM38C6syntax4lfsr__T4LfsrVki16Vmi45Vki3ZQu(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out value : i16) {
  %0 = hw.constant 1 : i16
  %state = seq.compreg sym @state %16, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i16
  %1 = hw.constant 45 : i16
  %2 = comb.and %state, %1 : i16
  %3 = comb.parity %2 {sv.namehint = "_feedback_1"} : i16
  %4 = comb.extract %state from 1 : (i16) -> i15
  %5 = comb.concat %3, %4 {sv.namehint = "_next_1"} : i1, i15
  %6 = hw.constant 45 : i16
  %7 = comb.and %5, %6 : i16
  %8 = comb.parity %7 {sv.namehint = "_feedback_2"} : i16
  %9 = comb.extract %5 from 1 : (i16) -> i15
  %10 = comb.concat %8, %9 {sv.namehint = "_next_2"} : i1, i15
  %11 = hw.constant 45 : i16
  %12 = comb.and %10, %11 : i16
  %13 = comb.parity %12 {sv.namehint = "_feedback"} : i16
  %14 = comb.extract %10 from 1 : (i16) -> i15
  %15 = comb.concat %13, %14 {sv.namehint = "_next"} : i1, i15
  %16 = comb.mux %enable, %15, %state : i16
  hw.output %state : i16
}

hw.module @generators(in %clk_clock : !seq.clock, in %clk_reset : i1, in %enable : i1, out serial : i16, out parallel : i16) {
  %single.value = hw.instance "single" sym @single @DkM38C6syntax4lfsr__T4LfsrVki16Vmi45Vki1ZQu(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, enable: %enable : i1) -> (value: i16)
  %triple.value = hw.instance "triple" sym @triple @DkM38C6syntax4lfsr__T4LfsrVki16Vmi45Vki3ZQu(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, enable: %enable : i1) -> (value: i16)
  hw.output %single.value, %triple.value : i16, i16
}

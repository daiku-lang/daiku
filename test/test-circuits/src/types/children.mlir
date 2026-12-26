hw.module @DkM33C5types7counter__T7CounterVki4ZQn(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out value : i4, out wrap : i1) {
  %0 = hw.constant 0 : i4
  %DkN5valueP3reg = seq.compreg sym @DkN5valueP3reg %6, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i4
  %1 = hw.constant -1 : i4
  %2 = comb.icmp eq %DkN5valueP3reg, %1 : i4
  %3 = comb.and %enable, %2 : i1
  %4 = hw.constant 1 : i4
  %5 = comb.add %DkN5valueP3reg, %4 : i4
  %6 = comb.mux %enable, %5, %DkN5valueP3reg : i4
  hw.output %DkN5valueP3reg, %3 : i4, i1
}

hw.module @DkM33C5types7counter__T7CounterVki8ZQn(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out value : i8, out wrap : i1) {
  %0 = hw.constant 0 : i8
  %DkN5valueP3reg = seq.compreg sym @DkN5valueP3reg %6, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = hw.constant -1 : i8
  %2 = comb.icmp eq %DkN5valueP3reg, %1 : i8
  %3 = comb.and %enable, %2 : i1
  %4 = hw.constant 1 : i8
  %5 = comb.add %DkN5valueP3reg, %4 : i8
  %6 = comb.mux %enable, %5, %DkN5valueP3reg : i8
  hw.output %DkN5valueP3reg, %3 : i8, i1
}

hw.module @DkM33C5types8children__T6DigitsVki3ZQm(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out DkN6digitsI0 : i4, out DkN6digitsI1 : i4, out DkN6digitsI2 : i4, out count : i8) {
  %DkN8countersI0.value, %DkN8countersI0.wrap = hw.instance "DkN8countersI0" sym @DkN8countersI0 @DkM33C5types7counter__T7CounterVki4ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %enable : i1) -> (value: i4, wrap: i1)
  %DkN8countersI1.value, %DkN8countersI1.wrap = hw.instance "DkN8countersI1" sym @DkN8countersI1 @DkM33C5types7counter__T7CounterVki4ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %DkN8countersI0.wrap : i1) -> (value: i4, wrap: i1)
  %DkN8countersI2.value, %DkN8countersI2.wrap = hw.instance "DkN8countersI2" sym @DkN8countersI2 @DkM33C5types7counter__T7CounterVki4ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %DkN8countersI1.wrap : i1) -> (value: i4, wrap: i1)
  %cycles.value, %cycles.wrap = hw.instance "cycles" sym @cycles @DkM33C5types7counter__T7CounterVki8ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %0 : i1) -> (value: i8, wrap: i1)
  %0 = hw.constant true
  hw.output %DkN8countersI0.value, %DkN8countersI1.value, %DkN8countersI2.value, %cycles.value : i4, i4, i4, i8
}

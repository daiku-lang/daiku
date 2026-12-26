hw.module @DkM34C5types16bundle_functions8Producer(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, out DkN7numbersN4data : i8, out DkN7numbersN5valid : i1, in %DkN7numbersN5ready : i1) {
  %0 = hw.constant 0 : i8
  %next = seq.compreg sym @next %13, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = comb.and %7, %DkN7numbersN5ready : i1
  %2 = hw.constant 1 : i8
  %3 = comb.add %next, %2 : i8
  %4 = comb.mux %1, %3, %next : i8
  %5 = comb.extract %next from 0 : (i8) -> i2
  %6 = hw.constant -1 : i2
  %7 = comb.icmp ne %5, %6 : i2
  %8 = comb.extract %next from 0 : (i8) -> i2
  %9 = hw.constant -1 : i2
  %10 = comb.icmp eq %8, %9 : i2
  %11 = hw.constant 1 : i8
  %12 = comb.add %next, %11 : i8
  %13 = comb.mux %10, %12, %4 : i8
  hw.output %next, %7 : i8, i1
}

hw.module @DkM34C5types16bundle_functions8Consumer(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, in %DkN7numbersN4data : i8, in %DkN7numbersN5valid : i1, out DkN7numbersN5ready : i1, out sum : i8) {
  %0 = hw.constant 0 : i8
  %DkN3sumP3reg = seq.compreg sym @DkN3sumP3reg %3, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = comb.and %DkN7numbersN5valid, %enable : i1
  %2 = comb.add %DkN3sumP3reg, %DkN7numbersN4data : i8
  %3 = comb.mux %1, %2, %DkN3sumP3reg : i8
  hw.output %enable, %DkN3sumP3reg : i1, i8
}

hw.module @bundle_functions(in %clk_clock : !seq.clock, in %clk_reset : i1, in %enable : i1, out sum : i8, out count : i8) {
  %0 = hw.constant 0 : i8
  %DkN5countP3reg = seq.compreg sym @DkN5countP3reg %4, %clk_clock reset %clk_reset, %0 : i8
  %producer.DkN7numbersN4data, %producer.DkN7numbersN5valid = hw.instance "producer" sym @producer @DkM34C5types16bundle_functions8Producer(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, DkN7numbersN5ready: %consumer.DkN7numbersN5ready : i1) -> (DkN7numbersN4data: i8, DkN7numbersN5valid: i1)
  %consumer.DkN7numbersN5ready, %consumer.sum = hw.instance "consumer" sym @consumer @DkM34C5types16bundle_functions8Consumer(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, enable: %enable : i1, DkN7numbersN4data: %producer.DkN7numbersN4data : i8, DkN7numbersN5valid: %producer.DkN7numbersN5valid : i1) -> (DkN7numbersN5ready: i1, sum: i8)
  %1 = comb.and %producer.DkN7numbersN5valid, %consumer.DkN7numbersN5ready : i1
  %2 = hw.constant 1 : i8
  %3 = comb.add %DkN5countP3reg, %2 : i8
  %4 = comb.mux %1, %3, %DkN5countP3reg : i8
  hw.output %consumer.sum, %DkN5countP3reg : i8, i8
}

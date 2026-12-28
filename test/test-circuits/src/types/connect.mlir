hw.module @DkM19C5types7connect3Add(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %a : i4, in %DkN4pairN5first : i4, in %DkN4pairN6second : i1, in %DkN7streamsI0N4data : i4, out DkN7streamsI0N5ready : i1, in %DkN7streamsI1N4data : i4, out DkN7streamsI1N5ready : i1, out sum : i4, out DkN9forwardedN4data : i4, in %DkN9forwardedN5ready : i1) {
  %0 = hw.constant 0 : i4
  %last = seq.compreg sym @last %a, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i4
  %1 = comb.add %last, %DkN4pairN5first : i4
  %2 = comb.add %DkN7streamsI0N4data, %DkN7streamsI1N4data : i4
  hw.output %DkN9forwardedN5ready, %DkN4pairN6second, %1, %2 : i1, i1, i4, i4
}

hw.module @DkM24C5types7connect8Subtract(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %a : i4, in %DkN4pairN5first : i4, in %DkN4pairN6second : i1, in %DkN7streamsI0N4data : i4, out DkN7streamsI0N5ready : i1, in %DkN7streamsI1N4data : i4, out DkN7streamsI1N5ready : i1, out sum : i4, out DkN9forwardedN4data : i4, in %DkN9forwardedN5ready : i1) {
  %0 = comb.sub %a, %DkN4pairN5first : i4
  %1 = hw.constant true
  %2 = hw.constant true
  hw.output %1, %2, %0, %DkN7streamsI1N4data : i1, i1, i4, i4
}

hw.module @connect(in %clk_clock : !seq.clock, in %clk_reset : i1, in %a : i4, in %pair_first : i4, in %pair_second : i1, in %streams_0_data : i4, out streams_0_ready : i1, in %streams_1_data : i4, out streams_1_ready : i1, out sums_0 : i4, out sums_1 : i4, out registered : i4, out forwarded_data : i4, in %forwarded_ready : i1) {
  %0 = hw.constant 0 : i4
  %DkN10registeredP3reg = seq.compreg sym @DkN10registeredP3reg %DkN9automatic.sum, %clk_clock reset %clk_reset, %0 : i4
  %DkN9automatic.DkN7streamsI0N5ready, %DkN9automatic.DkN7streamsI1N5ready, %DkN9automatic.sum, %DkN9automatic.DkN9forwardedN4data = hw.instance "DkN9automatic" sym @DkN9automatic @DkM19C5types7connect3Add(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, a: %a : i4, DkN4pairN5first: %pair_first : i4, DkN4pairN6second: %pair_second : i1, DkN7streamsI0N4data: %streams_0_data : i4, DkN7streamsI1N4data: %streams_1_data : i4, DkN9forwardedN5ready: %forwarded_ready : i1) -> (DkN7streamsI0N5ready: i1, DkN7streamsI1N5ready: i1, sum: i4, DkN9forwardedN4data: i4)
  %later.DkN7streamsI0N5ready, %later.DkN7streamsI1N5ready, %later.sum, %later.DkN9forwardedN4data = hw.instance "later" sym @later @DkM24C5types7connect8Subtract(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, a: %a : i4, DkN4pairN5first: %1 : i4, DkN4pairN6second: %2 : i1, DkN7streamsI0N4data: %3 : i4, DkN7streamsI1N4data: %4 : i4, DkN9forwardedN5ready: %5 : i1) -> (DkN7streamsI0N5ready: i1, DkN7streamsI1N5ready: i1, sum: i4, DkN9forwardedN4data: i4)
  %1 = hw.constant 3 : i4
  %2 = hw.constant true
  %DkN8selectedI0.DkN7streamsI0N5ready, %DkN8selectedI0.DkN7streamsI1N5ready, %DkN8selectedI0.sum, %DkN8selectedI0.DkN9forwardedN4data = hw.instance "DkN8selectedI0" sym @DkN8selectedI0 @DkM19C5types7connect3Add(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, a: %later.sum : i4, DkN4pairN5first: %pair_first : i4, DkN4pairN6second: %pair_second : i1, DkN7streamsI0N4data: %6 : i4, DkN7streamsI1N4data: %7 : i4, DkN9forwardedN5ready: %8 : i1) -> (DkN7streamsI0N5ready: i1, DkN7streamsI1N5ready: i1, sum: i4, DkN9forwardedN4data: i4)
  %DkN8selectedI1.DkN7streamsI0N5ready, %DkN8selectedI1.DkN7streamsI1N5ready, %DkN8selectedI1.sum, %DkN8selectedI1.DkN9forwardedN4data = hw.instance "DkN8selectedI1" sym @DkN8selectedI1 @DkM24C5types7connect8Subtract(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, a: %later.sum : i4, DkN4pairN5first: %pair_first : i4, DkN4pairN6second: %pair_second : i1, DkN7streamsI0N4data: %9 : i4, DkN7streamsI1N4data: %10 : i4, DkN9forwardedN5ready: %11 : i1) -> (DkN7streamsI0N5ready: i1, DkN7streamsI1N5ready: i1, sum: i4, DkN9forwardedN4data: i4)
  %3 = hw.constant 1 : i4
  %4 = hw.constant 1 : i4
  %5 = hw.constant true
  %6 = hw.constant 1 : i4
  %7 = hw.constant 1 : i4
  %8 = hw.constant true
  %9 = hw.constant 1 : i4
  %10 = hw.constant 1 : i4
  %11 = hw.constant true
  hw.output %DkN9automatic.DkN7streamsI0N5ready, %DkN9automatic.DkN7streamsI1N5ready, %DkN8selectedI0.sum, %DkN8selectedI1.sum, %DkN10registeredP3reg, %DkN9automatic.DkN9forwardedN4data : i1, i1, i4, i4, i4, i4
}

hw.module @DkM71C5types11skid_buffer__T10SkidBufferTS5daiku4coreQBv__T4UIntVki16ZQlZQBt(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %DkN6sourceN4data : i16, in %DkN6sourceN5valid : i1, out DkN6sourceN5ready : i1, out DkN4sinkN4data : i16, out DkN4sinkN5valid : i1, in %DkN4sinkN5ready : i1) {
  %0 = hw.constant false
  %valid = seq.compreg sym @valid %27, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i1
  %data = seq.compreg sym @data %20, %DkN3clkN5clock : i16
  %1 = hw.constant false
  %spare = seq.compreg sym @spare %33, %DkN3clkN5clock reset %DkN3clkN5reset, %1 : i1
  %held = seq.compreg sym @held %31, %DkN3clkN5clock : i16
  %2 = hw.constant true
  %3 = comb.xor %spare, %2 : i1
  %4 = hw.constant true
  %5 = comb.xor %spare, %4 : i1
  %6 = comb.and %DkN6sourceN5valid, %5 : i1
  %7 = hw.constant true
  %8 = comb.xor %valid, %7 : i1
  %9 = comb.or %8, %DkN4sinkN5ready : i1
  %10 = comb.and %9, %spare : i1
  %11 = comb.mux %10, %held, %data : i16
  %12 = hw.constant true
  %13 = comb.mux %10, %12, %valid : i1
  %14 = hw.constant false
  %15 = comb.mux %10, %14, %spare : i1
  %16 = hw.constant true
  %17 = comb.xor %spare, %16 : i1
  %18 = comb.and %9, %17 : i1
  %19 = comb.and %18, %6 : i1
  %20 = comb.mux %19, %DkN6sourceN4data, %11 : i16
  %21 = hw.constant true
  %22 = comb.mux %19, %21, %13 : i1
  %23 = hw.constant false
  %24 = hw.constant true
  %25 = comb.xor %6, %24 : i1
  %26 = comb.and %18, %25 : i1
  %27 = comb.mux %26, %23, %22 : i1
  %28 = hw.constant true
  %29 = comb.xor %9, %28 : i1
  %30 = comb.and %29, %6 : i1
  %31 = comb.mux %30, %DkN6sourceN4data, %held : i16
  %32 = hw.constant true
  %33 = comb.mux %30, %32, %15 : i1
  %34 = hw.constant true
  %35 = comb.xor %spare, %34 : i1
  %36 = comb.or %35, %valid : i1
  %37 = seq.from_clock %DkN3clkN5clock
  verif.clocked_assert %36 if %39, posedge %37 label "_the spare register is only used if the output is full" : i1
  %38 = hw.constant true
  %39 = comb.xor %DkN3clkN5reset, %38 : i1
  hw.output %3, %data, %valid : i1, i16, i1
}

hw.module @pipeline(in %clk_clock : !seq.clock, in %clk_reset : i1, in %source_data : i16, in %source_valid : i1, out source_ready : i1, out sink_data : i16, out sink_valid : i1, in %sink_ready : i1) {
  %DkN6stagesI0.DkN6sourceN5ready, %DkN6stagesI0.DkN4sinkN4data, %DkN6stagesI0.DkN4sinkN5valid = hw.instance "DkN6stagesI0" sym @DkN6stagesI0 @DkM71C5types11skid_buffer__T10SkidBufferTS5daiku4coreQBv__T4UIntVki16ZQlZQBt(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, DkN6sourceN4data: %source_data : i16, DkN6sourceN5valid: %source_valid : i1, DkN4sinkN5ready: %DkN6stagesI1.DkN6sourceN5ready : i1) -> (DkN6sourceN5ready: i1, DkN4sinkN4data: i16, DkN4sinkN5valid: i1)
  %DkN6stagesI1.DkN6sourceN5ready, %DkN6stagesI1.DkN4sinkN4data, %DkN6stagesI1.DkN4sinkN5valid = hw.instance "DkN6stagesI1" sym @DkN6stagesI1 @DkM71C5types11skid_buffer__T10SkidBufferTS5daiku4coreQBv__T4UIntVki16ZQlZQBt(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, DkN6sourceN4data: %DkN6stagesI0.DkN4sinkN4data : i16, DkN6sourceN5valid: %DkN6stagesI0.DkN4sinkN5valid : i1, DkN4sinkN5ready: %sink_ready : i1) -> (DkN6sourceN5ready: i1, DkN4sinkN4data: i16, DkN4sinkN5valid: i1)
  hw.output %DkN6stagesI0.DkN6sourceN5ready, %DkN6stagesI1.DkN4sinkN4data, %DkN6stagesI1.DkN4sinkN5valid : i1, i16, i1
}

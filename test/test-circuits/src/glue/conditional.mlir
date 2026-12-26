hw.module @Conditional(in %clk : !seq.clock, in %reset : i1, in %load : i1, in %clear : i1, in %start : i8, out value : i8, out source : i2) {
  %0 = hw.constant 0 : i8
  %count = seq.compreg sym @count %3, %clk reset %reset, %0 : i8
  %1 = comb.mux %load, %start, %count : i8
  %2 = hw.constant 0 : i8
  %3 = comb.mux %clear, %2, %1 : i8
  %4 = hw.constant 0 : i2
  %5 = hw.constant 1 : i2
  %6 = hw.constant true
  %7 = comb.xor %clear, %6 : i1
  %8 = comb.and %7, %load : i1
  %9 = comb.mux %8, %5, %4 : i2
  %10 = hw.constant -2 : i2
  %11 = hw.constant true
  %12 = comb.xor %load, %11 : i1
  %13 = comb.and %7, %12 : i1
  %14 = comb.mux %13, %10, %9 : i2
  hw.output %count, %14 : i8, i2
}

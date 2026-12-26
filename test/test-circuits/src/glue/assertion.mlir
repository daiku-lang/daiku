hw.module @Assertion(in %clk : !seq.clock, in %reset : i1, in %check : i1, in %a : i8) {
  %0 = hw.constant -1 : i8
  %1 = comb.icmp ne %a, %0 : i8
  %2 = seq.from_clock %clk
  verif.clocked_assert %1 if %4, posedge %2 label "_a stays below the maximum" : i1
  %3 = hw.constant true
  %4 = comb.xor %reset, %3 : i1
  %5 = comb.parity %a : i8
  %6 = hw.constant true
  %7 = comb.xor %5, %6 : i1
  %8 = hw.constant true
  %9 = comb.xor %check, %8 : i1
  %10 = comb.or %9, %7 : i1
  %11 = seq.from_clock %clk
  verif.clocked_assert %10 if %13, posedge %11 label "_parity is even" : i1
  %12 = hw.constant true
  %13 = comb.xor %reset, %12 : i1
  %14 = seq.from_clock %clk
  verif.clocked_assert %1, posedge %14 label "_checked during reset too" : i1
  hw.output
}

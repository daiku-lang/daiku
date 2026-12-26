hw.module @locals(in %a : i8, in %b : i8, in %s : i1, in %t : i1, out nested : i8, out larger : i8, out result_value : i8, out result_valid : i1, out swapped_0 : i8, out swapped_1 : i8) {
  %0 = hw.constant 1 : i8
  %1 = comb.add %a, %0 : i8
  %2 = comb.mux %s, %1, %a : i8
  %3 = comb.mux %t, %b, %2 : i8
  %4 = hw.constant 1 : i8
  %5 = comb.add %3, %4 : i8
  %6 = comb.mux %s, %5, %2 : i8
  %7 = hw.constant 9 : i8
  %8 = hw.constant true
  %9 = comb.xor %s, %8 : i1
  %10 = comb.and %9, %t : i1
  %11 = comb.mux %10, %7, %6 : i8
  %12 = comb.icmp ugt %a, %b : i8
  %13 = hw.constant true
  %14 = comb.xor %12, %13 : i1
  %15 = comb.mux %14, %b, %a : i8
  %16 = hw.constant 4 : i8
  %17 = comb.mux %t, %a, %16 : i8
  %18 = hw.constant true
  %19 = hw.constant false
  %20 = comb.mux %t, %18, %19 : i1
  %21 = comb.mux %s, %17, %b : i8
  %22 = comb.mux %s, %20, %t : i1
  %23 = comb.mux %s, %b, %a : i8
  %24 = comb.mux %s, %a, %b : i8
  hw.output %11, %15, %21, %22, %23, %24 : i8, i8, i8, i1, i8, i8
}

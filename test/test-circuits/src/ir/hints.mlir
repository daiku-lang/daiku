hw.module @Pass(in %a : i8, out y : i8) {
  hw.output %a : i8
}

hw.module @Hints(in %clk : !seq.clock, in %reset : i1, in %a : i8, out y : i8) {
  %0 = comb.add %a, %a {sv.namehint = "_DkN2rxN5valid"} : i8
  %1 = comb.mul %0, %0 : i8
  %2 = comb.add %1, %a {sv.namehint = "_GEN"} : i8
  %3 = comb.mul %2, %2 : i8
  %4 = comb.add %3, %a {sv.namehint = "_count_1"} : i8
  %5 = comb.mul %4, %4 : i8
  %6 = comb.add %5, %a {sv.namehint = "_child"} : i8
  %7 = comb.mul %6, %6 : i8
  %8 = comb.add %7, %a {sv.namehint = "_a"} : i8
  %9 = comb.mul %8, %8 : i8
  %10 = comb.add %9, %a {sv.namehint = "_total_1"} : i8
  %11 = comb.mul %10, %10 : i8
  %12 = comb.add %11, %a {sv.namehint = "_total_2"} : i8
  %13 = comb.mul %12, %12 : i8
  %14 = comb.add %13, %a {sv.namehint = "_total"} : i8
  %15 = comb.mul %14, %14 : i8
  %16 = hw.constant 1 : i8
  %17 = comb.icmp ne %15, %16 : i8
  %18 = seq.from_clock %clk
  verif.clocked_assert %17 if %20, posedge %18 label "_count" : i1
  %19 = hw.constant true
  %20 = comb.xor %reset, %19 : i1
  %21 = hw.constant 2 : i8
  %22 = comb.icmp ne %15, %21 : i8
  %23 = seq.from_clock %clk
  verif.clocked_assert %22 if %25, posedge %23 label "_say \22child\22" : i1
  %24 = hw.constant true
  %25 = comb.xor %reset, %24 : i1
  %26 = hw.wire %15 name "_count" : i8
  %count = seq.compreg sym @count %26, %clk : i8
  %child.y = hw.instance "child" sym @child @Pass(a: %count : i8) -> (y: i8)
  hw.output %child.y : i8
}

hw.module @DkM26C6syntax9undefined7Arbiter(in %read : i1, in %write : i1, in %address : i8, in %data : i8, out valid : i1, out DkN7requestN7address : i8, out DkN7requestN4data : i8, out DkN7requestN5write : i1) {
  %0 = hw.constant true
  %1 = comb.xor %write, %0 : i1
  %2 = hw.constant 0 : i8
  %3 = comb.mux %1, %2, %data {sv.namehint = "_DkN7requestN4data"} : i8
  %4 = comb.or %read, %write : i1
  %5 = comb.or %read, %write : i1
  %6 = hw.constant 0 : i8
  %7 = hw.constant true
  %8 = comb.xor %5, %7 : i1
  %9 = comb.mux %8, %6, %address : i8
  %10 = hw.constant 0 : i8
  %11 = comb.mux %8, %10, %3 : i8
  %12 = hw.constant false
  %13 = comb.mux %8, %12, %write : i1
  hw.output %4, %9, %11, %13 : i1, i8, i8, i1
}

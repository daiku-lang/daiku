hw.module @AndGate(in %a : i1, in %b : i1, out y : i1) {
  %0 = comb.and %a, %b : i1
  hw.output %0 : i1
}

hw.module @Pass(in %a : i8, out y : i8) {
  hw.output %a : i8
}

hw.module @ChildInputIfElse(in %s : i1, out y : i8) {
  %child.y = hw.instance "child" sym @child @Pass(a: %4 : i8) -> (y: i8)
  %0 = hw.constant 1 : i8
  %1 = hw.constant 2 : i8
  %2 = hw.constant true
  %3 = comb.xor %s, %2 : i1
  %4 = comb.mux %3, %1, %0 : i8
  hw.output %child.y : i8
}

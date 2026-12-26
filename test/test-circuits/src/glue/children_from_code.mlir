hw.module @Inverter(in %x : i8, out y : i8) {
  %0 = hw.constant -1 : i8
  %1 = comb.xor %x, %0 : i8
  hw.output %1 : i8
}

hw.module @ChildrenFromCode(in %a : i8, out y : i8) {
  %first.y = hw.instance "first" sym @first @Inverter(x: %a : i8) -> (y: i8)
  %second.y = hw.instance "second" sym @second @Inverter(x: %first.y : i8) -> (y: i8)
  hw.output %second.y : i8
}

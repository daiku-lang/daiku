hw.module @TwoPaths(in %first : i8, in %second : i8, out x : i8, out y : i8) {
  hw.output %first, %second : i8, i8
}

hw.module @IndependentPaths(in %a : i8, out y : i8) {
  %child.x, %child.y = hw.instance "child" sym @child @TwoPaths(first: %a : i8, second: %child.x : i8) -> (x: i8, y: i8)
  hw.output %child.y : i8
}

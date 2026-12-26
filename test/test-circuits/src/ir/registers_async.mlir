hw.module @RegistersAsync(in %clk : !seq.clock, in %reset : i1, in %d : i8, out q : i8) {
  %0 = hw.constant 5 : i8
  %a = seq.firreg %d clock %clk sym @a reset async %reset, %0 : i8
  %b.initial = seq.initial() {
    %value = hw.constant -56 : i8
    seq.yield %value : i8
  } : () -> !seq.immutable<i8>
  %b = seq.compreg sym @b %a, %clk initial %b.initial : i8
  %c = seq.compreg sym @c %b, %clk : i8
  hw.output %c : i8
}

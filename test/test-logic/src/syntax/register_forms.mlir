hw.module @DkM39C6syntax14register_forms13RegisterForms(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %DkN5input : i8, out registered : i8, out sum : i8) {
  %0 = hw.constant 0 : i8
  %DkN10registeredP3reg = seq.compreg sym @DkN10registeredP3reg %d, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = hw.constant 0 : i8
  %a = seq.compreg sym @a %DkN5input, %DkN3clkN5clock reset %DkN3clkN5reset, %1 : i8
  %2 = hw.constant 5 : i8
  %b = seq.compreg sym @b %a, %DkN3clkN5clock reset %DkN3clkN5reset, %2 : i8
  %c.initial = seq.initial() {
    %value = hw.constant 5 : i8
    seq.yield %value : i8
  } : () -> !seq.immutable<i8>
  %c = seq.compreg sym @c %b, %DkN3clkN5clock initial %c.initial : i8
  %d = seq.compreg sym @d %c, %DkN3clkN5clock : i8
  %3 = comb.add %DkN10registeredP3reg, %a : i8
  hw.output %DkN10registeredP3reg, %3 : i8, i8
}

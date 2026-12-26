hw.module @DkM38C5types14register_forms13RegisterForms(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %data : i8, out registered : i8, out DkN4pairN6number : i8, out DkN4pairN4flag : i1, out sum : i8) {
  %0 = hw.constant 7 : i8
  %DkN10registeredP3reg = seq.firreg %d clock %DkN3clkN5clock sym @DkN10registeredP3reg reset async %DkN3clkN5reset, %0 : i8
  %1 = hw.constant 3 : i8
  %DkN4pairN6numberP3reg = seq.firreg %DkN5stateN6number clock %DkN3clkN5clock sym @DkN4pairN6numberP3reg reset async %DkN3clkN5reset, %1 : i8
  %2 = hw.constant true
  %DkN4pairN4flagP3reg = seq.firreg %DkN5stateN4flag clock %DkN3clkN5clock sym @DkN4pairN4flagP3reg reset async %DkN3clkN5reset, %2 : i1
  %3 = hw.constant 0 : i8
  %a = seq.firreg %data clock %DkN3clkN5clock sym @a reset async %DkN3clkN5reset, %3 : i8
  %4 = hw.constant 5 : i8
  %b = seq.firreg %a clock %DkN3clkN5clock sym @b reset async %DkN3clkN5reset, %4 : i8
  %c.initial = seq.initial() {
    %value = hw.constant 5 : i8
    seq.yield %value : i8
  } : () -> !seq.immutable<i8>
  %c = seq.compreg sym @c %b, %DkN3clkN5clock initial %c.initial : i8
  %d = seq.compreg sym @d %c, %DkN3clkN5clock : i8
  %5 = hw.constant 3 : i8
  %DkN5stateN6number = seq.firreg %d clock %DkN3clkN5clock sym @DkN5stateN6number reset async %DkN3clkN5reset, %5 : i8
  %6 = hw.constant true
  %DkN5stateN4flag = seq.firreg %9 clock %DkN3clkN5clock sym @DkN5stateN4flag reset async %DkN3clkN5reset, %6 : i1
  %7 = comb.add %DkN10registeredP3reg, %a : i8
  %8 = hw.constant 0 : i8
  %9 = comb.icmp eq %d, %8 : i8
  hw.output %DkN10registeredP3reg, %DkN4pairN6numberP3reg, %DkN4pairN4flagP3reg, %7 : i8, i8, i1, i8
}

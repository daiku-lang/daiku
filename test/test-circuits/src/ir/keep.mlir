hw.module @Keep(in %clk : !seq.clock, in %reset : i1, in %a : i8, in %b : i8, out y : i8) {
  %0 = comb.add %a, %b : i8
  %partial = hw.wire %0 sym @partial : i8
  %1 = comb.xor %partial, %a : i8
  %2 = comb.and %a, %b : i8
  %unread = hw.wire %2 sym @unread : i8
  %3 = hw.constant 0 : i8
  %unreadReset = seq.firreg %4 clock %clk sym @unreadReset reset sync %reset, %3 : i8
  %unreadInit = seq.firreg %5 clock %clk sym @unreadInit preset 200 : i8
  %unreadBit = seq.firreg %6 clock %clk sym @unreadBit preset 1 : i1
  %unreadUndefined = seq.firreg %7 clock %clk sym @unreadUndefined : i8
  %4 = comb.extract %a from 0 : (i8) -> i8
  %5 = comb.extract %a from 0 : (i8) -> i8
  %6 = comb.extract %a from 0 : (i8) -> i1
  %7 = comb.extract %a from 0 : (i8) -> i8
  %dropped = seq.compreg sym @dropped %a, %clk : i8
  hw.output %1 : i8
}

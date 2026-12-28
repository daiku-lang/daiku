hw.module @DkM24C6syntax9functions5Timer(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %load : i1, in %start : i8, in %hold : i1, out value : i8) {
  %0 = hw.constant 0 : i8
  %DkN5valueP3reg = seq.compreg sym @DkN5valueP3reg %10, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = hw.constant true
  %2 = comb.xor %hold, %1 : i1
  %3 = hw.constant 1 : i8
  %4 = comb.sub %DkN5valueP3reg, %3 {sv.namehint = "_next"} : i8
  %5 = hw.constant 0 : i8
  %6 = comb.icmp eq %4, %5 : i8
  %7 = hw.constant -1 : i8
  %8 = comb.mux %6, %7, %4 : i8
  %9 = comb.mux %load, %start, %8 : i8
  %10 = comb.mux %2, %9, %DkN5valueP3reg : i8
  hw.output %DkN5valueP3reg : i8
}

hw.module @functions(in %clk_clock : !seq.clock, in %clk_reset : i1, in %instr : i32, in %load : i1, in %hold : i1, in %start : i8, out isLoad : i1, out rd : i5, out immI : i12, out isJump : i1, out picked : i8, out timer : i8, out kind : i3, out parity : i1) {
  %counter.value = hw.instance "counter" sym @counter @DkM24C6syntax9functions5Timer(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, load: %load : i1, start: %start : i8, hold: %hold : i1) -> (value: i8)
  %0 = comb.extract %instr from 0 : (i32) -> i7
  %1 = hw.constant 3 : i7
  %2 = comb.icmp eq %0, %1 : i7
  %3 = comb.extract %instr from 7 : (i32) -> i5
  %4 = comb.extract %instr from 20 : (i32) -> i12
  %5 = comb.extract %4 from 0 : (i12) -> i12
  %6 = comb.extract %instr from 0 : (i32) -> i7
  %7 = hw.constant -17 : i7
  %8 = comb.icmp eq %6, %7 : i7
  %9 = comb.extract %instr from 0 : (i32) -> i7
  %10 = hw.constant -25 : i7
  %11 = comb.icmp eq %9, %10 : i7
  %12 = comb.or %8, %11 : i1
  %13 = hw.constant 16 : i8
  %14 = comb.mux %load, %13, %start : i8
  %15 = hw.constant -33525633 : i32
  %16 = comb.and %instr, %15 : i32
  %17 = hw.constant 51 : i32
  %18 = comb.icmp eq %16, %17 : i32
  %19 = hw.constant 1 : i3
  %20 = hw.constant -33525633 : i32
  %21 = comb.and %instr, %20 : i32
  %22 = hw.constant 1073741875 : i32
  %23 = comb.icmp eq %21, %22 : i32
  %24 = hw.constant true
  %25 = comb.xor %18, %24 : i1
  %26 = comb.and %25, %23 : i1
  %27 = hw.constant 2 : i3
  %28 = hw.constant 127 : i32
  %29 = comb.and %instr, %28 : i32
  %30 = hw.constant 3 : i32
  %31 = comb.icmp eq %29, %30 : i32
  %32 = hw.constant true
  %33 = comb.xor %23, %32 : i1
  %34 = comb.and %25, %33 : i1
  %35 = comb.and %34, %31 : i1
  %36 = hw.constant 3 : i3
  %37 = hw.constant 127 : i32
  %38 = comb.and %instr, %37 : i32
  %39 = hw.constant 35 : i32
  %40 = comb.icmp eq %38, %39 : i32
  %41 = hw.constant true
  %42 = comb.xor %31, %41 : i1
  %43 = comb.and %34, %42 : i1
  %44 = comb.and %43, %40 : i1
  %45 = hw.constant -4 : i3
  %46 = hw.constant 0 : i3
  %47 = comb.mux %44, %45, %46 : i3
  %48 = comb.mux %35, %36, %47 : i3
  %49 = comb.mux %26, %27, %48 : i3
  %50 = comb.mux %18, %19, %49 : i3
  %51 = comb.parity %instr : i32
  hw.output %2, %3, %5, %12, %14, %counter.value, %50, %51 : i1, i5, i12, i1, i8, i8, i3, i1
}

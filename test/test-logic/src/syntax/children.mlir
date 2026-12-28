hw.module @DkM42C6syntax8children__T13FixedPriorityVki4ZQu(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %request : i4, out grant : i4) {
  %0 = comb.extract %request from 0 : (i4) -> i1
  %1 = hw.constant true
  %2 = comb.icmp eq %0, %1 {sv.namehint = "_wants_1"} : i1
  %3 = hw.constant false
  %4 = hw.constant true
  %5 = comb.xor %3, %4 : i1
  %6 = comb.and %2, %5 : i1
  %7 = hw.constant 1 : i4
  %8 = hw.constant 0 : i4
  %9 = comb.mux %6, %7, %8 {sv.namehint = "_grant_1"} : i4
  %10 = hw.constant false
  %11 = comb.or %10, %2 {sv.namehint = "_taken_1"} : i1
  %12 = comb.extract %request from 1 : (i4) -> i1
  %13 = hw.constant true
  %14 = comb.icmp eq %12, %13 {sv.namehint = "_wants_2"} : i1
  %15 = hw.constant true
  %16 = comb.xor %11, %15 : i1
  %17 = comb.and %14, %16 : i1
  %18 = hw.constant 2 : i4
  %19 = comb.mux %17, %18, %9 {sv.namehint = "_grant_2"} : i4
  %20 = comb.or %11, %14 {sv.namehint = "_taken_2"} : i1
  %21 = comb.extract %request from 2 : (i4) -> i1
  %22 = hw.constant true
  %23 = comb.icmp eq %21, %22 {sv.namehint = "_wants_3"} : i1
  %24 = hw.constant true
  %25 = comb.xor %20, %24 : i1
  %26 = comb.and %23, %25 : i1
  %27 = hw.constant 4 : i4
  %28 = comb.mux %26, %27, %19 {sv.namehint = "_grant_3"} : i4
  %29 = comb.or %20, %23 {sv.namehint = "_taken_3"} : i1
  %30 = comb.extract %request from 3 : (i4) -> i1
  %31 = hw.constant true
  %32 = comb.icmp eq %30, %31 {sv.namehint = "_wants"} : i1
  %33 = hw.constant true
  %34 = comb.xor %29, %33 : i1
  %35 = comb.and %32, %34 : i1
  %36 = hw.constant -8 : i4
  %37 = comb.mux %35, %36, %28 {sv.namehint = "_grant"} : i4
  %38 = comb.or %29, %32 {sv.namehint = "_taken"} : i1
  %39 = hw.constant 0 : i4
  %40 = comb.icmp ne %37, %39 : i4
  %41 = comb.icmp eq %38, %40 : i1
  %42 = seq.from_clock %DkN3clkN5clock
  verif.clocked_assert %41 if %44, posedge %42 label "_there is a grant if there is a request" : i1
  %43 = hw.constant true
  %44 = comb.xor %DkN3clkN5reset, %43 : i1
  hw.output %37 : i4
}

hw.module @DkM61C6syntax8children__T3BusHTCQBaQw__T13FixedPriorityVki4ZQuZQBm(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %request : i4, out grant : i4) {
  %arbiter.grant = hw.instance "arbiter" sym @arbiter @DkM42C6syntax8children__T13FixedPriorityVki4ZQu(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, request: %request : i4) -> (grant: i4)
  hw.output %arbiter.grant : i4
}

hw.module @DkM34C6syntax7counter__T7CounterVki8ZQn(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %enable : i1, out value : i8, out wrap : i1) {
  %0 = hw.constant 0 : i8
  %DkN5valueP3reg = seq.compreg sym @DkN5valueP3reg %6, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i8
  %1 = hw.constant -1 : i8
  %2 = comb.icmp eq %DkN5valueP3reg, %1 : i8
  %3 = comb.and %enable, %2 : i1
  %4 = hw.constant 1 : i8
  %5 = comb.add %DkN5valueP3reg, %4 : i8
  %6 = comb.mux %enable, %5, %DkN5valueP3reg : i8
  hw.output %DkN5valueP3reg, %3 : i8, i1
}

hw.module @DkM39C6syntax8children__T10RoundRobinVki4ZQr(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %request : i4, out grant : i4) {
  %0 = hw.constant 0 : i4
  %allowed = seq.compreg sym @allowed %35, %DkN3clkN5clock reset %DkN3clkN5reset, %0 : i4
  %preferred.grant = hw.instance "preferred" sym @preferred @DkM42C6syntax8children__T13FixedPriorityVki4ZQu(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, request: %1 : i4) -> (grant: i4)
  %others.grant = hw.instance "others" sym @others @DkM42C6syntax8children__T13FixedPriorityVki4ZQu(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, request: %request : i4) -> (grant: i4)
  %1 = comb.and %request, %allowed : i4
  %2 = hw.constant 0 : i4
  %3 = comb.icmp ne %preferred.grant, %2 : i4
  %4 = comb.mux %3, %preferred.grant, %others.grant {sv.namehint = "_grant"} : i4
  %5 = hw.constant 0 : i4
  %6 = comb.icmp ne %4, %5 : i4
  %7 = hw.constant false
  %8 = hw.constant 0 : i4
  %9 = hw.constant 1 : i4
  %10 = comb.or %8, %9 : i4
  %11 = hw.constant 0 : i4
  %12 = comb.mux %7, %10, %11 {sv.namehint = "_above_1"} : i4
  %13 = comb.extract %4 from 0 : (i4) -> i1
  %14 = hw.constant true
  %15 = comb.icmp eq %13, %14 : i1
  %16 = hw.constant false
  %17 = comb.or %16, %15 {sv.namehint = "_found_1"} : i1
  %18 = hw.constant 2 : i4
  %19 = comb.or %12, %18 : i4
  %20 = comb.mux %17, %19, %12 {sv.namehint = "_above_2"} : i4
  %21 = comb.extract %4 from 1 : (i4) -> i1
  %22 = hw.constant true
  %23 = comb.icmp eq %21, %22 : i1
  %24 = comb.or %17, %23 {sv.namehint = "_found_2"} : i1
  %25 = hw.constant 4 : i4
  %26 = comb.or %20, %25 : i4
  %27 = comb.mux %24, %26, %20 {sv.namehint = "_above_3"} : i4
  %28 = comb.extract %4 from 2 : (i4) -> i1
  %29 = hw.constant true
  %30 = comb.icmp eq %28, %29 : i1
  %31 = comb.or %24, %30 {sv.namehint = "_found"} : i1
  %32 = hw.constant -8 : i4
  %33 = comb.or %27, %32 : i4
  %34 = comb.mux %31, %33, %27 {sv.namehint = "_above"} : i4
  %35 = comb.mux %6, %34, %allowed : i4
  hw.output %4 : i4
}

hw.module @DkM21C6syntax8children3Soc(in %DkN3clkN5clock : !seq.clock, in %DkN3clkN5reset : i1, in %start : i1, in %request : i4, out grant : i4, out total : i9) {
  %a.value, %a.wrap = hw.instance "a" sym @a @DkM34C6syntax7counter__T7CounterVki8ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %start : i1) -> (value: i8, wrap: i1)
  %b.value, %b.wrap = hw.instance "b" sym @b @DkM34C6syntax7counter__T7CounterVki8ZQn(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, enable: %start : i1) -> (value: i8, wrap: i1)
  %arb.grant = hw.instance "arb" sym @arb @DkM39C6syntax8children__T10RoundRobinVki4ZQr(DkN3clkN5clock: %DkN3clkN5clock : !seq.clock, DkN3clkN5reset: %DkN3clkN5reset : i1, request: %request : i4) -> (grant: i4)
  %0 = hw.constant false
  %1 = comb.concat %0, %a.value : i1, i8
  %2 = hw.constant false
  %3 = comb.concat %2, %b.value : i1, i8
  %4 = comb.add %1, %3 : i9
  hw.output %arb.grant, %4 : i4, i9
}

hw.module @children(in %clk_clock : !seq.clock, in %clk_reset : i1, in %start : i1, in %request : i4, out fixed : i4, out fair : i4, out registered : i4, out total : i9) {
  %0 = hw.constant 0 : i4
  %DkN10registeredP3reg = seq.compreg sym @DkN10registeredP3reg %bus.grant, %clk_clock reset %clk_reset, %0 : i4
  %bus.grant = hw.instance "bus" sym @bus @DkM61C6syntax8children__T3BusHTCQBaQw__T13FixedPriorityVki4ZQuZQBm(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, request: %request : i4) -> (grant: i4)
  %soc.grant, %soc.total = hw.instance "soc" sym @soc @DkM21C6syntax8children3Soc(DkN3clkN5clock: %clk_clock : !seq.clock, DkN3clkN5reset: %clk_reset : i1, start: %start : i1, request: %request : i4) -> (grant: i4, total: i9)
  hw.output %bus.grant, %soc.grant, %DkN10registeredP3reg, %soc.total : i4, i4, i4, i9
}

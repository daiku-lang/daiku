hw.module @RegistersTwoClocks(in %writeClock : !seq.clock, in %readClock : !seq.clock, in %readReset : i1, in %d : i8, out q : i8) {
  %written = seq.compreg sym @written %d, %writeClock : i8
  %0 = hw.constant -1 : i8
  %read = seq.firreg %written clock %readClock sym @read reset async %readReset, %0 : i8
  hw.output %read : i8
}

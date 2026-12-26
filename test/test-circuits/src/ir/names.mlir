hw.module @DkN9endmodule(in %a : i8, out y : i8) {
  hw.output %a : i8
}

hw.module @DkN6module(in %clk : !seq.clock, in %reset : i1, in %DkN5inputN5valid : i1, in %DkN5inputN4dataI0 : i8, in %DkN5inputN4dataI1 : i8, out DkN6outputN5valid : i1, out DkN6outputN4dataI0 : i8, out DkN6outputN4dataI1 : i8) {
  %input_data_0 = seq.compreg sym @input_data_0 %DkN5inputN4dataI0, %clk : i8
  %DkN4dataI1I2 = seq.compreg sym @DkN4dataI1I2 %input_data_0, %clk : i8
  %DkN4dataP4tmr0 = seq.compreg sym @DkN4dataP4tmr0 %DkN4dataI1I2, %clk : i8
  %DkN6Dkdata = seq.compreg sym @DkN6Dkdata %DkN4dataP4tmr0, %clk : i8
  %DkN5lanesI0.y = hw.instance "DkN5lanesI0" sym @DkN5lanesI0 @DkN9endmodule(a: %DkN6Dkdata : i8) -> (y: i8)
  %DkN5lanesI1.y = hw.instance "DkN5lanesI1" sym @DkN5lanesI1 @DkN9endmodule(a: %DkN5lanesI0.y : i8) -> (y: i8)
  %DkN2rxN4last = hw.wire %DkN5inputN4dataI1 sym @DkN2rxN4last : i8
  hw.output %DkN5inputN5valid, %DkN5lanesI1.y, %DkN2rxN4last : i1, i8, i8
}

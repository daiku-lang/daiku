hw.module @receiver(in %clk : !seq.clock, in %reset : i1, in %rx_valid : i1, in %rx_data_0 : i8, in %rx_data_1 : i8, out tx_valid : i1, out tx_data_0 : i8, out tx_data_1 : i8) {
  %DkN5stateN5valid = seq.compreg sym @DkN5stateN5valid %rx_valid, %clk : i1
  %DkN5stateN4dataI0 = seq.compreg sym @DkN5stateN4dataI0 %rx_data_0, %clk : i8
  %DkN5stateN4dataI1 = seq.compreg sym @DkN5stateN4dataI1 %rx_data_1, %clk : i8
  hw.output %DkN5stateN5valid, %DkN5stateN4dataI0, %DkN5stateN4dataI1 : i1, i8, i8
}

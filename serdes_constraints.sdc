# Define the master clock on the input pad (10ns = 100MHz, adjust period as needed)
create_clock -name sys_clk -period 10.0 [get_ports pad_clk]

# Set input delays relative to the clock for all input pads
set_input_delay -clock sys_clk 2.0 [get_ports {pad_rst_n pad_tx_valid pad_ser_rx pad_ser_rx_valid pad_clr_error pad_loopback pad_parallel_data_in[*]}]

# Set output delays relative to the clock for all output pads
set_output_delay -clock sys_clk 2.0 [get_ports {pad_tx_ready pad_ser_tx pad_ser_tx_valid pad_data_valid pad_rx_error pad_error_sticky pad_busy pad_parallel_data_out[*]}]

# Set clock transition and uncertainty (optional but recommended for realistic timing)
set_clock_transition 0.2 [get_clocks sys_clk]
set_clock_uncertainty 0.2 [get_clocks sys_clk]

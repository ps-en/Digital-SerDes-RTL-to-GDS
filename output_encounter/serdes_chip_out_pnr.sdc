# ####################################################################

#  Created by Encounter(R) RTL Compiler v12.10-s012_1 on Sun Oct 25 08:37:23 +0600 2026

# ####################################################################

set sdc_version 1.7

set_units -capacitance 1000.0fF
set_units -time 1000.0ps

# Set the current design
current_design serdes_chip

create_clock -name "sys_clk" -add -period 10.0 -waveform {0.0 5.0} [get_ports pad_clk]
set_clock_transition 0.2 [get_clocks sys_clk]
group_path -name cg_enable_group_sys_clk -through [list \
  [get_pins u_core/data_in_latch/RC_CG_HIER_INST1/enable]  \
  [get_pins u_core/decode_data/RC_CG_HIER_INST2/enable]  \
  [get_pins u_core/encode_data/RC_CG_HIER_INST3/enable]  \
  [get_pins u_core/par_to_ser/RC_CG_HIER_INST4/enable]  \
  [get_pins u_core/tx_fsm/RC_CG_HIER_INST7/enable]  \
  [get_pins u_core/RC_CG_DECLONE_HIER_INST/enable] ]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_rst_n]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_tx_valid]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_ser_rx]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_ser_rx_valid]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_clr_error]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_loopback]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[7]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[6]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[5]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[4]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[3]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[2]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_in[0]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_tx_ready]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_ser_tx]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_ser_tx_valid]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_data_valid]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_rx_error]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_error_sticky]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports pad_busy]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[7]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[6]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[5]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[4]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[3]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[2]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[1]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 2.0 [get_ports {pad_parallel_data_out[0]}]
set_wire_load_mode "segmented"
set_wire_load_selection_group "WireAreaCon" -library "tpz973gwc"
set_dont_use [get_lib_cells tsmc18/RF1R1WX2]
set_dont_use [get_lib_cells tsmc18/RF2R1WX2]
set_dont_use [get_lib_cells tsmc18/RFRDX1]
set_dont_use [get_lib_cells tsmc18/RFRDX2]
set_dont_use [get_lib_cells tsmc18/RFRDX4]
set_dont_use [get_lib_cells tsmc18/TIEHI]
set_dont_use [get_lib_cells tsmc18/TIELO]
set_dont_use [get_lib_cells tpz973gwc/PVDD2DGZ]
set_dont_use [get_lib_cells tpz973gwc/PVSS2DGZ]
set_clock_uncertainty -setup 0.2 [get_clocks sys_clk]
set_clock_uncertainty -hold 0.2 [get_clocks sys_clk]

# Load BOTH the standard cell library and the IO pad library
set_attribute library "/home/buet/Downloads/digital/180nm/dig/lib/slow.lib /home/buet/Downloads/digital/180nm/dig/lib/tpz973gwc.lib"

# Read your core Verilog, sub-modules, and the new wrapper
read_hdl -v2001 {serdes.v serdes_chip.v}
elaborate serdes_chip

# You can reuse your existing SDC constraints here
read_sdc serdes_constraints.sdc

# Enable low-power clock gating to optimize dynamic power
set_attribute lp_insert_clock_gating true /

synthesize -to_mapped
write_hdl -mapped > serdes_chip_netlist.v
write_sdc > serdes_chip_out.sdc
exit

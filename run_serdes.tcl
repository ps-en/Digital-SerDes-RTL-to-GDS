
set_attribute library /home/buet/Downloads/digital/180nm/dig/lib/slow.lib

file mkdir sm

read_hdl -v2001 serdes.v
elaborate serdes_top

read_sdc serdes_constraints.sdc

synthesize -to_mapped -effort medium

report timing > sm/serdes_timing.rpt
report power  > sm/serdes_power.rpt
report area   > sm/serdes_area.rpt
report gates  > sm/serdes_gates.rpt

write_hdl -mapped > serdes_netlist.v
write_sdc > serdes_out.sdc


create_library_set -name max_time\
   -timing\
    [list /home/buet/Downloads/digital/180nm/dig/lib/slow.lib\
    /home/buet/Downloads/digital/180nm/dig/lib/tpz973gwc.lib]
create_library_set -name min_time\
   -timing\
    [list /home/buet/Downloads/digital/180nm/dig/lib/fast.lib\
    /home/buet/Downloads/digital/180nm/dig/lib/tpz973gwc.lib]
create_rc_corner -name rc_min\
   -cap_table /home/buet/Downloads/digital/180nm/RC_Libs/libraries/captable/t018s6mlv.capTbl\
   -preRoute_res 1\
   -postRoute_res 1\
   -preRoute_cap 1\
   -postRoute_cap 1\
   -postRoute_xcap 1\
   -preRoute_clkres 0\
   -preRoute_clkcap 0\
   -qx_tech_file /home/buet/Downloads/digital/180nm/dig/qrc/t018s6mm.tch
create_rc_corner -name rc_max\
   -cap_table /home/buet/Downloads/digital/180nm/RC_Libs/libraries/captable/t018s6mlv.capTbl\
   -preRoute_res 1\
   -postRoute_res 1\
   -preRoute_cap 1\
   -postRoute_cap 1\
   -postRoute_xcap 1\
   -preRoute_clkres 0\
   -preRoute_clkcap 0\
   -qx_tech_file /home/buet/Downloads/digital/180nm/dig/qrc/t018s6mm.tch
create_delay_corner -name max_delay\
   -library_set max_time\
   -rc_corner rc_max
create_delay_corner -name min_delay\
   -library_set min_time\
   -rc_corner rc_min
create_constraint_mode -name const\
   -sdc_files\
    [list output_encounter/db/serdes_04_route.enc.dat/mmmc/modes/const/const.sdc]
create_analysis_view -name worst -constraint_mode const -delay_corner max_delay
create_analysis_view -name best -constraint_mode const -delay_corner min_delay
set_analysis_view -setup [list worst] -hold [list best]

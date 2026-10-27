# ==============================================================================
#  SERDES  RTL->GDSII  Physical Design  (Cadence EDI/Encounter 13.1 syntax)
#
#  Run command: encounter -nowin -init run_i.tcl
# ==============================================================================

# ------------------------------------------------------------------------------
# 0. USER SETTINGS
# ------------------------------------------------------------------------------
set TOOL_VERSION 0                
set design        "serdes_chip"
set verilog_file  "serdes_chip_netlist.v"
set sdc_file      "serdes_chip_out.sdc"
set mmmc_file     "default.view"
set lib_base_path "/home/buet/Downloads/digital/180nm/dig"
set lef_file      "${lib_base_path}/lef/all.lef"
set gds_dir       "${lib_base_path}/gds"          
set stream_map    "streamOut.map"                 
set qrc_tech      "${lib_base_path}/qrc/t018s6mm.tch"
set qrc_layermap  "${lib_base_path}/qrc/lefdef.layermap"
set pgv_lib_dir   ""
set captbl_file   "/home/buet/Downloads/digital/180nm/RC_Libs/libraries/captable/t018s6mlv.capTbl"
set use_gen_view  1               

set setup_view    "worst"                 
set hold_view     "best"
set clk_port      "pad_clk"                   
set core_util     0.75                    ;# 75% Utilization for tighter core area
set core_margin   6.0
set site_name     "tsm3site"
set do_dfm_cells  1                       ;# 1 = Mandatory well taps for TSMC 180nm
set run_ir        0               
set vdd_volt      1.8

if {$TOOL_VERSION == 0} {
    set tool_name "Encounter"; set out_dir "output_encounter"
} else {
    set tool_name "Innovus";   set out_dir "output_innovus"
}

set rpt   "${out_dir}/reports"
set trpt  "${out_dir}/timingReports"
foreach d [list $out_dir $rpt $trpt "${out_dir}/db" "${out_dir}/clk_report"] { file mkdir $d }

# ------------------------------------------------------------------------------
# helper procs
# ------------------------------------------------------------------------------
proc safe {cmd {tag ""}} {
    if {[catch {uplevel 1 $cmd} err]} {
        puts "WARN \[safe\] $tag : [string range $cmd 0 60] ... -> $err"
        return 0
    }
    return 1
}
proc set_si {val} {
    if {[catch {setDelayCalMode -SIAware $val}]} { catch {setDelayCalMode -siAware $val} }
}
proc layer_dir {lname} {
    set d ""
    catch {set d [dbGet [dbGet -p head.layers.name $lname].direction]}
    set d [string tolower [lindex $d 0]]
    if {[string match "h*" $d] || $d == "0"} { return h }
    if {[string match "v*" $d] || $d == "1"} { return v }
    return ""
}
proc banner {txt} {
    puts "\n=================================================================="
    puts "  $txt"
    puts "==================================================================\n"
}

banner "SERDES PHYSICAL DESIGN FLOW  |  tool: $tool_name  |  design: $design"

# ------------------------------------------------------------------------------
# 1. INITIALISATION
# ------------------------------------------------------------------------------
if {$use_gen_view} {
    if {$captbl_file == ""} {
        set found {}
        foreach pat {*captbl* *cap_tbl* *cap_table*} {
            catch {
                foreach p [split [string trim [exec find $lib_base_path -type f -iname $pat]] "\n"] {
                    if {$p != ""} { lappend found $p }
                }
            }
        }
        set found [lsort -unique $found]
        puts "Cap table candidates under $lib_base_path : $found"
        if {[llength $found] > 0} { set captbl_file [lindex $found 0] }
    }
    if {$captbl_file == "" || ![file exists $captbl_file]} {
        puts "ERROR: no RC capacitance table found. Set captbl_file (and/or qrc_tech) at the top of this script."
        return -code error "missing captbl_file"
    }
    puts "Using RC cap table: $captbl_file"
    set rcx ""
    if {$qrc_tech != "" && [file exists $qrc_tech]} {
        puts "Using QRC tech file: $qrc_tech"
        set rcx " -qx_tech_file {$qrc_tech}"
    }
    set mmmc_file "${out_dir}/serdes_mmmc.view"
    set fv [open $mmmc_file w]
    puts $fv "create_library_set -name min_time -timing {${lib_base_path}/lib/fast.lib ${lib_base_path}/lib/tpz973gwc.lib}"
    puts $fv "create_library_set -name max_time -timing {${lib_base_path}/lib/slow.lib ${lib_base_path}/lib/tpz973gwc.lib}"
    puts $fv "create_rc_corner -name rc_min -cap_table {$captbl_file}$rcx"
    puts $fv "create_rc_corner -name rc_max -cap_table {$captbl_file}$rcx"
    puts $fv "create_constraint_mode -name const -sdc_files {$sdc_file}"
    puts $fv "create_delay_corner -name min_delay -library_set {min_time} -rc_corner {rc_min}"
    puts $fv "create_delay_corner -name max_delay -library_set {max_time} -rc_corner {rc_max}"
    puts $fv "create_analysis_view -name worst -constraint_mode {const} -delay_corner {max_delay}"
    puts $fv "create_analysis_view -name best -constraint_mode {const} -delay_corner {min_delay}"
    puts $fv "set_analysis_view -setup {worst} -hold {best}"
    close $fv
}

foreach f [list $verilog_file $sdc_file $mmmc_file $lef_file] {
    if {![file exists $f]} { puts "ERROR: required input missing: $f"; return -code error "missing $f" }
}

set init_gnd_net   VSS
set init_pwr_net   VDD
set init_lef_file  $lef_file
set init_verilog   $verilog_file
set init_top_cell  $design
set init_mmmc_file $mmmc_file
set init_io_file   "chip.io"

init_design

safe {setMultiCpuUsage -localCpu 4} cpu
safe {setDesignMode -process 180} process

# P&R copy of the Genus SDC to safely map ideal synthesis latency constraints
set pnr_sdc "${out_dir}/[file rootname [file tail $sdc_file]]_pnr.sdc"
set fin [open $sdc_file r]; set fout [open $pnr_sdc w]
while {[gets $fin line] >= 0} {
    if {[regexp {^\s*set_clock_latency} $line]} { puts $fout "# (removed for P&R) $line"; continue }
    puts $fout $line
}
close $fin; close $fout
safe {
    set cm [lindex [all_constraint_modes -active] 0]
    if {$cm != ""} { update_constraint_mode -name $cm -sdc_files $pnr_sdc }
} sdc_bind

globalNetConnect VDD -type pgpin -pin VDD -inst * -module {}
globalNetConnect VSS -type pgpin -pin VSS -inst * -module {}
globalNetConnect VDD -type tiehi -inst * -module {}
globalNetConnect VSS -type tielo -inst * -module {}

safe {set_analysis_view -setup [list $setup_view] -hold [list $hold_view]} analysis_view
safe {setAnalysisMode -analysisType onChipVariation -cppr both} ocv
safe {fit} fit

safe {checkDesign -all -noHtml -outfile ${rpt}/00_checkDesign_init.rpt} checkDesign
safe {check_timing -verbose > ${rpt}/00_check_timing_init.rpt} check_timing

# ------------------------------------------------------------------------------
# 2. FLOORPLAN 
# ------------------------------------------------------------------------------
floorPlan -site $site_name -r 1.0 $core_util $core_margin $core_margin $core_margin $core_margin
safe {uiSetTool select}
safe {fit}
safe {setPlaceMode -placeIoPins true} io_pins
safe {setMaxRouteLayer 6} maxlayer

# Stretching module guides to span the entire core prevents 99.5% TU bottleneck crashes
set cb  [lindex [dbGet top.fPlan.coreBox] 0]
set llx [lindex $cb 0] ; set lly [lindex $cb 1] ; set urx [lindex $cb 2] ; set ury [lindex $cb 3]
set guide_mods {}
safe {set guide_mods [dbGet top.hInst.hInsts.name]} list_mods
foreach m {tx_fsm rx_fsm data_in_latch encode_data par_to_ser ser_to_par decode_data rx_fsm} { if {[lsearch $guide_mods $m] < 0} { lappend guide_mods $m } }
foreach m $guide_mods {
    safe {setObjFPlanBox Module $m $llx $lly $urx $ury} guide_$m
}
safe {checkFPlan -reportUtil -outfile ${rpt}/01_checkFPlan.rpt} checkFPlan

# ------------------------------------------------------------------------------
# 3. POWER PLAN
# ------------------------------------------------------------------------------
set hL Metal5 ; set vL Metal6
set d5 [layer_dir Metal5]
if {$d5 == "v"} { set hL Metal6 ; set vL Metal5 }

setAddRingMode   -stacked_via_bottom_layer Metal1 -stacked_via_top_layer Metal6
safe {setAddStripeMode -stacked_via_bottom_layer Metal1 -stacked_via_top_layer Metal6} stripe_mode

addRing -nets {VDD VSS} -type core_rings -follow core \
    -layer [list top $hL bottom $hL left $vL right $vL] \
    -width 1.5 -spacing 0.8 -offset 0.8 -center 1 \
    -jog_distance 0.4 -threshold 0.4

addStripe -nets {VDD VSS} -layer $vL -direction vertical \
    -width 1.5 -spacing 0.8 -set_to_set_distance 40 \
    -start_from left -start_x 10 \
    -padcore_ring_top_layer_limit Metal6 -padcore_ring_bottom_layer_limit Metal4 \
    -block_ring_top_layer_limit Metal6 -block_ring_bottom_layer_limit Metal4 \
    -merge_stripes_value 0.4

# Proven, 0-DRC sroute command verified for Encounter 13.1 - UPDATED WITH PAD PINS
sroute -connect { corePin padPin padRing floatingStripe } \
    -layerChangeRange { Metal1 Metal6 } \
    -blockPinTarget { nearestRingStripe nearestTarget } \
    -padPinPortConnect { allPort oneGeom } \
    -stripeSCpinTarget { blockring padring ring stripe ringpin blockpin } \
    -checkAlignedSecondaryPin 1 -blockPin useLef -allowJogging 1 \
    -crossoverViaBottomLayer Metal1 -allowLayerChange 1 \
    -targetViaTopLayer Metal6 -crossoverViaTopLayer Metal6 \
    -targetViaBottomLayer Metal1 -nets { VSS VDD }

safe {verifyConnectivity -type special -noAntenna -report ${rpt}/01_power_connectivity.rpt} pg_conn
safe {saveDesign ${out_dir}/db/serdes_01_floorplan.enc} save_fp

# ------------------------------------------------------------------------------
# 4. DFM CELLS
# ------------------------------------------------------------------------------
if {$do_dfm_cells} {
    safe {addEndCap -preCap FILL1 -postCap FILL1 -prefix ENDCAP} endcap
    safe {addWellTap -cell FILL1 -cellInterval 30 -prefix WELLTAP} welltap
}

# ------------------------------------------------------------------------------
# 5. PLACEMENT + PRE-CTS OPT
# ------------------------------------------------------------------------------
set_si false
setPlaceMode -fp false -timingDriven true -congEffort high -reorderScan false
safe {setPlaceMode -congRepairEffort high} cong_repair
safe {setPlaceMode -maxDensity 0.7} maxdens
placeDesign -prePlaceOpt
checkPlace ${rpt}/02_checkPlace.rpt
safe {reportCongestion -hotSpot} congestion
safe {checkPinAssignment} pins

timeDesign -preCTS -idealClock -pathReports -drvReports -slackReports \
    -numPaths 50 -prefix serdes_preCTS -outDir $trpt

setOptMode -fixCap true -fixTran true -fixFanoutLoad true
optDesign -preCTS

timeDesign -preCTS -idealClock -pathReports -drvReports -slackReports \
    -numPaths 50 -prefix serdes_preCTS_opt -outDir $trpt
safe {saveDesign ${out_dir}/db/serdes_02_place.enc} save_place

# ------------------------------------------------------------------------------
# 6. CLOCK TREE SYNTHESIS
# ------------------------------------------------------------------------------
banner "CTS"
if {$TOOL_VERSION == 0} {
    set clkbufs {}
    safe {set clkbufs [lsort -unique [dbGet [dbGet -p head.libCells.name CLKBUF*].name]]} bufs
    if {[llength $clkbufs] == 0} {
        safe {set clkbufs [lsort -unique [dbGet [dbGet -p head.libCells.name BUFX*].name]]} bufs2
    }

    set cts_spec "${out_dir}/clock.ctstch"
    if {![safe {createClockTreeSpec -bufferList $clkbufs -file $cts_spec} gen_spec] || ![file exists $cts_spec]} {
        set fp [open $cts_spec w]
        puts $fp "AutoCTSRootPin $clk_port"
        puts $fp "MaxDelay 3.0ns"
        puts $fp "MinDelay 0.0ns"
        puts $fp "MaxSkew 300ps"
        puts $fp "SinkMaxTran 500ps"
        puts $fp "BufMaxTran 500ps"
        puts $fp "Buffer $clkbufs"
        puts $fp "NoGating NO"
        puts $fp "DetailReport YES"
        puts $fp "SetDPinAsSync NO"
        puts $fp "SetIoPinAsSync NO"
        puts $fp "RouteClkNet YES"
        puts $fp "PostOpt YES"
        puts $fp "OptAddBuffer YES"
        puts $fp "End"
        close $fp
    }
    specifyClockTree -clkfile $cts_spec
    safe {setCTSMode -routeClkNet true} ctsmode
    clockDesign -specFile $cts_spec -outDir ${out_dir}/clk_report -fixedInstBeforeCTS
} else {
    safe {create_ccopt_clock_tree_spec -file ${out_dir}/ccopt.spec} ccspec
    ccopt_design
}

# Explicitly propagate clock to prevent artificial 0.000ns ideal setup slacks
safe {
    set_interactive_constraint_modes [all_constraint_modes -active]
    set_propagated_clock [all_clocks]
    set_interactive_constraint_modes {}
} propagate_clk
safe {report_clocks > ${rpt}/03_clocks_after_cts.rpt} clocks_cts

timeDesign -postCTS -pathReports -drvReports -slackReports -numPaths 50 \
    -prefix serdes_postCTS_setup -outDir $trpt
timeDesign -postCTS -hold -pathReports -slackReports -numPaths 50 \
    -prefix serdes_postCTS_hold  -outDir $trpt

optDesign -postCTS
optDesign -postCTS -hold

timeDesign -postCTS -pathReports -drvReports -slackReports -numPaths 50 \
    -prefix serdes_postCTS_opt_setup -outDir $trpt
timeDesign -postCTS -hold -pathReports -slackReports -numPaths 50 \
    -prefix serdes_postCTS_opt_hold  -outDir $trpt
safe {reportClockTree -postRoute -report ${rpt}/03_clock_tree_postCTS.rpt} clktree
safe {saveDesign ${out_dir}/db/serdes_03_cts.enc} save_cts

# ------------------------------------------------------------------------------
# 7. ROUTING + POST-ROUTE OPT
# ------------------------------------------------------------------------------
banner "ROUTING"
set_si true
setNanoRouteMode -quiet -routeWithSiDriven true -routeWithTimingDriven true \
    -routeTdrEffort 5 -drouteFixAntenna true \
    -routeBottomRoutingLayer 1 -routeTopRoutingLayer 6
safe {setNanoRouteMode -quiet -drouteUseMultiCutViaEffort medium} multicut
routeDesign

if {$qrc_tech != "" && [file exists $qrc_tech]} {
    # TQRC enabled via medium effort (automatically uses t018s6mm.tch bound in create_rc_corner)
    if {![safe {setExtractRCMode -engine postRoute -effortLevel medium -coupled true -capFilterMode relAndCoup} rc_tqrc]} {
        safe {setExtractRCMode -engine postRoute -effortLevel low -coupled true -capFilterMode relAndCoup} rc_fallback
    }
} else {
    safe {setExtractRCMode -engine postRoute -effortLevel low -coupled true -capFilterMode relAndCoup} rc_low
}
setAnalysisMode -analysisType onChipVariation -cppr both

timeDesign -postRoute -pathReports -drvReports -slackReports -numPaths 50 \
    -prefix serdes_postRoute_setup -outDir $trpt
timeDesign -postRoute -hold -pathReports -slackReports -numPaths 50 \
    -prefix serdes_postRoute_hold  -outDir $trpt

optDesign -postRoute
optDesign -postRoute -hold
safe {saveDesign -rc ${out_dir}/db/serdes_04_route.enc} save_route

# ------------------------------------------------------------------------------
# 8. FILLER + PHYSICAL VERIFICATION (No addMetalFill to avoid M1 VDD shorts)
# ------------------------------------------------------------------------------
banner "FILLER + VERIFY"
addFiller -cell {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1} -prefix FILLER
safe {applyGlobalNets} gnets_after_fill

verifyGeometry     -report ${rpt}/10_drc.rpt
verifyConnectivity -type all -noAntenna -report ${rpt}/10_connectivity.rpt
safe {verifyProcessAntenna -report ${rpt}/10_antenna.rpt} antenna
safe {verify_drc -report ${rpt}/10_verify_drc.rpt} verify_drc
safe {checkDesign -all -noHtml -outfile ${rpt}/10_checkDesign_final.rpt} checkDesign_final

# ------------------------------------------------------------------------------
# 9. RC EXTRACTION
# ------------------------------------------------------------------------------
banner "RC EXTRACTION"
extractRC

# Export multi-corner SPEF files
safe {rcOut -spef ${out_dir}/${design}_max.spef -rc_corner rc_max} spef_max
safe {rcOut -spef ${out_dir}/${design}_min.spef -rc_corner rc_min} spef_min
safe {rcOut -spef ${out_dir}/${design}.spef     -rc_corner rc_max} spef_out

# Encounter 13.1 valid RC/net reporting
safe {reportNetStat > ${rpt}/20_rc_net_stat.rpt} rc_netstat
safe {summaryReport -noHtml -outfile ${rpt}/20_extract_summary.rpt} sum_rc

# ------------------------------------------------------------------------------
# 10. FINAL SIGN-OFF STYLE REPORTS
# ------------------------------------------------------------------------------
banner "FINAL REPORTS"
timeDesign -postRoute -pathReports -drvReports -slackReports -numPaths 100 \
    -prefix serdes_final_setup -outDir $trpt
timeDesign -postRoute -hold -pathReports -slackReports -numPaths 100 \
    -prefix serdes_final_hold  -outDir $trpt
safe {report_timing -late  -max_paths 50 > ${rpt}/30_timing_setup.rpt} t_setup
safe {report_timing -early -max_paths 50 > ${rpt}/30_timing_hold.rpt}  t_hold
safe {report_timing -late -unconstrained -max_paths 20 > ${rpt}/30_timing_unconstrained.rpt} t_unc
safe {report_constraint -all_violators > ${rpt}/31_all_violators.rpt} violators
safe {report_constraint -drv_violation_type {max_capacitance max_transition max_fanout} -all_violators > ${rpt}/31_drv_violators.rpt} drv
safe {check_timing -verbose > ${rpt}/32_check_timing_final.rpt} ct_final
safe {reportClockTree -postRoute -report ${rpt}/33_clock_tree_final.rpt} clk_final
safe {report_clocks > ${rpt}/33_clocks.rpt} clocks

safe {summaryReport -noHtml -outfile ${rpt}/40_summary.rpt} summary
safe {reportGateCount -level 10 -limit 100 -outfile ${rpt}/40_gate_count.rpt} gates
safe {report_area -detail -out_file ${rpt}/40_area.rpt} area

safe {report_route -summary > ${rpt}/50_route_summary.rpt} route_sum
safe {reportCongestion -hotSpot > ${rpt}/50_congestion.rpt} cong_final
safe {reportNetStat > ${rpt}/50_net_stat.rpt} netstat

safe {set_default_switching_activity -input_activity 0.2 -seq_activity 0.2} activity
safe {report_power -outfile ${rpt}/60_power.rpt} power
safe {report_power -hierarchy all -outfile ${rpt}/60_power_hier.rpt} power_hier
safe {report_power -clock_network all -outfile ${rpt}/60_power_clock.rpt} power_clk

# ------------------------------------------------------------------------------
# 11. IR DROP / RAIL ANALYSIS 
# ------------------------------------------------------------------------------
banner "IR DROP"
if {$run_ir} {
    set ir_dir "${rpt}/ir_drop"
    file mkdir $ir_dir
    safe {report_power -rail_analysis_format VS -outfile ${ir_dir}/static_VDD_VSS.pp} pp_file

    if {[llength [info commands set_rail_analysis_mode]]} {
        safe {set_rail_analysis_mode -method static -accuracy hd -analysis_view $setup_view \
              -power_switch_eco false -extraction_tech_file $qrc_tech} ir_mode
        safe {set_pg_nets -net VDD -voltage $vdd_volt -threshold [expr {$vdd_volt*0.95}] -force} ir_vdd
        safe {set_pg_nets -net VSS -voltage 0 -threshold [expr {$vdd_volt*0.05}] -force} ir_vss
        safe {set_power_data -format current -scale 1 ${ir_dir}/static_VDD_VSS.ptiavg} ir_pdata
        safe {analyze_rail -type net -results_directory $ir_dir VDD} ir_vdd_run
        safe {analyze_rail -type net -results_directory $ir_dir VSS} ir_vss_run
    } elseif {[llength [info commands setRailAnalysisMode]]} {
        safe {setRailAnalysisMode -method static -accuracy hd -analysisView $setup_view \
              -extractionTechFile $qrc_tech -powerGridLibrary $pgv_lib_dir} ir_old_mode
        safe {analyzeRail -type net -outputDir $ir_dir VDD} ir_old_vdd
        safe {analyzeRail -type net -outputDir $ir_dir VSS} ir_old_vss
    } else {
        puts "NOTE: no rail-analysis commands in this build -> only the static current file was written."
    }
}

# ------------------------------------------------------------------------------
# 12. DELIVERABLES
# ------------------------------------------------------------------------------
banner "EXPORT"
safe {saveNetlist ${out_dir}/${design}_pr.v} nl
safe {saveNetlist ${out_dir}/${design}_pr_pg.v -includePowerGround} nl_pg
safe {saveNetlist ${out_dir}/${design}_pr_phys.v -includePhysicalCell {FILL1 FILL2 FILL4 FILL8 FILL16 FILL32 FILL64}} nl_phys
safe {defOut -floorplan -netlist -routing ${out_dir}/${design}.def} def
safe {write_sdc ${out_dir}/${design}_pr.sdc} sdc
if {![safe {write_sdf -view $setup_view -nonegchecks -precision 4 ${out_dir}/${design}_postroute.sdf} sdf1]} {
    safe {write_sdf -nonegchecks ${out_dir}/${design}_postroute.sdf} sdf2
}
safe {lefOut ${out_dir}/${design}.lef} lefout

set merge_list [glob -nocomplain ${gds_dir}/*.gds ${gds_dir}/*.gds2 ${gds_dir}/*.gdsii]
set so_cmd "streamOut ${out_dir}/${design}.gds -units 2000 -mode ALL"
if {[file exists $stream_map]} { append so_cmd " -mapFile $stream_map" } else { puts "WARN: $stream_map not found - GDS layer numbers will be default!" }
if {[llength $merge_list]} { append so_cmd " -merge {$merge_list}" }
safe $so_cmd gds

saveDesign -rc ${out_dir}/${design}_final.enc

banner "FLOW COMPLETE - see $rpt and $trpt"
puts "Key files:"
puts "  timing  : ${rpt}/30_timing_*.rpt, ${rpt}/31_*violators.rpt, ${trpt}/serdes_final_*"
puts "  power   : ${rpt}/60_power*.rpt"
puts "  area    : ${rpt}/40_*.rpt"
puts "  DRC/LVS : ${rpt}/10_*.rpt"
puts "  RC      : ${out_dir}/${design}_max.spef, ${out_dir}/${design}_min.spef, ${rpt}/20_*.rpt"
puts "  GDS     : ${out_dir}/${design}.gds"

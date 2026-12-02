set here [file dirname [file normalize [info script]]]
set src [file dirname $here]
set dest [file normalize [file join $src .. .. Vivado Servo_Simple_build]]
set build_tops {simple_cla4_top simple_servo_top}
if {$argc>0} {set build_tops $argv}
foreach top $build_tops {
 create_project -in_memory -part xc7s50csga324-1
 read_verilog [list [file join $src cla4.v] [file join $src simd8.v] [file join $src top.v] [file join $src top4.v]]
 synth_design -top $top -part xc7s50csga324-1 -flatten_hierarchy none
 set xdc boolean.xdc
 if {$top eq "simple_cla4_top"} {set xdc boolean_cla4.xdc}
 read_xdc [list [file join $src $xdc]]
 update_timing
 report_clocks
 if {[llength [get_clocks demo1m]]!=1} {error "Generated clock not constrained"}
 if {abs([get_property PERIOD [get_clocks demo1m]]-1000)>0.001} {error "Wrong demo clock period"}
 opt_design
 place_design
 phys_opt_design
 route_design
 set dir [file join $dest $top]
 file mkdir $dir
 report_timing_summary -delay_type min_max -report_unconstrained -file [file join $dir timing.rpt]
 report_clocks -file [file join $dir clocks.rpt]
 report_utilization -file [file join $dir utilization.rpt]
 report_drc -file [file join $dir drc.rpt]
 report_io -file [file join $dir io.rpt]
 report_cdc -details -file [file join $dir cdc.rpt]
 foreach kind {max min} {
  set bad [get_timing_paths -quiet -delay_type $kind -slack_lesser_than 0 -max_paths 1]
  if {[llength $bad]} {error "Timing failed ($kind); no bitstream approved"}
 }
 write_checkpoint -force [file join $dir routed.dcp]
 write_verilog -force -mode funcsim [file join $dir mapped.v]
 write_bitstream -force [file join $src $top.bit]
 close_project
}

set root [file dirname [file dirname [file normalize [info script]]]]
set mode [lindex $argv 0]
if {[catch {
    if {[version -short] ne "2025.2"} {error "Vivado 2025.2 required"}
    create_project checksum_demo [file join $root project] -part xc7z020clg484-1
    set_property target_language Verilog [current_project]
    set_property simulator_language Mixed [current_project]
    set_param general.maxThreads 4
    set files {}
    foreach f [concat [glob [file join $root rtl *.v]] [glob [file join $root rtl *.sv]]] {
        if {[file tail $f] in {pre6_cpu_top.v pre6_ees331_top.sv}} {continue}
        lappend files $f
    }
    add_files -norecurse $files
    add_files -norecurse [glob [file join $root data *.mem]]
    create_ip -name vio -vendor xilinx.com -library ip -version 3.0 -module_name demo_vio
    set_property -dict [list CONFIG.C_NUM_PROBE_IN {4} CONFIG.C_PROBE_IN0_WIDTH {256} CONFIG.C_PROBE_IN1_WIDTH {160} CONFIG.C_PROBE_IN2_WIDTH {64} CONFIG.C_PROBE_IN3_WIDTH {32} CONFIG.C_NUM_PROBE_OUT {1} CONFIG.C_PROBE_OUT0_WIDTH {1} CONFIG.C_PROBE_OUT0_INIT_VAL {0x0} CONFIG.C_EN_PROBE_IN_ACTIVITY {0}] [get_ips demo_vio]
    generate_target all [get_ips demo_vio]
    add_files -fileset sim_1 -norecurse [glob [file join $root tb *.sv]]
    set_property top checksum_demo_top [get_filesets sources_1]
    set bench tb_checksum_demo
    if {$mode eq "negative"} {set bench tb_checker_negative}
    if {$mode eq "display"} {set bench tb_display_pins}
    set_property top $bench [get_filesets sim_1]
    set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
    if {$mode ne "create"} {
        launch_simulation -mode behavioral
        log_wave -r /*
        run all
        close_sim
        puts "DEMO_BEHAVIORAL_COMPLETE top=$bench"
    }
    if {$mode eq "full"} {
        add_files -fileset constrs_1 -norecurse [file join $root constraints ees331_demo.xdc]
        add_files -fileset constrs_1 -norecurse [file join $root constraints human_io.xdc]
        set_property USED_IN_SYNTHESIS false [get_files *human_io.xdc]
        set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs synth_1]
        launch_runs synth_1 -jobs 4
        wait_on_run synth_1
        if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
        set fh [open [file join $root project checksum_demo.runs synth_1 runme.log] r]
        set synth_log [read $fh];close $fh
        if {[regexp {(?m)^CRITICAL WARNING:|^ERROR:} $synth_log]} {error "Synthesis has an error or critical warning"}
        launch_runs impl_1 -to_step route_design -jobs 4
        wait_on_run impl_1
        if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Routing failed"}
        open_run impl_1
        if {[llength [get_pins -hier -regexp {^.*/request_sync_reg\[0\]/D$}]]!=1 ||
            [llength [get_pins -hier -regexp {^.*/sw_meta_reg\[[0-9]+\]/D$}]]!=4} {error "First synchronizer exception targets changed"}
        file mkdir [file join $root reports]
        report_timing_summary -delay_type min_max -report_unconstrained -file [file join $root reports timing.rpt]
        report_timing -delay_type max -max_paths 10 -file [file join $root reports critical_paths.rpt]
        report_utilization -hierarchical -file [file join $root reports utilization.rpt]
        report_drc -file [file join $root reports drc.rpt]
        report_route_status -file [file join $root reports route.rpt]
        report_power -file [file join $root reports power.rpt]
        set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
        set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
        set violations [get_drc_violations -quiet -filter {SEVERITY == Error}]
        if {$setup<0 || $hold<0 || [llength $violations]} {error "Gate failed setup=$setup hold=$hold DRCerrors=[llength $violations]"}
        write_debug_probes -force [file join $root reports checksum_demo.ltx]
        write_bitstream -force [file join $root reports checksum_demo.bit]
        puts "DEMO_ROUTED_PASS setup=$setup hold=$hold"
    }
    close_project
    puts "DEMO_FLOW_COMPLETE mode=$mode"
} message options]} {
    puts "DEMO_FLOW_FAILED=$message"
    puts [dict get $options -errorinfo]
    exit 1
}
exit 0

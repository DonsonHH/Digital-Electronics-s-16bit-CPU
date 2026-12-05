# Vivado 2026.1: frequency, action, optional new output directory.
# vivado -mode batch -source build_board.tcl -tclargs 100 sim C:/CPU_DEMO/work100
set bundle [file dirname [file normalize [info script]]]

# Use the repository's canonical AC1 core. Stage the complete sources in the
# requested working directory before Vivado reads them.
proc stage_board_sources {bundle output} {
    set src [file join $bundle source]
    set core [file normalize [file join $bundle .. .. "CPU\u6838\u5fc3\u8bbe\u8ba1" Vivado rtl]]
    set core_files {addsub16_cla.v alu16.v branch_target16.v cla16.v cla4_pg.v datapath_core.sv flags_reg.v imm_ext16.v isa_decode.v operand_forward.v pc16.v regfile4x16.v sync_memories.v}
    foreach name $core_files {
        if {![file isfile [file join $core $name]]} {
            error "Missing canonical AC1 RTL $name. Include CPU core sources in the checkout."
        }
    }
    set staged [file join $output inputs]
    set rtl [file join $staged rtl]
    file mkdir $rtl
    foreach name $core_files {file copy -- [file join $core $name] [file join $rtl $name]}
    foreach file [glob -directory [file join $src rtl] *.sv *.svh] {
        file copy -- $file [file join $rtl [file tail $file]]
    }
    foreach dir {constraints data tb} {file copy -- [file join $src $dir] [file join $staged $dir]}
    return $staged
}

proc create_board_project {bundle output frequency} {
    set src [stage_board_sources $bundle $output]
    create_project board_frequency [file join $output project] -part xc7z020clg484-1
    set_property target_language Verilog [current_project]
    set_property simulator_language Mixed [current_project]
    set_property XPM_LIBRARIES {XPM_CDC} [current_project]
    set_param general.maxThreads 3

    set rtl [file join $src rtl]
    add_files -norecurse [concat [glob -directory $rtl *.v] [glob -directory $rtl *.sv]]
    add_files -norecurse [glob -directory [file join $src data] *.mem]
    foreach fileset {sources_1 sim_1} {
        set_property include_dirs [list $rtl] [get_filesets $fileset]
    }

    create_ip -name vio -vendor xilinx.com -library ip -version 3.0 -module_name teacher_vio
    set_property -dict {
        CONFIG.C_NUM_PROBE_IN 5
        CONFIG.C_PROBE_IN0_WIDTH 256
        CONFIG.C_PROBE_IN1_WIDTH 160
        CONFIG.C_PROBE_IN2_WIDTH 64
        CONFIG.C_PROBE_IN3_WIDTH 32
        CONFIG.C_PROBE_IN4_WIDTH 256
        CONFIG.C_NUM_PROBE_OUT 2
        CONFIG.C_PROBE_OUT0_WIDTH 1
        CONFIG.C_PROBE_OUT0_INIT_VAL 0x0
        CONFIG.C_PROBE_OUT1_WIDTH 9
        CONFIG.C_PROBE_OUT1_INIT_VAL 0x0
        CONFIG.C_EN_PROBE_IN_ACTIVITY 0
    } [get_ips teacher_vio]
    generate_target all [get_ips teacher_vio]

    create_bd_design board_clocks
    set clock [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 cw0]
    set_property -dict [list \
        CONFIG.PRIM_IN_FREQ 100.000 CONFIG.PRIM_SOURCE No_buffer \
        CONFIG.PRIMITIVE MMCM CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 200.000 \
        CONFIG.CLKOUT2_USED true CONFIG.CLKOUT2_REQUESTED_OUT_FREQ [format %.3f $frequency] \
        CONFIG.USE_LOCKED true CONFIG.USE_RESET true] $clock
    set ref [create_bd_port -dir I -type clk -freq_hz 100000000 ref_clk]
    set reset [create_bd_port -dir I -type rst reset]
    set_property CONFIG.POLARITY ACTIVE_HIGH $reset
    set cpu [create_bd_port -dir O -type clk cpu_clk]
    set diag [create_bd_port -dir O -type clk diag_clk]
    set locked [create_bd_port -dir O locked]
    connect_bd_net $ref [get_bd_pins cw0/clk_in1]
    connect_bd_net $reset [get_bd_pins cw0/reset]
    connect_bd_net $cpu [get_bd_pins cw0/clk_out2]
    connect_bd_net $diag [get_bd_pins cw0/clk_out1]
    connect_bd_net $locked [get_bd_pins cw0/locked]
    validate_bd_design
    save_bd_design
    if {[get_property CONFIG.FREQ_HZ $cpu] != $frequency*1000000 ||
        [get_property CONFIG.FREQ_HZ $diag] != 200000000} {error "Unexpected propagated clocks"}

    set archived [open [file join $bundle images f$frequency clock_readback.tsv] r]
    try {
        gets $archived
        while {[gets $archived row] >= 0} {
            lassign [split $row "\t"] key expected
            if {![string match {CONFIG.*} $key]} {continue}
            set got [get_property $key $clock]
            if {[string is double -strict $expected] && [string is double -strict $got]} {
                if {double($got) != double($expected)} {error "Clock parameter $key: expected $expected, got $got"}
            } elseif {![string equal -nocase $expected $got]} {
                error "Clock parameter $key: expected $expected, got $got"
            }
        }
    } finally {close $archived}

    set bd [get_files */board_clocks.bd]
    generate_target all $bd
    add_files -norecurse [make_wrapper -files $bd -top]
    add_files -fileset sim_1 -norecurse [file join $src tb f$frequency tb_teacher_frequency.sv]
    set_property top teacher_validation_top [get_filesets sources_1]
    set_property top tb_teacher_frequency [get_filesets sim_1]
    set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
    foreach xdc {ees331.xdc human_io.xdc} {
        add_files -fileset constrs_1 -norecurse [file join $src constraints $xdc]
    }
    set_property USED_IN_SYNTHESIS false [get_files *human_io.xdc]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
}

proc simulate_board {output} {
    launch_simulation -mode behavioral
    log_wave -r /*
    run all
    close_sim
    set log [file join $output project board_frequency.sim sim_1 behav xsim simulate.log]
    set input [open $log r]
    try {set records [read $input]} finally {close $input}
    foreach marker {ACTUAL_IP_PERIODS_PASS FREQUENCY_METER_SIM_PASS TEACHER_BOARD_SIM_PASS} {
        set match [regexp -inline -line "^$marker ?.*$" $records]
        if {[llength $match] == 0} {error "Missing $marker in $log"}
        puts [lindex $match 0]
    }
    if {[regexp {(?im)^(?:Fatal:|ERROR:)} $records]} {error "XSim reported an error: $log"}
    puts "XSim log: $log"
}

proc implement_board {output} {
    set reports [file join $output reports]
    file mkdir $reports
    set_property AUTO_INCREMENTAL_CHECKPOINT 0 [get_runs synth_1]
    launch_runs synth_1 -jobs 2
    wait_on_run synth_1
    if {![string match {synth_design Complete!*} [get_property STATUS [get_runs synth_1]]]} {
        error "Synthesis did not complete. Check synth_1 logs."
    }
    launch_runs impl_1 -to_step route_design -jobs 2
    wait_on_run impl_1
    if {![string match {route_design Complete!*} [get_property STATUS [get_runs impl_1]]]} {
        error "Routing did not complete. Check impl_1 logs."
    }
    open_run impl_1
    report_timing_summary -delay_type min_max -report_unconstrained -file [file join $reports timing.rpt]
    report_utilization -hierarchical -file [file join $reports hierarchy.rpt]
    report_clocks -file [file join $reports clocks.rpt]
    report_cdc -file [file join $reports cdc.rpt]
    report_drc -file [file join $reports drc.rpt]
    set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
    set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
    if {![string is double -strict $setup] || ![string is double -strict $hold] ||
        $setup < 0 || $hold < 0 ||
        [llength [get_drc_violations -quiet -filter {SEVERITY == Error}]] > 0} {
        error "Timing or DRC gate failed. Setup=$setup hold=$hold. Check $reports."
    }
    write_debug_probes [file join $reports board_frequency.ltx]
    write_bitstream [file join $reports board_frequency.bit]
    puts "REBUILD_PASS setup_ns=$setup hold_ns=$hold path=$reports"
}

if {[catch {
    if {[version -short] ne "2026.1"} {error "Use Vivado 2026.1 to rebuild this IP/project."}
    if {[llength $argv] > 3} {error "Usage: 100|110|115 project|sim|build ?new_output_directory?"}
    lassign $argv frequency action output
    if {$frequency eq ""} {set frequency 100}
    if {$action eq ""} {set action sim}
    if {$frequency ni {100 110 115} || $action ni {project sim build}} {
        error "Usage: 100|110|115 project|sim|build ?new_output_directory?"
    }
    if {$output eq ""} {set output [file join $bundle work [format {f%d_%d} $frequency [clock milliseconds]]]}
    set output [file normalize $output]
    if {[file exists $output]} {error "Choose a new output directory: $output"}
    create_board_project $bundle $output $frequency
    puts "PROJECT_READY [file join $output project board_frequency.xpr]"
    if {$action ne "project"} {simulate_board $output}
    if {$action eq "build"} {implement_board $output}
    close_project
} message options]} {
    puts stderr [dict get $options -errorinfo]
    exit 1
}
exit 0

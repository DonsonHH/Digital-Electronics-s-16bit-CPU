if {[catch {
    if {$env(DEMO_CONFIRMED_BOARD) ne "EES-331"} {error "Physical target not confirmed"}
    open_hw_manager
    connect_hw_server -url localhost:3121
    set target [get_hw_targets $env(DEMO_TARGET)]
    if {[llength [get_hw_targets]]!=1 || [llength $target]!=1} {error "Require the single confirmed EES-331 target"}
    current_hw_target $target
    set_property PARAM.FREQUENCY 6000000 $target
    open_hw_target $target
    set dev [get_hw_devices -filter {PART == xc7z020}]
    if {[llength $dev]!=1} {error "Expected one xc7z020"}
    current_hw_device $dev
    set_property PROBES.FILE $env(DEMO_LTX) $dev
    if {$env(DEMO_PROGRAM)==1} {
        set_property PROGRAM.FILE $env(DEMO_BIT) $dev
        program_hw_devices $dev
        puts "DEMO_PROGRAMMED target=$target device=$dev"
    }
    refresh_hw_device $dev
    set vio [get_hw_vios -of_objects $dev]
    if {[llength $vio]!=1} {error "Expected exactly one demo VIO"}
    set state [get_hw_probes $env(DEMO_STATE) -of_objects $vio]
    set perf [get_hw_probes $env(DEMO_PERF) -of_objects $vio]
    set check [get_hw_probes $env(DEMO_CHECK) -of_objects $vio]
    set display [get_hw_probes $env(DEMO_DISPLAY) -of_objects $vio]
    set reset [get_hw_probes $env(DEMO_RESET) -of_objects $vio]
    foreach p [list $state $perf $check $display $reset] {if {[llength $p]!=1} {error "Probe lookup failed"}}
    set out [open snapshots.tsv w]
    puts $out "label\ttimestamp_ms\tstate\tperf\tcheck\tdisplay"
    proc snapshot {label} {
        global vio state perf check display out
        refresh_hw_vio $vio
        puts $out "$label\t[clock milliseconds]\t[get_property INPUT_VALUE $state]\t[get_property INPUT_VALUE $perf]\t[get_property INPUT_VALUE $check]\t[get_property INPUT_VALUE $display]"
        flush $out
    }
    after 150
    snapshot auto_start
    puts "DEMO_HW_READY"
    flush stdout
    if {$env(DEMO_OBSERVE)==1} {
        for {set i 0} {$i<5} {incr i} {after 100;snapshot observe_$i}
    } elseif {$env(DEMO_WATCH)==1} {
        set seen_reset 0
        for {set i 0} {$i<900} {incr i} {
            after 100
            snapshot button_$i
            set c [get_property INPUT_VALUE $check]
            if {[expr 0x$c & 16]} {set seen_reset 1}
            if {$seen_reset && ([expr 0x$c & 19]==3)} {
                snapshot physical_S1_restarted
                puts "DEMO_PHYSICAL_S1_PASS"
                break
            }
            if {[file exists stop_watch]} {break}
        }
        if {!$seen_reset} {error "Physical S1 assertion was not captured"}
        if {$i>=900} {error "Physical S1 release/completion was not captured"}
    } else {
        set_property OUTPUT_VALUE 1 $reset
        commit_hw_vio $reset
        after 100
        snapshot debug_reset_asserted
        set_property OUTPUT_VALUE 0 $reset
        commit_hw_vio $reset
        after 100
        snapshot restarted
        for {set i 0} {$i<5} {incr i} {after 100;snapshot stable_$i}
    }
    close $out
    close_hw_target
    disconnect_hw_server
    close_hw_manager
    puts "DEMO_HW_COMPLETE"
} message options]} {
    puts "DEMO_HW_FAILED=$message"
    puts [dict get $options -errorinfo]
    exit 1
}
exit 0

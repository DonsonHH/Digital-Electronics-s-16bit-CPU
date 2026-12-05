# Source in the Vivado Tcl Console. This does not program or drive the board.
namespace eval ::cpu_demo {
    variable folder [file dirname [file normalize [info script]]]
    variable vio {}
    variable probes {}
    variable frequency {}
    source [file join $folder expected.tcl]
}

proc cpu_demo::connect {} {
    open_hw_manager
    set server [get_hw_servers -quiet localhost:3121]
    if {[llength $server] == 0} {
        connect_hw_server -url localhost:3121
        set server [get_hw_servers -quiet localhost:3121]
    }
    if {[llength $server] != 1} {error "Expected one local hw_server at localhost:3121."}
    set targets [get_hw_targets -quiet -of_objects $server]
    if {[llength $targets] != 1} {
        error "Expected one local JTAG target. Connect and power only the EES-331. Found: $targets"
    }
    set target [lindex $targets 0]
    current_hw_target $target
    if {![string is true -strict [get_property -quiet IS_OPENED $target]]} {
        open_hw_target $target
    }
    set devices [get_hw_devices -quiet -of_objects $target -filter {PART == xc7z020}]
    if {[llength $devices] != 1} {error "Expected one xc7z020 PL device on $target."}
    set dev [lindex $devices 0]
    current_hw_device $dev
    puts "Local target: $target   PL device: $dev"
    return $dev
}

proc cpu_demo::program {{mhz 100}} {
    variable folder
    variable vio
    variable probes
    variable frequency
    if {$mhz ni {100 110 115}} {error "Select a packaged image: 100, 110 or 115 MHz."}
    set img [file join $folder images f$mhz]
    set bit [file join $img board_frequency.bit]
    set ltx [file join $img board_frequency.ltx]
    foreach file [list $bit $ltx] {
        if {![file isfile $file] || [file size $file] == 0} {error "Missing image file: $file"}
    }

    set frequency {}
    set vio {}
    set probes {}
    set dev [connect]
    puts "Programming EES-331 image f$mhz"
    set_property PROGRAM.FILE $bit $dev
    set_property PROBES.FILE $ltx $dev
    set_property FULL_PROBES.FILE $ltx $dev
    program_hw_devices $dev
    refresh_hw_device $dev

    set cores [get_hw_vios -quiet -of_objects $dev]
    if {[llength $cores] != 1} {error "Expected one teacher VIO. Check the paired .bit/.ltx."}
    set core [lindex $cores 0]
    foreach {key name} {
        state observed_state perf perf_probe check check_probe display display_probe
        suite suite_probe reset debug_reset ui debug_ui
    } {
        set found [get_hw_probes -quiet $name -of_objects $core]
        if {[llength $found] != 1} {error "VIO probe missing or ambiguous: $name"}
        dict set probes $key [lindex $found 0]
    }
    set vio $core
    refresh_hw_vio -update_output_values 1 $vio
    set frequency $mhz
    puts "Configured nominal CPU clock: $mhz MHz. Diagnostic clock: 200 MHz."
    puts "Set the physical switches, then press and release S1 to latch the program."
}

proc cpu_demo::hex {raw} {
    set cleaned [string map {_ ""} [string trim $raw]]
    regsub -nocase {^0x} $cleaned {} cleaned
    if {![regexp {^[0-9a-fA-F]+$} $cleaned]} {error "VIO value is not hexadecimal: $raw"}
    return [string toupper $cleaned]
}

proc cpu_demo::bits {number start width} {
    expr {($number >> $start) & ((1 << $width) - 1)}
}

proc cpu_demo::decode {raw} {
    lassign [lmap value $raw {expr 0x[hex $value]}] s p c d t
    set build [bits $t 192 64]
    if {$build != 0x5456434E00000001 || [bits $s 192 64] != $build} {
        error "Unexpected validation build ID. Load a paired image from this kit."
    }
    set counts [lmap bit {0 32 64 96 128} {bits $p $bit 32}]
    set rf [lmap bit {0 16 32 48} {format %04X [bits $s $bit 16]}]
    set config [bits $c 14 4]
    return [dict create \
        rf $rf zcv [format %03b [bits $s 64 3]] pc [format %04X [bits $s 67 16]] \
        reason [bits $s 83 3] halted [bits $s 88 1] fault [bits $s 89 1] reset [bits $s 140 1] \
        cpu_edges [bits $s 168 24] diagnostic_edges [bits $s 144 24] \
        clock_locked [bits $s 143 1] clock_valid [bits $s 142 1] \
        counts $counts done [bits $c 0 1] passed [bits $c 1 1] busy [bits $c 2 1] \
        engine [bits $c 4 4] case_id [expr {[bits $c 8 6]+1}] config $config \
        profile [expr {$config >= 13 ? 0 : $config}] \
        passed_count [bits $c 18 7] total [bits $c 25 7] errors [bits $c 32 16] first_error [bits $c 48 16] \
        display [format %08X $d] page [bits $d 16 8] \
        mask [format %08X%08X [bits $t 32 32] [bits $t 0 32]] seen [format %08X%08X [bits $t 96 32] [bits $t 64 32]] \
        coverage [format %04X [bits $t 128 16]] \
        reset_kinds [format %04X [bits $t 144 10]] stop_kinds [format %02X [bits $t 154 8]]]
}

proc cpu_demo::emit {label s} {
    puts [join [list BSNAP $label [dict get $s time_ms] {*}[dict get $s raw]] "\t"]
}

proc cpu_demo::snapshot {{label {}}} {
    variable vio
    variable probes
    if {$vio eq {}} {error "Run cpu_demo::program first in this Vivado session."}
    refresh_hw_vio $vio
    set time_ms [::clock milliseconds]
    set raw {}
    foreach key {state perf check display suite} {
        lappend raw [hex [get_property INPUT_VALUE [dict get $probes $key]]]
    }
    set result [dict merge [decode $raw] [dict create raw $raw time_ms $time_ms]]
    if {$label ne {}} {emit $label $result}
    return $result
}

proc cpu_demo::show {s} {
    puts [format {case=%02X config=%X display=%s pass=%d/%d checker_pass=%d errors=%04X CPU_FAULT=%d} \
        [dict get $s case_id] [dict get $s config] [dict get $s display] \
        [dict get $s passed_count] [dict get $s total] [dict get $s passed] [dict get $s errors] [dict get $s fault]]
    puts "C/N/S/R/store=[join [dict get $s counts] /] RF=[join [dict get $s rf] /] ZCV=[dict get $s zcv] stopPC=[dict get $s pc]"
}

proc cpu_demo::read {} {
    show [snapshot manual]
}

proc cpu_demo::reference {name} {
    variable expectations
    if {![dict exists $expectations $name]} {error "Select one of: [join [dict keys $expectations] {, }]"}
    return [dict get $expectations $name]
}

proc cpu_demo::assert_result {name s} {
    set ref [reference $name]
    if {![dict get $s done] || ![dict get $s passed] || [dict get $s busy] ||
        [dict get $s engine] != 13 || [dict get $s errors] != 0 ||
        [dict get $s first_error] != 0} {error "Checker not completed successfully: $name"}
    foreach key {profile case_id rf zcv pc reason halted fault counts mask coverage reset_kinds stop_kinds} {
        if {[dict get $s $key] ne [dict get $ref $key]} {
            error "$name $key mismatch: expected [dict get $ref $key], got [dict get $s $key]"
        }
    }
    if {[dict get $s passed_count] != [dict get $ref count] ||
        [dict get $s total] != [dict get $ref count] ||
        [dict get $s seen] ne [dict get $ref mask]} {error "Suite target/pass/seen mismatch: $name"}

    set page [dict get $s page]
    if {$page > 15} {error "Unknown display page: $page"}
    set values [list 0000 {*}[dict get $s rf] {*}[dict get $s counts] \
        [dict get $s pc] [format %04X [expr 0b[dict get $s zcv]]] \
        [dict get $s first_error] [dict get $s passed_count] [dict get $s total] [dict get $s coverage]]
    set value [lindex $values $page]
    if {$page in {5 6 7 8 9 12 13 14}} {
        if {$value > 9999} {set value FFFF} else {set value [format %04d $value]}
    }
    set displayed [format %02X%02X%s [dict get $s case_id] $page $value]
    if {[dict get $s display] ne $displayed} {
        error "Display is [dict get $s display], expected $displayed. Wait for the page to settle and read again."
    }
}

proc cpu_demo::verify {name} {
    reference $name
    set s [snapshot $name]
    show $s
    assert_result $name $s
    puts "BOARD_RESULT_PASS $name"
}

proc cpu_demo::clock {{samples 3}} {
    variable frequency
    if {![string is integer -strict $samples] || $samples < 1 || $samples > 20} {
        error "Choose 1 to 20 clock samples."
    }
    if {$frequency eq {}} {error "Run cpu_demo::program first."}
    for {set i 1} {$i <= $samples} {incr i} {
        after 110
        set s [snapshot clk_sample_$i]
        set cpu [dict get $s cpu_edges]
        set diag [dict get $s diagnostic_edges]
        if {![dict get $s clock_valid] || ![dict get $s clock_locked]} {
            error "Frequency data is not yet valid or MMCM is not locked."
        }
        if {abs($cpu-50000*$frequency)>1024 || abs($diag-10000000)>1024} {
            error "Measured edge counts differ from the programmed image: CPU=$cpu diagnostic=$diag."
        }
        puts [format {sample %d: CPU %.5f MHz  diagnostic %.5f MHz  (nominal 100 MHz reference)} \
            $i [expr {$cpu/50000.0}] [expr {$diag/50000.0}]]
    }
}

proc cpu_demo::write_outputs {reset ui} {
    variable vio
    variable probes
    set_property OUTPUT_VALUE [format %X $reset] [dict get $probes reset]
    set_property OUTPUT_VALUE [format %03X $ui] [dict get $probes ui]
    commit_hw_vio $vio
}

proc cpu_demo::await_done {label timeout_ms} {
    set deadline [expr {[::clock milliseconds]+$timeout_ms}]
    while {[::clock milliseconds] < $deadline} {
        set s [snapshot]
        if {[dict get $s done]} {return $s}
        after 25
    }
    error "Timed out waiting for $label."
}

proc cpu_demo::assert_held_reset {s} {
    foreach key {done passed engine errors first_error passed_count total} {
        if {[dict get $s $key] != 0} {error "Held reset has unexpected $key."}
    }
    if {![dict get $s reset] || ![dict get $s busy] ||
        [dict get $s rf] ne {0000 0000 0000 0000} || [dict get $s counts] ne {0 0 0 0 0} ||
        [dict get $s mask] ne {0000000000000000} || [dict get $s seen] ne {0000000000000000}} {
        error "Held reset did not clear the observed RF/counters/case masks."
    }
}

proc cpu_demo::run {name} {
    variable vio
    set ref [reference $name]
    if {$vio eq {}} {error "Run cpu_demo::program first."}
    set profile [dict get $ref profile]
    set page [expr {$profile >= 8 ? 2 : 13}]
    set ui [expr {0x100 | ($profile << 4) | $page}]
    refresh_hw_vio -update_output_values 1 $vio
    try {
        write_outputs 1 $ui
        after 150
        assert_held_reset [snapshot VIO_reset]
        write_outputs 0 $ui
        await_done $name 5000
        verify $name
    } finally {
        write_outputs 0 0
        puts "VIO override cleared. Press physical S1 to latch the switches again."
    }
}

proc cpu_demo::watch_s1 {{name all62} {timeout_ms 20000}} {
    variable vio
    variable probes
    verify $name
    refresh_hw_vio -update_output_values 1 $vio
    foreach key {reset ui} {
        if {[expr 0x[hex [get_property OUTPUT_VALUE [dict get $probes $key]]]] != 0} {
            error "VIO override is active. Use the physical controls for the S1 check."
        }
    }
    puts "Hold physical S1 for about one second, then release."
    set deadline [expr {[::clock milliseconds]+$timeout_ms}]
    while {[::clock milliseconds] < $deadline} {
        set s [snapshot]
        if {[dict get $s reset] && ![dict get $s done] && [dict get $s engine] == 0} {
            assert_held_reset $s
            emit S1_held $s
            puts "Physical S1 held: RF, counters and case masks cleared."
            await_done S1_restart $timeout_ms
            verify $name
            puts "PHYSICAL_S1_RESTART_PASS $name"
            return
        }
        after 25
    }
    error "No physical S1 held-reset observation."
}

puts {Loaded board_demo.tcl. Start with cpu_demo::program 100.}

set root [file dirname [file normalize [info script]]]
open_wave_database -noautoloadwcfg [file join $root baseline.wdb]
foreach name {Baseline_Overview Baseline_C12_Branch Baseline_C9_LoadUse} {open_wave_config [file join $root ${name}.wcfg]}
puts "PRE6_BASELINE_VIEWS_READY C=17 N=10 S=1 R=1"

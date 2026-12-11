# Only asynchronous inputs to their FIRST synchronizer and untimed human outputs.
# No false/multicycle exception is applied to CPU, memory, checker, or display logic.
set button_first [get_pins -hier -regexp {^.*/request_sync_reg\[0\]/D$}]
if {[llength $button_first]!=1} {error "Expected exactly one first reset synchronizer"}
set_false_path -from [get_ports reset_btn_n] -to $button_first
set sw_first [get_pins -hier -regexp {^.*/sw_meta_reg\[[0-9]+\]/D$}]
if {[llength $sw_first]!=4} {error "Expected four live first switch synchronizers"}
set_false_path -from [get_ports {sw[0] sw[1] sw[2] sw[3]}] -to $sw_first
set_false_path -to [get_ports {led[*] seg_lo[*] seg_hi[*] digit_en[*]}]

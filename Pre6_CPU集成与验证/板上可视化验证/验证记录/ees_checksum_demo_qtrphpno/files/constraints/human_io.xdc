# Human inputs only to their first synchronizers; no CPU timing exceptions.
set_false_path -from [get_ports reset_btn_n] -to [get_pins -hier -regexp {^.*/request_sync_reg\[0\]/D$}]
set_false_path -from [get_ports {sw[0] sw[1] sw[2] sw[3]}] -to [get_pins -hier -regexp {^.*/sw_meta_reg\[[0-9]+\]/D$}]
set_false_path -to [get_ports {led[*] seg_lo[*] seg_hi[*] digit_en[*]}]

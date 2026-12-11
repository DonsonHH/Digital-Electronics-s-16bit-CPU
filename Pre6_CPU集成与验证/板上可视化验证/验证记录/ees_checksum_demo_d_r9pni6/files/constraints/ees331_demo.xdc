# EES331_UserManual_v1.0_1220.pdf: PDF pp7,26-30. PL banks are 3.3V.
create_clock -name board_clk -period 10.000 [get_ports clk100]
set_property PACKAGE_PIN M19 [get_ports clk100]
set_property PACKAGE_PIN L18 [get_ports reset_btn_n]
set_property IOSTANDARD LVCMOS33 [get_ports {clk100 reset_btn_n sw[*] led[*] seg_lo[*] seg_hi[*] digit_en[*]}]
foreach {port pin} {
    sw[0] AB6 sw[1] Y4 sw[2] AA4 sw[3] R6 sw[4] T6 sw[5] T4 sw[6] U4 sw[7] V5
    led[0] V4 led[1] U6 led[2] U5 led[3] V7 led[4] W7 led[5] W6 led[6] W5 led[7] U7
    seg_lo[0] R21 seg_lo[1] P20 seg_lo[2] P21 seg_lo[3] N15
    seg_lo[4] P15 seg_lo[5] P17 seg_lo[6] P18 seg_lo[7] T16
    seg_hi[0] T17 seg_hi[1] R19 seg_hi[2] T19 seg_hi[3] R18
    seg_hi[4] T18 seg_hi[5] P16 seg_hi[6] R16 seg_hi[7] R15
    digit_en[0] M20 digit_en[1] N19 digit_en[2] N20 digit_en[3] M21
    digit_en[4] M22 digit_en[5] N22 digit_en[6] P22 digit_en[7] R20
} {set_property PACKAGE_PIN $pin [get_ports $port]}
set_property DRIVE 4 [get_ports {led[*] seg_lo[*] seg_hi[*] digit_en[*]}]
set_property SLEW SLOW [get_ports {led[*] seg_lo[*] seg_hi[*] digit_en[*]}]

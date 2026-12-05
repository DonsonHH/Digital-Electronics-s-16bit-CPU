# Reference values from the archived 100 MHz MMCM capture and case manifest.
variable expectations [dict create \
    all62 {profile 0 mask 3FFFFFFFFFFFFFFF count 62 case_id 62 coverage 03FF reset_kinds 03FF stop_kinds 1E rf {0001 0000 0000 0000} zcv 100 pc 007F reason 1 fault 0 halted 1 counts {13 5 0 2 0}} \
    group1 {profile 1 mask 07E0001800000003 count 10 case_id 59 coverage 03EF reset_kinds 0000 stop_kinds 02 rf {017F 017F 007F 0000} zcv 010 pc 0007 reason 1 fault 0 halted 1 counts {12 8 0 0 0}} \
    group2 {profile 2 mask 000001E000000FE0 count 11 case_id 41 coverage 03E3 reset_kinds 0000 stop_kinds 02 rf {0007 0021 0000 0020} zcv 000 pc 0004 reason 1 fault 0 halted 1 counts {10 5 1 0 1}} \
    group3 {profile 3 mask 200002014007F004 count 12 case_id 62 coverage 03F5 reset_kinds 0000 stop_kinds 0E rf {0001 0000 0000 0000} zcv 100 pc 007F reason 1 fault 0 halted 1 counts {13 5 0 2 0}} \
    group4 {profile 4 mask 1000000620000018 count 6 case_id 61 coverage 03F5 reset_kinds 0000 stop_kinds 02 rf {0055 00AA 8001 0000} zcv 000 pc 000B reason 1 fault 0 halted 1 counts {16 12 0 0 2}} \
    group5 {profile 5 mask 080004009FF80000 count 13 case_id 60 coverage 03E1 reset_kinds 0000 stop_kinds 1E rf {0011 0000 0000 0000} zcv 000 pc 0002 reason 2 fault 1 halted 0 counts {7 2 0 0 1}} \
    group6 {profile 6 mask 001FF80000000000 count 10 case_id 53 coverage 03D1 reset_kinds 03FF stop_kinds 06 rf {C5BA 0000 0000 0020} zcv 000 pc 0002 reason 1 fault 0 halted 1 counts {13 4 0 0 0}} \
    original5_batch {profile 7 mask 000000000000001F count 5 case_id 5 coverage 03F5 reset_kinds 0000 stop_kinds 02 rf {0000 1232 0000 0020} zcv 000 pc 0022 reason 1 fault 0 halted 1 counts {55 35 16 0 8}} \
    all_ops {profile 8 mask 0000000000000001 count 1 case_id 1 coverage 03E5 reset_kinds 0000 stop_kinds 02 rf {0005 0005 0005 0020} zcv 110 pc 0012 reason 1 fault 0 halted 1 counts {25 16 1 2 1}} \
    baseline {profile 9 mask 0000000000000002 count 1 case_id 2 coverage 03E5 reset_kinds 0000 stop_kinds 02 rf {0008 0002 0008 0020} zcv 110 pc 000A reason 1 fault 0 halted 1 counts {17 10 1 1 1}} \
    loop {profile 10 mask 0000000000000004 count 1 case_id 3 coverage 00F4 reset_kinds 0000 stop_kinds 02 rf {0000 0000 0000 0000} zcv 110 pc 0006 reason 1 fault 0 halted 1 counts {30 18 0 4 0}} \
    memory_copy {profile 11 mask 0000000000000008 count 1 case_id 4 coverage 02E0 reset_kinds 0000 stop_kinds 02 rf {BEEF BEEF 0000 0020} zcv 100 pc 0007 reason 1 fault 0 halted 1 counts {15 7 2 1 1}} \
    copy_checksum {profile 12 mask 0000000000000010 count 1 case_id 5 coverage 02C5 reset_kinds 0000 stop_kinds 02 rf {0000 1232 0000 0020} zcv 000 pc 0022 reason 1 fault 0 halted 1 counts {55 35 16 0 8}} \
]

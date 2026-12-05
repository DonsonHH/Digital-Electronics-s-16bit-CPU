; copy_checksum, ISA v1.5. PC and machine word are hexadecimal.
; Decoded from the archived program bank. Use the .mem files in Vivado.
; Nonzero initial DM words:
; DM[0x20] = 0xFFFF
; DM[0x21] = 0x0001
; DM[0x22] = 0x8000
; DM[0x23] = 0x7FFF
; DM[0x24] = 0x1234
; DM[0x25] = 0xA5A5
; DM[0x26] = 0x5A5A

MOV R3, #0x20             ; PC=00 WORD=1C20
MOV R1, #0x00             ; PC=01 WORD=1400
LDR R0, [R3+0]            ; PC=02 WORD=8300
STR R0, [R3+32]           ; PC=03 WORD=9320
LDR R0, [R3+1]            ; PC=04 WORD=8301
STR R0, [R3+33]           ; PC=05 WORD=9321
LDR R0, [R3+2]            ; PC=06 WORD=8302
STR R0, [R3+34]           ; PC=07 WORD=9322
LDR R0, [R3+3]            ; PC=08 WORD=8303
STR R0, [R3+35]           ; PC=09 WORD=9323
LDR R0, [R3+4]            ; PC=0A WORD=8304
STR R0, [R3+36]           ; PC=0B WORD=9324
LDR R0, [R3+5]            ; PC=0C WORD=8305
STR R0, [R3+37]           ; PC=0D WORD=9325
LDR R0, [R3+6]            ; PC=0E WORD=8306
STR R0, [R3+38]           ; PC=0F WORD=9326
LDR R0, [R3+7]            ; PC=10 WORD=8307
STR R0, [R3+39]           ; PC=11 WORD=9327
LDR R0, [R3+32]           ; PC=12 WORD=8320
ADD R1, R0                ; PC=13 WORD=4400
LDR R0, [R3+33]           ; PC=14 WORD=8321
ADD R1, R0                ; PC=15 WORD=4400
LDR R0, [R3+34]           ; PC=16 WORD=8322
ADD R1, R0                ; PC=17 WORD=4400
LDR R0, [R3+35]           ; PC=18 WORD=8323
ADD R1, R0                ; PC=19 WORD=4400
LDR R0, [R3+36]           ; PC=1A WORD=8324
ADD R1, R0                ; PC=1B WORD=4400
LDR R0, [R3+37]           ; PC=1C WORD=8325
ADD R1, R0                ; PC=1D WORD=4400
LDR R0, [R3+38]           ; PC=1E WORD=8326
ADD R1, R0                ; PC=1F WORD=4400
LDR R0, [R3+39]           ; PC=20 WORD=8327
ADD R1, R0                ; PC=21 WORD=4400
HALT                      ; PC=22 WORD=E000

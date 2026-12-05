; baseline, ISA v1.5. PC and machine word are hexadecimal.
; Decoded from the archived program bank. Use the .mem files in Vivado.
; Nonzero initial DM words:
; all zero

MOV R0, #0x05             ; PC=00 WORD=1005
MOV R1, #0x03             ; PC=01 WORD=1403
ADD R0, R1                ; PC=02 WORD=4100
SUB R1, #0x01             ; PC=03 WORD=7401
MOV R3, #0x20             ; PC=04 WORD=1C20
STR R0, [R3+0]            ; PC=05 WORD=9300
LDR R2, [R3+0]            ; PC=06 WORD=8B00
CMP R0, R2                ; PC=07 WORD=A200
JZ +1                     ; PC=08 WORD=D001
MOV R1, #0xFF             ; PC=09 WORD=14FF
HALT                      ; PC=0A WORD=E000

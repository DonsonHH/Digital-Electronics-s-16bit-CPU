; all_ops, ISA v1.5. PC and machine word are hexadecimal.
; Decoded from the archived program bank. Use the .mem files in Vivado.
; Nonzero initial DM words:
; all zero

MOV R0, #0x05             ; PC=00 WORD=1005
MOV R1, #0x03             ; PC=01 WORD=1403
MOV R2, R0                ; PC=02 WORD=0800
ADD R0, R1                ; PC=03 WORD=4100
ADD R2, #0x01             ; PC=04 WORD=5801
SUB R0, R1                ; PC=05 WORD=6100
SUB R2, #0x01             ; PC=06 WORD=7801
AND R0, R1                ; PC=07 WORD=2100
OR R0, R2                 ; PC=08 WORD=3200
MOV R3, #0x20             ; PC=09 WORD=1C20
STR R0, [R3+0]            ; PC=0A WORD=9300
LDR R1, [R3+0]            ; PC=0B WORD=8700
CMP R0, R1                ; PC=0C WORD=A100
JZ +1                     ; PC=0D WORD=D001
STR R2, [R3+1]            ; PC=0E WORD=9B01
JUMP #0x12                ; PC=0F WORD=C012
MOV R2, #0xFF             ; PC=10 WORD=18FF
.WORD 0xB000              ; PC=11 WORD=B000
HALT                      ; PC=12 WORD=E000

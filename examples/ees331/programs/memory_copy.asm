; memory_copy, ISA v1.5. PC and machine word are hexadecimal.
; Decoded from the archived program bank. Use the .mem files in Vivado.
; Nonzero initial DM words:
; DM[0x20] = 0xBEEF

MOV R3, #0x20             ; PC=00 WORD=1C20
LDR R0, [R3+0]            ; PC=01 WORD=8300
STR R0, [R3+1]            ; PC=02 WORD=9301
LDR R1, [R3+1]            ; PC=03 WORD=8701
CMP R0, R1                ; PC=04 WORD=A100
JZ +1                     ; PC=05 WORD=D001
STR R0, [R3+2]            ; PC=06 WORD=9302
HALT                      ; PC=07 WORD=E000

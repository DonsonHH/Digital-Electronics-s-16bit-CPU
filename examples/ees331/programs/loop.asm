; loop, ISA v1.5. PC and machine word are hexadecimal.
; Decoded from the archived program bank. Use the .mem files in Vivado.
; Nonzero initial DM words:
; all zero

MOV R0, #0x04             ; PC=00 WORD=1004
MOV R1, #0x00             ; PC=01 WORD=1400
SUB R0, #0x01             ; PC=02 WORD=7001
CMP R0, R1                ; PC=03 WORD=A100
JZ +1                     ; PC=04 WORD=D001
JUMP #0x02                ; PC=05 WORD=C002
HALT                      ; PC=06 WORD=E000

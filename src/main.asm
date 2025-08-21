


org 0x7c00 ; tells the assembler to do addressing relative to this address location
bits 16

main:
    hlt  ; pause the CPU



; create an infinite loop "halt"
halt:
    jmp halt


TIMES 510-($-$$) DB 0
DW 0AA55h
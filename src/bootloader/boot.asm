
; boot up: qemu-system-i386 -fda build/main.img

org 0x7c00 ; tells the assembler to do addressing relative to this address location
bits 16

jmp short main
nop

bdb_oem:    DB  'MSWIN4.1'
bdb_bytes_per_sector:    DW  512
bdb_sector_per_cluster: DB   1
bdb_reserved_sectors:    DW  1
bdb_fat_count:  DB  2
bdb_dir_entries_count:   DW 0E0h
bdb_total_sectors:  DW  2880
bdb_media_descriptor_type: DB 0F0h
bdb_sectors_per_fat: DW 9
bdb_sectors_per_track: DW 18
bdb_heads:  DW  2
bdb_hidden_sectors: DD 0
bdb_large_sector_count: DD 0

ebr_drive_number:   DB 0
                    DB 0  
ebr_signature:      DB 29h
ebr_volume_id:      DB 12h,34h,56h,78h
ebr_volume_label:   DB 'GUAVA OS   '
ebr_system_id:      DB 'FAT12   '

main:
    ; reset register values
    mov ax, 0
    mov ds, ax
    mov es, ax
    mov ss, ax

    mov sp, 0x7C00 ; moves the stack pointer to the start of the program OS
    mov si, boot_msg ; move the address of the string message into si register
    call print_msg

    hlt  ; pause the CPU



; create an infinite loop "halt"
halt:
    jmp halt


print_msg:
    ; save these register values into the stack
    push si
    push ax
    push bx



print_loop:
    lodsb ; loads a single byte from the current address specified in SI register into AL register (the register with the message address)
    or al, al ; checks if reached the end of the message string = 0
    jz done_print
    mov ah, 0x0E ; code to print a char to the screen
    mov bh, 0    ; represents the page number argument
    int 0x10     ; video interrupt: checks that 0x0E is in ah and prints char stored in AL to the screen
    
    jmp print_loop ; jumps back until all chars have been read and printed

done_print:
    pop bx
    pop ax
    pop si
    ret

boot_msg: DB 'Welcome to the GUAVA OS V1.0', 0x0D, 0x0A, 0 ; 0x0D, 0x0A are newline characters code

TIMES 510-($-$$) DB 0
DW 0AA55h
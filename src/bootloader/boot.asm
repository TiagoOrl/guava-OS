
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

    ; read from disk in BIOS
    mov [ebr_drive_number], dl
    mov ax, 1   
    mov cl, 1   ; sector number
    mov bx, 0x7E00  ; pointer to a buffer in disk
    call disk_read


    mov si, boot_msg ; move the address of the string message into si register
    call print_msg

    ; 4 segments
    ; reserved segment: 1 sector
    ; FAT: 9 * 2 = 18 sectors
    ; root directory: 
    ; data

    ; get the LBA of the root directory
    mov ax, [bdb_sectors_per_fat]
    mov bl, [bdb_fat_count]
    xor bh, bh
    mul bx  ; ax * bl = 18
    add ax, [bdb_reserved_sectors]  ; LBA of root directory
    push ax

    mov ax, [bdb_dir_entries_count]
    shl ax, 5   ; ax *= 32
    xor dx, dx
    div word [bdb_bytes_per_sector] ; 32 * num_entries / bytes_per_sector

    test dx, dx
    jz root_dir_after
    inc ax


root_dir_after:
    mov cl, al
    pop ax
    mov dl, [ebr_drive_number]  ; check what drive its reading from
    mov bx, buffer  ;   read into this buffer
    call disk_read

    xor bx, bx
    mov di, buffer


search_kernel:
    mov si, file_kernel_bin
    mov cx, 11  ; size of the filename
    push di     ; has the buffer in it
    repe cmpsb
    pop di
    je found_kernel

    add di, 32  ;  go to the next directory entry
    inc bx
    cmp bx, [bdb_dir_entries_count] ;   check if reached the numbers of directories that exists
    jl search_kernel
    jmp kernel_not_found


kernel_not_found:
    mov si, msg_kernel_not_found_msg
    call print_msg

    hlt
    jmp halt


found_kernel:
    mov ax, [di + 26]   ;   di = address of the kernel, 26 = offset to the first logical field
    mov [kernel_cluster], ax

    ; load kernel from disk to memory
    mov ax, [bdb_reserved_sectors]
    mov bx, buffer
    mov cl, [bdb_sectors_per_fat]
    mov dl, [ebr_drive_number]

    call disk_read

    mov bx, kernel_load_segment
    mov es, bx
    mov bx, kernel_load_offset



load_kernel_loop:
    mov ax, [kernel_cluster]
    add ax, 31
    mov cl, 1
    mov dl, [ebr_drive_number]

    call disk_read  

    add bx, [bdb_bytes_per_sector]

    ; find the location of the next cluster
    mov ax, [kernel_cluster]
    mov cx, 3
    mul cx  ; ax = ax (kernel_cluster) * cx
    mov cx, 2
    div cx  ; ax = ax / cx

    mov si, buffer
    add si, ax
    mov ax, [ds:si]

    or dx, dx
    jz even

odd:
    shr ax, 4
    jmp next_cluster_after

even:
    and ax, 0x0fff

next_cluster_after:
    cmp ax, 0x0ff8
    jae read_finish

    mov [kernel_cluster], ax
    jmp load_kernel_loop


read_finish:
    mov dl, [ebr_drive_number]
    mov ax, kernel_load_segment
    mov ds, ax
    mov es, ax

    jmp kernel_load_segment:kernel_load_offset

    hlt


; create an infinite loop "halt"
halt:
    jmp halt


; input = LBA index in ax
; output = cx [bits 0-5]: sector number
; output cx [bits 6-15]: cylinder
; output dh: head
lba_to_chs:
    push ax
    push dx
    xor dx, dx
    DIV WORD [bdb_sectors_per_track] ; LBA % sector_per_track + 1 = sector
    inc dx  ; sector

    mov cx, dx
    xor dx, dx

    ; head = (LBA / sector_per_track) % num_heads
    div word [bdb_heads]
    mov dh, dl

    ; cylinder = (LBA / sector_per_track) / num_heads
    mov ch, al
    shl ah, 6
    or cl, ah

    pop ax
    mov dl, al
    pop ax

    ret

disk_read:
    push ax
    push bx
    push cx
    push dx
    push di

    call lba_to_chs

    mov ah, 02h
    mov di, 3   ; counter

retry:
    stc
    int 13h
    jnc done_read
    call disk_reset
    dec di
    test di, di
    jnz retry

fail_disk_read:
    mov si, read_failure
    call print_msg
    hlt
    jmp halt


disk_reset:
    pusha
    mov ah, 0
    stc
    int 13h
    jc fail_disk_read
    popa
    ret

done_read:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax

    ret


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
read_failure: DB 'Failed to read disk', 0x0D, 0x0A, 0
file_kernel_bin DB 'KERNEL  BIN'
msg_kernel_not_found_msg DB 'kernel.bin not found'
kernel_cluster DW 0
kernel_load_segment EQU 0x2000
kernel_load_offset EQU 0

TIMES 510-($-$$) DB 0
DW 0AA55h




buffer:     ; create a buffer to read from the disk

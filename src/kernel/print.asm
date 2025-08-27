BITS 16

section _TEXT class=CODE


global _x86_video_writecharteletype

_x86_video_writecharteletype:
    push bp
    mov bp, sp

    push bx

    mov ah, 0eh
    mov al [bp + 4]
    mov bh [bp + 6]


    int 10h

    pop bx
    mov sp, bp

    pop bp

    ret 
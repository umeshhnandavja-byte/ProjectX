; boot.asm - 512-byte boot sector
; Loads the kernel from disk (LBA 1..), enters 32-bit protected mode, jumps to it.
[org 0x7c00]
[bits 16]

KERNEL_OFFSET  equ 0x1000
KERNEL_SECTORS equ 32           ; 16 KiB, must match Makefile padding

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    sti
    mov [boot_drive], dl

    mov si, msg_boot
    call print16

    ; Read kernel using BIOS extended read (INT 13h AH=42h)
    mov si, dap
    mov ah, 0x42
    mov dl, [boot_drive]
    int 0x13
    jc disk_error

    mov si, msg_pm
    call print16

    cli
    in al, 0x92                 ; fast A20
    or al, 2
    out 0x92, al

    lgdt [gdt_desc]
    mov eax, cr0
    or eax, 1
    mov cr0, eax
    jmp CODE_SEG:pm_start

disk_error:
    mov si, msg_err
    call print16
    jmp $

print16:                        ; SI = zero-terminated string
    lodsb
    test al, al
    jz .done
    mov ah, 0x0e
    xor bx, bx
    int 0x10
    jmp print16
.done:
    ret

[bits 32]
pm_start:
    mov ax, DATA_SEG
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000
    call KERNEL_OFFSET
    cli
.hang:
    hlt
    jmp .hang

[bits 16]
; ---- data ----
boot_drive: db 0
msg_boot:   db "MyOS: bootloader started", 13, 10, 0
msg_pm:     db "MyOS: entering protected mode", 13, 10, 0
msg_err:    db "MyOS: disk read error", 13, 10, 0

align 4
dap:                            ; Disk Address Packet
    db 0x10, 0
    dw KERNEL_SECTORS
    dw KERNEL_OFFSET, 0x0000
    dq 1                        ; start at LBA 1 (sector right after the boot sector)

align 8
gdt:
    dq 0x0000000000000000       ; null
    dq 0x00cf9a000000ffff       ; code: base 0, limit 4G, ring0
    dq 0x00cf92000000ffff       ; data: base 0, limit 4G, ring0
gdt_end:
gdt_desc:
    dw gdt_end - gdt - 1
    dd gdt

CODE_SEG equ 0x08
DATA_SEG equ 0x10

times 510 - ($ - $$) db 0
dw 0xaa55

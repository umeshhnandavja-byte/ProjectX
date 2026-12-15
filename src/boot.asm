[org 0x7c00]
[bits 16]

start:
    ; Set up stack
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00

    ; Read 2 sectors (your Rust kernel) from disk into memory at 0x1000
    mov ah, 0x02        ; BIOS read sector function
    mov al, 2           ; Number of sectors to read
    mov ch, 0           ; Cylinder 0
    mov cl, 2           ; Start at Sector 2 (right after bootloader)
    mov dh, 0           ; Head 0
    mov bx, 0x1000      ; Load destination address
    int 0x13            ; Call BIOS disk interrupt

    ; Switch to 32-bit Protected Mode
    cli
    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 1
    mov cr0, eax
    jmp 0x08:init_32bit ; Far jump flushes CPU pipeline into 32-bit mode

; Minimal Global Descriptor Table (GDT)
gdt_start:
    dq 0x0                          ; Null descriptor
gdt_code:
    dw 0xffff, 0x0000               ; Limit & Base (low)
    db 0x00, 10011010b, 11001111b, 0x00 ; Code segment flags
gdt_data:
    dw 0xffff, 0x0000
    db 0x00, 10010010b, 11001111b, 0x00 ; Data segment flags
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

[bits 32]
init_32bit:
    mov ax, 0x10        ; Update data segment registers
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov esp, 0x90000    ; Set up 32-bit stack

    jmp 0x1000          ; Jump directly into your Rust kernel!

times 510 - ($ - $$) db 0 ; Pad bootloader to 510 bytes
dw 0xaa55                 ; Magic boot signature (bytes 511-512)

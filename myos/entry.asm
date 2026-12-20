; entry.asm - first code in the kernel image; calls the C entry point
[bits 32]
global _start
extern kmain

section .text.entry
_start:
    call kmain
    cli
.hang:
    hlt
    jmp .hang

CC      = gcc
LD      = ld
CFLAGS  = -m32 -ffreestanding -fno-pie -fno-stack-protector -fno-builtin -nostdlib -O2 -Wall -Wextra
KERNEL_SECTORS = 32

all: os.img

boot.bin: boot.asm
	nasm -f bin $< -o $@

entry.o: entry.asm
	nasm -f elf32 $< -o $@

kernel.o: kernel.c
	$(CC) $(CFLAGS) -c $< -o $@

kernel.bin: entry.o kernel.o linker.ld
	$(LD) -m elf_i386 -T linker.ld --oformat binary entry.o kernel.o -o $@
	@size=$$(stat -c %s $@); max=$$(( $(KERNEL_SECTORS) * 512 )); \
	 if [ $$size -gt $$max ]; then echo "kernel too big: $$size > $$max"; exit 1; fi; \
	 truncate -s $$max $@

os.img: boot.bin kernel.bin
	cat boot.bin kernel.bin > $@

# Run with a window (needs a display)
run: os.img
	qemu-system-i386 -drive format=raw,file=os.img -serial stdio

# Headless run: serial output to the terminal, quit with Ctrl-A X
run-nographic: os.img
	qemu-system-i386 -drive format=raw,file=os.img -nographic

clean:
	rm -f *.bin *.o os.img

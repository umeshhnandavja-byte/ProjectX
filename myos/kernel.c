/* kernel.c - tiny 32-bit kernel: VGA text console, serial log, keyboard echo */
typedef unsigned char  u8;
typedef unsigned short u16;
typedef unsigned int   u32;

#define VGA_MEM   ((volatile u16 *)0xB8000)
#define VGA_COLS  80
#define VGA_ROWS  25
#define COM1      0x3F8

static int cur_row = 0, cur_col = 0;
static u8  color = 0x0F; /* white on black */

static inline void outb(u16 port, u8 v) { __asm__ volatile("outb %0, %1" : : "a"(v), "Nd"(port)); }
static inline u8 inb(u16 port) { u8 v; __asm__ volatile("inb %1, %0" : "=a"(v) : "Nd"(port)); return v; }

/* ---- serial ---- */
static void serial_init(void) {
    outb(COM1 + 1, 0x00);
    outb(COM1 + 3, 0x80);
    outb(COM1 + 0, 0x03);   /* 38400 baud */
    outb(COM1 + 1, 0x00);
    outb(COM1 + 3, 0x03);   /* 8N1 */
    outb(COM1 + 2, 0xC7);
    outb(COM1 + 4, 0x0B);
}
static void serial_putc(char c) {
    while (!(inb(COM1 + 5) & 0x20)) ;
    outb(COM1, (u8)c);
}

/* ---- VGA ---- */
static void vga_clear(void) {
    for (int i = 0; i < VGA_COLS * VGA_ROWS; i++) VGA_MEM[i] = (u16)(color << 8) | ' ';
    cur_row = cur_col = 0;
}
static void vga_scroll(void) {
    for (int i = 0; i < VGA_COLS * (VGA_ROWS - 1); i++) VGA_MEM[i] = VGA_MEM[i + VGA_COLS];
    for (int i = 0; i < VGA_COLS; i++) VGA_MEM[VGA_COLS * (VGA_ROWS - 1) + i] = (u16)(color << 8) | ' ';
    cur_row = VGA_ROWS - 1;
}
static void vga_cursor(void) {
    u16 pos = cur_row * VGA_COLS + cur_col;
    outb(0x3D4, 14); outb(0x3D5, pos >> 8);
    outb(0x3D4, 15); outb(0x3D5, pos & 0xFF);
}
static void putc(char c) {
    serial_putc(c);
    if (c == '\n') { cur_col = 0; cur_row++; }
    else if (c == '\b') { if (cur_col > 0) { cur_col--; VGA_MEM[cur_row * VGA_COLS + cur_col] = (u16)(color << 8) | ' '; } }
    else {
        VGA_MEM[cur_row * VGA_COLS + cur_col] = (u16)(color << 8) | (u8)c;
        if (++cur_col >= VGA_COLS) { cur_col = 0; cur_row++; }
    }
    if (cur_row >= VGA_ROWS) vga_scroll();
    vga_cursor();
}
static void puts(const char *s) { while (*s) putc(*s++); }
static void puthex(u32 v) {
    const char *d = "0123456789ABCDEF";
    puts("0x");
    for (int i = 28; i >= 0; i -= 4) putc(d[(v >> i) & 0xF]);
}

/* ---- keyboard (polling, scancode set 1, US layout) ---- */
static const char keymap[128] = {
    0, 27, '1','2','3','4','5','6','7','8','9','0','-','=','\b',
    '\t','q','w','e','r','t','y','u','i','o','p','[',']','\n',
    0,'a','s','d','f','g','h','j','k','l',';','\'','`',
    0,'\\','z','x','c','v','b','n','m',',','.','/',0,'*',0,' '
};

void kmain(void) {
    serial_init();
    vga_clear();

    color = 0x0A; /* light green */
    puts("MyOS v0.1\n");
    color = 0x0F;
    puts("Kernel loaded at "); puthex(0x1000); puts(" in 32-bit protected mode.\n");
    puts("VGA text console + COM1 serial online.\n");
    puts("KERNEL_OK\n");           /* marker the test script looks for */
    puts("Type something (keyboard echo):\n> ");

    for (;;) {
        if (inb(0x64) & 1) {
            u8 sc = inb(0x60);
            if (sc & 0x80) continue;              /* key release */
            if (sc < 128 && keymap[sc]) {
                char c = keymap[sc];
                putc(c);
                if (c == '\n') puts("> ");
            }
        }
    }
}

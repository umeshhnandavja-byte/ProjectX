#![no_std]
#![no_main]

use core::arch::asm;
use core::panic::PanicInfo;

#[unsafe(no_mangle)]
pub extern "C" fn _start() -> ! {
    let vga = 0xb8000 as *mut u8;

    unsafe {
        *vga.offset(0) = b'O';
        *vga.offset(1) = 0x0f; // White on black
        *vga.offset(2) = b'S';
        *vga.offset(3) = 0x0f;
    }

    loop {
        unsafe { asm!("hlt") };
    }
}

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {
        unsafe { asm!("hlt") };
    }
}


# PAL demo player

[pal.c](pal.c) wires the MOS 6510, 6569 VIC-II and 6581 SID models together. The unmodified chip headers and their [zlib license](chips/LICENSE) come from Andre Weissflog's [chips at 7ef8776](https://github.com/floooh/chips/tree/7ef8776f637a6424ac615da64de6b968b06de791/chips). The files in `include/` supply the two freestanding C definitions those headers need. To rebuild the checked-in WebAssembly module from the repository root, use `make emulator` with Clang 19 and LLD 19 installed. Override `CLANG` to use a different compiler.

## Running Between

The browser loads the PRG at its two-byte little-endian load address, reads the SYS target from the BASIC line and begins instruction fetch at $080D. No Commodore ROM bytes are included. The program disables CIA interrupts, banks out ROM, selects VIC bank zero, and installs a raster interrupt handler at line 252. It uses 63 CPU cycles per line, 312 lines per frame, and a PAL clock of 985,248 Hz. The CPU respects VIC bus stalls. The SID runs for every cycle, including those spent fetching display data.

| Address | Use |
|---|---|
| $0002–$0028 | Counters, pointers and oscillator phases |
| $0300–$03FF | Row addresses for the 256 × 128 drawing area |
| $0400–$07FF | Foreground/background color pairs and sprite pointers |
| $0801–$179E | BASIC SYS launcher and program |
| $1800–$19FF | Sprite shapes |
| $2000–$3F3F | High-resolution bitmap |
| $4000–$4BFF | Previous dot addresses and masks |
| $D000, $D400 | VIC-II and SID registers |

The [browser adapter](../docs/pal.mjs) crops the overscan and sends 896 samples per PAL frame to Web Audio. It also decodes the program's own caption bytes for screen readers. Snapshot state consists of RAM and chip registers. The display and audio buffers are regenerated from that state. Checkpoints are local to the current WebAssembly instance.

This is a player for this ROM-free hardware configuration. It assumes the program keeps bank zero visible to the VIC and I/O mapped at $D000. The CIA chips, BASIC interpreter, keyboard, serial bus, cartridges and physical drive are outside its scope. The web player loads the same PRG contained on the downloadable disk.

## Independent check

`tests/vice.sh` uses VICE 3.9's c1541 to read the file on track 1. It invokes x64sc with empty ROM placeholders, loads that extracted file in the VICE monitor, and jumps to SYS 2061. It breaks at the assembled end label and verifies the last scene counters. This exercises the whole film independently of the website. VICE may log missing optional ROMs for unused peripherals. Set `VICE_DATA` if its data files are outside the default search path.

For separate playback of the score, `src/soundtrack.asm` builds a PSID v2 file with one PAL song. Its init routine clears the player state and SID registers. Its play routine executes the same code as the raster interrupt once per video frame. Try `sidplayfp -t77 docs/disks/between.sid`.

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

## Running Company

The gold disk uses the same CPU, screen and audio path. The BASIC launcher enters a small [unpacker](../src/company-loader.asm) at $080D. It expands the film at $4000. The 6510 then takes a cumulative sum to recover the curves, builds its own drawing code and installs a raster interrupt on line 208. The IRQ runs the score while the foreground code changes scenes. The PAL player needs no additional instructions or emulated peripherals for this disk.

| Address | Use |
|---|---|
| $0002–$0047 | Clock, player state, pointers and drawing scratch space |
| $0200–$03FF | Bitmap row addresses |
| $0400–$07FF | VIC-II screen memory and sprite pointers |
| $0800–$09FF | Sprite shapes, reusing the launcher after unpacking |
| $1600–$167B | SID frequency bytes, also reusing the packed image |
| $2000–$3F3F | 320 × 200 bitmap, including two caption rows |
| $4000–$5359 | Unpacked program, lookup tables, score and story |
| $6000–$6BFF | Light maps, sine, palette, squares and pixel masks |
| $6C00–$8940 | Generated lighting code, including RTS |
| $6C00–$8E40 | Generated heart code in place of the lighting code |
| $9000–$CFFF | 32 projected paths of 256 phases each, stored twice for indexing |

The desk reads the two-byte pointer at $28 after the program raises the ready flag at $08. The text comes from the expanded program. The visible scene at $06 and the second caption row’s color byte at $0798 keep the screen reader in step with the film. The lead pitch at $21 uses C1 as zero on Company and C2 on Between.

On hardware the program counts raster lines to select PAL or NTSC. The NTSC path retunes the five-octave SID table and advances five musical frames per six interrupts. The final still lasts until a Space press on the keyboard matrix. The web player holds that image until the end of its 5,120-frame timeline, then offers Replay. The browser uses its own controls for replay and does not emulate a keyboard.

## Independent check

`tests/vice.sh` uses VICE 3.9's c1541 to read the file on track 1. It invokes x64sc with empty ROM placeholders, loads that extracted file in the VICE monitor, and jumps to SYS 2061. It breaks at the assembled end label and verifies the last scene counters. This exercises the whole film independently of the website. VICE may log missing optional ROMs for unused peripherals. Set `VICE_DATA` if its data files are outside the default search path.

For separate playback of the score, `src/soundtrack.asm` builds a PSID v2 file with one PAL song. Its init routine clears the player state and SID registers. Its play routine executes the same code as the raster interrupt once per video frame. Try `sidplayfp -t77 docs/disks/between.sid`.

Run [tests/company-vice.sh](../tests/company-vice.sh) from the repository root to build Company, extract its PRG and play it to the end on PAL, NTSC and old NTSC in x64sc. The monitor traces the two generated return instructions. The last display band starts on raster line 194. The test checks that the CPU finishes drawing before then. It saves the last frames in `build/` and drives the CIA input for Space low to check replay.

To test from BASIC as well, set `OPEN_ROMS` to the directory containing `basic_generic.rom`, `kernal_generic.rom` and `chargen_openroms.rom` from [MEGA65 Open ROMs](https://github.com/MEGA65/open-roms/tree/master/bin). The extra pass attaches the D64 to VICE’s virtual IEC drive 8, boots the replacement ROMs and types `LOAD"COMPANY",8,1` and `RUN`. This tests the BASIC launcher and disk contents in emulation. The same command then attaches the [cartridge](../docs/disks/company.crt) with no disk on all three video models. It checks the power-on entry at $8009, compares the unpacked memory with the 6510 build and compares the last frame with the corresponding disk run. A physical C64, 1541 and cartridge remain untested.

The [cartridge build](../src/company-loader.asm) uses a zero-page pointer for reading instead of modifying an instruction in ROM. Its normal 8 KiB cartridge mode maps the same 4 KiB image at $8000 and $9000 until the program switches to $35 at processor port $01. RAM underneath is then available to the generated drawing code and projection tables. The raw ROM contains 4,000 program bytes and 96 erased bytes. The CRT represents that 4 KiB chip twice, as a single bank with GAME high and EXROM low.

The [standalone player](../src/company-sid.asm) includes the same [three-voice source](../src/company-music.inc) as the disk. Try `sidplayfp -t101 docs/disks/company.sid`.

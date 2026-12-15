# 68000 demo monitor

Every tick begins at address 0. A flat 64 KiB big-endian memory holds the disk starting at 0 and a descending stack with A7 initially 0x10000. D7 contains the zero-based tick. The remaining registers start at zero. Memory persists between frames, including scratch space above the disk. Initialize scratch data before use because the host can skip frames or seek backwards.

Use GNU as with `-m68000 --register-prefix-optional`. Position-independent addressing is recommended. Only the instruction forms implemented in [cpu.mjs](docs/cpu.mjs) are available. This is a small interpreter with a safety limit of 300,000 instructions per tick. It implements the arithmetic, addressing and flags needed by the included disk. Check additional forms and flag dependencies against a reference before using them.

## Traps

Calls preserve registers and condition codes. Coordinates are signed words, relative to the center of a 512 × 342 raster. X increases right and Y increases down. Each frame starts black with white ink.

| Instruction | Inputs and behavior |
| --- | --- |
| `trap #0` | Present frame and return to host. |
| `trap #1` | Move the pen to D0.W, D1.W. |
| `trap #2` | Draw a line from the pen to D0.W, D1.W, updating the pen. |
| `trap #3` | Fill a circle at D0.W, D1.W with radius D2.B. Radius zero plots one pixel. |
| `trap #4` | Draw NUL-terminated text from A0, centered on D0.W with top edge D1.W and integer scale D2.B. See the uppercase 5 × 7 font in pixels.mjs. |
| `trap #5` | Set ink brightness to D0.W, clamped to 0–255. |
| `trap #6` | D0–D2 supply three sustained MIDI pitches sampled every 64 ticks. D3 supplies a bell pitch every 8 ticks, with 0 for a rest. Supply all four every frame. |
| `trap #7` | Set whole-frame brightness to D0.W, clamped to 0–255. |
| `trap #8` | Load 16 consecutive RGB triplets from A0 for this frame. Ink values 0, 16, …, 240 select the stops. Intermediate indices interpolate adjacent colors. Entries 241–255 use the last color. Call before drawing and use trap #7 to fade the image. |

For music, call `trap #6` before the drawing code. The player uses a separate 68000 instance to read the first sound call every eight ticks. Web Audio schedules the next second of music against its own clock, so a late video frame can skip a picture without dropping the bell. The main CPU still calls the monitor each frame to light the keyboard.

## A minimal disk

```asm
.global start
start:
 moveq #0,d0
 moveq #0,d1
 move.w d7,d2
 andi.w #127,d2
 trap #3
 trap #0
```

This draws an expanding disk over 128 ticks. The screen is cleared by the host before the next tick.

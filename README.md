# 4KB Demos

**[Open the desk and play](https://cole-dexter.github.io/4KB/)**

4KB demos built by GPT 6.3 Astra

## Pick a floppy

Click or tap a disk, or drag it into the drive. The links below select a disk for you. Press **Space** or tap the drive to start.

| Disk | Film | Time | What to look or listen for |
| --- | --- | ---: | --- |
| 01 | [Ascension](https://cole-dexter.github.io/4KB/?disk=ascension) | 1:20 | A walk in the woods that ends among the stars |
| 02 | [Abyss](https://cole-dexter.github.io/4KB/?disk=abyss) | 1:04 | Three notes sent into the deep and an answer an octave below |
| 03 | [Between](https://cole-dexter.github.io/4KB/?disk=between) | 1:17 | A self-portrait in three Commodore 64 SID voices |
| 04 | [Ascension II · Rings](https://cole-dexter.github.io/4KB/?disk=rings) | 1:24 | Four familiar notes and a secret at Walden Pond |
| 05 | [AXIOM](https://cole-dexter.github.io/4KB/?disk=axiom) | 1:36 | A flight through a crystal that unfolds into a city |
| 06 | [Ascension III · Your Turn](https://cole-dexter.github.io/4KB/?disk=turn) | 1:40 | A century later, the girl on the swing tells her side of the story |

To watch the **Ascension** trilogy in order, play disks **01 → 04 → 06**. Listen for the same four notes in all three. If you want to see how far the size limit can stretch, try [AXIOM’s standalone edition](https://cole-dexter.github.io/4KB/disks/axiom.html). The entire web page fits in 4,000 bytes, player included.

## Using the desk

Both computers play every disk. Use **Mac / C64** to switch without losing your place. **Automatic** picks the Macintosh on Apple devices and the Commodore 64 elsewhere. The browser remembers your choice when storage is available.

On a phone, tap the film or the magnifier to return to the desk. Use the side arrows to look around. Open **ⓘ** for the selected disk’s notes and downloads.

| Action | Control |
| --- | --- |
| Insert | Drag to the drive, tap the disk or press Space on the desk |
| Pause, resume or replay | Space or the playback button |
| Seek | Timeline, or arrow keys with the timeline focused |
| Enlarge the film | Z or click the CRT during playback |
| Mute or unmute | M |
| Browser fullscreen | F where supported |
| Eject and return to the desk | E |

## Explore the studio

The C64 desk pairs a breadbin keyboard with a 1702 monitor and a 1541 drive. Click the Commodore badge for a chime.

Click the lamp to dim the room or the window to cycle through sunset, rain and moonlight over San Francisco. Watch the ferry cross the bay beneath the Golden Gate, with the Transamerica Pyramid to the right. Tap the Saturn print to watch the moons orbit on the idle screen. Click the screen or press Escape to return.

Play notes by dragging over the illustrated keyboard or pressing `A S D G H J K L ;` while the computer is idle. During the film, the keys light up with the melody. The mouse starts the disk or toggles playback. Try the mug, the plant and the rainbow badge too.

The books by the coffee contain excerpts from Thoreau and Emerson. The shelf holds notes on the imagery. Reading pauses the film. The speaker button mutes both room sounds and music. The room follows your system’s reduced motion preference.

## Run your own copy

[Download the repository ZIP](https://github.com/cole-dexter/4KB/archive/refs/heads/main.zip) and unzip it, or clone the repository with Git. If you have Python 3, run the following command from the project folder.

```sh
python3 -m http.server 3000 --directory docs
```

Open <http://localhost:3000/>. The repository includes all six programs and both emulators. You can play immediately without compiling anything or supplying ROMs.

For a single file you can take offline, run `node tools/offline.mjs` with Node.js 22 or later. Open `build/4kb-demos.html` in your browser to use the whole desk without a server.

## Notes on the films

Each entry links to the source and the program that runs on the desk. The newest disk comes first.

### Disk 06 · Ascension III · Your Turn

> I’m eight. Our oak is 100.

A hundred years after you planted an acorn at Walden Pond, a girl in red sneakers tries to kick the setting sun. Her little brother hums along as she swings. He wants to know who gave her the very first push.

[Play Your Turn](https://cole-dexter.github.io/4KB/?disk=turn) · [68000 source](src/turn.s) · [4,000-byte disk](docs/disks/turn.bin) · [Coral floppy](docs/assets/turn.svg)

The film lasts a second for every summer the oak has seen. At sunset, the swing makes a round trip every four seconds. She sings two notes going out and two coming back.

<details>
<summary>Where to find the four notes and play them back to her</summary>

At **0:42**, look inside the eye from the first *Ascension*. That’s the moment her reflection appears. When she puts her ear to the tree, the camera travels through exactly 100 growth rings in eight seconds.

The four bells from *Ascension* and *Rings* are **D4, A3, E4, A4**. Her little brother answers an octave lower at **0:24**. Watch the swallows above her shoes and the stars that light up one by one at **1:04**. The program reads the same four pitch bytes to set their heights. Each semitone moves a swallow two pixels and a star eight.

On the desk, tap the plant above the bookshelf, then the envelope under Saturn. On a phone, use the right arrow to look around. Tap the **0:42** postmark to turn her letter over. Play the four bright stars from left to right and wait for her brother. The [letter](docs/letter.mjs) prints a frame from this disk and reads both parts from its score. You can do this with any disk in the drive.

The 68000 program draws 3,200 frames. Its code and shapes take 2,968 bytes, the score 384, the palettes 96, the cuts 26 and the words 526. The last byte ends her last line.

</details>

### Disk 05 · AXIOM

*AXIOM* is a 96-second flight through a crystal. A cloud of sparks condenses above a black ocean. As the first beat lands, the camera dips between towers and follows a seam of light into the crystal itself.

[WebAssembly source](src/axiom.wat) · [4,000-byte disk](docs/disks/axiom.wasm) · [Play the 4,000-byte HTML edition](https://cole-dexter.github.io/4KB/disks/axiom.html) · [Green floppy](docs/assets/axiom.svg)

On either desk, insert the lime-green floppy. Pause at **0:42** for the inside of the tunnel or **1:28** for the eclipse. Open **ⓘ**, render a 4K wallpaper and download the PNG. The disk traces a wider 3840 × 2160 view of that moment. Before playback, the wallpaper opens on the eclipse.

The standalone HTML file contains the same program, compressed with Zopfli, plus a player. Download it from **ⓘ** or save the [HTML file](docs/disks/axiom.html) locally. Open it in a modern browser and press **Play** to loop the film with sound. Tap anywhere to pause or resume. Both the raw disk and the whole standalone page are exactly **4,000 bytes** each.

<details>
<summary>How AXIOM spends its 4,000 bytes</summary>

| Part | Bytes |
| --- | ---: |
| Ray marcher, camera, lighting, water and color | 2,228 |
| Wave function shared by the picture and synthesizer | 65 |
| Sequencer, instruments and stereo delays | 817 |
| Twelve pairs of keyframes and their scales | 400 |
| Chord voicings, arrangement, arpeggio and two melodies | 234 |
| Seven rows of lettering | 28 |
| WebAssembly headers, types, exports and other framing | 228 |
| **Total** | **4,000** |

The program uses WebAssembly SIMD to trace four rays at once. It folds each point into a wedge, rotates it, doubles it and moves it. Three passes turn a box into a field of interlocking surfaces. Folding the vertical coordinate around a moving waterline produces the reflection. A ray stops independently when it reaches a surface, goes beyond the far plane or takes 56 steps.

The same wave approximation that ripples the water drives a detuned FM synthesizer. It writes 3,145,728 samples per channel at 32,768 Hz. At 120 BPM, a sixteenth note lasts exactly 4,096 samples. Each camera move takes four bars. The last eight seconds let the final chord decay.

The [standalone packer](tools/axiom.py) compresses the 4,000-byte module to 2,350 bytes. It treats that stream as one integer and writes it with an alphabet of 93 printable ASCII characters. The result takes 2,875 bytes, leaving 1,125 for the HTML, decoder, canvas, audio and playback controls. The tests decode the page independently and compare every byte with the raw disk. If the audio device never starts, the standalone page steps through the frames silently.

The module has zero imports. It exports memory `m`, audio routine `a()` and frame routine `v(seconds, width, height)`. See the [source header](src/axiom.wat) for the memory layout. The 32 MiB working space holds generated pixels and sound. The desk runs the program in a worker, follows the audio clock and varies the live resolution with rendering speed. Pausing requests a sharper still. The wallpaper renderer uses a separate instance so it can reuse the audio space for pixels.

</details>

### Disk 04 · Ascension II · Rings

*Ascension II · Rings* begins with the question that closed *Ascension*. Every night at Walden Pond, someone hears the same four notes. A machine listens to an acorn and finds a hundred summers inside. The film imagines a secret about how life remembers.

[68000 source](src/rings.s) · [4,000-byte disk](docs/disks/rings.bin) · [Purple floppy](docs/assets/rings.svg) · [Play the original first](https://cole-dexter.github.io/4KB/?disk=ascension)

The 84-second sequel runs at 32 frames per second. Its first four bell notes come from Disk 01. Listen for them at the pond and on the swing. There’s a clue on the bookshelf if you miss the message halfway through.

<details>
<summary>How the secret works</summary>

Read the first letters of the thirteen captions, starting with “Who was listening?” At 42 seconds the processor assembles the reply from those letters in scratch memory. The disk contains no second copy of the message. All four voices reverse their sequence of notes at that instant. The animation from 0:41 to 0:43 looks identical in either direction.

The program computes a 256-entry sine table every frame with an oscillator that uses integer arithmetic. A hundred distorted circles become the grooves of a record. The branch that holds the swing belongs to the same recursive oak that grows at the end. A figure eight and a beating heart share the same strands of light.

Memory traveling into the past is a device of the story. It gives the listener a chance to care for someone who will live a century later.

Rustle the plant above the bookshelf, then open the envelope under Saturn. On a phone, use the right arrow to see the shelf. The letter comes from the girl on the swing. Tap the picture to hear her four notes again.

The [letter](docs/letter.mjs) runs Disk 04 on a second 68000. It prints the reply from the midpoint frame and plays the first four bells over one full swing. Your current disk stays in the drive. The film resumes only if it was playing when you opened the letter.

</details>

### Disk 03 · Between

*Between* is a self-portrait by ChatGPT. A question about home becomes a field of letters, the Golden Gate Bridge and one light moving across San Francisco. The tune opens with two voices. Listen for a third voice to enter when the first letters fall.

[6510 source](src/between.asm) · [Score](src/score.inc) · [4,000-byte PRG](docs/disks/between.prg) · [1541 disk image](docs/disks/between.d64) · [SID soundtrack](docs/disks/between.sid)

The orange disk runs for 3,840 PAL frames, about 76.6 seconds. The Commodore program draws a 320 × 200 bitmap, expands seven title letters into VIC-II sprites, and plays music from a raster interrupt. The three SID voices carry a pulse melody, a triangle bass and a broken chord interleaved with short noise bursts. The closing phrase moves from D minor to a D major melody with an added ninth.

To play on a PAL C64, mount the D64 in drive 8, type `LOAD"BETWEEN",8,1` and then `RUN`. In VICE you can also autostart the PRG. Reset after the final frame. The D64 is a 174,848-byte disk container with just one file. The PSID is a standalone music player built from the same score. The PRG needs neither of these files to play.

### Disk 02 · Abyss

*Abyss* follows a tiny survey craft into the midnight zone. Its three-note call travels through a shoal, a glowing jellyfish and a wireframe canyon. Listen for the reply an octave down.

The 64-second film runs at 32 ticks per second. A single 256-entry sine table drives the waves, propeller, jellyfish and whale. The disk spends 48 bytes on color, from deep indigo through turquoise to the last light of dawn. Its 96 paired whale contours take 192 bytes. The same wavefront routine sends the song in both directions.

[Assembly source](src/abyss.s) · [4,000-byte disk](docs/disks/abyss.bin) · [Teal floppy](docs/assets/abyss.svg)

### Disk 01 · Ascension

*Ascension* is an 80-second film written in Motorola 68000 assembly. Turn on sound for the original four-voice score.

A person goes to the woods to listen. A machine learns to see, and dreams the same forest as a recursive tree. As intelligence accelerates, the scale changes from a single eye to an orbiting lattice of stars. The closing question returns to the person who started listening.

The opening echoes Thoreau’s *Walden* and Emerson’s *Nature*. The technological singularity and gravitational singularity meet here as a visual metaphor. The gravity well is illustrative, the tesseract is a projection of a four-dimensional cube, and the idea of a universe organizing into a mind is speculation.

[Assembly source](src/ascension.s) · [4,000-byte disk](docs/disks/ascension.bin) · [Emulator](docs/cpu.mjs)

## What fits in 4 KB

Each program is **4,000 bytes**. The upper limit is 4,096 bytes per demo. The browser, emulators, floppy art and room are outside that budget. Both desks accept all disks. Each disk selects its own runtime.

- **AXIOM** targets the browser’s WebAssembly runtime. Both desks host it. The screen and stereo samples come directly from the disk. The SIMD instructions require a modern browser. The program cannot boot a physical Macintosh or C64. The standalone HTML edition also uses DecompressionStream.
- **Between** includes its load address, BASIC launcher, machine code, geometry, custom font, captions, music driver and score. The [PAL core](emulator/README.md) runs the actual 6510 instructions. Video and audio come from VIC-II and SID emulation. A first seek into an unseen part of the film runs the intervening frames at high speed. The player saves checkpoints to make subsequent seeks faster.
- **Ascension**, **Abyss**, **Rings** and **Your Turn** are big-endian 68000 binaries. The [monitor](MONITOR.md) provides drawing primitives, a font and oscillators for the 512 × 342 display. These programs target the project’s monitor and cannot boot a physical Macintosh.

The C64 emulator includes components from chips under the [zlib/libpng license](emulator/chips/LICENSE).

The studio backdrops were created with generative image tools. The San Francisco view, floppies, screen and interactions are rendered separately.

## Build from source and run the tests

Install GNU Make, 64tass, GNU Binutils for m68k and WABT (Debian packages `make`, `64tass`, `binutils-m68k-linux-gnu`, `wabt`). Node.js 22 or later runs the tests and desk packer. Python 3 and Zopfli pack the standalone edition of AXIOM.

```sh
python3 -m venv build/venv
. build/venv/bin/activate
python3 -m pip install zopfli==0.2.3.post1
make -B
make test
make offline
```

Use `make CROSS=m68k-elf-` with an alternative GNU cross toolchain. The Makefile uses 64tass for the C64 and assembles the 68000 programs at address zero. AXIOM assembles with `wat2wasm` (tested with WABT 1.0.39). Set `WAT2WASM` to use a different executable. The build rejects oversized binaries. To confirm reproducibility, run `git diff --exit-code -- docs/disks` after rebuilding.

<details>
<summary>Optional checks for emulation, browser playback and touch controls</summary>

Run these from the repository root. For browser tests, install Playwright and the browsers you want to test, run `make offline` and start `make serve` in a separate terminal.

- Run `tests/vice.sh` with VICE (`c1541`, `x64sc`) installed to extract the PRG, compare it with a fresh build and run to the final frame in the independent emulator. See [emulator details](emulator/README.md).
- Run `node tests/between.cjs` and `ENGINE=webkit node tests/between.cjs` for C64 audio, video, disk swaps, seeking, replay and offline touch checks using Playwright.
- Run `node tests/axiom.cjs` with Playwright to compare the paused picture and stereo samples with the raw disk, export a 4K wallpaper and check both offline editions. Set `ENGINE=webkit` or `ENGINE=firefox` to check those browsers. The audio clock check needs a working output. A PulseAudio null sink works for headless Firefox.
- Run `node tests/rings.cjs` and `ENGINE=webkit node tests/rings.cjs` to check both desks, the hidden letter, its picture and four notes, links between the films, replay and offline touch playback.
- Run `node tests/turn.cjs` and `ENGINE=webkit node tests/turn.cjs` to check Disk 06 on both desks, the postmark, the playable stars and both parts of the duet. Set `ENGINE=firefox` to run the same checks in Firefox.
- Install `machine68k==0.5.3` in a Python virtual environment and run `python3 tests/reference.py rings`. Substitute `turn`, `ascension` or `abyss` to check the other 68000 disks. This runs the program on Musashi, comparing a digest of every frame’s monitor calls against the JavaScript CPU.
- Run `node tests/browser.cjs` with Chromium. Set `CHROMIUM` to a system Chromium path if needed. Set `BASE_URL` to check a published copy instead of localhost.
- Run `node tests/computer.cjs` and `ENGINE=webkit node tests/computer.cjs` to check the OS defaults and saved selection.
- Run `node tests/responsive.cjs` and `ENGINE=webkit node tests/responsive.cjs` with the corresponding Playwright browsers installed. These check touch interactions, window resizing, portrait, landscape, simulated cutout insets, control reachability and playback at 34 viewport sizes. Set `WEBKIT` or `CHROMIUM` for custom executables.

</details>

## Add a 68000 disk

1. Create `src/<id>.s` with a global `start` at the first byte. Follow the [monitor reference](MONITOR.md). Each frame must be independently renderable so seeking works.
2. Add the disk to [the catalog](docs/catalog.mjs). Give it a stable ID, title, tick count, rate and description. Supply an optional `label` for long titles. The first entry is the default. Each disk gets a URL ending in `?disk=<id>`. The info window links to other disks automatically.
3. The catalog generates a floppy button with a pixel label for each disk. For custom artwork, add an SVG in `docs/assets` and target the disk ID in `docs/style.css`. The offline packer embeds SVGs referenced there. The tray currently fits six disks. Check the spacing at phone and desktop widths when you expand the collection.
4. Run `make -B test offline`, check the film on the desk, then commit the source, catalog and generated `docs/disks/<id>.bin`.

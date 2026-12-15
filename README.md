# 4KB Demos

[Play Abyss](https://cole-dexter.github.io/4KB/?disk=abyss) · [Play Ascension](https://cole-dexter.github.io/4KB/?disk=ascension)

Use the **Mac / C64** menu at the top to switch computers. Automatic selects Macintosh on macOS, iOS and iPadOS, and Commodore 64 elsewhere. An explicit choice persists in this browser when storage is available. Select Automatic to clear it. Switching desks keeps your place in the film.

The C64 desk pairs a breadbin keyboard with a 1702 monitor, a 1541 drive and 5¼-inch floppy jackets. Click the Commodore badge for a chime.

Drag either floppy into the drive, or click or tap it. The slot and Space start the selected disk. To change films, eject with E or insert the other disk while the desk is visible.

**Disk 02 · Abyss** follows a tiny survey craft into the midnight zone. Its three-note call travels through a shoal, a glowing jellyfish and a wireframe canyon. Listen for the reply an octave down.

The 64-second film runs at 32 ticks per second. A single 256-entry sine table drives the waves, propeller, jellyfish and whale. The disk spends 48 bytes on color, from deep indigo through turquoise to the last light of dawn. Its 96 paired whale contours take 192 bytes. The same wavefront routine sends the song in both directions.

[Assembly source](src/abyss.s) · [4,000-byte disk](docs/disks/abyss.bin) · [Teal floppy](docs/assets/abyss.svg)

**Disk 01 · Ascension** is an 80-second film written in Motorola 68000 assembly. Drag the labeled floppy into the slot below the screen, or click or tap the disk. Turn on sound for the original four-voice score.

A person goes to the woods to listen. A machine learns to see, and dreams the same forest as a recursive tree. As intelligence accelerates, the scale changes from a single eye to an orbiting lattice of stars. The closing question returns to the person who started listening.

The opening echoes Thoreau’s *Walden* and Emerson’s *Nature*. The technological singularity and gravitational singularity meet here as a visual metaphor. The gravity well is illustrative, the tesseract is a projection of a four-dimensional cube, and the idea of a universe organizing into a mind is speculation.

[Assembly source](src/ascension.s) · [4,000-byte disk](docs/disks/ascension.bin) · [Emulator](docs/cpu.mjs)

## Explore the studio

Click the lamp to dim the room or the window to cycle through sunset, rain and moonlight. Tap the Saturn print to watch the moons orbit on the idle screen. Click the screen or press Escape to return. On narrow displays, use the side arrows to look around.

Play notes by dragging over the illustrated keyboard or pressing A S D G H J K L ; while the Mac is idle. During the film, the keys light up with the melody. The mouse starts the disk or toggles playback. Try the mug, the plant and the rainbow badge too.

The books by the coffee contain excerpts from Thoreau and Emerson. The shelf holds notes on the imagery. Reading pauses the film. The speaker button mutes both room sounds and music. The room follows your system’s reduced motion preference.

## Screen sizes and touch

The layout follows the available browser height as mobile toolbars move. On compact screens, the floppy still slides into the drive before the film expands. Tap the film or the magnifier to return to the desk. Use the side arrows in portrait or a narrow split-screen window. On very wide monitors the desk stays centered with the surrounding colors extended into the margins.

## Play locally

With Python 3, run `make serve` and open <http://localhost:3000/>. Both disks are checked in. No package installation, Apple ROM, or external service is needed to play. Run `make offline` with Node.js to produce a self-contained `build/4kb-demos.html` for offline playback.

| Action | Control |
| --- | --- |
| Insert | Drag to the drive, tap the disk or press Space on the desk |
| Pause, resume or replay | Space or the playback button |
| Seek | Timeline, or arrow keys with the timeline focused |
| Enlarge the film | Z or click the CRT during playback |
| Mute or unmute | M |
| Browser fullscreen | F where supported |
| Eject and return to the desk | E |

## What fits in 4 KB

Each raw big-endian machine-code file is **4,000 bytes**. It includes the scene logic, geometry, sine table, captions and music data. The limit is 4,096 bytes per demo. The browser supplies an interpreter, drawing primitives, font, oscillators and the surrounding desk. These host components are outside the size limit.

Both desks run the same 68000 programs. The Commodore setup simulates the appearance and sounds of the hardware without emulating a 6510 CPU or BASIC. The 512 × 342 display has a simulated CRT treatment with monochrome and indexed-color modes. The emulator implements the 68000 instructions used here and a custom graphics and sound monitor. It does not emulate Macintosh ROM services, System Software, physical drive timing or the original one-bit display. The disks run on this monitor. They cannot boot a physical Macintosh. The desk backdrops were created with generative image tools. The floppies, screen, program and interactions are rendered separately.

## Build and verify

Install GNU Make and GNU Binutils for m68k (Debian/Ubuntu package `binutils-m68k-linux-gnu`). Node.js 22 or later runs the tests and offline packer.

```sh
make -B
make test
make offline
```

Use `make CROSS=m68k-elf-` with an alternative GNU cross toolchain. The Makefile assembles for the original 68000, links at address zero and rejects oversized output before replacing a disk. To confirm reproducibility, run `git diff --exit-code -- docs/disks` after rebuilding.

The following checks are optional. Run them from the repository root.

- Install `machine68k==0.5.3` in a Python virtual environment and run `python3 tests/reference.py ascension` and `python3 tests/reference.py abyss`. This runs the program on Musashi, comparing a digest of every frame’s monitor calls against the JavaScript CPU.
- With Playwright and Chromium installed, start `make serve` in another terminal. Run `node tests/browser.cjs` after `make offline`. Set `CHROMIUM` to a system Chromium path if needed. Set `BASE_URL` to check a published copy instead of localhost.
- Run `node tests/computer.cjs` and `ENGINE=webkit node tests/computer.cjs` to check the OS defaults and saved selection.
- Run `node tests/responsive.cjs` and `ENGINE=webkit node tests/responsive.cjs` with the corresponding Playwright browsers installed. These check touch interactions, window resizing, portrait, landscape, simulated cutout insets, control reachability and playback at 27 viewport sizes. Set `WEBKIT` or `CHROMIUM` for custom executables.

## Add a disk

1. Create `src/<id>.s` with a global `start` at the first byte. Follow the [monitor reference](MONITOR.md). Each frame must be independently renderable so seeking works.
2. Add the disk to [the catalog](docs/catalog.mjs). Give it a stable ID, short label, tick count, rate and description. The first entry is the default. Each disk gets a URL ending in `?disk=<id>`. The info window links to other disks automatically.
3. The catalog generates a floppy button with a pixel label for each disk. For custom artwork, add an SVG in `docs/assets`, target the disk ID in `docs/style.css` and embed the SVG in `tools/offline.mjs`. Update the pocket positions for more than two floppies and include the new button in the viewport checks.
4. Run `make -B test offline`, check the film on the desk, then commit the source, catalog and generated `docs/disks/<id>.bin`.

## GitHub Pages

GitHub Pages serves the root of the `gh-pages` branch. That branch contains the exact contents of `main:docs`. All asset links are relative.

To publish a new disk, commit your changes on `main` and run `bash tools/publish.sh` with Git and an authenticated GitHub CLI. The script pushes `main` to the signed-in account’s public `4KB` repository and publishes the committed `docs/` tree to `gh-pages`. Both pushes use normal fast-forward checks. For a new repository, GitHub may require enabling **Settings → Pages → Deploy from a branch → gh-pages → / (root)**.

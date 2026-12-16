// The program runs on a MOS 6510 with PAL VIC-II and SID chips.
// The browser only loads a SYS program, displays VIC pixels, and queues PCM.
const PAL_SAMPLES = 896
const PAL_RING = 64
const PAL_AHEAD = 48
const PAL_CHECKPOINT = 24
let palModule

function readCaptions(bytes, start, count) {
  const abc = " ABCDEFGHIJKLMNOPQRSTUVWXYZ.,?'- "
  const lines = []
  let line = ''
  for (let i = start; i < bytes.length && lines.length < count; i++) {
    if (bytes[i]) line += abc[bytes[i]] ?? ' '
    else {
      lines.push(line)
      line = ''
    }
  }
  return lines
}

async function palBinary() {
  const response = await fetch('pal.wasm')
  if (!response.ok) throw Error('Cannot read the PAL emulator')
  return WebAssembly.compile(await response.arrayBuffer())
}

export class PalC64 {
  static async create(bytes, film) {
    try {
      palModule ??= palBinary()
      return new PalC64(await palModule, bytes, film)
    } catch (e) {
      palModule = undefined
      throw e
    }
  }

  constructor(module, bytes, film) {
    const load = bytes[0] | (bytes[1] << 8)
    const sys = String.fromCharCode(...bytes.subarray(7, 12)).match(/^\d+\0/)
    const entry = sys && parseInt(sys[0], 10)
    if (
      bytes.length > 4096 ||
      load !== 0x801 ||
      bytes[6] !== 0x9e ||
      !entry ||
      entry < load ||
      entry >= load + bytes.length - 2
    )
      throw Error('Expected a 4 KB Commodore BASIC SYS program')

    this.film = film
    const c = (this.core = new WebAssembly.Instance(module).exports)
    const buffer = c.memory.buffer
    this.state = new Uint8Array(buffer, c.ram(), c.stateSize())
    this.ram = this.state.subarray(0, 65536)
    this.ram.set(bytes.subarray(2), load)
    c.boot(entry)
    this.vic = new Uint8Array(buffer, c.screen(), 504 * 272)
    this.sid = new Float32Array(buffer, c.audio(), PAL_SAMPLES)
    this.palette = new Uint32Array(buffer, c.palette(), 16)
    this.checkpoints = []
    this.ring = Array.from({ length: PAL_RING }, () => ({
      pixels: new Uint8Array(320 * 200),
      audio: new Float32Array(PAL_SAMPLES),
      tick: -1,
    }))
    this.next = 0
    this.audioFrom = null
    // Accessible transcript from the program's own null-terminated glyph data.
    // Compressed disks report a pointer once their 6510 unpacker has run.
    if (film.captionPointer) return
    let i = bytes.length - 2
    for (let n = 0; n < film.lines; n++) {
      while (i >= 0 && bytes[i]) i--
      i--
    }
    this.lines = readCaptions(bytes, i + 2 + film.title.length, film.lines)
  }

  // Save machine state before the frame. No stored video or music assets.
  advance(capture = true) {
    const tick = this.next++
    if (tick % PAL_CHECKPOINT === 0 && !this.checkpoints[tick / PAL_CHECKPOINT])
      this.checkpoints[tick / PAL_CHECKPOINT] = this.state.slice()
    if (this.core.frame() !== PAL_SAMPLES) throw Error('Unexpected SID sample count')
    if (!capture) return
    const frame = this.ring[tick % PAL_RING]
    frame.tick = tick
    frame.audio.set(this.sid)
    const { pitchBase = 36, captionPointer, section, lines } = this.film
    frame.lead = this.ram[0x21] ? this.ram[0x21] + pitchBase : 0
    if (captionPointer) {
      // Company exposes its live part number and the address of the poem.
      // Follow the VIC's actual second-line ink through pauses and seeks.
      const ready = this.ram[8] === 1
      if (ready && !this.lines) {
        const start = this.ram[captionPointer] | (this.ram[captionPointer + 1] << 8)
        this.lines = readCaptions(this.ram, start, lines)
      }
      frame.line = ready ? 2 * this.ram[6] : -1
      frame.count = this.ram[0x400 + 23 * 40] ? 2 : 1
      if (!ready || this.ram[4] >= lines / 2) frame.lead = 0
    } else {
      frame.line = 2 * Math.floor(tick / section)
      frame.count = 2
    }
    // Discard the PAL overscan. The emulator uses a 504-byte scanline.
    for (let y = 0; y < 200; y++) {
      const start = (y + 36) * 504 + 32
      frame.pixels.set(this.vic.subarray(start, start + 320), y * 320)
    }
  }

  warm() {
    // Run the first fraction of a second during physical insertion.
    while (this.next < PAL_AHEAD) this.advance()
  }

  restore(tick) {
    const page = Math.min(Math.floor(tick / PAL_CHECKPOINT), this.checkpoints.length - 1)
    if (page >= 0 && (this.next > tick || this.next < page * PAL_CHECKPOINT)) {
      this.state.set(this.checkpoints[page])
      this.next = page * PAL_CHECKPOINT
    }
  }

  // Unvisited sections require actually running the program. Yield during
  // long jumps so that another drag, pause or eject can interrupt a seek.
  async seek(tick, current, progress) {
    this.restore(tick)
    while (this.next + 8 < tick) {
      const until = performance.now() + 22
      while (this.next < tick && performance.now() < until) this.advance(false)
      progress(this.next)
      await new Promise((resolve) => setTimeout(resolve, 0))
      if (!current()) return
    }
  }

  show(tick, ctx, sound, monitor) {
    const end = Math.min(this.film.ticks, tick + (sound ? PAL_AHEAD : 1))
    if (this.ring[tick % PAL_RING].tick !== tick || this.next > tick + PAL_RING)
      this.restore(tick)
    while (this.next < end) this.advance(this.next >= tick)
    const frame = this.ring[tick % PAL_RING]
    this.img ??= ctx.createImageData(320, 200)
    const pixels = new Uint32Array(this.img.data.buffer)
    for (let i = 0; i < pixels.length; i++) pixels[i] = this.palette[frame.pixels[i] & 15]
    ctx.putImageData(this.img, 0, 0)
    monitor.notes = [0, 0, 0, frame.lead]
    monitor.caption =
      frame.line < 0
        ? ''
        : this.lines
            .slice(frame.line, frame.line + frame.count)
            .join(' ')
            .trim()
    if (sound) {
      const from = Math.max(this.audioFrom ?? tick, tick)
      if (end - from >= 10 || (end === this.film.ticks && end > from)) {
        const pcm = new Float32Array(PAL_SAMPLES * (end - from))
        for (let n = from; n < end; n++)
          pcm.set(this.ring[n % PAL_RING].audio, PAL_SAMPLES * (n - from))
        sound.queueSID(pcm, from / this.film.fps, PAL_SAMPLES * this.film.fps)
        this.audioFrom = end
      }
    }
  }
}

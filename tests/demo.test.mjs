import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { catalog } from '../docs/catalog.mjs'
import { M68k, readScore } from '../docs/cpu.mjs'
import { Monitor } from '../docs/pixels.mjs'

const bytes = (id) =>
  readFileSync(
    new URL(
      '../docs/disks/' + id + '.' + (catalog.find((d) => d.id === id).extension ?? 'bin'),
      import.meta.url,
    ),
  )
test('catalog IDs are unique and every disk fits in 4 KiB', () => {
  assert.equal(new Set(catalog.map((d) => d.id)).size, catalog.length)
  for (const disk of catalog) {
    assert.match(disk.id, /^[a-z0-9-]+$/)
    assert.ok(bytes(disk.id).length <= 4096)
    assert.ok(disk.ticks > 0 && disk.fps > 0)
  }
})

test('machine rejects empty, oversized and runaway programs', () => {
  assert.throws(() => new M68k(new Uint8Array(0)), /size/)
  assert.throws(() => new M68k(new Uint8Array(4097)), /size/)
  const loop = new M68k(Uint8Array.of(0x60, 0xfe))
  assert.throws(() => loop.frame(0), /too many instructions/)
})

test('Ascension renders every frame with a balanced stack and a score', () => {
  const film = catalog.find((d) => d.id === 'ascension')
  const m = new Monitor()
  const code = bytes(film.id)
  assert.equal(code.length, 4000)
  const machine = new M68k(code, m.trap.bind(m))
  const captions = new Set()
  let notes = 0
  for (let tick = 0; tick < film.ticks; tick++) {
    m.clear()
    m.caption = ''
    m.notes = []
    machine.frame(tick)
    assert.equal(machine.a[7], 65536)
    assert.ok(m.caption)
    captions.add(m.caption)
    assert.equal(m.notes.length, 4)
    if (m.notes[3]) notes++
    assert.equal(m.notes[1] - m.notes[0], 7)
    assert.ok(m.pixels.includes(255))
    // Ring around the central void. The next scene with a star has a lit core.
    if (tick >> 8 === 5) {
      assert.equal(m.pixels[171 * 512 + 256], 0)
      assert.equal(m.pixels[171 * 512 + 306], 254)
    }
    if (tick >> 8 === 7) assert.equal(m.pixels[157 * 512 + 256], 255)
  }
  assert.deepEqual(Buffer.from(machine.mem.buffer, 0, code.length), code)
  assert.equal(captions.size, 12)
  assert.ok(notes > 0 && notes < film.ticks)
  assert.equal(m.caption, 'WHO WAS LISTENING?')
})

test('seeking agrees with a cold start, including scratch memory scenes', () => {
  const m = new Monitor()
  const cpu = new M68k(bytes('ascension'), m.trap.bind(m))
  for (const tick of [2340, 1660, 1920, 2121, 1769, 0, 1743, 1968]) {
    const other = new Monitor()
    const fresh = new M68k(bytes('ascension'), other.trap.bind(other))
    m.clear()
    other.clear()
    cpu.frame(tick)
    fresh.frame(tick)
    assert.deepEqual(m.pixels, other.pixels)
  }
})

test('Abyss renders eight shots with a 16-color palette and a pitched reply', () => {
  const film = catalog.find((d) => d.id === 'abyss')
  const m = new Monitor()
  const code = bytes(film.id)
  assert.equal(code.length, 4000)
  const cpu = new M68k(code, m.trap.bind(m))
  const shots = new Set()
  const melody = []
  for (let tick = 0; tick < film.ticks; tick++) {
    m.clear()
    cpu.frame(tick)
    assert.equal(cpu.a[7], 65536)
    assert.equal(m.palette.length, 768)
    assert.equal(m.notes.length, 4)
    assert.ok(m.caption && m.pixels.some((p) => p >= 160))
    shots.add(m.caption)
    melody.push(m.notes[3])
  }
  assert.equal(shots.size, 8)
  assert.equal(m.caption, 'WE SANG UNTIL DAWN.')
  for (const t of [0, 24, 40]) assert.equal(melody[t] - 12, melody[1152 + t])
  assert.deepEqual(Buffer.from(cpu.mem.buffer, 0, code.length), code)
  m.idle(false)
  assert.equal(m.palette, null)
  // A seek into the tunnel must populate the ring buffer before using it.
  for (const tick of [1390, 1328, 1535, 1280, 1944]) {
    const fresh = new Monitor()
    fresh.clear()
    new M68k(code, fresh.trap.bind(fresh)).frame(tick)
    m.clear()
    cpu.frame(tick)
    assert.deepEqual(m.pixels, fresh.pixels)
  }
})

test('Rings builds its reply from the poem and plays its four parts in both directions', () => {
  const film = catalog.find((d) => d.id === 'rings')
  const code = bytes(film.id)
  assert.equal(code.length, 4000)
  assert.equal(film.ticks, 84 * film.fps)
  const m = new Monitor()
  const cpu = new M68k(code, m.trap.bind(m))
  const frames = []
  const music = []
  const lines = []
  const counts = new Set()
  const half = film.ticks / 2
  const render = (tick) => {
    m.clear()
    cpu.frame(tick)
    assert.equal(cpu.a[7], 65536)
    assert.ok(m.caption && m.caption.length <= 40)
    assert.equal(m.palette.length, 768)
    assert.equal(m.notes.length, 4)
  }
  const trap = cpu.trap
  cpu.trap = (...args) => {
    trap(...args)
    if (args[0] === 4 && /^\d{3}$/.test(m.caption)) counts.add(+m.caption)
  }
  for (let tick = 0; tick < film.ticks; tick++) {
    render(tick)
    music.push(m.notes)
    if (tick % 192 === 96) {
      lines.push(m.caption)
      frames.push([tick, m.pixels.slice()])
      assert.equal(m.level, 255)
    }
    if (tick >= half - 32 && tick < half) frames.push([tick, m.pixels.slice()])
  }
  assert.deepEqual(
    [...counts],
    Array.from({ length: 100 }, (_, i) => i + 1),
  )
  assert.equal(lines.shift(), 'ASCENSION II')
  assert.equal(lines.length, 13)
  assert.equal(lines.at(-1), 'UNDER THE STARS I PLANTED HER SHADE.')
  assert.deepEqual(music, [...music].reverse())
  assert.deepEqual(
    readScore(code, film.ticks),
    music.filter((_, i) => i % 8 === 0),
  )
  assert.deepEqual(Buffer.from(cpu.mem.buffer, 0, code.length), code)

  // Every frame must also work after a seek with arbitrary scratch bytes.
  for (const [tick, image] of frames.reverse()) {
    new Uint8Array(cpu.mem.buffer, code.length).fill(0xa5)
    render(tick)
    assert.deepEqual(m.pixels, image)
    if (tick >= half - 32 && tick < half) {
      render(film.ticks - 1 - tick)
      assert.deepEqual(m.pixels, image)
    }
  }
  render(half)
  assert.equal(m.caption.replaceAll(' ', ''), lines.map((line) => line[0]).join(''))
  assert.ok(!code.includes(Buffer.from(m.caption)))

  // Ask Disk 01 for the line and tune that pass from one story to the next.
  const first = catalog.find((d) => d.id === 'ascension')
  const original = new M68k(bytes(first.id), m.trap.bind(m))
  original.frame(first.ticks - 1)
  assert.equal(m.caption, lines[0])
  const motif = [0, 16, 32, 48].map((tick) => {
    original.frame(tick)
    return m.notes[3]
  })
  for (const start of [32, 2 * 192, 8 * 192]) {
    assert.deepEqual(
      motif.map((_, i) => music[start + i * 16][3]),
      motif,
    )
  }
})

test('Your Turn tells a hundred summers in 3,200 independently seekable frames', () => {
  const film = catalog.find((d) => d.id === 'turn')
  const code = bytes(film.id)
  assert.equal(code.length, 4000)
  assert.equal(film.ticks, 100 * film.fps)
  const m = new Monitor()
  const cpu = new M68k(code, m.trap.bind(m))
  const score = readScore(code, film.ticks)
  const frames = []
  const lines = new Map()
  const palettes = new Set()
  function render(tick) {
    m.clear()
    m.caption = ''
    m.notes = []
    cpu.frame(tick)
    assert.equal(cpu.a[7], 65536)
    assert.ok(m.caption && m.caption.length <= 40)
    assert.equal(m.palette.length, 768)
    assert.equal(m.notes.length, 4)
  }
  for (let tick = 0; tick < film.ticks; tick++) {
    render(tick)
    assert.deepEqual(m.notes, score[tick >> 3])
    palettes.add(Buffer.from(m.palette).toString('hex'))
    if (tick % film.fps === 0) lines.set(tick / film.fps, m.caption)
    if (tick % 128 === 64 || tick === 42 * film.fps - 1) {
      frames.push([tick, m.pixels.slice()])
      assert.equal(m.level, 255)
    }
  }
  assert.equal(palettes.size, 2)
  assert.equal(lines.get(4), "I'M EIGHT. OUR OAK IS 100.")
  assert.equal(lines.get(16), 'I SING TWO NOTES OUT.')
  assert.equal(lines.get(18), 'TWO COMING BACK.')
  assert.equal(lines.get(24), 'MY LITTLE BROTHER HUMS.')
  assert.equal(lines.get(42), 'WHO WAS LISTENING?')
  assert.equal(lines.get(44), 'I WAS.')
  assert.equal(m.caption, 'YOUR TURN.')
  assert.deepEqual(Buffer.from(cpu.mem.buffer, 0, code.length), code)

  // The girl's hair ribbon enters the pupil exactly at the old postmark.
  for (const [tick, image] of frames.reverse()) {
    new Uint8Array(cpu.mem.buffer, code.length).fill(0xa5)
    render(tick)
    assert.deepEqual(m.pixels, image)
    if (tick === 42 * film.fps - 1)
      assert.ok(!image.slice(135 * 512 + 245, 135 * 512 + 268).includes(112))
    if (tick === 42 * film.fps)
      assert.ok(image.slice(135 * 512 + 245, 135 * 512 + 268).includes(112))
  }
})

test('The four bells of Ascension become a duet and four stars on Disk 06', () => {
  const code = bytes('turn')
  const score = readScore(code, 3200)
  const firstBells = (id) =>
    readScore(bytes(id), 96)
      .map((n) => n[3])
      .filter(Boolean)
      .slice(0, 4)
  const motif = firstBells('ascension')
  assert.deepEqual(motif, [62, 57, 64, 69])
  assert.deepEqual(firstBells('rings'), motif)
  const phrase = (s) => motif.map((_, i) => score[(s + i) * 4][3])
  for (const s of [0, 16, 20, 44, 64, 84, 92]) assert.deepEqual(phrase(s), motif)
  assert.deepEqual(
    phrase(24),
    motif.map((n) => n - 12),
  )

  const m = new Monitor()
  const cpu = new M68k(code, m.trap.bind(m))
  // A star lights on each downbeat. The height is eight pixels per semitone.
  for (const [i, pitch] of motif.entries()) {
    const offset = (171 + (54 - pitch) * 8) * 512 + 130 + i * 84
    m.clear()
    cpu.frame((64 + i) * 32 - 1)
    assert.notEqual(m.pixels[offset], 255)
    m.clear()
    cpu.frame((64 + i) * 32)
    assert.equal(m.notes[3], pitch)
    assert.equal(m.pixels[offset], 255)
  }
})

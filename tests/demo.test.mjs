import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { catalog } from '../docs/catalog.mjs'
import { M68k } from '../docs/cpu.mjs'
import { Monitor } from '../docs/pixels.mjs'

const bytes = (id) => readFileSync(new URL('../docs/disks/' + id + '.bin', import.meta.url))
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

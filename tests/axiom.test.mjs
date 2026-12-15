import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { inflateSync } from 'node:zlib'
import { catalog } from '../docs/catalog.mjs'

const file = (ext) => readFileSync(new URL('../docs/disks/axiom.' + ext, import.meta.url))
const bytes = file('wasm')
const module = new WebAssembly.Module(bytes)
const film = catalog.find((disk) => disk.id === 'axiom')

test('both editions fit in 4,000 bytes and the player embeds the original disk', () => {
  const html = file('html')
  assert.equal(bytes.length, 4000)
  assert.equal(html.length, 4000)
  // Independently recover the disk from the string literal.
  const encoded = html.toString('ascii').match(/for\(j of"([^"]+)"/)[1]
  const alphabet = Array.from({ length: 95 }, (_, i) => String.fromCharCode(32 + i)).filter(
    (c) => c !== '"' && c !== '\\',
  )
  let value = 0n
  for (const c of encoded) {
    const digit = alphabet.indexOf(c)
    assert.notEqual(digit, -1)
    value = value * 93n + BigInt(digit)
  }
  assert.deepEqual(inflateSync(Buffer.from(value.toString(16), 'hex')), bytes)
  assert.deepEqual(WebAssembly.Module.imports(module), [])
  assert.deepEqual(
    WebAssembly.Module.exports(module)
      .map((e) => e.name)
      .sort(),
    ['a', 'm', 'v'],
  )
  assert.equal(film.ticks / film.fps, 96)
})

test('all twelve shots are opaque, animated and randomly seekable', () => {
  const { m, v } = new WebAssembly.Instance(module).exports
  const w = 144,
    h = 96
  const table = new Uint8Array(m.buffer, 0, 1024)
  const before = table.slice()
  const pixels = new Uint32Array(m.buffer, 1024, w * h)
  const guard = new Uint8Array(m.buffer, 1024 + pixels.byteLength, 128)
  guard.fill(73)
  const stills = []
  for (let t = 0; t < 96; t += 8) {
    v(t + 3, w, h)
    assert.ok(
      pixels.every((p) => p >>> 24 === 255),
      'alpha at ' + t,
    )
    assert.ok(new Set(pixels).size > 500, 'color variation at ' + t)
    const still = pixels.slice()
    stills.push(still)
    v(t + 3.5, w, h)
    assert.notDeepEqual(pixels, still)
  }
  for (let i = stills.length - 1; i >= 0; i--) {
    v(8 * i + 3, w, h)
    assert.deepEqual(pixels, stills[i])
  }
  assert.deepEqual(table, before)
  assert.ok(guard.every((value) => value === 73))
})

test('AXIOM synthesizes an unclipped 96-second stereo score independently of video', () => {
  const { m, v, a } = new WebAssembly.Instance(module).exports
  const left = new Float32Array(m.buffer, 8 << 20, 96 * 32768)
  const right = new Float32Array(m.buffer, 20 << 20, left.length)
  a()
  let peak = 0,
    energy = 0,
    difference = 0
  for (let i = 0; i < left.length; i++) {
    peak = Math.max(peak, Math.abs(left[i]), Math.abs(right[i]))
    energy += left[i] ** 2 + right[i] ** 2
    difference += (left[i] - right[i]) ** 2
  }
  assert.ok(peak > 0.5 && peak < 1)
  assert.ok(Math.sqrt(energy / (left.length * 2)) > 0.08)
  assert.ok(difference / energy > 0.02)
  assert.ok(right.subarray(-1024).every((v) => Math.abs(v) < 0.0001))
  const original = left.slice()
  v(42, 576, 384)
  assert.deepEqual(left, original)
  a()
  assert.deepEqual(left, original)
})

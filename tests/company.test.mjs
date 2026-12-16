import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { PalC64 } from '../docs/pal.mjs'
import { catalog } from '../docs/catalog.mjs'

const film = catalog.find((item) => item.id === 'company')
const program = readFileSync('docs/disks/company.prg')
const sid = readFileSync('docs/disks/company.sid')
const module = await WebAssembly.compile(readFileSync('docs/pal.wasm'))
const ctx = {
  createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }),
  putImageData() {},
}

test('the boot cartridge fits a 4 KiB ROM and contains the same film as the disk', () => {
  const rom = readFileSync('docs/disks/company.rom')
  const crt = readFileSync('docs/disks/company.crt')
  assert.equal(program.length, 4000)
  assert.equal(rom.length, 4096)
  assert.equal(rom.readUInt16LE(0), 0x8009)
  assert.equal(rom.readUInt16LE(2), 0x8009)
  assert.equal(rom.subarray(4, 9).toString('hex'), 'c3c2cd3830') // CBM80
  assert.deepEqual(rom.subarray(143, 4000), program.subarray(143))
  assert.ok(rom.subarray(4000).every((byte) => byte === 0xff))
  assert.equal(crt.subarray(0, 16).toString(), 'C64 CARTRIDGE   ')
  assert.equal(crt.readUInt16BE(22), 0) // generic cartridge
  assert.equal(crt.readUInt16BE(24), 1) // EXROM low, GAME high
  assert.equal(crt.subarray(64, 68).toString(), 'CHIP')
  assert.equal(crt.readUInt16BE(76), 0x8000)
  assert.equal(crt.readUInt16BE(78), 8192)
  assert.deepEqual(crt.subarray(80), Buffer.concat([rom, rom]))
})

// Listen to the sound chip as well as inspecting the score. Compare the
// fundamental with the adjacent semitones using a short windowed DFT.
function power(samples, midi) {
  const omega = (2 * Math.PI * 440 * 2 ** ((midi - 69) / 12)) / (896 * film.fps)
  let a = 0,
    b = 0
  for (let i = 0; i < samples.length; i++) {
    const s = samples[i] * (1 - Math.cos((2 * Math.PI * i) / samples.length))
    a += s * Math.cos(omega * i)
    b += s * Math.sin(omega * i)
  }
  return (a * a + b * b) / samples.length ** 2
}

test('Company builds both kernels, sings both parts, and keeps the answer until the reply', async () => {
  const cpu = new PalC64(module, program, film)
  const { ram } = cpu
  const checkpoints = new Map()
  const ending = []
  const duet = []
  const tune = new Float32Array(896 * film.ticks)
  let lastLead = 0,
    firstAnswer = null,
    heartFrames = 0
  for (let t = 0; t < film.ticks; t++) {
    cpu.advance()
    const f = cpu.ring[t % cpu.ring.length]
    tune.set(f.audio, 896 * t)
    if (f.line < 0) continue
    const scene = f.line / 2
    if (scene === 10) heartFrames++
    if (!checkpoints.has(scene) && ram[3] >= 22) {
      const heart = scene === 10
      const end = heart ? 0x8e40 : 0x8940
      assert.equal(ram[end], 0x60) // RTS after generated code
      assert.equal(ram[0x6c00], heart ? 0xa9 : 0xbd)
      assert.ok(f.pixels.some((p) => p !== 0))
      checkpoints.set(scene, { t, pixels: f.pixels.slice(), audio: f.audio.slice() })
    }
    if (f.lead && f.lead !== lastLead) {
      if (scene === 7 || scene === 8) duet.push([t, f.lead, ram[0x22]])
      if (scene === 12) ending.push([t, f.lead, ram[0x22]])
      lastLead = f.lead
    }
    if (scene === 12 && f.count === 2) firstAnswer ??= t
  }
  assert.equal(cpu.lines.length, film.lines)
  assert.equal(checkpoints.size, 13)
  assert.ok(heartFrames >= 340)
  assert.equal(ram[4], 13)
  assert.equal(ram[0x26], 8)
  assert.equal(ram[0x46], 67) // the corrected star
  // Identical arpeggios, chord changes and melody in the separate PSID release.
  assert.ok(Buffer.from(ram.subarray(0x4000, 0x6000)).includes(sid.subarray(-228)))
  assert.deepEqual(
    duet.map(([, n, w]) => [n, w]),
    [
      [62, 16],
      [57, 16],
      [64, 64],
      [69, 64],
    ],
  )
  assert.deepEqual(
    ending.map(([, n]) => n),
    [62, 57, 64, 67, 69],
  )
  assert.ok(Math.abs(firstAnswer - ending.at(-1)[0]) <= 2)
  for (const [t, n] of [...duet, ...ending]) {
    const samples = tune.subarray((t + 3) * 896, (t + 18) * 896)
    const peak = power(samples, n)
    assert.ok(peak > 0.00001, 'audible pitch ' + n)
    assert.ok(peak > 4 * Math.max(power(samples, n - 1), power(samples, n + 1)))
  }
  // There is a real rest in the middle of the two voices' exchange.
  assert.ok(tune.subarray(3070 * 896, 3170 * 896).every((x) => Math.abs(x) < 0.0001))

  // Poll the same matrix input as SPACE. The desk normally replays via seek.
  ram[0xdc01] = 0xef
  for (let i = 0; i < 70; i++) cpu.advance()
  assert.equal(ram[4], 0)
  assert.equal(ram[8], 1)
  const monitor = {}
  const show = async (t) => {
    await cpu.seek(
      t,
      () => true,
      () => {},
    )
    cpu.show(t, ctx, null, monitor)
  }
  await show(firstAnswer - 4)
  assert.doesNotMatch(monitor.caption, /FIX IT/)
  await show(firstAnswer + 4)
  assert.match(monitor.caption, /JUST TO HEAR HER FIX IT/)
  for (const [scene, { t, pixels, audio }] of [...checkpoints].reverse()) {
    await show(t)
    const actual = cpu.ring[t % cpu.ring.length]
    assert.deepEqual(actual.pixels, pixels)
    assert.deepEqual(actual.audio, audio)
    assert.ok(monitor.caption.startsWith(cpu.lines[2 * scene]))
  }
})

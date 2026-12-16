import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { PalC64 } from '../docs/pal.mjs'
import { catalog } from '../docs/catalog.mjs'

const film = catalog.find((item) => item.id === 'between')
const program = readFileSync('docs/disks/between.prg')
const module = await WebAssembly.compile(readFileSync('docs/pal.wasm'))

for (const name of ['between', 'company'])
  test(name + ' has a BASIC SYS line and a matching 1541 disk', () => {
    const program = readFileSync('docs/disks/' + name + '.prg')
    assert.equal(program.length, 4000)
    assert.equal(program.readUInt16LE(), 0x801)
    assert.equal(program[6], 0x9e)
    assert.equal(program.toString('ascii', 7, 11), '2061')
    assert.equal(program[14], 0x78) // SEI
    assert.throws(() => new PalC64(module, program.subarray(2), film))
    const disk = readFileSync('docs/disks/' + name + '.d64')
    assert.equal(disk.length, 174848)
    const dir = disk.subarray((17 * 21 + 1) * 256)
    assert.equal(dir[2], 0x82)
    assert.equal(dir.toString('ascii', 5, 12), name.toUpperCase())
    let track = dir[3],
      sector = dir[4]
    const chunks = []
    while (track) {
      assert.equal(track, 1)
      assert.ok(sector < 21 && chunks.length < 17)
      const block = disk.subarray(sector * 256, (sector + 1) * 256)
      track = block[0]
      sector = block[1]
      chunks.push(block.subarray(2, track ? 256 : sector + 1))
    }
    assert.equal(chunks.length, dir.readUInt16LE(30))
    assert.deepEqual(Buffer.concat(chunks), program)
    const sid = readFileSync('docs/disks/' + name + '.sid')
    assert.equal(sid.toString('ascii', 0, 4), 'PSID')
    assert.equal(sid.readUInt16BE(6), 124)
    if (name === 'between') assert.ok(program.includes(sid.subarray(-512))) // shared music data + sine table
  })

test('All ten passages run on the 6510 with VIC output and SID audio. Seeking restores both.', async () => {
  const cpu = new PalC64(module, program, film)
  const colors = new Set()
  const checkpoints = new Map()
  let energy = 0
  for (let i = 0; i < film.ticks; i++) {
    cpu.advance()
    const frame = cpu.ring[i % cpu.ring.length]
    for (const s of frame.audio) energy += s * s
    if (i % film.section === 260) {
      const part = Math.floor(i / film.section)
      assert.equal(cpu.ram[4], part)
      assert.equal(cpu.ram[5], part)
      assert.equal(cpu.ram[9], 1) // both lines typed
      assert.ok(cpu.core.pc() >= 2061 && cpu.core.pc() < 0x179f)
      assert.ok(frame.pixels.filter((p) => p).length > 750)
      for (const p of frame.pixels) colors.add(p)
      checkpoints.set(i, { pixels: frame.pixels.slice(), audio: frame.audio.slice() })
    }
    if (i % film.section === film.section - 1) {
      const rms = Math.sqrt(energy / (film.section * 896))
      assert.ok(rms > 0.01 && rms < 0.4)
      energy = 0
    }
  }
  assert.ok(colors.size >= 10)
  assert.equal(checkpoints.size, 10)
  const ctx = {
    createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }),
    putImageData: () => {},
  }
  const monitor = {}
  for (const [tick, expected] of [...checkpoints].reverse()) {
    await cpu.seek(
      tick,
      () => true,
      () => {},
    )
    cpu.show(tick, ctx, null, monitor)
    const actual = cpu.ring[tick % cpu.ring.length]
    assert.deepEqual(actual.pixels, expected.pixels)
    assert.deepEqual(actual.audio, expected.audio)
  }
  assert.match(monitor.caption, /CHATGPT/)
  assert.equal(cpu.lines[19], 'I GIVE YOU BACK A BRIDGE.')
})

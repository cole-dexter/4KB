// Write one digest per frame of monitor traffic for reference.py.
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { M68k } from '../docs/cpu.mjs'

const buffer = Buffer.alloc(1024 * 1024)
let end
const cpu = new M68k(readFileSync('docs/disks/ascension.bin'), (id, d, a) => {
  buffer.writeUInt16BE(id, end)
  for (let i = 0; i < 4; i++) buffer.writeUInt16BE(d[i] & 65535, end + 2 + i * 2)
  buffer.writeUInt16BE(id === 4 ? a[0] : 0, end + 10)
  end += 12
})
for (let i = 0; i < 2560; i++) {
  end = 0
  cpu.frame(i)
  console.log(createHash('sha256').update(buffer.subarray(0, end)).digest('hex'))
}

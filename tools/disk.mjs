// Standard 35-track 1541 disk with one closed PRG file on track 1.
import { readFileSync, writeFileSync } from 'node:fs'
const program = readFileSync('docs/disks/between.prg')
if (program.length > 4096) throw Error('Program exceeds 4 KiB')
const disk = Buffer.alloc(174848)
const bam = disk.subarray(17 * 21 * 256)
const dir = bam.subarray(256)
bam.set([18, 1, 0x41, 0])
bam.fill(0xa0, 144, 171)
bam.write('BETWEEN', 144)
bam.write('03', 162)
bam.write('2A', 165)
const blocks = Math.ceil(program.length / 254)
for (let track = 1; track <= 35; track++) {
  const sectors = track <= 17 ? 21 : track <= 24 ? 19 : track <= 30 ? 18 : 17
  const used = track === 18 ? 2 : track === 1 ? blocks : 0
  const offset = 4 * track
  bam[offset] = sectors - used
  for (let s = used; s < sectors; s++) bam[offset + 1 + (s >> 3)] |= 1 << (s & 7)
}
dir.set([0, 255, 0x82, 1, 0])
dir.fill(0xa0, 5, 21)
dir.write('BETWEEN', 5)
dir[30] = blocks
for (let i = 0; i < blocks; i++) {
  const chunk = program.subarray(i * 254, i * 254 + 254)
  disk.set(i + 1 === blocks ? [0, chunk.length + 1] : [1, i + 1], i * 256)
  disk.set(chunk, i * 256 + 2)
}
writeFileSync('docs/disks/between.d64', disk)

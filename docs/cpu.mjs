// 68000 subset used by the demo disks. Big endian, flat 64 KiB address space.
// The monitor calls address zero once per tick with the clock in D7.
export class M68k {
  constructor(bytes, trap) {
    if (!bytes.length || bytes.length > 4096) throw Error('Invalid disk size')
    this.mem = new DataView(new ArrayBuffer(65536))
    new Uint8Array(this.mem.buffer).set(bytes)
    this.d = new Int32Array(8)
    this.a = new Int32Array(8)
    this.trap = trap
  }

  frame(time, stopAfter = 0) {
    const { d, a, mem } = this
    d.fill(0)
    a.fill(0)
    d[7] = time
    a[7] = 65536
    let pc = 0,
      z = false,
      n = false,
      v = false,
      c = false
    const next = () => {
      const value = mem.getInt16(pc)
      pc += 2
      return value
    }
    const word = (x) => (x << 16) >> 16
    const put = (r, x) => {
      d[r] = (d[r] & 0xffff0000) | (x & 65535)
    }
    const flags = (x) => {
      z = x === 0
      n = x < 0
      v = c = false
    }
    const push = (x) => mem.setInt32((a[7] -= 4), x)
    const read = (ea, size = 2) => {
      const r = ea & 7
      let addr = a[r]
      switch (ea >> 3) {
        case 0:
          return size === 1 ? (d[r] << 24) >> 24 : word(d[r])
        case 1:
          return word(a[r])
        case 2:
          break
        case 3:
          a[r] += size
          break
        case 5:
          addr += next()
          break
        case 6: {
          const index = next()
          addr += word(d[(index >> 12) & 7]) + ((index << 24) >> 24)
          break
        }
        case 7:
          if (r === 4) return next()
          if (r === 2) {
            addr = pc + next()
            break
          }
        default:
          throw Error('Unsupported source ' + ea)
      }
      return size === 1 ? mem.getInt8(addr) : mem.getInt16(addr)
    }
    const condition = (code) => {
      switch (code) {
        case 0:
        case 1:
          return true
        case 2:
          return !c && !z
        case 3:
          return c || z
        case 4:
          return !c
        case 5:
          return c
        case 6:
          return !z
        case 7:
          return z
        case 10:
          return !n
        case 11:
          return n
        case 12:
          return n === v
        case 13:
          return n !== v
        case 14:
          return n === v && !z
        case 15:
          return n !== v || z
      }
    }
    for (let budget = 300000; budget > 0; budget--) {
      const op = next() & 65535
      const group = op >>> 12,
        r = op & 7,
        dest = (op >> 9) & 7,
        ea = op & 63
      if (group === 7) {
        flags((d[dest] = (op << 24) >> 24))
      } else if (group === 6) {
        const base = pc,
          disp = (op << 24) >> 24 || next()
        if (condition((op >> 8) & 15)) {
          if (((op >> 8) & 15) === 1) push(pc)
          pc = base + disp
        }
      } else if (group === 3 || group === 1) {
        const x = read(ea, group === 3 ? 2 : 1)
        switch ((op >> 6) & 7) {
          case 0:
            if (group === 3) put(dest, x)
            else d[dest] = (d[dest] & ~255) | (x & 255)
            break
          case 1:
            a[dest] = x
            continue
          case 2:
            mem.setInt16(a[dest], x)
            break
          case 3:
            mem.setInt16(a[dest], x)
            a[dest] += 2
            break
          default:
            throw Error('Unsupported destination')
        }
        flags(x)
      } else if ((op & 0xf1ff) === 0x41fa) {
        a[dest] = pc + next()
      } else if ((op & 0xfff0) === 0x4e40) {
        if (op === 0x4e40) return
        this.trap(op & 15, d, a, mem)
        if ((op & 15) === stopAfter) return
      } else if (op === 0x4e75) {
        pc = mem.getInt32(a[7])
        a[7] += 4
      } else if ((op & 0xfff8) === 0x51c8) {
        const base = pc,
          offset = next()
        put(r, d[r] - 1)
        if (word(d[r]) !== -1) pc = base + offset
      } else if ((op & 0xfff8) === 0x4440 || (op & 0xfff8) === 0x4a40) {
        if ((op & 0xfff8) === 0x4440) put(r, -d[r])
        flags(word(d[r]))
      } else if (op === 0x48a7) {
        const mask = next()
        for (let i = 7; i >= 0; i--) if (mask & (0x8000 >> i)) mem.setInt16((a[7] -= 2), d[i])
      } else if (op === 0x4c9f) {
        const mask = next()
        for (let i = 0; i < 8; i++)
          if (mask & (1 << i)) {
            d[i] = mem.getInt16(a[7])
            a[7] += 2
          }
      } else if ((op & 0xf1f8) === 0xc040) {
        put(dest, d[dest] & d[r])
        flags(word(d[dest]))
      } else if ((op & 0xf1c0) === 0xc1c0) {
        flags((d[dest] = word(d[dest]) * read(ea)))
      } else if ((op & 0xf1c0) === 0x81c0) {
        const x = read(ea),
          q = Math.trunc(d[dest] / x)
        if (!x || q !== word(q)) throw Error('Invalid division')
        d[dest] = (d[dest] % x << 16) | (q & 65535)
        flags(q)
      } else if (group === 14 && !(op & 32)) {
        const count = dest || 8,
          long = !!(op & 128)
        let x = long ? d[r] : word(d[r])
        if (op & 256) x <<= count
        else if (op & 8) x = (long ? x : x & 65535) >>> count
        else x >>= count
        if (long) d[r] = x
        else put(r, x)
        flags(long ? x : word(x))
      } else if ((op & 0xfff8) === 0x0240) {
        put(r, d[r] & next())
        flags(word(d[r]))
      } else if ((op & 0xf1c0) === 0xd0c0) {
        a[dest] += read(ea)
      } else {
        // ADD/SUB/CMP.W, including immediate and quick encodings.
        const reg = group === 0 || group === 5 ? r : dest
        const lhs = word(d[reg])
        let rhs,
          sub,
          compare = false
        if ([9, 11, 13].includes(group) && (op & 448) === 64) {
          rhs = read(ea)
          sub = group !== 13
          compare = group === 11
        } else if (group === 5 && (op & 248) === 64) {
          rhs = dest || 8
          sub = op & 256
        } else if ([0x440, 0x640, 0xc40].includes(op & 0xfff8)) {
          rhs = next()
          sub = op < 0x600 || op >= 0xc00
          compare = op >= 0xc00
        } else throw Error('Opcode ' + op.toString(16) + ' at ' + (pc - 2).toString(16))
        const result = lhs + (sub ? -rhs : rhs)
        flags(word(result))
        v = result !== word(result)
        c = sub ? (lhs & 65535) < (rhs & 65535) : (lhs & 65535) + (rhs & 65535) > 65535
        if (!compare) put(reg, result)
      }
    }
    throw Error('Frame took too many instructions')
  }
}

// Read the music from trap 6 on a private CPU. Stop there so we don't
// compute the image twice. Drawing and seeking keep their own registers.
export function readScore(bytes, ticks) {
  const score = Array(Math.ceil(ticks / 8)).fill(null)
  let beat = 0
  const reader = new M68k(bytes, (id, d) => {
    if (id === 6) score[beat] = Array.from(d.subarray(0, 4), (pitch) => pitch & 127)
  })
  for (; beat < score.length; beat++) reader.frame(beat * 8, 6)
  return score
}

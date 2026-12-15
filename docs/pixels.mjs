// Five by seven monitor font, rows packed as 5-bit values.
const rows = {
  A: '0e11111f111111',
  B: '1e11111e11111e',
  C: '0f10101010100f',
  D: '1e11111111111e',
  E: '1f10101e10101f',
  F: '1f10101e101010',
  G: '0f10101311110f',
  H: '1111111f111111',
  I: '0e04040404040e',
  J: '0702020212120c',
  K: '11121418141211',
  L: '1010101010101f',
  M: '111b1515111111',
  N: '11191515131111',
  O: '0e11111111110e',
  P: '1e11111e101010',
  Q: '0e11111115120d',
  R: '1e11111e141211',
  S: '0f10100e01011e',
  T: '1f040404040404',
  U: '1111111111110e',
  V: '11111111110a04',
  W: '1111111515150a',
  X: '11110a040a1111',
  Y: '11110a04040404',
  Z: '1f01020408101f',
  0: '0e11131519110e',
  1: '040c040404040e',
  2: '0e11010204081f',
  3: '1e01010e01011e',
  4: '02060a121f0202',
  5: '1f10101e01011e',
  6: '0e10101e11110e',
  7: '1f010204080808',
  8: '0e11110e11110e',
  9: '0e11110f01010e',
  '.': '00000000000606',
  '?': '0e110102040004',
  ',': '00000000000604',
  '-': '0000001f000000',
  '!': '04040404040004',
  ':': '00040000000400',
  '/': '01010204081010',
  "'": '04040800000000',
}
const font = Object.fromEntries(
  Object.entries(rows).map(([k, s]) => [k, s.match(/../g).map((b) => parseInt(b, 16))]),
)

export function letters(draw, str, x, y, scale = 1, bold = 0) {
  x -= Math.floor(((str.length * 6 - 1) * scale + bold) / 2)
  for (const ch of str) {
    font[ch]?.forEach((line, row) => {
      for (let i = 0; i < 5; i++) {
        if (line & (16 >> i)) draw(x + i * scale, y + row * scale, scale + bold, scale)
      }
    })
    x += scale * 6
  }
}

export function label(canvas, text, bold = 0, color = '#fff3d6') {
  canvas.width = (text.length * 6 - 1) * 3 + bold
  canvas.height = 21
  const ctx = canvas.getContext('2d')
  ctx.fillStyle = color
  letters(ctx.fillRect.bind(ctx), text, canvas.width >> 1, 0, 3, bold)
}

// Rasterize directly in memory, so lines are crisp even at subpixel CSS scales.
export class Monitor {
  constructor() {
    this.pixels = new Uint8Array(512 * 342)
    this.notes = []
  }
  clear() {
    this.palette = null
    this.pixels.fill(0)
    this.notes = []
    this.caption = ''
    this.level = this.ink = 255
  }
  box(x, y, w, h) {
    const left = Math.max(x, 0),
      right = Math.min(x + w, 512)
    if (left >= right) return
    for (let i = Math.max(y, 0); i < Math.min(y + h, 342); i++) {
      this.pixels.fill(this.ink, i * 512 + left, i * 512 + right)
    }
  }
  line(x, y) {
    let i = this.x,
      j = this.y
    const dx = Math.abs(x - i),
      dy = -Math.abs(y - j)
    const sx = i < x ? 1 : -1,
      sy = j < y ? 1 : -1
    let err = dx + dy
    for (;;) {
      if (i >= 0 && i < 512 && j >= 0 && j < 342) this.pixels[j * 512 + i] = this.ink
      if (i === x && j === y) break
      const e = err * 2
      if (e >= dy) {
        err += dy
        i += sx
      }
      if (e <= dx) {
        err += dx
        j += sy
      }
    }
  }
  trap(id, d, a, mem) {
    const x = ((d[0] << 16) >> 16) + 256,
      y = ((d[1] << 16) >> 16) + 171,
      size = d[2] & 255
    switch (id) {
      case 1:
        break
      case 2:
        this.line(x, y)
        break
      case 3:
        for (let j = -size; j <= size; j++) {
          const w = Math.floor(Math.sqrt(size * size - j * j))
          this.box(x - w, y + j, 2 * w + 1, 1)
        }
        return
      case 4: {
        let s = ''
        for (let i = a[0]; mem.getUint8(i); i++) s += String.fromCharCode(mem.getUint8(i))
        letters(this.box.bind(this), s, x, y, size, size > 2 ? 1 : 0)
        this.caption = s
        return
      }
      case 5:
        this.ink = Math.max(0, Math.min(255, x - 256))
        return
      case 6:
        this.notes = Array.from(d.slice(0, 4), (n) => n & 127)
        return
      case 7:
        this.level = Math.max(0, Math.min(255, x - 256))
        return
      case 8: {
        // Sixteen packed RGB stops. Interpolate the 16 shades after each stop.
        const colors = new Uint8ClampedArray(256 * 3)
        for (let i = 0; i < 256; i++) {
          const start = a[0] + (i >> 4) * 3
          const end = Math.min(start + 3, a[0] + 45)
          const f = (i & 15) / 16
          for (let ch = 0; ch < 3; ch++) {
            colors[i * 3 + ch] = mem.getUint8(start + ch) * (1 - f) + mem.getUint8(end + ch) * f
          }
        }
        this.palette = colors
        return
      }
      default:
        throw Error('Unknown monitor call')
    }
    this.x = x
    this.y = y
  }
  idle(blink, text = 'INSERT DISK', c64 = false) {
    this.clear()
    if (c64) {
      this.palette = new Uint8Array(768)
      this.palette.set([61, 48, 161])
      this.palette.set([146, 143, 255], 765)
      this.pixels.fill(255)
      this.ink = 0
      this.box(37, 35, 438, 272)
      this.ink = 255
      const print = (s, x, y) => letters(this.box.bind(this), s, x, y, 2, 1)
      print('COMMODORE 64 BASIC V2', 256, 66)
      print('64K RAM  38911 BASIC BYTES FREE', 256, 102)
      print('READY.', 90, 157)
      print(text, 55 + text.length * 6, 194)
      if (!blink) this.box(55, 221, 12, 17)
      return
    }
    // A smiling 3.5 inch disk
    const b = (x, y, w, h) => this.box(196 + x * 5, 82 + y * 5, w * 5, h * 5)
    b(1, 0, 20, 1)
    b(0, 1, 1, 22)
    b(1, 23, 22, 1)
    b(23, 3, 1, 20)
    b(21, 1, 1, 1)
    b(22, 2, 1, 1)
    b(5, 0, 14, 8)
    this.ink = 0
    b(13, 1, 4, 6)
    this.ink = 255
    b(3, 10, 18, 1)
    b(3, 11, 1, 12)
    b(20, 11, 1, 12)
    b(8, 13, 1, blink ? 1 : 3)
    b(15, 13, 1, blink ? 1 : 3)
    b(9, 18, 1, 1)
    b(10, 19, 4, 1)
    b(14, 18, 1, 1)
    letters(this.box.bind(this), text, 256, 233, 3, 1)
  }
  paint(ctx, img) {
    const { pixels, level } = this
    const data = img.data
    if (this.palette) {
      const gain = level / 255
      for (let i = 0, j = 0; i < pixels.length; i++, j += 4) {
        const p = pixels[i] * 3
        data[j] = this.palette[p] * gain
        data[j + 1] = this.palette[p + 1] * gain
        data[j + 2] = this.palette[p + 2] * gain
        data[j + 3] = 255
      }
      ctx.putImageData(img, 0, 0)
      return
    }
    for (let i = 0, j = 0; i < pixels.length; i++, j += 4) {
      const p = (pixels[i] * level) / 255
      data[j] = 17 + p * 0.91
      data[j + 1] = 20 + p * 0.96
      data[j + 2] = 26 + p * 0.84
      data[j + 3] = 255
    }
    ctx.putImageData(img, 0, 0)
  }
}

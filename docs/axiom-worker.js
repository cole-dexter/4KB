// Everything visible on the CRT and both audio channels come from the disk.
// Keep its 32 MiB address space off the UI thread.
let demo

self.onmessage = async ({ data }) => {
  try {
    if (data.disk) {
      const { instance } = await WebAssembly.instantiate(data.disk)
      demo = instance.exports
      const memory = demo.m.buffer
      if (data.wallpaper !== undefined) {
        // This instance is only for the still. Its framebuffer can span the
        // space normally occupied by the score. No rescaling or CRT overlay.
        demo.v(data.wallpaper, 3840, 2160)
        const rgba = new Uint8ClampedArray(memory, 1024, 3840 * 2160 * 4)
        if (self.OffscreenCanvas?.prototype.convertToBlob) {
          const canvas = new OffscreenCanvas(3840, 2160)
          canvas.getContext('2d').putImageData(new ImageData(rgba, 3840), 0, 0)
          self.postMessage({ png: await canvas.convertToBlob() })
        } else {
          const pixels = rgba.slice()
          self.postMessage({ pixels }, [pixels.buffer])
        }
        return
      }
      const channels = []
      if (data.audio) {
        demo.a()
        for (const offset of [8 << 20, 20 << 20]) {
          channels.push(new Float32Array(memory, offset, 96 * 32768).slice())
        }
      }
      // These two phrases also light the keys in the room.
      const melody = new Uint8Array(memory, 624, 128).slice()
      self.postMessage(
        { channels, melody },
        channels.map((channel) => channel.buffer),
      )
      return
    }

    const { seconds, width, spare } = data
    const height = (width * 2) / 3
    const start = performance.now()
    demo.v(seconds, width, height)
    const elapsed = performance.now() - start
    const size = width * height * 4
    const pixels = spare?.length === size ? spare : new Uint8ClampedArray(size)
    pixels.set(new Uint8ClampedArray(demo.m.buffer, 1024, size))
    self.postMessage({ width, pixels, elapsed }, [pixels.buffer])
  } catch (error) {
    self.postMessage({ error: error.message })
  }
}

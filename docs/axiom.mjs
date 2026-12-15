// AXIOM is written in WebAssembly text. Its only inputs are time and raster size.
const axiomWorker = 'axiom-worker.js'
const shots = [
  'A crystal forms above a black ocean',
  'The crystal folds in on itself',
  'An archipelago under a red eclipse',
  'A flight between luminous towers',
  'A roll through suspended cities',
  'Inside a tunnel of nested cubes',
  'Blue light splits the crystal apart',
  'Fragments lock together again',
  'A dive through violet arches',
  'The eclipse returns through green light',
  'Gold islands over the water',
  'The crystal dissolves',
]

export class Axiom {
  constructor(bytes, film) {
    if (!bytes.length || bytes.length > 4000) throw Error('Expected a 4 KB WebAssembly disk')
    this.disk = bytes
    this.fps = film.fps
  }

  async warm(ctx, audio, fail) {
    const worker = (this.worker = new Worker(axiomWorker))
    this.ctx = ctx
    this.width = 288
    this.frames = this.milliseconds = 0
    this.level = 128
    const { channels, melody } = await new Promise((resolve, reject) => {
      worker.onerror = (e) => reject(new Error(e.message))
      worker.onmessage = ({ data }) => (data.error ? reject(new Error(data.error)) : resolve(data))
      worker.postMessage({ disk: this.disk, audio: Boolean(audio) })
    })
    if (audio) {
      this.track = audio.createBuffer(2, channels[0].length, 32768)
      channels.forEach((samples, i) => this.track.copyToChannel(samples, i))
    }
    this.melody = melody
    worker.onerror = (e) => fail(new Error(e.message))
    worker.onmessage = ({ data }) => {
      if (this.worker !== worker) return
      if (data.error) return fail(new Error(data.error))
      this.receive(data)
    }
  }

  close() {
    this.worker?.terminate()
    this.worker = this.track = this.spare = this.active = this.next = null
  }

  show(tick, playing, monitor) {
    const seconds = tick / this.fps
    const shot = Math.floor(seconds / 8)
    monitor.caption = 'AXIOM · ' + shots[shot]
    monitor.level = this.level
    // The sequencer uses the second phrase in the two faster passages.
    const phrase = shot > 3 && !(shot & 2) ? 64 : 0
    monitor.notes[3] = seconds < 88.25 ? this.melody[phrase + (Math.floor(seconds * 4) % 64)] : 0
    this.next = { seconds, playing }
    this.send()
  }

  // One in flight, one replaceable request. Never accumulate missed frames.
  // Ignore late responses from before a seek or a change of transport state.
  invalidate() {
    if (this.active) this.active.stale = true
    this.next = null
  }

  send() {
    if (this.active || !this.next) return
    const { seconds, playing } = (this.active = this.next)
    this.next = null
    const width = playing ? this.width : Math.min(1008, this.width * 3)
    const spare = this.spare
    this.spare = null
    this.worker.postMessage({ seconds, width, spare }, spare ? [spare.buffer] : [])
  }

  receive({ width, pixels, elapsed }) {
    const { playing, stale } = this.active
    this.active = null
    if (!stale) {
      const canvas = this.ctx.canvas
      if (canvas.width !== width) {
        canvas.width = width
        canvas.height = (width * 2) / 3
      }
      this.ctx.putImageData(new ImageData(pixels, width), 0, 0)
      // Sample the actual light coming off the CRT for the room's glow.
      let sum = 0
      for (let i = 0; i < pixels.length; i += 508) sum += pixels[i] + pixels[i + 1] + pixels[i + 2]
      this.level = Math.min(255, (sum * 508) / pixels.length)
      if (playing) this.adapt(elapsed)
    }
    this.spare = pixels
    this.send()
  }

  adapt(elapsed) {
    // Pixel cost is roughly quadratic in width. Leave headroom for presentation
    // at 30 fps. A dead band prevents repeated canvas resizes near the target.
    this.milliseconds += elapsed
    if (++this.frames < 12 && this.milliseconds < 500) return
    const mean = Math.max(1, this.milliseconds / this.frames)
    if (mean < 16 || mean > 30) {
      const blocks = Math.round((this.width * Math.sqrt(22 / mean)) / 36)
      this.width = 36 * Math.max(4, Math.min(20, blocks))
    }
    this.frames = this.milliseconds = 0
  }
}

// The still gets a separate address space so playback can resume immediately
// if the user closes the information window while the worker is rendering.
export function offerWallpaper(dialog, readDisk, seconds, time) {
  const holder = dialog.querySelector('#wallpaper')
  const button = document.createElement('button')
  let worker,
    url,
    closed = false
  button.textContent = 'Render a 4K wallpaper at ' + time
  holder.replaceChildren(button)
  function finish(png) {
    if (closed) return
    worker?.terminate()
    if (!png) {
      button.textContent = 'Try rendering the wallpaper again'
      button.disabled = false
      return
    }
    const link = document.createElement('a')
    url = URL.createObjectURL(png)
    link.href = url
    link.download = 'AXIOM-' + Math.round(seconds * 30) + '.png'
    link.textContent = 'Download 4K wallpaper · ' + time + ' ↓'
    holder.replaceChildren(link)
  }
  button.onclick = async () => {
    button.disabled = true
    button.textContent = 'Rendering 3840 × 2160…'
    try {
      const disk = await readDisk()
      if (closed) return
      worker = new Worker(axiomWorker)
      worker.onerror = () => finish()
      worker.onmessage = ({ data }) => {
        if (closed) return
        if (!data.pixels) return finish(data.png)
        // Fallback for browsers without an offscreen PNG encoder.
        worker.terminate()
        try {
          const canvas = document.createElement('canvas')
          canvas.width = 3840
          canvas.height = 2160
          canvas.getContext('2d').putImageData(new ImageData(data.pixels, 3840), 0, 0)
          canvas.toBlob(finish)
        } catch {
          finish()
        }
      }
      worker.postMessage({ disk, wallpaper: seconds })
    } catch {
      finish()
    }
  }
  dialog.addEventListener(
    'close',
    () => {
      closed = true
      worker?.terminate()
      if (url) URL.revokeObjectURL(url)
      holder.replaceChildren()
    },
    { once: true },
  )
}

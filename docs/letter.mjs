import { catalog } from './catalog.mjs'
import { M68k, readScore } from './cpu.mjs'
import { Monitor } from './pixels.mjs'

// Print the letter from Disk 04 on a private monitor. The visitor's current
// machine, disk, frame, and audio clock stay independent of the keepsake.
export function createLetter(dialog, diskBytes, sound, shortMotion) {
  const rings = catalog.find((item) => item.id === 'rings')
  const swing = dialog.querySelector('#swing')
  const status = swing.querySelector('span')
  let ctx, image, print, cpu, bells, animation

  function stop() {
    cancelAnimationFrame(animation)
    sound.stop()
  }
  async function play() {
    if (swing.disabled) return
    sound.unlock()
    if (!cpu) {
      swing.disabled = true
      status.textContent = 'Reading Disk 04…'
      try {
        const bytes = await diskBytes(rings)
        ctx = swing.querySelector('canvas').getContext('2d', { alpha: false })
        image = ctx.createImageData(512, 342)
        print = new Monitor()
        cpu = new M68k(bytes, print.trap.bind(print))
        print.clear()
        cpu.frame(rings.ticks / 2)
        dialog.querySelector('#reply').textContent = print.caption
        bells = readScore(bytes, rings.fps * 3).filter((notes) => notes[3])
        status.hidden = true
        swing.setAttribute('aria-label', swing.title)
      } catch {
        cpu = null
        status.textContent = 'Tap to retry Disk 04'
        swing.setAttribute('aria-label', 'Retry Disk 04')
        return
      } finally {
        swing.disabled = false
      }
    }
    if (!dialog.open) return
    stop()
    const start = performance.now()
    // Shot 8. From tick 32 to 160 the pendulum makes one complete swing.
    // The canvas clips the film's caption strip below scan line 280.
    const period = 128
    const seconds = period / rings.fps
    if (sound.ctx) {
      const first = sound.ctx.currentTime + 0.1
      bells.forEach((notes, i) => sound.play(notes, first + (i * seconds) / bells.length, false))
    }
    let previous = -1
    function draw(now) {
      const elapsed = Math.max(0, now - start)
      const step = shortMotion.matches
        ? 0
        : Math.min(period, 2 * Math.floor((elapsed * rings.fps) / 2000))
      if (step !== previous) {
        print.clear()
        cpu.frame(8 * 192 + 32 + step)
        print.paint(ctx, image)
        previous = step
      }
      if (!shortMotion.matches && step < period) animation = requestAnimationFrame(draw)
    }
    draw(start)
  }
  swing.onclick = play
  dialog.addEventListener('close', stop)
  return play
}

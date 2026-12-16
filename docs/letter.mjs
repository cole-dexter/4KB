import { catalog } from './catalog.mjs'
import { M68k, readScore } from './cpu.mjs'
import { Monitor } from './pixels.mjs'

// Print the letter from Disk 04 on a private monitor. The visitor's current
// machine, disk, frame, and audio clock stay independent of the keepsake.
export function createLetter(dialog, diskBytes, sound, shortMotion) {
  const rings = catalog.find((item) => item.id === 'rings')
  const swing = dialog.querySelector('#swing')
  const status = swing.querySelector('span')
  const postmark = dialog.querySelector('#postmark')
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
        postmark.disabled = false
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

  const front = dialog.querySelector('#letterFront')
  const back = dialog.querySelector('#postscript')
  const chart = dialog.querySelector('#chart')
  const echo = dialog.querySelector('#echo')
  const hint = echo.textContent
  const error = dialog.querySelector('#turnError')
  let stars = [],
    count = 0,
    visit = 0

  function resetStars() {
    count = 0
    echo.textContent = hint
    for (const star of stars) {
      star.classList.remove('lit')
      for (const glow of star.getAnimations()) glow.cancel()
    }
  }
  function turnPage(showBack) {
    stop()
    resetStars()
    error.hidden = true
    front.hidden = showBack
    back.hidden = !showBack
    dialog.setAttribute('aria-labelledby', showBack ? 'psTitle' : 'address')
    dialog.scrollTop = 0
  }
  function answer(notes) {
    echo.textContent = 'There he is, an octave lower. He heard you!'
    const now = sound.ctx?.currentTime
    notes.forEach((part, j) => {
      if (sound.ctx) sound.play(part, now + j + 1, false)
      if (!shortMotion.matches)
        stars[j].animate(
          { boxShadow: ['0 0 16px 6px #ffd585', '0 0 0 0 transparent'] },
          { delay: (j + 1) * 1000, duration: 850 },
        )
    })
  }
  function playStar(i, notes, brother) {
    sound.unlock()
    if (count === stars.length) {
      sound.stop()
      resetStars()
    }
    if (sound.ctx) sound.play(notes, sound.ctx.currentTime, false)
    if (i !== count) {
      resetStars()
      if (i !== 0) {
        echo.textContent = 'Start with the star on the left.'
        return
      }
    }
    echo.textContent = hint
    stars[i].classList.add('lit')
    count++
    if (count === stars.length) answer(brother)
  }

  // The back of the photograph is a still from Disk 06. A second CPU
  // shares the printer, leaving the original disk and the desk untouched.
  async function printStars() {
    const film = catalog.find((item) => item.id === 'turn')
    const bytes = await diskBytes(film)
    const sky = chart.querySelector('canvas').getContext('2d', { alpha: false })
    print.clear()
    new M68k(bytes, print.trap.bind(print)).frame(69 * film.fps)
    print.paint(sky, image)
    const score = readScore(bytes, 28 * film.fps)
    const phrase = (s) => score.slice(s * 4, (s + 4) * 4).filter((notes) => notes[3])
    const brother = phrase(24)
    stars = phrase(0).map((notes, i) => {
      const star = document.createElement('button')
      const label = ['D4', 'A3', 'E4', 'A4'][i]
      star.setAttribute('aria-label', 'Play star ' + (i + 1) + ' · ' + label)
      // turn.s / constellation. The print crops 56 pixels at each side.
      star.style.left = ((200 + (i - 1.5) * 84) / 400) * 100 + '%'
      star.style.top = ((171 + (54 - notes[3]) * 8) / 281) * 100 + '%'
      star.onclick = () => playStar(i, notes, brother)
      return star
    })
    chart.append(...stars)
  }
  postmark.onclick = async () => {
    sound.unlock()
    const current = visit
    if (!stars.length) {
      postmark.disabled = true
      error.hidden = true
      try {
        await printStars()
      } catch {
        if (visit === current) error.hidden = false
        return
      } finally {
        postmark.disabled = false
      }
    }
    if (!dialog.open || current !== visit) return
    turnPage(true)
    stars[0].focus({ preventScroll: true })
  }
  dialog.querySelector('#letterBack').onclick = () => {
    turnPage(false)
    postmark.focus({ preventScroll: true })
  }
  dialog.addEventListener('close', () => {
    visit++
    turnPage(false)
  })
  return play
}

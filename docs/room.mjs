// Local coordinates use the original 1672 × 941 studio drawing.
export function createRoom({
  desk,
  sound,
  shortMotion,
  insert,
  toggle,
  idle,
  monitor,
  loaded,
  playing,
}) {
  const get = (id) => document.getElementById(id)
  const tip = get('roomTip'),
    journal = get('journal')
  const sky = get('sky'),
    cosmos = sky.getContext('2d')
  let weather = 0,
    star = false,
    dim = false,
    view = 0,
    page = 0,
    tipTimer
  const panels = {}
  for (const [id, origin, width] of [
    ['west', 0, 556],
    ['east', 1106, 566],
    ['middle', 0, 1672],
  ]) {
    const host = get(id),
      layer = document.createElement('canvas')
    layer.width = Math.ceil(width / 2)
    layer.height = 471
    host.append(layer)
    const c = layer.getContext('2d')
    c.scale(0.5, 0.5)
    c.translate(-origin, 0)
    panels[id] = { host, origin, width, c }
  }
  const left = panels.west.c,
    right = panels.east.c,
    center = panels.middle.c
  const rnd = (n) => {
    const x = Math.sin(n * 41 + 13) * 43758
    return x - Math.floor(x)
  }
  const clock = () => performance.now() / 1000
  const effects = []
  function emit(type, x, y, count) {
    for (let i = 0; i < count; i++)
      effects.push({ type, x, y, start: clock() + i * 0.055, seed: Math.random() })
  }
  const note = (...args) => sound.note(...args)
  function click() {
    note(183, 0.09, 0.085, 0.002, 'square')
    note(93, 0.13, 0.1, 0.003, 'triangle', 0.046)
  }
  // Filtered noise for rain and the low whir of the computer fan.
  let noise, fan
  function ambience() {
    const ctx = sound.ctx
    if (!ctx) return
    if (!noise) {
      const source = ctx.createBufferSource()
      source.buffer = ctx.createBuffer(1, ctx.sampleRate * 4, ctx.sampleRate)
      const data = source.buffer.getChannelData(0)
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1
      function channel(freq) {
        const filter = ctx.createBiquadFilter(),
          amp = ctx.createGain()
        filter.frequency.value = freq
        amp.gain.value = 0
        source.connect(filter).connect(amp).connect(sound.master)
        return amp.gain
      }
      fan = channel(210)
      noise = channel(2200)
      source.loop = true
      source.start()
    }
    fan.setTargetAtTime(document.hidden ? 0 : 0.085, ctx.currentTime, 0.3)
    noise.setTargetAtTime(!document.hidden && weather === 1 ? 0.135 : 0, ctx.currentTime, 0.35)
  }
  function look(n) {
    view = Math.max(-1, Math.min(1, n))
    desk.dataset.view = view
    tip.hidden = true
  }
  matchMedia('not all and (min-aspect-ratio: 6/5)').addEventListener('change', () => look(0))
  get('slot').addEventListener('focus', () => look(0))
  get('pan').firstElementChild.onclick = () => look(view - 1)
  get('pan').lastElementChild.onclick = () => look(view + 1)
  function hint(el, text) {
    if (desk.classList.contains('drag')) return
    clearTimeout(tipTimer)
    tip.hidden = false
    tip.textContent = text
    const b = el.getBoundingClientRect(),
      margin = tip.offsetWidth / 2 + 6
    tip.style.left = Math.min(innerWidth - margin, Math.max(margin, b.left + b.width / 2)) + 'px'
    tip.style.top = Math.max(60, b.top - 6) + 'px'
    tipTimer = setTimeout(() => (tip.hidden = true), 1800)
  }
  function object(id, x, y, w, h, label, action) {
    const { host, origin, width } = panels[x >= 1106 ? 'east' : x + w <= 556 ? 'west' : 'middle']
    const el = document.createElement('button')
    el.id = id
    el.className = 'object'
    el.setAttribute('aria-label', label)
    Object.assign(el.style, {
      left: ((x - origin) / width) * 100 + '%',
      top: y / 9.41 + '%',
      width: (w / width) * 100 + '%',
      height: h / 9.41 + '%',
    })
    host.append(el)
    el.onpointerenter = (e) => {
      if (e.pointerType === 'mouse') hint(el, label)
    }
    el.onfocus = () => {
      if (!el.matches(':focus-visible')) return
      if (matchMedia('not all and (min-aspect-ratio: 6/5)').matches)
        look(host === get('west') ? -1 : host === get('east') ? 1 : 0)
      hint(el, label)
    }
    el.onblur = el.onpointerleave = () => (tip.hidden = true)
    el.onclick = (e) => {
      tip.hidden = true
      sound.unlock()
      const b = el.getBoundingClientRect()
      const message = action(
        e.detail ? (e.clientX - b.left) / b.width : 0.5,
        e.detail ? (e.clientY - b.top) / b.height : 0.5,
      )
      if (typeof message === 'string') hint(el, message)
      ambience()
      draw(clock())
    }
    return el
  }
  object('lamp', 184, 112, 275, 216, 'Switch lamp', () => {
    click()
    dim = !dim
    desk.classList.toggle('dim', dim)
    get('lamp').setAttribute('aria-pressed', !dim)
  }).setAttribute('aria-pressed', 'true')
  object('window', 110, 330, 420, 157, 'Change weather', () => {
    weather = (weather + 1) % 3
    desk.dataset.weather = weather
    note(440, 0.06, 0.8, 0.02)
    note(660, 0.045, 0.95, 0.02, 'sine', 0.13)
    return ['Sunset', 'Summer rain', 'Moonlight'][weather]
  })
  object('coffee', 118, 600, 167, 174, 'Tap the mug', () => {
    emit('heart', 225, 605, 6)
    for (const hz of [823, 1235, 1970]) note(hz, 0.065, 0.8, 0.002)
  })
  object('plant', 1320, 80, 335, 149, 'Rustle leaves', () => {
    emit('leaf', 1450, 161, 12)
    for (let i = 0; i < 6; i++)
      note(260 + Math.random() * 320, 0.027, 0.15, 0.01, 'triangle', i * 0.033)
  })
  function stars(on) {
    star = on
    sky.hidden = !on
    get('poster').setAttribute('aria-pressed', on)
    if (!on && !loaded()) idle()
  }
  object('poster', 1138, 192, 163, 196, 'Saturn planetarium', () => {
    if (desk.classList.contains('busy')) {
      look(0)
      return 'Eject disk to stargaze'
    }
    stars(!star)
    look(0)
    ;[220, 330, 494, 660].forEach((f, i) => note(f, 0.075, 1.8, 0.05, 'sine', 0.15 * i))
  })
  sky.onclick = () => stars(false)
  sky.setAttribute('aria-label', 'Saturn and orbiting moons. Click to return to the disk prompt.')
  sky.style.cursor = 'pointer'
  object('badge', 607, 506, 66, 80, 'Play computer chime', () => {
    if (isC64()) {
      emit('rainbow', 711, 503, 22)
      ;[196, 247, 294, 392, 494, 587, 784].forEach((f, i) =>
        note(f, 0.055, 0.32, 0.005, 'square', i * 0.065),
      )
      return
    }
    emit('rainbow', 638, 534, 22)
    ;[262, 330, 392, 523, 659].forEach((f, i) => note(f, 0.085, 1.6, 0.015, 'triangle', i * 0.075))
  })
  object('mouse', 1204, 748, 130, 119, 'Click mouse', () => {
    click()
    if (loaded() || star) look(0)
    emit('click', 1260, 771, 1)
    if (loaded()) toggle()
    else if (star) stars(false)
    else insert()
  })
  const isC64 = () => document.documentElement.dataset.machine === 'c64'
  const pitches = [0, 2, 4, 7, 9]
  function key(col, row) {
    const n = col + 5 * (3 - row)
    const hz = 110 * 2 ** (Math.floor(n / 5) + pitches[n % 5] / 12)
    note(hz, 0.13, 1.35, 0.008, 'triangle')
    note(hz * 2, 0.045, 0.65, 0.01)
    emit('key', 531 + col * 43, (isC64() ? 749 : 729) + row * 24, 1)
  }
  const keyboard = object('keyboard', 510, 712, 601, 101, 'Play the keys', (x, y) =>
    key(Math.min(13, Math.floor(x * 14)), Math.min(3, Math.floor(y * 4))),
  )
  keyboard.onpointermove = (e) => {
    if (e.buttons !== 1) return
    const b = keyboard.getBoundingClientRect(),
      col = Math.floor(((e.clientX - b.left) * 14) / b.width)
    if (col >= 0 && col < 14 && keyboard.last !== col) {
      keyboard.last = col
      key(col, Math.min(3, Math.max(0, Math.floor(((e.clientY - b.top) * 4) / b.height))))
    }
  }
  keyboard.style.touchAction = 'none'
  keyboard.onpointerdown = (e) => keyboard.setPointerCapture(e.pointerId)
  document.addEventListener('keydown', (e) => {
    if (e.target === get('computer')) return
    if (e.repeat || e.altKey || e.metaKey || e.ctrlKey || document.querySelector('dialog[open]')) return
    if (e.key === 'Escape') {
      look(0)
      if (star) stars(false)
    }
    const i = ['a', 's', 'd', 'g', 'h', 'j', 'k', 'l', ';'].indexOf(e.key.toLowerCase())
    if (i >= 0 && !loaded() && !desk.classList.contains('busy')) {
      sound.unlock()
      key(i + 2, 1)
    }
  })
  const pages = [
    [
      'Walden · 1854',
      'Henry David Thoreau',
      '“I went to the woods because I wished to live deliberately, to front only the essential facts of life, and see if I could not learn what it had to teach…”',
    ],
    [
      'Nature · 1836',
      'Ralph Waldo Emerson',
      '“Standing on the bare ground, — my head bathed by the blithe air, and uplifted into infinite space, — all mean egotism vanishes.”',
    ],
    [
      'Studio notes · 01',
      'A machine dreams',
      'A tree can grow out of two instructions. Draw a shorter branch to the left. Draw another to the right. Repeat until the branches are only a pixel long.',
    ],
    [
      'Studio notes · 02',
      'The star lattice',
      'Imagine a civilization gathering light with a swarm of orbiting collectors. What if the collectors exchanged messages as well as energy? From far enough away, would we recognize a thought?',
    ],
    [
      'Studio notes · 03',
      'A fourth direction',
      'A cube casts a flat shadow. A tesseract casts a three-dimensional one. Watch the two cubes in Ascension trade places as the shape rotates through a direction we cannot point to.',
    ],
    [
      'Studio notes · 04',
      'Three notes',
      'A, E, C. At the surface, the first note vibrates 440 times a second. In the dark, the same call comes back at half the frequency. The shape of the tune survives the descent.',
    ],
    [
      'Studio notes · 05',
      'A whale in 192 bytes',
      'Each slice of the whale is two numbers, one for her back and one for her belly. A wave runs along those 96 pairs. It barely moves her head, but by the time it reaches her tail the whole fluke is swimming.',
    ],
  ]
  function read(n) {
    page = (n + pages.length) % pages.length
    ;[get('pageNo').textContent, get('chapter').textContent, get('passage').textContent] = pages[page]
    note(140, 0.05, 0.12, 0.006, 'sawtooth')
    if (!journal.open) journal.showModal()
  }
  let resume = false
  function open(n) {
    resume = playing()
    if (resume) toggle()
    read(n)
  }
  journal.onclose = () => {
    if (resume && loaded() && !playing()) toggle()
  }
  get('backPage').onclick = () => read(page - 1)
  get('nextPage').onclick = () => read(page + 1)
  object('books', 290, 542, 232, 129, 'Read by lamplight', (_, y) => open(y > 0.54 ? 1 : 0))
  object('shelf', 1432, 244, 235, 215, 'Open studio notes', (x) =>
    open(2 + Math.min(pages.length - 3, Math.floor(x * (pages.length - 2)))),
  )
  const tau = Math.PI * 2
  function box(c, color, x, y, w, h) {
    c.fillStyle = color
    c.fillRect(Math.round(x / 2) * 2, Math.round(y / 2) * 2, w, h)
  }
  function bloom(c, x, y, r, color) {
    const g = c.createRadialGradient(x, y, 0, x, y, r)
    g.addColorStop(0, color)
    g.addColorStop(1, 'transparent')
    c.fillStyle = g
    c.fillRect(x - r, y - r, r * 2, r * 2)
  }
  function landscape(t) {
    const c = left
    c.save()
    c.beginPath()
    c.moveTo(54, 25)
    for (const [x, y] of [
      [546, 25],
      [546, 484],
      [55, 484],
      [55, 375],
      [13, 358],
      [14, 320],
      [51, 290],
      [120, 207],
      [195, 91],
      [224, 55],
      [274, 56],
      [313, 102],
      [308, 137],
      [377, 158],
      [430, 188],
      [452, 224],
      [433, 260],
      [391, 286],
      [285, 326],
      [202, 330],
      [190, 308],
      [191, 229],
      [207, 191],
      [233, 166],
      [205, 123],
      [65, 310],
      [54, 300],
    ])
      c.lineTo(x, y)
    c.clip('evenodd')
    if (weather) {
      box(c, weather === 2 ? '#111344c9' : '#31355f95', 40, 0, 510, 485)
      if (weather === 2) {
        bloom(c, 300, 404, 89, '#9aaaff70')
        for (let i = -18; i <= 18; i += 2) {
          const w = Math.sqrt(324 - i * i)
          box(c, '#fff2cf', 300 - w, 402 + i, w * 2, 2)
        }
        for (let i = 0; i < 65; i++) {
          const x = 66 + rnd(i) * 465,
            y = 326 + rnd(i + 100) * 74
          box(c, Math.sin(t * 2 + i) > 0.5 ? '#fff0ce' : '#999cdd88', x, y, 2, 2)
        }
      } else {
        for (let i = 0; i < 140; i++) {
          const y = (rnd(i) * 500 + t * (225 + 140 * rnd(i + 1))) % 500
          const x = 60 + ((rnd(i + 37) * 525 - y * 0.15 + 525) % 525)
          box(c, '#bcd8ff73', x, y, 2, 8)
          box(c, '#cfdeff45', x - 2, y + 8, 2, 6)
        }
      }
    }
    for (let i = 0; i < 68; i++) {
      const x = 95 + Math.floor(rnd(i) * 84) * 5,
        y = 445 + Math.floor(rnd(i * 3) * 6) * 6
      if (Math.sin(i * 13 + t * 0.85) > 0.23) box(c, '#ffcd79b0', x, y, 3, 4)
    }
    if (!weather) {
      for (let i = 0; i < 5; i++) {
        const x = ((t * 18) % 820) - 130 + i * 18,
          y = 365 + Math.sin(t * 0.7 + i) * 10
        box(c, '#402239', x, y, 4, 2)
        const flap = Math.round(Math.sin(t * 6 + i)) * 2
        box(c, '#402239', x - 4, y + flap, 4, 2)
        box(c, '#402239', x + 4, y + flap, 4, 2)
      }
    }
    if (weather === 1) {
      // Beads run slowly down the near glass while streaks fall beyond it.
      for (let j = 0; j < 34; j++) {
        const y = 330 + ((rnd(345 + j) * 145 + t * (6 + 17 * rnd(400 + j))) % 145)
        const x = 113 + rnd(531 + j) * 389 + Math.sin(y * 0.14) * 1.9
        box(c, '#d8edffa1', x, y, 2, 4)
        box(c, '#b5d3fa3b', x, y - 14, 2, 14)
      }
    }
    c.restore()
    if (dim) {
      c.save()
      c.translate(324, 269)
      c.rotate(-0.36)
      c.scale(1, 0.27)
      c.beginPath()
      c.arc(0, 0, 132, 0, tau)
      c.fillStyle = '#39283c'
      c.fill()
      c.restore()
    } else {
      bloom(c, 312, 290, 235, '#ffaa3844')
      bloom(c, 294, 623, 270, '#ff9a221c')
      for (let i = 0; i < 44; i++) {
        const y = 291 + ((rnd(i) * 340 + t * (5 + rnd(i + 6) * 9)) % 340)
        const x = 120 + rnd(i + 90) * 358 + Math.sin(t * 0.5 + i) * 16
        box(c, Math.sin(t + i) > 0.3 ? '#ffe7a6aa' : '#ffdb8140', x, y, 2, 3)
      }
    }
    for (let j = 0; j < 2; j++) {
      for (let i = 0; i < 76; i++) {
        const h = (i * 2 + t * 36) % 152
        const x = 218 + j * 17 + Math.sin(h * 0.066 - t * 2 + j) * 9 - h * 0.12
        box(c, 'rgba(255,229,196,' + (1 - h / 152) * 0.31 + ')', x, 609 - h, 6, 2)
      }
    }
  }
  function planet(t) {
    const c = cosmos
    c.fillStyle = '#101320'
    c.fillRect(0, 0, 512, 342)
    for (let i = 0; i < 196; i++) {
      const x = (rnd(i) * 512 + t * (2 + (i % 4))) % 512
      box(c, i % 6 ? '#958da8' : '#feefbc', x, rnd(i + 873) * 342, 2, 2)
    }
    c.save()
    c.translate(256, 166)
    c.rotate(-0.39 + 0.09 * Math.sin(t * 0.4))
    const rings = (front) => {
      for (let i = 102; i <= 162; i += 4) {
        if (i > 134 && i < 146) continue
        c.strokeStyle = i % 3 ? '#f6c586' : '#ae7870'
        c.lineWidth = 2
        c.beginPath()
        c.ellipse(0, 0, i, i * 0.24, 0, front ? 0 : Math.PI, front ? Math.PI : tau)
        c.stroke()
      }
    }
    rings(false)
    for (let y = -78; y < 78; y += 2) {
      const w = Math.sqrt(78 * 78 - y * y)
      const color = ['#f5bd83', '#e99964', '#f1ad6d', '#d48063'][Math.floor((y + 78) / 9) % 4]
      box(c, color, -w, y, w * 2, 2)
      box(c, '#542c5266', w * 0.36, y, w * 0.64, 2)
    }
    rings(true)
    for (let i = 0; i < 3; i++) {
      const phase = t * (0.46 + i * 0.24) + i * 2
      box(c, '#fff6d7', Math.cos(phase) * (180 + i * 17), Math.sin(phase) * (64 + 17 * i), 7, 7)
    }
    c.restore()
  }
  function draw(time) {
    const t = shortMotion.matches ? 0 : time
    for (const { c, origin, width } of Object.values(panels)) c.clearRect(origin, 0, width, 942)
    landscape(t)
    if (!shortMotion.matches) {
      const level = star ? 1 : loaded() ? monitor.level / 255 : 0.42
      get('glass').style.setProperty(
        '--glow',
        (0.14 + level * 0.23 + Math.sin(t * 5) * 0.013).toFixed(2),
      )
    }
    if (star) planet(t)
    for (let j = 0; j < 10; j++) {
      const x = 1149 + rnd(j + 1) * 130,
        y = 223 + rnd(23 + j) * 132
      const s = Math.sin(t * 2 + j * 4) > 0.86 ? 4 : 1
      box(right, '#ffeeaa', x - s, y, s * 2, 2)
      box(right, '#ffeeaa', x, y - s, 2, s * 2)
    }
    if (playing() && monitor.notes[3]) {
      const col = (monitor.notes[3] - 36) % 14
      const y = isC64() ? 764 : 744
      box(center, '#ffce6c80', 515 + 43 * col, y, 38, 17)
      bloom(center, 534 + 43 * col, y + 8, 54, '#ffe09761')
    }
    for (let j = effects.length - 1; j >= 0; j--) {
      const { type, x, y, start, seed } = effects[j]
      const duration = { key: 0.32, click: 0.17, leaf: 2.6 }[type] || 1.45
      const f = (time - start) / duration
      if (f >= 1) {
        effects.splice(j, 1)
        continue
      }
      if (f < 0) continue
      const c = x < 556 ? left : x > 1106 ? right : center
      const u = shortMotion.matches ? 0 : f
      const dx = (seed - 0.5) * u * 160
      c.globalAlpha = 1 - f * f
      if (type === 'heart') {
        const xx = x + dx,
          yy = y - u * 166
        ;['0110110', '1111111', '1111111', '0111110', '0011100', '0001000'].forEach((r, i) => {
          for (let k = 0; k < 7; k++) if (r[k] === '1') box(c, '#ff9775', xx + k * 3, yy + i * 3, 4, 4)
        })
      } else if (type === 'leaf') {
        const xx = x + dx * 2 + 32 * Math.sin(u * 8),
          yy = y + u * 396
        box(c, '#92974a', xx, yy, 12, 6)
        box(c, '#c5c363', xx + Math.cos(u * 9) * 6, yy - 4, 8, 4)
      } else if (type === 'key') {
        box(c, '#ffb759aa', x - 18, y - 10, 38, 20)
        box(c, '#fff4c7', x - 16, y - 10, 33, 3)
      } else if (type === 'click') {
        box(c, '#ffca7eaa', 1228, 759, 64, 16)
      } else {
        box(
          c,
          ['#ff6854', '#fdae53', '#ffe38c', '#78d999', '#a194ee'][Math.floor(seed * 5)],
          x + dx * 2,
          y - u * 105,
          8,
          8,
        )
      }
      c.globalAlpha = 1
    }
  }
  let last = 0
  function frame(now) {
    if (
      now - last >= 50 &&
      !desk.classList.contains('zoom') &&
      (!shortMotion.matches || effects.length)
    ) {
      draw(now / 1000)
      last = now
    }
    requestAnimationFrame(frame)
  }
  shortMotion.addEventListener('change', () => draw(clock()))
  draw(clock())
  requestAnimationFrame(frame)
  return {
    starMode: () => star,
    visibility: ambience,
    async reset() {
      const panned = view !== 0 && matchMedia('not all and (min-aspect-ratio: 6/5)').matches
      look(0)
      stars(false)
      ambience()
      if (panned && !shortMotion.matches) {
        get('scene').getBoundingClientRect()
        await Promise.allSettled(
          get('scene')
            .getAnimations()
            .map((a) => a.finished),
        )
      }
    },
  }
}

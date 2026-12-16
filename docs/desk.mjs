import { createRoom } from './room.mjs'
import { catalog } from './catalog.mjs'
import { Axiom, offerWallpaper } from './axiom.mjs'
import { PalC64 } from './pal.mjs'
import { M68k, readScore } from './cpu.mjs'
import { Monitor, label } from './pixels.mjs'
import { Sound } from './audio.mjs'

const $ = (id) => document.getElementById(id)
const slot = $('slot'),
  desk = $('desk'),
  crt = $('crt')
const transport = $('transport'),
  seek = $('seek'),
  info = $('about')
const dialogOpen = () => document.querySelector('dialog[open]')
const computer = $('computer')
const platform = navigator.userAgentData?.platform || navigator.platform || navigator.userAgent
// Some WebKit hosts report their own desktop platform even in a mobile view.
const appleMobile = /\b(iPhone|iPad|iPod)\b/i.test(navigator.userAgent)
const automatic = appleMobile || /Mac|iPhone|iPad|iPod|iOS/i.test(platform) ? 'mac' : 'c64'
const machineNames = { mac: 'Macintosh', c64: 'Commodore 64' }
computer.options[0].textContent = 'Automatic (' + machineNames[automatic] + ')'
try {
  const saved = localStorage.getItem('4kb.computer')
  if (saved === 'mac' || saved === 'c64') computer.value = saved
} catch {
  // The offline file and private sessions may have no persistent storage.
}
function configureDesk() {
  const id = computer.value === 'auto' ? automatic : computer.value
  document.documentElement.dataset.machine = id
  desk.setAttribute('aria-label', machineNames[id] + ' desk')
  $('machine').title = 'Switch computer · ' + machineNames[id]
  $('machine').firstElementChild.textContent = id === 'mac' ? 'Mac' : 'C64'
}
configureDesk()
const ctx = crt.getContext('2d', { alpha: false })
const img = ctx.createImageData(crt.width, crt.height)
const monitor = new Monitor(),
  sound = new Sound()
const query = new URLSearchParams(location.search)
let film, disk, duration, ready, score
const diskFilename = (item) => item.id + '.' + (item.extension ?? 'bin')
const diskURL = (item) => item.embedded ?? 'disks/' + diskFilename(item)
const diskCache = new Map()
async function diskBytes(item) {
  if (diskCache.has(item)) return diskCache.get(item)
  const response = await fetch(diskURL(item))
  if (!response.ok) throw Error('Disk read failed')
  const bytes = new Uint8Array(await response.arrayBuffer())
  diskCache.set(item, bytes)
  return bytes
}
const disks = catalog.map((item, i) => {
  const pocket = document.createElement('div')
  pocket.className = 'pocket'
  const button = document.createElement('button')
  button.id = i === 0 ? 'disk' : item.id
  button.className = 'floppy'
  button.draggable = false
  button.setAttribute('aria-label', 'Insert ' + item.title + ' disk')
  button.title =
    item.title +
    ' · ' +
    Math.floor(item.ticks / item.fps / 60) +
    ':' +
    String(Math.floor((item.ticks / item.fps) % 60)).padStart(2, '0')
  const name = document.createElement('canvas'),
    issue = document.createElement('canvas')
  name.className = 'name'
  issue.className = 'issue'
  label(name, (item.label ?? item.title).toUpperCase(), 1, '#202338')
  label(issue, 'DISK ' + String(i + 1).padStart(2, '0'), 1, '#423143')
  button.append(name, issue)
  pocket.append(button)
  $('disks').append(pocket)
  return button
})
function selectFilm(item) {
  film = item
  disk = disks[catalog.indexOf(item)]
  duration = film.ticks / film.fps
  seek.max = film.ticks - 1
  cpu = undefined
  $('details').textContent = 'Reading disk…'
  document.title = '4KB — ' + film.title
  $('number').textContent = 'DISK ' + String(catalog.indexOf(item) + 1).padStart(2, '0')
  $('title').textContent = film.title
  $('description').textContent = film.description
  $('download').href = diskURL(film)
  $('download').download = diskFilename(film)
  $('download').textContent = film.machine === 'c64' ? 'C64 program (.prg) ↓' : 'Download disk ↓'
  $('playerDownload').hidden = film.machine !== 'wasm'
  $('playerDownload').href = film.player ?? 'disks/' + film.id + '.html'
  $('playerDownload').download = film.id + '.html'
  $('c64Boot').hidden = film.machine !== 'c64'
  $('companyExtras').hidden = film.id !== 'company'
  $('songDownload').hidden = film.machine !== 'c64'
  $('songDownload').href = film.song ?? 'disks/' + film.id + '.sid'
  $('songDownload').download = film.id + '.sid'
  $('imageDownload').download = film.id + '.d64'
  $('imageDownload').hidden = film.machine !== 'c64'
  $('imageDownload').href = film.image ?? 'disks/' + film.id + '.d64'
  $('others').replaceChildren()
  for (const other of catalog) {
    if (other === film) continue
    const link = document.createElement('a')
    link.href = '?disk=' + other.id
    link.textContent = 'Play ' + other.title + ' →'
    link.onclick = (e) => {
      e.preventDefault()
      resumeAfterDialog = false
      info.close()
      insert(other)
    }
    $('others').append(link)
  }
  slot.setAttribute('aria-label', 'Insert ' + film.title + ' disk')
  ready = readDisk().catch(() => {
    if (film === item) $('details').textContent = 'Disk offline. Insert to retry.'
  })
}
const shortMotion = matchMedia('(prefers-reduced-motion:reduce)')
let cpu,
  playing = false,
  loaded = false,
  drag = null,
  position = 0,
  lastTick = -1
let start,
  animation,
  resumeAfterDialog = false,
  reading = false,
  seeking = false,
  revision = 0
const timeString = (s) => Math.floor(s / 60) + ':' + String(Math.floor(s % 60)).padStart(2, '0')
function keyLabel(el, str) {
  if (el.getAttribute('aria-label') !== str) el.setAttribute('aria-label', str)
}
// Keep the slider frame-accurate without rewriting the same live output
// and accessible time 30 to 50 times a second.
function showTime(seconds) {
  const text = timeString(seconds)
  if (seek.getAttribute('aria-valuetext') === text) return
  $('time').textContent = text
  seek.setAttribute('aria-valuetext', text)
}
const paint = () => monitor.paint(ctx, img)
label($('logo'), '4KB', 2)
label($('instruction'), matchMedia('(pointer:coarse)').matches ? 'TAP TO PLAY' : 'DRAG TO SLOT', 1)
selectFilm(catalog.find((item) => item.id === query.get('disk')) ?? catalog[0])
if (query.has('disk')) disk.classList.add('selected')
function idle(blink = false) {
  if (crt.width !== 512) {
    crt.width = 512
    crt.height = 342
  }
  monitor.idle(blink, undefined, document.documentElement.dataset.machine === 'c64')
  paint()
  keyLabel(crt, 'Insert disk')
}
idle()
const room = createRoom({
  desk,
  sound,
  shortMotion,
  insert,
  toggle,
  openDialog,
  diskBytes,
  monitor,
  idle,
  loaded: () => loaded,
  playing: () => playing,
})
computer.onchange = () => {
  configureDesk()
  try {
    if (computer.value === 'auto') localStorage.removeItem('4kb.computer')
    else localStorage.setItem('4kb.computer', computer.value)
  } catch {
    // The selection still applies for the current session.
  }
  if (!loaded) idle()
  if (desk.classList.contains('zoom')) zoom()
}
setInterval(() => {
  if (loaded || room.starMode() || shortMotion.matches) return
  idle(true)
  setTimeout(() => {
    if (!loaded && !room.starMode()) idle()
  }, 145)
}, 3400)
async function readDisk() {
  const requested = film
  const bytes = await diskBytes(requested)
  if (film !== requested) return
  const native = requested.machine === 'c64'
  const wasm = requested.machine === 'wasm'
  let program, platform, format
  if (wasm) {
    program = new Axiom(bytes, requested)
    platform = 'WebAssembly SIMD'
    format = 'Stereo · ' + requested.fps + ' fps'
  } else if (native) {
    program = await PalC64.create(bytes, requested)
    platform = 'MOS 6510 · PAL · SID'
    format = '320 × 200'
  } else {
    program = new M68k(bytes, monitor.trap.bind(monitor))
    platform = '68000 assembly'
    format = '512 × 342'
  }
  if (film !== requested) return
  cpu = program
  score = program instanceof M68k ? readScore(bytes, requested.ticks) : null
  $('details').textContent = [platform, bytes.length + ' bytes', timeString(duration), format].join(
    ' · ',
  )
}
function showFrame() {
  const tick = Math.min(film.ticks - 1, Math.floor(position * film.fps + 1e-7))
  if (lastTick !== tick) {
    monitor.clear()
    if (cpu instanceof Axiom) {
      cpu.show(tick, playing, monitor)
    } else if (cpu instanceof PalC64) {
      if (crt.width !== 320) {
        crt.width = 320
        crt.height = 200
      }
      cpu.show(tick, ctx, playing ? sound : null, monitor)
    } else {
      cpu.frame(tick)
      paint()
    }
    keyLabel(crt, monitor.caption || film.title)
    lastTick = tick
    seek.value = tick
    showTime(position)
  }
  if (playing && score) sound.schedule(score, position, film.fps)
}
function update() {
  if (!playing || seeking) return
  const origin = sound.sidOrigin ?? sound.scoreOrigin
  const elapsed =
    origin !== undefined && sound.ctx?.state === 'running'
      ? Math.max(position, sound.ctx.currentTime - origin)
      : (performance.now() - start) / 1000
  position = Math.min(duration, elapsed)
  if (position >= duration) {
    pause()
    showFrame()
    showTime(duration)
    keyLabel($('pause'), 'Replay')
    return
  }
  showFrame()
  animation = requestAnimationFrame(update)
}
function pause(still = true) {
  if (cpu instanceof PalC64) cpu.audioFrom = null
  playing = false
  cancelAnimationFrame(animation)
  sound.stop()
  if (cpu instanceof Axiom && still) {
    cpu.invalidate()
    lastTick = -1
    showFrame()
  }
  transport.classList.add('paused')
  keyLabel($('pause'), 'Play')
}
function anchorClock() {
  start = performance.now() - position * 1000
  if (cpu instanceof Axiom) {
    cpu.invalidate()
    lastTick = -1
    // Start at the requested offset, before update() samples the clock.
    if (playing) sound.playTrack(cpu.track, position)
  }
}
function play() {
  if (playing || !loaded || reading) return
  if (dialogOpen()) {
    resumeAfterDialog = true
    return
  }
  sound.unlock()
  if (position >= duration) position = 0
  playing = true
  if (cpu instanceof PalC64) lastTick = -1
  transport.classList.remove('paused')
  keyLabel($('pause'), 'Pause')
  anchorClock()
  update()
}
function toggle() {
  if (playing) pause()
  else play()
}
function zoom() {
  if (!loaded) return
  const big = desk.classList.toggle('zoom')
  $('zoom').title = big ? 'Return to desk (Z)' : 'Enlarge screen (Z)'
  keyLabel($('zoom'), big ? 'Return to desk' : 'Enlarge screen')
}
function eject() {
  if (!loaded || reading) return
  pause(false)
  if (cpu instanceof Axiom) cpu.close()
  if (desk.classList.contains('zoom')) zoom()
  sound.click()
  loaded = false
  revision++
  seeking = false
  $('status').textContent = ''
  lastTick = -1
  position = 0
  transport.hidden = true
  desk.classList.remove('busy')
  disk.hidden = false
  slot.disabled = false
  disk.disabled = false
  disk.focus({ preventScroll: true })
  idle()
}
function midpoint(el) {
  const b = el.getBoundingClientRect()
  return { x: b.left + b.width / 2, y: b.top + b.height / 2, width: b.width, height: b.height }
}
const offset = (x, y) => 'translate(' + x + 'px,' + y + 'px)'
async function insert(item = film) {
  if (reading || (desk.classList.contains('busy') && !loaded)) return
  if (loaded) eject()
  if (item !== film) selectFilm(item)
  for (const d of disks) d.classList.remove('selected')
  if (location.protocol === 'https:' || location.protocol === 'http:') {
    const url = new URL(location.href)
    url.searchParams.set('disk', film.id)
    history.replaceState(null, '', url)
  }
  sound.unlock()
  desk.classList.add('busy')
  disk.disabled = slot.disabled = true
  $('status').textContent = ''
  try {
    await room.reset()
    await ready
    if (!cpu) await readDisk()
    const target = midpoint(slot),
      origin = midpoint(disk.parentElement)
    const ratio = (target.width * 0.87) / origin.width
    const align = (t) => offset(target.x - origin.x, target.y - origin.y + t * origin.width * ratio)
    // The leading edge meets the drive, then the shutter slides behind it.
    const tilt = ' scale(' + ratio + ',' + ratio * 0.36 + ')'
    const slide = disk.animate(
      [
        { transform: getComputedStyle(disk).transform },
        { transform: align(0.18) + tilt, clipPath: 'inset(0)', offset: 0.56 },
        { transform: align(0.18) + tilt, clipPath: 'inset(0)', offset: 0.69 },
        { transform: align(-0.18) + tilt, clipPath: 'inset(100% 0 0 0)' },
      ],
      { duration: shortMotion.matches ? 1 : 720, easing: 'ease-in-out', fill: 'forwards' },
    )
    await slide.finished
    disk.hidden = true
    slide.cancel()
    disk.style.transform = ''
    sound.click()
    loaded = reading = true
    monitor.idle(false, 'READING...', document.documentElement.dataset.machine === 'c64')
    paint()
    const delay = new Promise((done) => setTimeout(done, 620))
    if (cpu instanceof PalC64) cpu.warm()
    if (cpu instanceof Axiom) {
      await cpu.warm(ctx, sound.ctx, (error) => {
        console.error(error)
        eject()
        $('status').textContent = 'Playback interrupted. Tap the disk to retry.'
      })
    }
    await delay
    reading = false
    transport.hidden = false
    // Keep the desk visible through insertion. Enlarge the film if the
    // in-cabinet raster would make its smallest captions hard to read.
    if (!desk.classList.contains('zoom') && $('glass').clientWidth < 320) zoom()
    if (!dialogOpen()) $('pause').focus({ preventScroll: true })
    play()
  } catch (error) {
    console.error(error)
    if (cpu instanceof Axiom) cpu.close()
    desk.classList.remove('busy')
    disk.disabled = slot.disabled = disk.hidden = false
    loaded = reading = false
    transport.hidden = true
    idle()
    disk.style.transform = ''
    $('status').textContent =
      cpu instanceof Axiom && !globalThis.WebAssembly?.validate(cpu.disk)
        ? 'AXIOM needs a browser with WebAssembly SIMD.'
        : 'Disk read error. Tap disk to retry.'
  }
}

disks.forEach((disk, i) => {
  disk.onpointerdown = (e) => {
    if (e.button !== 0 || drag || reading || (desk.classList.contains('busy') && !loaded)) return
    sound.unlock()
    disk.setPointerCapture(e.pointerId)
    drag = { x: e.clientX, y: e.clientY, id: e.pointerId, moved: false }
  }
  disk.onpointermove = (e) => {
    if (drag?.id !== e.pointerId) return
    const dx = e.clientX - drag.x,
      dy = e.clientY - drag.y
    if (!drag.moved && Math.hypot(dx, dy) < 6) return
    drag.moved = true
    desk.classList.add('drag')
    disk.style.transform = offset(dx, dy)
    const b = midpoint(disk),
      t = midpoint(slot)
    const near =
      Math.abs(t.x - b.x) < t.width * 0.77 &&
      Math.abs(t.y - b.y) < Math.max(t.height, b.height * 0.52)
    desk.classList.toggle('over', near)
  }
  function drop(e) {
    if (drag?.id !== e.pointerId) return
    const valid = e.type === 'pointerup' && (!drag.moved || desk.classList.contains('over'))
    drag = null
    desk.classList.remove('drag', 'over')
    if (valid) insert(catalog[i])
    else disk.style.transform = ''
  }
  disk.onpointerup = disk.onpointercancel = disk.onlostpointercapture = drop
  disk.onclick = (e) => {
    if (!e.detail) insert(catalog[i])
  }
})
slot.onclick = () => insert()
$('eject').onclick = eject
$('zoom').onclick = zoom
crt.onclick = zoom
$('pause').onclick = toggle
seek.oninput = async () => {
  if (!playing) keyLabel($('pause'), 'Play')
  position = seek.valueAsNumber / film.fps
  sound.stop()
  if (cpu instanceof PalC64) {
    cpu.audioFrom = null
    lastTick = -1
    cancelAnimationFrame(animation)
    seeking = true
    const token = ++revision
    showTime(position)
    const current = () => token === revision
    await cpu.seek(seek.valueAsNumber, current, (t) => {
      $('status').textContent = 'Fast-forwarding C64 · ' + timeString(t / film.fps)
    })
    if (!current()) return
    $('status').textContent = ''
    seeking = false
  }
  anchorClock()
  showFrame()
  if (playing && cpu instanceof PalC64) animation = requestAnimationFrame(update)
}
$('audio').onclick = () => {
  const muted = sound.toggle()
  $('audio').classList.toggle('silent', muted)
  keyLabel($('audio'), muted ? 'Enable sound' : 'Mute sound')
  $('audio').title = (muted ? 'Enable sound' : 'Mute sound') + ' (M)'
}
$('full').hidden = !document.fullscreenEnabled
$('full').onclick = async () => {
  try {
    if (document.fullscreenElement) await document.exitFullscreen()
    else await document.documentElement.requestFullscreen()
  } catch {
    if (loaded) zoom()
  }
}
document.onfullscreenchange = () => {
  const label = document.fullscreenElement ? 'Exit fullscreen' : 'Fullscreen'
  keyLabel($('full'), label)
  $('full').title = label + ' (F)'
}
function openDialog(dialog) {
  if (playing) {
    resumeAfterDialog = true
    pause()
  }
  dialog.showModal()
  dialog.scrollTop = 0
}
$('info').onclick = () => {
  openDialog(info)
  if (film.machine === 'wasm') {
    const item = film
    const seconds = loaded && !reading && lastTick >= 0 ? lastTick / item.fps : 88.5
    offerWallpaper(info, () => diskBytes(item), seconds, timeString(seconds))
  }
}
for (const dialog of document.querySelectorAll('dialog')) {
  dialog.addEventListener('close', () => {
    if (!dialogOpen() && resumeAfterDialog) {
      resumeAfterDialog = false
      play()
    }
  })
  dialog.onclick = (e) => {
    if (e.target !== dialog) return
    const b = dialog.getBoundingClientRect()
    if (e.clientX < b.left || e.clientX > b.right || e.clientY < b.top || e.clientY > b.bottom)
      dialog.close()
  }
}
document.onkeydown = (e) => {
  if (e.target === computer) return
  if (dialogOpen() || e.repeat || e.ctrlKey || e.metaKey || e.altKey) return
  if (e.code === 'Space') {
    if (e.target.matches('button:focus-visible') && e.target !== $('pause')) return
    e.preventDefault()
    if (loaded) toggle()
    else insert()
  }
  if (e.code === 'KeyE') eject()
  if (e.code === 'KeyZ' || (e.key === 'Escape' && desk.classList.contains('zoom'))) zoom()
  if (e.code === 'KeyM') $('audio').click()
  if (e.code === 'KeyF' && !$('full').hidden) $('full').click()
}
document.onvisibilitychange = () => {
  if (document.hidden && playing) pause()
  room.visibility()
}

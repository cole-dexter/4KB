import { createRoom } from './room.mjs'
import { catalog } from './catalog.mjs'
import { M68k } from './cpu.mjs'
import { Monitor, label } from './pixels.mjs'
import { Sound } from './audio.mjs'

const $ = (id) => document.getElementById(id)
const disk = $('disk'),
  slot = $('slot'),
  desk = $('desk'),
  crt = $('crt')
const transport = $('transport'),
  seek = $('seek'),
  info = document.querySelector('dialog')
const ctx = crt.getContext('2d', { alpha: false })
const img = ctx.createImageData(crt.width, crt.height)
const monitor = new Monitor(),
  sound = new Sound()
const query = new URLSearchParams(location.search)
const film = catalog.find((item) => item.id === query.get('disk')) ?? catalog[0]
const diskFile = film.embedded ?? 'disks/' + film.id + '.bin'
const number = String(catalog.indexOf(film) + 1).padStart(2, '0')
document.title = '4KB Demos — ' + film.title
$('number').textContent = 'DISK ' + number
$('title').textContent = film.title
$('description').textContent = film.description
$('download').href = diskFile
$('download').download = film.id + '.bin'
for (const other of catalog) {
  if (other === film) continue
  const link = document.createElement('a')
  link.href = '?disk=' + other.id
  link.textContent = 'Load ' + other.title + ' →'
  $('others').append(link)
}
const duration = film.ticks / film.fps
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
  reading = false
const timeString = (s) => Math.floor(s / 60) + ':' + String(Math.floor(s % 60)).padStart(2, '0')
const keyLabel = (el, str) => el.setAttribute('aria-label', str)
const paint = () => monitor.paint(ctx, img)
label($('logo'), '4KB DEMOS', 2)
label($('name'), film.title.toUpperCase(), 1, '#292039')
keyLabel(disk, 'Insert ' + film.title + ' disk')
label($('issue'), 'DISK ' + number, 0, '#6e3d37')
label($('instruction'), matchMedia('(pointer:coarse)').matches ? 'TAP TO PLAY' : 'DRAG TO SLOT', 1)
seek.max = film.ticks - 1
function idle(blink = false) {
  monitor.idle(blink)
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
  monitor,
  idle,
  loaded: () => loaded,
  playing: () => playing,
})
setInterval(() => {
  if (loaded || room.starMode() || shortMotion.matches) return
  idle(true)
  setTimeout(() => {
    if (!loaded && !room.starMode()) idle()
  }, 145)
}, 3400)
async function readDisk() {
  const response = await fetch(diskFile)
  if (!response.ok) throw Error('Disk read failed')
  const bytes = new Uint8Array(await response.arrayBuffer())
  cpu = new M68k(bytes, monitor.trap.bind(monitor))
  $('details').textContent =
    '68000 assembly · ' + bytes.length + ' bytes · ' + timeString(duration) + ' · 512 × 342'
}
const ready = readDisk().catch(() => {
  $('details').textContent = 'Disk offline. Insert to retry.'
})

function showFrame() {
  const tick = Math.min(film.ticks - 1, Math.floor(position * film.fps))
  if (lastTick !== tick) {
    monitor.clear()
    cpu.frame(tick)
    paint()
    keyLabel(crt, monitor.caption || film.title)
    lastTick = tick
    seek.value = tick
    $('time').textContent = timeString(position)
    seek.setAttribute('aria-valuetext', timeString(position))
  }
  if (playing && monitor.notes.length) sound.play(monitor.notes, tick)
}
function update() {
  if (!playing) return
  position = Math.min(duration, (performance.now() - start) / 1000)
  if (position >= duration) {
    pause()
    showFrame()
    $('time').textContent = timeString(duration)
    seek.setAttribute('aria-valuetext', timeString(duration))
    keyLabel($('pause'), 'Replay')
    return
  }
  showFrame()
  animation = requestAnimationFrame(update)
}
function pause() {
  playing = false
  cancelAnimationFrame(animation)
  sound.stop()
  transport.classList.add('paused')
  keyLabel($('pause'), 'Play')
}
function play() {
  if (playing || !loaded || reading) return
  if (info.open) {
    resumeAfterDialog = true
    return
  }
  sound.unlock()
  if (position >= duration) position = 0
  playing = true
  transport.classList.remove('paused')
  keyLabel($('pause'), 'Pause')
  start = performance.now() - position * 1000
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
  pause()
  if (desk.classList.contains('zoom')) zoom()
  sound.click()
  loaded = false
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
async function insert() {
  if (desk.classList.contains('busy')) return
  sound.unlock()
  desk.classList.add('busy')
  disk.disabled = slot.disabled = true
  $('status').textContent = ''
  try {
    await room.reset()
    await ready
    if (!cpu) await readDisk()
    const target = midpoint(slot),
      origin = midpoint($('dock'))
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
    monitor.idle(false, 'READING...')
    paint()
    await new Promise((done) => setTimeout(done, 620))
    reading = false
    transport.hidden = false
    // Keep the desk visible through insertion. Enlarge the film if the
    // in-cabinet raster would make its smallest captions hard to read.
    if (!desk.classList.contains('zoom') && $('glass').clientWidth < 320) zoom()
    if (!info.open) $('pause').focus({ preventScroll: true })
    play()
  } catch (error) {
    console.error(error)
    desk.classList.remove('busy')
    disk.disabled = slot.disabled = disk.hidden = false
    loaded = reading = false
    transport.hidden = true
    idle()
    disk.style.transform = ''
    $('status').textContent = 'Disk read error. Tap disk to retry.'
  }
}

disk.onpointerdown = (e) => {
  if (e.button !== 0 || drag || loaded) return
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
    Math.abs(t.x - b.x) < t.width * 0.77 && Math.abs(t.y - b.y) < Math.max(t.height, b.height * 0.52)
  desk.classList.toggle('over', near)
}
function drop(e) {
  if (drag?.id !== e.pointerId) return
  const valid = e.type === 'pointerup' && (!drag.moved || desk.classList.contains('over'))
  drag = null
  desk.classList.remove('drag', 'over')
  if (valid) insert()
  else disk.style.transform = ''
}
disk.onpointerup = disk.onpointercancel = disk.onlostpointercapture = drop
disk.onclick = (e) => {
  if (!e.detail) insert()
}
slot.onclick = insert
$('eject').onclick = eject
$('zoom').onclick = zoom
crt.onclick = zoom
$('pause').onclick = toggle
seek.oninput = () => {
  if (!playing) keyLabel($('pause'), 'Play')
  position = seek.valueAsNumber / film.fps
  start = performance.now() - position * 1000
  sound.stop()
  showFrame()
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
$('info').onclick = () => {
  resumeAfterDialog = playing
  if (playing) pause()
  info.showModal()
}
info.onclose = () => {
  if (resumeAfterDialog) play()
}
info.onclick = (e) => {
  if (e.target !== info) return
  const b = info.getBoundingClientRect()
  if (e.clientX < b.left || e.clientX > b.right || e.clientY < b.top || e.clientY > b.bottom)
    info.close()
}
document.onkeydown = (e) => {
  if (document.querySelector('dialog[open]') || e.repeat || e.ctrlKey || e.metaKey || e.altKey) return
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

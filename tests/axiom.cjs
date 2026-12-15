// Exercise the real worker, audio clock and two offline editions in each browser.
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { chromium, webkit, firefox } = require('playwright')
const engine = { chromium, webkit, firefox }[process.env.ENGINE || 'chromium']
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'
const disk = readFileSync('docs/disks/axiom.wasm')
const demo = new WebAssembly.Instance(new WebAssembly.Module(disk)).exports

function observe() {
  window.tracks = []
  const draw = CanvasRenderingContext2D.prototype.putImageData
  CanvasRenderingContext2D.prototype.putImageData = function (...args) {
    const result = draw.apply(this, args)
    if (this.canvas.id === 'crt') window.drawn = Number(document.querySelector('#seek').value)
    return result
  }
  const start = AudioBufferSourceNode.prototype.start
  AudioBufferSourceNode.prototype.start = function (...args) {
    const b = this.buffer
    if (b?.duration === 96 && b.numberOfChannels === 2 && b.sampleRate === 32768) {
      const samples = [0, 1].map((i) => b.getChannelData(i)[1234567])
      window.music = this.context
      window.tracks.push({ samples, offset: args[1] ?? 0 })
    }
    return start.apply(this, args)
  }
}

async function check(browser) {
  const errors = []
  const open = async (offline) => {
    const page = await browser.newPage({
      viewport: offline ? { width: 390, height: 844 } : { width: 1366, height: 768 },
      hasTouch: !!offline,
      isMobile: !!offline && engine !== firefox,
      reducedMotion: 'reduce',
    })
    page.on('pageerror', (e) => errors.push(e.message))
    page.on('response', (r) => {
      if (!r.ok() && r.status() !== 304) errors.push(r.url())
    })
    if (offline) {
      await page.context().setOffline(true)
      await page.evaluate(observe)
      await page.setContent(readFileSync(offline, 'utf8'))
    } else {
      await page.addInitScript(observe)
      await page.goto(site + '?disk=axiom')
    }
    return page
  }

  const page = await open()
  await page.waitForSelector('#axiom.selected')
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.includes('4000'))
  assert.match(await page.innerText('#details'), /WebAssembly SIMD · 4000 bytes · 1:36/)
  assert.equal(await page.innerText('#number'), 'DISK 05')
  assert.equal(await page.getAttribute('#download', 'href'), 'disks/axiom.wasm')
  assert.equal(await page.getAttribute('#playerDownload', 'href'), 'disks/axiom.html')
  await page.keyboard.press('Escape')
  await page.selectOption('#computer', 'mac')
  await page.dragAndDrop('#axiom', '#slot')
  await page.waitForFunction(
    () => window.tracks.length && +document.querySelector('#seek').value > 10,
  )
  await page.click('#pause')
  assert.equal(await page.getAttribute('#seek', 'max'), '2879')
  demo.a()
  const samples = [8, 20].map((mb) => new Float32Array(demo.m.buffer, mb << 20)[1234567])
  assert.deepEqual(await page.evaluate(() => window.tracks[0].samples), samples)

  // Scrub past pending renders, then compare the still with a direct Wasm call.
  const seek = (seconds) =>
    page.locator('#seek').evaluate((slider, seconds) => {
      slider.value = seconds * 30
      slider.dispatchEvent(new Event('input'))
    }, seconds)
  await seek(84)
  await seek(12)
  await seek(42)
  assert.match(await page.getAttribute('#crt', 'aria-label'), /AXIOM.*tunnel/)
  await page.waitForFunction(() => window.drawn === 1260)
  assert.ok(Number(await page.getAttribute('#crt', 'width')) >= 432)
  const width = Number(await page.getAttribute('#crt', 'width'))
  const height = (width * 2) / 3
  demo.v(42, width, height)
  const expected = Array.from(new Uint8Array(demo.m.buffer, 1024 + width * height * 2, 256))
  await page.waitForFunction((row) => {
    const c = document.querySelector('#crt')
    const bytes = c.getContext('2d').getImageData(0, c.height / 2, 64, 1).data
    return bytes.every((v, i) => v === row[i])
  }, expected)
  await page.click('#info')
  await page.click('#wallpaper button')
  const link = page.locator('#wallpaper a')
  assert.equal(await link.getAttribute('download'), 'AXIOM-1260.png')
  const dimensions = await link.evaluate(async (a) => {
    const data = new DataView(await (await fetch(a.href)).arrayBuffer())
    return [data.getUint32(0), data.getUint32(16), data.getUint32(20)]
  })
  assert.deepEqual(dimensions, [0x89504e47, 3840, 2160])
  await page.keyboard.press('Escape')
  await page.selectOption('#computer', 'c64')
  assert.equal(await page.innerText('#time'), '0:42')
  await page.click('#pause')
  await page.waitForFunction(() => window.tracks.at(-1).offset === 42)
  await page.click('#audio')
  await page.click('#audio')
  await seek(95.5)
  await page.waitForSelector('#pause[aria-label="Replay"]')
  assert.equal(await page.innerText('#time'), '1:36')
  await page.click('#pause')
  await page.waitForFunction(() => window.tracks.at(-1).offset === 0)
  await page.click('#rings')
  await page.waitForFunction(() => document.querySelector('#crt').ariaLabel === 'ASCENSION II')
  assert.equal(await page.getAttribute('#crt', 'width'), '512')
  await page.close()

  const phone = await open('build/4kb-demos.html')
  await phone.tap('#axiom')
  await phone.waitForSelector('#desk.zoom')
  await phone.waitForFunction(
    () => window.tracks.length && document.querySelector('#crt').width % 36 === 0,
  )
  assert.deepEqual(await phone.evaluate(() => window.tracks[0].samples), samples)
  await phone.tap('#pause')
  await phone.tap('#info')
  const embedded = await phone.getAttribute('#playerDownload', 'href')
  assert.deepEqual(
    Buffer.from(embedded.split(',')[1], 'base64'),
    readFileSync('docs/disks/axiom.html'),
  )
  await phone.tap('#wallpaper button')
  await phone.tap('#about form button')
  await phone.waitForFunction(() => !document.querySelector('#wallpaper').childElementCount)
  await phone.setViewportSize({ width: 844, height: 390 })
  await phone.tap('#eject')
  await phone.waitForSelector('#axiom:visible')
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'Insert disk')
  await phone.close()

  const mini = await open('docs/disks/axiom.html')
  await mini.waitForFunction(() => document.documentElement.onclick != null)
  const poster = await mini.locator('canvas').evaluate((c) => c.toDataURL())
  const target = await mini.locator('button').boundingBox()
  assert.ok(target.width >= 44 && target.height >= 44)
  await mini.tap('button')
  await mini.waitForFunction(
    (first) => window.tracks.length && document.querySelector('canvas').toDataURL() !== first,
    poster,
  )
  assert.deepEqual(await mini.evaluate(() => window.tracks[0].samples), samples)
  await mini.tap('canvas')
  await mini.waitForFunction(() => window.music.state === 'suspended')
  const still = await mini.locator('canvas').evaluate((c) => c.toDataURL())
  const offset = await mini.evaluate(() => window.music.currentTime)
  await mini.waitForTimeout(150)
  assert.equal(await mini.evaluate(() => window.music.currentTime), offset)
  assert.equal(await mini.locator('canvas').evaluate((c) => c.toDataURL()), still)
  await mini.tap('button')
  await mini.waitForFunction(
    (time) => window.music.state === 'running' && window.music.currentTime > time + 0.15,
    offset,
  )
  assert.equal(await mini.evaluate(() => window.tracks.length), 1)
  assert.notEqual(await mini.locator('canvas').evaluate((c) => c.toDataURL()), still)
  await mini.touchscreen.tap(16, 140)
  await mini.waitForFunction(() => window.music.state === 'suspended')
  await mini.close()
  assert.deepEqual(errors, [])
  console.log(
    engine.name(),
    'AXIOM, audio, paused pixels, wallpaper, replay, swap and offline players passed',
  )
}

;(async () => {
  const browser = await engine.launch({
    executablePath: process.env[engine.name().toUpperCase()],
  })
  try {
    await check(browser)
  } finally {
    await browser.close()
  }
})()

// Disk 06, both computers and the playable reverse of the Walden Pond letter.
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const engine = require('playwright')[process.env.ENGINE || 'chromium']
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'
const disk = readFileSync('docs/disks/turn.bin')

function listen() {
  // Each bell is a fundamental, a harmonic, and a delayed echo.
  const start = OscillatorNode.prototype.start
  window.duet = []
  OscillatorNode.prototype.start = function (time) {
    if (document.querySelector('#letter[open] #postscript:not([hidden])'))
      window.duet.push(Math.round(69 + 12 * Math.log2(this.frequency.value / 440)))
    return start.call(this, time)
  }
}

async function playStars(page, touch) {
  const press = (s) => (touch ? page.tap(s) : page.click(s))
  await press('#postmark:enabled')
  await page.waitForSelector('#chart button')
  const stars = page.locator('#chart button')
  assert.equal(await stars.count(), 4)
  assert.equal(await page.getAttribute('#letter', 'aria-labelledby'), 'psTitle')
  assert.equal(await page.locator('#chart .lit').count(), 0)
  if (touch) {
    for (const key of await stars.all()) await key.tap()
  } else {
    // A missed note can be followed immediately by the correct phrase.
    await stars.nth(2).click()
    assert.match(await page.innerText('#echo'), /left/)
    await page.evaluate(() => {
      window.duet = []
    })
    await stars.first().focus()
    for (let i = 0; i < 4; i++) {
      if (i) await page.keyboard.press('Tab')
      await page.keyboard.press('Enter')
    }
  }
  assert.equal(await page.locator('#chart .lit').count(), 4)
  assert.match(await page.innerText('#echo'), /octave lower/)
  assert.deepEqual(
    await page.evaluate(() => window.duet.filter((_, i) => i % 3 === 0)),
    [62, 57, 64, 69, 50, 45, 52, 57],
  )
}

async function check(browser) {
  const errors = []
  const watch = (page) => {
    page.setDefaultTimeout(12000)
    page.on('pageerror', (e) => errors.push(e.message))
    page.on('response', (r) => {
      if (!r.ok() && r.status() !== 304) errors.push(r.url())
    })
  }
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
  watch(page)
  await page.addInitScript(listen)
  await page.goto(site + '?disk=turn')
  await page.waitForSelector('#turn.selected')
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.includes('4000'))
  assert.equal(await page.innerText('#number'), 'DISK 06')
  assert.equal(await page.innerText('#title'), 'Ascension III · Your Turn')
  assert.match(await page.innerText('#details'), /68000 assembly · 4000 bytes · 1:40/)
  assert.equal(await page.getAttribute('#download', 'download'), 'turn.bin')
  assert.equal(await page.getAttribute('#download', 'href'), 'disks/turn.bin')
  await page.keyboard.press('Escape')
  await page.selectOption('#computer', 'mac')
  await page.dragAndDrop('#turn', '#slot')
  await page.waitForSelector('#transport:visible')
  await page.waitForFunction(() => Number(document.querySelector('#seek').value) > 6)
  await page.click('#pause')
  const line = () => page.getAttribute('#crt', 'aria-label')
  const seek = (tick) =>
    page.locator('#seek').evaluate((el, t) => {
      el.value = t
      el.dispatchEvent(new Event('input'))
    }, tick)
  assert.equal(await line(), 'ASCENSION III')
  assert.equal(await page.getAttribute('#seek', 'max'), '3199')
  await seek(42 * 32)
  assert.equal(await line(), 'WHO WAS LISTENING?')
  await page.selectOption('#computer', 'c64')
  assert.equal(await page.innerText('#time'), '0:42')
  await seek(44 * 32)
  assert.equal(await line(), 'I WAS.')
  await seek(69 * 32)
  await page.click('#plant')
  await page.click('#envelope')
  await playStars(page, false)
  assert.ok(
    await page.evaluate(() => {
      const pixels = (s) =>
        document.querySelector(s).getContext('2d').getImageData(0, 0, 512, 281).data
      const live = pixels('#crt')
      return pixels('#chart canvas').every((v, i) => v === live[i])
    }),
    'The four stars on the letter come from Disk 06 at 1:09',
  )
  await page.click('#letterBack')
  assert.equal(await page.innerText('#reply'), 'WE REMEMBER YOU')
  await page.keyboard.press('Escape')
  assert.equal(await page.inputValue('#seek'), String(69 * 32))
  assert.equal(await page.getAttribute('#pause', 'aria-label'), 'Play')
  await seek(3190)
  await page.click('#pause')
  await page.waitForSelector('#pause[aria-label="Replay"]')
  assert.equal(await line(), 'YOUR TURN.')
  await page.click('#pause')
  assert.equal(await line(), 'ASCENSION III')
  await page.click('#envelope')
  await page.click('#postmark')
  assert.equal(await page.locator('#chart .lit').count(), 0)
  await page.keyboard.press('Escape')
  await page.waitForSelector('#pause[aria-label="Pause"]')
  await page.click('#info')
  await page.click('#others a[href="?disk=rings"]')
  await page.waitForSelector('#transport:visible')
  assert.equal(await line(), 'ASCENSION II')
  await page.click('#info')
  await page.click('#others a[href="?disk=turn"]')
  await page.waitForSelector('#transport:visible')
  assert.equal(await line(), 'ASCENSION III')
  await page.close()

  const phone = await browser.newPage({
    viewport: { width: 390, height: 844 },
    hasTouch: true,
    isMobile: engine.name() !== 'firefox',
    reducedMotion: 'reduce',
  })
  watch(phone)
  await phone.context().setOffline(true)
  await phone.setContent(readFileSync('build/4kb-demos.html', 'utf8'))
  await phone.evaluate(listen)
  await phone.selectOption('#computer', 'mac')
  assert.match(
    await phone.locator('#turn').evaluate((b) => getComputedStyle(b).backgroundImage),
    /data:image\/svg\+xml;base64/,
  )
  await phone.tap('#pan button:last-child')
  await phone.tap('#plant')
  await phone.tap('#envelope')
  await playStars(phone, true)
  await phone.tap('#letter form button')
  await phone.tap('#turn')
  await phone.waitForSelector('#desk.zoom')
  await phone.waitForFunction(() => Number(document.querySelector('#seek').value) > 4)
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'ASCENSION III')
  await phone.tap('#info')
  const href = await phone.getAttribute('#download', 'href')
  assert.deepEqual(Buffer.from(href.split(',')[1], 'base64'), disk)
  await phone.tap('dialog[open] form button')
  await phone.tap('#eject')
  await phone.setViewportSize({ width: 480, height: 320 })
  await phone.selectOption('#computer', 'c64')
  await phone.tap('#turn')
  await phone.waitForSelector('#desk.zoom')
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'ASCENSION III')
  await phone.tap('#eject')
  await phone.waitForSelector('#turn:visible')
  await phone.close()
  assert.deepEqual(errors, [])
  console.log(
    engine.name(),
    'Your Turn, both desks, replay, two siblings, keyboard and offline touch passed',
  )
}

;(async () => {
  const browser = await engine.launch({ executablePath: process.env[engine.name().toUpperCase()] })
  try {
    await check(browser)
  } finally {
    await browser.close()
  }
})()

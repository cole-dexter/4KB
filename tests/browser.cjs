const assert = require('node:assert/strict')
const { chromium } = require('playwright')
const { readFileSync } = require('node:fs')

async function run(browser) {
  const url = process.env.BASE_URL || 'http://127.0.0.1:3000/'
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
  const errors = []
  const watch = (p) => {
    p.setDefaultTimeout(6500)
    p.on('pageerror', (e) => errors.push(String(e)))
    p.on('response', (r) => {
      if (!r.ok() && r.status() !== 304) errors.push(r.url())
    })
  }
  watch(page)
  await page.goto(url)
  const label = (id) => page.locator(id).getAttribute('aria-label')
  const visible = (id) => page.locator(id).isVisible()
  const seek = (tick) =>
    page.locator('#seek').evaluate((el, t) => {
      el.value = t
      el.dispatchEvent(new Event('input'))
    }, tick)
  assert.equal(await label('#crt'), 'Insert disk')
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.length > 0)
  assert.match(await page.innerText('#details'), /4000 bytes/)
  await page.keyboard.press('Escape')
  await page.click('#audio')
  assert.equal(await label('#audio'), 'Enable sound')
  await page.keyboard.press('m')
  assert.equal(await label('#audio'), 'Mute sound')
  await page.click('#lamp')
  assert.equal(await page.getAttribute('#lamp', 'aria-pressed'), 'false')
  for (const mode of ['1', '2', '0']) {
    await page.click('#window')
    assert.equal(await page.getAttribute('#desk', 'data-weather'), mode)
  }
  for (const id of ['coffee', 'plant', 'badge', 'keyboard', 'books']) await page.click('#' + id)
  await page.click('#nextPage')
  assert.match(await page.innerText('#chapter'), /Emerson|machine/)
  await page.keyboard.press('Escape')
  await page.click('#poster')
  assert.ok(await visible('#sky'))
  await page.click('#sky')
  assert.ok(!(await visible('#sky')))
  await page.dragAndDrop('#disk', '#logo', { force: true })
  assert.equal(await visible('#disk'), true)
  await page.waitForTimeout(320)
  await page.dragAndDrop('#disk', '#slot')
  await page.waitForSelector('#transport:visible')
  await page.waitForFunction(() => Number(document.querySelector('#seek').value) > 5)
  assert.equal(await label('#crt'), 'ASCENSION')
  assert.equal(await visible('#disk'), false)
  await page.keyboard.press('Space')
  assert.equal(await label('#pause'), 'Play')
  const captions = new Set()
  for (let i = 0; i < 10; i++) {
    await seek(i * 256 + 180)
    captions.add(await label('#crt'))
  }
  assert.equal(captions.size, 10)
  assert.equal(await label('#crt'), 'WHO WAS LISTENING?')
  await page.click('#zoom')
  assert.equal(await label('#zoom'), 'Return to desk')
  await page.click('#crt')
  assert.equal(await label('#zoom'), 'Enlarge screen')
  await seek(2557)
  await page.click('#pause')
  await page.waitForSelector('[aria-label="Replay"]')
  await page.click('#pause')
  assert.equal(await label('#crt'), 'ASCENSION')
  await page.click('#info')
  assert.equal(await label('#pause'), 'Play')
  await page.keyboard.press('Escape')
  await page.waitForSelector('[aria-label="Pause"]')
  await page.keyboard.press('e')
  assert.equal(await visible('#disk'), true)
  assert.equal(await visible('#transport'), false)
  await page.focus('#disk')
  await page.keyboard.press('Enter')
  await page.waitForSelector('#transport:visible')
  await page.click('#eject')
  assert.equal(await label('#crt'), 'Insert disk')

  // Insert disk two by dragging, scrub the complete film and swap without a reload.
  await page.dragAndDrop('#abyss', '#slot')
  await page.waitForSelector('#transport:visible')
  await page.click('#pause')
  assert.equal(await label('#crt'), 'A B Y S S')
  assert.equal(await visible('#abyss'), false)
  assert.equal(await visible('#disk'), true)
  assert.match(page.url(), /disk=abyss/)
  assert.equal(await page.getAttribute('#seek', 'max'), '2047')
  await page.click('#info')
  assert.match(await page.innerText('#details'), /4000 bytes · 1:04/)
  assert.equal(await page.getAttribute('#download', 'download'), 'abyss.bin')
  await page.keyboard.press('Escape')
  await page.click('#zoom')
  const abyssCaptions = new Set()
  for (let i = 0; i < 8; i++) {
    await seek(i * 256 + 120)
    abyssCaptions.add(await label('#crt'))
  }
  assert.equal(abyssCaptions.size, 8)
  await page.click('#zoom')
  await page.click('#disk')
  await page.waitForSelector('#transport:visible')
  assert.equal(await label('#crt'), 'ASCENSION')
  await page.dragAndDrop('#abyss', '#slot')
  await page.waitForSelector('#transport:visible')
  assert.equal(await label('#crt'), 'A B Y S S')
  await page.click('#eject')
  await page.reload()
  await page.waitForSelector('#abyss.selected')
  await page.click('#slot')
  await page.waitForSelector('#transport:visible')
  assert.equal(await label('#crt'), 'A B Y S S')
  const phone = await browser.newPage({
    viewport: { width: 390, height: 844 },
    hasTouch: true,
    isMobile: true,
    reducedMotion: 'reduce',
  })
  watch(phone)
  await phone.context().setOffline(true)
  await phone.setContent(readFileSync('build/4kb-demos.html', 'utf8'))
  await phone.tap('#pan button:first-child')
  await phone.tap('#window')
  assert.equal(await phone.getAttribute('#desk', 'data-weather'), '1')
  await phone.tap('#disk')
  assert.equal(await phone.getAttribute('#desk', 'data-view'), '0')
  await phone.waitForSelector('#transport:visible')
  assert.ok((await phone.locator('#glass').boundingBox()).width > 370)
  await phone.tap('#zoom')
  assert.equal(await phone.getAttribute('#zoom', 'aria-label'), 'Enlarge screen')
  assert.match(
    await phone.locator('#scene').evaluate((el) => getComputedStyle(el).backgroundImage),
    /^url/,
  )
  await phone.tap('#eject')
  await phone.tap('#abyss')
  await phone.waitForSelector('#transport:visible')
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'A B Y S S')
  await phone.tap('#eject')
  for (const [width, height] of [
    [320, 568],
    [390, 844],
    [768, 1024],
    [1024, 768],
    [1366, 768],
    [1600, 900],
    [1920, 800],
    [844, 390],
  ]) {
    await phone.setViewportSize({ width, height })
    for (const selector of ['#disk', '#abyss', '#between', '#rings', '#axiom', '#turn', '#company', '#hint', '#slot', '#glass', 'nav']) {
      const b = await phone.locator(selector).boundingBox()
      assert.ok(
        b.x >= 0 && b.y >= 0 && b.x + b.width <= width && b.y + b.height <= height,
        selector + ' clipped at ' + width,
      )
    }
  }
  assert.deepEqual(errors, [])
  console.log('Desktop playback, keyboard, drag, offline touch and viewport tests passed.')
}
;(async () => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM })
  try {
    await run(browser)
  } finally {
    await browser.close()
  }
})()

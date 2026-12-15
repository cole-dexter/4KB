// Disk 04 on both desktop skins and on an offline phone.
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { chromium, webkit } = require('playwright')
const engine = process.env.ENGINE === 'webkit' ? webkit : chromium
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'

async function check(browser) {
  const errors = []
  const watch = (page) => {
    page.on('pageerror', (e) => errors.push(e.message))
    page.on('response', (r) => {
      if (!r.ok() && r.status() !== 304) errors.push(r.url())
    })
  }
  const page = await browser.newPage({ viewport: { width: 1366, height: 768 } })
  watch(page)
  await page.goto(site + '?disk=rings')
  await page.waitForSelector('#rings.selected')
  assert.equal(await page.locator('.floppy').count(), 4)
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.includes('4000'))
  assert.match(await page.innerText('#title'), /Ascension II.*Rings/)
  assert.equal(await page.innerText('#number'), 'DISK 04')
  assert.match(await page.innerText('#details'), /68000 assembly · 4000 bytes · 1:24/)
  assert.equal(await page.getAttribute('#download', 'download'), 'rings.bin')
  assert.equal(await page.getAttribute('#download', 'href'), 'disks/rings.bin')
  assert.ok(await page.locator('#songDownload').isHidden())
  await page.keyboard.press('Escape')
  await page.selectOption('#computer', 'mac')
  await page.dragAndDrop('#rings', '#slot')
  await page.waitForSelector('#transport:visible')
  await page.waitForFunction(() => Number(document.querySelector('#seek').value) > 5)
  await page.click('#pause')
  const caption = () => page.getAttribute('#crt', 'aria-label')
  assert.equal(await caption(), 'ASCENSION II')
  assert.equal(await page.getAttribute('#seek', 'max'), '2687')
  const seek = (t) =>
    page.locator('#seek').evaluate((el, tick) => {
      el.value = tick
      el.dispatchEvent(new Event('input'))
    }, t)
  await seek(1344)
  const answer = await caption()
  assert.equal(await page.innerText('#time'), '0:42')
  await page.selectOption('#computer', 'c64')
  assert.equal(await caption(), answer)
  const lines = []
  for (let i = 1; i < 14; i++) {
    await seek(i * 192 + 80)
    lines.push(await caption())
  }
  assert.equal(answer.replaceAll(' ', ''), lines.map((s) => s[0]).join(''))
  assert.equal(lines[0], 'WHO WAS LISTENING?')
  await seek(2686)
  await page.click('#pause')
  await page.waitForSelector('[aria-label="Replay"]')
  assert.equal(await caption(), lines.at(-1))
  await page.click('#pause')
  assert.equal(await caption(), 'ASCENSION II')
  await page.click('#info')
  await page.click('#others a[href="?disk=ascension"]')
  await page.waitForSelector('#transport:visible')
  assert.equal(await caption(), 'ASCENSION')
  await page.click('#info')
  await page.click('#others a[href="?disk=rings"]')
  await page.waitForSelector('#transport:visible')
  assert.equal(await caption(), 'ASCENSION II')
  await page.keyboard.press('e')
  await page.reload()
  await page.waitForSelector('#rings.selected')
  await page.focus('#rings')
  await page.keyboard.press('Enter')
  await page.waitForSelector('#transport:visible')
  assert.equal(await caption(), 'ASCENSION II')
  await page.close()

  const phone = await browser.newPage({
    viewport: { width: 390, height: 844 },
    hasTouch: true,
    isMobile: true,
    reducedMotion: 'reduce',
  })
  watch(phone)
  await phone.context().setOffline(true)
  await phone.setContent(readFileSync('build/4kb-demos.html', 'utf8'))
  await phone.selectOption('#computer', 'mac')
  assert.match(
    await phone.locator('#rings').evaluate((b) => getComputedStyle(b).backgroundImage),
    /data:image\/svg\+xml;base64/,
  )
  await phone.tap('#rings')
  await phone.waitForSelector('#desk.zoom')
  await phone.waitForFunction(() => Number(document.querySelector('#seek').value) > 8)
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'ASCENSION II')
  await phone.tap('#info')
  const href = await phone.getAttribute('#download', 'href')
  assert.deepEqual(Buffer.from(href.split(',')[1], 'base64'), readFileSync('docs/disks/rings.bin'))
  await phone.tap('dialog[open] form button')
  await phone.tap('#eject')
  await phone.setViewportSize({ width: 568, height: 320 })
  await phone.selectOption('#computer', 'c64')
  await phone.tap('#rings')
  await phone.waitForSelector('#desk.zoom')
  assert.equal(await phone.getAttribute('#crt', 'aria-label'), 'ASCENSION II')
  await phone.tap('#eject')
  await phone.waitForSelector('#rings:visible')
  assert.deepEqual(errors, [])
  console.log(engine.name(), 'Rings, disk swaps, midpoint, replay and offline touch passed')
}

;(async () => {
  const browser = await engine.launch({
    executablePath: engine === webkit ? process.env.WEBKIT : process.env.CHROMIUM,
  })
  try {
    await check(browser)
  } finally {
    await browser.close()
  }
})()

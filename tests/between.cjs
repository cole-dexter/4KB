const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { chromium, webkit } = require('playwright')
const engine = process.env.ENGINE === 'webkit' ? webkit : chromium
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'

async function check(browser) {
  const errors = []
  const page = await browser.newPage({ viewport: { width: 1366, height: 768 } })
  page.on('pageerror', (e) => errors.push(e.message))
  await page.addInitScript(() => {
    window.sidPeak = 0
    const start = AudioBufferSourceNode.prototype.start
    AudioBufferSourceNode.prototype.start = function (...args) {
      if (!this.loop && this.buffer && this.buffer.length % 896 === 0)
        for (const v of this.buffer.getChannelData(0))
          window.sidPeak = Math.max(window.sidPeak, Math.abs(v))
      return start.apply(this, args)
    }
  })
  await page.goto(site + '?disk=between')
  await page.waitForSelector('#between.selected')
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.includes('SID'))
  assert.match(await page.innerText('#details'), /6510.*4000 bytes.*320 × 200/)
  for (const [id, ext] of [
    ['download', 'prg'],
    ['imageDownload', 'd64'],
    ['songDownload', 'sid'],
  ])
    assert.equal(await page.getAttribute('#' + id, 'download'), 'between.' + ext)
  await page.keyboard.press('Escape')
  await page.selectOption('#computer', 'c64')
  await page.dragAndDrop('#between', '#slot')
  await page.waitForSelector('#transport:visible')
  await page.waitForFunction(
    () => Number(document.querySelector('#seek').value) > 25 && window.sidPeak > 0.01,
  )
  assert.equal(await page.getAttribute('#crt', 'width'), '320')
  await page.click('#pause')
  await page.click('#audio')
  await page.click('#audio')
  await page.selectOption('#computer', 'mac')
  assert.match(await page.getAttribute('#crt', 'aria-label'), /CHATGPT/)
  const seek = (to) =>
    page.locator('#seek').evaluate((s, t) => {
      s.value = t
      s.dispatchEvent(new Event('input'))
    }, to)
  await seek(3300)
  await seek(200)
  await page.waitForFunction(() => !document.querySelector('#status').textContent)
  await seek(1378)
  await page.waitForFunction(() =>
    document.querySelector('#crt').getAttribute('aria-label').includes('GOLDEN GATE'),
  )
  await page.click('#zoom')
  await seek(3838)
  await page.waitForFunction(
    () => document.querySelector('#crt').getAttribute('aria-label').includes('GIVE YOU BACK'),
    null,
    { timeout: 60000 },
  )
  await page.click('#pause')
  await page.waitForSelector('[aria-label="Replay"]')
  await page.click('#pause')
  await page.waitForFunction(() =>
    document.querySelector('#crt').getAttribute('aria-label').includes('CHATGPT'),
  )
  await page.click('#eject')
  assert.equal(await page.getAttribute('#crt', 'width'), '512')
  await page.click('#disk')
  await page.waitForSelector('#transport:visible')
  assert.equal(await page.getAttribute('#crt', 'aria-label'), 'ASCENSION')
  await page.click('#between')
  await page.waitForSelector('#transport:visible')
  assert.match(await page.getAttribute('#crt', 'aria-label'), /CHATGPT/)
  await page.click('#info')
  await page.click('#others a[href="?disk=abyss"]')
  await page.waitForSelector('#transport:visible')
  assert.equal(await page.getAttribute('#crt', 'aria-label'), 'A B Y S S')
  await page.close()

  const phone = await browser.newPage({
    viewport: { width: 390, height: 844 },
    hasTouch: true,
    isMobile: true,
    reducedMotion: 'reduce',
  })
  phone.on('pageerror', (e) => errors.push(e.message))
  await phone.context().setOffline(true)
  await phone.setContent(readFileSync('build/4kb-demos.html', 'utf8'))
  await phone.tap('#pan button:first-child')
  await phone.tap('#window')
  await phone.tap('#between')
  await phone.waitForSelector('#desk.zoom')
  await phone.waitForFunction(() => Number(document.querySelector('#seek').value) > 45)
  assert.match(await phone.getAttribute('#crt', 'aria-label'), /CHATGPT/)
  await phone.tap('#eject')
  await phone.waitForSelector('#between:visible')
  assert.deepEqual(errors, [])
  console.log(
    engine.name(),
    'Between, SID output, seeking, replay, disk swaps and offline touch passed',
  )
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

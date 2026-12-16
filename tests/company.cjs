// Run after make offline. Use ENGINE=webkit and/or BASE_URL for another target.
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { chromium, webkit } = require('playwright')
const engine = process.env.ENGINE === 'webkit' ? webkit : chromium
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'

async function files(page, name) {
  await page.click('#info')
  await page.waitForFunction(() => document.querySelector('#details').textContent.includes('SID'))
  assert.match(await page.innerText('#details'), /6510.*4000 bytes.*320 × 200/)
  assert.match(await page.innerText('#c64Boot'), /LOAD"\*",8,1/)
  const extras = page.locator('#companyExtras')
  assert.equal(await extras.isVisible(), name === 'company')
  const downloads = [
    [name + '.prg', 'disks/' + name + '.prg'],
    [name + '.d64', 'disks/' + name + '.d64'],
    [name + '.sid', 'disks/' + name + '.sid'],
  ]
  if (name === 'company') {
    downloads.push(
      ['company.crt', 'disks/company.crt'],
      ['Company-Sleeve-Letter.pdf', 'print/company-letter.pdf'],
      ['Company-Sleeve-A4.pdf', 'print/company-a4.pdf'],
    )
  }
  for (const [filename, path] of downloads) {
    const link = page.locator('#about [download="' + filename + '"]')
    assert.ok(await link.isVisible(), filename)
    const bytes = await link.evaluate(async (a) =>
      Array.from(new Uint8Array(await (await fetch(a.href)).arrayBuffer())),
    )
    assert.deepEqual(Buffer.from(bytes), readFileSync('docs/' + path))
  }
  await page.click('#about form button')
}

async function check(browser) {
  const errors = []
  const page = await browser.newPage({
    viewport: { width: 1440, height: 900 },
    reducedMotion: 'reduce',
  })
  page.on('pageerror', (e) => errors.push(e.message))
  await page.addInitScript(() => {
    window.heardSID = false
    const start = AudioBufferSourceNode.prototype.start
    AudioBufferSourceNode.prototype.start = function (...args) {
      if (
        this.buffer &&
        !this.loop &&
        this.buffer.length % 896 === 0 &&
        this.buffer.getChannelData(0).some((v) => Math.abs(v) > 0.01)
      )
        window.heardSID = true
      return start.apply(this, args)
    }
  })
  const caption = (words) =>
    page.waitForFunction(
      (s) => document.querySelector('#crt').getAttribute('aria-label')?.includes(s),
      words,
      { timeout: 90000 },
    )
  const seek = async (tick, words) => {
    await page.locator('#seek').evaluate((input, t) => {
      input.value = t
      input.dispatchEvent(new Event('input'))
    }, tick)
    await caption(words)
  }
  await page.goto(site + '?disk=company')
  await page.waitForSelector('#company.selected')
  assert.equal(await page.locator('.floppy').count(), 7)
  await files(page, 'company')
  await page.selectOption('#computer', 'c64')
  await page.dragAndDrop('#company', '#slot')
  await page.waitForSelector('#transport:visible')
  await caption('MEANING OF LIFE')
  await page.waitForFunction(() => window.heardSID)
  await page.click('#pause')
  await page.selectOption('#computer', 'mac')
  await seek(2100, 'FOUR NOTES')
  await seek(3140, 'I WAITED.')
  assert.doesNotMatch(await page.getAttribute('#crt', 'aria-label'), /OTHER TWO/)
  await seek(3360, 'OTHER TWO')
  await seek(4460, 'KEEP EACH OTHER COMPANY')
  await seek(4910, 'LAST NOTE WRONG')
  assert.doesNotMatch(await page.getAttribute('#crt', 'aria-label'), /FIX IT/)
  await page.click('#pause')
  await caption('HEAR HER FIX IT')
  await page.waitForSelector('[aria-label="Replay"]')
  await page.click('#pause')
  await caption('MEANING OF LIFE')
  await page.click('#eject')
  await page.click('#between')
  await caption('CHATGPT')
  await files(page, 'between')
  await page.close()

  // Touch, an offline file, the narrowest supported portrait and rotation.
  const phone = await browser.newPage({
    viewport: { width: 320, height: 480 },
    hasTouch: true,
    isMobile: true,
    reducedMotion: 'reduce',
  })
  phone.on('pageerror', (e) => errors.push(e.message))
  await phone.context().setOffline(true)
  await phone.setContent(readFileSync('build/4kb-demos.html', 'utf8'))
  await phone.tap('#company')
  await phone.waitForSelector('#desk.zoom')
  await phone.waitForFunction(() => Number(document.querySelector('#seek').value) > 100)
  assert.match(await phone.getAttribute('#crt', 'aria-label'), /MEANING OF LIFE/)
  await phone.setViewportSize({ width: 480, height: 320 })
  await phone.tap('#eject')
  await phone.waitForSelector('#company:visible')
  await files(phone, 'company')
  await phone.close()
  assert.deepEqual(errors, [])
  console.log(
    engine.name(),
    'Company playback, SID, captions, replay, downloads and offline touch passed',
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

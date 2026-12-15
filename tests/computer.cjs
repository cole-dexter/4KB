const assert = require('node:assert/strict')
const { chromium, webkit, devices } = require('playwright')
const engine = process.env.ENGINE === 'webkit' ? webkit : chromium
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'

async function run(browser) {
  for (const [platform, expected] of [
    ['macOS', 'mac'], ['iPhone', 'mac'], ['iPad', 'mac'],
    ['Win32', 'c64'], ['Android', 'c64'], ['Linux x86_64', 'c64'],
  ]) {
    const page = await browser.newPage({ reducedMotion: 'reduce' })
    await page.addInitScript((name) => {
      Object.defineProperty(navigator, 'userAgentData', { value: undefined })
      Object.defineProperty(navigator, 'platform', { value: name })
    }, platform)
    await page.goto(site + '?disk=abyss')
    const current = () => page.getAttribute('html', 'data-machine')
    assert.equal(await current(), expected, platform)
    if (platform === 'Win32') {
      await page.setViewportSize({width: 1366, height: 768})
      if (process.env.CAPTURES) await page.screenshot({path:'/tmp/c64-desk.png'})
      await page.selectOption('#computer', 'mac')
      await page.reload()
      assert.equal(await current(), 'mac')
      await page.click('#abyss')
      await page.waitForSelector('#transport:visible')
      await page.click('#pause')
      const tick = await page.inputValue('#seek')
      await page.selectOption('#computer', 'auto')
      assert.equal(await current(), 'c64')
      assert.equal(await page.inputValue('#seek'), tick)
      assert.equal(await page.getAttribute('#crt', 'aria-label'), 'A B Y S S')
      await page.reload()
      assert.equal(await current(), 'c64')
      await page.selectOption('#computer', 'c64')
      assert.equal(await page.evaluate(() => localStorage.getItem('4kb.computer')), 'c64')
    }
    await page.close()
  }

  // Exercise real mobile user-agent strings as well as platform-only selection.
  for (const model of ['iPhone 13', 'iPad (gen 7)']) {
    const page = await browser.newPage({ ...devices[model], reducedMotion: 'reduce' })
    await page.goto(site + '?disk=rings')
    assert.equal(await page.getAttribute('html', 'data-machine'), 'mac', model)
    await page.selectOption('#computer', 'c64')
    await page.reload()
    assert.equal(await page.getAttribute('html', 'data-machine'), 'c64')
    await page.selectOption('#computer', 'auto')
    assert.equal(await page.getAttribute('html', 'data-machine'), 'mac')
    await page.close()
  }
}
;(async () => {
  const browser = await engine.launch({
    executablePath: engine === webkit ? process.env.WEBKIT : process.env.CHROMIUM,
  })
  try {
    await run(browser)
    console.log(engine.name(), 'OS defaults, switching and persistence passed')
  } finally {
    await browser.close()
  }
})()

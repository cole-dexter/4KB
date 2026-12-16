// Run with ENGINE=webkit for the WebKit pass, or CHROMIUM=/path/to/chromium.
const { chromium, webkit } = require('playwright')
const assert = require('node:assert/strict')
const engine = process.env.ENGINE === 'webkit' ? webkit : chromium
const site = process.env.BASE_URL || 'http://127.0.0.1:3000/'
const sizes = [
  [320, 568],
  [375, 667],
  [390, 844],
  [430, 932],
  [568, 320],
  [667, 375],
  [844, 390],
  [932, 430],
  [375, 520],
  [320, 480],
  [384, 320],
  [480, 320],
  [540, 450],
  [640, 420],
  [640, 430],
  [640, 520],
  [935, 775],
  [936, 780],
  [600, 600],
  [768, 1024],
  [820, 1180],
  [1024, 1366],
  [1024, 768],
  [1120, 650],
  [1121, 650],
  [1180, 820],
  [1320, 1100],
  [1321, 1100],
  [1366, 1024],
  [800, 600],
  [1024, 600],
  [1280, 720],
  [1366, 768],
  [1920, 1080],
  [2560, 1080],
  [3440, 1440],
  [3840, 2160],
  [5120, 1440],
]
async function run(browser) {
  const page = await browser.newPage({ hasTouch: true, isMobile: true, reducedMotion: 'reduce' })
  page.setDefaultTimeout(6000)
  const errors = []
  page.on('pageerror', (e) => errors.push(e.message))
  await page.goto(site)
  await page.waitForSelector('#lamp', { state: 'attached' })
  async function check(selectors) {
    const bad = await page.evaluate((s) => {
      const failures = []
      for (const el of document.querySelectorAll(s)) {
        const { left, top, right, bottom, width, height } = el.getBoundingClientRect()
        if (!width || getComputedStyle(el).visibility === 'hidden') continue
        const hit = document.elementFromPoint(left + width / 2, top + height / 2)
        if (
          left < -0.5 ||
          top < -0.5 ||
          right > innerWidth + 0.5 ||
          bottom > innerHeight + 0.5 ||
          (el.matches('button,input') && (width < 43.9 || height < 43.9 || !el.contains(hit)))
        ) {
          failures.push([el.id || el.ariaLabel, [left, top, width, height].map(Math.round), hit?.id])
        }
      }
      return failures
    }, selectors)
    if (bad.length) errors.push([page.viewportSize(), bad])
  }
  const resize = async ([width, height]) => {
    await page.setViewportSize({ width, height })
    await page.evaluate(
      () => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(() => r()))),
    )
  }
  for (const size of sizes) {
    await resize(size)
    await check('nav button,#computer,.floppy,#hint,#glass,#slot,#pan button,h1')
    // All seven disks should leave the entire drive clear for a drop.
    const blocked = await page.locator('#slot').evaluate((drive) => {
      const slot = drive.getBoundingClientRect()
      return [...document.querySelectorAll('.floppy')].some((disk) => {
        const r = disk.getBoundingClientRect()
        return (
          r.left < slot.right && r.right > slot.left && r.top < slot.bottom && r.bottom > slot.top
        )
      })
    })
    if (blocked) errors.push([size, 'a disk overlaps the drive'])
    if (process.env.CAPTURES && [320, 844, 768, 800, 5120].includes(size[0]))
      await page.screenshot({ path: '/tmp/idle' + size[0] + '.png' })
  }
  // Open the keepsake from the idle desk, including on the shortest landscape.
  assert.ok(await page.locator('#envelope').isHidden())
  for (const size of sizes) {
    await resize(size)
    const pan = await page.locator('#pan button:last-child').isVisible()
    if (pan) await page.tap('#pan button:last-child')
    await page.tap('#plant')
    await check('#envelope,#poster')
    await page.tap('#envelope')
    await page.waitForSelector('#reply:not(:empty)')
    await check('#letter,#letter form button,#swing,#reply,#postmark')
    const overflow = await page.locator('#letter').evaluate((d) => d.scrollWidth > d.clientWidth)
    if (overflow) errors.push([size, 'letter overflows horizontally'])
    await page.tap('#postmark')
    await page.waitForSelector('#chart button')
    await check('#letter,#letter form button,#chart button,#letterBack')
    const overlap = await page
      .locator('#postscript p')
      .first()
      .evaluate(
        (p) =>
          p.getBoundingClientRect().top <
          document.querySelector('#letter form button').getBoundingClientRect().bottom,
      )
    if (overlap) errors.push([size, 'close button overlaps instructions'])
    await page.tap('#letter form button')
    if (pan) await page.tap('#pan button:first-child')
  }
  await resize([390, 844])
  await page.evaluate(() => {
    document.documentElement.style.cssText = '--top:59px;--bottom:34px'
  })
  await check('nav button,#computer,.floppy,#hint,#glass,#slot,#pan button,h1')
  await page.tap('#pan button:first-child')
  await page.tap('#lamp')
  await page.tap('#pan button:last-child')
  await page.tap('#pan button:last-child')
  await page.tap('#poster')
  await page.waitForSelector('#sky:visible')
  await page.tap('#abyss')
  await page.waitForSelector('#transport:visible')
  assert.ok(await page.locator('#desk.zoom').count())
  await check('#glass,nav button,#transport button,#seek')
  await page.evaluate(() => document.documentElement.removeAttribute('style'))
  for (const size of sizes) {
    await resize(size)
    await check('#glass,nav button,#transport button,#seek')
    const glass = await page.locator('#glass').boundingBox()
    const bar = await page.locator('#transport').boundingBox()
    if (glass.y + glass.height > bar.y) errors.push([size, 'screen overlaps controls'])
    if (process.env.CAPTURES && [320, 844, 768, 800, 5120].includes(size[0]))
      await page.screenshot({ path: '/tmp/big' + size[0] + '.png' })
  }
  await resize([844, 390])
  await page.evaluate(() => {
    document.documentElement.style.cssText = '--edge:59px;--bottom:21px'
  })
  await check('#glass,nav button,#transport button,#seek')
  await page.tap('#zoom')
  await check('nav button,#glass,#transport button,#seek,.floppy')
  await page.evaluate(() => document.documentElement.removeAttribute('style'))
  // The rest of the library must remain tappable above the transport.
  for (const size of [[320, 480], [390, 844], [768, 1024], [480, 320], [568, 320]]) {
    await resize(size)
    await check('.floppy,#transport button,#seek')
  }
  await page.tap('#eject')
  await page.waitForSelector('#disk')
  await page.tap('#info')
  await page.tap('dialog[open] form button')
  assert.deepEqual(errors, [])
  console.log(engine.name(), sizes.length, 'viewports passed for desk, letter, playback and touch')
}
;(async () => {
  const browser = await engine.launch({
    executablePath: engine === webkit ? process.env.WEBKIT : process.env.CHROMIUM,
  })
  try {
    await run(browser)
  } finally {
    await browser.close()
  }
})()

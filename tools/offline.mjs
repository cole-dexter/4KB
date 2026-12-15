// Package the static page as a single portable HTML file without a toolchain.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { catalog } from '../docs/catalog.mjs'

const read = (path) => readFileSync('docs/' + path, 'utf8')
const url = (type, path) =>
  'data:' + type + ';base64,' + readFileSync('docs/' + path).toString('base64')
const disks = catalog.map((d) => ({
  ...d,
  song: d.machine === 'c64' ? url('audio/prs.sid', 'disks/' + d.id + '.sid') : undefined,
  image:
    d.machine === 'c64' ? url('application/octet-stream', 'disks/' + d.id + '.d64') : undefined,
  embedded: url('application/octet-stream', 'disks/' + d.id + '.' + (d.extension ?? 'bin')),
}))
const js =
  'const catalog = ' +
  JSON.stringify(disks) +
  '\n' +
  ['pixels', 'cpu', 'pal', 'audio', 'room', 'desk']
    .map((name) =>
      read(name + '.mjs')
        .replace(/^import .*$/gm, '')
        .replace(/^export /gm, ''),
    )
    .join('\n')
const html = read('index.html')
  .replace(/<link rel="preload".*>/, '')
  .replace(
    /<link rel="stylesheet" href="style.css"[^>]*>/,
    () => '<style>' + read('style.css') + '</style>',
  )
  .replace(
    '<script type="module" src="desk.mjs"></script>',
    () => '<script type="module">' + js + '</script>',
  )
  .replaceAll("'pal.wasm'", "'" + url('application/wasm', 'pal.wasm') + "'")
  .replaceAll('assets/between.svg', url('image/svg+xml', 'assets/between.svg'))
  .replaceAll('assets/abyss.svg', url('image/svg+xml', 'assets/abyss.svg'))
  .replaceAll('assets/disk.svg', url('image/svg+xml', 'assets/disk.svg'))
  .replaceAll('assets/c64.png', url('image/png', 'assets/c64.png'))
  .replaceAll('assets/studio.png', url('image/png', 'assets/studio.png'))
mkdirSync('build', { recursive: true })
writeFileSync('build/4kb-demos.html', html)

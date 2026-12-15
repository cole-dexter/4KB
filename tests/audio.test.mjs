import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { Sound } from '../docs/audio.mjs'
import { readScore } from '../docs/cpu.mjs'
import { catalog } from '../docs/catalog.mjs'

test('Web Audio gets every note even when pictures are 600 ms apart', () => {
  for (const disk of catalog.filter((film) => film.machine !== 'c64')) {
    const score = readScore(readFileSync('docs/disks/' + disk.id + '.bin'), disk.ticks)
    const sound = new Sound()
    sound.ctx = { currentTime: 0 }
    const events = []
    sound.play = (notes, time, chord) => events.push({ notes, time, chord })
    sound.schedule(score, 0, disk.fps)
    for (let t = 0; t < disk.ticks / disk.fps; t += 0.6) {
      sound.ctx.currentTime = sound.scoreOrigin + t
      sound.schedule(score, t, disk.fps)
    }
    assert.equal(events.length, score.length)
    for (const [i, event] of events.entries()) {
      assert.deepEqual(event.notes, score[i])
      assert.equal(event.time, 0.04 + (i * 8) / disk.fps)
      assert.equal(event.chord, i % 8 === 0)
    }
    sound.stop()
    events.length = 0
    sound.schedule(score, 3.4, disk.fps)
    assert.equal(events[0].chord, true)
    assert.equal(events[0].time, sound.ctx.currentTime)
    assert.deepEqual(events[0].notes, score[13])
    assert.equal(events[1].chord, false)
    assert.deepEqual(events[1].notes, score[14])
  }
})

test('Stopping playback cancels future oscillators and fades voices already playing', () => {
  const sound = new Sound()
  sound.ctx = { currentTime: 7 }
  const stops = []
  const wave = { stop: (time) => stops.push(time) }
  const amp = { gain: { cancelScheduledValues() {}, setTargetAtTime() {} } }
  sound.voices = [
    { wave, amp, time: 6 },
    { wave, time: 7.2 },
  ]
  sound.stop()
  assert.deepEqual(stops, [7.1, 7])
})

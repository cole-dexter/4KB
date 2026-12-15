// The 68000 monitor uses four MIDI-pitched voices. All pitch and harmony data come from the disk.
export class Sound {
  muted = false
  voices = []
  unlock() {
    if (!window.AudioContext) return
    if (!this.ctx) {
      this.ctx = new AudioContext()
      this.master = this.ctx.createGain()
      this.master.gain.value = this.muted ? 0 : 0.65
      this.master.connect(this.ctx.destination)
    }
    this.ctx.resume()
  }
  toggle() {
    this.muted = !this.muted
    if (this.ctx)
      this.master.gain.setTargetAtTime(this.muted ? 0 : 0.65, this.ctx.currentTime, 0.02)
    return this.muted
  }
  note(hz, gain, duration, attack, type = 'sine', delay = 0) {
    if (this.ctx) this.tone(this.ctx.currentTime + delay, hz, gain, duration, attack, type)
  }
  tone(time, hz, gain, duration, attack, type = 'sine') {
    const wave = this.ctx.createOscillator(),
      amp = this.ctx.createGain()
    wave.type = type
    wave.frequency.value = hz
    amp.gain.setValueAtTime(0, time)
    amp.gain.linearRampToValueAtTime(gain, time + attack)
    amp.gain.exponentialRampToValueAtTime(0.0001, time + duration)
    wave.connect(amp).connect(this.master)
    wave.start(time)
    wave.stop(time + duration)
    const voice = { wave, amp, time }
    this.voices.push(voice)
    wave.onended = () => {
      this.voices = this.voices.filter((v) => v !== voice)
    }
  }
  click() {
    this.note(135, 0.22, 0.06, 0.003, 'square')
    this.note(92, 0.24, 0.13, 0.006, 'triangle', 0.06)
    for (let i = 0; i < 8; i++)
      this.note(70 + i * 9, 0.034, 0.044, 0.002, 'sawtooth', 0.2 + i * 0.046)
  }
  // Web Audio keeps playing if the screen misses a frame. Schedule four
  // beats ahead, and start the current chord immediately after a seek.
  schedule(score, position, fps) {
    if (!this.ctx) return
    const now = this.ctx.currentTime
    const step = 8 / fps
    const current = Math.floor(position / step)
    this.scoreOrigin ??= now + 0.04 - position
    const first = this.nextBeat === undefined
    this.nextBeat = Math.max(this.nextBeat ?? current, current)
    while (this.nextBeat < score.length) {
      const beat = this.nextBeat
      const time = this.scoreOrigin + beat * step
      if (time > now + 4 * step) break
      const notes = score[beat]
      if (notes)
        this.play(notes, Math.max(now, time), (first && beat === current) || beat % 8 === 0)
      this.nextBeat++
    }
  }
  play(notes, time, chord) {
    const freq = (i) => 440 * 2 ** ((notes[i] - 69) / 12)
    if (chord) {
      for (let i = 0; i < 3; i++) {
        this.tone(time, freq(i), 0.18 - i * 0.042, 4.7, 0.35, i === 0 ? 'triangle' : 'sine')
        this.tone(time, freq(i) * 1.004, 0.065, 3.8, 0.43)
      }
    }
    if (!notes[3]) return
    this.tone(time, freq(3), 0.105, 1.55, 0.023)
    this.tone(time, freq(3) * 2, 0.018, 0.55, 0.01)
    this.tone(time + 0.375, freq(3), 0.025, 1.15, 0.04)
  }
  // A full stereo track can start directly at the selected sample.
  playTrack(buffer, position) {
    if (!this.ctx || !buffer || this.track) return
    const source = this.ctx.createBufferSource()
    const gain = this.ctx.createGain()
    const start = this.ctx.currentTime + 0.02
    source.buffer = buffer
    source.connect(gain).connect(this.master)
    gain.gain.setValueAtTime(0, start)
    gain.gain.linearRampToValueAtTime(1, start + 0.005)
    this.track = { source, gain }
    this.scoreOrigin = start - position
    source.start(start, position)
  }
  // The C64 supplies actual SID samples. Schedule adjacent buffers against
  // the audio clock so display refresh jitter cannot introduce little gaps.
  sidSources = new Set()
  queueSID(pcm, offset, sampleRate) {
    if (!this.ctx) return
    const now = this.ctx.currentTime
    if (!this.sidTime || this.sidTime < now) {
      this.sidTime = now + 0.04
      this.sidOrigin = this.sidTime - offset
    }
    const buffer = this.ctx.createBuffer(1, pcm.length, Math.round(sampleRate))
    buffer.copyToChannel(pcm, 0)
    const source = this.ctx.createBufferSource()
    source.buffer = buffer
    source.connect(this.master)
    this.sidSources.add(source)
    source.onended = () => this.sidSources.delete(source)
    source.start(this.sidTime)
    this.sidTime += buffer.duration
  }
  stop() {
    if (this.track) {
      const { source, gain } = this.track
      const now = this.ctx.currentTime
      gain.gain.cancelScheduledValues(now)
      gain.gain.setTargetAtTime(0, now, 0.003)
      source.stop(now + 0.015)
      this.track = undefined
    }
    for (const source of this.sidSources) source.stop()
    this.sidSources.clear()
    this.sidTime = 0
    this.sidOrigin = undefined
    this.scoreOrigin = this.nextBeat = undefined
    for (const { amp, wave, time } of this.voices) {
      const now = this.ctx.currentTime
      if (time >= now) {
        wave.stop(now)
      } else {
        amp.gain.cancelScheduledValues(now)
        amp.gain.setTargetAtTime(0, now, 0.015)
        wave.stop(now + 0.1)
      }
    }
  }
}

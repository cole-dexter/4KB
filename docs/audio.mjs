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
    if (!this.ctx) return
    const time = this.ctx.currentTime + delay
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
    this.voices.push(amp)
    wave.onended = () => {
      this.voices = this.voices.filter((v) => v !== amp)
    }
  }
  click() {
    this.note(135, 0.22, 0.06, 0.003, 'square')
    this.note(92, 0.24, 0.13, 0.006, 'triangle', 0.06)
    for (let i = 0; i < 8; i++)
      this.note(70 + i * 9, 0.034, 0.044, 0.002, 'sawtooth', 0.2 + i * 0.046)
  }
  play(notes, tick) {
    if (this.beat === tick >> 3) return
    const freq = (i) => 440 * 2 ** ((notes[i] - 69) / 12)
    if (this.beat === undefined || this.beat >> 3 !== tick >> 6) {
      for (let i = 0; i < 3; i++) {
        this.note(freq(i), 0.18 - i * 0.042, 4.7, 0.35, i === 0 ? 'triangle' : 'sine')
        this.note(freq(i) * 1.004, 0.065, 3.8, 0.43)
      }
    }
    this.beat = tick >> 3
    if (!notes[3]) return
    this.note(freq(3), 0.105, 1.55, 0.023)
    this.note(freq(3) * 2, 0.018, 0.55, 0.01)
    this.note(freq(3), 0.025, 1.15, 0.04, 'sine', 0.375)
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
    for (const source of this.sidSources) source.stop()
    this.sidSources.clear()
    this.sidTime = 0
    this.sidOrigin = undefined
    this.beat = undefined
    for (const amp of this.voices) {
      amp.gain.cancelScheduledValues(this.ctx.currentTime)
      amp.gain.setTargetAtTime(0, this.ctx.currentTime, 0.015)
    }
  }
}

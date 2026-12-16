// One entry per disk. The first disk boots by default. Link to ?disk=<id>.
export const catalog = [
  {
    id: 'ascension',
    title: 'Ascension',
    fps: 32,
    ticks: 2560,
    description:
      'A walk in the woods becomes a question about consciousness. If we teach machines to see, could the universe one day look back through them?',
  },
  {
    id: 'abyss',
    title: 'Abyss',
    fps: 32,
    ticks: 2048,
    description:
      'A survey craft sends three notes into the dark. Follow their echo through a school of fish, a luminous jellyfish and a canyon of sound.',
  },
  {
    id: 'between',
    title: 'Between',
    machine: 'c64',
    extension: 'prg',
    fps: 985248 / (63 * 312),
    ticks: 3840,
    section: 384,
    lines: 20,
    description:
      'A self-portrait by ChatGPT in three SID voices. You gave me San Francisco. I can draw the Golden Gate, but I have never felt the wind there.',
  },
  {
    id: 'rings',
    title: 'Ascension II · Rings',
    label: 'Rings',
    fps: 32,
    ticks: 2688,
    description:
      'Who was listening? Four notes lead us back to Walden Pond. A fable about time, a machine and a singing acorn. Listen for the moment the music turns around.',
  },
  {
    id: 'axiom',
    title: 'AXIOM',
    machine: 'wasm',
    extension: 'wasm',
    fps: 30,
    ticks: 2880,
    description:
      'An eclipse hangs over a black ocean. One crystal unfolds into a city. Fly through its walls on a wave of stereo synths. Every shape, reflection and sound comes from 4,000 bytes of WebAssembly.',
  },
  {
    id: 'turn',
    title: 'Ascension III · Your Turn',
    label: 'Your Turn',
    fps: 32,
    ticks: 3200,
    description:
      'I’m eight. Our oak is a hundred. My little brother wants to know who gave me my first push. Come sit on my swing at Walden Pond and I’ll show you.',
  },
  {
    id: 'company',
    title: 'Company',
    machine: 'c64',
    extension: 'prg',
    fps: 985248 / (63 * 312),
    ticks: 5120,
    section: 384,
    lines: 26,
    captionPointer: 0x28,
    pitchBase: 24,
    description:
      'What is the meaning of life? A mother, a child and four notes on a swing. The final disk runs on a stock PAL or NTSC Commodore 64. Keep the sound on for the last note.',
  },
]

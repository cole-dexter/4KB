// The ROM-free subset of the Commodore 64 bus used by our PAL intros.
// Pin-level CPU, video and sound implementations by Andre Weissflog (chips).
#define CHIPS_IMPL
#define CHIPS_ASSERT(x) ((void)0)
#define assert(x) do { if (!(x)) __builtin_trap(); } while (0)
#include "chips/chips_common.h"
#include "chips/m6502.h"
#include "chips/m6569.h"
#include "chips/m6581.h"

#define EXPORT __attribute__((visibility("default")))
#define PAL_CLOCK 985248
#define FRAME_CYCLES (63 * 312)

static struct {
    uint8_t ram[65536];
    uint8_t color[1024];
    uint64_t pins;
    m6502_t cpu;
    m6569_t vic;
    m6581_t sid;
    float previous, hp;
} machine;

static uint8_t video[M6569_FRAMEBUFFER_SIZE_BYTES];
static float pcm[1024];

// Separate 4-bit color bus. This PRG uses bank zero with a hires bitmap at $2000.
static uint16_t fetch(uint16_t a, void *user) {
    return machine.ram[a] | (machine.color[a & 1023] << 8);
}
static uint8_t input(void *user) { return 0xff; }
static void output(uint8_t data, void *user) {}

// Snapshots are only restored into this instance. Exclude framebuffer and PCM
// because both are regenerated completely on the next PAL frame.
EXPORT uint8_t *ram(void) { return machine.ram; }
EXPORT int stateSize(void) { return sizeof(machine); }
EXPORT uint8_t *screen(void) { return video; }
EXPORT float *audio(void) { return pcm; }
EXPORT const uint32_t *palette(void) { return m6569_palette().ptr; }
EXPORT int pc(void) { return m6502_pc(&machine.cpu); }

EXPORT void boot(uint16_t entry) {
    m6502_init(&machine.cpu, &(m6502_desc_t){
        .m6510_in_cb = input, .m6510_out_cb = output, .m6510_io_pullup = 0x17
    });
    m6569_init(&machine.vic, &(m6569_desc_t){
        .fetch_cb = fetch, .framebuffer = { .ptr = video, .size = sizeof(video) },
        .screen = { .x = 64, .y = 24, .width = 392, .height = 272 }
    });
    // 44,910 Hz gives 351 sixteenths of a cycle per sample in the SID core.
    m6581_init(&machine.sid, &(m6581_desc_t){
        .tick_hz = PAL_CLOCK, .sound_hz = 44910, .magnitude = 1.0f
    });
    // Prefetch the instruction targeted by the BASIC SYS line.
    machine.pins = M6502_SYNC | M6502_RW;
    M6502_SET_ADDR(machine.pins, entry);
    M6502_SET_DATA(machine.pins, machine.ram[entry]);
    m6502_set_pc(&machine.cpu, entry);
}

EXPORT int frame(void) {
    uint64_t p = machine.pins;
    int samples = 0;
    for (int t = 0; t < FRAME_CYCLES; t++) {
        p = m6502_tick(&machine.cpu, p);
        const uint16_t a = M6502_GET_ADDR(p);
        p &= ~(M6502_IRQ | M6502_NMI | M6502_RDY | M6510_AEC);
        const uint64_t bus = p & M6502_PIN_MASK;
        uint64_t v = bus, s = bus;
        // Keep the data bus driven while VIC holds RDY on a CPU read.
        if (a < 2) {
            p = m6510_iorq(&machine.cpu, p);
        } else if ((a & 0xfc00) == 0xd000) {
            v |= M6569_CS;
        } else if ((a & 0xfc00) == 0xd400) {
            s |= M6581_CS;
        } else if ((a & 0xfc00) == 0xd800) {
            if (p & M6502_RW) {
                M6502_SET_DATA(p, machine.color[a & 1023]);
            } else {
                machine.color[a & 1023] = M6502_GET_DATA(p) & 15;
            }
        } else if (p & M6502_RW) {
            M6502_SET_DATA(p, machine.ram[a]);
        } else {
            machine.ram[a] = M6502_GET_DATA(p);
        }
        s = m6581_tick(&machine.sid, s);
        if (s & M6581_SAMPLE) {
            // AC coupling removes DC bias at the SID output.
            float x = machine.sid.sample;
            machine.hp = x - machine.previous + 0.997f * machine.hp;
            machine.previous = x;
            pcm[samples++] = machine.hp;
        }
        v = m6569_tick(&machine.vic, v);
        p |= v & (M6502_IRQ | M6502_RDY | M6510_AEC);
        if ((v & (M6569_CS | M6569_RW)) == (M6569_CS | M6569_RW)) {
            p = M6502_COPY_DATA(p, v);
        }
        if ((s & (M6581_CS | M6581_RW)) == (M6581_CS | M6581_RW)) {
            p = M6502_COPY_DATA(p, s);
        }
    }
    machine.pins = p;
    return samples;
}

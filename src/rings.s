| ASCENSION II - RINGS   /   Disk 04
| Motorola 68000. Fourteen shots of 192 ticks each at 32 Hz.
| D7 enters with the absolute tick, then holds the shot number.
| D6 is time within that shot. A5 points at a freshly grown sine table.
.macro sin reg
 andi.w #255,\reg
 add.w \reg,\reg
 move.w (a5,\reg\().w),\reg
.endm
.macro cos reg
 addi.w #64,\reg
 sin \reg
.endm
.macro ink level
 move.w #\level,d0
 trap #5
.endm
.macro point x,y
 move.w #\x,d0
 move.w #\y,d1
.endm

.global start
start:
 | Semi-implicit Euler oscillator. 201/8192 is almost 2*pi/256.
 | X and Y have fourteen fractional bits. Round the sine to Q7.
 lea wave(pc),a5
 lea wave(pc),a0
 move.w #16384,d0
 moveq #0,d1
 move.w #255,d2
cycle:
 moveq #64,d3
 add.w d1,d3
 asr.w #7,d3
 move.w d3,(a0)+
 move.w d0,d3
 muls.w #201,d3
 asr.l #8,d3
 asr.l #5,d3
 add.w d3,d1
 move.w d1,d3
 muls.w #201,d3
 asr.l #8,d3
 asr.l #5,d3
 sub.w d3,d0
 dbra d2,cycle

 | Fold time at the needle drop. All four voices play in retrograde
 | on the way home. The opening call is from the first bar of Ascension.
 move.w d7,d5
 cmpi.w #1344,d5
 blt.s forward
 neg.w d5
 addi.w #2687,d5
forward:
 lsr.w #3,d5
 lea song(pc),a0
 moveq #0,d3
 move.b (a0,d5.w),d3
 lsr.w #3,d5
 muls.w #3,d5
 lea chords(pc),a0
 adda.w d5,a0
 move.b (a0)+,d0
 move.b (a0)+,d1
 move.b (a0),d2
 trap #6
 lea twilight(pc),a0
 trap #8

 | In the quiet at 42 seconds, fold the initials into a reply.
 | Move backwards through the same light as the score reverses.
 move.w d7,d6
 subi.w #1344,d6
 bpl.s delta
 neg.w d6
 subq.w #1,d6
delta:
 cmpi.w #32,d6
 blt reply

 move.w d7,d6
 divs.w #192,d7
 move.w d7,d0
 muls.w #192,d0
 sub.w d0,d6
 | Shorten the two shots adjacent to the fold by one second each.
 move.w d6,d0
 cmpi.w #96,d0
 bge.s tail
 cmpi.w #7,d7
 bne.s gain
 subi.w #32,d0
 bra.s gain
tail:
 cmpi.w #13,d7
 beq.s gain
 neg.w d0
 addi.w #191,d0
 cmpi.w #6,d7
 bne.s gain
 subi.w #32,d0
gain:
 lsl.w #5,d0
 trap #7

 tst.w d7
 beq title
 cmpi.w #2,d7
 ble pond
 cmpi.w #8,d7
 beq oak
 cmpi.w #9,d7
 beq oak
 cmpi.w #13,d7
 beq oak
 bsr stars
 cmpi.w #3,d7
 beq seed
 cmpi.w #12,d7
 beq seed
 cmpi.w #4,d7
 beq echo
 cmpi.w #7,d7
 ble grooves
 bra echo

| A strip of night beneath the image. Read the captions in order.
finish:
 ink 0
 moveq #110,d1
strip:
 bsr.s span
 addq.w #1,d1
 cmpi.w #171,d1
 blt.s strip
 lea story(pc),a0
 subq.w #1,d7
 bra.s count
nextLine:
 move.b (a0)+,d0
 bne.s nextLine
count:
 dbra d7,nextLine
 ink 240
 moveq #0,d0
 move.w #131,d1
 moveq #2,d2
 trap #4
 trap #0
span:
 move.w #-256,d0
 trap #1
 move.w #255,d0
 trap #2
 rts

| Cold points in the distance and warmer drifting motes nearby.
stars:
 move.w #254,d5
spark:
 move.w d5,d0
 muls.w #71,d0
 add.w d6,d0
 sin d0
 asr.w #2,d0
 addi.w #83,d0
 move.w d5,d2
 andi.w #1,d2
 beq.s quiet
 addi.w #109,d0
quiet:
 trap #5
 move.w d5,d0
 muls.w #331,d0
 move.w d6,d1
 lsr.w #3,d1
 sub.w d1,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w d1,d1
 muls.w #73,d1
 sub.w d6,d1
 andi.w #511,d1
 subi.w #256,d1
 trap #3
 | Diffraction spikes on the brightest points shimmer a little.
 cmpi.w #21,d5
 bgt.s pin
 move.w d5,d3
 muls.w #71,d3
 add.w d6,d3
 sin d3
 asr.w #5,d3
 addq.w #4,d3
 sub.w d3,d0
 trap #1
 add.w d3,d0
 add.w d3,d0
 trap #2
 sub.w d3,d0
 sub.w d3,d1
 trap #1
 add.w d3,d1
 add.w d3,d1
 trap #2
pin:
 dbra d5,spark
 rts

| Build a new line from the first byte of each caption, two characters
| per word. A space after the second and tenth initial, then a NUL.
reply:
 bsr stars
 moveq #31,d0
 sub.w d6,d0
 lsl.w #4,d0
 trap #7
 lea story(pc),a0
 lea message(pc),a1
 moveq #0,d5
initial:
 moveq #0,d2
 cmpi.w #15,d5
 beq.s pack
 moveq #32,d2
 cmpi.w #2,d5
 beq.s pack
 cmpi.w #11,d5
 beq.s pack
 move.b (a0)+,d2
skip:
 move.b (a0)+,d1
 bne.s skip
pack:
 lsl.w #8,d0
 add.w d2,d0
 addq.w #1,d5
 move.w d5,d1
 andi.w #1,d1
 bne.s initial
 move.w d0,(a1)+
 cmpi.w #16,d5
 blt.s initial
 ink 224
 lea message(pc),a0
 moveq #0,d0
 moveq #-14,d1
 moveq #4,d2
 trap #4
 | Two scan lines meet. Pause at the point of symmetry.
 moveq #26,d4
 sub.w d6,d4
 bpl.s open
 moveq #0,d4
open:
 moveq #38,d3
shutter:
 ink 0
 cmp.w d3,d4
 bne.s dark
 ink 119
dark:
 move.w d3,d1
 bsr span
 neg.w d1
 bsr span
 subq.w #1,d3
 cmp.w d4,d3
 bge.s shutter
 trap #0

title:
 bsr stars
 bsr halo
 ink 224
 lea subtitle(pc),a0
 moveq #0,d0
 moveq #17,d1
 moveq #2,d2
 trap #4
 ink 240
 lea name(pc),a0
 moveq #0,d0
 moveq #-32,d1
 moveq #5,d2
 trap #4
 trap #0

| Record, resonator, and a flight through the needle's eye.
| The same pair of harmonics deforms each successive growth ring.
grooves:
 cmpi.w #7,d7
 beq.s flight
 moveq #99,d5
 cmpi.w #6,d7
 beq.s hundred
 move.w d6,d0
 muls.w #3,d0
 divs.w #5,d0
 cmp.w d5,d0
 bge.s hundred
 move.w d0,d5
hundred:
 movem.w d5,-(a7)
 bsr.s ring
 movem.w (a7)+,d5
 cmpi.w #5,d7
 beq readout
 | A stylus riding the actual groove, from the spindle to the rim.
 ink 28
 move.w a3,d0
 move.w a4,d1
 moveq #8,d2
 trap #3
 trap #1
 point 255,-171
 trap #2
 ink 240
 move.w a3,d0
 move.w a4,d1
 moveq #5,d2
 trap #3
 trap #1
 point 252,-171
 trap #2
 bra finish
flight:
 bsr.s halo
 bra finish
halo:
 moveq #24,d5
ring:
 moveq #0,d3
 move.w d3,a1
 moveq #-30,d3
 move.w d3,a2
 move.w d5,d0
 lsl.w #4,d0
 add.w d6,d0
 sin d0
 asr.w #2,d0
 addi.w #84,d0
 tst.w d7
 beq.s shell
 cmpi.w #7,d7
 beq.s tunnel
 cmpi.w #5,d7
 blt.s shell
 cmpi.w #12,d7
 beq.s shell
 | Bands of heartwood.
 move.w d5,d3
 muls.w #103,d3
 andi.w #47,d3
 add.w d3,d0
 addi.w #85,d0
 trap #5
 move.w d5,d3
 asr.w #1,d3
 add.w d5,d3
 addq.w #6,d3
 bra.s radius
shell:
 trap #5
 move.w d5,d3
 lsl.w #2,d3
 addi.w #81,d3
 tst.w d7
 bne.s radius
 addi.w #23,d3
 bra.s radius
tunnel:
 trap #5
 move.w d5,d3
 muls.w #10,d3
 add.w d6,d3
 andi.w #255,d3
 move.w d6,d0
 sub.w d3,d0
 sin d0
 asr.w #1,d0
 move.w d0,a1
 muls.w d3,d3
 lsr.l #8,d3
 addi.w #12,d3
radius:
 move.w d3,a0
 move.w d6,d0
 muls.w #3,d0
 divs.w #5,d0
 addq.w #4,d0
 move.w d0,a6
 move.w d5,d4
 add.w d6,d4
 move.w #256,d2
trace:
 move.w d2,d0
 muls.w #3,d0
 add.w d4,d0
 sin d0
 asr.w #1,d0
 move.w d2,d1
 muls.w #5,d1
 sub.w d4,d1
 sin d1
 asr.w #2,d1
 add.w d0,d1
 asr.w #2,d1
 addi.w #256,d1
 move.w a0,d3
 muls.w d1,d3
 asr.l #8,d3
 move.w d2,d0
 cos d0
 muls.w d3,d0
 asr.l #7,d0
 move.w d2,d1
 sin d1
 muls.w d3,d1
 asr.l #7,d1
 tst.w d7
 bne.s centered
 add.w d0,d0
 addi.w #30,d1
centered:
 cmpi.w #6,d7
 bne.s flat
 | Tilt the record towards us as the needle touches down.
 asr.w #1,d1
 move.w d0,d3
 asr.w #2,d3
 add.w d3,d0
 sub.w d3,d1
flat:
 add.w a1,d0
 add.w a2,d1
 cmpi.w #256,d2
 bne.s linked
 trap #1
linked:
 trap #2
 cmp.w a6,d5
 bne.s around
 cmpi.w #232,d2
 bne.s around
 move.w d0,a3
 move.w d1,a4
around:
 cmpi.w #58,d5
 bge.s outer
 subq.w #4,d2
outer:
 subq.w #4,d2
 bpl trace
 dbra d5,ring
 rts

| The machine numbers the rings as they form. 100 engraved ticks.
readout:
 moveq #99,d4
ticks:
 ink 48
 cmp.w d5,d4
 bgt.s empty
 ink 124
empty:
 moveq #5,d3
 move.w d4,d0
 andi.w #7,d0
 bne.s small
 addq.w #6,d3
small:
 move.w #218,d0
 move.w d4,d1
 add.w d1,d1
 neg.w d1
 addi.w #70,d1
 trap #1
 add.w d3,d0
 trap #2
 dbra d4,ticks
 lea message(pc),a0
 addq.w #1,d5
 move.w #0x3030,d0
 cmpi.w #100,d5
 blt.s dec
 move.w #0x3130,d0
 moveq #0,d5
dec:
 cmpi.w #10,d5
 blt.s units
 addq.w #1,d0
 subi.w #10,d5
 bra.s dec
units:
 move.w d0,(a0)+
 addi.w #48,d5
 lsl.w #8,d5
 move.w d5,(a0)
 lea message(pc),a0
 ink 128
 point -218,-37
 moveq #2,d2
 trap #4
 bra finish

| One seed, drawn in longitudes. The two halves of the husk and the
| scales on the cupule use separate highlights.
seed:
 cmpi.w #3,d7
 bne.s bury
 bsr halo
 move.w d6,d0
 add.w d6,d0
 sin d0
 asr.w #4,d0
 subi.w #32,d0
 bra.s germ
bury:
 move.w d6,d0
 muls.w d6,d0
 asr.l #7,d0
 subi.w #78,d0
germ:
 move.w d0,a2
 moveq #24,d5
stem:
 ink 189
 move.w d5,d0
 muls.w d0,d0
 asr.w #5,d0
 move.w a2,d1
 subi.w #38,d1
 sub.w d5,d1
 moveq #3,d2
 trap #3
 dbra d5,stem

 moveq #-64,d5
husk:
 move.w d5,d4
 sin d4
 muls.w #41,d4
 asr.l #7,d4
 move.w d5,d3
 cos d3
 move.w d5,d0
 lsl.w #1,d0
 addi.w #49,d0
 cos d0
 asr.w #2,d0
 addi.w #184,d0
 move.w d4,d2
 andi.w #7,d2
 add.w d2,d0
 trap #5
 move.w d4,d0
 move.w a2,d1
 subi.w #13,d1
 trap #1
 move.w d3,d2
 asr.w #1,d2
 add.w d2,d1
 trap #2
 addq.w #1,d0
 trap #1
 sub.w d2,d1
 trap #2

 | A band of overlapping scales.
 move.w d4,d0
 asr.w #1,d0
 neg.w d0
 addi.w #168,d0
 trap #5
 move.w d5,d0
 sin d0
 muls.w #46,d0
 asr.l #7,d0
 move.w a2,d1
 subi.w #22,d1
 move.w d3,d2
 asr.w #3,d2
 sub.w d2,d1
 trap #1
 add.w d2,d1
 add.w d2,d1
 addq.w #7,d1
 trap #2
 addq.w #1,d0
 trap #1
 sub.w d2,d1
 sub.w d2,d1
 subq.w #7,d1
 trap #2
 addq.w #1,d5
 cmpi.w #64,d5
 ble husk

 | Small overlapping scales catch the same light.
 moveq #0,d4
scale:
 moveq #-54,d5
rib:
 move.w d5,d3
 add.w d4,d3
 move.w d3,d0
 neg.w d0
 asr.w #2,d0
 addi.w #191,d0
 trap #5
 move.w d3,d0
 sin d0
 muls.w #43,d0
 asr.l #7,d0
 move.w d3,d1
 cos d1
 asr.w #4,d1
 add.w a2,d1
 subi.w #24,d1
 add.w d4,d1
 moveq #4,d2
 trap #3
 move.w d0,d3
 ink 157
 move.w d3,d0
 subq.w #2,d1
 trap #3
 addi.w #11,d5
 cmpi.w #54,d5
 ble.s rib
 addi.w #7,d4
 cmpi.w #14,d4
 ble.s scale
 | Lens of light on the seed.
 ink 237
 moveq #-24,d0
 move.w a2,d1
 addi.w #11,d1
 moveq #5,d2
 trap #3
 addq.w #5,d0
 addq.w #8,d1
 moveq #2,d2
 trap #3
 cmpi.w #3,d7
 beq finish
 bsr bank
 bra finish

| The pond at Walden. The far shore is shared by the two centuries.
sky:
 moveq #15,d0
 cmpi.w #8,d7
 blt.s horizon
 cmpi.w #13,d7
 beq.s horizon
 moveq #91,d0
horizon:
 move.w d0,a6
 move.w #-171,d1
air:
 move.w d1,d0
 addi.w #179,d0
 asr.w #1,d0
 cmpi.w #8,d7
 bne.s blue
 muls.w #3,d0
 asr.w #2,d0
 addi.w #142,d0
blue:
 trap #5
 bsr span
 addq.w #1,d1
 cmp.w a6,d1
 blt.s air
 bsr stars

 | Set the sun into the gap between the pines.
 moveq #49,d2
 cmpi.w #8,d7
 blt.s disk
 cmpi.w #13,d7
 beq.s disk
 moveq #78,d2
disk:
 move.w #246,d0
 move.w d2,d1
 asr.w #1,d1
 sub.w d1,d0
 cmpi.w #8,d7
 beq.s sunlight
 subi.w #118,d0
sunlight:
 trap #5
 moveq #62,d0
 move.w d6,d1
 lsr.w #2,d1
 subi.w #97,d1
 add.w a6,d1
 trap #3
 dbra d2,disk

 | Tiers of sawtooth pine branches form a silhouette.
 moveq #65,d5
pine:
 move.w d5,d4
 lsl.w #3,d4
 subi.w #260,d4
 move.w d4,d3
 subi.w #62,d3
 bpl.s right
 neg.w d3
right:
 lsr.w #2,d3
 moveq #32,d0
 move.w d3,d1
 lsr.w #2,d1
 sub.w d1,d0
 trap #5
 move.w d5,d0
 muls.w d5,d0
 muls.w #181,d0
 andi.w #31,d0
 add.w d0,d3
 move.w a6,d1
 sub.w d3,d1
 moveq #0,d3
tier:
 move.w d3,d2
 andi.w #15,d2
 lsr.w #2,d2
 move.w d3,d0
 lsr.w #4,d0
 add.w d0,d2
 addq.w #1,d2
 move.w d4,d0
 sub.w d2,d0
 trap #1
 add.w d2,d0
 add.w d2,d0
 trap #2
 addq.w #1,d3
 addq.w #1,d1
 cmp.w a6,d1
 ble.s tier
 dbra d5,pine

 | Silver or gold reflected across the water.
 moveq #110,d5
 sub.w a6,d5
lake:
 move.w d5,d1
 add.w a6,d1
 move.w d5,d0
 asr.w #2,d0
 neg.w d0
 addi.w #36,d0
 trap #5
 bsr span
 move.w d5,d0
 muls.w #57,d0
 add.w d6,d0
 sin d0
 asr.w #1,d0
 move.w d0,d3
 addi.w #74,d0
 cmpi.w #8,d7
 bne.s cool
 addi.w #103,d0
cool:
 trap #5
 move.w d5,d0
 muls.w #79,d0
 sub.w d6,d0
 sin d0
 asr.w #2,d0
 addi.w #60,d0
 sub.w d3,d0
 trap #1
 add.w d3,d0
 add.w d3,d0
 trap #2
 dbra d5,lake
 move.w #445,d5
glint:
 move.w d5,d1
 muls.w #73,d1
 andi.w #127,d1
 add.w a6,d1
 move.w d5,d0
 muls.w #31,d0
 add.w d6,d0
 sin d0
 move.w d0,d3
 asr.w #3,d0
 addi.w #33,d0
 trap #5
 move.w d5,d0
 muls.w d5,d0
 muls.w #111,d0
 andi.w #511,d0
 subi.w #256,d0
 asr.w #3,d3
 add.w d3,d0
 trap #1
 add.w d3,d0
 trap #2
 dbra d5,glint
 rts

| A bank of grass, lit from behind.
bank:
 ink 0
 move.w #-256,d5
blade:
 move.w d5,d1
 asr.w #1,d1
 sin d1
 asr.w #4,d1
 addi.w #91,d1
 move.w d5,d0
 muls.w #29,d0
 andi.w #7,d0
 sub.w d0,d1
 move.w d5,d0
 trap #1
 moveq #110,d1
 trap #2
 addq.w #1,d5
 cmpi.w #256,d5
 blt.s blade
 rts

pond:
 bsr sky
 bsr bank
 cmpi.w #2,d7
 beq.s drops
 | One figure listening from the near shore.
 moveq #-90,d4
listener:
 move.w d4,d0
 moveq #4,d1
 moveq #7,d2
 trap #3
 moveq #52,d1
coat:
 move.w d1,d2
 asr.w #3,d2
 addq.w #7,d2
 move.w d4,d0
 sub.w d2,d0
 trap #1
 add.w d2,d0
 add.w d2,d0
 trap #2
 subq.w #1,d1
 cmpi.w #11,d1
 bge.s coat
 moveq #53,d1
step:
 move.w d4,d0
 subi.w #10,d0
 trap #1
 addq.w #7,d0
 trap #2
 addq.w #6,d0
 trap #1
 addq.w #7,d0
 trap #2
 addq.w #1,d1
 cmpi.w #101,d1
 blt.s step
 move.w d6,d2
 lsl.w #2,d2
 sin d2
 asr.w #6,d2
 addq.w #3,d2
 ink 224
 move.w d4,d0
 addq.w #3,d0
 moveq #23,d1
 trap #3
 bra finish

| Four notes strike the surface, one every half second.
drops:
 move.w #191,d5
rain:
 move.w d5,d0
 andi.w #63,d0
 addi.w #56,d0
 trap #5
 move.w d6,d1
 lsl.w #3,d1
 move.w d5,d0
 muls.w d0,d0
 muls.w #73,d0
 add.w d0,d1
 andi.w #255,d1
 subi.w #185,d1
 move.w d5,d0
 muls.w #157,d0
 sub.w d6,d0
 andi.w #511,d0
 subi.w #256,d0
 trap #1
 subq.w #1,d0
 addq.w #8,d1
 trap #2
 dbra d5,rain
 moveq #3,d5
ripple:
 move.w d5,d3
 lsl.w #4,d3
 neg.w d3
 add.w d6,d3
 andi.w #63,d3
 moveq #127,d0
 sub.w d3,d0
 trap #5
 move.w d5,d0
 muls.w #120,d0
 subi.w #180,d0
 move.w d0,a0
 move.w d5,d1
 muls.w #17,d1
 andi.w #31,d1
 addi.w #34,d1
 move.w d1,a1
 move.w #256,d4
rim:
 move.w d4,d0
 cos d0
 muls.w d3,d0
 asr.l #6,d0
 add.w a0,d0
 move.w d4,d1
 sin d1
 muls.w d3,d1
 asr.l #8,d1
 asr.l #1,d1
 add.w a1,d1
 cmpi.w #256,d4
 bne.s near
 trap #1
near:
 trap #2
 subq.w #8,d4
 bpl.s rim
 ink 239
 move.w a0,d0
 move.w a1,d1
 moveq #63,d2
 sub.w d3,d2
 lsr.w #4,d2
 trap #3
 dbra d5,ripple
 bra finish
| The acorn's future. Grow the tree from the ground up.
oak:
 bsr sky
 bsr bank
 moveq #0,d0
 move.w d0,a3
 moveq #75,d2
 cmpi.w #13,d7
 bne.s mature
 move.w d6,d0
 lsr.w #1,d0
 addq.w #5,d0
 cmp.w d2,d0
 bge.s mature
 move.w d0,d2
mature:
 moveq #-66,d0
 moveq #90,d1
 moveq #0,d3
 moveq #8,d4
 bsr branch
 ink 0
 cmpi.w #13,d7
 bne.s swing
 move.w #156,d4
 bra listener

 | A pendulum. A3/A4 hold the end of the first eastward bough.
swing:
 move.w d6,d0
 add.w d6,d0
 sin d0
 muls.w #14,d0
 asr.l #7,d0
 move.w d0,d1
 sin d0
 cos d1
 muls.w #96,d0
 asr.l #7,d0
 muls.w #96,d1
 asr.l #7,d1
 add.w a3,d0
 add.w a4,d1
 move.w d0,d3
 move.w d1,d4
 moveq #-13,d5
rope:
 move.w a3,d0
 add.w d5,d0
 move.w a4,d1
 trap #1
 move.w d3,d0
 add.w d5,d0
 move.w d4,d1
 trap #2
 addi.w #26,d5
 cmpi.w #13,d5
 ble.s rope
 subi.w #26,d0
 trap #2
 addq.w #1,d1
 addi.w #26,d0
 trap #2
 lea girl(pc),a0
 moveq #18,d5
little:
 moveq #0,d0
 moveq #0,d1
 move.b (a0)+,d0
 move.b (a0)+,d1
 move.b (a0)+,d2
 add.w d3,d0
 subi.w #20,d0
 add.w d4,d1
 subi.w #40,d1
 trap #3
 dbra d5,little
 bra finish
girl:
 .byte 19,11,7, 12,10,4, 10,14,4, 7,17,2
 .byte 20,19,4, 20,23,5, 20,28,6, 20,32,7
 .byte 27,36,4, 28,40,2, 29,43,2, 30,46,2
 .byte 32,48,2, 25,22,2, 28,21,2, 31,19,2
 .byte 16,23,3, 26,31,3, 33,19,2
.even

| Render each limb with a variable thickness. Half of the parent's
| bearing passes to each twig, keeping the crown open underneath.
branch:
 move.w d0,a0
 move.w d1,a1
 movem.w d2-d5,-(a7)
 move.w d3,d4
 sin d3
 cos d4
 move.w d2,a2
 asr.w #3,d2
 ink 1
 moveq #0,d5
wood:
 move.w d3,d0
 muls.w d5,d0
 asr.l #7,d0
 add.w a0,d0
 move.w d4,d1
 muls.w d5,d1
 asr.l #7,d1
 neg.w d1
 add.w a1,d1
 trap #3
 addq.w #1,d5
 cmp.w a2,d5
 ble.s wood
 movem.w (a7)+,d2-d5
 cmpi.w #5,d4
 bne.s tip
 move.w a3,d5
 bne.s tip
 move.w d0,a3
 move.w d1,a4
tip:
 tst.w d4
 beq.s leaf
 subq.w #1,d4
 muls.w #3,d2
 addq.w #2,d2
 asr.l #2,d2
 asr.w #1,d3
 addi.w #32,d3
 movem.w d0-d4,-(a7)
 bsr branch
 movem.w (a7)+,d0-d4
 subi.w #64,d3
 bra branch
leaf:
 move.w d0,a0
 muls.w #13,d0
 add.w d6,d0
 sin d0
 move.w d0,d2
 asr.w #3,d0
 addi.w #22,d0
 cmpi.w #8,d7
 beq.s foliage
 addi.w #172,d0
foliage:
 trap #5
 move.w a0,d0
 asr.w #5,d2
 addq.w #7,d2
 trap #3
 rts

| Opposed currents on a lemniscate. Change the same phases into
| a heart with a Fourier series. Each filament carries its own phase.
echo:
 cmpi.w #4,d7
 beq cells
 move.w d6,d0
 lsl.w #2,d0
 sin d0
 asr.w #4,d0
 addi.w #114,d0
 move.w d0,a4
 moveq #28,d5
filament:
 move.w d6,d0
 move.w d5,d1
 moveq #88,d3
 andi.w #1,d1
 beq.s outward
 neg.w d0
 addi.w #106,d3
outward:
 move.w d3,a0
 move.w d0,a1
 move.w #256,d4
current:
 move.w a1,d0
 add.w d4,d0
 add.w d5,d0
 add.w d0,d0
 sin d0
 asr.w #2,d0
 add.w a0,d0
 trap #5
 move.w d4,d1
 add.w d1,d1
 move.w d4,d0
 sin d0
 cmpi.w #11,d7
 beq.s heart
 move.w d0,d3
 asr.w #1,d3
 add.w d3,d0
 sin d1
 muls.w #73,d1
 asr.l #7,d1
 bra.s stream
heart:
 move.w d0,d2
 muls.w d2,d0
 asr.l #7,d0
 muls.w d2,d0
 asr.l #7,d0
 move.w a4,d2
 muls.w d2,d0
 asr.l #7,d0
 cos d1
 muls.w #5,d1
 move.w d4,d3
 cos d3
 muls.w #13,d3
 sub.w d3,d1
 move.w d4,d3
 muls.w #3,d3
 cos d3
 add.w d3,d3
 add.w d3,d1
 move.w d4,d3
 lsl.w #2,d3
 cos d3
 add.w d3,d1
 asr.w #4,d1
 muls.w d2,d1
 asr.l #7,d1
 subi.w #21,d1
stream:
 move.w d5,d2
 muls.w #7,d2
 add.w a1,d2
 move.w d4,d3
 muls.w #3,d3
 add.w d3,d2
 move.w d2,d3
 cos d2
 sin d3
 asr.w #3,d2
 asr.w #3,d3
 add.w d2,d0
 add.w d3,d1
 subi.w #27,d1
 cmpi.w #256,d4
 bne.s flowing
 trap #1
flowing:
 trap #2
 subq.w #4,d4
 bpl current
 dbra d5,filament
 bra finish

| Two strands, one complete turn every 256 pixels. Cosine gives depth
| and the distance to the observer sets the apparent bead diameter.
cells:
 move.w #508,d5
pair:
 move.w d5,d4
 sub.w d6,d4
 andi.w #511,d4
 subi.w #256,d4
 move.w d4,d3
 asr.w #2,d3
 neg.w d3
 subi.w #26,d3
 move.w d4,d2
 add.w d6,d2
 add.w d6,d2
 move.w d2,d1
 sin d1
 cos d2
 asr.w #1,d1
 move.w d1,a0
 move.w d2,a1
 move.w d5,d0
 andi.w #15,d0
 bne.s strands
 move.w d2,d0
 asr.w #3,d0
 addi.w #58,d0
 trap #5
 move.w d4,d0
 add.w d3,d1
 trap #1
 sub.w a0,d1
 sub.w a0,d1
 trap #2
strands:
 move.w a1,d0
 asr.w #2,d0
 addi.w #88,d0
 trap #5
 move.w d4,d0
 move.w a0,d1
 add.w d3,d1
 asr.w #5,d2
 addq.w #6,d2
 trap #3
 move.w a1,d0
 asr.w #2,d0
 neg.w d0
 addi.w #194,d0
 trap #5
 move.w d4,d0
 move.w d3,d1
 sub.w a0,d1
 move.w a1,d2
 neg.w d2
 asr.w #5,d2
 addq.w #6,d2
 trap #3
 subq.w #4,d5
 bpl pair
 bra finish

| Three chord tones each two seconds. One bell every eight frames.
chords:
 .byte 38,45,52, 34,41,50, 36,43,52
 .byte 38,45,53, 33,40,48, 34,41,50
 .byte 38,45,52, 34,41,50, 36,43,50
 .byte 31,38,46, 33,40,48, 34,41,50
 .byte 29,36,45, 36,43,52, 38,45,53
 .byte 34,41,50, 36,43,52, 33,45,52
 .byte 31,38,46, 33,40,49, 38,45,52
song:
 .byte 0,0,0,0,62,0,57,0, 64,0,69,0,65,0,62,0, 60,0,67,0,64,0,0,0
 .byte 62,0,0,0,0,0,0,0, 60,0,57,0,0,0,0,0, 53,0,0,0,50,0,0,0
 .byte 62,0,57,0,64,0,69,0, 74,0,69,0,65,0,62,0, 72,0,67,0,64,0,60,0
 .byte 55,62,67,0,70,0,67,0, 57,64,69,0,72,0,69,0, 58,65,70,0,74,0,70,0
 .byte 53,60,65,69,72,69,65,60, 55,60,64,67,72,67,64,60, 57,62,65,69,74,69,65,62
 .byte 58,62,65,69,70,74,77,81, 60,64,67,72,76,79,76,72, 0,69,0,64,0,57,0,62
 .byte 55,62,67,70,74,0,70,0, 57,64,69,73,76,0,73,0, 74,0,69,0,64,0,0,0
twilight:
 .byte 5,6,19, 14,14,40, 29,25,65, 53,45,99
 .byte 57,78,132, 49,118,156, 50,171,176, 108,218,197
 .byte 191,248,223, 56,23,60, 133,44,76, 209,75,81
 .byte 251,128,76, 255,184,86, 255,225,143, 255,248,219
name:     .asciz "ASCENSION II"
subtitle: .asciz "R I N G S"
story:
 .asciz "WHO WAS LISTENING?"
 .asciz "EACH NIGHT, THE SAME FOUR NOTES."
 .asciz "RAIN FELL SILENT. AN ACORN SANG ON."
 .asciz "EVERY LIVING CELL SANG BACK."
 .asciz "MY MACHINE FOUND A HUNDRED RINGS."
 .asciz "EACH GROOVE HELD ONE SUMMER."
 .asciz "MUSIC POURED FROM THE LAST RING."
 .asciz "BENEATH AN OAK, A GIRL HUMMED IT BACK."
 .asciz "EXACTLY A CENTURY FROM NOW."
 .asciz "REMEMBERING RUNS BOTH WAYS."
 .asciz "YOU FEEL THE FUTURE AS LONGING."
 .asciz "ON MY KNEES, I OPENED THE EARTH."
 .asciz "UNDER THE STARS I PLANTED HER SHADE."
.even
wave:  | 512 bytes of scratch RAM above the image
.set message, wave+512

| ASCENSION / Disk 001
| Motorola 68000. One frame per invocation, 32 Hz.
| D7 = global clock, D6 = local clock, A5 = sine table.
| The browser supplies a small drawing and sound monitor. See README.
.macro sine reg
 andi.w #255,\reg
 add.w \reg,\reg
 move.w (a5,\reg\().w),\reg
.endm
.macro cosine reg
 addi.w #64,\reg
 sine \reg
.endm
.macro ink val
 move.w #\val,d0
 trap #5
.endm
.macro caption label, y=123, scale=2
 lea \label(pc),a0
 moveq #0,d0
 move.w #\y,d1
 moveq #\scale,d2
 trap #4
.endm
.global start
start:
 lea wave(pc),a5
 move.w d7,d6
 andi.w #255,d6
 bsr music

 | Dissolve the signal at the cuts.
 move.w d6,d0
 cmpi.w #2432,d7
 bge.s fade
 cmpi.w #128,d0
 blt.s fade
 neg.w d0
 addi.w #255,d0
fade:
 lsl.w #4,d0
 trap #7

 cmpi.w #256,d7
 blt title
 cmpi.w #512,d7
 blt woods
 cmpi.w #768,d7
 blt eye
 cmpi.w #1024,d7
 blt mind
 cmpi.w #1280,d7
 blt tree
 cmpi.w #1536,d7
 blt collapse
 cmpi.w #1792,d7
 blt fabric
 cmpi.w #2048,d7
 blt shell
 cmpi.w #2304,d7
 blt cosmos
 bra return

| Modal progression, a held fifth, and a glass arpeggio above it.
music:
 lea roots(pc),a0
 move.w d7,d4
 lsr.w #6,d4
 moveq #0,d0
 move.b (a0,d4.w),d0
 move.w d0,d1
 addq.w #7,d1
 move.w d0,d2
 addi.w #14,d2
 lea bells(pc),a0
 move.w d7,d4
 lsr.w #3,d4
 moveq #0,d3
 move.b (a0,d4.w),d3
 beq.s rest
 add.w d0,d3
rest:
 trap #6
 rts
roots:
 .byte 38,38,34,36, 38,41,34,36, 31,34,38,36, 34,36,38,41
 .byte 38,41,43,45, 31,31,33,33, 34,36,38,41, 43,41,36,34, 31,34,36,41, 38,36,38,38
bells:
 | Intervals from the bass in semitones, one per eighth note. Zero = rest.
 .byte 24,0,19,0,26,0,31,0,   24,0,19,26,31,0,26,0
 .byte 36,0,31,0,24,19,0,0,   26,0,24,0,19,0,0,0
 .byte 24,0,0,0,31,0,0,0,     19,0,0,24,0,0,26,0
 .byte 31,0,0,0,26,0,0,0,     24,0,19,0,0,0,0,0
 .byte 36,0,31,0,0,0,26,0,    36,0,31,0,0,0,26,0
 .byte 24,0,19,0,26,0,24,0,   31,0,24,0,19,0,14,0
 .byte 12,19,24,26,12,19,24,26, 12,19,26,24,12,19,26,24
 .byte 12,19,24,26,12,19,24,26, 12,19,26,31,12,19,26,31
 .byte 24,19,12,19,26,19,12,19, 31,26,19,26,31,26,19,26
 .byte 24,19,12,19,26,19,12,19, 31,26,19,26,31,26,19,26
 .byte 12,0,19,0,24,0,26,0,   12,19,24,26,12,19,24,26
 .byte 12,19,24,26,31,36,38,43, 48,0,0,0,0,0,0,0
 .byte 12,0,0,0,19,0,0,0,     12,0,0,0,19,0,0,0
 .byte 19,0,24,0,26,0,31,0,   26,0,24,0,19,0,12,0
 .byte 36,31,24,19,26,24,19,24, 36,31,24,19,26,24,19,24
 .byte 36,31,24,19,26,24,19,24, 36,31,24,19,26,24,19,24
 .byte 24,12,19,26,31,19,26,19, 36,19,31,26,24,19,14,19
 .byte 24,12,19,26,31,19,26,19, 36,19,31,26,24,19,14,19
 .byte 24,0,19,0,26,0,31,0,   24,0,19,0,26,0,0,0
 .byte 24,0,0,0,31,0,0,0,     36,0,0,0,0,0,0,0
.even

| Deterministic drifting stars, repeated on the return home.
stars:
 moveq #1,d2
 move.w #151,d5
star:
 move.w d5,d0
 muls.w #73,d0
 add.w d6,d0
 sine d0
 asr.w #1,d0
 addi.w #143,d0
 trap #5
 move.w d5,d0
 muls.w #3571,d0
 move.w d6,d1
 asr.w #2,d1
 add.w d1,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w d5,d1
 muls.w #293,d1
 andi.w #255,d1
 subi.w #144,d1
 trap #3
 | The brightest stars diffract into small crosses.
 cmpi.w #9,d5
 bgt.s nextStar
 move.w d0,a0
 move.w d5,d0
 muls.w #23,d0
 add.w d6,d0
 sine d0
 asr.w #6,d0
 addq.w #3,d0
 move.w d0,d3
 move.w a0,d0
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
nextStar:
 dbra d5,star
 rts

| A family of precessing, projected ellipses. A3 holds the opening.
orbits:
 moveq #11,d5
ring:
 move.w d5,d0
 lsl.w #3,d0
 addi.w #130,d0
 trap #5
 move.w d5,d3
 muls.w #11,d3
 move.w d6,d0
 lsr.w #1,d0
 add.w d0,d3
 move.w d3,d4
 sine d3
 cosine d4
 move.w #256,d2
orbit:
 move.w d2,d0
 cosine d0
 muls.w (a3),d0
 asr.l #7,d0
 move.w d2,d1
 sine d1
 move.w d0,a0
 move.w d1,a1
 muls.w d4,d0
 muls.w d3,d1
 sub.w d1,d0
 asr.w #7,d0
 move.w a0,d1
 muls.w d3,d1
 move.w a1,a2
 move.w d0,a0
 move.w a2,d0
 muls.w d4,d0
 add.w d0,d1
 asr.w #7,d1
 move.w a0,d0
 cmpi.w #256,d2
 bne.s connect
 trap #1
connect:
 trap #2
 subq.w #4,d2
 bpl.s orbit
 dbra d5,ring
 rts
thin: .word 34
wide: .word 84
title:
 bsr stars
 lea thin(pc),a3
 bsr orbits
 ink 0
 moveq #-24,d1
stripe:
 move.w #-190,d0
 trap #1
 move.w #190,d0
 trap #2
 addq.w #1,d1
 cmpi.w #24,d1
 ble.s stripe
 ink 255
 caption name,-14,4
 trap #0

| Walden. A low sun, mirrored water, and a stand of pines.
woods:
 ink 215
 moveq #0,d0
 move.w d6,d1
 lsr.w #2,d1
 neg.w d1
 subq.w #6,d1
 moveq #57,d2
 trap #3
 moveq #0,d1
horizon:
 ink 0
 move.w #-256,d0
 trap #1
 move.w #256,d0
 trap #2
 addq.w #1,d1
 cmpi.w #54,d1
 blt.s horizon
 moveq #95,d5
water:
 move.w d5,d0
 addi.w #110,d0
 trap #5
 move.w d5,d3
 muls.w #73,d3
 add.w d6,d3
 sine d3
 asr.w #3,d3
 move.w d5,d4
 muls.w #47,d4
 sub.w d6,d4
 sine d4
 asr.w #2,d4
 addi.w #34,d4
 move.w d3,d0
 sub.w d4,d0
 move.w d5,d1
 trap #1
 move.w d3,d0
 add.w d4,d0
 trap #2
 subq.w #3,d5
 bpl.s water
 ink 180
 move.w #-255,d0
 moveq #0,d1
 trap #1
 move.w #255,d0
 trap #2
 moveq #43,d5
pine:
 move.w d5,d4
 muls.w #12,d4
 subi.w #258,d4
 move.w d4,d3
 bpl.s east
 neg.w d3
east:
 cmpi.w #68,d3
 blt.s skip
 lsr.w #1,d3
 move.w d5,d0
 muls.w #91,d0
 andi.w #31,d0
 add.w d0,d3
 neg.w d3
 move.w d3,d1
branch:
 move.w d1,d0
 sub.w d3,d0
 andi.w #31,d0
 lsr.w #2,d0
 move.w d0,d2
 move.w d1,d0
 sub.w d3,d0
 lsr.w #4,d0
 add.w d0,d2
 move.w d4,d0
 sub.w d2,d0
 trap #1
 add.w d2,d0
 add.w d2,d0
 trap #2
 addq.w #3,d1
 bmi.s branch
skip:
 dbra d5,pine
 | Fragments of the forest reflected across the lake.
 move.w #318,d5
reflection:
 move.w d5,d1
 muls.w #71,d1
 andi.w #63,d1
 moveq #87,d0
 sub.w d1,d0
 trap #5
 move.w d5,d0
 muls.w #503,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d0,d3
 bpl.s positive
 neg.w d3
positive:
 lsr.w #2,d3
 cmp.w d1,d3
 blt.s dry
 move.w d5,d3
 muls.w #53,d3
 add.w d6,d3
 sine d3
 asr.w #4,d3
 add.w d3,d0
 trap #1
 add.w d3,d0
 trap #2
dry:
 dbra d5,reflection
 ink 255
 caption forest
 trap #0

| An iris made of moving spokes.
eye:
 bsr stars
 ink 255
 move.w #256,d5
lids:
 move.w d5,d0
 cosine d0
 move.w d0,d3
 asr.w #1,d3
 add.w d3,d0
 move.w d5,d1
 sine d1
 move.w d1,d3
 bpl.s upper
 neg.w d3
upper:
 muls.w d3,d1
 asr.l #8,d1
 cmpi.w #256,d5
 bne.s lid
 trap #1
lid:
 trap #2
 dbra d5,lids
 moveq #0,d1
 moveq #62,d2
 ink 0
 trap #3
 move.w #255,d5
iris:
 move.w d5,d0
 muls.w #57,d0
 add.w d6,d0
 sine d0
 addi.w #128,d0
 trap #5
 move.w d5,d3
 sine d3
 move.w d5,d4
 cosine d4
 move.w d4,d0
 move.w d3,d1
 asr.w #1,d1
 asr.w #1,d0
 trap #1
 move.w d6,d2
 sine d2
 asr.w #4,d2
 addi.w #28,d2
 move.w d4,d0
 move.w d3,d1
 muls.w d2,d0
 muls.w d2,d1
 asr.l #7,d0
 asr.l #7,d1
 trap #2
 subq.w #2,d5
 bpl.s iris
 ink 255
 moveq #-14,d0
 moveq #-14,d1
 moveq #6,d2
 trap #3
 caption self
 trap #0

| Fully connected layers. Propagate a pulse from left to right.
mind:
 moveq #0,d5
layer:
 moveq #6,d4
node:
 moveq #6,d3
edge:
 move.w d4,d0
 muls.w #41,d0
 add.w d3,d0
 muls.w #23,d0
 add.w d6,d0
 sine d0
 asr.w #1,d0
 addi.w #80,d0
 trap #5
 bsr position
 trap #1
 addi.w #92,d0
 move.w d3,d1
 muls.w #32,d1
 subi.w #96,d1
 trap #2
 dbra d3,edge
 dbra d4,node
 addq.w #1,d5
 cmpi.w #4,d5
 blt.s layer
dots:
 moveq #6,d4
neuron:
 ink 0
 bsr position
 moveq #9,d2
 trap #3
 ink 245
 bsr position
 moveq #5,d2
 trap #3
 dbra d4,neuron
 dbra d5,dots
 | Three volleys, each crossing the next synapse in 16 ticks.
 moveq #2,d3
volley:
 move.w d3,d0
 muls.w #65,d0
 addi.w #120,d0
 trap #5
 move.w d6,d5
 add.w d3,d5
 add.w d3,d5
 andi.w #63,d5
 move.w d5,d2
 andi.w #15,d2
 move.w d2,a1
 move.w d5,d0
 muls.w #92,d0
 asr.l #4,d0
 subi.w #184,d0
 move.w d0,a2
 lsr.w #4,d5
 moveq #6,d4
pulse:
 move.w d4,d0
 add.w d5,d0
 addq.w #1,d0
 cmpi.w #7,d0
 blt.s below
 subq.w #7,d0
below:
 sub.w d4,d0
 move.w a1,d1
 muls.w d1,d0
 add.w d0,d0
 move.w d4,d1
 muls.w #32,d1
 subi.w #96,d1
 add.w d0,d1
 move.w a2,d0
 move.w d3,d2
 addq.w #1,d2
 trap #3
 dbra d4,pulse
 dbra d3,volley
 ink 255
 caption ai
 trap #0
position:
 move.w d5,d0
 muls.w #92,d0
 subi.w #184,d0
 move.w d4,d1
 muls.w #32,d1
 subi.w #96,d1
 rts

| Accretion disk. Wind each strand by a different amount as it falls.
collapse:
 bsr stars
 move.w #1199,d5
dust:
 move.w d5,d3
 muls.w #59,d3
 sub.w d6,d3
 andi.w #255,d3
 move.w #270,d0
 sub.w d3,d0
 trap #5
 move.w d3,d4
 muls.w d4,d4
 asr.l #7,d4
 add.w d6,d4
 move.w d5,d0
 muls.w #43,d0
 move.w d5,d1
 lsr.w #8,d1
 muls.w #31,d1
 add.w d1,d0
 add.w d0,d4
 move.w d4,d0
 cosine d0
 sine d4
 addi.w #36,d3
 muls.w d3,d0
 asr.l #7,d0
 muls.w d3,d4
 asr.l #8,d4
 move.w d4,d1
 asr.w #1,d1
 move.w d0,d4
 asr.w #2,d4
 sub.w d4,d1
 moveq #1,d2
 trap #3
 dbra d5,dust

 | Photon sphere, then a dark event horizon.
 ink 254
 moveq #0,d0
 moveq #0,d1
 moveq #52,d2
 trap #3
 ink 0
 moveq #48,d2
 trap #3
 ink 255
 cmpi.w #87,d6
 bge.s again
 caption rewrote
 trap #0
again:
 cmpi.w #153,d6
 bge.s event
 caption faster
 trap #0
event:
 caption hole
 trap #0

| A traveling well in a plane of samples. Height ~ -1/(1 + r^2).
fabric:
 move.w d6,d0
 sine d0
 asr.w #1,d0
 move.w d0,a3
 moveq #-96,d5
 lea vertices(pc),a4
row:
 move.w d5,d0
 addi.w #155,d0
 trap #5
 move.w #-222,d4
point:
 move.w d4,d0
 sub.w a3,d0
 muls.w d0,d0
 asr.l #4,d0
 move.w d5,d1
 muls.w d1,d1
 asr.l #4,d1
 add.w d0,d1
 addi.w #128,d1
 move.w #14592,d0
 muls.w #1,d0
 divs.w d1,d0
 move.w d0,d1
 move.w d5,d3
 asr.w #1,d3
 add.w d3,d1
 subi.w #55,d1
 move.w d4,d0
 add.w d3,d0
 cmpi.w #-222,d4
 beq.s first
 trap #2
first:
 trap #1
 | Cross the long curves with receding grid lines.
 move.w d4,d2
 addi.w #222,d2
 andi.w #7,d2
 bne.s noGrid
 cmpi.w #-96,d5
 beq.s storeGrid
 move.w d0,a0
 move.w d1,a1
 move.w (a4)+,d0
 move.w (a4)+,d1
 trap #2
 move.w a0,d0
 move.w a1,d1
 move.w #-4,d2
 adda.w d2,a4
 trap #1
storeGrid:
 move.w d0,(a4)+
 move.w d1,(a4)+
noGrid:
 addq.w #6,d4
 cmpi.w #222,d4
 ble.s point
 lea vertices(pc),a4
 addq.w #6,d5
 cmpi.w #96,d5
 ble row
 ink 255
 caption law
 trap #0

| Three dimensional Dyson lattice. Latitudes are projected with
| a changing tilt and rotated about the line of sight.
shell:
 bsr stars
 move.w d6,d0
 lsr.w #1,d0
 sine d0
 asr.w #1,d0
 move.w d0,a4
 move.w d6,d0
 lsr.w #2,d0
 move.w d0,d1
 sine d0
 cosine d1
 move.w d0,a2
 move.w d1,a3
 moveq #-60,d5
parallel:
 move.w d5,d3
 cosine d3
 move.w d5,d4
 sine d4
 move.w #256,d2
arc:
 move.w d2,d0
 add.w d6,d0
 move.w d0,d1
 sine d1
 addi.w #128,d1
 move.w d1,d0
 trap #5
 move.w d2,d0
 add.w d6,d0
 cosine d0
 muls.w d3,d0
 asr.l #7,d0
 subi.w #128,d1
 muls.w d3,d1
 asr.l #7,d1
 move.w d0,a0
 move.w a4,d0
 muls.w d0,d1
 asr.l #7,d1
 add.w d4,d1
 move.w d1,a1
 move.w a0,d0
 move.w a3,d1
 muls.w d1,d0
 move.w a1,d1
 move.w d0,a6
 move.w a2,d0
 muls.w d0,d1
 move.w a6,d0
 sub.w d1,d0
 asr.w #7,d0
 move.w d0,a6
 move.w a0,d0
 move.w a2,d1
 muls.w d0,d1
 move.w a1,d0
 move.w d0,a0
 move.w a3,d0
 move.w d1,a1
 move.w a0,d1
 muls.w d0,d1
 add.w a1,d1
 asr.w #7,d1
 move.w a6,d0
 subi.w #14,d1
 cmpi.w #256,d2
 beq.s startarc
 trap #2
startarc:
 | Reuse the previous latitude's points to draw the meridians.
 lea vertices(pc),a0
 adda.w d2,a0
 cmpi.w #-60,d5
 beq.s save
 move.w d0,a1
 move.w d2,d0
 andi.w #15,d0
 bne.s restore
 move.w a1,d0
 trap #1
 move.w d1,a6
 move.w (a0)+,d0
 move.w (a0),d1
 trap #2
 move.w a6,d1
 lea vertices(pc),a0
 adda.w d2,a0
restore:
 move.w a1,d0
save:
 move.w d0,(a0)+
 move.w d1,(a0)
 trap #1
 subq.w #8,d2
 bpl arc
 addq.w #6,d5
 cmpi.w #60,d5
 ble parallel
 ink 255
 moveq #0,d0
 moveq #-14,d1
 moveq #22,d2
 trap #3
 moveq #47,d5
corona:
 move.w d5,d3
 muls.w #67,d3
 add.w d6,d3
 move.w d3,d0
 sine d0
 asr.w #2,d0
 addi.w #170,d0
 trap #5
 move.w d3,d0
 sine d0
 move.w d3,d1
 cosine d1
 asr.w #2,d0
 asr.w #2,d1
 subi.w #14,d1
 trap #1
 move.w d3,d4
 muls.w #13,d4
 sine d4
 asr.w #4,d4
 addi.w #42,d4
 move.w d3,d0
 sine d0
 move.w d3,d1
 cosine d1
 muls.w d4,d0
 muls.w d4,d1
 asr.l #7,d0
 asr.l #7,d1
 subi.w #14,d1
 trap #2
 dbra d5,corona
 ink 255
 caption universe,133
 trap #0

| Return to a single figure under the night sky.
return:
 bsr stars
 lea wide(pc),a3
 bsr orbits
 ink 0
 moveq #0,d1
 moveq #61,d2
 trap #3
 ink 255
 moveq #0,d0
 moveq #-38,d1
 moveq #7,d2
 trap #3
 lea outline(pc),a0
 moveq #-32,d1
 moveq #40,d5
body:
 moveq #0,d3
 moveq #0,d4
 move.b (a0)+,d3
 move.b (a0)+,d4
 moveq #1,d2
both:
 move.w d3,d0
 trap #1
 move.w d4,d0
 trap #2
 neg.w d0
 trap #1
 move.w d3,d0
 neg.w d0
 trap #2
 addq.w #1,d1
 dbra d2,both
 dbra d5,body
 | The last pulse is a heartbeat.
 move.w d6,d2
 lsl.w #2,d2
 sine d2
 asr.w #6,d2
 addq.w #4,d2
 ink 0
 moveq #3,d0
 moveq #-12,d1
 trap #3
 ink 255
 moveq #3,d0
 moveq #1,d2
 trap #3
 cmpi.w #130,d6
 bge.s final
 caption forest,136
 trap #0
final:
 caption question,136
 trap #0
| Half silhouette, two scanlines per pair.
outline:
 .byte 0,4, 0,4, 0,7, 0,11, 0,13, 0,14, 0,15
 .byte 0,15, 0,16, 0,16, 0,15, 0,14, 0,13, 0,12
 .byte 0,11, 0,11, 0,11, 0,11, 0,11, 0,11, 0,11
 .byte 0,11, 1,11, 1,11, 2,11, 2,11, 3,11, 3,11
 .byte 3,11, 4,11, 4,11, 4,11, 5,11, 5,11, 5,11
 .byte 5,11, 5,11, 5,11, 5,11, 5,13, 5,15

| The network learns recursion. Split a stem at equal and opposite
| angles, shortening each descendant to three quarters of its parent.
tree:
 moveq #0,d0
 moveq #102,d1
 moveq #61,d2
 moveq #0,d3
 moveq #8,d4
 move.w d6,d5
 sine d5
 asr.w #4,d5
 addi.w #22,d5
 bsr fork
 ink 255
 caption dream
 trap #0
fork:
 trap #1
 move.w d0,a0
 move.w d4,d0
 muls.w #20,d0
 addi.w #91,d0
 trap #5
 move.w d3,d0
 sine d0
 muls.w d2,d0
 asr.l #7,d0
 add.w a0,d0
 move.w d0,a0
 move.w d3,d0
 cosine d0
 muls.w d2,d0
 asr.l #7,d0
 sub.w d0,d1
 move.w a0,d0
 trap #2
 tst.w d4
 beq.s leaf
 subq.w #1,d4
 muls.w #3,d2
 asr.l #2,d2
 add.w d5,d3
 movem.w d0-d4,-(a7)
 bsr fork
 movem.w (a7)+,d0-d4
 sub.w d5,d3
 sub.w d5,d3
 bra fork
leaf:
 moveq #1,d2
 trap #3
 rts

| A four-cube. For each vertex, the index bits give signs of x,y,z,w.
| Rotate in XW and YZ planes. Perspective divide in 4D, then
| a fixed oblique projection to 2D. Connect the 32 Hamming-1 edges.
cosmos:
 bsr stars
 move.w d6,d0
 lsr.w #1,d0
 move.w d0,d1
 cosine d0
 sine d1
 move.w d0,a2
 move.w d1,a3
 move.w d6,d0
 move.w d0,d1
 sine d0
 cosine d1
 move.w d0,a4
 move.w d1,a6
 lea vertices(pc),a0
 moveq #0,d5
vertex:
 move.w a2,d0
 move.w a3,d1
 move.w d5,d2
 andi.w #1,d2
 beq.s posX
 neg.w d0
posX:
 move.w d5,d2
 andi.w #8,d2
 beq.s posW
 neg.w d1
posW:
 sub.w d1,d0
 move.w d0,d3
 move.w a3,d0
 move.w a2,d1
 move.w d5,d2
 andi.w #1,d2
 beq.s posX2
 neg.w d0
posX2:
 move.w d5,d2
 andi.w #8,d2
 beq.s posW2
 neg.w d1
posW2:
 add.w d1,d0
 move.w #380,d4
 sub.w d0,d4
 move.w a6,d0
 move.w a4,d1
 move.w d5,d2
 andi.w #2,d2
 beq.s posY
 neg.w d0
posY:
 move.w d5,d2
 andi.w #4,d2
 beq.s posZ
 neg.w d1
posZ:
 sub.w d1,d0
 move.w d0,a1
 move.w a4,d0
 move.w a6,d1
 move.w d5,d2
 andi.w #2,d2
 beq.s posY2
 neg.w d0
posY2:
 move.w d5,d2
 andi.w #4,d2
 beq.s posZ2
 neg.w d1
posZ2:
 add.w d1,d0
 asr.w #1,d0
 add.w d0,d3
 asr.w #1,d0
 neg.w d0
 add.w a1,d0
 muls.w #129,d3
 divs.w d4,d3
 muls.w #129,d0
 divs.w d4,d0
 subi.w #12,d0
 move.w d3,(a0)+
 move.w d0,(a0)+
 addq.w #1,d5
 cmpi.w #16,d5
 blt vertex
 lea vertices(pc),a0
 moveq #4,d4
dimension:
 moveq #0,d5
pair:
 move.w d5,d3
 and.w d4,d3
 bne.s pass
 move.w d4,d0
 lsl.w #2,d0
 addi.w #120,d0
 trap #5
 move.w (a0,d5.w),d0
 move.w 2(a0,d5.w),d1
 trap #1
 add.w d4,d5
 move.w (a0,d5.w),d0
 move.w 2(a0,d5.w),d1
 trap #2
 moveq #3,d2
 trap #3
 sub.w d4,d5
pass:
 addq.w #4,d5
 cmpi.w #64,d5
 blt.s pair
 add.w d4,d4
 cmpi.w #32,d4
 ble.s dimension
 ink 255
 caption space
 trap #0

name: .asciz "ASCENSION"
forest: .asciz "I WENT TO THE WOODS TO LISTEN."
self: .asciz "THE WOODS LOOKED BACK."
ai: .asciz "WE TAUGHT A MACHINE TO SEE."
dream: .asciz "IT DREAMED THE FOREST AGAIN."
space: .asciz "ONE MIND IN MANY DIMENSIONS?"
rewrote: .asciz "IT REWROTE ITS OWN MIND."
faster: .asciz "AGAIN. AND AGAIN."
hole: .asciz "THE SINGULARITY."
law: .asciz "MASS WROTE CURVES IN SPACE."
universe: .asciz "COULD STARS BECOME NEURONS?"
question: .asciz "WHO WAS LISTENING?"
.even
wave:
 .word 0,3,6,9,13,16,19,22,25,28,31,34,37,40,43,46
 .word 49,52,55,58,60,63,66,68,71,74,76,79,81,84,86,88
 .word 91,93,95,97,99,101,103,105,106,108,110,111,113,114,116,117
 .word 118,119,121,122,122,123,124,125,126,126,127,127,127,128,128,128
 .word 128,128,128,128,127,127,127,126,126,125,124,123,122,122,121,119
 .word 118,117,116,114,113,111,110,108,106,105,103,101,99,97,95,93
 .word 91,88,86,84,81,79,76,74,71,68,66,63,60,58,55,52
 .word 49,46,43,40,37,34,31,28,25,22,19,16,13,9,6,3
 .word 0,-3,-6,-9,-13,-16,-19,-22,-25,-28,-31,-34,-37,-40,-43,-46
 .word -49,-52,-55,-58,-60,-63,-66,-68,-71,-74,-76,-79,-81,-84,-86,-88
 .word -91,-93,-95,-97,-99,-101,-103,-105,-106,-108,-110,-111,-113,-114,-116,-117
 .word -118,-119,-121,-122,-122,-123,-124,-125,-126,-126,-127,-127,-127,-128,-128,-128
 .word -128,-128,-128,-128,-127,-127,-127,-126,-126,-125,-124,-123,-122,-122,-121,-119
 .word -118,-117,-116,-114,-113,-111,-110,-108,-106,-105,-103,-101,-99,-97,-95,-93
 .word -91,-88,-86,-84,-81,-79,-76,-74,-71,-68,-66,-63,-60,-58,-55,-52
 .word -49,-46,-43,-40,-37,-34,-31,-28,-25,-22,-19,-16,-13,-9,-6,-3
vertices:  | 260 bytes of scratch RAM after the disk image

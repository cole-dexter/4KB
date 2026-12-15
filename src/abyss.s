| ABYSS / 02  -  a conversation in three notes
| D7 absolute time. D6 phase within the shot. A5 signed Q7 sine table.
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
 lea sea(pc),a0
 trap #8
 bsr music
 move.w d6,d0
 cmpi.w #1920,d7
 bge.s fade
 cmpi.w #128,d0
 blt.s fade
 neg.w d0
 addi.w #255,d0
fade:
 lsl.w #4,d0
 trap #7
 cmpi.w #256,d7
 blt surface
 cmpi.w #1792,d7
 bge surface
 cmpi.w #512,d7
 blt.s scatter
 cmpi.w #768,d7
 blt shoal
scatter:
 bsr snow
 cmpi.w #512,d7
 blt dive
 cmpi.w #1024,d7
 blt jelly
 cmpi.w #1280,d7
 blt sonar
 cmpi.w #1536,d7
 blt passage
 bra whale

| A low open fifth, with the same short call surfacing in different octaves.
music:
 lea bass(pc),a0
 move.w d7,d5
 lsr.w #6,d5
 moveq #0,d0
 move.b (a0,d5.w),d0
 move.w d0,d1
 addq.w #7,d1
 move.w d0,d2
 addi.w #12,d2
 lea melody(pc),a0
 move.w d7,d5
 lsr.w #3,d5
 moveq #0,d3
 move.b (a0,d5.w),d3
 trap #6
 rts
bass:
 .byte 33,33,29,31, 33,28,29,26, 29,31,33,36, 26,29,33,28
 .byte 33,33,33,33, 29,28,26,28, 33,36,29,31, 33,29,31,33
melody:
 .byte 69,0,0,76,0,72,0,0, 0,0,0,0,0,0,0,0
 .byte 69,0,0,76,0,72,0,0, 67,0,0,0,0,0,0,0
 .byte 64,0,60,0,57,0,0,0, 59,0,0,0,55,0,0,0
 .byte 57,0,53,0,48,0,0,0, 50,0,0,0,0,0,0,0
 .byte 65,69,72,0,69,72,76,0, 67,71,74,0,71,74,79,0
 .byte 69,72,76,0,72,76,81,0, 72,76,79,0,76,79,84,0
 .byte 74,0,81,0,77,0,0,0, 72,0,77,0,76,0,0,0
 .byte 69,0,76,0,72,0,0,0, 64,0,0,0,0,0,0,0
 .byte 69,0,0,76,0,72,0,0, 0,0,0,0,0,0,0,0
 .byte 57,0,0,64,0,60,0,0, 0,0,0,0,0,0,0,0
 .byte 53,60,65,69,72,69,65,60, 52,59,64,67,71,67,64,59
 .byte 50,57,62,65,69,65,62,57, 52,59,64,67,71,67,64,59
 .byte 45,0,0,52,0,48,0,0, 55,0,0,0,60,0,0,0
 .byte 57,0,0,64,0,60,0,0, 67,0,0,0,0,0,0,0
 .byte 69,0,0,76,0,72,0,0, 57,0,0,64,0,60,0,0
 .byte 67,0,0,74,0,71,0,0, 69,0,0,0,0,0,0,0
sea:
 .byte 3,7,24, 7,17,46, 14,32,68, 16,48,95
 .byte 13,65,117, 5,82,136, 5,102,150, 7,134,167
 .byte 12,171,185, 18,208,201, 78,244,216, 181,255,233
 .byte 84,90,200, 206,95,170, 251,145,105, 255,242,192

| Glitter, silt, marine snow.
snow:
 move.w #215,d5
flake:
 move.w d5,d0
 muls.w #73,d0
 add.w d6,d0
 sine d0
 asr.w #1,d0
 addi.w #88,d0
 trap #5
 move.w d5,d0
 muls.w #293,d0
 move.w d6,d1
 asr.w #1,d1
 sub.w d1,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w d1,d1
 muls.w #79,d1
 sub.w d6,d1
 andi.w #511,d1
 subi.w #256,d1
 move.w d5,d2
 andi.w #1,d2
 trap #3
 dbra d5,flake
 rts

| Twilight and the reflection of the moon. Twelve wave trains of
| increasing amplitude, superimposed with short capillary ripples.
surface:
 move.w #-171,d1
sunset:
 cmpi.w #1792,d7
 blt.s midnight
 | The bottom of the sky reaches the warm end of the palette first.
 move.w d1,d0
 addi.w #200,d0
 muls.w d6,d0
 asr.l #8,d0
 addi.w #14,d0
 bra.s skyLine
midnight:
 move.w d1,d0
 addi.w #171,d0
 lsr.w #2,d0
skyLine:
 trap #5
 bsr span
 addq.w #1,d1
 cmpi.w #28,d1
 blt.s sunset
 | Constellations sink into the rising light.
 moveq #96,d5
stars:
 move.w d5,d0
 muls.w #13,d0
 add.w d6,d0
 sine d0
 asr.w #2,d0
 addi.w #130,d0
 cmpi.w #1792,d7
 blt.s sparkle
 sub.w d6,d0
 cmpi.w #32,d0
 blt.s noStar
sparkle:
 trap #5
 move.w d5,d0
 muls.w #83,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w d1,d1
 muls.w #23,d1
 andi.w #127,d1
 subi.w #190,d1
 move.w d5,d2
 andi.w #1,d2
 trap #3
noStar:
 dbra d5,stars
 ink 240
 cmpi.w #1792,d7
 blt.s moon
 move.w #109,d0
 move.w d6,d1
 asr.w #1,d1
 neg.w d1
 addi.w #38,d1
 moveq #41,d2
 trap #3
 bra.s ocean
moon:
 move.w #-140,d0
 moveq #-85,d1
 moveq #37,d2
 trap #3
 ink 21
 move.w #-126,d0
 moveq #-96,d1
 moveq #34,d2
 trap #3
ocean:
 ink 0
 moveq #28,d1
waterline:
 bsr span
 addq.w #1,d1
 cmpi.w #83,d1
 blt.s waterline
 moveq #0,d5
swell:
 move.w d5,d0
 muls.w #11,d0
 addi.w #48,d0
 trap #5
 move.w #-256,d4
crest:
 move.w d4,d1
 add.w d6,d1
 move.w d5,d3
 muls.w #29,d3
 add.w d3,d1
 sine d1
 move.w d5,d3
 addq.w #5,d3
 muls.w d3,d1
 asr.l #7,d1
 move.w d4,d0
 muls.w #3,d0
 sub.w d6,d0
 sine d0
 asr.w #5,d0
 add.w d0,d1
 move.w d5,d0
 muls.w #12,d0
 add.w d0,d1
 addi.w #26,d1
 move.w d4,d0
 cmpi.w #-256,d4
 bne.s wavepoint
 trap #1
wavepoint:
 trap #2
 addq.w #8,d4
 cmpi.w #256,d4
 ble.s crest
 addq.w #1,d5
 cmpi.w #12,d5
 blt swell
 | Broken reflection directly beneath the light source.
 moveq #40,d5
reflection:
 move.w d5,d0
 addi.w #191,d0
 trap #5
 move.w d5,d0
 muls.w #39,d0
 add.w d6,d0
 sine d0
 asr.w #3,d0
 cmpi.w #256,d7
 bge.s morning
 subi.w #140,d0
 bra.s glints
morning:
 addi.w #109,d0
glints:
 move.w d5,d1
 muls.w #3,d1
 addi.w #35,d1
 trap #1
 move.w d5,d2
 muls.w #13,d2
 sub.w d6,d2
 sine d2
 asr.w #2,d2
 add.w d2,d0
 trap #2
 dbra d5,reflection
 ink 176
 cmpi.w #256,d7
 bge.s home
 caption title,-34,6
 trap #0
home:
 | Returning terns skim the water.
 ink 8
 moveq #6,d5
bird:
 move.w d5,d0
 muls.w #27,d0
 add.w d6,d0
 subi.w #245,d0
 move.w d5,d1
 muls.w #29,d1
 andi.w #63,d1
 subi.w #62,d1
 move.w d6,d3
 lsl.w #3,d3
 add.w d1,d3
 sine d3
 asr.w #5,d3
 trap #1
 addq.w #6,d0
 add.w d3,d1
 trap #2
 addq.w #6,d0
 sub.w d3,d1
 trap #2
 dbra d5,bird
 ink 0
 move.w #-100,d0
 moveq #-112,d1
 moveq #2,d2
 lea reply(pc),a0
 trap #4
 ink 240
 move.w #-101,d0
 moveq #-114,d1
 moveq #2,d2
 lea reply(pc),a0
 trap #4
 trap #0
span:
 move.w #-256,d0
 trap #1
 move.w #256,d0
 trap #2
 rts

| Survey craft. Diverging light cone and a trail of hollow bubbles.
dive:
 move.w d6,d4
 asr.w #1,d4
 subi.w #74,d4
 moveq #95,d5
beam:
 move.w d5,d0
 sub.w #48,d0
 bpl.s beamR
 neg.w d0
beamR:
 neg.w d0
 addi.w #65,d0
 trap #5
 moveq #10,d0
 move.w d4,d1
 trap #1
 move.w #256,d0
 sub.w #48,d1
 add.w d5,d1
 trap #2
 dbra d5,beam
 moveq #19,d5
bubble:
 move.w d5,d3
 muls.w #21,d3
 add.w d6,d3
 andi.w #255,d3
 move.w d3,d0
 sine d0
 asr.w #3,d0
 subi.w #72,d0
 move.w d0,a2
 move.w d4,d1
 sub.w d3,d1
 move.w d5,d2
 andi.w #3,d2
 addq.w #2,d2
 ink 118
 move.w a2,d0
 trap #3
 ink 0
 move.w a2,d0
 subq.w #1,d2
 trap #3
 dbra d5,bubble
 ink 104
 moveq #-40,d0
 move.w d4,d1
 subi.w #26,d1
 moveq #18,d2
 trap #3
 | Tail spindle and revolving screw.
 ink 88
 moveq #-105,d0
 move.w d4,d1
 trap #1
 moveq #-70,d0
 trap #2
 moveq #-102,d0
 move.w d6,d3
 lsl.w #4,d3
 sine d3
 asr.w #3,d3
 sub.w d3,d1
 trap #1
 add.w d3,d1
 add.w d3,d1
 trap #2
 moveq #-32,d5
hull:
 move.w #227,d0
 move.w d5,d1
 asr.w #2,d1
 sub.w d1,d0
 trap #5
 move.w d5,d1
 add.w d4,d1
 move.w d5,d0
 muls.w d5,d0
 asr.l #5,d0
 subi.w #90,d0
 trap #1
 neg.w d0
 subi.w #68,d0
 trap #2
 addq.w #1,d5
 cmpi.w #32,d5
 ble.s hull
 ink 36
 moveq #-72,d0
 move.w d4,d1
 moveq #3,d2
 moveq #2,d5
vents:
 trap #3
 addi.w #11,d0
 dbra d5,vents
 ink 18
 moveq #-16,d0
 move.w d4,d1
 moveq #22,d2
 trap #3
 ink 158
 moveq #-16,d0
 moveq #17,d2
 trap #3
 ink 176
 moveq #-11,d0
 subq.w #6,d1
 moveq #5,d2
 trap #3
 | The three-note motif, three expanding wavefronts.
 moveq #1,d0
 move.w d0,a4
 move.w d4,a2
 moveq #12,d0
 move.w d0,a1
 bsr ping
 ink 240
 caption log1,128
 trap #0

| A school of fish follows a shared current at different speeds.
shoal:
 | A pair of moving caustic frequencies breaks the surface into rays.
 move.w #-270,d5
ray:
 move.w d5,d0
 add.w d6,d0
 sine d0
 asr.w #3,d0
 move.w d5,d2
 muls.w #5,d2
 sub.w d6,d2
 sine d2
 asr.w #4,d2
 add.w d2,d0
 addi.w #25,d0
 trap #5
 move.w d5,d0
 move.w #-171,d1
 trap #1
 asr.w #1,d2
 add.w d2,d0
 subi.w #92,d0
 move.w #99,d1
 trap #2
 addq.w #1,d5
 cmpi.w #350,d5
 ble.s ray
 bsr snow
 moveq #82,d5
fish:
 move.w d5,d4
 andi.w #3,d4
 addq.w #2,d4
 move.w d4,d0
 muls.w #32,d0
 trap #5
 move.w d6,d3
 muls.w d4,d3
 asr.l #1,d3
 move.w d5,d0
 muls.w #139,d0
 add.w d0,d3
 andi.w #511,d3
 subi.w #256,d3
 move.w d3,d1
 sine d1
 asr.w #2,d1
 move.w d5,d0
 muls.w d0,d0
 muls.w #157,d0
 andi.w #127,d0
 add.w d0,d1
 subi.w #80,d1
 move.w d4,d2
 move.w d3,d0
 trap #3
 sub.w d4,d0
 trap #3
 sub.w d4,d0
 trap #1
 sub.w d4,d0
 sub.w d4,d1
 trap #2
 add.w d4,d1
 add.w d4,d1
 trap #2
 add.w d4,d0
 sub.w d4,d1
 trap #2
 | A flick of light along the dorsal edge.
 ink 176
 move.w d3,d0
 sub.w d4,d0
 sub.w d4,d1
 trap #1
 add.w d4,d0
 trap #2
 add.w d4,d1
 ink 0
 move.w d3,d0
 addq.w #1,d0
 moveq #1,d2
 trap #3
 dbra d5,fish
 ink 240
 caption log2,128
 trap #0

| Jellyfish. Motion travels down twelve filaments from a pulsing bell.
jelly:
 move.w d6,d3
 add.w d3,d3
 sine d3
 asr.w #3,d3
 move.w d3,a3
 moveq #-5,d5
strand:
 move.w d5,d0
 muls.w #5,d0
 addi.w #125,d0
 trap #5
 moveq #0,d4
filament:
 move.w d4,d0
 muls.w #3,d0
 sub.w d6,d0
 sub.w d6,d0
 move.w d5,d3
 muls.w #13,d3
 add.w d3,d0
 sine d0
 muls.w d4,d0
 asr.l #8,d0
 asr.w #2,d0
 add.w d3,d0
 move.w d4,d1
 add.w a3,d1
 subi.w #44,d1
 tst.w d4
 bne.s bend
 trap #1
bend:
 trap #2
 addq.w #4,d4
 cmpi.w #136,d4
 ble.s filament
 moveq #2,d2
 trap #3
 addq.w #1,d5
 cmpi.w #5,d5
 ble.s strand
 | Radial comb of light on the inside of the translucent bell.
 moveq #-50,d5
veil:
 move.w d5,d0
 muls.w #9,d0
 add.w d6,d0
 sine d0
 asr.w #2,d0
 addi.w #62,d0
 trap #5
 move.w d5,d0
 sine d0
 move.w a3,d2
 addi.w #77,d2
 muls.w d2,d0
 asr.l #7,d0
 move.w d5,d1
 cosine d1
 asr.w #1,d1
 neg.w d1
 add.w a3,d1
 subi.w #40,d1
 trap #1
 asr.w #1,d0
 move.w a3,d1
 subi.w #32,d1
 trap #2
 addq.w #2,d5
 cmpi.w #50,d5
 ble.s veil
 moveq #0,d5
bell:
 move.w d5,d0
 addi.w #50,d0
 trap #5
 move.w #-64,d4
rib:
 move.w d4,d0
 add.w d5,d0
 muls.w #4,d0
 add.w d6,d0
 sine d0
 asr.w #4,d0
 move.w d0,d3
 move.w d4,d1
 cosine d1
 muls.w d5,d1
 asr.l #7,d1
 neg.w d1
 add.w a3,d1
 subi.w #41,d1
 move.w d4,d0
 sine d0
 move.w a3,d2
 addi.w #84,d2
 add.w d3,d2
 muls.w d2,d0
 asr.l #7,d0
 cmpi.w #-64,d4
 bne.s dome
 trap #1
dome:
 trap #2
 addq.w #2,d4
 cmpi.w #64,d4
 ble.s rib
 addq.w #4,d5
 cmpi.w #84,d5
 ble bell
 moveq #-9,d5
beads:
 move.w d5,d0
 muls.w #24,d0
 sub.w d6,d0
 sine d0
 asr.w #3,d0
 addi.w #208,d0
 trap #5
 move.w d5,d0
 muls.w #8,d0
 move.w d5,d1
 muls.w #15,d1
 add.w d6,d1
 sine d1
 asr.w #4,d1
 add.w a3,d1
 subi.w #43,d1
 moveq #3,d2
 trap #3
 addq.w #1,d5
 cmpi.w #9,d5
 ble.s beads
 ink 240
 caption log3,128
 trap #0

| A rotating hydrophone sweep. The reply advances from the perimeter.
sonar:
 ink 55
 move.w #-150,d0
 moveq #-10,d1
 trap #1
 move.w #150,d0
 trap #2
 moveq #0,d0
 move.w #-150,d1
 trap #1
 move.w #130,d1
 trap #2
 moveq #32,d4
grid:
 move.w #256,d5
circle:
 bsr polar
 cmpi.w #256,d5
 bne.s join
 trap #1
join:
 trap #2
 subq.w #4,d5
 bpl.s circle
 addi.w #32,d4
 cmpi.w #128,d4
 ble.s grid
 moveq #55,d3
scan:
 move.w #170,d0
 move.w d3,d1
 add.w d1,d1
 sub.w d1,d0
 trap #5
 moveq #0,d0
 moveq #-10,d1
 trap #1
 move.w d6,d5
 lsl.w #1,d5
 sub.w d3,d5
 move.w #128,d4
 bsr polar
 trap #2
 dbra d3,scan
 move.w d6,d4
 lsr.w #1,d4
 neg.w d4
 addi.w #139,d4
 moveq #-47,d5
 ink 238
 bsr polar
 moveq #4,d2
 trap #3
 move.w d0,a2
 move.w d1,a3
 move.w d6,d4
 andi.w #31,d4
 move.w #256,d5
echo:
 bsr polar
 add.w a2,d0
 add.w a3,d1
 addi.w #10,d1
 cmpi.w #256,d5
 bne.s back
 trap #1
back:
 trap #2
 subq.w #8,d5
 bpl.s echo
 ink 240
 caption log4,134
 trap #0
polar:
 move.w d5,d0
 cosine d0
 muls.w d4,d0
 asr.l #7,d0
 move.w d5,d1
 sine d1
 muls.w d4,d1
 asr.l #7,d1
 subi.w #10,d1
 rts

| Rush through an undulating tunnel of lights, with reciprocal depth.
passage:
 moveq #31,d5
tunnel:
 move.w d5,d3
 lsl.w #3,d3
 sub.w d6,d3
 andi.w #255,d3
 move.w #190,d0
 sub.w d3,d0
 addi.w #42,d0
 trap #5
 addi.w #22,d3
 moveq #84,d4
 muls.w #93,d4
 divs.w d3,d4
 move.w d3,d0
 add.w d6,d0
 sine d0
 asr.w #1,d0
 move.w d0,a1
 move.w d3,d1
 sub.w d6,d1
 sine d1
 asr.w #2,d1
 move.w d1,a2
 move.w #256,d2
tube:
 move.w d2,d0
 muls.w #5,d0
 add.w d6,d0
 add.w d3,d0
 sine d0
 muls.w d4,d0
 asr.l #8,d0
 asr.w #2,d0
 add.w d4,d0
 move.w d0,a3
 move.w d2,d0
 cosine d0
 move.w d2,d1
 sine d1
 move.w d3,a0
 move.w a3,d3
 muls.w d3,d0
 asr.l #7,d0
 muls.w d3,d1
 asr.l #7,d1
 move.w a0,d3
 add.w a1,d0
 add.w a2,d1
 cmpi.w #256,d2
 bne.s thread
 trap #1
thread:
 trap #2
 | Join every other vertex to the preceding ring.
 move.w d0,a3
 move.w d2,d0
 andi.w #7,d0
 bne.s skip
 lea scratch(pc),a0
 adda.w d2,a0
 move.w a3,d0
 cmpi.w #31,d5
 beq.s save
 cmpi.w #269,d3
 bgt.s save
 move.w d1,a4
 move.w (a0)+,d0
 move.w (a0),d1
 trap #2
 lea scratch(pc),a0
 adda.w d2,a0
 move.w a3,d0
 move.w a4,d1
 trap #1
save:
 move.w d0,(a0)+
 move.w d1,(a0)
skip:
 subq.w #4,d2
 bpl tube
 dbra d5,tunnel
 ink 0
 moveq #120,d1
band:
 bsr span
 addq.w #1,d1
 cmpi.w #150,d1
 ble.s band
 ink 240
 caption log5,128
 trap #0

| A blue whale. Its caudal peduncle produces a travelling wave.
| Two unsigned contours per column, sampled every four pixels.
whale:
 move.w #210,d0
 move.w d6,d1
 asr.w #1,d1
 sub.w d1,d0
 subi.w #340,d0
 move.w d0,a1
 move.w d6,d0
 sine d0
 asr.w #3,d0
 move.w d0,a2
 lea body(pc),a0
 moveq #0,d5
column:
 moveq #0,d3
 move.b (a0)+,d3
 moveq #0,d4
 move.b (a0)+,d4
 move.w d6,d0
 add.w d0,d0
 sub.w d5,d0
 sine d0
 muls.w d5,d0
 muls.w d5,d0
 asr.l #8,d0
 asr.l #7,d0
 add.w a2,d0
 subi.w #76,d0
 add.w d0,d3
 add.w d0,d4
 move.w d5,d2
 lsl.w #2,d2
 add.w a1,d2
 moveq #3,d0
 move.w d0,a4
fill:
 ink 31
 move.w d2,d0
 move.w d3,d1
 trap #1
 move.w d4,d1
 trap #2
 ink 79
 move.w d2,d0
 move.w d3,d1
 trap #1
 move.w d4,d1
 sub.w d3,d1
 asr.w #2,d1
 add.w d3,d1
 trap #2
 ink 119
 move.w d2,d0
 move.w d4,d1
 trap #1
 subq.w #3,d1
 trap #2
 ink 161
 move.w d2,d0
 move.w d3,d1
 moveq #1,d2
 trap #3
 move.w d0,d2
 addq.w #1,d2
 move.w a4,d0
 subq.w #1,d0
 move.w d0,a4
 bpl.s fill
 addq.w #1,d5
 cmpi.w #96,d5
 blt column
 | Pleats along the throat and a sloping mouth.
 moveq #6,d5
pleat:
 ink 90
 move.w a1,d0
 addi.w #24,d0
 move.w a2,d1
 addq.w #3,d1
 trap #1
 addi.w #74,d0
 add.w d5,d1
 add.w d5,d1
 addi.w #5,d1
 trap #2
 dbra d5,pleat
 ink 0
 move.w a1,d0
 move.w a2,d1
 subq.w #6,d1
 trap #1
 addi.w #59,d0
 addq.w #7,d1
 trap #2
 | Irregular pale markings across the back.
 ink 105
 moveq #81,d5
freckle:
 move.w d5,d0
 muls.w #157,d0
 andi.w #127,d0
 addi.w #60,d0
 add.w a1,d0
 move.w d5,d1
 muls.w d1,d1
 muls.w #97,d1
 asr.w #5,d1
 andi.w #15,d1
 add.w a2,d1
 subi.w #27,d1
 move.w d5,d2
 andi.w #1,d2
 trap #3
 dbra d5,freckle
 | Pectoral fin, tapering back towards the tail.
 moveq #0,d5
fin:
 move.w d5,d0
 addi.w #48,d0
 trap #5
 move.w a1,d0
 add.w d5,d0
 addi.w #113,d0
 move.w a2,d1
 addq.w #6,d1
 trap #1
 move.w a1,d0
 addi.w #208,d0
 move.w d6,d1
 sine d1
 asr.w #3,d1
 add.w a2,d1
 addi.w #81,d1
 trap #2
 addq.w #1,d5
 cmpi.w #46,d5
 blt.s fin
 ink 240
 move.w a1,d0
 addi.w #76,d0
 move.w a2,d1
 moveq #6,d2
 trap #3
 ink 0
 move.w a1,d0
 addi.w #75,d0
 moveq #3,d2
 trap #3
 moveq #-1,d0
 move.w d0,a4
 bsr ping
 ink 240
 caption log6,128
 trap #0

| A1,A2 = transmitter. A4 = direction.
ping:
 moveq #2,d3
pulse:
 move.w d3,d4
 muls.w #16,d4
 neg.w d4
 add.w d6,d4
 andi.w #127,d4
 lsl.w #1,d4
 move.w #176,d0
 move.w d4,d1
 asr.w #1,d1
 sub.w d1,d0
 trap #5
 moveq #-18,d5
front:
 bsr polar
 move.w a4,d2
 muls.w d2,d0
 add.w a1,d0
 add.w a2,d1
 addi.w #10,d1
 cmpi.w #-18,d5
 bne.s connectWave
 trap #1
connectWave:
 trap #2
 addq.w #1,d5
 cmpi.w #18,d5
 ble.s front
 dbra d3,pulse
 rts

title: .asciz "A B Y S S"
log1: .asciz "I SENT THREE NOTES INTO THE DARK."
log2: .asciz "THE CURRENT CARRIED THEM."
log3: .asciz "A LANTERN OPENED."
log4: .asciz "THREE NOTES CAME BACK."
log5: .asciz "AN OCTAVE LOWER."
log6: .asciz "SHE HAD BEEN LISTENING."
reply: .asciz "WE SANG UNTIL DAWN."
.even
body:
 .byte 65,72, 61,75, 57,78, 55,80, 52,81, 51,83, 49,84, 48,85
 .byte 46,86, 45,87, 44,88, 43,89, 41,90, 40,91, 39,92, 38,93
 .byte 37,94, 36,95, 36,96, 35,97, 34,98, 33,98, 33,99, 33,100
 .byte 32,100, 32,101, 31,102, 31,102, 31,103, 30,103, 30,104, 30,104
 .byte 30,104, 30,104, 30,104, 30,104, 30,103, 31,103, 31,103, 31,103
 .byte 31,102, 31,102, 32,101, 32,101, 32,101, 33,100, 33,99, 34,99
 .byte 35,98, 36,97, 37,96, 38,95, 39,94, 40,93, 41,92, 42,91
 .byte 43,89, 44,88, 44,87, 45,86, 46,85, 47,84, 47,83, 48,81
 .byte 49,80, 49,79, 50,78, 50,77, 48,76, 44,76, 42,75, 47,74
 .byte 54,73, 56,73, 58,72, 59,72, 60,72, 61,72, 62,71, 62,71
 .byte 62,70, 62,70, 61,69, 61,69, 59,69, 56,70, 52,72, 47,74
 .byte 44,75, 42,77, 39,79, 37,80, 35,82, 33,84, 32,84, 31,84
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
scratch: | Previous ring, in free RAM beyond the disk.

| ASCENSION III  /  YOUR TURN                            Disk 06
| Motorola 68000, 32 ticks per second. A century in 100 seconds.
| One period is four seconds. Start at the back of the swing.
| D6 = global clock, D7 = period, A5 = signed Q7 sine, A6 = excursion.

.macro set value,reg
 .if (\value >= -128) && (\value < 128)
 moveq #\value,\reg
 .else
 move.w #\value,\reg
 .endif
.endm
.macro ink n
 set \n,d0
 trap #5
.endm
.macro sin reg
 andi.w #255,\reg
 add.w \reg,\reg
 move.w (a5,\reg\().w),\reg
.endm

.global start
start:
 move.w d7,d6
 | The two halves of a swing each get a chord and a bar of bells.
 move.w d6,d4
 lsr.w #6,d4
 lsl.w #2,d4
 lea score(pc),a0
 adda.w d4,a0
 move.b (a0)+,d0
 move.b (a0)+,d1
 move.b (a0)+,d2
 move.b (a0),d4
 lsl.w #3,d4
 move.w d6,d3
 lsr.w #3,d3
 andi.w #7,d3
 add.w d3,d4
 lea tune(pc),a0
 move.b (a0,d4.w),d3
 trap #6
 lsr.w #7,d7
 lea sunset(pc),a0
 cmpi.w #9,d7
 blt.s warm
 cmpi.w #14,d7
 blt.s cold
 cmpi.w #16,d7
 blt.s warm
cold:
 lea midnight(pc),a0
warm:
 trap #8
 | The camera blinks only at cuts to a new place or time of day.
 move.w d7,d1
 move.w d6,d0
 andi.w #127,d0
 cmpi.w #64,d0
 blt.s gain
 addq.w #1,d1
 neg.w d0
 addi.w #127,d0
gain:
 lea cuts(pc),a0
 move.b (a0,d1.w),d2
 beq.s clear
 lsl.w #5,d0
 trap #7
clear:

 | The little oscillator from Rings. Start it afresh on every seek.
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

 move.w d6,d0
 add.w d0,d0
 bsr cos0
 neg.w d0
 move.w d0,a6

 cmpi.w #9,d7
 blt.s outside
 cmpi.w #18,d7
 blt machine
outside:
 moveq #42,d0
 tst.w d7
 bne.s scene
 moveq #103,d0
scene:
 move.w d0,a4
 cmpi.w #3,d7
 blt.s shore
 cmpi.w #6,d7
 blt.s ride
 cmpi.w #22,d7
 blt.s shore
ride:
 move.w a6,d1
 cmpi.w #6,d7
 blt.s level
 moveq #74,d0
 cmpi.w #22,d7
 bne.s high
 move.w d6,d2
 andi.w #127,d2
 muls.w d2,d1
 asr.l #7,d1
high:
 cmpi.w #24,d7
 bne.s lift
 move.w d6,d1
 bsr cos1
 neg.w d1
lift:
 asr.w #1,d1
level:
 asr.w #1,d1
 add.w d1,d0
 move.w d0,a4
 bsr lake
 bsr shoes
 cmpi.w #23,d7
 bge constellation
 bra.s caption

shore:
 bsr lake
 tst.w d7
 beq.s title
 bsr oak
 bra.s caption
title:
 ink 240
 lea subtitle(pc),a0
 moveq #0,d0
 moveq #-73,d1
 moveq #3,d2
 trap #4
 lea story(pc),a0
 moveq #-123,d1
 moveq #5,d2
 trap #4
 trap #0

| Each sentence lasts for a full arc. Keep the lower strip clear.
caption:
 ink 0
 moveq #112,d1
strip:
 bsr.s span
 addq.w #1,d1
 cmpi.w #171,d1
 blt.s strip
 | On the ride, each half of the board's journey has its own line.
 cmpi.w #4,d7
 blt.s line
 cmpi.w #5,d7
 bgt.s line
 move.w d6,d7
 lsr.w #6,d7
 andi.w #1,d7
 addq.w #4,d7
line:
 lea story(pc),a0
 subq.w #1,d7
next:
 move.b (a0)+,d0
 bne.s next
 dbra d7,next
 ink 240
 moveq #0,d0
 move.w #130,d1
 moveq #3,d2
 trap #4
 trap #0
span:
 move.w #-256,d0
 trap #1
 move.w #255,d0
 trap #2
 rts

| A moving waterline. The sky is darker on the way home.
lake:
 move.w #-171,d1
sky:
 move.w d1,d0
 sub.w a4,d0
 asr.w #1,d0
 addi.w #179,d0
 cmpi.w #16,d7
 bge.s evening
 tst.w d7
 bne.s light
evening:
 subi.w #60,d0
light:
 trap #5
 bsr.s span
 addq.w #1,d1
 cmp.w a4,d1
 blt.s sky
 bsr stars

 | The last sliver of the sun dips into the lake.
 moveq #72,d2
sun:
 move.w #278,d0
 sub.w d2,d0
 trap #5
 moveq #39,d0
 move.w a4,d1
 subi.w #59,d1
 trap #3
 dbra d2,sun

 | Two ridges of pines, with a gap in the line of hills for the sun.
 moveq #1,d5
ridge:
 move.w #-256,d4
fir:
 move.w d4,d3
 subi.w #39,d3
 bpl.s east
 neg.w d3
east:
 muls.w #3,d3
 lsr.w #4,d3
 move.w d4,d1
 asr.w #1,d1
 muls.w d1,d1
 muls.w #73,d1
 bsr sin1
 asr.w #5,d1
 add.w d1,d3
 move.w d4,d0
 add.w d5,d0
 asr.w #1,d0
 muls.w #3,d0
 bsr sin0
 asr.w #4,d0
 sub.w d0,d3
 moveq #19,d0
 tst.w d5
 beq.s near
 addi.w #22,d3
 addi.w #37,d0
near:
 trap #5
 move.w d4,d0
 move.w a4,d1
 trap #1
 sub.w d3,d1
 trap #2
 addq.w #1,d4
 cmpi.w #256,d4
 blt.s fir
 dbra d5,ridge

 | Sunset in the ripples.
 move.w #170,d5
 sub.w a4,d5
water:
 move.w d5,d1
 add.w a4,d1
 move.w d5,d0
 lsr.w #1,d0
 neg.w d0
 addi.w #108,d0
 trap #5
 bsr span
 move.w d5,d3
 muls.w #111,d3
 add.w d6,d3
 bsr sin3
 move.w d3,d0
 asr.w #2,d0
 addi.w #201,d0
 trap #5
 move.w d5,d0
 muls.w #41,d0
 sub.w d6,d0
 bsr sin0
 asr.w #3,d0
 addi.w #39,d0
 asr.w #2,d3
 sub.w d3,d0
 trap #1
 add.w d3,d0
 add.w d3,d0
 trap #2
 dbra d5,water
 move.w #420,d5
ripple:
 move.w d5,d1
 muls.w #227,d1
 andi.w #127,d1
 add.w a4,d1
 move.w d5,d0
 muls.w #45,d0
 add.w d6,d0
 bsr sin0
 move.w d0,d3
 asr.w #2,d0
 addi.w #67,d0
 trap #5
 move.w d5,d0
 muls.w d0,d0
 muls.w #143,d0
 andi.w #511,d0
 subi.w #256,d0
 trap #1
 asr.w #3,d3
 add.w d3,d0
 trap #2
 dbra d5,ripple
 cmpi.w #9,d7
 bge.s gone
 | Four swallows cross the sun before their places go to the stars.
 | Their heights follow the notes too, two pixels per semitone.
 ink 8
 moveq #3,d5
wing:
 move.w d5,d3
 muls.w #43,d3
 add.w d6,d3
 move.w d3,d0
 asr.w #1,d0
 subi.w #299,d0
 move.w d3,d1
 bsr sin1
 asr.w #5,d1
 add.w a4,d1
 subi.w #94,d1
 lea tune(pc),a0
 move.w d5,d2
 lsl.w #2,d2
 move.b (a0,d2.w),d2
 subi.w #63,d2
 add.w d2,d2
 sub.w d2,d1
 move.w d3,d2
 lsl.w #3,d2
 bsr sin2
 asr.w #5,d2
 sub.w d2,d1
 trap #1
 addq.w #7,d0
 add.w d2,d1
 trap #2
 move.w d2,d3
 moveq #1,d2
 trap #3
 move.w d3,d2
 addq.w #7,d0
 sub.w d2,d1
 trap #2
 dbra d5,wing
gone:
 rts

| Share the common wave lookups across scenery, orbit and score marks.
cos1:
 addi.w #64,d1
sin1:
 sin d1
 rts

stars:
 move.w #307,d5
glow:
 move.w d5,d0
 muls.w #31,d0
 add.w d6,d0
 bsr sin0
 asr.w #1,d0
 addi.w #165,d0
 trap #5
 move.w d5,d0
 muls.w #149,d0
 move.w d6,d1
 lsr.w #2,d1
 add.w d1,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w d1,d1
 muls.w #111,d1
 add.w d5,d1
 andi.w #511,d1
 subi.w #256,d1
 add.w a4,d1
 move.w d5,d2
 andi.w #1,d2
 trap #3
 dbra d5,glow
 rts

cos0:
 addi.w #64,d0
sin0:
 sin d0
 rts

| The foreground is drawn in silhouette. A heavy trunk turns into the
| low horizontal bough. Ragged clusters along the bough sway in the wind.
oak:
 ink 0
 move.w #-256,d5
grass:
 move.w d5,d0
 moveq #112,d1
 trap #1
 move.w d5,d1
 bsr sin1
 asr.w #4,d1
 addi.w #90,d1
 move.w d5,d2
 muls.w d2,d2
 muls.w #47,d2
 lsr.w #8,d2
 andi.w #15,d2
 sub.w d2,d1
 trap #2
 subq.w #3,d0
 addq.w #6,d1
 trap #2
 addq.w #1,d5
 cmpi.w #260,d5
 blt.s grass

 move.w #300,d5
wood:
 move.w d5,d0
 subi.w #192,d0
 move.w d5,d1
 subi.w #241,d1
 muls.w d1,d1
 asr.l #8,d1
 asr.l #2,d1
 subi.w #122,d1
 move.w d5,d2
 neg.w d2
 addi.w #340,d2
 asr.w #4,d2
 addq.w #3,d2
 trap #3
 move.w d5,d1
 muls.w d5,d1
 add.w d5,d1
 muls.w #73,d1
 bsr sin1
 asr.w #1,d1
 subi.w #182,d1
 move.w d5,d2
 muls.w #73,d2
 add.w d6,d2
 bsr sin2
 asr.w #4,d2
 addi.w #11,d2
 sub.w d2,d1
 trap #3
 subi.w #61,d0
 addi.w #36,d1
 asr.w #1,d2
 trap #3
 dbra d5,wood
 move.w #258,d5
bark:
 move.w d5,d0
 asr.w #1,d0
 bsr sin0
 asr.w #3,d0
 subi.w #211,d0
 move.w d5,d1
 subi.w #152,d1
 move.w d5,d2
 asr.w #4,d2
 addi.w #28,d2
 trap #3
 dbra d5,bark

 | Fireflies among the leaves and just above the bank.
 moveq #46,d5
flies:
 move.w d5,d0
 muls.w #111,d0
 add.w d6,d0
 bsr sin0
 asr.w #1,d0
 addi.w #173,d0
 trap #5
 move.w d5,d0
 muls.w #137,d0
 sub.w d6,d0
 andi.w #511,d0
 subi.w #256,d0
 move.w d5,d1
 muls.w #69,d1
 add.w d6,d1
 bsr sin1
 asr.w #3,d1
 move.w d5,d2
 muls.w d5,d2
 muls.w #107,d2
 andi.w #255,d2
 add.w d2,d1
 subi.w #152,d1
 moveq #1,d2
 trap #3
 dbra d5,flies
 ink 0

 | A little brother by the roots.
 cmpi.w #6,d7
 blt.s pivot
 moveq #-117,d3
 moveq #89,d4
 move.w d6,a1
 move.w d6,d0
 lsl.w #2,d0
 bsr sin0
 asr.w #4,d0
 move.w d0,d6
 lea boy(pc),a0
 moveq #14,d5
 bsr stamp
 move.w a1,d6
 | His scarf flutters in the breeze.
 ink 194
 moveq #35,d5
scarf:
 move.w d5,d1
 lsl.w #2,d1
 add.w d6,d1
 bsr sin1
 muls.w d5,d1
 asr.l #8,d1
 asr.l #1,d1
 addi.w #51,d1
 moveq #-113,d0
 sub.w d5,d0
 moveq #2,d2
 trap #3
 dbra d5,scarf
 ink 0

 | The seat slows down when I stop pumping.
pivot:
 moveq #39,d0
 move.w d0,a3
swing:
 move.w a6,d3
 cmpi.w #19,d7
 blt.s full
 beq.s brake
 moveq #0,d3
 bra.s full
brake:
 move.w d6,d0
 andi.w #127,d0
 neg.w d0
 addi.w #128,d0
 muls.w d0,d3
 asr.l #7,d3
full:
 muls.w #78,d3
 asr.l #7,d3
 move.w d3,d6
 move.w d3,d4
 muls.w d4,d4
 divs.w #298,d4
 neg.w d4
 addi.w #26,d4
 add.w a3,d3

 moveq #-22,d5
rope:
 move.w a3,d0
 add.w d5,d0
 moveq #-122,d1
 trap #1
 move.w d3,d0
 add.w d5,d0
 move.w d4,d1
 trap #2
 addq.w #1,d0
 trap #1
 move.w a3,d0
 addq.w #1,d0
 add.w d5,d0
 moveq #-122,d1
 trap #2
 addi.w #44,d5
 cmpi.w #22,d5
 ble.s rope
 moveq #4,d2
slat:
 move.w d3,d0
 subi.w #25,d0
 move.w d4,d1
 add.w d2,d1
 trap #1
 addi.w #50,d0
 trap #2
 dbra d2,slat
 cmpi.w #20,d7
 blt.s seated
 moveq #-4,d3
 moveq #54,d4
seated:
 lea girl(pc),a0
 moveq #19,d5
 bsr.s stamp
 ink 112
 moveq #2,d5
 bsr.s stamp
 ink 0
 cmpi.w #20,d7
 blt.s kick
 subq.w #3,d3
 addi.w #20,d4
 lea legs(pc),a0
 moveq #7,d5
 bsr.s stamp
 addi.w #12,d4
 lea legs(pc),a0
 moveq #7,d5
 bra.s stamp
kick:
 moveq #7,d5
 bsr.s stamp
 ink 112
 moveq #2,d5
stamp:
 moveq #-64,d0
 moveq #-64,d1
 move.b (a0)+,d2
 andi.w #255,d2
 add.w d2,d0
 move.b (a0)+,d2
 add.w d2,d1
 move.w d1,d2
 muls.w d6,d2
 asr.l #7,d2
 add.w d2,d0
 move.b (a0)+,d2
 add.w d3,d0
 add.w d4,d1
 trap #3
 dbra d5,stamp
 rts
.macro dot x,y,r
 .byte 64+\x,64+\y,\r
.endm
girl:
 dot -4,-52,13
 dot -6,-55,12
 dot 6,-51,4
 dot 1,-45,6
 dot -4,-40,5
 dot -4,-32,7
 dot -4,-26,9
 dot -4,-19,10
 dot -4,-12,12
 dot -3,-8,13
 dot -13,-5,7
 dot 5,-29,4
 dot 11,-29,4
 dot 15,-31,4
 dot 20,-34,5
 dot -18,-55,6
 dot -22,-51,7
 dot -27,-44,6
 dot -32,-42,4
 dot -36,-44,2
 dot -17,-56,3
 dot -19,-59,3
 dot -15,-53,2
 dot 7,-7,8
 dot 14,-6,6
 dot 17,-3,5
 dot 19,2,5
 dot 20,7,4
 dot 22,12,3
 dot 23,16,3
 dot 24,19,3
 dot 25,21,4
 dot 29,21,4
 dot 33,20,3
boy:
 dot -1,-47,9
 dot -4,-52,6
 dot -6,-56,4
 dot 7,-46,3
 dot -1,-34,7
 dot -1,-28,8
 dot -1,-22,9
legs:
 dot -5,-14,4
 dot -5,-9,4
 dot -5,-4,4
 dot -3,0,5
 dot 4,-14,4
 dot 4,-9,4
 dot 4,-4,4
 dot 6,0,5
.even
| The view from the board. The lines converge high over my head.
| Signed X mirrors one sneaker. My right foot gets there first.
shoes:
 moveq #-1,d5
pair:
 move.w #-171,d1
cord:
 move.w d1,d0
 add.w d6,d0
 andi.w #7,d0
 lsl.w #3,d0
 trap #5
 move.w d1,d0
 asr.w #2,d0
 addi.w #188,d0
 muls.w d5,d0
 trap #1
 addi.w #9,d0
 trap #2
 addq.w #1,d1
 cmpi.w #112,d1
 blt.s cord
 cmpi.w #6,d7
 bge nextFoot
 move.w d5,d4
 muls.w #-8,d4
 move.w a6,d0
 asr.w #1,d0
 sub.w d0,d4
 addi.w #55,d4
 move.w #143,d3
leather:
 move.w d3,d1
 add.w d4,d1
 moveq #26,d2
 tst.w d3
 bpl.s ankle
 lea toe(pc),a0
 move.b 26(a0,d3.w),d2
 bra.s curve
ankle:
 cmpi.w #74,d3
 bge.s curve
 move.w d3,d0
 asr.w #3,d0
 sub.w d0,d2
curve:
 moveq #0,d0
 bsr stitch
 subq.w #3,d2
 moveq #110,d0
 cmpi.w #-7,d3
 blt.s white
 cmpi.w #40,d3
 blt.s face
 moveq #25,d0
 cmpi.w #74,d3
 bge.s face
 cmpi.w #60,d3
 blt.s white
 moveq #115,d0
 cmpi.w #64,d3
 ble.s face
white:
 move.w #229,d0
face:
 | A warmer edge down the side and a highlight on the toe.
 move.w d0,a0
 subi.w #17,d0
 bsr.s stitch
 subq.w #4,d2
 move.w a0,d0
 bsr.s stitch
 cmpi.w #36,d3
 bge.s loopFoot
 cmpi.w #5,d3
 blt.s loopFoot
 move.w d3,d0
 andi.w #7,d0
 cmpi.w #2,d0
 bgt.s loopFoot
 moveq #14,d2
 moveq #50,d0
 bsr.s stitch
 moveq #11,d2
 move.w #241,d0
 bsr.s stitch
loopFoot:
 subq.w #1,d3
 cmpi.w #-26,d3
 bge leather
nextFoot:
 addq.w #2,d5
 cmpi.w #1,d5
 ble pair
 rts
stitch:
 trap #5
 move.w d3,d0
 asr.w #2,d0
 addi.w #50,d0
 muls.w d5,d0
 sub.w d2,d0
 trap #1
 add.w d2,d0
 add.w d2,d0
 trap #2
 rts
toe:
 .byte 5,9,12,14,16,17,18,19,20,21,22,22,23,23,24,24,25,25,25,26,26,26,26,26,26,26
| The machine we taught to see on Disk 01. When it opens its eye
| at 42 seconds, the person who was listening is in the pupil.
machine:
 cmpi.w #16,d7
 bge songsky
 bsr stars
 cmpi.w #12,d7
 bge summers
 moveq #15,d5
lid:
 move.w #244,d0
 move.w d5,d2
 lsl.w #4,d2
 sub.w d2,d0
 trap #5
 move.w #256,d4
lash:
 move.w d4,d0
 bsr cos0
 move.w d5,d3
 addi.w #217,d3
 muls.w d3,d0
 asr.l #7,d0
 move.w d4,d1
 bsr sin1
 move.w d1,d2
 bpl.s top
 neg.w d2
top:
 muls.w d2,d1
 asr.l #7,d1
 move.w d5,d2
 addi.w #109,d2
 muls.w d2,d1
 asr.l #7,d1
 subi.w #30,d1
 cmpi.w #256,d4
 bne.s draw
 trap #1
draw:
 trap #2
 subq.w #2,d4
 bpl.s lash
 dbra d5,lid
 ink 12
 moveq #0,d0
 moveq #-30,d1
 moveq #106,d2
 trap #3
 move.w d6,d0
 subi.w #1300,d0
 bpl.s found
 moveq #0,d0
found:
 cmpi.w #47,d0
 ble.s dilate
 moveq #47,d0
dilate:
 addi.w #38,d0
 move.w d0,a2
 move.w #255,d5
iris:
 move.w d5,d0
 muls.w #37,d0
 add.w d6,d0
 bsr sin0
 move.w d0,d4
 asr.w #1,d0
 addi.w #153,d0
 trap #5
 move.w d5,d3
 bsr sin3
 move.w d5,d2
 bsr cos2
 asr.w #4,d4
 addi.w #98,d4
 bsr radial
 trap #1
 move.w a2,d4
 bsr radial
 trap #2
 dbra d5,iris
 move.w a2,d2
 move.w d6,d0
 subi.w #1336,d0
 lsl.w #5,d0
gaze:
 trap #5
 moveq #0,d0
 moveq #-30,d1
 trap #3
 cmpi.w #1344,d6
 bge.s reflection
 ink 240
 moveq #-26,d0
 moveq #-55,d1
 moveq #9,d2
 trap #3
 | Open like the shutter of a camera as the machine wakes up.
 move.w d6,d5
 subi.w #1152,d5
 lsl.w #2,d5
 ink 0
blink:
 cmpi.w #126,d5
 bge caption
 moveq #-30,d1
 sub.w d5,d1
 bsr span
 moveq #-30,d1
 add.w d5,d1
 bsr span
 addq.w #1,d5
 bra.s blink
reflection:
 move.w a6,d0
 asr.w #1,d0
 move.w d0,a6
 ink 0
 bsr swing
 bra caption
cos2:
 addi.w #64,d2
sin2:
 sin d2
 rts
cos3:
 addi.w #64,d3
sin3:
 sin d3
 rts
radial:
 move.w d2,d0
 muls.w d4,d0
 asr.l #7,d0
 move.w d3,d1
 muls.w d4,d1
 asr.l #7,d1
 subi.w #30,d1
 rts

| Advance 25/64 of a ring per tick for 256 ticks. The viewer
| travels exactly 100 rings in eight seconds. Keep 32 in view.
summers:
 moveq #31,d5
band:
 move.w d5,d4
 lsl.w #6,d4
 move.w d6,d3
 cmpi.w #14,d7
 bge.s pulse
 muls.w #25,d3
 bra.s speed
pulse:
 lsl.w #2,d3
speed:
 add.w d3,d4
 andi.w #2047,d4
 lsr.w #3,d4
 move.w d4,d0
 lsl.w #1,d0
 add.w d6,d0
 bsr sin0
 asr.w #2,d0
 add.w d4,d0
 trap #5
 move.w d6,d0
 lsl.w #1,d0
 sub.w d4,d0
 bsr sin0
 asr.w #1,d0
 move.w d0,a1
 muls.w d4,d4
 lsr.l #7,d4
 addq.w #8,d4
 move.w #256,d2
arc:
 move.w d2,d0
 muls.w #5,d0
 add.w d4,d0
 add.w d6,d0
 bsr sin0
 asr.w #3,d0
 move.w d2,d3
 lsl.w #1,d3
 sub.w d4,d3
 sub.w d6,d3
 bsr sin3
 asr.w #3,d3
 add.w d0,d3
 addi.w #256,d3
 muls.w d4,d3
 asr.l #8,d3
 move.w d2,d0
 bsr cos0
 muls.w d3,d0
 asr.l #7,d0
 move.w d2,d1
 bsr sin1
 muls.w d3,d1
 asr.l #7,d1
 cmpi.w #14,d7
 bge.s hush
 add.w a1,d0
 bra.s core
hush:
 asr.w #1,d1
core:
 subi.w #30,d1
 cmpi.w #256,d2
 bne.s path
 trap #1
path:
 trap #2
 subq.w #4,d2
 bpl arc
 dbra d5,band
 cmpi.w #14,d7
 blt caption
 | One seed above the ripples. A vertical slant to every stroke
 | sets the long axis of the nut. A5 gives the rounded profile.
 move.w a6,d1
 asr.w #4,d1
 subq.w #7,d1
 move.w d1,a2
 ink 181
 moveq #37,d5
stem:
 move.w d5,d0
 muls.w d5,d0
 asr.w #6,d0
 addi.w #12,d0
 move.w a2,d1
 subi.w #52,d1
 sub.w d5,d1
 moveq #4,d2
 trap #3
 dbra d5,stem
 moveq #-64,d5
shell:
 move.w d5,d3
 bsr cos3
 move.w d5,d4
 sin d4
 muls.w #44,d4
 asr.l #7,d4
 move.w d5,d0
 add.w d0,d0
 addi.w #55,d0
 bsr cos0
 asr.w #1,d0
 addi.w #160,d0
 trap #5
 moveq #-19,d1
 move.w d3,d2
 asr.w #1,d2
 sub.w d1,d2
 bsr.s grain
 move.w d5,d4
 sin d4
 muls.w #50,d4
 asr.l #7,d4
 move.w d4,d0
 neg.w d0
 addi.w #112,d0
 trap #5
 move.w d3,d1
 neg.w d1
 muls.w #39,d1
 asr.l #7,d1
 subi.w #18,d1
 move.w d3,d2
 asr.w #4,d2
 subi.w #16,d2
 sub.w d1,d2
 bsr.s grain
 addq.w #1,d5
 cmpi.w #64,d5
 ble shell
 bra.s scales
grain:
 move.w d1,d0
 asr.w #2,d0
 neg.w d0
 add.w d4,d0
 add.w a2,d1
 move.w d2,d3
 asr.w #2,d3
 move.w d4,a1
 moveq #2,d4
repeat:
 trap #1
 add.w d2,d1
 sub.w d3,d0
 trap #2
 sub.w d2,d1
 add.w d3,d0
 addq.w #1,d0
 dbra d4,repeat
 move.w a1,d4
 rts
scales:
 moveq #2,d5
row:
 moveq #-48,d4
scale:
 move.w d4,d0
 neg.w d0
 addi.w #84,d0
 trap #5
 move.w d4,d0
 bsr sin0
 muls.w #47,d0
 asr.l #7,d0
 move.w d4,d1
 bsr cos1
 asr.w #4,d1
 add.w a2,d1
 subi.w #44,d1
 move.w d5,d2
 muls.w #10,d2
 add.w d2,d1
 addi.w #11,d0
 sub.w d5,d0
 moveq #6,d2
 trap #3
 subq.w #2,d1
 move.w d0,d3
 move.w d4,d0
 neg.w d0
 addi.w #146,d0
 trap #5
 move.w d3,d0
 trap #3
 addi.w #11,d4
 cmpi.w #51,d4
 blt.s scale
 dbra d5,row
 ink 240
 moveq #-28,d0
 move.w a2,d1
 addq.w #6,d1
 moveq #7,d2
 trap #3
 subq.w #2,d0
 addi.w #12,d1
 moveq #3,d2
 trap #3
 bra caption

| The four notes are a constellation. Read the same pitch bytes
| the sound routine used. One MIDI semitone is eight scan lines.
songsky:
 moveq #103,d0
 move.w d0,a4
 bsr lake
constellation:
 moveq #0,d5
bell:
 move.w d5,d4
 lsl.w #5,d4
 neg.w d4
 add.w d6,d4
 cmpi.w #23,d7
 blt.s taps
 subi.w #896,d4
taps:
 subi.w #2048,d4
 bmi caption
 move.w d5,d3
 lsl.w #2,d3
 lea tune(pc),a0
 moveq #0,d1
 move.b (a0,d3.w),d1
 neg.w d1
 addi.w #54,d1
 lsl.w #3,d1
 move.w a4,d3
 subi.w #103,d3
 asr.w #1,d3
 add.w d3,d1
 move.w d5,d3
 muls.w #84,d3
 subi.w #126,d3
 ink 148
 move.w d3,d0
 move.w d3,a0
 tst.w d5
 beq.s first
 trap #2
first:
 moveq #16,d2
 sub.w d4,d2
 bpl.s flare
 move.w d4,d2
 lsl.w #2,d2
 bsr sin2
 asr.w #6,d2
flare:
 addq.w #7,d2
 move.w d2,d4
glare:
 move.w #255,d0
 move.w d2,d3
 lsl.w #3,d3
 sub.w d3,d0
 trap #5
 move.w a0,d0
 trap #3
 dbra d2,glare
 add.w d4,d4
 sub.w d4,d0
 trap #1
 add.w d4,d0
 add.w d4,d0
 trap #2
 sub.w d4,d0
 sub.w d4,d1
 trap #1
 add.w d4,d1
 add.w d4,d1
 trap #2
 sub.w d4,d1
 trap #1
 addq.w #1,d5
 cmpi.w #4,d5
 blt bell
 bra caption

| Harmonic roots, inner voices, and the index of each bell pattern.
| 0 and 1 together are the four notes from the letter on the shelf.
score:
 .byte 38,45,52,0,  38,45,53,1
 .byte 34,41,50,2,  36,43,52,3
 .byte 31,43,50,4,  38,45,53,5
 .byte 34,41,53,6,  36,43,52,7
 .byte 38,45,53,0,  33,45,55,1
 .byte 34,41,50,0,  36,43,52,1
 .byte 38,45,53,8,  36,43,52,9
 .byte 34,41,53,2,  33,40,48,10
 .byte 31,38,46,4,  33,45,49,11
 .byte 38,45,52,12, 36,43,50,13
 .byte 34,41,50,14, 33,40,52,15
 .byte 38,45,53,0,  38,45,52,1
 .byte 31,38,53,16, 34,41,50,17
 .byte 36,43,52,18, 33,40,52,19
 .byte 34,41,50,2,  36,43,52,3
 .byte 31,38,46,4,  33,40,49,11
 .byte 38,45,52,0,  38,45,53,1
 .byte 34,41,50,2,  36,43,52,3
 .byte 38,45,53,6,  36,43,52,7
 .byte 34,41,50,2,  31,38,53,4
 .byte 33,40,50,10, 33,40,49,11
 .byte 38,45,54,0,  35,42,50,1
 .byte 31,43,54,20, 33,45,52,21
 .byte 38,45,54,0,  31,43,50,1
 .byte 38,45,54,22, 38,45,52,15
tune:
 .byte 62,0,0,0,57,0,0,0,  64,0,0,0,69,0,0,0
 .byte 65,0,0,67,65,0,62,0, 64,0,60,0,55,0,0,0
 .byte 58,0,62,0,69,0,67,0, 65,0,0,0,62,0,0,0
 .byte 62,65,69,0,74,0,77,0, 76,0,72,67,64,0,0,0
 .byte 50,0,0,0,45,0,0,0, 52,0,0,0,57,0,0,0
 .byte 64,0,60,0,57,0,55,0, 52,0,57,0,61,0,64,0
 .byte 50,57,64,69,74,69,64,57, 48,55,60,64,72,64,60,55
 .byte 58,0,65,69,74,0,0,0, 0,0,0,0,0,0,0,0
 .byte 55,62,65,69,70,69,65,62, 58,62,65,69,74,69,65,62
 .byte 60,64,67,72,76,72,67,64, 57,64,69,72,76,72,69,64
 .byte 62,66,69,0,74,0,78,0, 76,0,73,69,64,0,0,0
 .byte 74,0,69,0,62,0,0,0
sunset:
 .byte 10,8,27, 24,18,48, 42,32,78, 70,48,106
 .byte 110,62,129, 153,74,132, 199,78,120, 237,91,103
 .byte 255,108,93, 255,137,98, 255,159,110, 255,185,105
 .byte 255,201,119, 255,217,139, 255,235,176, 255,249,210
midnight:
 .byte 5,6,22, 16,16,51, 27,33,86, 47,54,133
 .byte 66,81,169, 94,99,193, 142,118,201, 255,99,117
 .byte 253,165,156, 198,161,239, 87,177,222, 75,194,215
 .byte 114,215,222, 146,235,238, 198,246,236, 254,246,215
cuts:
 .byte 1,1,0,0,0,0, 0,0,0,1,0,0, 1,0,1,0,1,0, 1,0,1,0,1,0,0,0
subtitle: .asciz "Y O U R   T U R N"
story:
 .asciz "ASCENSION III"
 .asciz "I'M EIGHT. OUR OAK IS 100."
 .asciz "YOU PLANTED IT FOR ME."
 .asciz "LOOK. I CAN KICK THE SUN."
 .asciz "I SING TWO NOTES OUT."
 .asciz "TWO COMING BACK."
 .asciz "MY LITTLE BROTHER HUMS."
 .asciz "HE ASKS WHO GAVE ME"
 .asciz "MY VERY FIRST PUSH."
 .asciz "I WAKE YOUR OLD MACHINE."
 .asciz "WHO WAS LISTENING?"
 .asciz "I WAS."
 .asciz "I PRESS MY EAR TO THE OAK."
 .asciz "A HUNDRED SUMMERS IN,"
 .asciz "I HEAR YOU PAT THE EARTH"
 .asciz "OVER ONE SMALL ACORN."
 .asciz "FOUR SOFT TAPS."
 .asciz "YOU KNEW MY SONG."
 .asciz "I TELL HIM IT WAS YOU."
 .asciz "I LET MY LEGS GO STILL."
 .asciz "YOU NEVER GOT A TURN."
 .asciz "I SAVED YOU THE LAST ONE."
 .asciz "HOLD ON TIGHT."
 .asciz "LET ME PUSH."
 .asciz "YOUR TURN."
 .even
wave:  | One scratch word per phase in RAM immediately after the disk.

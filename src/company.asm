; COMPANY · 4KB 07
; NMOS 6510, VIC-II, one SID. Assembled by 64tass for a stock C64.
; This is the load image inside the SYS program. The unpacker puts it at $4000.
;
; $0400 screen   $0800 sprites   $1600 SID periods   $2000 bitmap
; $4000 film     $6000 tables    $6c00 generated code   $9000-$cfff projections
; The VIC stays in bank 0. Sprite patterns avoid its $1000-$1fff character ROM.
; The desk reads the two-byte script pointer at $28, the visible part in $06,
; the ready flag at $08 and the lead pitch at $21. No host calls are made.
        * = $4000

sync    = $05
last    = $06
clock   = $07
ready   = $08
phase   = $09
ntsc    = $0a
skip    = $0b
dst     = $0c
src     = $0e
pos     = $10
temp    = $12
count   = $13
row     = $14
col     = $15
radius  = $16
angle   = $17
line    = $18
value   = $19
mode    = $1a
msg     = $1b
ink     = $1f
; $20-$2f are private to the interrupt player
style   = $31
kind    = $32
x1      = $33
x2      = $34
mask    = $35
slope   = $36
width   = $38
swingy  = $3a
star    = $3b
cursor  = $3c
stripe  = $3e

screen  = $0400
pixels  = $2000
top     = screen+44
sprite  = $0800
rlo     = $300
rhi     = $200
light   = $6000
tide    = $6200
ramp    = $6400
sine    = $6500
dimmer  = $6700
square  = $6800
columns = $6a00
bits    = $6b00
attack  = $25
sung    = $26
notes   = $40
kernel  = $6c00

boot    sei
        cld
        ; Recover the curves in place using one accumulator.
gap     = (-len(curves)) & 255
        lda #<(curves-gap)
        sta src
        lda #>(curves-gap)
        sta src+1
        ldx #((len(curves)+255) >> 8)
        ldy #gap
        lda #0
-       clc
        adc (src),y
        sta (src),y
        iny
        bne -
        inc src+1
        dex
        bne -
reboot  sei
        ldx #$ff
        txs
        lda #$2f
        sta $00
        lda #$35
        sta $01
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #3
        sta $dd02
        sta $dd00
        ldx #0
        txa
        sta $d011
-       sta screen,x
        sta screen+$100,x
        sta screen+$200,x
        sta screen+$300,x
        inx
        bne -
        ldx #$40
-       sta $01,x
        sta $d000-1,x
        dex
        bne -
        lda #$18
        sta $d018
        lda #8
        sta $d016
        ; Wait for the high half of the raster count. Only PAL passes 270.
-       bit $d011
        bmi -
-       bit $d011
        bpl -
-       lda $d012
        cmp #14
        bcs +
        bit $d011
        bmi -
        inc ntsc
+       jsr init
        jsr tables
        lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        lda #<leave
        sta $fffa
        lda #>leave
        sta $fffb
        ; Start after the stage, before the captions. Even the short
        ; 262-line VIC has time to finish ahead of the last bad line.
        lda #208
        sta $d012
        lda #1
        sta $d019
        sta $d01a
        lda #<words
        sta $28
        sta msg
        lda #>words
        sta $29
        sta msg+1
        dec last
        cli
loop    lda sync
        beq loop
        lda #0
        sta sync
        lda part
        cmp #parts
        bcs done
        cmp last
        beq frame
        sta last
        jsr scene
frame   inc clock
        jsr render
        jsr subtitle
        jmp loop
; The music rests on its last frame. Read the real keyboard matrix.
; SPACE restarts from the already expanded image. No disk access.
done    lda #0
        sta $dc03
        lda #$ff
        sta $dc01
        sta $dc02
        lda #$7f
        sta $dc00
waitspace lda $dc01
        and #$10
        bne waitspace
        jmp reboot

irq     pha
        txa
        pha
        tya
        pha
        lda #1
        sta $d019
        ldx ntsc
        beq +
        dec skip
        bpl +
        lda #5
        sta skip
        bne restore
+       sta sync
        inc phase
        jsr play
restore pla
        tay
        pla
        tax
        pla
leave   rti

solo    = 0
        .include "company-music.inc"

; Expand a quarter wave to 256 phases, then generate a pair of
; two-page cyclic lighting maps and bitmap row pointers.
tables  ldx #64
-       txa
        eor #255
        clc
        adc #129
        tay
        lda quarter,x
        sta sine,x
        sta sine,y
        eor #$ff
        sta sine+128,x
        sta sine+128,y
        dex
        bpl -
        ldx #0
        ldy #$21
        lda #$60
-       sta rlo,x
        pha
        tya
        sta rhi,x
        txa
        and #7
        cmp #7
        pla
        bcc +
        adc #55
        bcc nextrow
        iny
nextrow iny
+       clc
        adc #1
        inx
        bne -
-       lda sine,x
        sta sine+256,x
        lsr
        sta light,x
        sta light+256,x
        txa
        asl
        tay
        lda sine,y
        lsr
        lsr
        sta tide,x
        sta tide+256,x
        txa
        and #15
        tay
        lda dark,y
        sta temp
        txa
        lsr
        lsr
        lsr
        lsr
        tay
        lda dark,y
        asl
        asl
        asl
        asl
        ora temp
        sta dimmer,x
        inx
        bne -
        rts

; A light field compiled to 576 straight-line fragments. With X the time
; coordinate each fragment takes 19 to 21 cycles including the screen write.
piece   lda light,x
        adc tide,x
        tay
        lda ramp,y
        sta top
endpiece
lightReturn = kernel+32*18*(endpiece-piece)
        .cerror lightReturn >= $9000, "Light program overflow"
scene   lda $d012
        cmp #248
        bcc scene
        lda #0
        sta ready
        sta attack
        sta $d015
        sta $d010
        sta $d01d
        sta $d017
        sta clock
        sta $d011
        ldx #$20
        jsr fill
        ldx #$04
        ldy #6
        jsr clear
        ldx last
        lda styles,x
        sta style
        and #3
        sta mode
        lda style
        and #12
        sta kind
        ldx last
        cpx #10
        bne +
        jsr heartgen
        jmp ++
+       jsr codegen
        jsr paint
+       jsr type
        jsr actors
        lda #0
        sta sync
-       lda sync
        beq -
        dec sync
        lda #$3b
        sta $d011
        inc ready
        rts

fill    ldy #32
clear   stx dst+1
        ldx #0
        stx dst
        sty count
        txa
        tay
-       sta (dst),y
        iny
        bne -
        inc dst+1
        dec count
        bne -
        rts

codegen lda #<kernel
        sta dst
        lda #>kernel
        sta dst+1
        lda #<top
        sta pos
        lda #>top
        sta pos+1
        lda #0
        sta row
again   lda #0
        sta col
each    ; Fold the four quadrants onto one 16 x 9 table.
        lda row
        cmp #9
        bcc +
        eor #255
        adc #17
+       asl
        asl
        asl
        asl
        sta temp
        lda col
        cmp #16
        bcc +
        eor #31
+       ora temp
        tax
        lda depth,x
        sta radius
        lda polar,x
        ldy col
        cpy #16
        bcc +
        eor #127
+       ldy row
        cpy #9
        bcc +
        eor #255
+       sta angle
        ldx mode
        beq spiral
        dex
        beq waves
        dex
        beq halo
        ; Sunset and its reflection.
        lda row
        cmp #12
        bcc +
        eor #255
        adc #22
+       sta radius
        asl
        adc radius
        asl
        asl
        sec
        sbc #96
        sta radius
        lda col
        asl
        adc row
        sta angle
        jmp readycell
halo    lda col
        asl
        asl
        asl
        sta radius
        lda row
        asl
        asl
        adc col
        sta angle
        jmp readycell
waves   lda angle
        asl
        adc radius
        sta angle
        jmp readycell
spiral  lda angle
        asl
        asl
        clc
        adc radius
        sta radius
        lda angle
        asl
        sta angle

readycell
        ldy #endpiece-piece-1
-       lda piece,y
        sta (dst),y
        dey
        bpl -
        ldy #1
        lda radius
        sta (dst),y
        ldy #4
        lda angle
        sta (dst),y
        ldy #11
        lda pos
        sta (dst),y
        iny
        lda pos+1
        sta (dst),y
        lda #endpiece-piece
        clc
        adc dst
        sta dst
        bcc +
        inc dst+1
+       inc pos
        bne +
        inc pos+1
+       inc col
        lda col
        cmp #32
        bne each
        lda pos
        adc #7
        sta pos
        bcc +
        inc pos+1
+       inc row
        lda row
        cmp #18
        bne again
        lda #$60
        ldy #0
        sta (dst),y
        rts

paint   lda style
        and #$f0
        sta temp
        ldx #0
-       txa
        lsr
        lsr
        lsr
        lsr
        ora temp
        tay
        lda colours,y
        sta ramp,x
        inx
        bne -
        lda kind
        beq sky
        ldx #143
scan    jsr maskrow
        jmp advance
maskrow jsr address
reflect
        lda kind
        cmp #4
        beq portraits
        ; Circle clipped at the horizon and reflected in the water.
        txa
        sec
        sbc #81
        bcs +
        eor #255
+       cmp #48
        bcs blank
        tay
        lda circle,y
        cpx #97
        bcc +
        sta temp
        txa
        and #1
        bne blank
        txa
        asl
        clc
        adc clock
        tay
        lda sine,y
        and #15
        eor temp
+       clc
        adc #128
        sta x2
        eor #255
        sta x1
        bne plotrow
portraits
        lda profile,x
        sta x1
        lda #255
        ldy last
        cpy #3
        beq +
        lda profile+8,x
        eor #255
+       sta x2
plotrow jmp span
blank   rts
advance dex
        cpx #255
        bne scan
        lda kind
        cmp #4
        bne +
        ldx #15
-       lda lid,x
        sta $2160+6*320+72,x
        lda last
        cmp #3
        beq skipother
        lda lid,x
        sta $2160+5*320+168,x
skipother dex
        bpl -
+       rts
lid     .byte 0,0,$80,$70,$3f,$07,0,0, 0,0,1,$0e,$fc,$e0,0,0

; Fill the interval x1..x2 of a single high-resolution scanline.
address lda rlo,x
        sta dst
        lda rhi,x
        sta dst+1
        rts
span    lda x2
        and #7
        tay
        lda leftbits+1,y
        eor #255
        sta mask
        lda x2
        and #$f8
        sta x2
        lda x1
        and #7
        tay
        lda leftbits,y
        pha
        lda x1
        and #$f8
        tay
        pla
-       cpy x2
        beq +
        sta (dst),y
        tya
        clc
        adc #8
        tay
        lda #$ff
        bne -
+       and mask
        sta (dst),y
        rts
leftbits .byte 255,127,63,31,15,7,3,1,0
sky     lda #171
        sta value
        sta temp
        ldx #143
-       jsr address
        ldy #0
-       lda value
        asl
        rol temp
        bcc +
        eor #$2d
+       sta value
        and temp
        sta (dst),y
        tya
        clc
        adc #8
        tay
        bne -
        dex
        cpx #255
        bne --
        rts

; Enlarge the seven title glyphs in software, then let the VIC double again.
large   lda #0
        sta stripe
        sta value
-       ldy stripe
        lda (src),y
        pha
        lsr
        lsr
        lsr
        lsr
        tax
        ldy value
        lda twice,x
        sta (cursor),y
        iny
        pla
        and #15
        tax
        lda twice,x
        sta (cursor),y
        iny
        iny
        sty value
        tya
        and #1
        bne -
        inc stripe
        lda stripe
        cmp #7
        bne -
        lda cursor
        clc
        adc #64
        sta cursor
        bcc +
        inc cursor+1
+       rts
twice   .byte 0,3,12,15,48,51,60,63,192,195,204,207,240,243,252,255

actors  lda kind
        cmp #12
        bne nonswing
        lda #$ff
        sta $d017
        sta $d01d
        ldx #5
-       lda #0
        sta $d027,x
        lda #32
        sta $07f8,x
        dex
        bpl -
        lda #33
        sta $07fa
        sta $07fd
        ldx #47
-       lda child,x
        sta sprite+64,x
        dex
        bpl -
        lda #7
        ldx last
        cpx #9
        bne +
        lda #63
+       sta $d015
        rts
nonswing
        ldx last
        cpx #10
        beq still
        cmp #8
        bne +
        lda #32
        sta $07f8
        sta $07f9
        lda #0
        sta $d027
        sta $d028
        lda #3
        sta $d015
        rts
+       ldx #7
-       lda #1
        sta $d027,x
        lda #32
        sta $07f8,x
        dex
        bpl -
        lda last
        bne flares
        lda #$7f
        sta $d015
        sta $d017
        sta $d01d
        lda #$40
        sta $d010
        ldx #6
-       txa
        ora #32
        sta $07f8,x
        dex
        bpl -
still   rts
flares  ldx #38
-       lda glint,x
        sta sprite,x
        dex
        bpl -
        lda #255
        ldx kind
        beq +
        lda #3
        ldx last
        cpx #8
        beq +
        cpx #7
        beq newtune
        cpx #12
        bne +
newtune lda #0
        sta sung
+       sta $d015
        rts

glint   .byte $02,0,0,$02,0,0,$02,0,0,$02,0,0,$07,0,0,$0f,$80,0,$ff,$f8,0
        .byte $0f,$80,0,$07,0,0,$02,0,0,$02,0,0,$02,0,0,$02,0,0
render  lda last
        beq title
        cmp #10
        beq heartbeat
        cmp #7
        beq duet
        cmp #8
        beq duet
        cmp #12
        beq duet
        lda kind
        cmp #12
        bne +
        jsr swing
        jmp ripple
+       cmp #8
        bcc orbit
        jsr birds
        ; Shimmer one line of water per frame.
ripple  lda clock
        and #15
        asl
        adc #98
        tax
        jsr address
        ldy #64
-       lda #0
        sta (dst),y
        tya
        clc
        adc #8
        tay
        cpy #192
        bne -
        jsr reflect
slow    ldy clock
        lda sine,y
        lsr
        lsr
        lsr
        tax
        clc
        jmp kernel

title   ldx #12
-       txa
        asl
        asl
        asl
        asl
        sta temp
        clc
        adc #72
        sta $d000,x
        lda temp
        clc
        adc clock
        tay
        lda sine,y
        lsr
        lsr
        lsr
        lsr
        clc
        adc #109
        sta $d001,x
        dex
        dex
        bpl -
        jmp fast

orbit   lda clock
        sta star
        ldx #14
-       ldy star
        lda sine,y
        ldy kind
        bne pair
        lsr
        sta temp
        lsr
        clc
        adc temp
        clc
        adc #84
        sta $d000,x
        rol $d010
        lda star
        asl
        clc
        adc star
        tay
        lda sine,y
        lsr
        clc
        adc #60
        sta $d001,x
        lda #32
        bne step
pair    lsr
        lsr
        lsr
        clc
        adc #163
        sta $d000,x
        ldy star
        lda sine+64,y
        lsr
        lsr
        clc
        adc #92
        sta $d001,x
        lda #128
step    clc
        adc star
        sta star
        dex
        dex
        bpl -
        lda kind
        bne slow
fast    ldx clock
        clc
        jmp kernel

; Four notes become a constellation. Each star leaves the mouth which
; sang it. Its final height is two pixels per semitone. The correction
; takes the fourth place, four pixels above the note it replaces.
duet    lda attack
        beq rising
        ldx sung
        cpx #8
        bcc +
        ldx #6
+       asl
        eor #255
        clc
        adc #158
        sta notes,x
        lda #136
        sta $d001,x
        lda #197
        ldy tone
        cpy #$40
        bne +
        lda #158
+       sta $d000,x
        lda $d015
        sec
        rol
        and #15
        sta $d015
        inx
        inx
        stx sung
        lda #0
        sta attack
rising  ldx sung
        beq drift
-       dex
        dex
        lda $d001,x
        cmp notes,x
        beq +
        sec
        sbc #1
        sta $d001,x
+       lda $d000,x
        cmp seats,x
        beq +
        bcc right
        sbc #2
right   clc
        adc #1
        sta $d000,x
+       cpx #0
        bne -
drift   jmp slow
seats   .byte 158,0,172,0,186,0,200

; A pair of swallows over the water.
birds   lda beat
        asl
        adc beat
        sta temp
        lda counter
        lsr
        clc
        adc temp
        adc #53
        sta $d000
        adc #32
        sta $d002
        lda #0
        rol
        asl
        sta $d010
        ldx clock
        lda sine,x
        lsr
        lsr
        lsr
        adc #78
        sta $d001
        lda sine+32,x
        lsr
        lsr
        lsr
        adc #71
        sta $d003
        txa
        and #16
        tay
        ldx #0
-       lda wings,y
        sta sprite,x
        iny
        inx
        cpx #15
        bne -
        rts
wings   .byte $80,$01,0,$60,$06,0,$38,$1c,0,$0c,$30,0,$03,$c0,0,0
        .byte 0,0,0,0,0,0,$7c,$3e,0,$03,$c0,0,$01,$80,0

; Chain two doubled sprites down one freshly drawn line. Two notes
; travelling out and two coming back: 192 PAL frames per oscillation.
swing   lda beat
        asl
        asl
        asl
        sta temp
        lda counter
        cmp #3
        adc temp
        tax
        lda sine+192,x
        sta temp
        lsr
        lsr
        eor #255
        sec
        adc temp
        sec
        sbc #96
        sta slope
        lda #255
        adc #0
        sta ink
        txa
        asl
        tay
        lda sine+64,y
        lsr
        lsr
        lsr
        lsr
        lsr
        eor #7
        clc
        adc #51
        sta swingy

        lda #0
        ldx #0
        ldy #8
-       clc
        adc slope
        sta temp
        tya
        adc ink
        tay
        lda rope,y
        sta sprite,x
        lda rope+8,y
        sta sprite+1,x
        lda temp
        inx
        inx
        inx
        cpx #63
        bne -
        asl
        tya
        rol
        sec
        sbc #16
        sta width
        lda #168
        ldx last
        cpx #9
        bne +
        lda #126
+       ldx #0
chain   sta $d000,x
        clc
        adc width
        sta $d002,x
        lda width
        cmp #128
        ror
        clc
        adc $d002,x
        sec
        sbc #8
        sta $d004,x
        lda swingy
        sta $d001,x
        clc
        adc #42
        sta $d003,x
        adc #14
        sta $d005,x
        cpx #6
        beq +
        ldx #6
        lda #210
        bne chain
+       rts

rope    .byte 128,64,32,16,8,4,2,1
        .fill 8,0
        .byte 128,64,32,16,8,4,2,1
child
        .byte %00000011,%11000000,%00000000
        .byte %00000111,%11100000,%00000000
        .byte %00111111,%11110000,%00000000
        .byte %01110111,%11101000,%00000000
        .byte %01100011,%11101000,%00000000
        .byte %01000001,%11001000,%00000000
        .byte %00000001,%10001100,%00000000
        .byte %00000011,%11001100,%00000000
        .byte %00000011,%11110000,%00000000
        .byte %00000111,%11000000,%00000000
        .byte %00000111,%10000000,%00000000
        .byte %00001111,%11011110,%00000000
        .byte %00011111,%11110011,%10001100
        .byte %00111111,%11110001,%11111000
        .byte %00011111,%11111110,%00111100
        .byte %00000000,%00000000,%00000100

        .include "company-heart.inc"

; Two centered lines with a private eight-row typeface.
type    lda #>sprite
        sta cursor+1
        lda #0
        sta cursor
        sta line
next    ldy #0
-       lda (msg),y
        beq +
        iny
        bne -
+       sty count
        lda #40
        sec
        sbc count
        lsr
        sta col
        lda line
        asl
        adc #$3a
        sta dst+1
        lda line
        asl
        asl
        asl
        asl
        adc col
        asl
        asl
        asl
        bcc +
        inc dst+1
+       clc
        adc #$40
        sta dst
        bcc +
        inc dst+1
+       lda count
        beq pass
looptype ldy #0
        lda (msg),y
        cmp #32
        bcs space
        ldx #>font
        asl
        asl
        asl
        clc
        adc #<font
        bcc +
        inx
+       sta src
        stx src+1
        lda line
        ora last
        bne +
        jsr large
        jmp space
+       ldy #7
-       lda (src),y
        sta (dst),y
        dey
        bpl -
space   lda dst
        clc
        adc #8
        sta dst
        bcc +
        inc dst+1
+       jsr onward
        dec count
        bne looptype
pass    jsr onward
        inc line
        lda line
        cmp #2
        bne next
        ldx #39
-       lda #$10
        sta $0400+21*40,x
        dex
        bpl -
        rts
onward  inc msg
        bne +
        inc msg+1
+       rts

; Let the audience hear a line before they read it. The last intertitle
; appears on the exact step where the other singer corrects the note.
cue     .byte 8,24,255,255,255,24,16,255,16,20,32,24,52
dark    .byte 0,15,9,14,6,11,0,10,9,0,8,0,11,5,6,12
subtitle
        ldx last
        lda beat
        cmp cue,x
        bne +
        lda counter
        cmp #1
        bne endsub
        ldx #39
        lda #$30
-       sta screen+23*40,x
        dex
        bpl -
endsub  rts
+       cmp #60
        bcc endsub
        cpx #12
        beq endsub
        lda counter
        cmp #2
        bne fadeink
        cpx #10
        beq endsub
        ldx #0
-       ldy ramp,x
        lda dimmer,y
        .for i:=0,i<16,i+=1
        sta ramp+i,x
        .endfor
        txa
        clc
        adc #16
        tax
        cpx #192
        bne -
        rts
fadeink cmp #3
        bne endsub
        ldx #7
-       lda $d027,x
        and #15
        tay
        lda dark,y
        sta $d027,x
        dex
        bpl -
        ldx screen+21*40
        ldy screen+23*40
        lda dimmer,x
        ldx #39
-       sta screen+21*40,x
        pha
        lda dimmer,y
        sta screen+23*40,x
        pla
        dex
        bpl -
        rts

styles  .byte $00,$11,$2b,$36,$46,$2f,$5f,$66,$76,$2f,$10,$46,$76
; Each pair is two VIC-II colours. Background and silhouette share one byte.
colours .byte $00,$00,$00,$60,$b0,$60,$b6,$46,$46,$e6,$e4,$3e,0,0,0,0
        .byte $00,$00,$60,$60,$46,$46,$e6,$3e,$1e,$13,$17,$11,0,0,0,0
        .byte $16,$16,$14,$14,$12,$12,$18,$1a,$1a,$17,$17,$17,0,0,0,0
        .byte $60,$60,$40,$40,$20,$80,$a0,$a0,$70,$70,$10,$10,0,0,0,0
        .byte $60,$60,$40,$40,$e0,$c0,$30,$d0,$70,$70,$10,$10,0,0,0,0
        .byte $16,$16,$14,$14,$1e,$13,$13,$1d,$17,$17,$1d,$13,0,0,0,0
        .byte $b0,$60,$60,$60,$40,$40,$e0,$e0,$30,$30,$e0,$e0,0,0,0,0
        .byte $60,$60,$60,$40,$40,$20,$80,$80,$a0,$a0,$80,$20,0,0,0,0
; Consecutive radii and slopes change slowly. Take their first
; differences at assembly time, before the LZ pass.
curves  .virtual *
circle  .for i:=0,i<48,i+=1
        .byte round(sqrt(48*48-i*i))
        .endfor
profile .byte 29,35,43,48,52,57,61,65 ; forehead
        .byte 68,70,72,74,76,78,80,81
        .byte 82,83,85,86,87,88,89,90
        .byte 91,92,93,93,94,95,95,96
        .byte 96,97,97,98,98,98,99,99
        .byte 100,100,100,100,100,100,99,99
        .byte 98,97,97,97,97,97,98,98 ; bridge
        .byte 99,100,101,102,103,104,105,106
        .byte 107,108,109,110,111,111,110,109
        .byte 106,101,100,100,100,100,101,102
        .byte 103,104,103,101,98,102,103,102
        .byte 100,99,98,98,99,99,99,100
        .byte 100,100,99,99,98,97,95,92
        .byte 86,78,75,73,72,71,70,70 ; neck
        .byte 69,69,69,69,69,69,69,69
        .byte 70,70,71,71,72,73,74,75
        .byte 77,79,81,83,85,88,90,93
        .byte 96,100,103,107,110,113,116,119
        .byte 121,122,123,123,124,124,124,124

quarter .for i:=0,i<=64,i+=1
        .byte round(127.5+127.5*sin(i*pi/128))
        .endfor
polar   .for i:=0,i<144,i+=1
        .byte round(atan((8.5-(i>>4))/(15.5-(i&15)))*128/pi)
        .endfor
depth   .for i:=0,i<144,i+=1
        .byte round(1800/sqrt((8.5-(i>>4))**2+(15.5-(i&15))**2))&255
        .endfor

hx      .for i:=0,i<32,i+=1
        .byte round(101*sin((i+0.5)*pi/32)**3)
        .endfor
hy      .for i:=0,i<32,i+=1
t       := (i+0.5)*pi/32
        .byte round(60-4.55*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))) & 254
        .endfor
        .endvirtual
        .byte (curves[:] - ((0,) .. curves[:-1])) & 255

font
        .byte $00,$00,$00,$00,$00,$00,$00,$00
        .byte $38,$6c,$c6,$c6,$fe,$c6,$c6,$00 ; A
        .byte $fc,$c6,$c6,$fc,$c6,$c6,$fc,$00
        .byte $3c,$66,$c0,$c0,$c0,$66,$3c,$00
        .byte $f8,$cc,$c6,$c6,$c6,$cc,$f8,$00
        .byte $fe,$c0,$c0,$f8,$c0,$c0,$fe,$00
        .byte $fe,$c0,$c0,$fc,$c0,$c0,$c0,$00
        .byte $3c,$66,$c0,$ce,$c6,$66,$3e,$00
        .byte $c6,$c6,$c6,$fe,$c6,$c6,$c6,$00
        .byte $7e,$18,$18,$18,$18,$18,$7e,$00
        .byte $3e,$0c,$0c,$0c,$0c,$cc,$78,$00
        .byte $c6,$cc,$d8,$f0,$d8,$cc,$c6,$00
        .byte $c0,$c0,$c0,$c0,$c0,$c0,$fe,$00
        .byte $c6,$ee,$fe,$d6,$c6,$c6,$c6,$00
        .byte $c6,$e6,$f6,$de,$ce,$c6,$c6,$00
        .byte $7c,$c6,$c6,$c6,$c6,$c6,$7c,$00
        .byte $fc,$c6,$c6,$fc,$c0,$c0,$c0,$00
        .byte $7c,$c6,$c6,$c6,$d6,$dc,$76,$00
        .byte $fc,$c6,$c6,$fc,$d8,$cc,$c6,$00
        .byte $7c,$c6,$c0,$7c,$06,$c6,$7c,$00
        .byte $7e,$18,$18,$18,$18,$18,$18,$00
        .byte $c6,$c6,$c6,$c6,$c6,$c6,$7c,$00
        .byte $c6,$c6,$c6,$c6,$c6,$6c,$38,$00
        .byte $c6,$c6,$c6,$d6,$fe,$ee,$c6,$00
        .byte $c6,$c6,$6c,$38,$6c,$c6,$c6,$00
        .byte $66,$66,$66,$3c,$18,$18,$18,$00
        .byte $fe,$06,$0c,$18,$30,$60,$fe,$00
        .byte $00,$00,$00,$00,$00,$18,$18,$00
        .byte $00,$00,$00,$00,$00,$18,$18,$30
        .byte $7c,$c6,$06,$0c,$18,$00,$18,$00
        .byte $18,$18,$30,$00,$00,$00,$00,$00
        .byte $00,$00,$00,$7e,$00,$00,$00,$00

        .enc "poem"
        .cdef "AZ",1
        .cdef "  ",32
        .tdef ".,?'-",[27,28,29,30,31]
words
        .null "COMPANY"
        .null "WHAT IS THE MEANING OF LIFE?"
        .null "I ASKED THE STARS."
        .null "THEY HAD PLENTY OF TIME TO THINK."
        .null "MY MOTHER HAD ONE AFTERNOON."
        .null ""
        .null "SHE NO LONGER KNEW MY NAME."
        .null ""
        .null "I PULLED MY CHAIR CLOSER."
        .null ""
        .null "WHEN SHE PUSHED ME ON THE SWING,"
        .null "SHE USED TO SING FOUR NOTES."
        .null "TWO GOING OUT."
        .null "TWO COMING BACK."
        .null "I SANG THE FIRST TWO."
        .null ""
        .null "I WAITED."
        .null "SHE SANG THE OTHER TWO."
        .null "FOR A MOMENT WE WERE BOTH"
        .null "ON THAT SWING."
        .null "THE STARS NEVER ANSWERED ME."
        .null "SHE DID."
        .null "I THINK WE ARE HERE"
        .null "TO KEEP EACH OTHER COMPANY."
        .null "THEN I SANG THE LAST NOTE WRONG."
        .null "JUST TO HEAR HER FIX IT."

; BETWEEN - a self portrait in three voices, for a PAL Commodore 64.
; 64tass, standard NMOS instructions. RUN or SYS 2061.
; $0400 colour pairs, $1800 sprites, $2000 bitmap, $4000 trail history.
; All tables, letters, instruments and words travel in the PRG.

        * = $0801
        .word basic_end, 10
        .byte $9e
        .text "2061"
        .byte 0
basic_end .word 0

sid     = $d400
counter = $02
beat    = $03
part    = $04
last    = $05
sync    = $06
clock   = $07
ink     = $08
draw    = $09
ptr     = $0a
msg     = $0c
tgt     = $0e
src     = $10
old     = $12
a1      = $14
a2      = $15
a3      = $16
a4      = $17
d1      = $18
d2      = $19
d3      = $1a
d4      = $1b
tmp     = $1c
column  = $1d
height  = $1e
mask    = $1f
chord   = $20
note    = $21
phrase  = $22
step    = $23
oldhi   = $24
oldmask = $26
rowslo  = $300
rowshi  = $380

start   sei
        cld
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
        lda #$08
        sta $d016
        lda #$18
        sta $d018
        lda #0
        sta $d020
        sta $d021
        sta $d011
        sta $d015
        sta $d01b
        sta $d01c
        ldx #$28
-       sta $01,x
        sta sid-1,x
        dex
        bne -
        ; Row pointers for the 256 x 128 drawing area, origin (32,8).
        lda #$60
        ldy #$21
row     sta rowslo,x
        pha
        tya
        sta rowshi,x
        pla
        clc
        adc #1
        inx
        pha
        txa
        and #7
        bne shortrow
        pla
        clc
        adc #56
        bcc +
        iny
+       iny
        jmp nextrow
shortrow pla
nextrow cpx #128
        bne row

        jsr title
        lda #$ff
        sta last
        lda #<words
        sta msg
        lda #>words
        sta msg+1
        lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        lda #<rti_only
        sta $fffa
        lda #>rti_only
        sta $fffb
        lda #252
        sta $d012
        lda #1
        sta $d019
        sta $d01a
        cli
loop    lda sync
        beq loop
        lda #0
        sta sync
        lda part
        cmp #10
        bcs done
        cmp last
        beq same
        sta last
        jsr scene
same    inc clock
        jsr type
        jsr cursor
        lda part
        beq float
        cmp #1
        beq blocks
        cmp #4
        beq blocks
        cmp #6
        beq blocks
        cmp #7
        beq blocks
        cmp #3
        beq water
        cmp #9
        beq water
        jmp traces
water   jsr sea
        jmp loop
float   ldx #12
        lda clock
        asl
        sta tmp
-       ldy tmp
        lda wave,y
        lsr
        lsr
        lsr
        clc
        adc #109
        sta $d001,x
        lda tmp
        adc #9
        sta tmp
        dex
        dex
        bpl -
        jmp traces
done    jmp done

; A screen cut blanks the bitmap and the ring of old point addresses.
scene   lda #$2b
        sta $d011
        lda #0
        sta $d015
        sta clock
        sta draw
        sta ptr
        ldx #$20
        ldy #0
-       stx ptr+1
-       sta (ptr),y
        iny
        bne -
        inx
        cpx #$4c
        bne --
        ldx #0
        lda #$10
-       sta $0400,x
        sta $0500,x
        sta $0600,x
        sta $0700,x
        inx
        bne -
        ldx #6
-       txa
        clc
        adc #$60
        sta $07f8,x
        dex
        bpl -
        lda #$40
        sta old+1
        lda #0
        sta old
        lda #<$3900   ; bitmap line 160
        sta tgt
        lda #>$3900
        sta tgt+1
        jsr center
        ldx part
        lda colors,x
        sta ink
        lda #$28
        sta ptr
        lda #4
        sta ptr+1
-       ldy #39
        lda ink
        and #31
        tax
        lda prism,x
-       sta (ptr),y
        dey
        bpl -
        clc
        lda ptr
        adc #40
        sta ptr
        bcc +
        inc ptr+1
+       inc ink
        lda ptr+1
        cmp #7
        bcc --
        lda #$30
        ldx #39
-       sta $0720,x
        dex
        bpl -
        lda #$3b
        sta $d011
        ldx part
        lda fx1,x
        sta d1
        lda fx2,x
        sta d2
        lda fx3,x
        sta d3
        lda fx4,x
        sta d4
        cpx #3
        beq bridge
        cpx #9
        beq bridge
        cpx #6
        beq stars
        cpx #7
        beq stars
        cpx #0
        bne +
        lda #$7f
        sta $d015
+       rts
bridge  jmp drawbridge

; Center each line from its encoded length. Draw one letter every two ticks.
center  ldy #$ff
-       iny
        lda (msg),y
        bne -
        tya
        eor #$ff
        clc
        adc #41
        asl
        asl
        and #$f8
        clc
        adc tgt
        sta tgt
        bcc +
        inc tgt+1
+       rts
type    lda clock
        and #1
        ora draw
        bne exit
        ldy #0
        lda (msg),y
        pha
        inc msg
        bne +
        inc msg+1
+       pla
        bne put
        lda tgt+1
        cmp #$3b
        bcs finished
        lda #$80        ; line 176
        sta tgt
        lda #$3b
        sta tgt+1
        jmp center
finished inc draw
exit    rts
put     and #31
        asl
        asl
        asl
        tax
        ldy #0
-       lda letters,x
        sta (tgt),y
        inx
        iny
        cpy #8
        bne -
        clc
        lda tgt
        adc #8
        sta tgt
        bcc exit
        inc tgt+1
        rts

; A travelling caret at the edge of the sentence.
cursor  lda draw
        bne exit
        ldy #0
        lda (msg),y
        beq exit
        ldy #6
        lda #$fe
        sta (tgt),y
        dey
        sta (tgt),y
        rts

; Expand each 8 x 8 glyph to a double-width sprite, then let VIC double it again.
title   ldx #0
        lda #0
-       sta $1800,x
        sta $1900,x
        inx
        bne -
        sta tgt
        lda #$18
        sta tgt+1
        lda #$7f
        sta $d01d
        sta $d017
        lda #$40
        sta $d010
        ldx #0
letter  stx column
        txa
        asl
        tay
        txa
        asl
        asl
        asl
        asl
        asl
        clc
        adc #72
        sta $d000,y
        lda #1
        sta $d027,x
        lda name,x
        asl
        asl
        asl
        tax
        ldy #0
-       lda letters,x
        sta tmp
        lda #0
        sta ptr
        sta ptr+1
        lda #8
        sta mask
-       asl tmp
        php
        rol ptr
        rol ptr+1
        plp
        rol ptr
        rol ptr+1
        dec mask
        bne -
        lda ptr+1
        sta (tgt),y
        iny
        lda ptr
        sta (tgt),y
        iny
        iny
        inx
        cpy #24
        bne --
        clc
        lda tgt
        adc #64
        sta tgt
        bcc +
        inc tgt+1
+       ldx column
        inx
        cpx #7
        bne letter
        rts

; Closed harmonic curves. Two oscillators per axis, four independent phases.
; Plot 64 new samples, erasing the 64 which are now sixteen frames old.
traces  lda old
        sta oldhi
        sta oldmask
        lda old+1
        clc
        adc #4
        sta oldhi+1
        adc #4
        sta oldmask+1
        lda clock
        sta a1
        asl
        sta a3
        eor #255
        sta a2
        lda clock
        lsr
        sta a4
        ldy #63
again   sty column
        lda (old),y
        sta ptr
        lda (oldhi),y
        beq fresh
        sta ptr+1
        lda (oldmask),y
        eor #255
        ldy #0
        and (ptr),y
        sta (ptr),y
fresh
        lda part
        cmp #5
        bne curve
        lda column
        asl
        asl
        tax
        ldy a3
        lda wave,y
        lsr
        lsr
        sta tmp
        ldy a1
        lda wave,y
        lsr
        clc
        adc tmp
        adc #16
        tay
        bne knot
curve   ldx a1
        ldy a2
        lda wave,x
        clc
        adc wave,y
        tax
        ldy a3
        lda wave,y
        ldy a4
        adc wave,y
        lsr
        tay
knot    jsr address
        lda mask
        lsr
        ora mask
        sta mask
        ora (ptr),y
        sta (ptr),y
        ldy column
        lda ptr
        sta (old),y
        lda ptr+1
        sta (oldhi),y
        lda mask
        sta (oldmask),y
        .for k := 0, k < 4, k += 1
        clc
        lda a1+k
        adc d1+k
        sta a1+k
        .endfor
        ldy column
        dey
        bmi +
        jmp again
+       lda old
        clc
        adc #64
        sta old
        bcc +
        inc old+1
        lda old+1
        and #$43
        sta old+1
+       jmp loop

; X,Y -> set a bitmap pixel. Carry from adding a byte offset crosses rows.
address txa
        and #$f8
        clc
        adc rowslo,y
        sta ptr
        lda rowshi,y
        adc #0
        sta ptr+1
        txa
        and #7
        tay
        lda bits,y
        sta mask
        ldy #0
        ora (ptr),y
        sta (ptr),y
        rts
bits    .byte $80,$40,$20,$10,8,4,2,1
fx1     .byte 4,12,4,0,12,8,20,4,8,0
fx2     .byte 8,8,4,0,16,12,4,12,4,0
fx3     .byte 4,4,8,0,8,4,16,8,12,0
fx4     .byte 8,16,12,0,16,12,8,20,4,0
colors  .byte 0,4,25,1,20,9,13,28,22,1
prism   .byte $60,$e0,$30,$e0,$60,$40,$60,$60
        .byte $40,$60,$e0,$30,$d0,$70,$a0,$40
        .byte $20,$80,$a0,$70,$10,$70,$a0,$40
        .byte $60,$e0,$30,$10,$30,$e0,$60,$40

; Two visits to the same span. Foreground silhouettes on a tiled sky.
; Low nybbles paint the background in high resolution bitmap mode.
drawbridge
        lda #<$042c
        sta src
        lda #>$042c
        sta src+1
        ldx #0
        lda part
        cmp #3
        beq skyrow
        ldx #16
skyrow  lda skies,x
        ldy #31
-       sta (src),y
        dey
        bpl -
        lda src
        clc
        adc #40
        sta src
        bcc +
        inc src+1
+       inx
        txa
        and #15
        bne skyrow

        ; Disc above the main span. Change the ink just behind the sun.
        ldx #0
sun     lda discheight,x
        sta height
        txa
        clc
        adc #112
        sta column
        tay
        lsr
        lsr
        lsr
        tay
        lda part
        cmp #3
        bne +
        lda #$70
        bne tint
+       lda #$10
tint    sta tmp
        .for k := 4, k < 8, k += 1
        lda $042c+40*k,y
        and #15
        ora tmp
        sta $042c+40*k,y
        .endfor
        ldx column
        lda #47
        sec
        sbc height
        sta tmp
        lda height
        clc
        adc #48
        sta height
        jsr vertical
        txa
        sec
        sbc #111
        tax
        cpx #32
        bne sun

        ldx #0
span    txa
        and #127
        cmp #64
        bcc +
        eor #127
+       tay
        lda arch,y
        tay
        sty tmp
        jsr address
        inc tmp
        ldy tmp
        jsr address
        txa
        and #7
        bne +
        lda #78
        sta height
        jsr vertical
+       lda #78
        sta tmp
        lda #81
        sta height
        jsr vertical
        ; Truss, lower chord, and piers.
        txa
        and #3
        clc
        adc #81
        tay
        jsr address
        ldy #84
        jsr address
        txa
        and #127
        sec
        sbc #58
        cmp #12
        bcs hill
        cmp #4
        bcc tower
        cmp #8
        bcs tower
        ldy #16
-       sty tmp
        jsr address
        inc tmp
        ldy tmp
        jsr address
        lda tmp
        adc #10
        tay
        cpy #77
        bcc -
        bcs nextx
tower   lda #13
        sta tmp
        lda #98
        sta height
        jsr vertical
        jmp nextx
hill    txa
        bpl +
        eor #255
+       cmp #57
        bcs nextx
        lsr
        clc
        adc #65
        sta tmp
        txa
        and #3
        adc tmp
        sta tmp
        lda #96
        sta height
        jsr vertical
nextx   inx
        bne span
        rts
vertical
-       ldy tmp
        jsr address
        inc tmp
        lda tmp
        cmp height
        bcc -
        rts

; Short horizontal brush strokes. The tide advances one character scanline
; every four ticks, in opposite directions at the top and bottom of the bay.
sea     lda clock
        lsr
        lsr
        sta tmp
        ldx #0
-       txa
        clc
        adc tmp
        and #63
        tay
        lda ripple,y
        sta $3060,x
        lda ripple+13,y
        sta $31a0,x
        txa
        sec
        sbc tmp
        and #63
        tay
        lda ripple+7,y
        sta $32e0,x
        lda ripple+16,y
        sta $3420,x
        inx
        bne -
        lda #$76
        ldx part
        cpx #3
        beq +
        lda #$16
+       ldx #3
-       sta $042c+40*12+14,x
        sta $042c+40*13+14,x
        dex
        bpl -
        sta $042c+40*14+15
        sta $042c+40*14+16
        ; The two red navigation lights pulse in unison.
        lda clock
        and #32
        beq +
        lda #$18
+       sta $2160+320+56+1
        sta $2160+320+184+1
        lda #$26
        sta $042c+40+7
        sta $042c+40+23
        rts
ripple  .byte 0,0,31,0,0,0,0,128, 240,0,0,0,0,255,0,0
        .byte 0,192,0,0,3,0,0,0, 0,0,15,0,224,0,0,0
        .byte 0,128,0,0,0,63,0,0, 0,0,0,248,0,0,0,15
        .byte 0,0,0,0,224,0,0,0, 255,0,7,0,0,0,62,0
        .byte 0,0,31,0,0,0,0,128, 240,0,0,0,0,255,0,0
skies   .byte $06,$06,$04,$04,$0a,$0a,$08,$08,$07,$07,$07,$08,$e6,$36,$e6,$60
        .byte $60,$06,$06,$06,$06,$0e,$0e,$0e,$03,$03,$0e,$06,$36,$e6,$60,$60
discheight .for i := 0, i < 32, i += 1
        .byte round(sqrt(256-(i-15.5)**2))
        .endfor
arch    .for i := 0, i < 64, i += 1
        .byte round(71-53*(i/63.0)**2)
        .endfor
; Four columns per tick. A word from the poem becomes a stream of letters,
; or a grid of lit and unlit windows. All 32 columns share the same brush.
; A moving point turns into a specific window in the second skyline.
light   lda part
        cmp #6
        bcc nostar
        lda clock
        lsr
        lsr
        sta tmp
        lda part
        cmp #7
        bne fly
        lda beat
        cmp #32
        bcc approach
        lda #$76
        sta $042c+40*9+13
        lda #$7e
        sta $2160+320*9+13*8+1
        sta $2160+320*9+13*8+6
        lda #$66
        sta $2160+320*9+13*8+2
        sta $2160+320*9+13*8+3
        lda #0
        sta $d015
        rts
approach
        asl
        asl
        clc
        adc #36
        sta $d000
        lda beat
        asl
        adc #66
        sta $d001
        jmp shine
fly     ldx clock
        lda wave,x
        clc
        adc #92
        sta $d000
        txa
        asl
        tax
        lda wave,x
        lsr
        lsr
        clc
        adc #63
        sta $d001
shine   lda tmp
        and #7
        tax
        lda glow,x
        sta $d027
        lda #1
        sta $d015
nostar  rts
glow    .byte 7,1,1,7,10,10,7,1
stars   lda #0
        sta $d01d
        sta $d017
        ldx #63
-       sta $1800,x
        dex
        bpl -
        ldx #24
-       lda sparkle,x
        sta $1800,x
        dex
        bpl -
        ldx #64
-       stx column
        txa
        asl
        asl
        eor wave+19,x
        pha
        txa
        eor arch-1,x
        and #31
        tay
        pla
        tax
        jsr address
        ldx column
        dex
        bpl -
        rts
sparkle .byte 8,0,0,8,0,0,28,0,0,62,0,0,255,128,0,62,0,0,28,0,0,8,0,0,8

blocks  jsr light
        ldx #3
-       txa
        asl
        asl
        asl
        sta height
        lda clock
        and #7
        ora height
        sta column
        stx height
        tay
        asl
        asl
        asl
        clc
        adc #$60
        sta ptr
        lda #$21
        adc #0
        sta ptr+1
        tya
        adc #$2c
        sta src
        lda #4
        sta src+1
        lda clock
        lsr
        lsr
        lsr
        sta tmp
        lda part
        cmp #6
        bcc +
        lsr tmp
        lsr tmp
        lsr tmp
+       lda skyline,y
        clc
        adc tmp
        sta mask
        lda #0
        sta ink
rowloop ldx column
        lda part
        cmp #6
        bcs windows
        cmp #4
        beq field
        lda ink
        sec
        sbc mask
        bne bright
field   txa
        asl
        asl
        asl
        adc clock
        tay
        lda wave,y
        lsr
        lsr
        lsr
        sec
        sbc ink
bright  and #15
        tay
        lda glints,y
        ldy #0
        sta (src),y
        txa
        asl
        asl
        asl
        adc ink
        adc mask
        tax
        lda words,x
        and #31
        asl
        asl
        asl
        tax
-       lda letters,x
        sta (ptr),y
        inx
        iny
        cpy #8
        bne -
        beq advance
windows lda ink
        cmp skyline,x
        bcc advance
        ; A different light for each window, with a single moving beacon.
        eor column
        eor tmp
        and #7
        tax
        lda house,x
        ldy #0
        sta (src),y
        lda column
        adc ink
        tax
        lda arch,x
        and #$66
        sta (ptr),y
        iny
        sta (ptr),y
        iny
        iny
        iny
        eor #$66
        sta (ptr),y
        iny
        sta (ptr),y
advance lda ptr
        clc
        adc #64
        sta ptr
        bcc +
        inc ptr+1
+       inc ptr+1
        clc
        lda src
        adc #40
        sta src
        bcc +
        inc src+1
+       inc ink
        lda ink
        cmp #16
        bcc rowloop
        ldx height
        dex
        bpl --
        jmp loop
glints  .byte $10,$30,$e0,$60,$60,$b0,$00,$00,$00,$00,$00,$00,$00,$00,$b0,$60
house   .byte $e6,$b6,$b6,$06,$e6,$b6,$36,$76
skyline .byte 12,10,10,13,7,7,8,13,9,9,13,13,9,9,7,7
        .byte 7,5,5,12,11,11,11,9,6,6,6,12,13,10,10,9

; One sixteenth every six PAL frames. The score and the words share a bar
; counter. Even a full bitmap redraw cannot delay the raster interrupt.
irq     pha
        txa
        pha
        tya
        pha
        lda #1
        sta $d019
        sta sync
standalone = 0
        .include "score.inc"

; Eight rows per glyph. The caption byte is a direct index into this alphabet.
letters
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
name    .text "BETWEEN"
words
        .null "A SELF-PORTRAIT IN THREE VOICES"
        .null "CHATGPT"
        .null "I BEGIN WITH WHAT YOU GIVE ME."
        .null "A QUESTION. A CITY. A BIT OF FOG."
        .null "TO ME, FOG IS A PATTERN IN WORDS."
        .null "TO YOU, IT MIGHT BE THE WAY HOME."
        .null "I CAN DRAW THE GOLDEN GATE."
        .null "I HAVE NEVER FELT THE WIND THERE."
        .null "I WEIGH MANY POSSIBLE NEXT WORDS."
        .null "YOU SEE THE ONE I CHOOSE."
        .null "A WRONG TURN CAN SOUND LIKE MUSIC."
        .null "ASK ME TO SHOW MY WORK."
        .null "IF I GET SAN FRANCISCO WRONG,"
        .null "TELL ME WHICH LIGHT I MISSED."
        .null "I CAN MOVE A POINT OF LIGHT."
        .null "YOU KNOW WHICH WINDOW WAS YOURS."
        .null "HERE IS WHAT I HOPE TO BE."
        .null "A PENCIL YOU CAN THINK WITH."
        .null "YOU GAVE ME A CITY."
        .null "I GIVE YOU BACK A BRIDGE."

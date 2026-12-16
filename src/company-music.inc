; COMPANY. Called once per musical frame by the raster IRQ or a PSID player.
; C1 = 0. A high bit in a melody note hands the tune to the other singer.
parts   = 13
sid     = $d400
lows    = $1600
highs   = $1640
        .if solo
counter = $f7
beat    = $f8
part    = $f9
pulse   = $fa
note    = $fb
tone    = $fc
bar     = $fd
offset  = $fe
        .else
counter = $02
beat    = $03
part    = $04
pulse   = $20
note    = $21
tone    = $22
bar     = $23
offset  = $24
        .endif

init    lda #0
        sta counter
        sta beat
        sta part
        sta pulse
        sta note
        sta tone
        ldx #24
-       sta sid,x
        dex
        bpl -
        ; Divide one octave down to five.
        ldx #11
-       txa
        .if solo == 0
        ldy ntsc
        beq +
        clc
        adc #12
+       .endif
        tay
        lda basehi,y
        sta highs+48,x
        lda baselo,y
        sta lows+48,x
        dex
        bpl -
        ldx #47
-       lda highs+12,x
        lsr
        sta highs,x
        lda lows+12,x
        ror
        sta lows,x
        dex
        bpl -
        lda #$47
        sta sid+12
        lda #$59
        sta sid+13
        lda #$05
        sta sid+19
        sta sid+20
        rts

play    lda part
        cmp #parts
        bcc score
        lda #0
        sta sid+24
        rts

score   lda #15
        ldx part
        cpx #parts-1
        bne volume
        ldx beat
        cpx #56
        bcc volume
        txa
        eor #63
        asl
        ora #1
volume  sta sid+24
        ; Breathe between 25% and 50% duty on the pulse voice.
        inc pulse
        lda pulse
        bpl +
        eor #255
+       sta offset
        asl
        asl
        asl
        sta sid+2
        lda offset
        lsr
        lsr
        lsr
        lsr
        lsr
        ora #4
        sta sid+3

        ; Singing vibrato, one cycle every eight frames.
        lda pulse
        and #7
        tax
        ldy note
        lda lows,y
        clc
        adc vibrato,x
        tax
        lda highs,y
        adc #0
        tay
        txa
        sec
        sbc #12
        sta sid
        tya
        sbc #0
        sta sid+1
        lda counter
        beq strike
        cmp #4
        bne tick
        lda #$10
        sta sid+18
        lda beat
        and #1
        beq tick
        lda tone
        sta sid+4
        lda beat
        and #7
        cmp #7
        bne tick
        lda #$10
        sta sid+11
tick    inc counter
        lda counter
        cmp #6
        bne exitmusic
        lda #0
        sta counter
        inc beat
        lda beat
        cmp #64
        bne exitmusic
        lda #0
        sta beat
        inc part
exitmusic rts

strike  lda part
        asl
        asl
        sta bar
        lda beat
        lsr
        lsr
        lsr
        lsr
        ora bar
        tax
        lda song,x
        sta bar
        and #$f0
        lsr
        sta offset
        lda beat
        lsr
        bcs harmony
        and #7
        ora offset
        tay
        lda melody,y
        beq harmony
        bpl triangle
        ldy #$85
        ldx #$40
        bne +
triangle ldy #$47
        ldx #$10
+       sty sid+5
        cpx #$40
        ldy #$ab
        bcc +
        ldy #$5b
+       sty sid+6
        stx tone
        and #127
        sta note
        .if solo == 0
        sta attack
        .endif
        tay
        ldx #0
        jsr pitch
        lda tone
        ora #1
        sta sid+4
harmony lda bar
        and #7
        beq tick
        asl
        asl
        sta offset
        lda beat
        and #7
        bne harp
        ldx offset
        ldy chords,x
        ldx #7
        jsr pitch
        lda #$11
        sta sid+11
harp    lda bar
        and #8
        bne tick
        lda beat
        and #15
        tax
        lda rhythm,x
        ora offset
        tax
        lda chords,x
        clc
        adc #12
        tay
        ldx #14
        jsr pitch
        lda #$11
        sta sid+18
        jmp tick
pitch   lda lows,y
        sta sid,x
        lda highs,y
        sta sid+1,x
        rts

baselo  .for freq in [985248,1022727]
        .for i:=48,i<60,i+=1
        .byte <round(440.0*2.0**((i-45)/12.0)*16777216/freq)
        .endfor
        .endfor
basehi  .for freq in [985248,1022727]
        .for i:=48,i<60,i+=1
        .byte >round(440.0*2.0**((i-45)/12.0)*16777216/freq)
        .endfor
        .endfor

vibrato .byte 12,20,24,20,12,4,0,4
rhythm  .byte 0,1,2,3,1,2,3,2, 0,1,3,2,1,3,2,1
chords  .byte 0,0,0,0
        .byte 14,21,29,40   ; Dm(add9)
        .byte 12,19,28,38   ; C(add9)
        .byte 10,17,26,33   ; Bbmaj7
        .byte 9,16,25,40    ; A
        .byte 7,14,22,29    ; Gm7
        .byte 14,21,30,40   ; D(add9)
        .byte 7,14,23,30    ; Gmaj7

; Each row lasts four bars. Upper nibble selects a phrase, lower a chord.
; Chord bit 3 drops the harp. Zero is a real rest in either part.
song    .byte $09,$19,$2a,$09
        .byte $31,$42,$53,$64
        .byte $1b,$2a,$c9,$09
        .byte $8d,$9b,$0a,$ac
        .byte $0b,$ba,$c9,$00
        .byte $09,$19,$2a,$09
        .byte $11,$22,$53,$64
        .byte $00,$10,$00,$00
        .byte $00,$20,$0b,$0c
        .byte $d6,$e7,$56,$64
        .byte $31,$42,$53,$64
        .byte $16,$27,$b6,$0e
        .byte $00,$10,$f0,$70
melody  .byte 0,0,0,0,0,0,0,0
        .byte 38,0,0,0,33,0,0,0
        .byte 168,0,0,0,173,0,0,0
        .byte 41,0,0,43,41,0,38,0
        .byte 40,0,36,0,31,0,0,0
        .byte 38,0,41,45,0,0,43,0
        .byte 40,0,0,37,0,0,33,0
        .byte 0,0,173,0,0,0,0,0
        .byte 34,0,0,0,31,0,29,0
        .byte 33,0,0,0,0,0,0,0
        .byte 28,0,0,0,25,0,0,0
        .byte 40,0,0,43,0,0,40,0
        .byte 38,0,0,0,0,0,0,0
        .byte 38,42,45,0,50,0,54,0
        .byte 50,0,47,43,42,0,38,0
        .byte 40,0,0,0,43,0,0,0

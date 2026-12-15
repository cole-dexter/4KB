; BETWEEN. Called once per PAL frame, either from the raster IRQ or a SID player.
        lda part
        cmp #10
        bcs silence
        jsr music
        inc counter
        lda counter
        cmp #6
        bne restore
        lda #0
        sta counter
        inc beat
        lda beat
        cmp #64
        bne restore
        lda #0
        sta beat
        inc part
        bne restore
silence lda #0
        sta sid+24
        .if standalone
restore rts
        .else
restore pla
        tay
        pla
        tax
        pla
rti_only rti
        .endif

; A high, breathing pulse, a triangle bass and a broken chord which
; occasionally dissolves into noise. C2 = 0. PAL pitch words, A4 = 440 Hz.
music   lda #15
        ldx part
        cpx #9
        bne volume
        ldy beat
        cpy #48
        bcc volume
        tya
        eor #63
volume  sta sid+24
        inc step
        ldx step
        lda wave,x
        lsr
        lsr
        lsr
        lsr
        sta sid+3
        lda wave,x
        asl
        asl
        asl
        asl
        sta sid+2
        ; Subtle pitch vibrato after attack.
        lda step
        asl
        asl
        asl
        tay
        lda wave,y
        lsr
        lsr
        ldy note
        clc
        adc freqlo,y
        tax
        lda freqhi,y
        adc #0
        tay
        txa
        sec
        sbc #16
        sta sid
        tya
        sbc #0
        sta sid+1
        lda counter
        beq trigger
        cmp #4
        bne sustain
        lda #$20
        sta sid+18
        lda beat
        and #1
        beq sustain
        lda #$40
        sta sid+4
        lda #$10
        sta sid+11
sustain rts
trigger lda part
        asl
        asl
        sta phrase
        lda beat
        lsr
        lsr
        lsr
        lsr
        ora phrase
        tax
        lda changes,x
        sta chord
        lda tune,x
        asl
        asl
        asl
        sta phrase
        lda beat
        lsr
        bcs harp
        and #7
        ora phrase
        tay
        lda melody,y
        beq bass
        tay
        sty note
        ldx #0
        jsr pitch
        lda #$28
        sta sid+5
        lda #$89
        sta sid+6
        lda #$41
        sta sid+4
bass    lda beat
        and #15
        tay
        lda rhythm,y
        bmi harp
        ldx chord
        clc
        adc roots,x
        tay
        ldx #7
        jsr pitch
        lda #$09
        sta sid+12
        lda #$b6
        sta sid+13
        lda #$11
        sta sid+11
harp    lda part
        beq sustain
        cmp #9
        bne +
        lda beat
        cmp #32
        bcs sustain
+       lda beat
        and #7
        tay
        lda pluck,y
        clc
        adc chord
        tax
        ldy triad,x
        ldx #14
        jsr pitch
        lda #$06
        sta sid+19
        lda #$26
        sta sid+20
        lda beat
        and #3
        cmp #2
        beq breath
        lda #$21
        bne strike
breath  lda #$04
        sta sid+19
        lda #$02
        sta sid+20
        lda #$58
        sta sid+15
        lda #$81
strike  sta sid+18
        rts
pitch   lda freqlo,y
        sta sid,x
        lda freqhi,y
        sta sid+1,x
        rts

; Dm9, Bbmaj7, F, C, Gm, Am, A7, Dadd9
roots   .byte 2,10,5,0,7,9,9,2
triad   .byte 26,22,29,24,19,21,21,26
        .byte 29,26,33,28,22,24,25,30
        .byte 33,29,36,31,26,28,28,33
        .byte 40,33,40,38,33,31,31,40
pluck   .byte 0,16,8,24,8,16,0,16
rhythm  .byte 0,255,255,255,12,255,7,255,0,255,12,255,7,255,255,255
changes .byte 0,1,2,3, 0,1,2,3, 4,5,1,6, 0,1,2,3, 4,0,1,3
        .byte 0,5,1,6, 4,1,0,3, 4,5,1,6, 2,3,1,3, 0,1,7,7
tune    .byte 0,1,2,3, 4,1,2,5, 6,7,1,8, 4,9,10,3, 6,4,9,5
        .byte 4,7,1,8, 6,1,0,3, 6,7,9,8, 10,5,9,3, 0,1,11,12
melody  .byte 38,0,45,0,40,0,41,0
        .byte 38,0,0,0,33,0,0,0
        .byte 36,0,41,0,45,0,48,0
        .byte 43,0,0,40,0,38,0,0
        .byte 38,45,0,50,0,48,45,41
        .byte 43,48,52,0,50,48,43,40
        .byte 43,0,46,0,50,0,45,46
        .byte 48,0,45,43,40,0,36,0
        .byte 40,0,37,0,33,0,0,0
        .byte 50,48,46,0,45,0,41,0
        .byte 45,48,53,0,52,0,48,45
        .byte 42,0,45,0,52,0,50,0
        .byte 38,0,0,0,0,0,0,0
freqlo  .for j := 0, j < 54, j += 1
        .byte <round(440.0 * 2.0 ** ((j - 33)/12.0) * 16777216 / 985248)
        .endfor
freqhi  .for j := 0, j < 54, j += 1
        .byte >round(440.0 * 2.0 ** ((j - 33)/12.0) * 16777216 / 985248)
        .endfor
wave    .for i:=0,i<256,i+=1
        .byte round(63.5+63.5*sin(i*pi/128))
        .endfor

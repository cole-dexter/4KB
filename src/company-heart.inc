; Turn a heart in three dimensions. For a meridian of radius r,
; screen X = 128 + r sin(t). Get the product as a difference of two
; quarter squares, then compile 32 bands of eight points into straight-line
; code. Each band clears its old dots before ORing the new dots together.
; Storing each 256-phase table twice lets absolute indexed reads wrap.
; A step of 134 alternates the two sides, twisting the next pair by 12/256
; of a revolution. The low-byte operands return to 0 and 1 after each band.
heartgen
        ldx #0
        stx temp
        stx ink
-       txa
        and #$f8
        sta columns,x
        txa
        and #7
        tay
        lda rope,y
        sta bits,x
        lsr
        ora bits,x
        sta bits,x
        txa
        eor #255
        tay
        lda ink
        sta square+256,x
        sta square,y
        inx
        beq squares
        txa
        clc
        adc temp
        sta temp
        bcc +
        inc ink
+       txa
        clc
        adc temp
        sta temp
        bcc -
        inc ink
        bne -
squares lda #$90
        sta src+1
        lda #>kernel
        sta dst+1
        lda #0
        sta dst
        sta src
        sta row
meridian
        ldx row
        lda hx,x
        eor #128
        sta plus+1
        lda #128
        sec
        sbc hx,x
        sta minus+1
        ldy #0
-       ldx sine,y
plus    lda square,x
        sec
minus   sbc square,x
        eor #128
        sta (src),y
        inc src+1
        sta (src),y
        dec src+1
        iny
        bne -
        ldx row
        ldy hy,x
        lda rlo,y
        sta loadpixel+1
        sta savepixel+1
        sta clearpixel+1
        clc
        adc #1
        sta glow+1
        sta clrglow+1
        lda rhi,y
        sta loadpixel+2
        sta savepixel+2
        sta clearpixel+2
        sta glow+2
        sta clrglow+2
        lda src+1
        sta project+2
        sta unproject+2
        inc src+1
        inc src+1
        ldy #0
        ldx #0
clearmeridian
-       lda black,x
        sta (dst),y
        iny
        inx
        cpx #point-black
        bne -
        ldx #erase-black
        lda unproject+1
        clc
        adc #134
        cmp #48
        bne +
        lda #0
+       sta unproject+1
        bne clearmeridian
drawmeridian
        ldx #point-black
-       lda black,x
        sta (dst),y
        iny
        bne +
        inc dst+1
+       inx
        cpx #pointend-black
        bne -
        lda project+1
        clc
        adc #134
        cmp #49
        bne +
        lda #1
+       sta project+1
        cmp #1
        bne drawmeridian
        tya
        clc
        adc dst
        sta dst
        bcc +
        inc dst+1
+       inc row
        lda row
        cmp #32
        bne meridian
        lda #$60
        ldy #0
        sta (dst),y
        ldx #240
-       lda #$10
        sta screen+39,x
        lda #$70
        sta screen+279,x
        lda #$a0
        sta screen+519,x
        dex
        bne -
        rts

black   lda #0
erase   ldx clock
unproject ldy $9000,x
        ldx columns,y
clearpixel sta pixels,x
clrglow sta pixels+1,x
point   ldx clock
project ldy $9001,x
        ldx columns,y
        lda bits,y
loadpixel ora pixels,x
savepixel sta pixels,x
glow    sta pixels+1,x
pointend

heartbeat = kernel
heartReturn = kernel+32*((erase-black)+8*(pointend-erase))
        .cerror heartReturn >= $9000, "Heart program overflow"

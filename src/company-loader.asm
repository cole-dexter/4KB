; The same bitstream runs from writable BASIC memory or read-only ROM.
; The cartridge enters at $8009 on both cold and warm start.
        .weak
cartridge = 0
        .endweak
        .if cartridge
        * = $8000
        .word start,start
        .byte $c3,$c2,$cd,$38,$30   ; CBM80
        .else
        * = $0801
        .word endline,7
        .byte $9e
        .null "2061"
endline .word 0
        .endif

out     = $02
from    = $04
bits    = $06
number  = $07
input   = $08

start   sei
        cld
        .if cartridge
        lda #$37         ; Keep ROML and I/O visible during unpacking
        sta $01
        .endif
        lda #0
        sta $d011
        sta $d020
        sta out
        lda #$40
        sta out+1
        asl
        sta bits
        .if cartridge
        sta input+1      ; $80, the page containing the first byte
        lda #<stream
        sta input
        .endif
token   jsr getbit
        bcs match
        jsr read
        .if !cartridge
        ldy #0
        .endif
        ldx #1
        bne store
match   jsr gamma
        tax
        inx
        jsr gamma
        tay
        dey
        sty from+1
        jsr read
        sta from
        ; Gamma returns with C clear. Subtract the distance including +1.
        lda out
        sbc from
        sta from
        lda out+1
        sbc from+1
        sta from+1
        .if !cartridge
        ldy #0
        .endif
copy    lda (from),y
store   sta (out),y
        iny
        dex
        bne copy
        tya
        clc
        adc out
        sta out
        bcc token
        inc out+1
        bne token

gamma   lda #1
        sta number
-       jsr getbit
        bcc finish
        jsr getbit
        rol number
        bcc -
        ; 256 is the end marker. Boot resets the stack pointer.
        jmp $4000
finish  lda number
        rts
getbit  asl bits
        bne +
        jsr read
        rol
        sta bits
+       rts
        .if cartridge
; ROM cannot modify an absolute load. The zero-page reader also clears
; Y for both literal and match copies. INC leaves the bit carry alone.
read    ldy #0
        lda (input),y
        inc input
        bne +
        inc input+1
        .else
read    lda stream
        inc read+1
        bne +
        inc read+2
        .endif
+       rts
stream  .binary "../build/company.lz"
        .if cartridge
        .cerror >stream != $80, "Stream must begin in first ROM page"
        .cerror * > $8000+4000, "Cartridge exceeds 4000 bytes"
        .fill $9000-*,$ff
        .endif

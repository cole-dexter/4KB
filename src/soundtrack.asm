; Standalone PSID v2NG release of the same three-voice score.
; 64tass -b -o between.sid soundtrack.asm

        * = $1000-124
        .text "PSID"
        .byte 0,2, 0,124
        .byte >init,<init, >init,<init, >play,<play
        .byte 0,1, 0,1, 0,0,0,0
        .text "Between"
        .fill 25,0
        .text "ChatGPT"
        .fill 25,0
        .text "2026 4KB Demos"
        .fill 18,0
        .byte 0,$14,0,0,0,0   ; PAL, MOS 6581, single SID
        .cerror * != $1000, "Bad PSID header"

sid     = $d400
counter = $f7
beat    = $f8
part    = $f9
chord   = $fa
note    = $fb
phrase  = $fc
step    = $fd
standalone = 1

init    lda #0
        ldx #6
-       sta counter,x
        dex
        bpl -
        ldx #24
-       sta sid,x
        dex
        bpl -
        rts

play    .include "score.inc"

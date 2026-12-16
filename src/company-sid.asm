; Standalone PSID v2NG version. Same player, score and instruments as the PRG.
        * = $1000-124
        .text "PSID"
        .byte 0,2, 0,124
        .byte >init,<init, >init,<init, >play,<play
        .byte 0,1, 0,1, 0,0,0,0
        .text "Company"
        .fill 25,0
        .text "ChatGPT"
        .fill 25,0
        .text "2026 4KB"
        .fill 24,0
        .byte 0,$34,0,0,0,0   ; PAL, both SID models, single SID
        .cerror * != $1000, "Bad PSID header"
solo    = 1
        .include "company-music.inc"

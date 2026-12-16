; Standard 8 KiB C64 cartridge, GAME high and EXROM low.
; A 2732 has no A12 input. Mirror its 4 KiB in the two halves of ROML.
; The header and the second half only describe the cartridge to an emulator.
        * = 0
        .text "C64 CARTRIDGE   "
        .byte 0,0,0,64, 1,0, 0,0, 0,1
        .fill 32-*,0
        .text "COMPANY"
        .fill 64-*,0
        .text "CHIP"
        .byte 0,0,$20,$10, 0,0, 0,0, $80,0, $20,0
        .rept 2
        .binary "../docs/disks/company.rom"
        .endrept
        .cerror * != 80+8192, "Expected a 4 KiB ROM"

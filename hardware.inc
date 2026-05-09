; hardware.inc - Définitions registres matériels Game Boy (DMG)
; Compatible RGBDS

; ============================================================
;  REGISTRES LCD / PPU
; ============================================================
rLCDC   EQU $FF40   ; LCD Control
rSTAT   EQU $FF41   ; LCD Status
rSCY    EQU $FF42   ; Scroll Y
rSCX    EQU $FF43   ; Scroll X
rLY     EQU $FF44   ; LCD Y-Coordinate
rLYC    EQU $FF45   ; LY Compare
rDMA    EQU $FF46   ; DMA Transfer
rBGP    EQU $FF47   ; BG Palette Data
rOBP0   EQU $FF48   ; Object Palette 0
rOBP1   EQU $FF49   ; Object Palette 1
rWY     EQU $FF4A   ; Window Y
rWX     EQU $FF4B   ; Window X

; LCDCF : bits du registre LCDC
LCDCF_ON        EQU %10000000  ; LCD allumé
LCDCF_WIN9C00   EQU %01000000  ; Tilemap fenêtre à $9C00
LCDCF_WIN9800   EQU %00000000  ; Tilemap fenêtre à $9800
LCDCF_WINON     EQU %00100000  ; Fenêtre activée
LCDCF_BG8000    EQU %00010000  ; Tiles en $8000 (non signé)
LCDCF_BG8800    EQU %00000000  ; Tiles en $8800 (signé)
LCDCF_BG9C00    EQU %00001000  ; Tilemap BG à $9C00
LCDCF_BG9800    EQU %00000000  ; Tilemap BG à $9800
LCDCF_OBJON     EQU %00000010  ; Sprites activés
LCDCF_BGON      EQU %00000001  ; BG activé

; ============================================================
;  REGISTRES JOYPAD
; ============================================================
rP1     EQU $FF00   ; Joypad / P1

; ============================================================
;  REGISTRES TIMER
; ============================================================
rDIV    EQU $FF03   ; Diviseur
rTIMA   EQU $FF05   ; Timer Counter
rTMA    EQU $FF06   ; Timer Modulo
rTAC    EQU $FF07   ; Timer Control

; ============================================================
;  REGISTRES INTERRUPTIONS
; ============================================================
rIF     EQU $FF0F   ; Interrupt Flag
rIE     EQU $FFFF   ; Interrupt Enable

; IEF : bits du registre IE
IEF_VBLANK  EQU %00000001   ; VBlank interrupt
IEF_STAT    EQU %00000010   ; LCD STAT interrupt
IEF_TIMER   EQU %00000100   ; Timer interrupt
IEF_SERIAL  EQU %00001000   ; Serial interrupt
IEF_JOYPAD  EQU %00010000   ; Joypad interrupt

; ============================================================
;  REGISTRES AUDIO
; ============================================================
rNR10   EQU $FF10   ; Canal 1 - Sweep
rNR11   EQU $FF11   ; Canal 1 - Longueur/Duty
rNR12   EQU $FF12   ; Canal 1 - Enveloppe
rNR13   EQU $FF13   ; Canal 1 - Fréquence bas
rNR14   EQU $FF14   ; Canal 1 - Fréquence haut/Contrôle
rNR50   EQU $FF24   ; Volume Master
rNR51   EQU $FF25   ; Selection canaux
rNR52   EQU $FF26   ; Contrôle audio

; ============================================================
;  SECTIONS MÉMOIRE
; ============================================================
; $0000-$3FFF : ROM Bank 0
; $4000-$7FFF : ROM Bank 1-N (switchable)
; $8000-$97FF : VRAM Tiles
; $9800-$9BFF : Tilemap 1 ($9800)
; $9C00-$9FFF : Tilemap 2 ($9C00)
; $A000-$BFFF : RAM externe (cartouche)
; $C000-$DFFF : Work RAM (WRAM)
; $FE00-$FE9F : OAM (sprite table)
; $FF00-$FF7F : I/O Registers
; $FF80-$FFFE : High RAM (HRAM)
; $FFFF       : Interrupt Enable Register

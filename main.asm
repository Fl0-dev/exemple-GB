; ============================================================
;  GB PLATFORMER - Z80 Assembly pour Game Boy (DMG)
;  Compilable avec RGBDS (rgbasm + rgblink + rgbfix)
;  Résolution : 160x144, 4 couleurs de gris
; ============================================================

INCLUDE "hardware.inc"

; --- Constantes écran ---
SCREEN_W        EQU 160
SCREEN_H        EQU 144
TILE_SIZE       EQU 8

; --- Constantes physique ---
GRAVITY         EQU 2
JUMP_FORCE      EQU $F0        ; -16 en complément à 2 (fixe 8.8)
MAX_FALL        EQU 10
PLAYER_SPEED    EQU 2

; --- Variables RAM ---
SECTION "Variables", WRAM0

wPlayerX:       DS 2   ; x en pixels (16 bits)
wPlayerY:       DS 2   ; y en pixels (16 bits)
wVelX:          DS 1   ; vitesse X (signé)
wVelY:          DS 1   ; vitesse Y (signé)
wOnGround:      DS 1   ; 1 = au sol
wJumpTimer:     DS 1   ; anti-rebond saut
wScore:         DS 2   ; score BCD
wCoins:         DS 1   ; pièces collectées
wFrame:         DS 1   ; compteur frame
wOAMBuffer:     DS 40  ; OAM shadow buffer (10 sprites max)

; ============================================================
;  EN-TÊTE ROM Game Boy
; ============================================================
SECTION "Header", ROM0[$100]

    nop
    jp      Start

    ; Nintendo logo (obligatoire pour boot)
    DB $CE,$ED,$66,$66,$CC,$0D,$00,$0B
    DB $03,$73,$00,$83,$00,$0C,$00,$0D
    DB $00,$08,$11,$1F,$88,$89,$00,$0E
    DB $DC,$CC,$6E,$E6,$DD,$DD,$D9,$99
    DB $BB,$BB,$67,$63,$6E,$0E,$EC,$CC
    DB $DD,$DC,$99,$9F,$BB,$B9,$33,$3E

    DB "GBPLATFORMER",0,0,0  ; Titre (15 octets)
    DB $00          ; CGB flag
    DB $00,$00      ; Licensee
    DB $00          ; SGB flag
    DB $00          ; Type cartouche (ROM only)
    DB $00          ; Taille ROM (32KB)
    DB $00          ; Taille RAM (aucune)
    DB $01          ; Destination (non-japonais)
    DB $33          ; Old licensee
    DB $00          ; Version ROM
    DB $00          ; Checksum entête (rgbfix calcule)
    DW $0000        ; Checksum global (rgbfix calcule)

; ============================================================
;  POINT D'ENTRÉE
; ============================================================
SECTION "Start", ROM0[$150]

Start:
    di                      ; Désactive interruptions
    ld      sp, $FFFE       ; Stack en haut de HRAM

    ; Attendre fin de VBlank avant de toucher à VRAM
.waitVBlank:
    ld      a, [rLY]
    cp      144
    jr      c, .waitVBlank

    ; Éteindre LCD
    xor     a
    ld      [rLCDC], a

    ; Copier tiles en VRAM $8000
    ld      hl, TileData
    ld      de, $8000
    ld      bc, TileDataEnd - TileData
    call    MemCopy

    ; Effacer tilemap BG ($9800)
    ld      hl, $9800
    ld      bc, 32*32
    ld      a, 0
    call    MemFill

    ; Charger la carte du niveau
    call    LoadLevel

    ; Init variables joueur
    ld      hl, wPlayerX
    ld      a, 24
    ld      [hli], a        ; X bas
    xor     a
    ld      [hli], a        ; X haut
    ld      a, 80
    ld      [hli], a        ; Y bas
    xor     a
    ld      [hli], a        ; Y haut

    xor     a
    ld      [wVelX], a
    ld      [wVelY], a
    ld      [wOnGround], a
    ld      [wJumpTimer], a
    ld      [wScore], a
    ld      [wCoins], a
    ld      [wFrame], a

    ; Palette de gris BG : blanc, clair, foncé, noir
    ld      a, %11100100
    ld      [rBGP], a

    ; Palette sprites : blanc, clair, foncé, noir
    ld      a, %11100100
    ld      [rOBP0], a

    ; Scroll à zéro
    xor     a
    ld      [rSCX], a
    ld      [rSCY], a

    ; Active interruption VBlank
    ld      a, IEF_VBLANK
    ld      [rIE], a
    ei

    ; Allumer LCD : BG + sprites + fenêtre
    ld      a, LCDCF_ON | LCDCF_BGON | LCDCF_OBJON | LCDCF_BG8000
    ld      [rLCDC], a

; ============================================================
;  BOUCLE PRINCIPALE
; ============================================================
GameLoop:
    halt                    ; Attendre VBlank
    nop

    ; Lire les boutons
    call    ReadInput

    ; Mettre à jour joueur
    call    UpdatePlayer

    ; Mettre à jour OAM shadow
    call    UpdateOAM

    ; Copier OAM shadow → OAM réel via DMA
    call    OAMDMATransfer

    ; Incrémenter frame counter
    ld      a, [wFrame]
    inc     a
    ld      [wFrame], a

    jp      GameLoop

; ============================================================
;  LECTURE DES BOUTONS (Joypad)
; ============================================================
; Retourne les boutons dans B (D-pad) et C (boutons action)
SECTION "Input", ROM0

wInputCur:  DS 1    ; Déclaré ici pour simplicité
wInputPrev: DS 1

ReadInput:
    ; Sélectionner boutons action (A, B, Start, Select)
    ld      a, $20
    ld      [rP1], a
    ld      a, [rP1]
    ld      a, [rP1]        ; Double lecture (stabilisation)
    cpl
    and     $0F
    swap    a
    ld      b, a            ; B = boutons action (nibble haut)

    ; Sélectionner D-pad
    ld      a, $10
    ld      [rP1], a
    ld      a, [rP1]
    ld      a, [rP1]
    cpl
    and     $0F
    or      b
    ld      [wInputCur], a

    ; Reset joypad
    ld      a, $30
    ld      [rP1], a
    ret

; ============================================================
;  MISE À JOUR DU JOUEUR
; ============================================================
SECTION "Player", ROM0

UpdatePlayer:
    ld      a, [wInputCur]

    ; --- Mouvement horizontal ---
    bit     5, a            ; A (bit5) = droite
    jr      z, .checkLeft
    ld      a, PLAYER_SPEED
    ld      [wVelX], a
    jr      .doneH

.checkLeft:
    ld      a, [wInputCur]
    bit     4, a            ; B (bit4) = gauche
    jr      z, .noH
    ld      a, -PLAYER_SPEED
    ld      [wVelX], a
    jr      .doneH

.noH:
    xor     a
    ld      [wVelX], a

.doneH:
    ; --- Saut ---
    ld      a, [wInputCur]
    bit     6, a            ; Bouton A (bit6) = saut
    jr      z, .noJump
    ld      a, [wOnGround]
    or      a
    jr      z, .noJump
    ld      a, [wJumpTimer]
    or      a
    jr      nz, .noJump
    ; Appliquer force saut (valeur négative = monter)
    ld      a, $F0          ; -16
    ld      [wVelY], a
    xor     a
    ld      [wOnGround], a
    ld      a, 10
    ld      [wJumpTimer], a

.noJump:
    ; Décrementer timer saut
    ld      a, [wJumpTimer]
    or      a
    jr      z, .skipJT
    dec     a
    ld      [wJumpTimer], a

.skipJT:
    ; --- Appliquer gravité ---
    ld      a, [wOnGround]
    or      a
    jr      nz, .onGround
    ld      a, [wVelY]
    add     a, GRAVITY
    ; Plafonner chute
    cp      MAX_FALL
    jr      c, .okGrav
    ld      a, MAX_FALL
.okGrav:
    ld      [wVelY], a

.onGround:
    ; --- Appliquer vitesse X à position ---
    ld      a, [wPlayerX]
    ld      c, a
    ld      a, [wVelX]
    add     a, c
    ; Bornes horizontales (8 à 152)
    cp      8
    jr      nc, .okXLow
    ld      a, 8
.okXLow:
    cp      152
    jr      c, .okXHigh
    ld      a, 152
.okXHigh:
    ld      [wPlayerX], a

    ; --- Appliquer vitesse Y à position ---
    ld      a, [wPlayerY]
    ld      c, a
    ld      a, [wVelY]
    add     a, c
    ld      [wPlayerY], a

    ; --- Collision sol simple (sol fixe à Y=112) ---
    cp      112
    jr      c, .notFloor
    ld      a, 112
    ld      [wPlayerY], a
    xor     a
    ld      [wVelY], a
    ld      a, 1
    ld      [wOnGround], a

.notFloor:
    ; Bord haut
    ld      a, [wPlayerY]
    cp      8
    jr      nc, .okTop
    ld      a, 8
    ld      [wPlayerY], a
    xor     a
    ld      [wVelY], a

.okTop:
    ret

; ============================================================
;  MISE À JOUR OAM (sprite joueur)
; ============================================================
SECTION "OAM", ROM0

UpdateOAM:
    ; Sprite 0 : joueur (tile 1, palette 0)
    ld      hl, wOAMBuffer

    ; Y = playerY + 16 (offset OAM)
    ld      a, [wPlayerY]
    add     a, 16
    ld      [hli], a

    ; X = playerX + 8 (offset OAM)
    ld      a, [wPlayerX]
    add     a, 8
    ld      [hli], a

    ; Numéro de tile
    ld      a, 1
    ld      [hli], a

    ; Attributs (pas de flip)
    xor     a
    ld      [hli], a

    ; Effacer les 9 autres sprites (Y=0 = sprite caché)
    ld      b, 9
.clearLoop:
    xor     a
    ld      [hli], a
    ld      [hli], a
    ld      [hli], a
    ld      [hli], a
    dec     b
    jr      nz, .clearLoop

    ret

; ============================================================
;  DMA OAM TRANSFER (depuis wOAMBuffer)
; ============================================================
OAMDMATransfer:
    ld      a, HIGH(wOAMBuffer)
    ld      [rDMA], a
    ld      b, 160          ; Attendre ~160 micro-secondes
.wait:
    dec     b
    jr      nz, .wait
    ret

; ============================================================
;  CHARGEMENT DU NIVEAU
; ============================================================
SECTION "Level", ROM0

LoadLevel:
    ; Copier la tilemap du niveau vers VRAM $9800
    ld      hl, LevelMap
    ld      de, $9800
    ld      bc, 20*18       ; 20 colonnes × 18 lignes visibles
.loop:
    ld      a, [hli]
    ld      [de], a
    inc     de
    dec     bc
    ld      a, b
    or      c
    jr      nz, .loop
    ret

; ============================================================
;  UTILITAIRES
; ============================================================
SECTION "Utils", ROM0

; MemCopy : copie BC octets de HL vers DE
MemCopy:
    ld      a, [hli]
    ld      [de], a
    inc     de
    dec     bc
    ld      a, b
    or      c
    jr      nz, MemCopy
    ret

; MemFill : remplit BC octets à partir de HL avec A
MemFill:
    ld      [hli], a
    dec     bc
    ld      d, b
    ld      e, c
    or      d
    or      e
    jr      nz, MemFill
    ret

; ============================================================
;  DONNÉES DE TILES (CHR)
; Chaque tile = 16 octets (8x8, 2bpp)
; Tile 0 : vide (transparent)
; Tile 1 : joueur (carré avec yeux)
; Tile 2 : sol / bloc solide
; Tile 3 : plateforme
; Tile 4 : pièce (cercle)
; ============================================================
SECTION "TileData", ROM0

TileData:

; Tile 0 : vide
    DB $00,$00, $00,$00, $00,$00, $00,$00
    DB $00,$00, $00,$00, $00,$00, $00,$00

; Tile 1 : joueur (body)
    DB $3C,$3C, $7E,$7E, $FF,$FF, $FF,$E7
    DB $FF,$E7, $FF,$FF, $7E,$7E, $3C,$3C

; Tile 2 : bloc solide (brique)
    DB $FF,$FF, $81,$81, $BD,$BD, $BD,$BD
    DB $BD,$BD, $BD,$BD, $81,$81, $FF,$FF

; Tile 3 : plateforme (dalle)
    DB $FF,$FF, $FF,$FF, $81,$81, $00,$00
    DB $00,$00, $00,$00, $00,$00, $00,$00

; Tile 4 : pièce
    DB $18,$18, $3C,$3C, $7E,$7E, $7E,$7E
    DB $7E,$7E, $7E,$7E, $3C,$3C, $18,$18

TileDataEnd:

; ============================================================
;  CARTE DU NIVEAU (20x18 tiles = 1 écran)
; 0=vide, 2=bloc, 3=plateforme, 4=pièce
; ============================================================
SECTION "LevelMap", ROM0

LevelMap:
;       Colonnes 0-19
    DB 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2  ; Ligne 0 (ciel/bords)
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 1
    DB 2,0,4,0,0,0,0,4,0,0,0,0,4,0,0,0,0,4,0,2  ; Ligne 2
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 3
    DB 2,0,0,3,3,3,0,0,0,3,3,3,0,0,0,3,3,3,0,2  ; Ligne 4 (plateformes)
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 5
    DB 2,0,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0,4,0,2  ; Ligne 6
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 7
    DB 2,0,0,0,3,3,3,3,3,0,0,0,3,3,3,3,3,0,0,2  ; Ligne 8 (grande plateforme)
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 9
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 10
    DB 2,0,4,0,3,0,0,0,0,3,3,3,0,0,0,0,3,0,4,2  ; Ligne 11
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 12
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 13
    DB 2,2,0,0,0,2,2,0,0,0,2,2,0,0,0,2,2,0,0,2  ; Ligne 14 (blocs)
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 15
    DB 2,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2  ; Ligne 16 (avant sol)
    DB 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2  ; Ligne 17 (SOL)

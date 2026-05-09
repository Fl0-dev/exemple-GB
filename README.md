# GB Platformer 🎮

[![Build ROM](https://github.com/TON_USERNAME/gb-platformer/actions/workflows/build.yml/badge.svg)](https://github.com/TON_USERNAME/gb-platformer/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![RGBDS](https://img.shields.io/badge/RGBDS-%3E%3D0.7-blue)](https://rgbds.gbdev.io)
[![Platform](https://img.shields.io/badge/Platform-Game%20Boy%20DMG-green)](https://en.wikipedia.org/wiki/Game_Boy)

Un platformer authentique pour **Game Boy (DMG)**, écrit entièrement en **Z80 Assembly** avec [RGBDS](https://rgbds.gbdev.io).

---

## Jouer

Télécharger la dernière ROM dans les [Releases](https://github.com/TON_USERNAME/gb-platformer/releases) et l'ouvrir dans un émulateur :

| Émulateur | OS | Lien |
|-----------|-----|------|
| **mGBA** | Win / Mac / Linux | https://mgba.io/ |
| **BGB** | Windows | https://bgb.bircd.org/ |
| **Gambatte** | Win / Mac / Linux | https://github.com/sinamas/gambatte |
| **SameBoy** | Mac | https://sameboy.github.io/ |

### Contrôles

| Bouton | Action |
|--------|--------|
| ← → | Déplacer |
| A | Sauter |
| B | (réservé) |
| Start | Pause |

---

## Structure du projet

```
gb-platformer/
├── src/
│   ├── main.asm          ← Code source principal
│   └── hardware.inc      ← Définitions registres DMG
├── .github/
│   └── workflows/
│       └── build.yml     ← CI GitHub Actions
├── Makefile
├── .gitignore
├── LICENSE
└── README.md
```

---

## Développement

### Prérequis — Windows

#### Option A : MSYS2 (recommandé)

1. Télécharger et installer [MSYS2](https://www.msys2.org/)
2. Ouvrir **MSYS2 MINGW64** et exécuter :

```bash
pacman -Syu
pacman -S mingw-w64-x86_64-rgbds make
```

3. Ajouter `C:\msys64\mingw64\bin` au PATH Windows si nécessaire.

#### Option B : Binaires RGBDS directs

1. Télécharger les binaires depuis [github.com/gbdev/rgbds/releases](https://github.com/gbdev/rgbds/releases)
2. Extraire dans `C:\rgbds\`
3. Ajouter `C:\rgbds` au PATH :
   - `Paramètres` → `Système` → `Informations système` → `Paramètres système avancés` → `Variables d'environnement`
   - Sélectionner `Path` → `Modifier` → `Nouveau` → taper `C:\rgbds`
4. Installer [Make pour Windows](https://gnuwin32.sourceforge.net/packages/make.htm) ou utiliser [Chocolatey](https://chocolatey.org/) : `choco install make`

#### Vérifier l'installation

```bash
rgbasm --version
rgblink --version
rgbfix --version
```

### Compiler

```bash
git clone https://github.com/TON_USERNAME/gb-platformer.git
cd gb-platformer
make
```

La ROM est générée dans `out/gb_platformer.gb`.

### Nettoyer

```bash
make clean
```

---

## Architecture technique

### Mémoire

```
$8000–$97FF   VRAM Tiles      Tiles CHR (joueur, blocs, pièces)
$9800–$9BFF   Tilemap BG      LevelMap 20×18
$C000–$DFFF   WRAM            Variables joueur, OAM shadow buffer
$FE00–$FE9F   OAM             Sprites (DMA depuis WRAM via $FF46)
$FF80–$FFFE   HRAM            Stack
```

### Boucle principale

```
Init
 └─ GameLoop (synchronisée VBlank via halt)
      ├─ ReadInput()        Joypad P1 ($FF00)
      ├─ UpdatePlayer()     Physique : gravité, saut, collision tiles
      ├─ UpdateOAM()        Shadow OAM ← état joueur
      └─ OAMDMATransfer()   DMA $FF46 → OAM réel ($FE00)
```

### Physique

| Paramètre | Valeur |
|-----------|--------|
| Gravité | +2 px/frame |
| Force de saut | $F0 (−16, fixe 8.8) |
| Vitesse max chute | 10 px/frame |
| Vitesse horizontale | 2 px/frame |
| Anti-rebond saut | 10 frames |

### Format tiles 2bpp

```
1 tile = 8×8 pixels = 16 octets
Chaque ligne : 2 octets entrelacés (bit bas, bit haut)
Couleurs : 0 = blanc  1 = gris clair  2 = gris foncé  3 = noir
```

---

## Feuille de route

- [x] Joueur avec physique (gravité, saut)
- [x] Tilemap BG (blocs, plateformes, pièces)
- [x] Collision tiles
- [x] CI/CD GitHub Actions
- [ ] Scrolling horizontal
- [ ] Ennemis avec IA simple
- [ ] Son (canal 1 & 2)
- [ ] Écran titre
- [ ] Plusieurs niveaux (MBC1)
- [ ] Sauvegarde score (RAM cartouche)

---

## Ressources

- [Pan Docs](https://gbdev.io/pandocs/) — référence hardware DMG complète
- [RGBDS Documentation](https://rgbds.gbdev.io/docs/)
- [GB ASM Tutorial](https://eldred.fr/gb-asm-tutorial/)
- [Awesome Game Boy Dev](https://github.com/gbdev/awesome-gbdev)

---

## Licence

MIT — voir [LICENSE](LICENSE).

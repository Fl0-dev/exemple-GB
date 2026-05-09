# ============================================================
#  Makefile - GB Platformer
#  Prérequis : RGBDS installé (https://rgbds.gbdev.io)
#  Commandes :
#    make        → compile la ROM
#    make clean  → supprime les fichiers générés
#    make run    → compile + lance dans mGBA (si installé)
# ============================================================

TARGET  = gb_platformer
SRCDIR  = src
OBJDIR  = obj
OUTDIR  = out

ASM     = rgbasm
LINK    = rgblink
FIX     = rgbfix

ASMFLAGS  = -i $(SRCDIR)/
LINKFLAGS = -d
FIXFLAGS  = -v -p 0 -l 0x33

SOURCES = $(SRCDIR)/main.asm
OBJECTS = $(OBJDIR)/main.o

# ============================================================
#  Règles
# ============================================================
all: dirs $(OUTDIR)/$(TARGET).gb

dirs:
	mkdir -p $(OBJDIR) $(OUTDIR)

$(OBJDIR)/%.o: $(SRCDIR)/%.asm
	$(ASM) $(ASMFLAGS) -o $@ $<

$(OUTDIR)/$(TARGET).gb: $(OBJECTS)
	$(LINK) $(LINKFLAGS) -o $@ $^
	$(FIX) $(FIXFLAGS) $@
	@echo ""
	@echo "✅  ROM générée : $@"
	@echo "   Charger dans mGBA, BGB ou Gambatte pour tester."
	@echo ""

run: all
	mgba $(OUTDIR)/$(TARGET).gb

clean:
	rm -rf $(OBJDIR) $(OUTDIR)

.PHONY: all dirs run clean

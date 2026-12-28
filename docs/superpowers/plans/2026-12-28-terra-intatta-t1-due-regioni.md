# Terra intatta, passo T1: due regioni da attraversare

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una prova a parte, senza nemici: Costa dei fiori e Bosco vecchio di giorno, in sella, col varco in mezzo, canyon e Dente nero all'orizzonte e un affaccio.

**Architecture:** la forma della bozza (`docs/bozze/ambienti/sorgenti/regioni.gd`) la ricalcola Godot (`tools/wilds_shape.gd`) su tutto il mondo; un forno in Python (`tools/wilds_bake.py`) ne fa quote, ombre, pavimento dell'occhio, bordo dove ci si ferma e posti degli alberi. La scena `scenes/wilds.tscn` usa i nodi veri (Tamer, Squad, CameraRig, CameraLook, CombatZones, ZonesRide) con una `MapShape` vera, senza orda. Il terreno si disegna ad anelli attorno a chi guarda: fitto vicino, rado lontano, fino all'orizzonte.

**Tech Stack:** Godot 4.7 (gl_compatibility), GDScript tipizzato, Python con numpy e Pillow.

**Spec:** `docs/superpowers/specs/2026-12-28-terra-intatta-design.md` (passo T1). Approvato da Davide il 2026-12-28: "Sì, fai T1".

## Global Constraints

- Solo T1: niente nemici, notte, frutti, cimeli, falò che si accendono, hub collegato.
- La partita di sempre non cambia: l'unico file del gioco toccato è la prima schermata (un comando in più fra le prove).
- 1 unità della bozza = 10 del gioco. Pendenze dove si cammina: al massimo 30 gradi.
- I numeri stanno in `data/`, i file sfornati non si ritoccano a mano.
- Niente luci di Godot sul terreno: toni piatti a pennellate, come la brughiera.
- `scripts/systems/camera_rig.gd` non si tocca.

## Review Focus

- Si va contro il bordo, un tronco o la riva in sella a slancio pieno: ci si ferma e si scivola, mai dentro.
- Si arriva a un varco chiuso (verso Conca, Torbiera…): una frana lo chiude, non un muro invisibile.
- L'affaccio mentre si muove il mouse o si corre via: la telecamera torna subito alla mano.
- Telecamera bassa nel bosco: tronchi e chiome fra occhio e domatore si diradano.
- Si torna al gioco con Esc a metà affaccio: cursore e fotogrammi tornano normali.

## Compiti

- [x] **1. Forma e forno.** `tools/wilds_shape.gd` (campi grezzi), `tools/wilds_bake.py` (`--check`, `--preview`). Scrive `art/wilds/*.png` e `data/wilds/`. Controlli: pendenza dove si cammina, le due regioni unite da un varco solo, altri varchi chiusi, bordo in un pezzo solo, occhio sopra la terra.
- [x] **2. Modelli.** `tools/wilds_models.py`: alberi vicini e lontani, Albero padre, Dente nero, Grande arco, massi della frana.
- [x] **3. Terreno, cielo e mare.** `WildsLand` (`scripts/systems/wilds_land.gd`), shader `wilds_*`.
- [x] **4. Piante e alberi.** `WildsGrowth` (`scripts/systems/wilds_growth.gd`): accesi vicino, semplici lontano.
- [x] **5. La visita.** `WildsVisit` (`scripts/ui/wilds_visit.gd`), `scenes/wilds.tscn`, tasto J nella prima schermata, nomi delle regioni, affaccio, F1 per gli fps, Esc.
- [x] **6. Prova.** `scenes/tests/test_wilds.tscn`: cammina davvero da una regione all'altra, sella, bordo, affaccio, uscita, errori; `--shots`, `--tour`.
- [x] **7. Documenti, foto e filmato, commit, push.**

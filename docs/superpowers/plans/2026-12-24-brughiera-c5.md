# Brughiera, pezzo C5: i cimeli

*Regole approvate: `docs/PIANO_ZONE.md`, "I cimeli". Chiesto da Davide il 2026-12-24 ("Comincia i cimeli"; "14, tutti tranne il Parafulmine"; il Bastone nel duello vale "dopo un intervento"). Il Parafulmine aspetta il temporale (prova 3). Squadra offerta, posto in più, eventi e ostacoli no.*

## Pezzi

1. **Dati**: `RelicData` (`data/zones_spike/relic_*.tres`, scritti da `RELICS` in `tools/moor_data.py`), disegni di `tools/moor_relics.py` in `art/moor/relics/`.
2. **Offerta e regole della partita** (`zones_relics.gd`, `ZonesRelics`, solo segnali): tre cimeli per guardiano battuto, dopo il patto; sorteggio dal codice della partita.
3. **Schermata** (`zones_relic_screen.gd`): poster e tre fasce, come il patto. Sulla mappa grande (M) l'elenco di quelli presi.
4. **Chi applica la regola**: Tempo e ruota (Clessidra), squadra (Coda, Sedia, Campanella, Sella, Bastone, Fischietto), All-Out (Stivali), orda (Mortaio, Vetro, Seme, Stendardo), branco (Corno).
5. **Duello** (`duel_relics.gd`, `DuelRelics`): i cimeli arrivano in `DuelSetup.relics` e la carta di una mossa dice cosa cambia.
6. **Prove**: gruppo `relics`, `test_duel_relics.tscn`, `test_duel_hud -- --only=relics`, foto 44 e 45, partita automatica.

## Scelte di Claude (il progetto non le dice)

- Il progetto parla di tre elementi e terza mossa. Nel duello un mostro agisce una volta per giro: con due mostri in piedi la Coda vale alla seconda mossa e le Tre corde con due elementi.
- **Sella nel duello**: la schivata a tempo non c'è più, quindi il primo colpo che il domatore prende in ogni turno del boss fa metà danno.
- Fischietto nel duello: la prima mossa del duello è gratis. Con la Clessidra vale per la seconda.
- Seme nel duello: il segno si sceglie nella schermata d'ingresso della tana. Se il boss arriva da solo (20:00, F7) è l'elemento del primo mostro.
- Sedia: "posto libero" è anche un mostro a terra.
- Coda: si ripete solo una mossa che colpisce subito, non una che scoppia dopo.
- Bastone nel duello: aspetta una mossa che colpisce, una cura non lo consuma.
- Corno nel duello: 4 danni per creatura salvata, a ogni giro. Stivali: All-Out carico *almeno* a metà.
- La scelta non si può rifiutare: non c'è Esc.
- Tutti i numeri sono segnaposto.

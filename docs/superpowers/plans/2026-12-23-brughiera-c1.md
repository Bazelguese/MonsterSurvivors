# La brughiera, prova 2, pezzo 1 (C1): cinque roccaforti su otto luoghi

**Obiettivo:** ogni partita ha una mappa diversa, e i 20 minuti si riempiono (con tre roccaforti finiva in 6-7).
**Regole:** `docs/PIANO_ZONE.md` (sezioni 2 e 3) e `docs/PIANO_LUOGHI.md`. Prova 2 approvata da Davide il 2026-12-23, un pezzo alla volta; ha scelto lui di cominciare dai luoghi, e di alzare il boss di partenza a 75% di vita e 85% di danno.

1. **Otto luoghi nei dati** (`places` in `ZonesConfig`, file in `data/zones_spike/`): ai tre di prima si aggiungono Torre caduta, Cresta di ferro, Mulino spezzato, Torbiera, Grande nido. Ognuno ha forma del bordo (la Cresta è un ovale 80 x 26) e, se serve, i punti da cui arriva l'orda: Fonte da due lati, Cresta dalle due punte, Torbiera da quattro pozze di fango.
2. **Il sorteggio** (`ZonesDraw`): 5 luoghi su 8, partenza fra 4 punti, tana fra 3. Esercito e nemici in campo seguono la distanza dalla partenza (600-1000 e 120-260). `strongholds`, `start` e `lair` ci sono solo dopo il sorteggio. Dalla partita prima cambiano almeno due roccaforti.
3. **Cinque premi**, uno per roccaforte: ai tre di prima si aggiungono Due livelli (a tutta la squadra, riserva compresa) e Focus massimo +40 (anche nel duello).
4. **Come si vede:** gli otto luoghi ci sono sempre; stendardi, nomi colorati e numeri solo sulle cinque roccaforti. Sulla mappa gli altri tre sono grigi. La strada è una rete fissa.
5. **Fuori da questo pezzo:** la cosa speciale di ogni luogo (fulmine, getti, campana, pala, ombra, fango che rallenta): è il pezzo dopo.
6. **Prove:** gruppo `places` in `test_zones_checks` (sorteggio su molti codici, forme, direzioni dell'orda); gli altri gruppi continuano coi tre luoghi di prima (`only_places`); foto degli otto luoghi; tre partite automatiche intere con la durata.

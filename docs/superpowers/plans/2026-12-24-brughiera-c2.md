# Brughiera C2 — la cosa speciale di ogni luogo

**Obiettivo:** ognuno degli otto luoghi fa succedere la sua cosa (`docs/PIANO_LUOGHI.md`, approvato da Davide il 2026-12-22; pezzo chiesto il 2026-12-24).

**Regole del progetto:** colpo segnato a terra almeno 2 secondi prima; poco danno al domatore, tanto ai nemici, i mostri della squadra non li tocca; liberato, colpisce solo i nemici; funziona anche nei tre luoghi senza esercito.

**Come è fatto**

- `ZonesTrickData` (`data/zones_spike/trick_*.tres`, scritti da `tools/moor_data.py`): genere, frase, punti, tempi, danni, suoni. Sta nel campo `trick` di `StrongholdData`.
- `ZonesTricks`: orologi e regole. Non tocca nessuno direttamente: manda segnali a orda (`area_struck`, `mud_changed`), eserciti (`crowd_called`, `column_called`, `gates_changed`, `place_passed`), domatore (`tamer_struck`, `tamer_shoved`), sella (`tamer_slowed`), terreno (`pool_changed`), schermata.
- `ZonesTrickView`: segni a terra (`shaders/moor_mark.gdshader`), pala, campana, luce fra le pietre.
- `ZonesHorde`, `ZonesWar`, `ZonesRide`, `Tamer`, `ZonesMoor`, `ZonesHud`: gli agganci.

**Passi**

- [x] Dati, sistema, vista, agganci, collegamenti (`tools/moor_scene.py`).
- [x] Prove `--only=tricks` e `--only=tricks_new`, foto `--only=shots --part=24..30`.
- [x] Giocatore automatico: suona la campana; in fondo scrive la riga "LUOGHI".
- [x] Tre partite automatiche intere, diario, progetto, CLAUDE.md.

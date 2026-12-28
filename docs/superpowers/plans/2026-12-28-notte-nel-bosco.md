# La notte nel Bosco vecchio: piano a passi

Progetto: `docs/superpowers/specs/2026-12-28-notte-nel-bosco-design.md`. Davide ha detto di mettersi al lavoro (2026-12-28): si va di fila, un video quando c'è qualcosa da guardare.

**Come:** `tools/wood_scene.py` scrive `scenes/wood.tscn`, che eredita `scenes/moor.tscn` e cambia solo dati (come `moor_scene.py` fa con `main.tscn`); `tools/wood_data.py` scrive i luoghi e i numeri in `data/wood/`; `ZonesWood` (estende `ZonesMoor`) disegna la terra intatta al posto della brughiera.

**Regole che valgono sempre**
- La partita di sempre non se ne accorge: ogni campo nuovo, vuoto o a zero, lascia tutto com'era; `tools/horde_fingerprint.gd` deve dare le stesse impronte.
- Le coordinate sono quelle del mondo: niente deve dare per scontato che il centro sia lo zero (`middle` di `ZonesConfig`).
- Chi si muove rispetta la forma (`map_shape`), tronchi compresi.

| Passo | Cosa | Finito quando |
|---|---|---|
| **N1** | Il forno: radure, sentieri, forma del solo Bosco (varco chiuso), segni e strade per l'orda coi tronchi | i controlli del forno passano; `test_wilds` pure |
| **N2** | La scena: sette luoghi, eserciti, guardiani, patto, premi, altari, tana, boss; luna; voce nel titolo | una partita automatica libera le roccaforti e arriva al boss, nessuno dentro un tronco |
| **N3** | L'aspetto: chiome che si aprono, terra malata che guarisce, tramonto e notte, varco chiuso, Focus fra gli alberi | foto e filmato guardati a 20, 45 e 70 gradi |
| **N4** (fatto il 2026-12-28) | Quello che resta spento in N2: attività, passaggi, eventi, temporale, quarto che cambia, ostacoli | le loro prove passano anche qui |
| **N5** (fatto il 2026-12-28) | Il libro della mappa del Bosco | si apre e dice il vero |
| **N6** (fatto il 2026-12-28) | Prova generale: tre classi, misure, filmato | partite intere senza errori |

**Dove è facile sbagliare**
- Un luogo col centro dentro un ostacolo: il guardiano tornerebbe a casa contro il tronco.
- Una banda che va dritta al suo posto e trova un tronco: deve scivolare, non fermarsi.
- Un nemico lanciato in aria che ricade in un tronco.
- I materiali `moor_*` sono gli stessi da una scena all'altra: quello che il Bosco cambia lo deve rimettere a posto la brughiera.
- Il titolo, il duello e il ritorno devono riportare nel Bosco, non nella brughiera.

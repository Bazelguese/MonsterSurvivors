# Lo smalto, passo S3: il Focus

Approvato da Davide il 2026-12-28 ("Va bene, fai S3"), sui bozzetti G3, H4, H5 e H6 di `docs/bozze/interfaccia/15_mentre_giochi/`. Progetto: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`.

**Cosa cambia:** solo il disegno. Sistemi, segnali, frasi, tasti e tempi restano quelli di prima.

| Pezzo | File | Cosa fa |
|---|---|---|
| Lista delle mosse | `focus_moves.gd` | lame accanto al mostro, quella scelta grande col bordo bianco; sotto, elemento, descrizione, carattere e gemma |
| Coda | `focus_queue.gd` | in alto a destra: chi, cosa, quanti ne prende, i caratteri; il costo con Tab |
| Squadra e comandi | `focus_squad.gd` | in basso: i musi col posto in coda, e i tasti che servono adesso |
| Mira | `aim_card.gd`, `aim_preview.gd` | sul terreno bordo netto, frecce e gemme; a destra quanti ne prende, grande |
| Presentazione | `cut_in_card.gd`, `focus_cut_in.gd` | una scheda per mossa legata da un nastro, col totale in alto |
| Raffica | `burst_name.gd`, `burst_board.gd`, `focus_constellation.gd`, `focus_cinema.gd`, `link_view.gd` | nome del colpo in basso a sinistra, colpiti in alto, fili e "5 legati" in basso a destra |
| All-Out | `all_out_cut.gd`, `enamel_letters.gd` | i musi in una striscia e la scritta a lettere ritagliate |

- [x] Lista, coda, squadra e comandi
- [x] Mira
- [x] Presentazione, raffica, entrata, fili, All-Out
- [x] Prova nuova `test_focus_look` e prove vecchie aggiornate
- [ ] Giudizio di Davide

**Scelte di Claude, da confermare:** nella coda il costo si legge solo tenendo Tab; il taglio dell'All-Out dura circa sette decimi (0,4 mentre la squadra si raccoglie, il resto sul colpo) perché non ferma il gioco; per tenerlo di più bisogna fermarlo.

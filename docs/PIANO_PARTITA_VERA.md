# La brughiera diventa la partita vera

*2026-12-24. Davide l'ha provata e le piace ("Ho provato la brughiera e mi piace"); alla domanda sul suo ruolo ha scelto "Diventa la partita vera", con l'arena di oggi che resta raggiungibile da un tasto. Piano di Claude, **approvato da Davide lo stesso giorno** ("Approvo, fallo"). P1 e P3 fatti il 2026-12-24; P2 in corso (un blocco trovato con lo Stratega).*

## Cosa cambia per chi gioca

- **All'avvio c'è la brughiera.** La schermata della squadra è quella che oggi si apre col tasto V: si scelgono il primo mostro e la classe, gli altri vengono offerti. Poi 20 minuti di eserciti, eventi, tana e duello.
- **L'arena da 10 minuti non si cancella.** Il tasto V, che oggi apre la brughiera, apre lei ("L'arena da 10 minuti"). Serve per provare in fretta una mossa o un mostro.
- **Dal duello, dalla vetrina e dal canyon** si torna sempre alla brughiera.
- **Le prove restano:** duello col boss (B), vetrina del canyon (M), partita nel canyon (N).
- Regole e numeri non cambiano: è la stessa brughiera di oggi.

## I passi

| Passo | Cosa si fa | Come si vede che va |
| --- | --- | --- |
| **P1** | La brughiera è la scena d'avvio; i quattro comandi della schermata della squadra; i ritorni da duello, vetrina e canyon | Si avvia il gioco e si è nella brughiera; da ogni prova si torna lì. Il duello dell'arena torna all'arena |
| **P2** | Tre partite automatiche intere, una per classe, fino al duello | Nessun errore, il duello comincia con la squadra giusta |
| **P3** | `DESIGN.md`: la partita dura 20 minuti, la scaletta nuova, l'arena diventa una prova. `CLAUDE.md` e diario | I documenti dicono quello che fa il gioco |

## Cosa non si fa qui

- I bonus delle classi: sono in un altro progetto (`PIANO_CLASSI.md`, in un'altra sessione).
- I boss nuovi: vengono subito dopo, con un progetto loro.
- Spostare gli script della brughiera in un'altra cartella: non cambia niente per chi gioca, e si fa quando nessun'altra sessione ci lavora.

## Note per chi costruisce

- `run/main_scene` di `project.godot` passa alla scena della brughiera, che si sposta da `scenes/tests/test_zones_spike.tscn` a `scenes/moor.tscn` (la scrive `tools/moor_scene.py`; la usano `test_zones_*`, `back_scene`, `ZonesTrip`).
- `scenes/main.tscn` **resta la scena base**, quella da cui la brughiera eredita: le prove sull'arena continuano a usarla e non si toccano.
- I ritorni scritti nel codice: `game_scene` di `boss_duel_run.gd`, `exit_scene` di `boss_duel_test.gd` e `map_view_test.gd`, `GAME` di `canyon_game_test.gd`. L'elenco dei comandi lo controlla `squad_screen_test.gd`.
- Il tasto V è l'azione `open_other_game`; dove porta e cosa c'è scritto stanno nei campi `other_game_scene` e `other_game_text` di `SquadSelect`.
- Partenza e ritorni li prova `scenes/tests/test_start_scene.tscn`.

# La brughiera, pezzo 5 (B5): la tana e il boss che cresce

**Obiettivo:** "entro adesso o ne libero un'altra?" diventa una domanda vera, e la partita sulla brughiera ha un finale.
**Regole:** `docs/PIANO_ZONE.md` (sezioni 2, 5 e 7), approvate. Approvato da Davide il 2026-12-23 ("Comincia il pezzo 5"). Il gigante (`docs/PIANO_TANA.md`) è della prova 2: qui la tana è un posto dove si preme E e parte il duello di oggi.

1. **La tana** (`zones_lair.gd`, `ZonesLair`). Chiusa finché non sono libere due roccaforti; poi, da dentro, **E** apre la conferma. A 20:00 il boss arriva comunque, con avvisi a 5 minuti, 1 minuto e 10 secondi.
2. **Il boss che cresce.** Vita dal 50% (fino a 8:00) al 100% (20:00), danno dal 70% al 100%, in linea retta. Passa al duello in `DuelSetup` con due moltiplicatori che di norma valgono 1; il danno vale per ogni colpo del boss, attacco speciale compreso.
3. **La conferma** (`zones_lair_screen.gd`): poster col boss corrotto e due fasce, "Entra adesso" e "Non ancora", coi numeri del boss di adesso e delle 20:00, e cosa si lascia indietro (roccaforti in piedi, premi accesi).
4. **Come si vede** (`zones_lair_view.gd`): tre massi chiudono il varco e sprofondano quando si apre; dentro si accende una colonna. Tana su radar, mappa (M) e cartello, con lo stato e quanto è forte il boss.
5. **Finito il duello si torna nella brughiera**, non alle colline (`back_scene` in `DuelSetup`).
6. **Prove:** gruppo `lair` in `test_zones_checks`; `trip`, il viaggio intero coi tasti (brughiera, tana, duello, ritorno); foto 11 e 12; partite automatiche fino al duello entrando presto e tardi; equilibrio con `test_duel_balance` a metà e a piena forza.

Agganci nel gioco, spenti di norma: `on_boss_called` di `RunSystem`, `on_boss_strength_changed` e `back_scene` di `DuelGate`, i tre campi di `DuelSetup`.

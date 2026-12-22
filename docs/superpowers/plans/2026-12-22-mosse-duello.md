# Le mosse nel duello — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nel duello col boss ognuna delle 90 mosse ha una versione sua, fatta di pezzi comuni, che usa stati e meccaniche delle linee.

**Architecture:** ogni `TechniqueData` ha un campo `duel` con una Resource `DuelMoveData` (colpo, stato, bonus con condizione, effetti). `DuelSystem` (`duel.gd`) tiene turni e orologio; tre aiutanti `RefCounted` tengono il resto: `DuelStates` (stati del boss), `DuelLines` (contatori delle linee), `DuelMoves` (conti delle mosse, effetti, cose in campo). Le viste ascoltano i segnali.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati in `.tres`.

**Spec:** `docs/MOSSE_DUELLO.md` (approvato da Davide il 2026-12-22, scelta di chi agisce compresa).

## Global Constraints

- Regole di `CLAUDE.md`: numeri solo nei dati, segnali fra sistemi, niente `Engine.time_scale`, codice tipizzato, commenti in italiano.
- Nessun `if` sul nome di una mossa. Una mossa senza `duel` usa la famiglia, come oggi.
- Le mosse nell'orda non cambiano: in `data/moves/` si aggiunge solo il campo `duel`.
- `DuelConfig.move_versions` spento = regole dei passi D2-D3 (famiglie, niente contatori, niente Focus dell'attacco base): serve solo alle prove vecchie.
- Prove, tutte in parallelo e con `--fixed-fps 60`: `test_boss_duel` (`--check`), `test_duel_monster_life`, `test_duel_gate`, `test_duel_moves` (nuova), con `--quit-at-end`. Attesa: "tutto come previsto" in tutte.
- Ogni passo: prova che fallisce, codice, prova che passa, diario, commit in italiano, push.

## Scelte tecniche

- **Azioni in fila.** Seconda volta di Overclock, attacco base gratis, scoppi e colpi che tornano all'inizio del turno passano da una coda, uno alla volta (`action_seconds`, `event_seconds`), così si vedono.
- **Chi agisce.** Si parte dal primo mostro che non ha ancora agito; A/D (o le frecce) passano agli altri. Segnale `who_can_act_changed`, funzione `on_fighter_selected(step)`.
- **Can Opener "per 2 giri":** armatura rotta fino alla fine del secondo giro dopo quello del lancio.
- **Wither** toglie una quota fissa: non contano Potenza, debolezza né bonus aperti.
- **Attacchi base:** non usano né consumano scoperto e sbilanciato; consumano una carica.
- **Trappola che ferma l'attacco:** l'attacco non viene tolto dal ciclo del boss, come oggi con lo stordito.
- **Versioni in file propri:** `data/duel_moves/<cartella>/<mossa>.tres`.

## Review Focus

- Il boss muore per un danno arrivato fuori dai colpi (trappola, scossa di una parata, riccio, coda di inizio turno): il duello finisce una volta sola e niente continua dopo.
- Un mostro va KO con cose sue in campo (Polveriera, creature, esca, all'amo, sottoterra): le cose continuano, i bersagli passano alla regola dopo.
- Tre mostri con lo stesso stordimento o tre trappole per molti giri: il boss attacca comunque.
- Patto, mosse corpo con altro elemento, mostri senza linea, squadra di uno o due mostri: nessun errore.
- Testi delle righe con mosse riposate, senza Focus, sprecate o in guardia: dicono il motivo giusto, e stanno nella riga.

---

### Task 1: Le fondamenta

**Files:**
- Create: `scripts/resources/duel_move_data.gd`, `duel_move_bonus.gd`, `duel_move_effect.gd`, `duel_line_data.gd`; `scripts/systems/duel_states.gd`, `duel_lines.gd`, `duel_moves.gd`; `scripts/ui/duel_moves_test.gd`, `scenes/tests/test_duel_moves.tscn`
- Modify: `scripts/systems/duel.gd`, `duel_gate.gd`; `scripts/resources/technique_data.gd` (`duel`), `monster_data.gd` (`duel_line`), `duel_fighter.gd` (`line_start`), `duel_config.gd`; `data/config/duel.tres`; `scripts/ui/duel_hud.gd`, `duel_autoplay_bot.gd`; `scenes/boss_duel.tscn`, `scenes/main.tscn`; prove vecchie

**Interfaces (Produces):**
- `DuelStates`: `apply(state: int, amount: int, round: int, move: DuelMoveData)`, `has(state: int) -> bool`, `count(state: int) -> int`, `distinct() -> int`, `consume(state: int)`, `extend_all()`, `names() -> PackedStringArray`; `STUNNED = 9`.
- `DuelLines`: `value(fighter) -> int`, `gain(fighter, amount)`, `spend(fighter) -> int`, `damage_multiplier(fighter) -> float`.
- `DuelMoves`: `forecast(fighter: int, choice: int) -> Dictionary` (`damage`, `hits`, `each`, `push`, `closes`, `note`), `run(fighter: int, choice: int, target: int, free: bool)`.
- `DuelSystem`: `on_fighter_selected(step: int)`; segnali `who_can_act_changed(can_act: PackedByteArray, current: int)`, `choice_marks_offered(roles: PackedByteArray, closes: PackedByteArray)`, `fighter_line_changed(fighter: int, text: String, value: int, maximum: int)`, `waiting_changed(texts: PackedStringArray)`, `move_closed(fighter: int, choice: int, text: String)`, `barrier_changed(amount: int)`.

- [ ] Prova: costi 15/25/40; riposo di un giro; attacco base +6 Focus; scelta di chi agisce; strati fino a 5 e cariche fino a 3 (una per colpo); stati segnati fino alla fine del turno dopo; un solo attacco perso per turno e mai due turni di fila; bonus aperti sommati e fermi a +100%; contatori (entrata in proporzione, cresce, cala, batteria che si svuota, fame a 5); mossa senza versione = famiglia.
- [ ] Prova fallita, codice, tutte le prove passano, commit.

### Task 2-9: Gli elementi e le linee

Un passo ciascuno, nell'ordine: Fuoco e furetto; Acqua e medusa; Terra e talpa; Natura e lumaca; Aria e colibrì; Fulmine e lemure; Metallo e tartaruga; Corruzione e tasso.

**Files:** `data/duel_moves/<elemento>/*.tres`, `data/duel_moves/signatures/*.tres`, campo `duel` nelle mosse, `duel_line` nei mostri; pezzi mancanti in `duel_moves.gd`; `scripts/ui/duel_moves_test.gd`.

- [ ] Per ogni mossa della tabella (sezione 6 della spec): una prova che la lancia e controlla danno, costo, stato ed effetto con **i numeri della tabella**, e una col bonus vero e falso.
- [ ] Prova fallita, dati e pezzi, tutte le prove passano, commit.

### Task 10: Le 12 mosse del corpo

Come sopra, con la prova che prendono l'elemento del mostro (Flurry in mano al lemure lascia una carica).

- [ ] Prova finale su tutte: 90 mosse su 90 hanno `duel`, testo e riga non vuoti; ognuna si lancia senza errori.

### Task 11: Partita, equilibrio, documenti

**Files:** `scripts/ui/technique_info.gd` (`duel_line(technique) -> String`), `squad_select.gd`, `learn_move_screen.gd`, `pact_screen.gd`, `evolution_screen.gd`, `scripts/systems/progression.gd`; `data/bosses/rampasso.tres`; `scenes/tests/test_duel_balance.tscn` (duelli giocati dal bot senza grafica); `docs/DESIGN.md`, `CLAUDE.md`, `docs/MOSSE.md`, `docs/PIANO_BOSS.md`, `docs/DIARIO.md`

- [ ] Riga "Nel duello: ..." dove si sceglie una mossa, senza uscire dai riquadri (schermate guardate).
- [ ] Misura col bot su molte squadre: 6-10 giri parando una parte dei colpi, si vince anche senza parare, un colpo ≤ un terzo della vita del boss.
- [ ] Partita automatica fino al duello, `xvfb-run` senza "SHADER ERROR", schermate del duello guardate.
- [ ] Documenti, revisione finale con occhi freschi, correzioni, push, PR #87 aggiornata.

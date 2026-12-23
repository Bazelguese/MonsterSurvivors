# Regia del duello, passo G5: i momenti forti — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** entrata, CHIUDE!, All-Out, boss a terra, contrattacco, parata, metà vita, KO, medusa e finale hanno ognuno la loro scena, e il duello li aspetta.

**Architecture:** le regole restano in `DuelSystem`, che annuncia un attimo prima quello che sta per succedere (`all_out_incoming`, `counter_incoming`, `boss_enraged`, `duel_ending`) e aspetta la scena con `_wait_scene`, come già fa con le mosse. I momenti li gioca `DuelMoments` (`scripts/ui/duel_moments.gd`), un pezzo del regista come `DuelActs`. Quello che copre tutto lo schermo (buio, nome del boss, tagli col muso, lampi) lo disegna `DuelCut` (`scripts/ui/duel_cut.gd`), un Control sopra la schermata che ascolta i segnali di `DuelStage`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, shader Godot, forno dei suoni in Python.

**Spec:** `docs/PIANO_REGIA_DUELLO.md` (sezioni 2, 3, 5, 6, 8; riga G5 della sezione 9).

## Global Constraints

- Durate massime: entrata 3 s; CHIUDE! e All-Out 4 s; passaggio al boss 0,8 s; preparazione 0,6 s; attacco base 0,9 s; mossa 1,3 s; mossa buona 1,8 s. La dissolvenza alla fine della partita: circa 0,6 s.
- Il duello funziona anche senza scena; con `waits_for_scene` spento ordine dei segnali e conti sono quelli di prima (`test_duel_balance` identico).
- Mai `Engine.time_scale`: il rallentatore è `DuelStage._refresh_pace`.
- Camera ferma da `boss_attack_started` a `boss_attack_finished`: nessun rallentatore, scossa o scena grande con colpi in arrivo.
- Scosse, lampi e rallentatore hanno ognuno la propria forza nei dati, fino a zero. Mai più di un lampo a tutto schermo ogni mezzo secondo.
- Occhi del boss sempre rossi, anche mentre si dissolve. Niente billboard. Numeri in `data/config/duel_stage.tres` e `duel_hud.tres`.
- Una scena che si blocca non ferma il duello: durata massima + 1 s.
- 2, 3 e 4 mostri. Nomi in inglese, commenti in italiano. `docs/DESIGN.md` non si tocca.

## Review Focus

- Invio premuto per saltare l'entrata non deve anche scegliere la prima mossa, e saltare a metà ruggito non deve lasciare titolo, buio o boss alzato.
- Il colpo che chiude il duello può arrivare da ogni parte (mossa, CHIUDE!, All-Out, contrattacco, trappola, bruciatura, boss che si colpisce): il finale si vede sempre, una volta sola.
- Mostro KO che era in punta, KO di tutti i mostri, All-Out con un mostro KO: nessuno steso corre o va in punta, il taglio mostra solo chi partecipa.
- R o Esc durante una scena grande, e un duello nuovo subito dopo: niente resta acceso (rallentatore, cielo rosso, buio, taglio).
- Invio tenuto durante ogni scena grande: tutto corre insieme e finisce prima, niente fuori posto.

---

### Task 1: Attrezzi — rallentatore, un lampo ogni mezzo secondo, fogli a terra rialzati

**Files:**
- Modify: `scripts/ui/duel_stage.gd`, `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`, `scripts/ui/duel_sparks.gd`, `scripts/systems/volume_effects.gd`, `scripts/systems/attack_effects.gd`, `scenes/boss_duel.tscn`
- Create: `scripts/ui/duel_moments_test.gd`, `scenes/tests/test_duel_moments.tscn`

**Interfaces (Produces):**
- `DuelStage.slow(seconds: float) -> void`, `DuelStage.flash_ready() -> bool`, segnale `screen_flashed(color: Color)`, `DuelStage.flash_screen(color: Color) -> void`.
- Config: `slow_strength: float` (0-1), `slow_pace: float` (0.22), `flash_gap: float` (0.5).
- `VolumeEffects.flat_rise` e `AttackEffects.flat_rise` (gradi, `@export`, 0 = steso come prima).

- [ ] Prova `_check_tools`: `slow(0.4)` porta `effects_pace_changed` e la velocità di camera, bagliori e figure a `slow_pace`, e dopo 0,4 s della scena tornano a 1; con `slow_strength = 0` restano a 1; `on_boss_attack_started` lo spegne; due `flash_screen` a 0,2 s danno un segnale solo, a 0,6 s due; un colpo in volo appena partito è già girato verso il bersaglio; con `flat_rise = 16` un foglio steso ha il bordo lontano più alto e quello vicino a terra.
- [ ] Rossa, poi codice, poi verde. Suite dei duelli e degli effetti verde. Commit.

### Task 2: Entrata e dissolvenza

**Files:** Create `scripts/ui/duel_cut.gd`, `scripts/ui/duel_moments.gd`, `data/sounds/duel_roar.tres`, `audio/sfx/duel_roar.wav`; Modify `duel.gd`, `duel_stage.gd`, `duel_hud.gd`, `duel_hud_state.gd`, `duel_announce.gd`, `duel_gate_test.gd`, `sounds.gd`, `tools/sfx_bake.py`, `data/config/{duel,duel_stage,sounds}.tres`, `scenes/boss_duel.tscn`.

**Interfaces (Produces):**
- `DuelSystem`: dopo i segnali iniziali `_wait_scene(_begin_player_turn)`.
- `DuelStage`: segnali `title_shown(title: String, subtitle: String, color: Color, seconds: float)`, `curtain_opened(seconds: float)`, `cut_shown(faces: Array[Texture2D], mirrored: Array[bool], colors: Array[Color], title: String, seconds: float)`, `cut_cleared`, `boss_roared`; `on_skip_requested()`; `roar(title, subtitle)`.
- `DuelHud`: segnale `skip_requested`; `state.entering: bool`.
- `DuelMoments.new(stage)`, `enter()`, `skip()`, `is_entering() -> bool`.
- Config: `entrance: bool`, `eyes_shot`, `roar_shot: DuelShot`, `entrance_times: Vector3` (occhi, ruggito, ritorno; somma ≤ 3).

- [ ] Prova `_check_entrance`: niente scelta finché dura; dura ≤ 3 s; il nome del boss si legge una volta sola; gli occhi stanno nel centro dell'inquadratura all'inizio; alla fine camera su `choice_shot`; Invio la salta e non sceglie; a metà ruggito il titolo sparisce; senza scena si sceglie subito. In `duel_gate_test`: la dissolvenza dura ≤ 0,7 s, parte da zero e finisce a nero pieno, senza scritte.
- [ ] Rossa, codice, verde, foto dell'entrata, commit.

### Task 3: CHIUDE! e All-Out

**Files:** Modify `duel_acts.gd`, `duel_moments.gd`, `duel_stage.gd`, `duel_cut.gd`, `duel.gd`, `duel_hud.gd`, `sounds.gd`, `duel_stage.tres`, `boss_duel.tscn`.

**Interfaces (Produces):**
- `DuelSystem.all_out_incoming` poi `_wait_scene(_act.bind(_land_all_out.bind(damage)))`.
- `DuelStage.on_choice_marks_offered(roles, closes)`; `DuelActs.begin(fighter, choice, color, closing: bool)`.
- Config: `cut_seconds` (0.85), `closing_after` (0.7), `slow_seconds` (0.45), `all_out_charge` (0.3), `all_out_stagger` (0.07).

- [ ] Prova `_check_closing` (una mossa segnata CHIUDE: taglio con la sua faccia e il suo nome, colpo dopo il taglio, rallentatore all'impatto, tutto in ≤ 4 s; una non segnata: nessun taglio) e `_check_all_out` (per 2, 3 e 4 mostri, uno KO: il taglio mostra solo chi è in piedi; il danno arriva quando arrivano loro; ≤ 4 s; poi tutti a posto).
- [ ] Rossa, codice, verde, foto, bilanciamento, commit.

### Task 4: Il turno del boss — ultimo colpo, contrattacco, KO, medusa, boss a terra

**Files:** Modify `duel.gd`, `duel_stage.gd`, `duel_moments.gd`, `duel_hud.gd`, `sounds.gd`, `duel_stage.tres`, `boss_duel.tscn`.

**Interfaces (Produces):** `DuelSystem.counter_incoming(fighter: int, element: TypeData)` poi `_wait_scene(_land_counter.bind(who))`; `DuelHud.on_boss_attack_finished()`; `DuelMoments.last_hit()`, `counter()`, `fallen()`, `saved()`, `downed()`. Config: `counter_seconds`, `fallen_seconds`, `down_seconds`, `fallen_shot`.

- [ ] Prova `_check_parry`, `_check_counter`, `_check_fallen`, `_check_saved`, `_check_downed`: in mezzo alla serie scritte piccole e nessun rallentatore; sull'ultimo parato "PARATA!" grande, onda verso il boss, rallentatore; il danno del contrattacco quando il mostro arriva; il KO cade subito, la sua scena parte dopo l'ultimo colpo, poi non è più in punta; idem la medusa; il boss a terra fa polvere, scossa e rallentatore.
- [ ] Rossa, codice, verde, foto, bilanciamento, commit.

### Task 5: Metà vita

**Files:** Modify `duel.gd`, `duel_stage.gd`, `duel_moments.gd`, `duel_scenery.gd`, `shaders/duel_sky.gdshader`, `shaders/duel_ridge.gdshader`, `duel_stage.tres`, `boss_duel.tscn`.

**Interfaces (Produces):** `DuelSystem.boss_enraged(attacks: int)`, una volta per duello; `DuelScenery.set_rage(amount: float)`, `rage() -> float`; config `attack_rage` (0.45), `rage_seconds`.

- [ ] Prova `_check_rage`: sopra metà vita il cielo è rosso solo nel turno del boss e meno; sotto metà resta a 1 anche nella scelta; la scena del ruggito arriva alla preparazione dopo, una volta; dice quanti attacchi fa.
- [ ] Rossa, codice, verde, foto, commit.

### Task 6: Il finale

**Files:** Modify `duel.gd`, `duel_stage.gd`, `duel_moments.gd`, `duel_figure.gd`, `shaders/duel_boss.gdshader`, `duel_stage.tres`, `boss_duel.tscn`, prove che guardavano `on_duel_ended`.

**Interfaces (Produces):** `DuelSystem.duel_ending(won: bool)`, emesso da `_end` prima di decidere se aspettare; `DuelFigure.dissolve(seconds: float)`; config `victory_shot`, `defeat_shot`, `finale_times: Vector3`.

- [ ] Prova `_check_ending`: per ogni strada (mossa, All-Out, contrattacco, trappola, sconfitta, tutti KO) il risultato arriva dopo la scena, una volta, entro 4 s; il boss si dissolve con gli occhi per ultimi; vittoria: camera sulla squadra; sconfitta: sul domatore a terra; il duello nuovo riparte pulito.
- [ ] Rossa, codice, verde, foto, commit.

### Task 7: Guardare, misurare, scrivere

- [ ] `_check_whole`: duelli interi giocati dalla prova con 2, 3 e 4 mostri, con e senza Invio tenuto: 0 avvisi "la scena non ha finito in tempo", ogni scena entro il suo massimo, tutti a posto.
- [ ] Video del bot di un duello intero, guardato. Shader senza "SHADER ERROR". Suite, bilanciamento, partita automatica fino al boss.
- [ ] `CLAUDE.md` (Regia del duello), `docs/DIARIO.md`, riga G5 della tabella. Commit.

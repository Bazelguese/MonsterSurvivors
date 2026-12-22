# Regia del duello, passo G2 — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** camera viva, la punta con gli scambi di posto, la preparazione del boss, e il duello che aspetta la fine della scena.

**Architecture:** `DuelSystem` chiede il permesso alla scena in tre momenti (conferma, passaggio al turno del boss, preparazione dell'attacco) e aspetta solo se la scena si dichiara occupata. `DuelStage` resta il regista; figure, camera e segni a terra passano ognuno nel suo file (`DuelFigure`, `DuelCamera`, `DuelFront`). Le inquadrature diventano dati con un angolo proprio (`DuelShot`).

**Tech Stack:** Godot 4.7 (Compatibility), GDScript tipizzato, shader spatial non illuminati.

**Spec:** `docs/PIANO_REGIA_DUELLO.md`, sezioni 2, 3, 6, 8, 9.

**Esecuzione:** nella sessione di Claude (Davide: "Vai con G2"), una revisione alla fine.

## Global Constraints

- Regole, danni, costi, tasti, finestre di parata e schivata e ritmo dei colpi dentro un attacco invariati. `duel.gd` si tocca solo per l'attesa.
- Le prove senza scena non aspettano nessuno.
- Mentre ci sono colpi in arrivo la camera è ferma: nessuna scossa, nessun cambio.
- Numeri nei `.tres`; mai `Engine.time_scale`; niente billboard; `tilt_changed` e `turn_changed` a ogni cambio d'angolo.
- Occhi del boss sempre rossi. Mai dare per scontati 3 mostri. Fino a G3 le figure stanno sopra la lista di oggi.
- Durate massime: attacco base 0,9 s; mossa 1,3 s; passaggio 0,8 s; preparazione 0,6 s. Limite di sicurezza: durata massima più 1 s.
- Fuori da G2: coreografie (G4), entrata, finale, All-Out, metà vita, KO e contrattacco in grande (G5), schermata (G3).

## Review Focus

- Il boss va giù o il domatore perde mentre la scena è occupata: il risultato arriva una volta sola, dopo la scena. → Task 1
- Ricominciare (R) mentre la scena è occupata: il duello nuovo non eredita l'attesa. → Task 1 e 3
- A/D premuti in fretta durante uno scambio: nessuno finisce nel posto di un altro. → Task 3
- KO in punta a metà attacco, poi attacco successivo su un altro: il KO torna nel ventaglio, steso. → Task 3
- Invio tenuto quando comincia un attacco: gli anelli vanno alla velocità normale. → Task 1

---

### Task 1: Il duello aspetta la scena

**Files:** Modify `scripts/systems/duel.gd`, `scripts/resources/duel_config.gd`, `data/config/duel.tres`, `scripts/ui/duel_hud.gd`, `scenes/boss_duel.tscn`. Create `scripts/ui/duel_pacing_test.gd`, `scenes/tests/test_duel_pacing.tscn`.

**Interfaces — Produces (DuelSystem):**
- `signal action_confirmed(fighter: int, choice: int, element: TypeData, hits_boss: bool)`: la voce è pagata, il colpo non è ancora partito.
- `signal boss_preparing(attack: BossAttackData, index: int)`: dopo `boss_target_changed`, prima di `boss_attack_started`.
- `signal boss_attack_finished`: tutti i colpi conclusi.
- `signal pace_changed(speed: float)`.
- `func on_scene_busy_changed(busy: bool, limit: float) -> void`; `func on_hurry_changed(held: bool) -> void`; `@export var waits_for_scene: bool = true`.
- `DuelConfig.hurry_speed = 3.0`, `hurry_hold_seconds = 0.25`, `scene_grace_seconds = 1.0`.
- `DuelHud`: `signal hurry_changed(held: bool)`, `func on_action_confirmed(...)` (toglie la lista).

- [ ] Prova che deve fallire, senza scena (un finto "regista" che si dichiara occupato dentro i segnali): con nessuno in ascolto conferma e colpo arrivano nella stessa chiamata e l'attacco parte senza pausa; con la scena occupata alla conferma il colpo parte solo quando si libera; dopo il colpo il mostro dopo tocca appena la scena si libera, anche prima di 0,8 s; la preparazione ferma l'attacco fra bersaglio e primo colpo e i ritardi dei colpi restano quelli dei dati; scena mai liberata → avanti dopo `limit + scene_grace_seconds`; `duel_ended` una volta sola e solo a scena libera; `start()` a scena occupata riparte pulito; Invio tenuto → tempi divisi per 3 fuori dagli attacchi, mai durante; `waits_for_scene = false` → come senza scena.
- [ ] Stato nuovo `_State.WAITING` con `_after_scene: Callable`; `_wait_scene(then: Callable)` chiama subito `then` se la scena è libera.
- [ ] Prove verdi: la nuova, `test_duel_moves`, `test_duel_monster_life`, `test_boss_duel --check`, `test_duel_gate`, `test_duel_balance`; commit.

### Task 2: Inquadrature, camera, figure

**Files:** Create `scripts/resources/duel_shot.gd`, `scripts/ui/duel_camera.gd`, `scripts/ui/duel_figure.gd`, `scripts/ui/duel_camera_test.gd`, `scenes/tests/test_duel_camera.tscn`. Modify `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`, `scripts/ui/duel_scenery.gd`, `shaders/duel_plant.gdshader`, `scripts/ui/duel_scenery_test.gd`.

**Interfaces — Produces:**
- `DuelShot extends Resource`: `look_at: Vector3`, `distance`, `tilt`, `turn`, `fov`, `roll`; `func eye() -> Vector3`, `func view() -> Basis`.
- `DuelStageConfig`: `wide_shot, choice_shot, confirm_shot, strike_shot, close_shot, crowd_shot, defense_shot: DuelShot` (`crowd_shot` = `close_shot` con 4 mostri); `view_basis()` = quella di `choice_shot`; movimento: `sway_side, sway_up, sway_roll, sway_seconds, push_distance, push_roll, push_seconds, shake_strength, flash_strength`; tempi: `hop_seconds = 0.4, hop_height, charge_seconds, dash_seconds, base_seconds, move_seconds, support_seconds, all_out_seconds, pass_seconds, prepare_seconds = 0.6`; `waiting_dim: Color`; posti di riserva `spare_two/three/four: Vector3` (dove sta il mostro di punta quando in punta ci va il domatore).
- `DuelCamera extends Camera3D`: `signal view_changed(tilt: float, turn: float)`, `setup(config)`, `go(shot: DuelShot, seconds: float, sway := 0.0)`, `push(toward: Vector3)`, `shake(amount: float)`, `hold()`, `release()`, `is_held() -> bool`, `aim() -> DuelShot`, `project_at_arrival(point: Vector3) -> Vector2`, `var speed: float`.
- `DuelFigure extends MeshInstance3D`: `feet, lift, lean, squash, slide, depth, fallen`, `home: Vector3`, `side: float`; `face(view: Basis, tilt, turn)`, `middle_at_home() -> Vector3`, `hop_to(feet, height, seconds)`, `slide_to(feet, seconds)`, `strike(reach, charge, dash, seconds)`, `shake`, `flash`, `fall`, `rise`, `sink`, `dim(color, seconds)`, `var speed: float`.

- [ ] Prova che deve fallire (camera): nella scelta si muove sempre (in 3 s mai due campioni uguali, mai oltre l'ampiezza dei dati); `hold()` la ferma del tutto anche se arrivano `go`, `push` e `shake`; `release()` porta all'ultima inquadratura chiesta; forza della scossa a zero = nessuna scossa; `view_changed` parte quando cambia l'angolo; dopo `go` finisce sull'inquadratura.
- [ ] Costruire; la radura controlla le piante su tutte le inquadrature, ognuna col suo angolo; `set_turn` gira piante e nebbia.
- [ ] Prove verdi, commit.

### Task 3: La punta e la preparazione

**Files:** Create `scripts/ui/duel_front.gd`, `shaders/duel_front.gdshader`, `shaders/duel_thread.gdshader`, `art/duel/mound.png` (da `tools/duel_props.py`), `scripts/ui/duel_direction_test.gd`, `scenes/tests/test_duel_direction.tscn`. Modify `scripts/ui/duel_stage.gd`, `scenes/boss_duel.tscn`, `scripts/ui/duel_sizes_test.gd`, `scripts/ui/boss_duel_test.gd`.

**Interfaces — Produces (DuelStage):** `signal scene_busy_changed(busy: bool, limit: float)`, `func place_of(fighter: int) -> Vector3` (-1 = domatore), `func in_front() -> int` (-1 = domatore).

- [ ] Prova che deve fallire, con la scena vera e il tempo vero: chi sceglie sta in punta dopo 0,4 s; A/D premuti 7 volte di fila lasciano ognuno in un posto diverso; il bersaglio del boss (mostro o domatore) è in punta prima del primo anello; gli altri sono più scuri; un KO resta steso, lascia la punta all'attacco dopo e torna nel ventaglio; la talpa sottoterra lascia il mucchietto, che la segue; da `boss_attack_started` a `boss_attack_finished` la camera non si muove di un millimetro; ogni azione sta dentro la durata massima; R a metà scena riparte pulito; dopo un duello intero col bot nessun errore.
- [ ] `test_duel_sizes`: gli stessi controlli di oggi per ogni mostro in punta e, nella difesa, anche col domatore in punta; con 4 mostri tutti dentro in `crowd_shot`.
- [ ] Costruire, regolare i numeri guardando le schermate con 2, 3 e 4 mostri; nessun "SHADER ERROR" con `xvfb-run`.
- [ ] Tutte le prove del duello verdi; commit.

### Task 4: Video e documenti

- [ ] Video di un duello col bot; guardare i fotogrammi prima di mandarlo.
- [ ] `docs/DIARIO.md`, `CLAUDE.md`, tabella dei passi del progetto; commit, push, PR aggiornata.

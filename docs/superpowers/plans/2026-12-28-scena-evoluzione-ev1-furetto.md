# La scena dell'evoluzione, EV1 (il furetto) — piano

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Si esegue in questa sessione, un compito alla volta; le caselle tengono il conto.

**Goal:** quando il furetto evolve (stadio 2 e stadio 3) si guarda la scena sul campo, e poi si apre la schermata di oggi; gli altri sette evolvono come adesso.

**Architecture:** `EvolutionScene` (regista, solo segnali e un orologio a tempo vero) sta fra `EvolutionSystem` ed `EvolutionScreen` in `scenes/main.tscn`. `EvolutionView` disegna: una controfigura a ossa (due `RigBody`: corpo di prima e corpo nuovo), l'involucro dell'elemento (`EvolutionShell`, qui `EvolutionFire`) e il nome. La Squadra nasconde il mostro vero e lo ridà alla fine.

**Tech Stack:** Godot 4.7, GDScript tipizzato, forno delle ossa (`tools/rig_bake.py`) e dei suoni (`tools/sfx_bake.py`).

**Spec:** `docs/superpowers/specs/2026-12-28-scena-evoluzione-design.md` (approvato da Davide il 2026-12-28).

## Global Constraints
- Tempi (secondi), stadio 2 / stadio 3: discesa 0,6/0,8; si chiude 1,0/1,4; silenzio 0,4/1,0 (due battiti solo allo stadio 3); si rompe 0,4/0,6; eccolo 1,0/1,2; nome 0,8/1,0. In tutto 4,2 e 6,0.
- Salto: Invio (`ui_accept`) o clic sinistro, da 1/3 di secondo in poi; quel tasto non sceglie niente nella schermata.
- Mai `Engine.time_scale`; niente lampo bianco a tutto schermo, niente sagoma bianca che cresce.
- Numeri nei `.tres`; un elemento senza file in `data/evolution/` = solo la schermata.
- Nessun nemico, compagno o domatore cambia posto (il domatore si vede spostato, ma la sua posizione non cambia).
- Il mostro evolve solo alla conferma. Vale solo per chi è in campo e in piedi.
- Il gioco senza scena (`plays` spento) è identico a prima. Le sfornate non cambiano i movimenti che c'erano.

## Review Focus
1. **Due evoluzioni di fila** (anche dello stesso mostro): la seconda scena comincia pulita, e in mezzo c'è la scelta. → prova `due di fila`.
2. **Invio tenuto premuto** da prima della scena: non salta, non sceglie la strada. → prova `invio tenuto`.
3. **Mostro contro una collina, una costruzione o la parete del canyon:** la telecamera trova un lato libero e non entra nella pietra. → prova `coperto`, e controllo dell'occhio nel canyon.
4. **Folla addosso al mostro** (nemici nello stesso punto): si vede lo stesso. → foto, e controllo sugli uniform dell'orda.
5. **La partita ricomincia o finisce mentre la scena è aperta** (R, C, cambio scena): niente resta nascosto. → prova `interrotta`.

---

### Task 1: due movimenti nuovi nelle ossa del furetto
**Files:** Create `tools/rig_ferret_evolve.py`; Modify `tools/rig_furetto.py`, `tools/rig_mascardo.py`, `tools/rig_fioretto.py`; rigenerati `data/rig/furetto_1..3.tres`.
**Produces:** ruoli `gather` (movimento `si_raccoglie`, 1,0 s, finisce tenendo la posa; stadi 1 e 2) ed `emerge` (`esce`, 0,9 s, finisce in piedi; stadi 2 e 3), nella tabella `ROLES` della ricetta. Scintillo si acciambella come un ermellino che dorme, muso sotto la coda; Mascardo si china in un inchino da spadaccino e si copre col braccio; Mascardo esce con uno scatto dal basso e la coda che frusta; Fioretto esce lento, a testa bassa, e scopre il mantello.
- [ ] Sfornare i tre senza cambiare niente e controllare con `git status` che i file restino uguali.
- [ ] Scrivere i movimenti, sfornare, `git diff` = solo le righe nuove e `roles`.
- [ ] Guardarli coi fogli della vetrina (`test_rig.tscn -- --who=N --sheet=<cartella> --clip=gather|emerge --plain --big`) e `--check`.
- [ ] Commit.

### Task 2: i dati
**Files:** Create `scripts/resources/evolution_scene_config.gd` (`EvolutionSceneConfig`), `evolution_timing.gd` (`EvolutionTiming`), `evolution_shell_data.gd` (`EvolutionShellData`), `data/config/evolution_scene.tres`, `data/evolution/fire.tres`; Modify `scripts/resources/stage_data.gd` (`evolution_marks: PackedVector3Array`: x, y, raggio nel disegno), `data/monsters/furetto_mascherato.tres`.
**Produces:** `config.timing_for(to_stage) -> EvolutionTiming`; `config.shell_for(data: MonsterData, stage: int) -> EvolutionShellData` (null = niente scena); `EvolutionTiming.lengths() -> PackedFloat32Array` (6 fasi) e `total()`; `EvolutionTiming.Phase {DESCEND, SHUT, HUSH, BREAK, SHOWN, NAMED}`.

### Task 3: gli agganci nei sistemi che ci sono
**Files:** Modify `squad.gd`, `tamer.gd`, `horde.gd`, `shaders/enemy_disc.gdshader`, `hd2d_filter.gd`, `shaders/hd2d_filter.gdshader`, `camera_rig.gd`; Create `scripts/systems/sight_line.gd`; Modify `zones_entrance.gd` (`_hidden` usa `SightLine`).
**Produces:**
- `Squad`: `on_actor_wanted(monster: int)` → se è in campo, in piedi e con le ossa, lo nasconde ed emette subito `actor_told(monster: int, at: Vector2, looks_right: bool, rides: bool)`; `on_actor_released()` lo ridà. Intanto i compagni si fermano, si scuriscono e si voltano.
- `Tamer.on_watching(look: Vector3, aside: Vector2)` (INF = finito): sta in guardia, guarda, e il corpo si vede spostato di `aside`.
- `Horde.on_stage_framed(points: PackedVector2Array, pad: float)`: come `on_shot_framed`, ma chi copre sparisce del tutto e niente segni; vuoto = fine.
- `Hd2dFilter.on_darkened(amount: float)`: buio in più fuori dalla luce, i rossi accesi restano.
- `CameraRig.on_directed`: nel canyon l'occhio non scende sotto `eye_floor_at + ground_margin`.
- `SightLine.hidden(eye, look, terrain, map_shape, solids) -> float` (0 = si vede).

### Task 4: il regista
**Files:** Create `scripts/systems/evolution_scene.gd`; Modify `scenes/main.tscn`, `tools/moor_scene.py` (solo `solids_built`), `scenes/moor.tscn`, `scenes/tests/test_canyon_game.tscn` (`map_shape`).
**Interfaces:** Consumes i segnali di `EvolutionSystem` (`paths_offered`, `evolution_offered`, `evolution_changed`). Produces `paths_passed(paths)`, `evolution_passed(monster, data, from, to, how)` verso `EvolutionScreen`; `offered_plain(...)` verso `Sounds.on_evolution_offered`; `playing_changed(active)` (interfaccia, mouse), `staged_changed(active)` (chi disegna nel mondo, fino alla conferma), `framed/released/shaken`, `scene_started(cast: EvolutionCast)`, `scene_moved(phase, at, delta)`, `scene_handed()`, `scene_closed()`, `music_hushed`, `sound_wanted`. `@export var plays: bool = true`.
- [ ] Prova (`scripts/ui/evolution_scene_test.gd`, `scenes/tests/test_evolution_scene.tscn`): i gruppi `tempi`, `salto`, `invio tenuto`, `due di fila`, `casi` (riserva, a terra, altro elemento, due stadi, spenta), `sella`, `coperto`, `interrotta`, `uguale` (posti, vita, tempo, telecamera dopo aver guardato = dopo aver saltato).

### Task 5: quello che si vede
**Files:** Create `scripts/ui/evolution_view.gd`, `evolution_shell.gd`, `evolution_fire.gd`, `shaders/evolve_body.gdshader`, `evolve_flame.gdshader`, `evolve_mote.gdshader`, `evolve_ground.gdshader`; Modify `data/config/shader_warmup.tres`.
- [ ] Foto di ogni fase dei due stadi in arena, brughiera (giorno, notte, in sella, nella folla) e canyon: si guardano una per una e si corregge.
- [ ] La prova misura: controfigura tutta nello schermo in ogni fase, nome leggibile e nello schermo.

### Task 6: i suoni
**Files:** Modify `tools/sfx_bake.py`; Create `data/sounds/evolve_fire_shut.tres`, `evolve_fire_break.tres`, `evolve_name.tres`, `evolve_beat.tres` (il battito riusa `duel_heart.wav`).

### Task 7: le prove di prima e la partita automatica
**Files:** Modify `autoplay_test.gd` (`--skip-evolution`), `zones_autoplay` se serve, le prove sulla partita vera che parlano d'altro (spengono `plays`), `sounds_test.gd` (elenco dei collegamenti).
- [ ] Lanciare: test_evolution, test_evolution_screen, test_learn_moves, test_sounds, test_shader_warmup, test_focus_clean, test_reserve_pact, test_elite_*, le `line_*`, `test_zones_checks --only=growth|prize|entrance|fall|rise`, `test_zones_solo`, canyon (gruppo `view`), `tools/horde_fingerprint.gd` contro main.

### Task 8: video, documenti, PR
- [ ] Filmato delle due evoluzioni con l'audio, mandato a Davide. DIARIO, CLAUDE.md, stato nella spec, PR. Poi si aspetta il suo giudizio.

# Regia del duello, passo G1 — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** il duello si gioca come oggi, ma nella radura di notte, con i posti nuovi sulla linea domatore-punta-boss, una luce sola e la sagoma del domatore.

**Architecture:** un nodo nuovo, `DuelScenery`, costruisce il luogo (cielo, colline, terreno, piante, pietre, nebbia, pulviscolo) e non sa niente del duello. `DuelStage` resta la vista del duello: gli dà i posti e gli gira le luci degli effetti. Tutti i numeri stanno in `DuelStageConfig` (`data/config/duel_stage.tres`).

**Tech Stack:** Godot 4.7 (Compatibility), GDScript tipizzato, shader spatial non illuminati, Python con Pillow per i disegni dei fondali.

**Spec:** `docs/PIANO_REGIA_DUELLO.md` (sezioni 2, 8 e 9). Riferimento visivo e numeri di partenza: `docs/bozze/regia_duello/`.

**Esecuzione:** nella sessione di Claude (Davide ha detto "parti da G1"), con una revisione alla fine.

## Global Constraints

- Regole, danni, costi, tasti e tempi del duello invariati: `scripts/systems/duel*.gd` e `data/config/duel.tres` non si toccano.
- Numeri nei `.tres`; mai `Engine.time_scale`; niente billboard; ogni sprite usa `CameraConfig.sprite_basis(tilt, turn)`.
- `tilt_changed` e `turn_changed` arrivano ad `AttackEffects` e `VolumeEffects`.
- Occhi del boss sempre rossi. Mai dare per scontati 3 mostri.
- 60 fps a 1920x1080 sul PC di Davide: piante in MultiMesh (un nodo per disegno), niente cielo che ricalcola i riflessi.
- La camera in G1 tiene **un angolo solo** (inclinazione e rotazione della scelta) e cambia solo posizione, come oggi. Punta segnata a terra, filo di luce, scambi di posto e angoli diversi sono di G2.
- Finché c'è la lista di oggi (fino a G3) le figure devono starle sopra.
- Commenti in italiano, nomi in inglese, commit in italiano.

## Review Focus

- Ricominciare il duello (R): una sola radura, nessun nodo doppio o perso. → Task 3
- Squadra da 2 o da 4: nessuno coperto dal domatore, tutti dentro lo schermo. → Task 3
- Mostro KO, rialzato, sottoterra, medusa che cambia stadio: colore, ombra e disegno restano giusti con lo shader nuovo. → Task 3
- Una pianta davanti alle figure, tra camera e campo. → Task 2
- Scena senza `scenery_config` o senza effetti a volume: si apre lo stesso, senza errori. → Task 3

---

### Task 1: Disegni e numeri

**Files:** Create `tools/duel_props.py`, `art/duel/*.png` (con `.import`), `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`.

**Interfaces — Produces:**
- `class_name DuelStageConfig extends Resource` con: `boss_at: Vector3`, `tamer_at: Vector3`, `boss_height: float`, `tamer_height: float`, `tamer_idle: Texture2D`, `tamer_order: Texture2D`, `places_two/places_three/places_four: PackedVector3Array` (il primo posto è la punta), `tilt_degrees`, `turn_degrees`, `fov_degrees`, inquadrature `Vector4(punto guardato, distanza)`: `wide_shot`, `choice_shot`, `strike_shot`, `close_shot`, `defense_shot`; luogo: `scenery_seed`, `trees`, `tufts`, `stones`, `motes`, `field_radius`, `moon_direction`, `shadow_reach`, `shadow_color`, `light_gain`, `corruption_reach`.
- `func places(count: int) -> PackedVector3Array` (1 usa i posti da 2, oltre 4 usa quelli da 4)
- `func eye_for(shot: Vector4) -> Vector3`, `func view_basis() -> Basis`, `func front() -> Vector3`, `func line() -> Vector3` (dal domatore al boss, lunga 1).

- [ ] Portare `fondali.py` in `tools/duel_props.py` (uscita fissa `art/duel/`, opzione `--preview <file>`); copiare le due sagome. Import: `mipmaps/generate=true`, `compress/mode=0`, `detect_3d/compress_to=0`.
- [ ] Scrivere la Resource e il `.tres`. Valori fissati: boss (6.4, 0, -2.6) alto 6.0; domatore (-5.4, 0, 1.4) alto 2.25; punta a 5.0 lungo la linea; inclinazione 4.7°, rotazione -36.9°, fov 38°.
- [ ] `tools/godot.sh --headless --path . --import` senza errori; commit.

### Task 2: La radura (`DuelScenery`)

**Files:** Create `scripts/ui/duel_scenery.gd`, `shaders/duel_noise.gdshaderinc`, `duel_light.gdshaderinc`, `duel_ground/duel_sky/duel_ridge/duel_fog/duel_plant.gdshader`, `scripts/ui/duel_scenery_test.gd`, `scenes/tests/test_duel_scenery.tscn`.

**Interfaces — Produces:**
- `class_name DuelScenery extends Node3D`; `func build(config: DuelStageConfig) -> void` (rifà tutto da capo), `func set_lights(spots: PackedVector3Array, glows: PackedVector3Array) -> void`, `func planted() -> Array[Dictionary]` (`{at: Vector3, height: float, kind: String}`, per le prove).
- In `duel_light.gdshaderinc`: `uniform vec4 lights[4]` (x, z, raggio, 0), `uniform vec3 light_colors[4]`, `vec3 light_at(vec2 ground)`.

- [ ] Prova che deve fallire: con lo stesso seme due costruzioni danno le stesse piante; nessun albero o pietra dentro `field_radius` dal centro del campo; per ognuna delle cinque inquadrature nessuna pianta più vicina delle figure si sovrappone sullo schermo a domatore, posti e boss; `build` due volte lascia lo stesso numero di figli; con una luce sul boss `set_lights` arriva a terreno e piante.
- [ ] Costruire. Cielo su una sfera grande con shader spatial. Piante: un `MultiMeshInstance3D` per disegno, tinta nel colore dell'istanza, dondolio nei dati dell'istanza.
- [ ] Prova verde senza schermo; con `xvfb-run` nessun "SHADER ERROR"; guardare la schermata; commit.

### Task 3: Il duello nella radura

**Files:** Modify `scripts/ui/duel_stage.gd`, `shaders/duel_boss.gdshader`, `scenes/boss_duel.tscn`, `scripts/ui/boss_duel_test.gd`, `scripts/ui/duel_sizes_test.gd`; Create `shaders/duel_actor.gdshader`.

**Interfaces — Consumes:** Task 1 e 2. **Produces:** segnale `turn_changed(turn_degrees: float)`; `@export var config: DuelStageConfig` (senza, usa `DuelStageConfig.new()` coi valori di riserva dello script); `func on_effect_lights_changed(spots, glows)`; `func ground_of(fighter: int) -> Vector3`.

- [ ] Aggiornare `duel_sizes_test` alla configurazione (inquadrature e posto del domatore dai dati, `eye_for`) e aggiungere: il domatore è uno sprite dentro lo schermo; nessun mostro lo copre e lui non copre il centro di nessun mostro; il boss è a destra di tutti di almeno 200 pixel; dopo un secondo `start` c'è una sola radura; KO, rialzo e cambio di stadio cambiano tinta e disegno (`shader_parameter/tint`, `sprite`) e l'ombra prende il disegno nuovo; sottoterra l'ombra non si vede.
- [ ] Vederla fallire, poi: posti e inquadrature dai dati; movimenti lungo `config.line()` invece che lungo x; figure con `duel_actor` (tinta, lampo, luce di bordo dalla luna, luce degli effetti); ombre con `sprite_shadow`, figlie della figura; bordo di luce e luce degli effetti anche in `duel_boss`; `turn_changed` emesso e collegato; `lights_changed` di `VolumeEffects` collegato alla scena.
- [ ] Tutte le prove del duello verdi (`test_boss_duel --check`, `test_duel_sizes`, `test_duel_monster_life`, `test_duel_moves`, `test_duel_gate`), schermate a 2, 3 e 4 mostri guardate; commit.

### Task 4: Fps, video e consegna

**Files:** Create `scripts/ui/fps_label.gd`; Modify `scenes/boss_duel.tscn`, `docs/DIARIO.md`, `CLAUDE.md`, `docs/PIANO_REGIA_DUELLO.md`.

- [ ] F1 nel duello mostra e nasconde gli fps (nascosti all'avvio), con la media e il peggiore degli ultimi 2 secondi. Prova: nascosta all'avvio, F1 la accende e la spegne.
- [ ] Video di un duello giocato dal bot, guardato fotogramma per fotogramma nei momenti chiave.
- [ ] Revisione finale di tutto il passo, correzioni, documenti, push.

# Regia del duello, passo G4: coreografie ed effetti — piano

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Ogni mossa del duello si gioca con una di sei coreografie (assalto, salto, tiro, dal cielo, posa, sostegno), con peso normale o buono; gli effetti che partono da soli si vedono insieme in un momento breve; numeri, barre e suoni nascono all'impatto.

**Architecture:** La coreografia si sceglie dai dati (gesto → coreografia in `duel_stage.tres`, eccezioni nel campo `act` di `DuelMoveData`). Un pezzo nuovo del regista, `DuelActs`, la gioca: tiene occupata la scena fino all'impatto, così `DuelSystem` calcola e annuncia il colpo in quell'istante e interfaccia e suoni restano collegati come oggi. Bagliori, colpi in volo e luci li disegna `DuelSparks`, che prende il posto delle palle colorate.

**Tech Stack:** Godot 4.7, GDScript tipizzato, shader spaziali, prove headless `--fixed-fps 60`.

**Spec:** `docs/PIANO_REGIA_DUELLO.md`, sezioni 5, 6, 8, 9 (riga G4).

## Global Constraints

- Durate massime: attacco base 0,9 s; mossa normale 1,3 s; mossa buona 1,8 s; effetti da soli 0,6 s, al massimo due volte a giro; passaggio 0,8 s; preparazione 0,6 s.
- Il duello funziona anche senza scena; mai `Engine.time_scale`; niente billboard; numeri nei `.tres`.
- Camera ferma da `boss_attack_started` a `boss_attack_finished`. Mai dare per scontati 3 mostri (2, 3, 4).
- Le regole non cambiano: `test_duel_balance` deve dare gli stessi numeri di prima.
- Fuori da G4 (sono G5): entrata, taglio di CHIUDE!, All-Out, boss a terra, contrattacco e parata grandi, metà vita, KO, finale, disegni stesi schiacciati. `docs/DESIGN.md` non si tocca.
- Codice in inglese, commenti e commit in italiano.

## Review Focus

- La mossa che scoppia il giro dopo, lanciata da chi intanto è KO: il colpo cade lo stesso e nessuno corre o si rialza.
- Mossa doppia (Overclock) e attacco base gratis: la seconda azione parte mentre la figura sta ancora tornando; nessuno resta fuori posto.
- Invio tenuto (3x) o R nel mezzo del fermo d'impatto: la velocità torna quella giusta, niente resta congelato.
- Il boss muore per un effetto che parte da solo: il risultato arriva una volta sola, dopo la scena.
- Il colpo del boss parato in anticipo o colpo su un bersaglio appena caduto: il colpo in volo sparisce con il suo anello.

---

### Task 1: quale coreografia usa ogni mossa

**Files:** Modify `scripts/resources/duel_move_data.gd`, `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`, i file di eccezione in `data/duel_moves/`. Create `scripts/resources/duel_act.gd`, `scripts/ui/duel_acts_test.gd`, `scenes/tests/test_duel_acts.tscn`.

**Interfaces — Produces:** `enum DuelMoveData.Act { BY_GESTURE, ASSAULT, LEAP, SHOT, SKY, PLACE, SUPPORT }`; `@export var act: Act`; `DuelAct` (Resource: `charge, travel, after: float`, `drawn_at_launch: bool`, `shot: DuelShot`); `DuelStageConfig.act_of(move: TechniqueData) -> DuelMoveData.Act` (null = attacco base = ASSAULT); `DuelStageConfig.numbers_of(act) -> DuelAct`; `good_seconds: float`.

- [ ] Prova: per tutte le mosse di `data/moves/` con versione da duello, `act_of` è la coreografia della tabella della sezione 5; boulder_toss e skybolt SKY, needlestorm ed evil_eye SHOT, powder_keg (in ritardo) PLACE; ogni firma ha un `act` scritto; `charge + travel + after` ≤ 1,3 (base ≤ 0,9) e con `good_seconds` ≤ 1,8.
- [ ] Rossa (la classe non c'è) → scrivere dati e funzioni → verde → commit.

Firme: bear_trap PLACE; blow_a_fuse, clamp_down, fleche, heartpiercer, ravage, riposte ASSAULT; undermine LEAP; fault_line, frond_fan, third_eye, transfix, unfurl SHOT; maelstrom, stormcatcher SKY; wing_frenzy SUPPORT. In più tail_sweep e rend ASSAULT (colpi del corpo: non cadono dal cielo e non si tirano).

### Task 2: bagliori, colpi in volo, luci (`DuelSparks`)

**Files:** Create `scripts/ui/duel_sparks.gd`, `shaders/duel_spark.gdshader`. Test in `duel_acts_test.gd`.

**Interfaces — Produces:** `DuelSparks` (Node3D): `enum Kind { HALO, STAR, RING, SLASH, BEAM, COMET }`; `setup(config)`; `face(view: Basis)`; `var speed: float`; `flash(kind, at: Vector3, color, size: float, seconds: float, delay := 0.0) -> void`; `fly(from, to: Vector3, color, width: float, seconds: float, arc := 0.0, eager := false) -> int` (numero del colpo); `stop(id: int)`; `alive() -> int`; `where(id) -> Vector3`; `clear()`. Quadrati creati all'avvio (`spark_pool` nei dati) e riusati.

- [ ] Prova: un colpo in volo è a `from` all'inizio, a `to` quando il tempo è finito, poi sparisce; con `speed` 3 arriva in un terzo; pool pieno: il più vecchio lascia il posto, nessun nodo nuovo; `stop` lo toglie subito.
- [ ] Rossa → codice e shader → verde → commit.

### Task 3: le figure sono vive

**Files:** Modify `scripts/ui/duel_figure.gd`, `duel_stage_config.gd`, `duel_stage.tres`.

**Interfaces — Produces:** respiro (`breath_amount`, `breath_seconds`), `recoil(push: Vector3, delay := 0.0)`, `leap(reach, charge, flight, height, back)`, `cast(charge, hold)` (si raccoglie, scatta in avanti e torna), `look_up(charge, hold)`, `strike(...)` invariata. Gli scatti scrivono `feet/lift/lean/squash`; il contraccolpo un suo spostamento `knock`.

- [ ] Prova: a riposo l'altezza della figura cambia nel tempo ma i piedi no; stesa non respira; `leap` arriva a `reach` dopo charge+flight, passando più in alto di `height * 0.9`, e torna a casa; `recoil` si allontana e torna; tutti finiscono con posa a zero.
- [ ] Rossa → codice → verde → commit.

### Task 4: il regista gioca le coreografie (`DuelActs`), pesi normale e buono

**Files:** Create `scripts/ui/duel_acts.gd`. Modify `duel_stage.gd`, `duel.gd` (segnale `support_aimed(target: int)` prima di `action_confirmed` quando c'è un bersaglio), `scenes/boss_duel.tscn`, `data/config/duel_stage.tres` (inquadrature `field_shot`, `impact_shot`, `squad_shot`).

**Interfaces — Consumes:** Task 1-3. **Produces:** `DuelActs.begin(fighter, choice, element)`, `land(fighter, choice, element, damage, matchup)`, `make_good()`; `DuelStage.effects_pace_changed(speed)` al posto di `pace_changed` verso AttackEffects e VolumeEffects.

- [ ] Prova: tutte le 90 mosse, una per una, con la scena vera e 2, 3, 4 mostri a rotazione: nessun errore; da `action_confirmed` alla fine ≤ 1,3 (1,8 se debolezza o reazione); all'impatto chi fa ASSAULT/LEAP è dal boss, chi fa le altre è in punta; il numero (`action_resolved`/`support_resolved`) nasce a `charge + travel`; alla scelta dopo tutti sono al loro posto. Mossa buona: camera su `impact_shot`, figure ferme nel fermo d'impatto e poi di nuovo in moto, anche con Invio tenuto o ricominciando.
- [ ] Sostegno: la luce va su chi la riceve (bersaglio scelto; tutti per i potenziamenti; sé stesso per wing_frenzy).
- [ ] Rossa → codice → verde → suite del duello verde → commit.

### Task 5: gli effetti che partono da soli

**Files:** Modify `duel.gd`, `duel_moves.gd`, `duel_stage.gd`, `duel_hud.gd`, `boss_duel.tscn`.

**Interfaces — Produces:** segnale `burst_incoming(fighter, choice, element)`; `DuelSystem` fa insieme colpi che tornano e cure all'inizio del turno del giocatore, e insieme creature, bruciatura, mosse che restano e rovi all'inizio di quello del boss, poi aspetta la scena.

- [ ] Prova: con creature, bruciatura, due mosse che restano e una cura in ritardo: al massimo due momenti a giro, ognuno ≤ 0,6 s; nessuno si muove dal posto, chi è in punta non cambia; tanti bagliori quanti effetti; Powder Keg: allo scoppio il numero nasce quando il colpo è caduto, nessuno corre, anche con chi l'ha lanciata KO; il boss che muore così dà un solo risultato, dopo la scena.
- [ ] Rossa → codice → verde → `test_duel_moves` verde e bilanciamento uguale → commit.

### Task 6: i colpi del boss volano, le scritte seguono la scena

**Files:** Modify `duel_stage.gd`, `duel_hud.gd`, `duel_hud.tres`, `duel_hud_config.gd`, `duel_camera.gd`.

- [ ] Prova: per ogni anello un colpo in volo dal boss, che al tempo dell'anello è sul bersaglio e sparisce con lui; coi colpi in arrivo la camera resta ferma; una scritta nata sul bersaglio, quando la camera cambia inquadratura, si sposta con lui e non finisce sugli occhi del boss; scosse e tempi della camera vengono dai dati.
- [ ] Rossa → codice → verde → commit.

### Task 7: guardare e chiudere

- [ ] Fotografare le 90 mosse all'impatto (foglio di provini), le sei coreografie fotogramma per fotogramma, il video intero; correggere ciò che non si legge; zero SHADER ERROR.
- [ ] `CLAUDE.md`, `docs/DIARIO.md`, riga G4 in `docs/PIANO_REGIA_DUELLO.md`; suite completa; partita automatica fino al duello; commit.

# Boss in 3D, passo B1: il corpo. Piano

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Si esegue in questa sessione, senza un altro ok: Davide ha approvato i passi e detto "parti dal corpo".

**Goal:** il modello del boss con le ossa, le quattro creature della gabbia e una vetrina dove guardarlo accanto al domatore. Il gioco non cambia.

> **Cambiato mentre si costruiva (Davide, 2026-12-26):** niente quattro creature. Nella gabbia c'è una massa generica, parte del corpo: il compito 2, `cage()` di `BossModel` e il tasto C della vetrina non ci sono più.

**Architecture:** un forno (`tools/boss_model.py`) parte dalla bozza e scrive `art/boss/`. La posa calma è la posa di riposo delle ossa; le altre si ottengono portando gomiti e polsi sui punti voluti, lo stesso conto che servirà in gioco. Le creature sono modelli a parte, appesi all'osso `cage`.

**Tech Stack:** Python con numpy e Pillow, `tools/model_core.py`, Godot 4.7.

**Spec:** `docs/superpowers/specs/2026-12-26-boss-3d-design.md`

## Global Constraints
- Corpo più una creatura: al massimo 5000 triangoli.
- Occhi sempre rossi, i suoi e quelli della creatura; viola solo la creatura; niente rosa.
- Due sfornate danno file identici.
- Va col tempo di chi lo usa (`on_sim_speed_changed`), mai con quello del motore.
- Nessun file del gioco vero cambia (duello, tana, dati dei boss).

## Review Focus
- Una creatura che sbuca fra le costole chiuse: deve starci dentro in ogni posa con la gabbia chiusa.
- Gomito e polso piegati molto: il braccio non si assottiglia né si stacca.
- Le mani a terra: niente dita sotto terra né sollevate nella posa calma.
- Facce al rovescio (mantello, interno del cappuccio): il gioco non disegna il retro.
- Cambiare creatura più volte non ne lascia due nella gabbia.

### Task 1: il corpo con le ossa
**Files:** Create `tools/boss_model.py`; Create `art/boss/boss.glb`, `boss.png`.
**Produces:** `python3 tools/boss_model.py [--only body|rampasso|lombrico|squalo|sfinge] [--preview <cartella>] [--check]`. Ossa: `hips spine neck head maskL maskR eyeL eyeR ribL0..2 ribR0..2 cage`; per ogni braccio grande `FL FR BL BR` e piccolo `SL SR`: `arm<k> fore<k> hand<k>` e dita `f<k><0-4>a`, `b` (piccole: solo `a`); stoffa `train0 train1 cape? strip? tail0 tail1`. Pose, come movimenti di due fotogrammi: `calm order down split`.
- [ ] Controlli nel forno, che fermano la scrittura: triangoli; facce in fuori; pesi che fanno 1; nessun triangolo vuoto; in `calm` tutti i palmi e le dita grandi fra 0 e 0,05 da terra e niente sotto; in `order down split` i polsi arrivano dove si voleva (entro 0,01) e il braccio non si allunga più di un quarto; la larghezza di ogni avambraccio in posa resta almeno il 60% di quella a riposo; le quattro pose ci sono.
- [ ] Lanciarlo, guardare i fogli di `--preview` accanto alla bozza approvata.
- [ ] Commit.

### Task 2: le quattro creature
**Files:** Modify `tools/boss_model.py`; Create `art/boss/creature_<nome>.glb`, `.png`.
**Produces:** quattro modelli con l'origine sull'osso `cage` e le ossa `body`, `head`.
- [ ] Controlli: al massimo 600 triangoli; tutti i punti dentro lo spazio della gabbia chiusa (ellisse delle costole meno 0,02), salvo le zampe che si aggrappano; almeno due occhi rossi accesi rivolti in avanti; sagome diverse fra loro.
- [ ] Guardarle accanto agli sprite.
- [ ] Commit.

### Task 3: nel motore
**Files:** Create `scripts/systems/boss_model.gd`, `scripts/resources/boss_model_config.gd`, `data/config/boss_model.tres`, `shaders/boss_model.gdshader`, `scenes/boss_model.tscn`.
**Produces:** `class_name BossModel extends Node3D`: `cage(creature: PackedScene, cloth: Texture2D)`, `hold(pose: StringName)`, `current_pose() -> StringName`, `body() -> MeshInstance3D`, `eyes() -> PackedVector3Array`, `triangles() -> int`, `paint(what: StringName, value: Variant)`, `shade(...)`, `on_sim_speed_changed(sim_speed: float)`.
- [ ] Shader: gli stessi toni della bozza approvata, tessuto con alfa 0 = acceso, filo della luna.

### Task 4: la vetrina
**Files:** Create `scripts/ui/boss_model_test.gd`, `scenes/tests/test_boss_model.tscn`.
Nella radura del duello, col domatore e la squadra al loro posto. Q/E lo girano, W/S più vicino o più lontano, 1-4 le pose, C la creatura, H nasconde le scritte.
- [ ] Prova `-- --check --quit-at-end` con `xvfb-run`: pose, creature (una sola alla volta), triangoli, occhi al posto giusto e rossi nella foto, si vede da otto lati, nessun errore (`ScriptErrors`), nessuno "SHADER ERROR".
- [ ] `--shots=<cartella>` e `--tour` da registrare; guardare tutto e mandare a Davide foto e video.
- [ ] Aggiornare `CLAUDE.md`, `docs/DIARIO.md`; commit e push.

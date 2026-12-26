# Canyon, passo K3b: la telecamera sopra le rocce e le sagome — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nella partita di prova del canyon la telecamera non entra mai nella roccia (si alza e continua a guardare lo stesso punto), e domatore e mostri coperti da terreno o rocce si vedono come sagoma chiara. In più due correzioni alla telecamera di tutto il gioco: lo scatto verso il basso col mouse e il Focus riaperto subito dopo una raffica.

**Architecture:** il forno scrive nella forma della mappa una terza tabella di quote, il "pavimento dell'occhio": il tetto (terreno e rocce) con una falda che scende piano tutto attorno, così la quota minima della telecamera non ha gradini. `CameraRig` riceve la forma nel campo facoltativo `map_shape`, tiene l'occhio sopra quel pavimento più il margine che ha già, e quando si alza ricalcola l'inclinazione vera per guardare lo stesso punto; a sprite e oggetti manda l'inclinazione vera. Le sagome sono una seconda passata della stessa figura (`material_overlay`), disegnata solo dove qualcosa di già disegnato le sta davanti **e** dove la tabella del tetto dice che fra la figura e l'occhio c'è la mappa: così un nemico davanti a un mostro non fa comparire niente, e nessuno shader delle altre figure cambia.

**Tech Stack:** Godot 4.7 (GDScript tipizzato, shader, `gl_compatibility`), forno delle mappe in Python (numpy, Pillow).

**Spec:** `docs/PIANO_CANYON.md` (sezione 5 "Si vede sempre tutto", sezione 7 passo K3, sezione 8 e le "Due proposte uscite da K1b"). Regole del progetto: `CLAUDE.md`. Lettura del codice su cui il piano si appoggia (righe al commit e605f77c): riportata nelle note di ogni compito.

## Per Davide (cosa ottieni, cosa no)

- **Ottieni**, nella partita del canyon (tasto N):
  - la **telecamera non entra più nelle pietre**. Succede da vicino, nella raffica: lì si alza quanto basta e si inclina un po' di più, così il mostro resta dov'era sullo schermo;
  - le **sagome**: tu e i tuoi mostri, quando una roccia o un dosso vi coprono, vi vedete come sagoma chiara nel pezzo coperto, come nella vetrina (tasto B lì);
  - in tutta la partita, anche sulle colline e nella brughiera: **niente più scatto verso il basso** se muovi il mouse di colpo dopo una raffica o tornando dal Focus; e **riaprendo il Focus subito dopo una raffica** la telecamera va sul mostro scelto.
- **Non ancora:** i nemici attraversano tutto e non hanno la sagoma viola (K4); le creature evocate non hanno sagoma (deciso da te); il radar non disegna torrente e rocce.
- **Decisioni tue**: vicino a una roccia la telecamera si alza, le rocce non si abbassano (2026-12-23); le sagome vanno bene come nella vetrina (2026-12-23); **prima K3b, poi K4** (2026-12-24); e le quattro di oggi, 2026-12-24, con le domande a scelta: quando si alza **lo sguardo resta sul mostro**; **lo scatto si toglie** senza toccare il contorno del canyon; **sagome solo per domatore e mostri**; **il Focus riaperto subito si sistema qui**.
- **Proposte di Claude dentro questo piano, da approvare con lui:**
  1. **Come nascono le sagome.** Nella vetrina ogni figura lascia un segno dove si vede. Nel gioco, per non toccare gli shader di nemici, evocati, particelle e oggetti, la sagoma compare dove qualcosa la copre **e** la mappa dice che lì davanti c'è terreno o roccia. Conseguenza che si vede: dietro una pianta o un osso (alti al massimo 0,4) non compare sagoma; nella vetrina in teoria sì, in pratica il margine già la toglieva.
  2. **Nella raffica e nella mira la telecamera non guarda mai un punto oltre il bordo del campo.** Oggi guarda il centro del colpo, che in una rientranza del bordo può cadere fuori.
  3. **Il contorno del canyon non cambia.** Il forno scrive una tabella in più; le immagini di oggi devono uscire identiche, e se non escono identiche mi fermo e te lo dico.
  4. **Da vicino le sagome sono macchie piatte**, e più figure coperte insieme si fondono: è così anche nella vetrina. Se giocando non ti convincono, l'alternativa già scritta nel progetto è la roccia che si dirada.
  5. **Sulle colline e nella brughiera la telecamera resta com'è** (a parte le due correzioni): lì non c'è una mappa con il tetto, quindi niente salita e niente sagome.
  6. **La vetrina tiene la sua telecamera.** Fa già la stessa cosa con un suo conto; metterle d'accordo è un lavoro a parte.
  7. **Pensato per la mappa grande in verticale**: la regola non conosce l'altezza delle rocce del canyon, e una prova la fa girare contro una parete alta 8. Ma con pareti così alte la vista si inclina molto verso il basso: quanto è accettabile si decide col progetto del rilievo.

## Global Constraints

- `scenes/main.tscn` non cambia: `git diff origin/main -- scenes/main.tscn` vuoto alla fine di ogni compito. Campi e collegamenti nuovi si danno solo in `scenes/tests/test_canyon_game.tscn`, **dopo** la riga `terrain` del nodo (`tools/moor_scene.py` trova un nodo solo se `terrain` è la prima riga).
- Campo vuoto = come oggi. Senza `map_shape`, o con una forma senza tabella del pavimento dell'occhio, la telecamera fa esattamente i conti di oggi (a parte i Task 3 e 4, che valgono ovunque). Senza `map_look` o senza tabella del tetto, nessuna sagoma. Una forma senza immagine non deve mai essere letta come "tetto a zero": si controlla prima, come fa `Squad` (`squad.gd:1232-1233`).
- Il contorno approvato non si muove. Dopo ogni sfornata le impronte in `art/maps/canyon/bake_manifest.json` dei file che esistevano già devono essere quelle di prima, tranne `canyon_shape.tres`. Se una cambia: non si tiene la sfornata, si riferisce.
- Il forno è legato alla telecamera: chi cambia una riga di `scripts/systems/camera_rig.gd` elencata in `RIG_FORMULAS` (`tools/map_view.py`), o aggiunge un conto che sposta l'occhio, aggiorna `tools/map_view.py` nello stesso commit e lancia `python3 tools/map_bake.py canyon --check`. Le viste che danno forma al contorno (`ceiling_views`) restano quelle di oggi, con un commento che dice perché.
- I numeri stanno nei dati: la falda nella ricetta del forno, il margine è `ground_margin` di `data/config/free_camera.tres` (non se ne aggiunge un secondo), la dolcezza della salita in `free_camera.tres`, colori e margine delle sagome sono già in `MapLook`. Nessun numero del canyon nel codice. Nessun ciclo nuovo in GDScript su ogni cella della mappa.
- I segnali `tilt_changed` e `turn_changed` non cambiano firma: quando la telecamera si alza portano l'inclinazione vera. Nessun billboard; mai `Engine.time_scale`; regola 6 di `CLAUDE.md` (forma e aspetto sono dati condivisi, nessuna funzione di domanda nuova sull'orda).
- L'orda non si tocca (K4), nemmeno i suoi shader. Non si toccano gli shader di evocati, particelle, oggetti e mappa.
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano. Commit in italiano, uno per compito che funziona; due righe in `docs/DIARIO.md` a fine compito.
- Comandi di prova. Ogni lancio di Godot: `flock -o <lock> timeout <secondi> <comando>`, uscita in un file. Con lo schermo: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. **Si leggono le ultime righe, non il codice d'uscita**; nessun `SCRIPT ERROR` né `SHADER ERROR` nel log. Gli shader si compilano solo con lo schermo. `test_burst_camera` e `test_burst_exit` con `--headless --fixed-fps 60`, a gruppi; `test_minimap` senza `--fixed-fps`.
- I controlli nuovi della partita vanno in file loro, `scripts/ui/canyon_checks_<nome>.gd` (`class_name`, `const CHECKS`, `static func run(test: CanyonGameTest)`), sommati in `EXPECTED_CHECKS` e chiamati in `_run` **prima** di `CanyonChecksShots`.

## Review Focus

1. **Telecamera senza mappa e mappa senza tetto.** Colline, brughiera (anche in sella e col gigante: `_pull`, `_shared`) e ogni scena di prova: posizione e rotazione identiche a oggi, numero per numero, in tutte le viste. (Task 2)
2. **Girare attorno a una roccia da vicino.** Nella vista più bassa, a ogni fotogramma l'occhio sta sopra il tetto più il margine, sale e scende senza gradini, e il soggetto non si sposta sullo schermo. (Task 1, 2)
3. **Chi ascolta l'inclinazione.** Sprite, oggetti della mappa, barre, segni e la mira sotto il cursore devono ricevere e usare l'inclinazione vera, o da vicino gli sprite si piegano rispetto alla telecamera e la mira sbaglia punto. (Task 2)
4. **Un nemico davanti e nessuna roccia**: niente sagoma. Una roccia davanti: sagoma solo nel pezzo coperto, col bordo che segue la pietra. Due sagome una sull'altra non si sommano. (Task 5, 6)
5. **Ciò che sta attaccato a una figura non diventa sagoma e non la rompe**: ombra, aloni, anello, barre, segni, scritta del livello; la tinta di chi è a terra e la luce degli effetti restano. (Task 6)
6. **Lo scatto e il Focus riaperto** cambiano righe che il forno tiene d'occhio: il contorno deve uscire identico. (Task 3, 4)

## File

- Create: `shaders/figure_silhouette.gdshader`, `scripts/systems/figure_silhouette.gd`, `scenes/tests/test_figure_silhouette.tscn`, `scripts/ui/figure_silhouette_test.gd`, `scripts/ui/canyon_checks_view.gd`, `scripts/ui/canyon_checks_silhouette.gd`, `docs/superpowers/plans/2026-12-24-canyon-k3b-scelte-di-claude.md` (all'ultimo compito).
- Modify (forno): `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`, `tools/map_view.py`, `tools/map_view_checks.py`; sfornati: `art/maps/canyon/eye_floor.png` (nuovo), `data/maps/canyon_shape.tres`, `art/maps/canyon/bake_manifest.json`.
- Modify (mappa): `scripts/resources/map_shape.gd`, `scripts/ui/map_obstacles_test.gd`.
- Modify (gioco): `scripts/systems/camera_rig.gd`, `scripts/resources/free_camera_config.gd`, `data/config/free_camera.tres`, `scripts/systems/squad.gd`, `scripts/systems/tamer.gd`.
- Modify (prove): `scripts/ui/canyon_game_test.gd`, `scripts/ui/free_camera_test.gd`, `scripts/ui/burst_exit_test.gd`, `scenes/tests/test_canyon_game.tscn`.
- Modify (documenti): `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`.

## Ordine

Task 1 per primo. Poi due filoni che non si toccano: **telecamera** (Task 2, 3, 4, in fila: stesso file) e **sagome** (Task 5, poi 6). Il Task 6 tocca `test_canyon_game.tscn` come il 2: si fa dopo il 2. Task 7 per ultimo.

---

### Task 1: Il pavimento dell'occhio nella forma della mappa

**Files:**
- Modify: `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`, `scripts/resources/map_shape.gd`, `scripts/ui/map_obstacles_test.gd`; sfornati.

**Da sapere.** Il tetto (`roof_at`, `map_shape.gd:112`) ha fianchi quasi verticali: fino a 2,39 in mezza unità. Un `max` secco con quello farebbe saltare la telecamera mentre gira. La vetrina (`scripts/ui/map_view_camera.gd:109-126`) usa una falda che scende di 2,0 per unità. Le tabelle della forma si scrivono in `map_bake.py:522-568` e si leggono con `_decode_table` / `_read_table`.

**Interfaces:**
- Produces (ricetta): `EYE_FLOOR_FALL = 2.0` in `tools/map_canyon.py`; `eye_floor(top, cell, fall)` in `tools/map_core.py`: per ogni punto della griglia, il massimo su tutti i punti q di `top[q] - fall * distanza(q, p)`.
- Produces (forma): `@export var eye_floor_image: Texture2D`, `eye_floor_min: float`, `eye_floor_max: float`; `func has_eye_floor() -> bool`; `func eye_floor_at(p: Vector2) -> float` (fuori mappa vale il bordo più vicino, come `roof_at`).

- [ ] **Step 1: Controlli nuovi, rossi.** Nel forno (`--check`, il 24º controllo, "pavimento dell'occhio"): in ogni punto della griglia `eye_floor >= roof`; fra due punti vicini la differenza non supera `fall * passo` più l'arrotondamento dell'immagine; lontano più di `altezza / fall` da ogni roccia vale il terreno. In `map_obstacles_test.gd`: `eye_floor_at` sui punti sonda coincide con la tabella; `has_eye_floor()` falso su una forma fatta a mano senza immagine, e lì `eye_floor_at` non dà errori.
- [ ] **Step 2: Il conto nel forno e la tabella scritta nella forma**, con la sua impronta nel manifesto.
- [ ] **Step 3: Sforna e confronta.** `python3 tools/map_bake.py canyon`, import, `--check`. Le impronte dei file di prima sono identiche (tranne `canyon_shape.tres`): incolla il confronto nel rapporto.
- [ ] **Step 4: Verde.** `--check` (24), `test_map_obstacles`, `test_terrain_shape`, `tools/map_check.sh`.
- [ ] **Step 5: Commit** ("Canyon, K3b: il pavimento dell'occhio nella forma della mappa").

### Task 2: La telecamera resta sopra il tetto e continua a guardare il soggetto

**Files:**
- Modify: `scripts/systems/camera_rig.gd`, `scripts/resources/free_camera_config.gd`, `data/config/free_camera.tres`, `tools/map_view.py`, `tools/map_view_checks.py`, `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_view.gd`

**Da sapere.** L'unico limite d'altezza è `camera_rig.gd:653-654` (terreno più `ground_margin` 1,5): istantaneo, e non corregge la rotazione. `_apply` ha quattro chiamanti e nessun delta: la salita dolce va in `_process`, in `_apply` può stare solo il minimo. Dentro il campo solo la vista da vicino della raffica (occhio a 3,50 e 2,38 dal terreno) scende sotto tetto più margine. I segnali portano `_tilt`, non l'angolo vero dell'occhio. La brughiera passa da `_apply` come tutti (`on_pull_changed`, `on_shared_changed`, `on_shaken`). `RIG_FORMULAS` blocca 23 righe ma non la 653-654. `canyon_checks_aim.gd` mira passando dalla telecamera e ne tocca le variabili private.

**Interfaces:**
- Consumes: `MapShape.has_eye_floor()`, `eye_floor_at(p)`; `MapShape.nearest_inside(p)`.
- Produces: `@export var map_shape: MapShape` su `CameraRig` (vuoto = come oggi); `roof_follow: float` in `free_camera.tres` (quanto in fretta la salita segue, come `height_follow`); `func eye_tilt() -> float` (l'inclinazione vera, uguale a `_tilt` quando non si alza).
- Regola: occhio.y ≥ `eye_floor_at(occhio.xz) + ground_margin` sempre (il minimo, in `_apply`); la salita mostrata lo segue con dolcezza ma non sta mai sotto il minimo; rotazione e `tilt_changed` usano l'angolo dall'occhio al punto guardato. Il punto guardato in raffica e mira è `nearest_inside` del punto di oggi.

- [ ] **Step 1: Controlli nuovi, rossi** (`CanyonChecksView`). Nella vista da vicino, col soggetto fatto girare attorno alla parete e a ogni masso e la telecamera girata in otto versi: a ogni fotogramma occhio − `roof_at` ≥ `ground_margin`; il soggetto sta sullo schermo entro pochi pixel da dove starebbe senza salita; l'occhio non cambia quota più di un limite dichiarato per fotogramma. Gli sprite dei mostri, le barre, i segni e gli oggetti della mappa hanno la stessa inclinazione della telecamera, e con la telecamera alzata il punto mirato nel Focus sta sotto il cursore entro 2 pixel (come in `test_free_camera`). In campo aperto e sopra l'acqua la telecamera è quella di oggi, numero per numero. Con una forma fatta a mano con una parete alta 8: valgono le stesse tre cose. Il punto guardato in raffica e mira non è mai oltre la linea su cui ci si ferma.
- [ ] **Step 2: La regola in `camera_rig.gd`**, e `map_shape` dato a `CameraRig` in `test_canyon_game.tscn`. Cerca chi rifà i conti della vista con un'inclinazione sua (`_tilt`, `_look_tilt` o `config.tilt` letti invece del segnale) e correggi chi, con la telecamera alzata, sbaglierebbe; `ground_view_changed` resta la vista classica su un piano, come oggi.
- [ ] **Step 3: Il forno lo sa.** Le righe nuove in `RIG_FORMULAS`; i testi che dicono "il gioco imparerà" corretti; `--check` verde e contorno identico.
- [ ] **Step 4: Verde.** `test_canyon_checks`, `test_free_camera`, `test_camera_turn`, `test_terrain`, `test_terrain_focus`, `test_burst_camera` e `test_burst_exit` a gruppi, i gruppi `ride`, `giant`, `lair` della brughiera: gli stessi risultati di prima.
- [ ] **Step 5: Guarda.** Foto della raffica da vicino accanto alla parete e a un masso, prima e dopo, in due versi: nel rapporto cosa si vede.
- [ ] **Step 6: Commit** ("Canyon, K3b: la telecamera resta sopra le rocce e guarda lo stesso punto").

### Task 3: Niente più scatto verso il basso col mouse

**Files:**
- Modify: `scripts/systems/camera_rig.gd`, `tools/map_view.py`, `scripts/ui/free_camera_test.gd`

**Da sapere.** `on_looked` (`camera_rig.gd:193-207`) somma tutto il movimento del mouse a `_tilt` (riga 203) e limita solo `_look_tilt`: tornando da un'altra vista `_tilt` può scendere a 33° dopo la raffica, 23° dopo il Focus, 31° dopo la mira. La riga 203 è in `RIG_FORMULAS`, e la vista "scatto dopo la raffica" (`map_view.py:156-169`) dà forma al contorno.

**Interfaces:**
- Regola: dopo il movimento del mouse `_tilt` non sta sotto il minore fra il valore che aveva e `_look_tilt`. Da fermi nella vista classica niente cambia.

- [ ] **Step 1: Controlli nuovi, rossi** in `free_camera_test.gd`: tornando da raffica, Focus e mira, un colpo di mouse verso l'alto non porta `_tilt` sotto quel limite in nessun fotogramma; nella vista classica ferma il mouse risponde come oggi, senza ritardo.
- [ ] **Step 2: La regola.**
- [ ] **Step 3: Il forno.** `RIG_FORMULAS` aggiornato; la vista dello scatto esce dai controlli ma **resta fra quelle che danno forma al contorno**, con un commento. `--check` verde, sfornata di prova con impronte identiche.
- [ ] **Step 4: Verde e commit** ("Telecamera: il mouse non la fa più scendere sotto la vista a cui torna").

### Task 4: Il Focus riaperto subito dopo una raffica

**Files:**
- Modify: `scripts/systems/camera_rig.gd`, `tools/map_view.py` (se tocca righe elencate), `scripts/ui/burst_exit_test.gd`

**Da sapere.** `on_spotlight_changed` (`camera_rig.gd:217-222`) non cambia vista mentre è in raffica, e quando la raffica finisce `_process` (righe 147-153) passa sempre alla classica: se intanto il Focus è stato riaperto, la telecamera resta sull'ultimo colpo. È segnato aperto nel diario del ramo principale.

**Interfaces:**
- Regola: finita la raffica la telecamera va alla vista del Focus se un mostro è in risalto, altrimenti alla classica.

- [ ] **Step 1: Controllo nuovo, rosso** (`--only=reopen` in `burst_exit_test.gd`): Focus riaperto a 0,1, 0,3 e 0,5 secondi dalla fine della raffica → la telecamera arriva sul mostro scelto; senza riaprire torna classica come oggi; i gruppi di prima invariati.
- [ ] **Step 2: La regola.**
- [ ] **Step 3: Verde e commit** ("Telecamera: il Focus riaperto subito dopo la raffica inquadra il mostro scelto").

### Task 5: La sagoma, provata sul canyon vero

**Files:**
- Create: `shaders/figure_silhouette.gdshader`, `scripts/systems/figure_silhouette.gd`, `scenes/tests/test_figure_silhouette.tscn`, `scripts/ui/figure_silhouette_test.gd`

**Da sapere.** Nella vetrina la sagoma è la stessa figura ridisegnata come `material_overlay` con `depth_test_inverted`, avvicinata di `margin`, e uno stencil che ogni figura lascia dove si vede (`shaders/map_silhouette.gdshader`, `scripts/ui/map_view_figures.gd:178-263`). Nel gioco nemici, evocati, particelle e oggetti scrivono la profondità ma nessun segno: un `depth_test_inverted` da solo farebbe comparire la sagoma dietro ogni nemico. I mostri sono `Sprite3D` col materiale interno del motore; il domatore è una capsula illuminata. Colori, alfa e margine sono in `MapLook` (`silhouette_ally`, `silhouette_alpha`, `silhouette_margin`). Il tetto è scritto come le altezze: lo shader lo decodifica come fa `shaders/terrain.gdshaderinc`.

**Interfaces:**
- Produces: `class_name FigureSilhouette`; `static func make(shape: MapShape, look: MapLook) -> ShaderMaterial` (null se la forma non ha il tetto o manca l'aspetto); `static func dress(body: GeometryInstance3D, material: ShaderMaterial, texture: Texture2D) -> void` (texture nulla = figura piena, la capsula); `static func teach_view(material: ShaderMaterial, shown: bool) -> void` (per le prove: spenta).
- Lo shader: stessa forma e stesso taglio della figura; passa dove qualcosa di già disegnato è più vicino di `margin`; **e** dove, camminando dal punto della figura verso l'occhio, il tetto della mappa supera la linea; lo stencil solo fra sagome (due non si sommano).

- [ ] **Step 1: La prova, rossa.** Scena con la mappa del canyon, la telecamera del gioco ferma, e figure fatte come nel gioco (uno `Sprite3D` senza materiale suo, una capsula, un nemico disegnato con lo shader dell'orda): cinque casi, ognuno giudicato confrontando due foto con la sagoma accesa e spenta. (a) Mostro dietro la parete: nel pezzo coperto compare il colore della sagoma. (b) Mostro in campo aperto: nessun pixel cambia. (c) Nemico davanti al mostro, nessuna roccia: nessun pixel cambia. (d) Mostro mezzo coperto da un masso: cambia solo il pezzo coperto, e fuori dal contorno della pietra non più di una striscia dichiarata. (e) Due mostri coperti uno sull'altro: dove si sovrappongono il colore è quello di una sagoma sola. Più: capsula dietro la parete; piedi in un pendio senza roccia, niente sagoma.
- [ ] **Step 2: Shader e classe.**
- [ ] **Step 3: Guarda le foto dei cinque casi**, da due viste (classica e da vicino), e scrivi nel rapporto cosa si vede, soprattutto sul bordo della pietra in (d).
- [ ] **Step 4: Se un caso non si riesce a far passare in due tentativi onesti: fermati** (BLOCKED), con le foto e cosa hai provato. Le alternative le decide il coordinatore.
- [ ] **Step 5: Verde e commit** ("Canyon, K3b: la sagoma di una figura coperta dalla mappa").

### Task 6: Le sagome di mostri e domatore nella partita

**Files:**
- Modify: `scripts/systems/squad.gd`, `scripts/systems/tamer.gd`, `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_silhouette.gd`

**Da sapere.** Lo sprite di un mostro si mette in `Squad._apply_sprite` (`squad.gd:4858-4884`), chiamato alla partenza, al cambio di stadio e all'arrivo dal patto (che fa un nodo nuovo). `modulate` porta la luce degli effetti e la tinta di chi è a terra: l'overlay non la tocca. Chi è sottoterra o fuori dal campo ha il nodo spento. Gli aloni di ardore e fame hanno priorità 1. Il corpo del domatore ha l'origine al centro della capsula (`scenes/tamer.tscn`); `on_seat_changed` lo sposta nella brughiera.

**Interfaces:**
- Consumes: `FigureSilhouette.make`, `dress`.
- Produces: `@export var map_look: MapLook` su `Squad` e `Tamer` (vuoto = nessuna sagoma), dato solo in `test_canyon_game.tscn`.

- [ ] **Step 1: Controlli nuovi, rossi** (`CanyonChecksSilhouette`, con le foto come nel Task 5, nella partita vera): un mostro portato dietro la parete e dietro un masso si vede come sagoma nel pezzo coperto; in campo aperto, in mezzo all'orda, nessuna sagoma; il domatore dietro la parete; dopo il cambio di stadio, il cambio dalla riserva e l'arrivo dal patto il mostro nuovo ha la sua sagoma; a terra dietro la roccia la sagoma c'è e la tinta resta; sottoterra niente; ombra, aloni, anello, barra e scritta del livello non diventano sagoma. Senza `map_look`: nessun `material_overlay`.
- [ ] **Step 2: I campi e le chiamate** in `squad.gd` e `tamer.gd`.
- [ ] **Step 3: Verde.** `test_canyon_checks`; e senza differenze `test_class_squads`, `test_reserve_swap`, `test_monster_ko`, `test_evolution`, il gruppo `ride` della brughiera e `test_zones_squad`.
- [ ] **Step 4: Commit** ("Canyon, K3b: domatore e mostri coperti dalla roccia si vedono come sagoma").

### Task 7: Prova generale, documenti, consegna

**Files:**
- Modify: `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`
- Create: `docs/superpowers/plans/2026-12-24-canyon-k3b-scelte-di-claude.md`

- [ ] **Step 1: Tutto insieme.** `test_canyon_checks` due volte, `test_canyon_autoplay` col sorvegliante, `tools/map_check.sh`, forno `--check`, le prove di telecamera, Focus, colpi legati e brughiera a gruppi. Ogni lancio nel rapporto con la sua ultima riga.
- [ ] **Step 2: Misure.** Millisecondi per fotogramma della telecamera prima e dopo (stesso metodo di K3a); e una partita automatica con e senza sagome, per vedere se costano.
- [ ] **Step 3: Foto da guardare**, giocando coi tasti veri: raffica da vicino accanto a parete e masso; un mostro e il domatore dietro la parete nelle tre viste; lo scatto del mouse prima e dopo.
- [ ] **Step 4: Documenti.** `CLAUDE.md` (paragrafi "Mappe" e "La partita nel canyon": cosa c'è ora, i campi nuovi, i 24 controlli del forno, cosa manca ancora), `docs/PIANO_CANYON.md` (K3b fatto, le righe di `camera_rig.gd` citate, le due proposte di K1b chiuse), `docs/DIARIO.md`, e il documento delle scelte con i punti [TUA] e il "Come provarla".
- [ ] **Step 5: Commit** ("Canyon, K3b: prova generale e documenti").

## Non in questo passo

- **K4**: l'orda gira attorno agli ostacoli, nasce nei punti giusti, e ha la sagoma viola (una seconda passata del suo MultiMesh con lo stesso conto del tetto).
- **Il rilievo della mappa grande** (terrazze e altopiani): progetto a parte. Lì vanno decisi quanto può inclinarsi la vista sotto una parete alta, e cosa fare della quota del punto guardato sul bordo di una terrazza.
- La telecamera della vetrina sul pavimento dell'occhio; la roccia che si dirada; il radar con torrente e rocce; le sagome degli evocati.

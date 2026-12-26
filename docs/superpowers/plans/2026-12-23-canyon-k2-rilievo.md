# Canyon, passo K2: il canyon come rilievo del gioco — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una partita intera giocata sul terreno del canyon, in una scena di prova che si apre dal gioco, col contorno vero del canyon al posto del quadrato per domatore, mostri, orda, mira e radar; ancora nessun ostacolo interno.

**Architecture:** `TerrainData` impara a prendere altezze e rettangolo da una `MapShape` (oggi le calcola da un elenco di colline su un quadrato centrato), così i 26 nodi che già leggono il campo `terrain` funzionano sul canyon senza cambiare. Il bordo diventa una domanda alla `MapShape` (linea esatta per pochi, griglia sfornata per i 2000 nemici), data ai sistemi in un campo facoltativo `map_shape`: vuoto = quadrato di oggi. La scena di prova eredita `scenes/main.tscn` e cambia solo dati.

**Tech Stack:** Godot 4.7 (GDScript tipizzato, `gl_compatibility`), forno delle mappe in Python (numpy, Pillow).

**Spec:** `docs/PIANO_CANYON.md` (sezione 5 "Dati", sezione 6 controlli 3 e 8, sezione 7 passo K2 e "Una mappa molto più grande"). Regole del progetto: `CLAUDE.md`.

## Per Davide (cosa ottieni, cosa no)

- **Ottieni:** nella schermata della squadra un comando in più, "Prova la partita nel canyon" (tasto N). Si gioca una partita vera sul terreno del canyon: il domatore si ferma contro le pietre del bordo, i mostri e l'orda restano dentro, la mira non esce dal campo, il radar disegna il contorno vero. La partita normale (Invio) resta sulle colline, identica.
- **Non ancora (arriva con K3 e K4, e in questa prova si vedrà):** torrente, parete bassa e massi **non fermano nessuno**, ci si passa attraverso; la telecamera vicino al bordo può entrare nelle pietre nelle due viste più vicine; le sagome dietro la roccia nel gioco non ci sono ancora.
- **Proposte di Claude dentro questo piano, da approvare con lui:** (1) anche i **mostri** restano dentro il bordo già da K2 (il progetto diceva solo domatore e orda: senza, starebbero in piedi dentro le pietre); (2) il comando nella schermata della squadra (il progetto parlava solo di una scena di prova); (3) per le mappe grandi: nessun numero del canyon nel codice del gioco, griglia dell'orda grande quanto il campo e non quanto la mappa, nessun conto nuovo fatto cella per cella in GDScript.

## Global Constraints

- `scenes/main.tscn` non cambia: `git diff main -- scenes/main.tscn` vuoto alla fine di ogni compito.
- Le prove delle colline restano verdi e **i loro script non si toccano**: `scripts/ui/hills_game_test.gd`, `hills_marks_test.gd`, `hills_effects_test.gd`, `hills_focus_test.gd`. Con `data/terrain/hills.tres` ogni funzione di `TerrainData` dà gli stessi numeri di oggi.
- Campo vuoto = come oggi: senza `shape` in `TerrainData` e senza `map_shape` in un sistema, il comportamento è quello attuale (quadrato di `data/config/arena.tres`, 0 fuori dal quadrato).
- Nessun numero del canyon nel codice del gioco o nelle scene: né 300, 260, 144, 142, (-8, 14), né quote. Tutto viene da `data/maps/canyon_shape.tres` o da file di `data/config/`.
- Nessun ciclo nuovo in GDScript su ogni cella della mappa (né al caricamento né per fotogramma). I conti cella per cella li fa il forno.
- Regola 6 di `CLAUDE.md`: `map_shape` è un dato condiviso come `terrain`, non un sistema a cui fare domande; nessuna funzione di domanda nuova sull'orda.
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano; mai `Engine.time_scale`; nessun billboard.
- Il forno resta ripetibile (due sfornate, file identici) e non scrive se un suo controllo fallisce. Dopo ogni sfornata: `tools/godot.sh --headless --path . --import`.
- Gli shader si compilano solo con uno schermo: ogni compito che tocca uno shader lancia la sua scena con `xvfb-run -a -s "-screen 0 1920x1080x24"` e controlla che nel log non ci sia `SHADER ERROR` né `SCRIPT ERROR`.
- Forma dei comandi di prova: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`; riuscita = ultima riga "tutto come previsto" (o "0 falliti") e codice d'uscita 0.
- Commit in italiano, uno per compito che funziona; due righe in `docs/DIARIO.md` a fine compito.

## Review Focus

1. **Mappa senza bordo, o con la linea su cui ci si ferma spezzata in due.** `MapShape.stop_line()` torna vuota: il gioco deve comportarsi come senza `map_shape` (quadrato di oggi), non fermarsi né lasciar uscire tutti. (Task 1, Task 4)
2. **Punto fuori dal rettangolo della mappa.** `height_at`, lo shader `ground_at` e `is_outside` devono dare la quota del bordo più vicino e "fuori", non 0 e "dentro". (Task 1, Task 2)
3. **Nemico che nasce oltre il bordo** quando il domatore è contro la linea (l'anello di nascita è più largo della distanza dal bordo): deve nascere dentro. (Task 4)
4. **Telecamera girata.** La mira fermata al bordo e il contorno sul radar valgono in ogni verso della camera, non solo guardando a nord. (Task 5)
5. **Terreno sotto lo zero.** Più di metà del campo del canyon è sotto quota 0, partenza compresa: mira, ombre, nemici e numeri dei danni devono stare sul terreno anche lì. (Task 2, Task 3)

## File

- Create: `data/terrain/canyon.tres`, `scenes/tests/test_canyon_game.tscn`, `scenes/tests/test_canyon_checks.tscn`, `scenes/tests/test_terrain_shape.tscn`, `scripts/ui/canyon_game_test.gd`, `scripts/ui/terrain_shape_test.gd`, `art/maps/canyon/walk.png` (dal forno).
- Modify (forno): `tools/map_core.py`, `tools/map_bake.py`, `tools/map_canyon.py`.
- Modify (mappa): `scripts/resources/map_shape.gd`, `scripts/ui/map_checks_rocks.gd`, `scripts/ui/map_view_test.gd`, `scripts/ui/map_view_figures.gd` (solo per usare le domande nuove al posto delle copie).
- Modify (gioco): `scripts/resources/terrain_data.gd`, `shaders/terrain.gdshaderinc`, `shaders/enemy_disc.gdshader`, `scripts/systems/arena.gd`, `scripts/systems/tamer.gd`, `scripts/systems/squad.gd`, `scripts/systems/horde.gd`, `scripts/systems/spatial_grid.gd`, `scripts/ui/aim_preview.gd`, `scripts/ui/minimap.gd`, `scripts/ui/squad_select.gd`, `scenes/squad_select.tscn`, `project.godot`.
- Modify (documenti): `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`.

---

### Task 1: La griglia di dove si può stare, e le domande del bordo in `MapShape`

**Files:**
- Modify: `tools/map_core.py`, `tools/map_bake.py`, `tools/map_canyon.py`, `scripts/resources/map_shape.gd`, `scripts/ui/map_checks_rocks.gd`, `scripts/ui/map_view_test.gd`, `scripts/ui/map_view_figures.gd`
- Create: `art/maps/canyon/walk.png` (scritto dal forno, nel manifesto)
- Test: `python3 tools/map_bake.py canyon --check`; `tools/map_check.sh`

**Interfaces:**
- Produces, in `MapShape`:
  - `@export var walk_image: Texture2D` — un byte per cella, stessa griglia delle altezze: `0` si può stare, `1` oltre la linea su cui ci si ferma. I valori `2` (roccia) e `3` (acqua) sono riservati a K3: in K2 il forno non li scrive.
  - `func stop_line() -> PackedVector2Array` — la linea su cui ci si ferma, chiusa (primo punto ripetuto in fondo); vuota se non c'è bordo o se rientrando si spezza in più pezzi. È il conto che oggi sta in `MapChecksRocks.stop_line_of`.
  - `func bounds() -> Rect2` — il riquadro che contiene la linea; senza linea, `field`.
  - `func is_outside(p: Vector2) -> bool` — dalla griglia (cella più vicina); `true` anche fuori dal rettangolo della mappa; `false` se non c'è `walk_image`.
  - `func nearest_inside(p: Vector2) -> Vector2` — `p` se è dentro la linea (conto esatto sul poligono), altrimenti il punto più vicino della linea; senza linea, `p`.
  - `func walked(from: Vector2, to: Vector2) -> Vector2` — il passo di chi cammina, esatto: a pezzi di una cella, si ferma sulla linea e ci scivola lungo. È il conto che oggi sta in `MapViewTest._walked`.
  - `func slid(from: Vector2, to: Vector2) -> Vector2` — il passo dei tanti, sulla griglia: `to` se libero, altrimenti `(to.x, from.y)` se libero, altrimenti `(from.x, to.y)` se libero, altrimenti `from`.
  - `func clipped(from: Vector2, to: Vector2) -> Vector2` — `to` se il tratto non esce dalla linea, altrimenti il punto in cui la attraversa (il più vicino a `from`); senza linea, `to`.

- [ ] **Step 1: Controllo nuovo del forno, rosso.** In `tools/map_bake.py` aggiungi il controllo `"griglia"` (i controlli diventano 22): per ogni cella il cui centro dista più di una cella dalla linea, il byte dice dentro/fuori come il poligono; nessuna cella a più di una cella dentro la linea vale `1`; il file ha la stessa griglia delle altezze. Lancia `python3 tools/map_bake.py canyon --check`. Atteso: FALLISCE alla riga "griglia" (il file non esiste).
- [ ] **Step 2: Il forno scrive `walk.png`.** In `tools/map_core.py` una funzione `walk_grid(build) -> np.ndarray` (uint8, forma della griglia delle altezze) che usa `stop_line` e `polygon_depth` già presenti; `tools/map_bake.py` la salva come PNG a 8 bit in scala di grigi, la mette nel manifesto e scrive `walk_image` in `canyon_shape.tres`. Nessun numero nuovo nella ricetta salvo, se serve, il nome del file.
- [ ] **Step 3: Sforna e importa.** `python3 tools/map_bake.py canyon` poi `tools/godot.sh --headless --path . --import`. Atteso: 22 controlli, "tutto come previsto"; una seconda sfornata non cambia nessun file (`git status` uguale).
- [ ] **Step 4: Controllo nuovo della vetrina, rosso.** In `scripts/ui/map_checks_rocks.gd` aggiungi il controllo `"bordo del gioco"` (i controlli della vetrina diventano 50, `EXPECTED_CHECKS` compreso): su tutti i punti del giro e su 200 punti presi a passo fisso lungo la linea spostati di una cella dentro e di una cella fuori, `is_outside` concorda col poligono; `nearest_inside` di un punto fuori sta sulla linea (entro 0,001) e di un punto dentro è il punto stesso; `walked` dalla partenza verso gli otto versi per 200 unità finisce sulla linea e non la passa; `slid` non restituisce mai un punto per cui `is_outside` è vero partendo da un punto dentro; `clipped` di un tratto che esce finisce sulla linea; un punto fuori dal rettangolo della mappa è "fuori"; una `MapShape` senza ostacoli di bordo dà linea vuota e tutte le domande restituiscono l'ingresso. Lancia `tools/map_check.sh`. Atteso: FALLISCE (funzioni non definite).
- [ ] **Step 5: Le domande in `MapShape`.** Scrivi le otto voci dell'elenco "Produces". La griglia si legge coi byte dell'immagine (`Image.get_data()`), senza cicli sulle celle; la linea si calcola una volta e si tiene.
- [ ] **Step 6: Una sola copia.** `MapChecksRocks.stop_line_of` e `nearest_on`, `MapViewTest._walked` e `MapViewFigures._read_room` chiamano le funzioni di `MapShape` invece di rifare il conto (le firme pubbliche dei controlli restano, così gli altri controlli non cambiano).
- [ ] **Step 7: Verde.** `tools/map_check.sh`. Atteso: "Vetrina della mappa: tutto come previsto (50 controlli)." e nessun `SHADER ERROR`/`SCRIPT ERROR`. `xvfb-run -a tools/godot.sh --path . res://scenes/main.tscn --quit-after 60`: nessun errore.
- [ ] **Step 8: Commit** ("Canyon, K2: la griglia di dove si può stare e le domande del bordo").

### Task 2: `TerrainData` prende altezze e rettangolo da una forma

**Files:**
- Modify: `scripts/resources/terrain_data.gd`, `shaders/terrain.gdshaderinc`, `shaders/enemy_disc.gdshader`, `scripts/systems/horde.gd` (solo la scatola di disegno, righe attorno a 812)
- Create: `data/terrain/canyon.tres`, `scripts/ui/terrain_shape_test.gd`, `scenes/tests/test_terrain_shape.tscn`
- Test: `scenes/tests/test_terrain_shape.tscn`; le quattro `test_terrain*.tscn`

**Interfaces:**
- Consumes: `MapShape.heights()`, `grid_size()`, `height_at(p)`, `rect`, `cell`, `height_min`, `height_max`.
- Produces, in `TerrainData`:
  - `@export var shape: MapShape` — se c'è, altezze, rettangolo e passo vengono da lì e `size`, `cell`, `hills` non contano.
  - `func rect() -> Rect2` — il rettangolo coperto (con le colline: il quadrato centrato di lato `size`).
  - `func lowest() -> float` — la quota più bassa (con le colline: 0).
  - `height_at(p)`: con una forma è `shape.height_at(p)` (fuori dal rettangolo vale il bordo più vicino); senza, com'è oggi (0 fuori).
  - `seen(terrain, origin, direction)`: il raggio va da `highest()` a `lowest()`, non più fino a y = 0.
  - `teach(terrain, material)`: imposta `terrain_map`, `terrain_rect` (`vec4`: x, z, larghezza, profondità), `terrain_grid` (`vec2`: punti della tabella lungo x e lungo z), `terrain_clamp` (1 con una forma, 0 con le colline) e `terrain_size` (resta: maggiore di 0 vuol dire "c'è rilievo", ed è il lato più lungo). Senza rilievo `terrain_size` = 0 come oggi.
  - `is_hilly(area)`: con una forma, sempre vero dentro `rect()`.
- `shaders/terrain.gdshaderinc`: `ground_at(vec2 p)` legge `terrain_rect` e `terrain_grid`; fuori dal rettangolo dà 0 se `terrain_clamp` è 0, altrimenti la quota del bordo.
- `data/terrain/canyon.tres`: un `TerrainData` con solo `shape = data/maps/canyon_shape.tres`.

- [ ] **Step 1: La prova, rossa.** `scripts/ui/terrain_shape_test.gd` (scena con solo lo script), che stampa `[ok]`/`[NO]` e in fondo "Rilievo da una forma: tutto come previsto (N controlli)." ed esce con 1 se qualcosa non torna. Controlli: (a) su 500 punti a passo fisso dentro il rettangolo `TerrainData.height(canyon, p)` è uguale a `shape.height_at(p)` entro 0,0001; (b) fra quei punti ce ne sono con quota minore di -1 (altrimenti la prova non vale); (c) un punto 50 unità fuori dal rettangolo dà la quota del bordo, non 0; (d) `seen` da 20 unità sopra un punto di quota negativa, guardando in giù a 45° in quattro versi, torna un punto il cui terreno sta sul raggio entro 0,3; (e) `lowest()` e `highest()` sono `height_min` e `height_max` della forma; (f) `rect()` è `shape.rect`; (g) un materiale passato a `teach` ha `terrain_rect` uguale al rettangolo e `terrain_clamp` 1; (h) con `hills.tres`: `rect()` è il quadrato centrato di lato `size`, `lowest()` 0, un punto fuori dà 0, `terrain_clamp` 0; (i) con `null`: `height` 0 e `terrain_size` 0. Lancia la scena. Atteso: FALLISCE.
- [ ] **Step 2: `TerrainData`.** Scrivi le voci di "Produces". Con una forma la tabella è quella di `shape.heights()` (non una copia fatta in un ciclo) e l'immagine per gli shader si costruisce dai suoi byte.
- [ ] **Step 3: Gli shader.** `terrain.gdshaderinc` come sopra; in `enemy_disc.gdshader` il nemico segue il terreno anche sotto zero (oggi si alza solo se la quota è maggiore di 0: la condizione diventa "c'è rilievo"). Gli altri shader che usano `terrain_size > 0.0` come "c'è rilievo" restano come sono.
- [ ] **Step 4: La scatola dell'orda.** In `horde.gd` la scatola di disegno del MultiMesh copre `terrain.rect()` da `lowest() - 1` a `highest() + 6` quando c'è un rilievo; senza, com'è oggi.
- [ ] **Step 5: Verde.** `test_terrain_shape.tscn`: "tutto come previsto". Poi, con lo schermo, `test_terrain.tscn`, `test_terrain_marks.tscn`, `test_terrain_effects.tscn`, `test_terrain_focus.tscn`, `test_free_camera.tscn`: ognuna "0 falliti", codice 0, nessun `SHADER ERROR`. `git diff -- scripts/ui/hills_*_test.gd` vuoto.
- [ ] **Step 6: Commit** ("Canyon, K2: il rilievo del gioco può venire dalla forma di una mappa").

### Task 3: La partita sul terreno del canyon, in una scena di prova

**Files:**
- Modify: `scripts/systems/arena.gd`, `scripts/systems/tamer.gd`
- Create: `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`, `scenes/tests/test_canyon_checks.tscn`
- Test: `scenes/tests/test_canyon_checks.tscn`

**Interfaces:**
- Consumes: `data/terrain/canyon.tres` (Task 2); `scenes/map.tscn` (`MapTerrain.on_sim_speed_changed(sim_speed: float)`, figlio `Props` con `on_tilt_changed(tilt_degrees: float)` e `on_turn_changed(turn_degrees: float)`).
- Produces:
  - `Arena`: `@export var draws_ground: bool = true` — spento: niente pavimento e niente cielo suo (toglie il suo `WorldEnvironment`: lo porta la mappa); il sole resta, perché illumina domatore e oggetti.
  - `Tamer`: `@export var map_shape: MapShape` — se c'è, in `_ready` il domatore parte da `map_shape.start`, sul terreno.
  - `scenes/tests/test_canyon_game.tscn`: scena **ereditata** da `scenes/main.tscn` (radice `Main`). Cambia solo: `terrain = data/terrain/canyon.tres` su tutti i nodi che hanno quel campo (una sola risorsa condivisa); `Arena.draws_ground = false`; `Tamer.map_shape`; un figlio `Map` = `scenes/map.tscn` con `map = data/maps/canyon.tres`; i collegamenti Tempo → `Map.on_sim_speed_changed`, `CameraRig.tilt_changed` → `Map/Props.on_tilt_changed`, `CameraRig.turn_changed` → `Map/Props.on_turn_changed`.
  - Da sapere: lanciata da sola, questa scena a 10:00 apre il duello come la partita vera (`DuelGate` parte quando la scena è quella corrente) e alla fine torna alla partita normale. Va bene per la prova; si scrive nel diario.
  - `scenes/tests/test_canyon_checks.tscn`: radice con `canyon_game_test.gd` e figlio `Main` = la scena qui sopra (come `test_terrain.tscn` fa con `main.tscn`). Stampa `[ok]`/`[NO]`, in fondo "Canyon nel gioco: tutto come previsto (N controlli).", esce con 1 se qualcosa non torna, e con `EXPECTED_CHECKS` si accorge se un controllo sparisce. Opzioni: `--quit-at-end`, `--shots=<cartella>`.

- [ ] **Step 1: I controlli, rossi.** In `canyon_game_test.gd`: (a) ogni figlio di `Main` che ha il campo `terrain` ha lo stesso oggetto del domatore, sono più di 20, e quell'oggetto ha una `shape`; (b) nella scena c'è una sola `WorldEnvironment`; (c) il domatore parte a `shape.start` e la sua y è il terreno lì (entro 0,01), che è sotto zero; (d) dopo aver scelto una squadra e fatto passare 5 secondi di partita, ogni mostro in campo ha la y del terreno sotto di sé (entro 0,05) e i nemici vivi sono più di zero; (e) il pavimento a griglia non c'è (`Arena` non ha figli `MeshInstance3D` con `PlaneMesh`) e il terreno della mappa c'è (`Map.triangle_count()` maggiore di 0); (f) l'acqua va col tempo del gioco: in Focus `Map.water_time()` avanza a un decimo; (g) girando la camera di 90° gli oggetti della mappa girano con lei (un oggetto di `Map/Props` cambia orientamento); (h) `git`-indipendente: la scena caricata `res://scenes/main.tscn` non contiene nodi di nome `Map`. Lancia. Atteso: FALLISCE (scena mancante).
- [ ] **Step 2: `Arena.draws_ground` e `Tamer.map_shape`.** Come in "Produces". Con i valori di default niente cambia.
- [ ] **Step 3: La scena ereditata.** Scrivila a mano come file `.tscn` (radice `[node name="Main" instance=ExtResource(...)]`, un blocco `[node name="X" parent="."]` per nodo cambiato): il modello è `git show a941bf6:scenes/tests/test_hills_game.tscn`.
- [ ] **Step 4: Verde.** `test_canyon_checks.tscn` con lo schermo: "tutto come previsto", nessun `SHADER ERROR`/`SCRIPT ERROR`. `test_terrain.tscn` ancora verde. `git diff main -- scenes/main.tscn` vuoto.
- [ ] **Step 5: Guarda.** `--shots=<cartella>` salva la partenza e quattro punti del campo (uno nel letto del torrente, uno contro il bordo), dalla vista classica e in Focus. Aprile: terreno del canyon, figure coi piedi per terra anche sotto zero, ombre sul terreno, nessun pavimento a griglia, cielo dell'atmosfera crepuscolo. Scrivi nel rapporto cosa vedi, difetti compresi.
- [ ] **Step 6: Commit** ("Canyon, K2: la partita sul terreno del canyon, in una scena di prova").

### Task 4: Il bordo vero per domatore, mostri e orda

**Files:**
- Modify: `scripts/systems/tamer.gd` (attorno a 132), `scripts/systems/squad.gd` (attorno a 1013), `scripts/systems/horde.gd` (695, 958-961, 3105, 3221-3222, 4670-4672), `scripts/systems/spatial_grid.gd`, `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Test: `scenes/tests/test_canyon_checks.tscn`; `test_round_zones.tscn`; `test_autoplay.tscn`

**Interfaces:**
- Consumes: `MapShape.stop_line()`, `bounds()`, `is_outside(p)`, `nearest_inside(p)`, `walked(from, to)`, `slid(from, to)` (Task 1).
- Produces:
  - `Tamer.map_shape` (già del Task 3): il passo del domatore è `map_shape.walked(prima, dopo)` al posto del taglio sul quadrato.
  - `Squad`: `@export var map_shape: MapShape` — il posto in cui sta un mostro è `map_shape.nearest_inside(...)` del posto di oggi. (Scatti, balzi e punti d'arrivo delle mosse restano com'erano: sono del passo K3.)
  - `Horde`: `@export var map_shape: MapShape` — chi nasce fuori nasce in `nearest_inside`; a ogni fotogramma chi cammina fa `slid(prima, dopo)`; il ritorno indietro dopo una spinta usa `nearest_inside`; gli élite sconfitti restano esclusi come oggi.
  - `SpatialGrid`: si costruisce su un `Rect2` qualunque invece che su un quadrato centrato. L'orda gli dà `map_shape.bounds()` allargato di una cella, oppure il quadrato di oggi.
  - In `test_canyon_game.tscn`: `map_shape` dato a `Squad` e `Horde`.
- In ognuno dei tre: `map_shape` vuoto, o con `stop_line()` vuota = quadrato di `arena.tres` come oggi.

- [ ] **Step 1: I controlli, rossi.** Aggiungi a `canyon_game_test.gd`: (a) il domatore spinto per 40 secondi di gioco in ognuno degli otto versi dello schermo, con la camera girata ogni volta in un altro verso, finisce sulla linea (entro 0,05) e non la passa mai, a nessun fotogramma; spinto di sbieco scivola di almeno 1 unità in almeno metà delle prove; (b) col domatore fermo contro il bordo in quattro punti (nord, est, sud, ovest della linea) per 20 secondi di partita: a ogni fotogramma nessun mostro in campo e nessun nemico vivo sta in un punto per cui `is_outside` è vero (i nemici si leggono da `horde._pos` e `horde._count`, come fanno già le altre prove); i nemici a schermo sono più di zero; (c) nati 300 nemici col domatore a meno di 3 unità dal bordo, tutti dentro; (d) con una `MapShape` senza bordo data a domatore e orda, il domatore si ferma al quadrato di `arena.tres` come nella partita di oggi. Atteso: FALLISCE (i mostri e l'orda escono).
- [ ] **Step 2: Domatore e mostri.** Come in "Produces".
- [ ] **Step 3: La griglia dell'orda su un rettangolo.** `SpatialGrid` e la sua chiamata in `horde.gd`. Prima di toccare l'orda lancia `test_gate.tscn` (o la prova di costo che l'orda ha) e annota il tempo; dopo, rilancia: il tempo dell'orda con 2000 nemici non peggiora di più del 5% sulle colline.
- [ ] **Step 4: L'orda.** Nascita, passo, ritorno. Nessuna ricerca sul poligono per nemico per fotogramma: solo `slid` (griglia).
- [ ] **Step 5: Verde.** `test_canyon_checks.tscn`: "tutto come previsto". `test_terrain.tscn`, `test_round_zones.tscn`, `test_free_camera.tscn`: verdi. `test_autoplay.tscn -- --quit-at-end --seconds=90` (colline): nessun `SCRIPT ERROR` nel log.
- [ ] **Step 6: Commit** ("Canyon, K2: domatore, mostri e orda si fermano al contorno del canyon").

### Task 5: La mira si ferma al bordo, il radar disegna il contorno

**Files:**
- Modify: `scripts/ui/aim_preview.gd` (attorno a 207-219), `scripts/ui/minimap.gd` (190-194, 266-281), `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Test: `scenes/tests/test_canyon_checks.tscn`; `test_minimap.tscn`; `test_terrain_focus.tscn`

**Interfaces:**
- Consumes: `MapShape.nearest_inside(p)`, `clipped(from, to)`, `stop_line()`, `bounds()`.
- Produces:
  - `AimPreview`: `@export var map_shape: MapShape` — in `_target_for`, il punto mirato di una mossa a cerchio passa da `nearest_inside`; la fine di una linea o di un cono passa da `clipped(mostro, fine)`. È l'unica sorgente di `_aim_a`/`_aim_b` e di `technique_confirmed`: così anteprima, colpo e camera della raffica seguono da soli.
  - `Minimap`: `@export var map_shape: MapShape` — al posto dei quattro lati del quadrato disegna la linea su cui ci si ferma, tratteggiata come oggi, per la parte dentro il raggio del radar; `func shown_border() -> PackedVector2Array` per le prove (i punti disegnati, in unità del mondo).
  - In `test_canyon_game.tscn`: `map_shape` dato a `AimPreview` e `Minimap`.

- [ ] **Step 1: I controlli, rossi.** Aggiungi a `canyon_game_test.gd`: (a) col domatore contro il bordo in quattro punti e la camera in otto versi, aperto il Focus e scelta la mossa di gittata più lunga della squadra, col cursore portato 30 unità oltre il bordo: il punto mandato da `technique_confirmed` non è fuori (`is_outside` falso) e dista dal bordo meno di una cella; per una mossa a linea, la fine sta sulla linea; (b) lo stesso cursore 5 unità dentro il campo dà lo stesso punto di oggi (la mira dentro non cambia); (c) il radar, col domatore alla partenza, non disegna bordo (`shown_border()` vuoto: è più lontano del raggio); contro il bordo ne disegna un tratto con più di due punti, tutti a meno del raggio; girando la camera il tratto resta quello (il radar ha il nord in alto). Atteso: FALLISCE.
- [ ] **Step 2: La mira.** Come in "Produces".
- [ ] **Step 3: Il radar.** Come in "Produces"; `_arena_near` usa la distanza dalla linea.
- [ ] **Step 4: Verde.** `test_canyon_checks.tscn`: "tutto come previsto". `test_minimap.tscn`: "Minimappa: tutto come previsto (23 controlli)." `test_terrain_focus.tscn`: verde.
- [ ] **Step 5: Commit** ("Canyon, K2: la mira si ferma al bordo e il radar disegna il contorno vero").

### Task 6: Si apre dal gioco, prova generale, documenti

**Files:**
- Modify: `scripts/ui/squad_select.gd`, `scenes/squad_select.tscn`, `project.godot`, `scripts/ui/squad_screen_test.gd`, `scripts/linked_spike/linked_test.gd`, `scripts/ui/canyon_game_test.gd`, `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`
- Test: `scenes/tests/test_squad_screen.tscn`; partita automatica sul canyon; tutte le prove dei compiti prima

**Interfaces:**
- Consumes: `scenes/tests/test_canyon_game.tscn`; i comandi piccoli della schermata della squadra (`ChoiceMini`, `commands()`, `command_scenes()`, come "Guarda il canyon").
- Produces: `SquadSelect`: `@export_file("*.tscn") var canyon_game_scene: String` e il comando "Prova la partita nel canyon" (tasto N, azione `open_canyon_game`), sulla riga dei comandi dove c'è posto senza coprire titolo, frase o caselle. Nella scena del canyon, **C** torna alla schermata della squadra come nella partita normale (è già il comportamento di `main.tscn`, da cui la scena eredita: va solo controllato).

- [ ] **Step 1: La prova della schermata, rossa.** In `squad_screen_test.gd` il controllo dei comandi vuole le quattro lettere B, G, M, N e la scena di N esistente. Atteso: FALLISCE.
- [ ] **Step 2: Il comando.** Come in "Produces"; in `linked_test.gd` il comando si spegne come gli altri.
- [ ] **Step 3: Verde.** `test_squad_screen.tscn`: "tutto come previsto (22 controlli)".
- [ ] **Step 4: Il giro coi tasti.** Con lo schermo e i tasti finti (come è stato fatto per il tasto M): partita → N → scena del canyon → scelta della squadra → 10 secondi di partita → C → schermata della squadra. Nessun errore; salva un'immagine per passo.
- [ ] **Step 5: Partita automatica sul canyon.** Una scena `scenes/tests/test_canyon_autoplay.tscn` (lo script della partita automatica con figlio `Main` = `test_canyon_game.tscn`, come faceva `test_hills_autoplay.tscn`), 90 secondi: nessun `SCRIPT ERROR`; nel rapporto della partita i nemici eliminati sono più di zero. Il giro del bot attorno a (0, 0) sta dentro il campo del canyon: se non ci stesse, fermati e riferisci invece di cambiare il bot.
- [ ] **Step 6: Tutto insieme.** Forno `--check` (22), una sfornata senza differenze, importazione senza errori, `tools/map_check.sh` (50), `test_terrain_shape`, `test_canyon_checks`, le quattro `test_terrain*`, `test_free_camera`, `test_round_zones`, `test_minimap`, `test_squad_screen`, partita automatica sulle colline 90 secondi, `scenes/main.tscn` per 60 fotogrammi. Riporta ogni riga finale.
- [ ] **Step 7: Documenti.** `CLAUDE.md` (paragrafi "Mappe in 3D" e "Mappe": K2 fatto, come si prova, le domande di `MapShape`, il campo `shape` di `TerrainData` e il campo `map_shape`, i numeri 22 e 50, cosa non c'è ancora); `docs/DIARIO.md` (cosa è stato fatto, cosa si vede di non finito, cosa resta aperto); `docs/PIANO_CANYON.md` (K2 fatto; i numeri di riga della sezione 8 che non corrispondono più). `docs/DESIGN.md` non si tocca.
- [ ] **Step 8: Il testo "come provarla" per Davide**, nel rapporto: avvia il gioco, premi N nella schermata della squadra, cosa vede, cosa provare (camminare contro il bordo in più punti, mirare oltre il bordo, guardare il radar vicino al bordo, girare la telecamera), cosa non è ancora fatto e si vedrà (si passa attraverso torrente, parete e massi; telecamera nelle pietre da vicino; niente sagome), e cosa serve da lui (gli fps con l'orda, se il bordo "si sente" giusto).
- [ ] **Step 9: Commit** ("Canyon, K2: la partita nel canyon si apre dal gioco; prova generale e documenti").

## Non in questo passo

- Ostacoli interni (torrente, parete, massi), scatti e balzi dei mostri, proiettili, creature evocate, oggetti: K3.
- La telecamera sopra le rocce e le sagome nel gioco: K3 e K4.
- L'orda che aggira gli ostacoli: K4.
- Per le mappe grandi, annotato e non fatto qui: la lettura delle altezze cella per cella in `MapShape` (due volte, al caricamento), il terreno a pezzi e la griglia dell'orda azzerata a ogni fotogramma crescono con la superficie; si affrontano quando si costruisce una mappa più grande del canyon.

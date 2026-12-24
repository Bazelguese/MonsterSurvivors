# Canyon, passo K3a: gli ostacoli veri per chi non è l'orda — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nella partita di prova del canyon torrente, parete bassa e massi fermano il domatore, i mostri della squadra, i proiettili e i punti d'arrivo delle mosse; la mira lo mostra già prima del colpo. L'orda no: arriva col passo K4.

**Architecture:** `MapShape` impara a rispondere sugli ostacoli interni con conti esatti sulla loro forma (spezzate con uno spessore, più una "stanza" per chi cammina), cercando solo fra i pezzi vicini grazie a un indice che serve anche le domande del bordo di K2. Le domande nuove hanno nomi nuovi: quelle di K2 non cambiano significato. Ogni sistema che sposta o posa qualcosa riceve la forma nel campo facoltativo `map_shape` (vuoto = come oggi). La regola "cosa succede ai due punti di una mossa" sta in un posto solo (`LaunchForecast.kept`), usata uguale dal lancio vero, dall'anteprima della mira e dalla previsione dei colpi legati.

**Tech Stack:** Godot 4.7 (GDScript tipizzato, `gl_compatibility`), forno delle mappe in Python (numpy, Pillow).

**Spec:** `docs/PIANO_CANYON.md` (sezione 5 "Le regole degli ostacoli", sezione 6 controllo 4, sezione 7 passo K3 e le voci "Trovato in K2" e "Trovato unendo", sezione 8). Regole del progetto: `CLAUDE.md`. Lettura del codice su cui il piano si appoggia (righe al commit f0a0dad): riportata nelle note di ogni compito.

## Per Davide (cosa ottieni, cosa no)

- **Ottieni**, nella partita del canyon (tasto N):
  - il **domatore** si ferma contro torrente, parete bassa e massi e ci scivola lungo; il torrente si passa solo ai due guadi;
  - i **mostri** non stanno mai dentro un ostacolo: ci girano attorno, e se il loro posto resta lontano per un paio di secondi lo raggiungono con un salto, anche oltre il torrente; colibrì e medusa evoluta passano sopra l'acqua ma non sopra le rocce;
  - gli **scatti** che lanci si fermano contro l'ostacolo; **salti, scavi e Riposte** atterrano sul punto libero più vicino; la mira lo fa vedere prima;
  - i **proiettili** si fermano contro parete e massi, e passano sopra l'acqua;
  - **trappole, esche, creature evocate e oggetti** finiscono sempre su un punto dove si può andare a prenderli;
  - una **mira che non può colpire nessuno** (lunga zero, contro il bordo o contro una roccia) non si conferma: suono di rifiuto, il Focus non si spende.
- **Non ancora** (e lo vedrai): i **nemici** attraversano ancora tutto (K4); la telecamera può ancora entrare nelle rocce e non ci sono le sagome (K3b); il radar non disegna torrente e rocce; la partita automatica non sa aggirare gli ostacoli (K5).
- **Decisioni tue del 2026-12-23** (con le domande a scelta): K3 in due parti, K3a ostacoli e K3b telecamera e sagome; la mira a vuoto si rifiuta; vicino a una roccia la telecamera si alza (K3b); i mostri scivolano e poi saltano.
- **Proposte di Claude dentro questo piano, da approvare con lui:**
  1. **Quanto ci si avvicina.** Chi cammina si ferma a 1,0 dalla forma di una roccia e a 0,3 dalla forma dell'acqua (la pietra disegnata sporge fino a mezza unità dalla forma, e un mostro è largo mezza unità). I proiettili invece si fermano sulla forma nuda. Sono numeri di partenza nella ricetta del forno.
  2. **Il salto dei mostri.** Scatta dopo 2 secondi passati a più di 3 unità dal proprio posto. Conseguenza: se stai fermo accanto al torrente, un mostro che ti gira attorno può saltare di qua e di là ogni pochi secondi. Si giudica giocando.
  3. **Chi smette di fluttuare sopra l'acqua** (la medusa che si salva e torna polipo, un mostro che cammina messo al posto di uno che vola, un mostro che vola messo KO) va sulla riva più vicina, così lo puoi raggiungere.
  4. **Cosa passa sopra le rocce.** Linee, coni, cerchi e aree che restano non vengono fermati da roccia e acqua (lo dice il progetto), solo dal bordo. Si fermano: scatti e proiettili.
  5. **I mostri sparano anche a un nemico dietro una roccia**, e il colpo si ferma sulla roccia: oggi scelgono il bersaglio solo per distanza. Cambiarlo (sparare solo a chi si vede) è una regola nuova: non la faccio senza che tu la chieda.
  6. **Le creature evocate camminano**: non passano l'acqua, girano attorno agli ostacoli.
  7. **Un limite fino a K4:** finché i nemici attraversano tutto, un élite può cadere in mezzo al torrente, dove il patto (che vuole il domatore a 1,8) non si raggiunge. Si sistema con K4, quando i nemici non entreranno più nell'acqua.

## Global Constraints

- `scenes/main.tscn` non cambia: `git diff origin/main -- scenes/main.tscn` vuoto alla fine di ogni compito. Campi e collegamenti nuovi si danno solo in `scenes/tests/test_canyon_game.tscn`.
- Campo vuoto = come oggi: senza `map_shape` ogni sistema fa esattamente quello che fa oggi. Una mappa **senza linea di bordo ma con ostacoli interni** fa valere gli ostacoli: nessuna domanda nuova dipende da `stop_line()`.
- **Le domande di K2 non cambiano significato né risultato**: `stop_line`, `bounds`, `is_outside`, `nearest_inside`, `walked`, `slid`, `clipped`, `nearest_on` rispondono solo sul bordo, coi numeri di oggi (possono solo diventare più svelte). Gli ostacoli interni stanno nelle domande nuove.
- Non cambiano le firme dei segnali `technique_launched`, `monster_positions_changed`, `base_attack_fired`, `technique_confirmed`, `summon_requested`, `item_drop_requested`, né firme e risultati (senza mappa) delle funzioni `static` che le prove chiamano: `CombatSystem.trap_spots`, `wire_lines`, `leaf_ends`, `leaf_path`, `TechniqueData.strike_points`, `line_pieces`, `barrier_at`, `LaunchForecast.launch_points`, `home_after`.
- L'orda non si tocca (K4): nessun cambio al cammino, alla nascita e alle domande di `horde.gd`. Unica eccezione: la previsione dei colpi legati in `horde_links.gd`, dove richiama la regola dei punti di una mossa.
- Nessun numero del canyon nel codice del gioco o nelle scene (né misure, né "due guadi", "un torrente", "otto ostacoli"). Nessun ciclo nuovo in GDScript su ogni cella della mappa: l'indice si costruisce girando sui pezzi delle spezzate.
- I numeri di gioco stanno nei dati: le "stanze" nella ricetta del forno (e da lì in `canyon_shape.tres`), il salto dei mostri in `data/config/squad.tres`.
- Le prove delle colline restano verdi e i loro script non si toccano (`scripts/ui/hills_*_test.gd`).
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano; mai `Engine.time_scale`; nessun billboard; regola 6 di `CLAUDE.md` (la forma è un dato condiviso; nessuna funzione di domanda nuova sull'orda).
- Il forno resta ripetibile e non scrive se un suo controllo fallisce. Dopo ogni sfornata: `tools/godot.sh --headless --path . --import`, poi `python3 tools/map_bake.py canyon --check`.
- Comandi di prova. Con lo schermo: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. Riuscita = ultima riga "tutto come previsto" (o "0 falliti"), codice d'uscita 0, nessun `SCRIPT ERROR` né `SHADER ERROR` nel log. Eccezioni: `test_minimap` senza `--fixed-fps`; le prove dei colpi legati (`test_links`, `test_link_focus`, `test_link_horde`) con `--headless --fixed-fps 60`; `test_burst_camera` su questa macchina non passa nemmeno sul ramo principale e non conta.
- Ogni compito aggiunge i suoi controlli della partita in un file suo, `scripts/ui/canyon_checks_<nome>.gd`, fatto come `canyon_checks_aim.gd` (`class_name`, `const CHECKS`, `static func run(test: CanyonGameTest)`), sommato in `EXPECTED_CHECKS` e chiamato in `_run` di `canyon_game_test.gd`.
- Commit in italiano, uno per compito che funziona; due righe in `docs/DIARIO.md` a fine compito.

## Review Focus

1. **Mappa con ostacoli e senza bordo, e sistema senza mappa.** Con una `MapShape` che ha solo una roccia gli ostacoli valgono e il quadrato dell'arena resta; con `map_shape` vuoto niente cambia di un numero. (Task 1, 2, 3)
2. **Guadi e bocche del torrente.** Agli spigoli fra il cerchio del guado e la riva, e dove il torrente esce dal bordo, il "punto libero più vicino" deve essere davvero libero e dentro il bordo, e chi cammina non deve incastrarsi. (Task 1, 2)
3. **Chi smette di fluttuare sopra l'acqua**: medusa che torna polipo, cambio dalla riserva, KO di un mostro che vola. Deve finire su un punto libero per lui, raggiungibile dal domatore. (Task 3)
4. **Scatto con un'altra mossa in coda.** Il punto in cui il mostro resta fermo dopo lo scatto è l'origine della mossa dopo: deve essere il punto tagliato, non quello mirato. (Task 4)
5. **Mira e colpo devono dire la stessa cosa**, con la camera girata e per chi fluttua: dove la mira disegna l'arrivo, lì arriva il mostro. (Task 4, 5)
6. **Proiettili che non possono colpire** (in volo verso un bersaglio lontano, o appena rimbalzati): si fermano lo stesso contro la roccia. (Task 6)

## File

- Create: `scenes/tests/test_map_obstacles.tscn`, `scripts/ui/map_obstacles_test.gd`, `scripts/ui/canyon_checks_blocks.gd`, `canyon_checks_squad.gd`, `canyon_checks_moves.gd`, `canyon_checks_shots.gd`, `canyon_checks_things.gd`, `docs/superpowers/plans/2026-12-23-canyon-k3a-scelte-di-claude.md` (scritto all'ultimo compito).
- Modify (forno): `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`; sfornati: `data/maps/canyon_shape.tres`, `art/maps/canyon/bake_manifest.json`.
- Modify (mappa): `scripts/resources/map_shape.gd`, `scripts/ui/map_checks_view.gd`, `scripts/ui/map_view_figures.gd` (solo per usare le domande nuove al posto delle copie).
- Modify (gioco): `scripts/systems/tamer.gd`, `squad.gd`, `launch_forecast.gd`, `horde_links.gd`, `projectiles.gd`, `combat.gd`, `summons.gd`, `pickups.gd`, `scripts/ui/aim_preview.gd`, `scripts/resources/squad_config.gd`, `data/config/squad.tres`.
- Modify (prove): `scripts/ui/canyon_game_test.gd`, `canyon_checks_border.gd`, `scenes/tests/test_canyon_game.tscn`.
- Modify (documenti): `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`.

## Ordine

Task 1 per primo. Poi Task 2, 3, 6 e 7 non si toccano fra loro (file diversi; ognuno ha il suo file di controlli) e si possono fare in copie di lavoro separate. Task 4 dopo il 3 (stesso file, `squad.gd`), Task 5 dopo il 4, Task 8 per ultimo.

---

### Task 1: Le domande sugli ostacoli in `MapShape`, e l'indice dei pezzi

**Files:**
- Modify: `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`, `scripts/resources/map_shape.gd`, `scripts/ui/map_checks_view.gd`, `scripts/ui/map_view_figures.gd`
- Create: `scenes/tests/test_map_obstacles.tscn`, `scripts/ui/map_obstacles_test.gd`
- Test: `python3 tools/map_bake.py canyon --check`; `test_map_obstacles` (senza schermo, pochi secondi); `tools/map_check.sh`

**Da sapere.** Ogni ostacolo è una spezzata con uno spessore (`MapObstacle`: `kind` ROCK / WATER / BORDER, `points`, `radius`, `stops_shots`). "Nell'acqua" = entro lo spessore del torrente **e** a più di `ford_width / 2` da ogni guado: è la regola di `blocked_at` in `tools/map_core.py:315`, da rifare uguale. Roccia e acqua non hanno spazio per il corpo di chi cammina (il bordo sì: la linea su cui ci si ferma lo comprende già). `walk.png` resta com'è, coi soli 0 e 1: la griglia degli ostacoli serve all'orda e arriva con K4.

**Interfaces:**
- Ricetta (`tools/map_canyon.py`): `WALK_ROOM_ROCK = 1.0`, `WALK_ROOM_WATER = 0.3`, `FORD_WALK_WIDTH = 4.0` (il passaggio più stretto che deve restare a un guado dopo aver tolto le stanze).
- Produces, in `MapShape`:
  - `@export var rock_room: float`, `@export var water_room: float` — scritti dal forno.
  - `func is_free(p: Vector2, floats: bool) -> bool` — esatto. Falso se `p` è oltre la linea su cui ci si ferma (quando c'è), entro `radius + rock_room` da una roccia, o, per chi non fluttua, entro `radius + water_room` dall'acqua e fuori da ogni cerchio di guado (il cerchio del guado non si restringe). `NAN` = non libero.
  - `func nearest_free(p: Vector2, floats: bool) -> Vector2` — `p` se è libero; altrimenti un punto libero tale che nessun altro punto libero sia più vicino a `p` di oltre una cella.
  - `func stepped(from: Vector2, to: Vector2, floats: bool) -> Vector2` — il passo di chi cammina o fluttua: a pezzi di una cella, si ferma contro bordo e ostacoli e ci scivola lungo; non attraversa mai un punto non libero. Se `from` non è libero parte da `nearest_free(from)`.
  - `func reached(from: Vector2, to: Vector2, floats: bool) -> Vector2` — il tratto dritto di uno scatto: `to` se tutto il tratto è libero, altrimenti l'ultimo punto libero prima del primo ostacolo o del bordo.
  - `func shot_end(from: Vector2, to: Vector2) -> Vector2` — per i proiettili: il primo punto in cui il tratto entra nella forma nuda (senza stanza) di un ostacolo con `stops_shots`; `to` se non ne incontra.
- L'indice: i pezzi di tutte le spezzate (linea del bordo compresa) messi una volta in una griglia di caselle larghe; ogni domanda, vecchia o nuova, guarda solo le caselle vicine. Costruito alla prima domanda girando sui pezzi, non sulle celle.

- [ ] **Step 1: Prova nuova, rossa.** `map_obstacles_test.gd` (scena senza nodi di gioco, `--quit-at-end`), sulla forma del canyon e su forme fatte a mano nel codice della prova. Controlli:
  - `is_free` uguale alla regola rifatta a forza bruta (distanza da ogni spezzata, stanze, cerchi dei guadi, poligono del bordo) su 20.000 punti presi a passo fisso sul campo, per chi cammina e per chi fluttua; al centro di ogni guado libero per chi cammina; in mezzo all'acqua fuori dai guadi libero solo per chi fluttua; sulla spezzata di ogni roccia non libero per nessuno.
  - `nearest_free`: su 2.000 punti non liberi il risultato è libero e, cercando a forza bruta su un anello fitto, nessun punto libero è più vicino di oltre una cella; un punto libero torna sé stesso. Anche per i punti agli spigoli dei guadi e alle due bocche del torrente (dove l'acqua incontra il bordo).
  - `stepped`: dalla partenza verso gli otto versi per 200 unità, a passi di 0,1, ogni punto è libero e l'arrivo è contro il bordo o contro un ostacolo; di sbieco contro la riva si avanza lungo la riva; da una riva all'altra passando per il centro di ogni guado si arriva; dritto contro l'acqua fuori dai guadi non si attraversa mai.
  - `reached`: un tratto che attraversa la parete si ferma prima, a `rock_room` dalla forma (entro mezza cella); un tratto libero torna `to`; per chi fluttua il tratto sopra l'acqua torna `to`.
  - `shot_end`: attraverso un masso si ferma sulla forma nuda; attraverso l'acqua torna `to`; oltre il bordo si ferma sulla linea.
  - Una forma con una sola roccia e nessun bordo: la roccia vale, `stop_line()` è vuota, `nearest_inside` torna l'ingresso.
  - Le domande di K2 danno gli stessi risultati di una copia di riferimento senza indice tenuta nella prova (`nearest_inside`, `walked`, `clipped` su 5.000 ingressi; scarto massimo 0).
  - Costo: tempo medio di `walked` e di `stepped` per un punto oltre la linea, stampato; con lo stesso contorno infittito 8 volte il tempo per domanda non cresce più di 2 volte (mediana di 5 misure).
  Lancia la prova. Atteso: FALLISCE (funzioni non definite).
- [ ] **Step 2: Il forno.** I tre numeri nella ricetta; `blocked_at` accetta le stanze; controllo nuovo `"stanza"` (i controlli diventano 23): con le stanze il campo resta un pezzo solo per chi cammina e per chi fluttua, e a ogni guado il passaggio più stretto è almeno `FORD_WALK_WIDTH`. `write_shape` scrive `rock_room` e `water_room`. Sforna, importa, `--check`. Atteso: 23 controlli, "tutto come previsto"; una seconda sfornata non cambia nessun file.
- [ ] **Step 3: Le domande e l'indice in `MapShape`.** Scrivi le voci di "Produces"; porta sull'indice `nearest_inside`, `walked`, `clipped` e `nearest_on` senza cambiarne i risultati.
- [ ] **Step 4: Una sola copia.** `MapChecksView._is_blocked` e `MapViewFigures._is_free` / `_read_room` chiamano `MapShape` (le firme dei controlli restano).
- [ ] **Step 5: Verde.** `test_map_obstacles`: "tutto come previsto". `tools/map_check.sh`: 50 controlli. `test_canyon_checks`: 40. `test_terrain_shape`: 26.
- [ ] **Step 6: Commit** ("Canyon, K3a: le domande sugli ostacoli e l'indice dei pezzi").

### Task 2: Il domatore si ferma contro gli ostacoli

**Files:**
- Modify: `scripts/systems/tamer.gd`, `scripts/ui/canyon_checks_border.gd`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_blocks.gd`

**Da sapere.** Il passo sta in `tamer.gd:136-145`; oggi usa `map_shape.walked` solo se la linea non è vuota, altrimenti il quadrato. Dalla partenza, dritti verso nord, nord-est, est e sud-est si incontra il torrente prima del bordo: i controlli di `canyon_checks_border.gd` che spingono il domatore fino alla linea vanno adattati qui.

**Interfaces:**
- Consumes: `MapShape.stepped(from, to, false)`.
- Con `map_shape`: il passo è `stepped`; il quadrato dell'arena vale solo quando la linea del bordo manca. Senza `map_shape`: come oggi.

- [ ] **Step 1: Controlli nuovi, rossi.** `CanyonChecksBlocks` (domatore; gli altri sistemi fermi come in `_pushed_checks`): spinto dritto contro il torrente fuori dai guadi per 10 secondi non lo attraversa e resta libero a ogni fotogramma; spinto di sbieco avanza lungo la riva; attraversa tutti e due i guadi da una riva all'altra; spinto contro la parete e contro ogni masso si ferma a `rock_room` dalla forma e ci scivola attorno; in otto versi della telecamera WASD segue ancora lo sguardo. Una forma con una roccia e senza bordo: si ferma contro la roccia e il quadrato dell'arena vale ancora.
- [ ] **Step 2: Adatta i controlli del bordo.** In `canyon_checks_border.gd` ogni spinta finisce sulla linea **oppure** contro un ostacolo (punto libero, fermo); almeno quattro delle otto arrivano alla linea. I 15 controlli restano 15.
- [ ] **Step 3: Il passo in `tamer.gd`.**
- [ ] **Step 4: Verde.** `test_canyon_checks` (40 + i nuovi), `test_tamer`, `test_free_camera`, `test_terrain`.
- [ ] **Step 5: Commit** ("Canyon, K3a: il domatore si ferma contro torrente, parete e massi").

### Task 3: I mostri girano attorno agli ostacoli, e saltano

**Files:**
- Modify: `scripts/systems/squad.gd`, `scripts/resources/squad_config.gd`, `data/config/squad.tres`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_squad.gd`

**Da sapere.** La posizione che tutti vedono si rifà a ogni fotogramma da `_tamer_pos + _offsets[i]` (`squad.gd:1057-1066`): correggerla dopo non basta, il fotogramma dopo è persa, e gli scostamenti non si toccano. Il "punto libero più vicino" del posto voluto, da solo, non è scivolare: quando il posto passa il centro del torrente salta da una riva all'altra. Serve la posizione mostrata al fotogramma prima. Chi fluttua lo dice `_floats(i)` (`:4908`), per stadio: può cambiare in partita. Scritture che scavalcano la strada principale: KO `:961`, raduno dell'All-Out `:979`, `_enter_field` `:1932` (senza `_inside`), `_arrive` `:2050`; più `_start_behavior` `:4283`. Il modello di un salto che c'è già: SIT_BESIDE (`_sit_leap`, `_leap_lift`, `:2573-2597`).

**Interfaces:**
- Consumes: `MapShape.stepped`, `nearest_free`.
- `SquadConfig`, gruppo "Ostacoli della mappa": `obstacle_leap_wait_seconds = 2.0`, `obstacle_leap_gap = 3.0`, `obstacle_leap_speed`, `obstacle_leap_height` (i valori di salto del lemure, `data/monsters/lemure.tres`, come partenza).
- Produces: `signal monster_floats_changed(floats: PackedByteArray)` — uno per mostro dell'elenco, emesso quando cambia chi è in campo o lo stadio di qualcuno (serve al Task 5).
- Regola: con `map_shape`, la posizione mostrata di un mostro in campo è `stepped(mostrata prima, posto voluto, fluttua)`; se resta a più di `obstacle_leap_gap` dal posto voluto per `obstacle_leap_wait_seconds` di tempo di gioco, salta ad arco su `nearest_free(posto voluto)`. Un mostro messo in un punto (arrivo, cambio dalla riserva, raduno, rialzo, inizio) va su `nearest_free` di quel punto. Se il punto in cui sta non è più libero per lui (ha smesso di fluttuare), salta sul punto libero più vicino. Un mostro che fluttua messo KO va a terra su `nearest_free(dove era, false)`.

- [ ] **Step 1: Controlli nuovi, rossi.** `CanyonChecksSquad`: col domatore portato in sei posti accanto a torrente, parete e massi e i mostri lasciati fare per 8 secondi, a ogni fotogramma ogni mostro in campo e non in volo è su un punto libero per lui; nessuno passa da una riva all'altra senza un salto (lo spostamento in un fotogramma non supera la sua velocità, salvo durante il salto); un mostro il cui posto è tenuto oltre il torrente salta entro `obstacle_leap_wait_seconds` più un secondo e atterra libero; un mostro che fluttua attraversa l'acqua senza saltare e non entra nelle rocce; cambio dalla riserva sopra l'acqua, medusa che torna polipo sopra l'acqua e KO di un mostro che fluttua sopra l'acqua finiscono su un punto libero per chi cammina, e il KO a non più di `tamer_revive_radius` dalla riva; `_arrive` e il raduno dell'All-Out contro una roccia finiscono liberi. Senza `map_shape` (controllo che c'è già, `canyon_checks_border.gd:329`) niente cambia.
- [ ] **Step 2: La regola in `squad.gd`.** Stato nuovo per mostro (posizione mostrata, secondi lontano, salto in corso), dimensionato in `_resize_memory` e azzerato in `_reset_monster` e `_leave_field`. `_inside` tiene la firma a un argomento (gli argomenti nuovi sono facoltativi). Il salto avvisa come un arrivo normale (`monster_positions_changed`): niente segnali nuovi oltre a `monster_floats_changed`.
- [ ] **Step 3: Verde.** `test_canyon_checks`, `test_squad`, `test_movements`, `test_round_zones`, `test_monster_ko`, `test_medusa_self_save`, `test_reserve_swap`, `test_all_out`, `test_class_squads`.
- [ ] **Step 4: Commit** ("Canyon, K3a: i mostri girano attorno agli ostacoli e saltano").

### Task 4: Scatti, salti e punti d'arrivo delle mosse

**Files:**
- Modify: `scripts/systems/launch_forecast.gd`, `scripts/systems/squad.gd`, `scripts/systems/horde_links.gd`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_moves.gd`

**Da sapere.** Tutti leggono `origin`, `a`, `b` del segnale `technique_launched`: la linea del danno di uno scatto (subito, in `combat.gd`), il viaggio del mostro (`_dash_target`), i tempi (`landing_seconds` in Squad, Tempo e telecamera), scie ed effetti. Quindi i punti si tagliano **in un posto solo**, in `_launch` (`squad.gd:3614`) dopo l'allungamento (`:3638-3640`) e dopo `launch_points`, prima di `_start_dash` e del segnale. `_start_dash` (`:3762`) salva il bersaglio grezzo, e con un'altra mossa in coda `_hold_position` diventa l'origine del lancio dopo (`:3617`). Tre scatti non passano da `_launch`: formazione (`:3777`), Maternal Rush (`:1568`, che manda la sua linea di danno prima di partire) e SIT_BESIDE. L'allungamento è scritto tre volte e deve restare uguale: `_launch`, `LaunchForecast.far_end` (mira) e `horde_links.gd:682`, dove c'è anche `home_after`.

**Interfaces:**
- Consumes: `MapShape.reached`, `nearest_free`, `clipped`.
- Produces: `static func kept(move: TechniqueData, at: Vector2, a: Vector2, b: Vector2, shape: MapShape, floats: bool) -> PackedVector2Array` in `LaunchForecast` — i due punti di un lancio tenuti nella mappa; con `shape` vuoto torna `[a, b]`. Regola:
  - scatto (DASH, DASH_AND_BURN): `b = shape.reached(a, b, floats)`;
  - salto, scavo, scatto verso il domatore (LEAP_AND_BURN, BURROW, DASH_TO_TAMER): `a = shape.nearest_free(a, floats)`, e `b` con lui se coincideva;
  - mosse che posano qualcosa nel punto mirato (TRAP, DECOY, e quelle per cui il combattimento manda `summon_requested`, `combat.gd:463`: la condizione va in un metodo solo di `TechniqueData`, usato da tutti e due): `a = shape.nearest_free(a, false)`, e `b` con lui se coincideva;
  - ogni altra linea o cono: `b = shape.clipped(a, b)` (solo il bordo: anche dopo l'allungamento);
  - il resto: invariato.
- Produces: `var floats: bool` in `LaunchForecast`, messo dalla Squadra insieme a `from`.

- [ ] **Step 1: Controlli nuovi, rossi.** `CanyonChecksMoves`, lanciando le mosse vere dalla coda e ascoltando `technique_launched`: uno scatto mirato oltre la parete finisce prima della parete e il mostro si ferma lì (entro `ARRIVE_DISTANCE`), su un punto libero; con una seconda mossa in coda dello stesso mostro, l'origine del secondo lancio è quel punto; uno scatto di chi fluttua passa l'acqua e si ferma contro la roccia; salto e scavo mirati dentro l'acqua e dentro un masso atterrano su un punto libero; Riposte col domatore contro la parete atterra libera; una linea allungata dai colpi legati contro il bordo non lo passa (la cosa aperta di K2); formazione e Maternal Rush verso un nemico messo in mezzo all'acqua lasciano il mostro su un punto libero. `kept` con `shape` vuoto torna i punti dati, per tutte le 90 mosse.
- [ ] **Step 2: `kept`, e il suo uso in `_launch`.** In `_start_dash` il bersaglio passa comunque da `reached` (scatti dritti) o `nearest_free` (salti e scavi), come rete per chi non passa da `_launch`; Maternal Rush taglia il punto prima di mandare la sua linea di danno.
- [ ] **Step 3: La previsione dei colpi legati.** In `horde_links.gd` dopo `launch_points` i punti passano da `kept` (con `forecast.floats`), e `home_after` riceve quelli.
- [ ] **Step 4: Verde.** `test_canyon_checks`; `test_queue`, `test_moves_start_b`, `test_line_furetto`, `test_line_talpa`, `test_passives`; senza schermo `test_links`, `test_link_focus`, `test_link_horde`.
- [ ] **Step 5: Commit** ("Canyon, K3a: scatti che si fermano, salti che atterrano liberi").

### Task 5: La mira lo mostra prima, e rifiuta il colpo a vuoto

**Files:**
- Modify: `scripts/ui/aim_preview.gd`, `scripts/ui/canyon_checks_aim.gd`, `scripts/ui/canyon_game_test.gd`, `scenes/tests/test_canyon_game.tscn`

**Da sapere.** `_target_for` (`aim_preview.gd:248`) tratta uguali tutte le linee; `_drawn_end` (`:237`) allunga senza ritagliare; `_set_area` (`:412`) spegne l'area di una linea lunga zero, ma il clic controlla solo `_aim_ready` (`:179`) e conferma lo stesso. La mira non sa chi fluttua: conosce il mostro, non lo stadio. `aim_refused` esiste ma è della ruota (`technique_wheel.gd:56`) e riguarda coda piena e Focus.

**Interfaces:**
- Consumes: `LaunchForecast.kept`; `Squad.monster_floats_changed`.
- Produces: `func on_monster_floats_changed(floats: PackedByteArray) -> void` (senza collegamento: tutti camminano); `signal aim_blocked(slot: int)` — emesso al clic di conferma su una mira che non può colpire nessuno; la mira resta aperta, niente va in coda.
- Regola: i punti disegnati e quelli confermati sono `kept(...)` dei punti di oggi (dopo `_within_map` e `clipped` di K2, e dopo `_drawn_end` per il disegno). Una mira "a vuoto" è una linea, un cono o uno scatto lunghi al più `NO_LENGTH`. Nel riquadro dei dati compare la riga "Niente da colpire qui".
- In `test_canyon_game.tscn`: `Squad.monster_floats_changed` → `AimPreview.on_monster_floats_changed`; `AimPreview.aim_blocked` → `Sounds.on_swap_refused`.

- [ ] **Step 1: Controlli nuovi, rossi** (in `canyon_checks_aim.gd`, `CHECKS` cresce): in otto versi della camera, per uno scatto mirato oltre un masso il punto confermato è quello che poi parte davvero (`technique_launched`, scarto 0) ed è libero; lo stesso per un salto mirato nell'acqua; per chi fluttua lo scatto disegnato passa l'acqua; una linea non di scatto passa sopra il masso come oggi; mostro contro la parete che mira dentro la parete con uno scatto: il clic non conferma, arriva `aim_blocked`, il Focus non cala, la coda resta vuota, e girando la mira dall'altra parte si conferma; lo stesso sul bordo con una linea (il caso di K2). Il controllo "una linea lunga zero dice nessuno" resta.
- [ ] **Step 2: La regola in `aim_preview.gd`,** e i due collegamenti nella scena del canyon.
- [ ] **Step 3: Verde.** `test_canyon_checks`, `test_terrain_focus`; senza schermo `test_link_focus` (74), `test_links` (93).
- [ ] **Step 4: Commit** ("Canyon, K3a: la mira mostra dove si arriva e rifiuta il colpo a vuoto").

### Task 6: I proiettili si fermano contro le rocce

**Files:**
- Modify: `scripts/systems/projectiles.gd`, `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_shots.gd`

**Da sapere.** Il ciclo è `projectiles.gd:82-133`: passi di `config.radius * 2`, e a ogni passo, solo se `can_hit`, la domanda all'orda. `can_hit` è falso per i colpi che inseguono un bersaglio lontano e subito dopo un rimbalzo: lì oggi non si controlla niente. Chi finisce si toglie con `_release(i)`, che sposta l'ultimo al suo posto. L'altezza di volo non conta nei conti: ogni roccia del canyon è più alta.

**Interfaces:**
- Consumes: `MapShape.shot_end`.
- Produces: `@export var map_shape: MapShape` in `Projectiles` (dato nella scena del canyon).
- Regola: a ogni passo, prima della domanda sui nemici e anche quando `can_hit` è falso, se `shot_end(prima, dopo) != dopo` il proiettile finisce lì, senza rimbalzo.

- [ ] **Step 1: Controlli nuovi, rossi.** `CanyonChecksShots`, chiamando `on_base_attack_fired` con l'orda ferma: un colpo sparato attraverso la parete e attraverso ogni masso finisce sulla forma e non ferisce un nemico messo dietro; attraverso l'acqua arriva e ferisce; un colpo che insegue e uno appena rimbalzato si fermano contro il masso; oltre il bordo si ferma sulla linea; senza `map_shape` il conto dei passi è quello di oggi.
- [ ] **Step 2: La regola in `projectiles.gd`.**
- [ ] **Step 3: Verde.** `test_canyon_checks`, `test_projectiles`, `test_base_attacks`, `test_shots_author`, `test_terrain_effects`.
- [ ] **Step 4: Commit** ("Canyon, K3a: i proiettili si fermano contro parete e massi").

### Task 7: Trappole, esche, creature evocate e oggetti su punti liberi

**Files:**
- Modify: `scripts/systems/combat.gd`, `scripts/systems/summons.gd`, `scripts/systems/pickups.gd`, `scenes/tests/test_canyon_game.tscn`, `scripts/ui/canyon_game_test.gd`
- Create: `scripts/ui/canyon_checks_things.gd`

**Da sapere.** `combat.gd` non conosce la mappa e calcola da sé molti punti: trappole attorno al punto mirato (`trap_spots`, `:1494`), trappole nate da una trappola (`:1597`, `:1629`), quelle del finale di Fairy Ring (`:2456`), le esche (`_start_lures`, `:2482`). Una trappola si toglie e si disegna **per il suo punto** (`trap_removed(center)`): il punto va spostato prima di metterla nell'elenco. Le creature evocate nascono attorno a un centro o dove cade un nemico (`summons.gd:159`, `:210`), camminano dritte (`:281-314`) e poi si spingono a vicenda (`:368-391`). Gli oggetti restano dove cade il nemico (`pickups.gd:71-99`), non c'è calamita, e si raccolgono a 1,2: in mezzo al torrente non si prenderebbero. I fiori nascono a spirale (`:194-226`). Finché l'orda attraversa tutto (K4) i nemici cadono anche dentro gli ostacoli.

**Interfaces:**
- Consumes: `MapShape.nearest_free`, `stepped`.
- Produces: `@export var map_shape: MapShape` in `CombatSystem`, `Summons`, `Pickups` (dati nella scena del canyon).
- Regola: ogni trappola ed esca va su `nearest_free(punto, false)` prima di essere registrata; ogni creatura nasce su `nearest_free(punto, false)`, cammina con `stepped(…, false)` e dopo le spinte a vicenda torna su un punto libero; ogni oggetto e ogni fiore va su `nearest_free(punto, false)`. Aree, barriere, cristalli, fili e colpi che cadono restano dove sono.

- [ ] **Step 1: Controlli nuovi, rossi.** `CanyonChecksThings`: una trappola mirata in mezzo all'acqua e dentro un masso si posa su un punto libero, scatta e si toglie (stesso punto in `trap_placed` e `trap_removed`); le trappole sparse attorno e quelle nate da una trappola sono tutte libere; un'evocazione mirata nell'acqua fa nascere creature libere, che in 10 secondi di inseguimento restano libere a ogni fotogramma e non passano il torrente fuori dai guadi; un oggetto e un fiore chiesti in mezzo al torrente e dentro la parete finiscono su un punto libero a meno di `pickup_radius` da dove il domatore può stare, e si raccolgono; senza `map_shape` i punti sono quelli di oggi.
- [ ] **Step 2: Le tre regole.** Le funzioni `static` di `combat.gd` non cambiano: il punto si sposta dove la cosa viene registrata.
- [ ] **Step 3: Verde.** `test_canyon_checks`, `test_combat`, `test_moves_summons`, `test_evolution`, `test_reactions_systems`, `test_terrain_marks`; senza schermo `test_links` (chiama `trap_spots`).
- [ ] **Step 4: Commit** ("Canyon, K3a: trappole, esche, evocati e oggetti su punti liberi").

### Task 8: Prova generale, documenti, consegna

**Files:**
- Modify: `scripts/ui/canyon_game_test.gd`, `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`
- Create: `docs/superpowers/plans/2026-12-23-canyon-k3a-scelte-di-claude.md`

- [ ] **Step 1: "Nessuno dentro", per una partita.** Nella partita automatica del canyon (`test_canyon_autoplay`, 90 secondi) un sorvegliante conta, a ogni fotogramma, domatore, mostri in campo non in volo, creature evocate, trappole e oggetti su un punto non libero: atteso 0 per tutti. I nemici non si contano (K4). Se la partita automatica resta ferma contro il torrente lo si scrive: impara ad aggirare gli ostacoli al passo K5.
- [ ] **Step 2: Tutto insieme.** Forno `--check` (23) e una sfornata che non cambia nessun file; import; `tools/map_check.sh` (50); `test_map_obstacles`; `test_canyon_checks`; `test_terrain_shape`; le quattro prove delle colline; `test_free_camera`; `test_round_zones`; `test_minimap`; `test_squad_screen`; le prove elencate nei compiti 2-7; partita automatica sulle colline e sul canyon; `git diff origin/main -- scenes/main.tscn` vuoto. Il giro coi tasti finti (N, squadra, partita, C; F7, Esc).
- [ ] **Step 3: Misure da riferire.** Tempo di `Squad._process`, `Tamer._process` e `Projectiles._process` nella scena del canyon prima e dopo K3a (media su 60 secondi di partita automatica, senza schermo), e tempo per domanda di `walked` prima e dopo l'indice.
- [ ] **Step 4: Documenti.** `CLAUDE.md` (fase attuale e paragrafo "La partita nel canyon": le domande nuove, chi ha `map_shape`, la regola unica dei punti di una mossa, come si lanciano le prove); `docs/PIANO_CANYON.md` (K3a fatto, com'è venuto; in sezione 7 corretta la frase sul domatore che interroga il contorno "anche da fermo": lo fa solo quando si muove; l'indice segnato come fatto con l'elenco di chi lo usa); `docs/DIARIO.md`. Non `docs/DESIGN.md`. Il file delle scelte: ogni scelta fatta al posto di Davide, in parole semplici, con cosa costa se è sbagliata; quelle da decidere lui segnate [TUA].
- [ ] **Step 5: "Come provarla"** per Davide, e cosa serve da lui: come si sente girare attorno a torrente e massi; se il salto dei mostri è giusto o fastidioso; se le distanze dalle rocce sono giuste; gli fps.
- [ ] **Step 6: Commit** ("Canyon, K3a: prova generale e documenti").

## Non in questo passo

- **K3b (piano a parte, dopo il giudizio su K3a):** la telecamera del gioco sopra il tetto di terreno e rocce (salita dolce, mai sotto il minimo; `tools/map_view.py` aggiornato a mano); il punto guardato dalla raffica tenuto dentro il bordo; le sagome di domatore e squadra dietro la roccia, dopo aver provato sul canyon vero quale dei due modi regge; la domanda sullo scatto col mouse.
- **K4:** l'orda e gli ostacoli (griglia sfornata coi valori di roccia e acqua in `walk.png`, campo di direzioni, nascita, élite, sagome dei nemici); la previsione dei nemici tirati (`_rehearse_travel`) che non conosce il bordo; il patto con un élite caduto nel torrente.
- **K5:** la partita automatica che aggira gli ostacoli. **K6:** l'ingresso in `scenes/main.tscn`.
- Il radar con torrente e rocce; i mostri che sparano solo a chi vedono: non sono nel progetto, si fanno solo se Davide li chiede.

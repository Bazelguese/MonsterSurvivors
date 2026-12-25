# Canyon, passo K4a: l'orda e gli ostacoli — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nella partita di prova del canyon i nemici si fermano contro torrente, parete bassa, massi e bordo, ci girano attorno per raggiungere il domatore (chi fluttua passa sopra l'acqua), nascono in punti sensati, e gli élite rispettano le stesse regole. Prima, tre pulizie lasciate da K3b.

**Architecture:** il forno scrive nella forma della mappa due cose in più: nella griglia di dove si può stare i segni "roccia" e "acqua" (larghi, cioè mai ottimisti), e una griglia più rada, la "griglia delle strade", che dice dove passa chi cammina e chi fluttua. L'orda tiene la sua unica uscita (il terzo giro di `_update_enemies`): chi col suo passo finirebbe in una cella segnata fa il passo esatto `MapShape.stepped`, tutti gli altri pagano una lettura. Un aiutante nuovo, `HordeField`, cerca a fette, fotogramma dopo fotogramma, la strada dal domatore verso fuori sulla griglia delle strade, dentro una finestra attorno a lui; l'orda lo interroga solo nel ramo "cammina verso il domatore". Niente thread. Con `map_shape` vuoto l'orda fa esattamente i conti di oggi.

**Tech Stack:** Godot 4.7 (GDScript tipizzato, `gl_compatibility`), forno delle mappe in Python (numpy, Pillow).

**Spec:** `docs/PIANO_CANYON.md` (sezione 4c, sezione 5 "Le regole degli ostacoli", sezione 6 controlli 4-7, sezione 7 passo K4). Regole del progetto: `CLAUDE.md`. Lettura del codice su cui il piano si appoggia (righe al commit f414ca0a, da ricontrollare: si spostano): riportata nelle note di ogni compito; la ricerca intera è nel rapporto del primo compito che la usa.

## Per Davide (cosa ottieni, cosa no)

- **Ottieni**, nella partita del canyon (tasto N):
  - i **nemici non attraversano più** torrente, parete e massi: ci arrivano contro, ci scivolano lungo e **fanno il giro**, passando dai due guadi;
  - quelli che **fluttuano** (colibrì, e medusa dal secondo stadio) passano sopra l'acqua ma girano attorno alle rocce;
  - **nascono** fuori schermo solo in punti liberi da cui ti raggiungono senza un giro troppo lungo;
  - gli **élite** uguale: quello di fuoco salta sopra gli ostacoli e atterra su un punto libero, quello di metallo carica e si ferma contro la pietra;
  - un élite battuto sopra l'acqua **finisce sulla riva**, così il patto si raggiunge sempre (deciso da te);
  - tre cose rimaste da K3b: lo **scatto della telecamera** accanto alle rocce corretto, e due pulizie dei controlli che tu non vedi.
- **Non ancora (K4b, col tuo ok dopo aver provato questa):** le sagome viola dei nemici dietro le rocce; i tuoi mostri che scelgono un bersaglio che possono colpire (deciso da te); le creature evocate che aggirano le rocce (deciso da te); il radar con torrente e rocce.
- **Decisioni tue** (2026-12-25, domande a scelta): K4 in **due parti**; l'élite battuto sull'acqua **va sulla riva** (vale anche per un nemico normale che fluttua e va a terra sull'acqua); i mostri scelgono un **bersaglio colpibile** (K4b); gli **evocati imparano ad aggirare, in K4b**. E quelle di prima: chi cammina non passa da torrente, parete, massi e bordo; chi fluttua passa sull'acqua; le aree degli attacchi degli élite non sono fermate dalle rocce.
- **Proposte di Claude dentro questo piano, da approvare con lui:**
  1. **Spinto contro una roccia, un nemico si ferma e basta.** Nessun danno né stordimento in più: sarebbe una regola nuova di gioco.
  2. **Gli élite e gli ostacoli come i tuoi mostri.** Il salto (fuoco) passa sopra e atterra sul punto libero più vicino, con l'arco che sale sopra la pietra invece di attraversarla; la carica (metallo) si ferma contro l'ostacolo. L'area a terra che ti avvisa mostra già l'arrivo vero.
  3. **Da dove nascono.** Come oggi da appena fuori schermo, ma solo da punti liberi da cui il giro per arrivare a te non supera una volta e mezza la linea retta. Stando contro il torrente, da quella parte ne arriveranno meno e dalle altre di più: il numero totale non cambia.
  4. **Chi resta indietro sull'altra riva fa il giro.** Nessuna regola nuova che lo riporti vicino. Misuro quanti restano lontani e quanto cala la pressione, e te lo scrivo coi numeri.
  5. **I nemici saldati in blocco dalla Fusione girano attorno agli ostacoli** come un corpo solo, invece di attraversarli.
  6. **I nemici terrorizzati scappano dritti e si fermano contro acqua e roccia**, di spalle. Lo lascio così e te lo segnalo: farli scappare lungo la riva è un lavoro a parte.
  7. **Gli élite tengono dalle rocce la stessa distanza di tutti.** Qui devo correggere una cosa che ti avevo scritto: il trattino chiaro sull'élite **non sparisce da solo** con K4. I punti peggiori misurati sono già posti in cui un élite può stare; dipende dal suo disegno, largo 2,8. Si decide in K4b, insieme alle sagome viola: più distanza per gli élite, o lo shader.
  8. **Niente calcoli in parallelo.** La strada si cerca un pezzetto per fotogramma, sul filo principale: è più lento a reagire (un terzo di secondo circa) ma non introduce una tecnica che il progetto non usa. Se le misure non tornano, mi fermo e te lo dico.
  9. **Pensato per la mappa grande:** la strada si cerca solo in una finestra attorno a te, grande quanto serve ai nemici che nascono; chi è fuori dalla finestra va dritto e scivola. Nel canyon la finestra copre quasi tutto.
- **Quanto ci vuole:** K3b ha preso circa venti ore di lavoro della macchina, contro le quattro che ti avevo detto. Questo passo è almeno altrettanto grande: conta **un giorno e mezzo, due** di lavoro, coi revisori. Ti aggiorno a ogni compito chiuso.

## Global Constraints

- **Campo vuoto = come oggi, conto per conto.** Senza `map_shape` l'orda non cambia in niente: nessuna scrittura di `_step_from`; il quadrato dell'arena col raggio; `_kept_inside` col suo quadrato; la griglia quadrata; **la stessa sequenza di `randf()` / `randi()` alla nascita**; il cammino dritto del ramo normale identico bit per bit; `_move_elites` e i segnali degli élite; `_rewind`, `_fused_place`, `_begin_defeat`; `LaunchForecast.kept` con forma nulla; `_rehearse_travel`; nessun nodo di disegno in più. Le prove senza mappa (colpi legati, mosse, reazioni, stati, élite, patto, linee, passive, terreno, tutti i gruppi della brughiera) devono stampare gli stessi numeri di prima.
- **Una forma senza griglia delle strade** (sfornata vecchia) vale come oggi: solo il bordo, nessun campo. Una forma senza linea ma con ostacoli: gli ostacoli valgono; una forma senza linea e senza ostacoli resta il quadrato di prima (`canyon_checks_border.gd`, "senza linea... e l'orda anche").
- **La brughiera eredita l'orda** (`ZonesHorde extends HordeLinks extends Horde`): non cambia la firma di nessuna funzione che una delle due ridefinisce (`_ready`, `_random_spawn_offset`, `_m34_spawn`, `_m34_copy`, `_count_kill`, `_update_enemies`, `_apply_damage`, `on_area_damage_requested`, `hit_first_enemy`, `_resolve_reaction`, `_echo_reactions`, `_report_knockdowns`, `_m33a_apply_to`, `_land`, `_inside_area`, `_strike`), né `_kept_inside(p, radius)` che la brughiera chiama. Un elenco nuovo per nemico si azzera alla nascita e si copia in `_remove_dead` passando dai due agganci `_m34_spawn` / `_m34_copy`. Chi ha una meta sua (`_guided`, esca, trappola, risucchio, tempesta di sabbia) **non usa il campo**: cammina dritto verso la sua meta e scivola.
- **La brughiera è la partita vera** (deciso da Davide il 2026-12-24, arrivato dal ramo principale mentre si scriveva questo piano): il gioco si apre su `scenes/moor.tscn`, che eredita `scenes/main.tscn` e usa questa stessa orda senza mappa. Quindi "senza mappa non cambia un numero" non protegge più una prova da buttare ma il gioco che Davide gioca: ogni compito che tocca `horde.gd` rilancia almeno i gruppi `war`, `guard`, `giant` e `events_muster` della brughiera e una partita automatica breve (`test_zones_autoplay`). Uno shader nuovo della partita andrebbe aggiunto a `data/config/shader_warmup.tres`: questo passo non ne aggiunge.
- **Regola 6 di `CLAUDE.md`:** nessuna funzione di domanda nuova sull'orda, e nessun'altra che ne cambi le risposte (`nearest_enemy_position`, `hit_first_enemy`, `strongest_enemy_position` restano come sono: il bersaglio colpibile è K4b). `MapShape` è un dato condiviso: farle domande è lecito.
- **I numeri stanno nei dati.** Distanze dagli ostacoli: già nella ricetta del forno (`WALK_ROOM_ROCK`, `WALK_ROOM_WATER`). Cella della griglia delle strade: nella ricetta. Finestra del campo, celle per fotogramma, tentativi di nascita, giro massimo (1,5): in `data/config/horde.tres` (`HordeConfig`), gruppo "Ostacoli della mappa". Nessun numero del canyon nel codice del gioco. Niente dà per scontata la misura del canyon: la mappa futura è di 480 unità per lato o più, e in verticale.
- **Nessun ciclo nuovo in GDScript su ogni cella della mappa in un fotogramma.** La ricerca della strada è a fette, con un tetto di celle per fotogramma letto dai dati; le fette vanno col **tempo vero** (fotogrammi), non con `sim_speed`: nel Focus la strada si aggiorna alla stessa velocità. Mai `Engine.time_scale`. Nessun thread, nessun `NavigationServer`, nessun `AStarGrid2D`.
- **"Libero" ha una definizione sola.** La verità è la forma esatta con le sue distanze (`is_free`, `stepped`). I segni nella griglia fine sono **larghi**: una cella è segnata se entro mezza diagonale c'è qualcosa di vietato, così nessuno sta mai dentro senza pagare il passo esatto. La griglia delle strade è quella con cui il forno già prova che il campo è in un pezzo solo (`blocked_at` con le distanze, celle da 1): si scrive quella, non un'altra.
- **Costo, misurato prima e dopo** (Task 3 scrive i numeri di partenza; questa macchina, senza schermo, `--fixed-fps 60`, tempo vero attorno a `_update_enemies`). Obiettivi: con 300 nemici nel canyon il giro dell'orda non cresce in media di più di 0,6 ms; con 2000 non più del 25%; la fetta della ricerca non supera 1,5 ms nel fotogramma peggiore. **Se un obiettivo non si raggiunge ci si ferma e si riferisce coi numeri**: non si allarga da soli.
- `scenes/main.tscn` e `docs/DESIGN.md` non cambiano (`git diff origin/main -- scenes/main.tscn docs/DESIGN.md` vuoto alla fine di ogni compito). Campi e collegamenti nuovi solo in `scenes/tests/test_canyon_game.tscn`, **dopo** la riga `terrain` del nodo (`tools/moor_scene.py` trova un nodo solo se `terrain` è la prima riga); dopo ogni modifica a quella scena `python3 tools/moor_scene.py` deve lasciare identica `scenes/moor.tscn`.
- **Il contorno approvato non si muove.** Dopo ogni sfornata le impronte in `art/maps/canyon/bake_manifest.json` dei file che esistevano già devono restare quelle di prima, tranne `walk.png` e `canyon_shape.tres` (Task 3). Chi tocca `camera_rig.gd` (Task 2) aggiorna `RIG_FORMULAS` in `tools/map_view.py` nello stesso commit e lancia `python3 tools/map_bake.py canyon --check`; `contour_views` non si tocca.
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano. Commit in italiano, uno per compito che funziona; due righe di diario a fine compito (nel rapporto: il diario lo scrive l'ultimo compito).
- Comandi di prova. Ogni lancio di Godot: `flock -o <lock> timeout <secondi> <comando>`, uscita in un file. Con lo schermo: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. **Si leggono le ultime righe, non il codice d'uscita**; nessun `SCRIPT ERROR` né `SHADER ERROR` nel log. Prove dei colpi legati, `test_evolution`, linee, `test_burst_camera`, `test_burst_exit`, `test_zones_checks` (a gruppi) e `test_canyon_autoplay`: `--headless --fixed-fps 60`. Ogni lancio di `test_zones_checks` ora conta da sé gli errori di script (controllo "nessun errore di script in tutta la prova"): il difetto a intermittenza di `events_muster` è stato corretto sul ramo principale il 2026-12-25, quindi un errore di script in un gruppo della brughiera è di nuovo un errore vero.
- I controlli nuovi della partita vanno in file loro, `scripts/ui/canyon_checks_<nome>.gd` (`class_name`, `const CHECKS`, `static func run(test: CanyonGameTest)`), sommati in `EXPECTED_CHECKS`, nel loro gruppo `--only=` (Task 1), prima di `CanyonChecksShots`.

## Review Focus

1. **Il domatore appoggiato a una riva sta in una cella "chiusa" della griglia delle strade.** La ricerca deve partire dalle celle libere più vicine, o nessun nemico trova la strada proprio dove serve di più. (Task 5)
2. **Chi è fuori dalla finestra, e il domatore che si sposta di colpo** (nuova partita, tasto C, ritorno dal duello): niente direzioni vecchie, niente nemici fermi; fuori dalla finestra si va dritti e si scivola. (Task 5)
3. **Un'ondata tutta di chi fluttua** (i primi due minuti con Aria dominante) e **un nemico che cambia specie da vivo**: chi fluttua si legge a ogni fotogramma da `_kind_floats[_type[i]]`, mai ricordato dalla nascita. (Task 4, 5)
4. **Chi scavalca l'uscita unica**: élite in volo, nemici lanciati in aria, blocchi della Fusione, Ritorno, atterraggi. Trattati da camminatori tremano fra due punti o pagano decine di passi esatti a fotogramma. (Task 4, 7, 8)
5. **La coda ai guadi.** Trecento nemici dall'altra riva devono passare da un varco largo cinque unità e mezzo senza incastrarsi: la regola della folla sposta "chi è più lontano dal domatore" in linea d'aria, che al guado è la persona sbagliata. (Task 5)
6. **Senza mappa non cambia un numero**, e la brughiera non se ne accorge: un `randf()` in più alla nascita o un giro riordinato rompono prove che nessuno di questo passo lancia per abitudine. (tutti)

## File

- Create: `scripts/systems/horde_field.gd` (`HordeField`), `scripts/systems/leap_arc.gd` (`LeapArc`), `scripts/ui/canyon_checks_horde.gd`, `scripts/ui/canyon_checks_births.gd`, `scripts/ui/canyon_checks_elites.gd`, `scenes/tests/test_canyon_bench.tscn`, `scripts/ui/canyon_bench.gd`, `docs/superpowers/plans/2026-12-25-canyon-k4a-scelte-di-claude.md` (all'ultimo compito).
- Delete: `scripts/ui/camera_before_rocks.gd` (Task 2).
- Modify (forno): `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`; sfornati: `art/maps/canyon/walk.png`, `art/maps/canyon/routes.png` (nuovo), `data/maps/canyon_shape.tres`, `art/maps/canyon/bake_manifest.json`.
- Modify (mappa): `scripts/resources/map_shape.gd`, `scripts/ui/map_obstacles_test.gd`.
- Modify (gioco): `scripts/systems/horde.gd`, `scripts/systems/horde_links.gd` (solo `_rehearse_travel`), `scripts/systems/elite_attacks.gd`, `scripts/systems/squad.gd` (solo perché i balzi passino da `LeapArc`), `scripts/systems/camera_rig.gd`, `scripts/resources/horde_config.gd`, `data/config/horde.tres`.
- Modify (prove): `scripts/ui/canyon_game_test.gd`, `scripts/ui/canyon_checks_silhouette.gd`, `scripts/ui/canyon_checks_view.gd`, `scripts/ui/canyon_checks_border.gd`, `scripts/ui/canyon_watch.gd`, `scenes/tests/test_canyon_game.tscn`, `tools/map_view.py`.
- Modify (documenti): `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`.

## Ordine

I Task 1, 2 e 3 non si toccano e vanno in parallelo, in tre copie di lavoro. Poi in fila, perché sono tutti in `horde.gd`: 4, 5, 6, 7, 8. Il Task 9 per ultimo. La brughiera lavora sugli stessi file in un'altra sessione: prima del Task 4 e prima del Task 9 si unisce il ramo principale.

---

### Task 1: I controlli del canyon a gruppi

Oggi `test_canyon_checks` fa 215 controlli in un giro solo di circa 28 minuti su un limite di 40: non c'è posto per quelli dell'orda.

**Files:** Modify `scripts/ui/canyon_game_test.gd`, `scripts/ui/canyon_checks_silhouette.gd`.

**Interfaces:**
- Produces: `--only=<gruppo>[,<gruppo>]` su `test_canyon_checks.tscn`; i gruppi sono i nomi dei file (`border`, `aim`, `blocks`, `squad`, `things`, `moves`, `leaps`, `view`, `silhouette`, `shots`, più `base` per i 29 di partenza). Senza `--only` gira tutto come oggi. Ultima riga: `Canyon nel gioco: tutto come previsto (N controlli).` con N = somma dei gruppi chiesti. `CanyonGameTest.expected(groups: PackedStringArray) -> int`.
- Produces: in `canyon_checks_silhouette.gd` la ricerca dei posti (`_places`) fatta una volta per chiave (roccia, vista, disegno) e riusata dai controlli dopo.

- [ ] **Step 1:** scrivere il controllo che un gruppo sconosciuto fa fallire la scena con un messaggio che elenca i gruppi, e che `expected([])` è 215.
- [ ] **Step 2:** lanciare e vedere che fallisce (`--only` non esiste).
- [ ] **Step 3:** `--only` nel corridore; ogni gruppo lascia la scena come l'ha trovata (orda, domatore, telecamera, orologi), perché deve poter girare da solo: i proiettili restano ultimi quando ci sono.
- [ ] **Step 4:** la cache dei posti. Le righe stampate dai controlli delle sagome devono essere **identiche** a quelle di un giro di prima (stessi posti, stessi pixel): si confrontano i due log.
- [ ] **Step 5:** giro intero (215, tempo scritto nel rapporto, prima e dopo la cache) e ogni gruppo da solo (somma 215). Expected: `tutto come previsto` in tutti; il gruppo `silhouette` da solo sotto i 15 minuti.
- [ ] **Step 6:** commit ("Canyon: i controlli della partita si lanciano a gruppi").

### Task 2: La telecamera, due cose lasciate da K3b

**Files:** Modify `scripts/systems/camera_rig.gd`, `scripts/ui/canyon_checks_view.gd`, `tools/map_view.py`; Delete `scripts/ui/camera_before_rocks.gd`.

**Interfaces:**
- Consumes: `_fitting_punch()`, `_apply()`, `on_shot_landed` di `camera_rig.gd` (K3b).
- Produces: nessuna interfaccia nuova. Il segno applicato dello scatto diventa uno stato della telecamera, azzerato a ogni colpo.

**Lo scatto accorciato.** Oggi `_fitting_punch()` si ricalcola da zero a ogni fotogramma mentre punto guardato, distanza e salita stanno viaggiando: quando un rilievo lungo l'avvicinamento compare o sparisce, la parte applicata salta da quasi zero a tutto lo scatto o torna indietro (misurato: 114 volte in avanti, al peggio 0,97; 29 indietro, al peggio 1,08, su 3168 colpi accanto alle rocce).

- [ ] **Step 1:** in `canyon_checks_view.gd`, nel controllo dei colpi accanto alle rocce, misurare e pretendere anche il **passo della distanza** occhio-punto guardato per fotogramma (limite: quello dello scatto normale senza mappa, misurato, più un terzo). Lanciare: deve fallire sul codice di oggi con le cifre qui sopra.
- [ ] **Step 2:** la parte applicata è uno stato: si azzera in `on_shot_landed`, avanza in `_process` (non in `_apply`, che ha quattro chiamanti e nessun delta). Dentro uno stesso colpo **non ricresce** (applicata = min(precedente, quella che ci sta)); verso il basso scende a velocità limitata, tanto che la salita che ne segue resti sotto il limite del controllo dell'altezza (0,33). Dove niente la limita vale esattamente `_punch`.
- [ ] **Step 3:** `RIG_FORMULAS` in `tools/map_view.py` nello stesso commit; `python3 tools/map_bake.py canyon --check`. Expected: 25 controlli, `contour_views` identico.
- [ ] **Step 4:** gruppo `view` verde; `test_free_camera` 94; `test_burst_camera` (tre gruppi); `test_burst_exit --only=reopen` 17.

**La copia ferma.** `camera_before_rocks.gd` è la telecamera di prima copiata a mano: ogni modifica voluta fatta altrove (la brughiera ne ha già fatte tre) la lascia indietro senza che nessuno se ne accorga.

- [ ] **Step 5:** il controllo "senza mappa" confronta **due telecamere del gioco**: una senza `map_shape`, l'altra con una forma il cui pavimento dell'occhio non costringe mai (piatta, sotto tutto), con gli stessi ingressi a caso e tutti gli agganci della brughiera (`_happen`: `on_pull_changed`, `on_widened_changed`, `on_opened_changed`, `on_shared_changed`, `on_rush_called`, `on_shaken`), fotogramma per fotogramma, uguaglianza esatta di trasformata, rotazione e segnali. Restano le coppie "forma senza tabella" e "senza `free_config`", sempre `CameraRig` contro `CameraRig`.
- [ ] **Step 6:** provare che morde: con una riga del ramo "sopra le rocce" resa attiva anche senza mappa (in locale, non salvata) il controllo deve diventare rosso; dirlo nel rapporto.
- [ ] **Step 7:** cancellare la copia; le frasi di `CLAUDE.md` che la nominano le corregge il Task 9 (elencarle nel rapporto).
- [ ] **Step 8:** commit ("Telecamera: lo scatto accanto alle rocce non salta più mentre viaggia").

### Task 3: Il forno segna rocce e acqua, e scrive la griglia delle strade

**Files:** Modify `tools/map_canyon.py`, `tools/map_core.py`, `tools/map_bake.py`, `scripts/resources/map_shape.gd`, `scripts/ui/map_obstacles_test.gd`; Create `scenes/tests/test_canyon_bench.tscn`, `scripts/ui/canyon_bench.gd`.

**Interfaces:**
- Produces (griglia fine, `walk.png`): oltre a 0 (libero) e 1 (fuori), **2 = roccia, 3 = acqua**, larghi di mezza diagonale di cella. `MapShape.is_outside` non cambia risposta. Nuove: `MapShape.blocks(p: Vector2, floats: bool) -> bool` (una lettura: vero se la cella è fuori, roccia, o acqua per chi cammina) e `MapShape.has_marks() -> bool`.
- Produces (griglia delle strade, `routes.png`, cella `ROUTE_CELL` della ricetta, 1,0): un byte per cella, bit 0 = chiusa per chi cammina, bit 1 = chiusa per chi fluttua, calcolati con `blocked_at(..., rooms)`, la stessa funzione con cui il forno prova che il campo è un pezzo solo. `MapShape`: `has_routes() -> bool`, `route_size() -> Vector2i`, `route_cell() -> float`, `route_origin() -> Vector2`, `route_index(p: Vector2) -> int` (-1 fuori), `route_point(index: int) -> Vector2`, `routes() -> PackedByteArray`.
- Produces: `scenes/tests/test_canyon_bench.tscn -- --count=N --seconds=S --lean=0|1 --quit-at-end`: la partita del canyon con N nemici (`--lean=1`: il domatore fermo contro il torrente, tutti dall'altra riva), che stampa millisecondi medi e peggiori di `_update_enemies` e, quando ci sarà, della fetta del campo.

- [ ] **Step 1:** in `map_obstacles_test.gd`: su una griglia di punti del canyon, `blocks(p, false)` è vero **ogni volta che** `is_free(p, false)` è falso (mai ottimista), e falso ad almeno 0,75 da ogni ostacolo; lo stesso per chi fluttua, che l'acqua non segna. Le celle chiuse di `routes()` coincidono con `is_free` al centro cella per almeno il 99% e mai una cella aperta ha il centro non libero. Lanciare: fallisce (`blocks` non esiste).
- [ ] **Step 2:** forno: i segni larghi in `walk.png`; il controllo del forno che oggi rifiuta valori sopra 1 accetta 2 e 3 e rifiuta il resto; `routes.png` e i suoi numeri in `canyon_shape.tres`.
- [ ] **Step 3:** controlli del forno: la griglia delle strade scritta è **un pezzo solo** per chi cammina e per chi fluttua (riusa il controllo della "stanza" sull'immagine scritta, non sulla tabella in memoria); ogni guado ha almeno tre celle aperte di larghezza. `--check` stampa il nuovo totale.
- [ ] **Step 4:** `MapShape`: le domande nuove, tabelle decodificate alla prima domanda come le altre; una forma senza immagine risponde `has_marks() == false` / `has_routes() == false` e **non** viene mai letta come "tutto libero".
- [ ] **Step 5:** sfornare davvero. Expected: nel manifesto cambiano solo `walk.png`, `canyon_shape.tres` e c'è `routes.png`; ogni altra impronta identica. `python3 tools/map_bake.py canyon --check` verde; `tools/map_check.sh` 50.
- [ ] **Step 6:** `test_map_obstacles` verde (col costo di `stepped` e di `blocks` in microsecondi stampato e riportato); `test_terrain_shape` 26; gruppi `border` e `base` del canyon verdi (l'orda oggi usa solo `is_outside`: niente deve cambiare).
- [ ] **Step 7:** la scena delle misure e **i numeri di partenza**, sul codice di oggi: 300, 1000 e 2000 nemici, con e senza `--lean`, tre giri ciascuno. Vanno nel rapporto in una tabella: sono il metro dei Task 4-8.
- [ ] **Step 8:** nello stesso rapporto, una prova a parte (script fuori dal gioco o scena di servizio, non salvata nel gioco) di quanto costa in GDScript una ricerca sulla griglia delle strade in una finestra di 97 x 97 celle, a 4 e a 8 vicini: serve al Task 5 per scegliere quante celle per fotogramma.
- [ ] **Step 9:** commit ("Forno: rocce e acqua nella griglia, e la griglia delle strade").

### Task 4: I nemici si fermano

**Files:** Modify `scripts/systems/horde.gd`, `scripts/ui/canyon_watch.gd`, `scripts/ui/canyon_checks_border.gd`, `scripts/ui/canyon_game_test.gd`; Create `scripts/ui/canyon_checks_horde.gd`.

**Interfaces:**
- Consumes: `MapShape.blocks`, `has_marks`, `stepped(from, to, floats)`, `nearest_free(p, floats)`, `is_free` (Task 3, K3a); `_kind_floats` dell'orda.
- Produces: nell'orda `_floats(i: int) -> bool` (da `_kind_floats[_type[i]]`, letto ogni volta) e `_kept_free(p: Vector2, radius: float, floats: bool) -> Vector2` (bordo e ostacoli; `_kept_inside` resta com'è e la chiama con `false` solo dove serve); `_obstacles() -> MapShape` (la forma, se ha i segni). Il sorvegliante guarda anche nemici ed élite.

**Note sul codice.** L'uscita unica è nel terzo giro di `_update_enemies`: oggi `elif border.is_outside(p): p = border.walked(_step_from[i], p)`. Cammino, contraccolpo, risucchi, terrore, nebbia, spinta della folla e contatto col domatore sono già sommati in `p` prima di lì, e `_step_from` è dove il nemico stava a inizio fotogramma. Scrivono `_pos` fuori di lì: `_spawn_many`, `_move_elites`, `on_elite_attack_landed`, `_fused_place`, `_rewind` (Task 6, 7, 8).

- [ ] **Step 1:** `canyon_checks_horde.gd`, primi controlli (rossi oggi): nemici messi a due unità da ogni ostacolo e spinti dentro per dieci secondi, in otto versi, che camminano e che fluttuano: **nessuno è mai in un punto non libero per il suo genere** (giudicato con `is_free`, a ogni fotogramma); chi fluttua attraversa il torrente e chi cammina no; un contraccolpo contro la roccia finisce contro la roccia e lì il nemico non continua a spingere (`_knock` azzerato); una forma senza linea ma con un ostacolo ferma lo stesso.
- [ ] **Step 2:** lanciare il gruppo `horde`: fallisce (attraversano).
- [ ] **Step 3:** l'uscita: `if shape.blocks(p, floats): p = shape.stepped(_step_from[i], p, floats)`. Chi è in volo o lanciato in aria è esente finché dura (`_elite_moves`, `_lift_left > 0`); un élite battuto resta fuori dal giro come oggi.
- [ ] **Step 4:** `_step_from` scritto quando c'è una forma con segni o con linea; `_knock` azzerato quando il passo esatto ha accorciato il contraccolpo.
- [ ] **Step 5:** il sorvegliante `canyon_watch.gd` guarda nemici ed élite (esenti quelli del Step 3), ognuno col suo `floats`, con `is_free` esatto. La partita automatica del canyon deve chiudere con "Nessuno dentro: 0 sbagliati".
- [ ] **Step 6:** i controlli del bordo che cambiano verità (elencati nel rapporto uno per uno con quello che chiedevano e quello che chiedono): "chi va dal domatore lungo il bordo arriva" resta **rosso o sospeso fino al Task 5** (senza campo chi ha l'acqua in mezzo non arriva): si dichiara nel rapporto, non si allarga; "contro il bordo i nemici restano dentro" guarda anche gli ostacoli; "chi torna indietro resta dentro" passa al Task 8.
- [ ] **Step 7:** misure con la scena del Task 3, soprattutto `--lean=1` (tutti contro l'acqua: è il caso che paga più passi esatti). Tabella prima/dopo nel rapporto, contro gli obiettivi.
- [ ] **Step 8:** senza mappa: `test_links`, `test_link_horde`, `test_link_focus`, `test_reactions`, `test_enemy_states`, `test_moves_barriers`, i gruppi `war`, `guard`, `ride`, `giant` della brughiera e `test_autoplay`: stesse ultime righe di prima.
- [ ] **Step 9:** commit ("Canyon, K4a: i nemici si fermano contro torrente, parete e massi").

### Task 5: Il campo di direzioni

**Files:** Create `scripts/systems/horde_field.gd`; Modify `scripts/systems/horde.gd`, `scripts/resources/horde_config.gd`, `data/config/horde.tres`, `scripts/ui/canyon_checks_horde.gd`, `scripts/ui/canyon_checks_border.gd`.

**Interfaces:**
- Consumes: la griglia delle strade (Task 3).
- Produces: `class_name HordeField extends RefCounted` (conti puri, come `link_rules.gd`: non è un nodo, non ascolta segnali, lo possiede l'orda):
  - `func setup(shape: MapShape, reach: float, cells_per_frame: int) -> void`
  - `func advance(goal: Vector2) -> void` — una fetta di ricerca; chiamata una volta per fotogramma vero.
  - `func heading(p: Vector2, floats: bool) -> Vector2` — direzione unitaria verso il domatore lungo la strada; `Vector2.ZERO` se da lì si va dritti (linea libera, fuori dalla finestra, campo non pronto).
  - `func way(p: Vector2, floats: bool) -> float` — lunghezza della strada fino al domatore; `INF` se non si sa.
  - `func is_ready() -> bool`, `func last_slice_usec() -> int`.
- Produces in `HordeConfig`, gruppo "Ostacoli della mappa": `field_reach` (raggio della finestra, unità), `field_cells_per_frame`, più quelli del Task 6.

**Come funziona (deciso qui).** Ricerca dal domatore verso fuori sulla griglia delle strade, a 8 vicini coi costi interi 10 e 14 (code a secchi: niente ordinamenti), dentro un quadrato di lato `2 * field_reach` centrato sul domatore; due campi, chi cammina e chi fluttua, cercati uno dopo l'altro. Si parte dalle **celle aperte più vicine** al domatore, perché appoggiato a una riva lui sta in una cella chiusa. Mentre si espande, ogni cella eredita dal genitore il segno "da qui il domatore si vede dritto": costa una lettura in più e risparmia ogni domanda esatta per nemico. Una ricerca finita sostituisce la precedente tutta insieme (due serie di tabelle, mai una mezza); finché non è pronta vale quella di prima. Se il domatore si sposta di più di `field_reach / 2` da dove è partita la ricerca in corso, quella si butta e si ricomincia, e il campo vecchio non si usa più.

- [ ] **Step 1:** controlli (rossi): nemici fatti nascere dietro ogni ostacolo e sull'altra riva **raggiungono il domatore entro due volte e mezza il tempo della strada più corta** (strada misurata dal controllo con una sua ricerca sulla forma, non dal campo); chi fluttua attraversa l'acqua in linea retta; col domatore appoggiato a ognuna delle due rive il campo è pronto entro un secondo e nessuno resta fermo; col domatore spostato di colpo di 60 unità nessun nemico segue per più di mezzo secondo una direzione che lo allontana; fuori dalla finestra `heading` è zero.
- [ ] **Step 2:** `HordeField`, con una prova sua senza orda dentro `canyon_checks_horde.gd`: su duecento punti a caso, seguendo `heading` a passi di mezza cella si arriva al domatore senza mai entrare in una cella chiusa, e `way` non cresce mai lungo il cammino.
- [ ] **Step 3:** nell'orda: `advance` una volta per fotogramma **vero** (anche nel Focus); nel ramo del cammino normale, e solo quando la meta è il domatore, la direzione è `heading` se non è zero, se no quella dritta di oggi. Velocità, distanza d'arrivo e tutto il resto non cambiano.
- [ ] **Step 4:** la folla: dove il campo c'è, "chi è più indietro" si decide su `way` invece che sulla distanza in linea d'aria (un elenco in più per nemico, scritto nel primo giro; fuori dalla finestra vale la distanza di oggi).
- [ ] **Step 5:** **la coda ai guadi**: 300 nemici che camminano, tutti sull'altra riva, domatore a 12 unità dal guado dalla sua parte. Expected: entro 40 secondi di gioco almeno il 90% ha passato il guado, e in nessun secondo il numero di quelli passati resta fermo mentre ce ne sono ancora in coda. Lo stesso al secondo guado.
- [ ] **Step 6:** "chi va dal domatore lungo il bordo arriva" torna verde com'era scritto (tempo massimo sulla strada, non sulla linea d'aria, dove c'è l'acqua in mezzo).
- [ ] **Step 7:** misure: la fetta (media e peggiore) e il giro dell'orda con 300, 1000, 2000, con e senza `--lean`, contro gli obiettivi. `field_cells_per_frame` scelto da queste misure e scritto in `horde.tres` col motivo nel rapporto. **Se la fetta peggiore supera 1,5 ms o il giro con 2000 cresce più del 25%: fermarsi e riferire.**
- [ ] **Step 8:** senza mappa: le stesse prove del Task 4, Step 8.
- [ ] **Step 9:** commit ("Canyon, K4a: i nemici girano attorno agli ostacoli").

### Task 6: Dove nascono

**Files:** Modify `scripts/systems/horde.gd`, `scripts/resources/horde_config.gd`, `data/config/horde.tres`; Create `scripts/ui/canyon_checks_births.gd`.

**Interfaces:**
- Consumes: `HordeField.way`, `MapShape.is_free`, `nearest_free`.
- Produces in `HordeConfig`: `birth_tries` (quante volte si ritira il punto), `birth_detour` (1,5).

**Note.** Oggi il punto è `_kept_inside(_tamer_pos + _random_spawn_offset(), raggio)`: misurato sul canyon, il 21% cade oltre la linea (e viene riportato sul bordo, anche **dentro lo schermo**), il 5,6% in acqua o roccia, e del resto il 12% ha un giro più lungo di una volta e mezza. La sequenza dei numeri a caso alla nascita è tenuta ferma apposta per le prove ripetibili: **i tiri in più si fanno solo se c'è una mappa coi segni**.

- [ ] **Step 1:** controlli (rossi): su 2000 nascite in venti posti del domatore (partenza, le due rive, dietro la parete, contro il bordo), nessuna in un punto non libero per il suo genere, nessuna dentro il rettangolo dello schermo, e al più il 5% con un giro oltre `birth_detour` (misurato dal controllo, non dal campo); ne nascono sempre tante quante chieste; col domatore fermo contro il torrente arrivano da almeno tre lati.
- [ ] **Step 2:** con una mappa: si ritira il punto fino a `birth_tries` volte finché è libero per il genere, fuori schermo e con `way <= birth_detour * distanza` (per chi fluttua basta libero e fuori schermo quando la linea è libera); finiti i tentativi si tiene il migliore visto, portato sul punto libero più vicino. Senza mappa: il codice di oggi, stessa sequenza.
- [ ] **Step 3:** "chi nasce accanto al bordo nasce dentro" (300 chiesti, 300 nati, 0 oltre la linea) resta vero; l'élite nasce con la stessa regola.
- [ ] **Step 4:** **pressione** (controllo 6 del progetto): nemici a schermo nel tempo, per tre minuti di partita automatica, col domatore fermo alla partenza, contro il bordo e contro il torrente, **nel canyon e sulle colline con lo stesso seme**. Si riportano le sei curve in una tabella; obiettivo: nel canyon almeno il 75% delle colline in ognuno dei tre posti. Sotto: si riferisce a Davide coi numeri (proposta 4), non si cambia regola.
- [ ] **Step 5:** senza mappa: `test_link_focus` (nascite col seme), `test_autoplay`, gruppi della brughiera con le porte (`war`, `guard`): identici.
- [ ] **Step 6:** commit ("Canyon, K4a: i nemici nascono dove possono arrivare").

### Task 7: Gli élite

**Files:** Create `scripts/systems/leap_arc.gd`, `scripts/ui/canyon_checks_elites.gd`; Modify `scripts/systems/horde.gd`, `scripts/systems/elite_attacks.gd`, `scripts/systems/squad.gd`, `scenes/tests/test_canyon_game.tscn`.

**Interfaces:**
- Consumes: `LaunchForecast.kept(move, at, a, b, shape, floats)` (K3a: lo scatto finisce dove si ferma la corsa, il salto sul punto libero più vicino, linee e coni tagliati dal bordo); `MapShape.roof_at`.
- Produces: `class_name LeapArc` (conti puri): `static func plan(shape: MapShape, from: Vector2, to: Vector2, clearance: float, rise: float) -> PackedFloat32Array` e `static func lift(plan: PackedFloat32Array, run: float, total: float, height: float) -> float`: la regola "l'arco sale sopra la cima della roccia e ci resta fin quasi all'arrivo", oggi dentro `Squad._begin_arc` / `_arc_lift`. La Squadra passa di lì **senza cambiare un numero**. I due numeri (`obstacle_leap_clearance`, `obstacle_leap_rise`) restano in `squad.tres`; l'orda ha i suoi due in `HordeConfig` con gli stessi valori.
- Produces: campo `map_shape` su `EliteAttacks`, dato in `test_canyon_game.tscn`.

**Note.** Si muovono due élite soli: fuoco con `fleche` (salto, gittata 10, alto 2,5) e metallo con `battering_ram` (carica, gittata 8). Le rocce sono alte 1,7-2,3: vicino a partenza e arrivo il salto oggi passa **dentro** la pietra. Fluttuano due élite su otto (aria, acqua).

- [ ] **Step 1:** controlli (rossi): per i due élite che si muovono, in dodici posti con un ostacolo fra loro e il domatore: l'area di avviso, il viaggio e il danno finiscono **nello stesso punto**, libero per l'élite; la carica si ferma contro l'ostacolo; il salto, a ogni fotogramma del volo, sta sopra il tetto di almeno il margine; un élite che muore a metà salto non resta su un punto vietato; un élite che fluttua battuto sopra l'acqua, e uno battuto a metà salto, hanno il corpo su un punto libero **per chi cammina** e il patto si stringe arrivando a piedi dalla riva più vicina; un nemico normale che fluttua, steso a terra sopra l'acqua, si rialza dalla riva.
- [ ] **Step 2:** `LeapArc` estratta dalla Squadra. Expected: il gruppo `leaps` del canyon stampa **le stesse righe** di prima (si confrontano i log).
- [ ] **Step 3:** `EliteAttacks._aim` chiede `LaunchForecast.kept` **prima** di emettere l'avviso, col genere dell'élite; senza `map_shape` i punti sono quelli di oggi. Le aree degli attacchi che non spostano l'élite non si tagliano contro le rocce (deciso da Davide).
- [ ] **Step 4:** nell'orda: l'arco del salto passa da `LeapArc`; in volo esente dall'uscita (Task 4), all'arrivo sul punto di `kept`; morto in volo, il corpo va a `nearest_free` per chi cammina.
- [ ] **Step 5:** `_begin_defeat` con una mappa: il corpo (il suo centro steso, `_lying_center`, che è spostato di mezzo disegno) finisce dove il domatore lo raggiunge entro il raggio del patto: `nearest_free(..., false)` e, se serve, più in là dall'acqua. Si vede come uno scivolare nel tempo della caduta, non come un salto di posto. Lo stesso per chi fluttua e va a terra sopra l'acqua.
- [ ] **Step 6:** senza mappa: le scene `test_elite_*`, `test_pact*`, `test_monster_ko`, i gruppi della brughiera con élite (`guard`, `events_colossus`, `events_rare`): identici.
- [ ] **Step 7:** commit ("Canyon, K4a: gli élite e gli ostacoli").

### Task 8: I casi a parte

**Files:** Modify `scripts/systems/horde.gd`, `scripts/systems/horde_links.gd`, `scripts/ui/canyon_checks_horde.gd`, `scripts/ui/canyon_checks_border.gd`.

**Interfaces:** nessuna nuova.

- [ ] **Step 1:** controlli (rossi), uno per caso, tutti con un ostacolo in mezzo e giudicati con `is_free` a ogni fotogramma:
  - **Fusione**: un blocco di dodici nemici oltre la parete raggiunge il domatore girandole attorno; nessun membro è mai in un punto vietato; il giro dell'orda in quei fotogrammi non supera il doppio del normale.
  - **Ritorno** (`_rewind`): chi viene riportato indietro finisce su un punto libero per il suo genere ("chi torna indietro resta dentro", riscritto: il punto libero più vicino a quello di prima).
  - **Previsione di Perno** (`_rehearse_travel` in `horde_links.gd`): i punti previsti sono quelli in cui i nemici finiscono davvero, a meno di mezza unità, con una roccia fra loro e il centro.
  - **Risucchi** (Maelstrom, Luce esca) con il centro dentro la roccia o in acqua: i nemici si fermano contro l'ostacolo e non tremano (spostamento per fotogramma sotto un decimo di unità quando sono fermi).
  - **Barriere** che cacciano fuori un nemico verso una roccia: resta libero.
  - **Terrore**: scappano dritti e si fermano contro acqua e roccia (proposta 6): fermi, non tremanti.
- [ ] **Step 2:** la Fusione: il centro del blocco avanza lungo `heading` come un nemico solo e si ferma col passo esatto; i membri si mettono attorno al centro e chi cadrebbe in un punto vietato viene portato **una volta** sul punto libero più vicino al suo posto, senza rifare il passo esatto dal lontano a ogni fotogramma.
- [ ] **Step 3:** Ritorno, previsione di Perno, e il "non tremare" dei risucchi (chi è fermato dal passo esatto contro un ostacolo mentre è tirato non accumula spinta).
- [ ] **Step 4:** misure di nuovo, tutte le righe della tabella; senza mappa: `test_links`, `test_link_horde`, `test_reactions`, `test_reactions_systems`, `test_moves_*` toccate (Maelstrom, Luce esca, barriere), identici.
- [ ] **Step 5:** commit ("Canyon, K4a: Fusione, Ritorno, risucchi e gli altri casi accanto agli ostacoli").

### Task 9: Prova generale, documenti, consegna

**Files:** Modify `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`; Create `docs/superpowers/plans/2026-12-25-canyon-k4a-scelte-di-claude.md`.

- [ ] **Step 1: Tutto insieme**, dopo aver unito il ramo principale: `test_canyon_checks` intero e gruppo per gruppo; `test_canyon_autoplay` col sorvegliante (nemici compresi) per tre partite da dieci minuti con squadre diverse, una tutta di chi fluttua nei primi minuti; `tools/map_check.sh`; forno `--check` e sfornata vera; `test_map_obstacles`, `test_terrain_shape`, `test_figure_silhouette`; telecamera, Focus, colpi legati, mosse, reazioni, élite, patto, riserva, HUD; la brughiera a gruppi, tutti; `python3 tools/moor_scene.py` senza differenze. Ogni lancio nel rapporto con la sua ultima riga.
- [ ] **Step 2: Costo e pressione**, le tabelle finali: giro dell'orda e fetta del campo con 300, 1000 e 2000 (controllo 7); le curve dei nemici a schermo (controllo 6); quanti nemici restano oltre 40 unità dal domatore dopo cinque minuti (proposta 4).
- [ ] **Step 3: Foto da guardare**, giocando coi tasti veri: la coda a un guado vista da sopra; nemici che girano attorno alla parete; chi fluttua sopra l'acqua; l'élite di fuoco che salta un masso; un élite battuto sull'acqua col corpo a riva e il patto. Ognuna guardata e descritta.
- [ ] **Step 4: Documenti.** `CLAUDE.md`: paragrafi "Mappe" (segni, griglia delle strade, controlli del forno) e "La partita nel canyon" (campo `map_shape` di `EliteAttacks`; l'uscita unica dell'orda; `HordeField`; nascite; `LeapArc`: "un balzo nuovo passa di lì"; i gruppi `--only=`; la copia ferma che non c'è più, con la frase per chi lavora alla brughiera tolta; "non c'è ancora" aggiornato; il trattino sull'élite che K4 non toglie). `docs/PIANO_CANYON.md`: K4 in due parti, K4a fatto, cosa resta a K4b. `docs/DIARIO.md`: una voce in fondo. Il documento delle scelte: ogni scelta fatta al posto di Davide con quanto costa se è sbagliata, i punti [TUA], le misure, e il "Come provarla" con ogni passo visto funzionare.
- [ ] **Step 5: Commit** ("Canyon, K4a: prova generale e documenti").

## Non in questo passo

- **K4b** (piano a parte, dopo il giudizio di Davide su questa parte): le sagome viola dell'orda (un terzo disegno del MultiMesh; i due file di shader che definiscono tutti e due `ground_at` vanno messi d'accordo; F11 le spegne); i mostri della squadra che scelgono un bersaglio colpibile; le creature evocate che aggirano gli ostacoli; il trattino chiaro sull'élite; le tolleranze dello shader delle sagome in `MapLook`; i controlli del giro della telecamera che pretendono una figura davvero davanti alla sagoma; il radar con torrente e rocce.
- **K5**: la partita automatica cammina dritta e non sa aggirare gli ostacoli; adesso che anche l'orda passa dai guadi resta bloccata più spesso contro una riva. Le prove di questo passo la tengono lontana dal torrente dove serve.
- **Mappa grande**: una finestra più grande della mappa non serve qui; su 480 unità la ricerca resta a finestra, e per scegliere il guado giusto da lontano servirà un livello sopra (una rete dei passaggi scritta dal forno). Terrazze e rampe sono ostacoli e varchi come gli altri; un ponte sopra un posto in cui si cammina no.

## Come provarla

1. Aggiorna il ramo, apri il progetto in Godot, **F5**, poi **N** nella schermata della squadra, scegli la squadra e **Invio**.
2. Vai verso il torrente (a destra della partenza, **D** per circa 4 secondi) e fermati sulla riva. Premi **F2** due o tre volte per far arrivare nemici.
3. **Cosa dovresti vedere:** quelli sull'altra riva non entrano in acqua: scendono lungo la riva fino al guado, lo passano in fila e ti arrivano addosso. Quelli che fluttuano (colibrì) vengono dritti sopra l'acqua.
4. Mettiti dietro la parete bassa o un masso: i nemici ci girano attorno dai due lati invece di passarci in mezzo.
5. Aspetta un élite (il primo arriva a 3:00): se è quello di fuoco salta sopra il masso, se è quello di metallo ci si ferma contro; gli altri non si spostano quando attaccano.
6. **Dimmi:** se il giro attorno agli ostacoli sembra naturale o se si incastrano; se ai guadi la coda scorre; se la partita è diventata più facile o più difficile stando vicino al torrente; gli fps con 300 nemici (**F1**).

Il passo per passo vero, con quello che dovresti vedere a ogni punto, lo scrive l'ultimo compito dopo averlo visto funzionare.

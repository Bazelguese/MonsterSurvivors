# Canyon, passo K5: la partita automatica gira attorno agli ostacoli — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** la partita automatica del canyon (`scenes/tests/test_canyon_autoplay.tscn`) arriva alle sue mete passando dai guadi e attorno alle rocce, anche con la telecamera girata, lascia perdere una meta che non raggiunge in tempo, e una partita intera fino al duello finisce senza che il domatore resti fermo contro un ostacolo.

**Architecture:** solo attrezzi di prova, nessun sistema del gioco cambia. Un pezzo nuovo e piccolo, `AutoplayRoute`, sa dire "da qui, per arrivare lì, punta qua": tiene una sua `HordeField` (la ricerca di strada che l'orda usa già, radicata nella meta) e senza mappa risponde la meta stessa. Il camminatore della partita automatica di arena e canyon (`_walk` di `autoplay_test.gd`) gli chiede il punto, gira la direzione secondo la telecamera come fa già quello della brughiera, e dà a ogni meta un tempo massimo contato sulla strada vera. Il sorvegliante del canyon (`canyon_watch.gd`) riceve un limite, dato solo nella scena del canyon, oltre il quale "fermo contro un ostacolo" è un errore.

**Tech Stack:** Godot 4.7 (GDScript tipizzato). Nessuna sfornata, nessuno shader.

**Spec:** `docs/PIANO_CANYON.md`, sezione 7, riga "K5 — La partita automatica nel canyon" ("Aggira gli ostacoli, tiene conto della camera, ha un tempo massimo per meta; prova generale fino al duello"), e sezione 8, "Punti delicati", voce "Partita automatica". Il difetto di oggi è scritto in `docs/DIARIO.md` (K4a: il bot resta contro l'acqua vicino al guado di nord-ovest 6-7 secondi per volta, 43-52 secondi a partita; nelle tre partite fatte unendo K4b, il 2026-12-29: 17, 68 e 342 secondi) e in `CLAUDE.md`, "La partita nel canyon", "Non c'è ancora".

## Per Davide (cosa ottieni, cosa no)

- **Giocando non vedi niente di nuovo.** K5 è un attrezzo mio: la partita che si gioca da sola, con cui provo il canyon a ogni cambio. Oggi cammina dritta, resta contro il torrente per decine di secondi a partita, e se giri la telecamera va dalla parte sbagliata. Finché è così, una "partita intera di prova" nel canyon dice poco.
- **Ottieni** prove generali del canyon che valgono: il domatore automatico passa dai guadi, va a rialzare i mostri e a stringere il patto anche dall'altra riva, e la partita arriva al duello.
- **Proposte di Claude dentro questo piano, da approvare con lui:**
  1. **Si toccano solo gli attrezzi di prova.** Nessuna regola e nessun numero del gioco cambia. Se per riuscirci servisse cambiare il gioco, mi fermo e te lo dico.
  2. **Una meta non raggiunta in tempo si lascia** per un po' e si passa alla successiva; a fine partita il registro dice quante ne ha lasciate. Oggi un élite battuto su un punto che il bot non raggiunge gli blocca anche Focus e All-Out finché il corpo non sparisce.
  3. **La partita automatica della brughiera e quella del Bosco non cambiano**: hanno un camminatore loro. Se dopo vorrai che usino anche loro la strada nuova, è un lavoro a parte.
  4. **K6 va ripensato, e te lo porto dopo K5.** Era "il canyon entra nel gioco al posto delle colline", ma nel frattempo la partita vera è diventata la brughiera e il canyon si apre già dal titolo come modalità. Ti propongo cosa resta da fare prima di scriverne il piano.

## Global Constraints

- **Solo attrezzi di prova.** Si modificano o si creano solo file in `scripts/ui/` usati dalle scene di prova (`autoplay_test.gd`, `canyon_watch.gd`, `autoplay_route.gd`, `map_obstacles_test.gd`), le scene `scenes/tests/test_canyon_autoplay.tscn` e, se serve un campo, `scenes/tests/test_autoplay.tscn`, e i documenti. **Niente** in `scripts/systems/`, `scripts/resources/`, `scripts/zones_spike/`, `data/`, `shaders/`, `scenes/main.tscn`, `scenes/moor.tscn`, `scenes/tests/test_canyon_game.tscn`, `docs/DESIGN.md`. Se un compito non riesce senza toccarli, ci si ferma e si riferisce.
- **Nessuna funzione di domanda nuova sull'orda** (regola 6 di `CLAUDE.md`). `HordeField` e `MapShape` si usano come sono, con le funzioni che hanno.
- **Chi eredita non se ne accorge.** `scripts/zones_spike/zones_autoplay.gd` estende `autoplay_test.gd`, ridefinisce `_walk` per intero e ha un suo `_clear_way(goal: Vector2) -> Vector2`; `wood_autoplay.gd` lo ridefinisce ancora. Se la base riceve `_clear_way`, ha **quella stessa firma**. `_hold_key`, `_release_moves`, `_fallen_in_field`, `_pact_target` e `_play` li usano anche loro: con l'elenco delle mete lasciate vuoto devono rispondere come oggi, e quell'elenco lo riempie solo il `_walk` della base.
- **Il bot preme tasti veri** (`_hold_key`, `Input.parse_input_event`), come oggi: non sposta mai il domatore direttamente e non legge la strada dal gioco. Dove sta il domatore, i mostri e i corpi lo sa dai segnali che ascolta già.
- **Senza mappa** (`test_autoplay.tscn`, l'arena) `AutoplayRoute` risponde la meta stessa e non crea nessuna ricerca.
- **I numeri del bot** (quanto lontano cerca, quante caselle a fotogramma, margini di tempo) sono costanti con nome in cima ai file di prova, col perché in una riga; nessun numero del canyon (coordinate, guadi) nel codice: i punti dei giri di prova si passano con le opzioni della scena.
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano. Commit in italiano, uno per compito che funziona.
- Comandi di prova. Ogni lancio di Godot: `flock -o <lock> timeout <secondi> <comando>`, uscita in un file; mai nell'albero principale. Senza schermo: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- <opzioni> --quit-at-end`. **Si leggono le ultime righe, non il codice d'uscita**; nessun `SCRIPT ERROR`. La partita automatica del canyon si lancia senza schermo.
- **Un controllo nuovo si vede rosso prima di vederlo verde**: sul codice di oggi, o togliendo per prova la riga che lo fa passare. Il rapporto dice come.

## Review Focus

1. **Meta sull'altra riva, lontano dai guadi.** Il camminatore va al guado e ci arriva; non resta contro l'acqua puntando la meta. (Task 1, Task 2)
2. **La telecamera girata di 90 e di 180 gradi** (dalla raffica o a mano): il domatore va verso la meta, non dalla parte opposta. (Task 2)
3. **Una meta dove non si può stare** (un corpo sull'acqua, un oggetto dentro il margine di una roccia): il bot arriva al punto libero più vicino e la considera raggiunta, oppure la lascia allo scadere del tempo; non resta lì per sempre. (Task 3)
4. **La meta cambia mentre la strada si sta ancora cercando** (un oggetto più vicino, un mostro che cade): niente passo verso la meta vecchia per più di un attimo, niente errore di script. (Task 1, Task 2)
5. **Spinto dalla folla o fermato da un nemico**, non da un ostacolo: il tempo massimo della meta scade lo stesso e il bot passa oltre; il sorvegliante non lo conta come "fermo contro un ostacolo" se i tasti cambiano. (Task 3)

## File

- Create: `scripts/ui/autoplay_route.gd` (`class_name AutoplayRoute`, `RefCounted`).
- Modify: `scripts/ui/autoplay_test.gd` (`_walk`, `_clear_way`, mete lasciate, opzioni `--tour` e `--turn`, righe del rapporto).
- Modify: `scripts/ui/canyon_watch.gd` (limite di "fermo contro un ostacolo").
- Modify: `scenes/tests/test_canyon_autoplay.tscn` (il limite, dato al nodo `CanyonWatch`).
- Modify: `scripts/ui/map_obstacles_test.gd` (controlli di `AutoplayRoute`, senza schermo).
- Modify: `CLAUDE.md`, `docs/PIANO_CANYON.md`, `docs/DIARIO.md`; Create: `docs/superpowers/plans/2026-12-29-canyon-k5-scelte-di-claude.md`.

---

### Task 1: `AutoplayRoute`, la strada per un camminatore solo

**Files:**
- Create: `scripts/ui/autoplay_route.gd`
- Test: `scripts/ui/map_obstacles_test.gd` (scena `scenes/tests/test_map_obstacles.tscn`, senza schermo)

**Interfaces:**
- Consumes: `HordeField.setup(shape, reach, cells_per_frame)`, `advance(goal)`, `heading(p, floats)`, `way(p, floats)`, `is_ready()`; `MapShape.is_free(p, false)`, `nearest_free(p, false)`, `stepped(from, to, false)`, `has_routes()`.
- Produces:

```gdscript
class_name AutoplayRoute
extends RefCounted

## shape vuota, o senza griglia delle strade = nessuna ricerca: next_point risponde la meta.
func setup(shape: MapShape) -> void
## Una volta a fotogramma: porta avanti la ricerca verso questa meta (la meta è spostata sul punto libero più vicino).
func advance(goal: Vector2) -> void
## Dove puntare adesso, partendo da `from`, per arrivare alla meta dell'ultimo advance. Strada non pronta, o fuori dalla zona cercata = la meta.
func next_point(from: Vector2) -> Vector2
## Quanta strada manca da `from` (INF se non si sa). Serve al tempo massimo della meta.
func road_left(from: Vector2) -> float
## La meta com'è stata corretta: il punto libero più vicino a quella chiesta.
func goal() -> Vector2
```

- [ ] **Step 1: i controlli, rossi.** In `map_obstacles_test.gd`, gruppo nuovo `_autoplay_routes()`, sulla forma del canyon (`data/maps/canyon_shape.tres`) e con un camminatore finto: a ogni giro `route.advance(goal)`, poi `p = shape.stepped(p, p + (route.next_point(p) - p).limit_length(0.1), false)` (0,1 a giro = 6 unità al secondo a 60 giri). Coppie di punti: prese dalla forma, non scritte a mano (per ogni guado di `shape`, un punto a 12 unità lungo il torrente su una riva e uno sull'altra; più quattro coppie attorno alla parete e a un masso, trovate con `reached` che si ferma). Per ogni coppia:
  - arriva a meno di 0,5 dalla meta corretta entro `road_left(partenza) / 0.1 * 1.3 + 180` giri (la strada, il 30% in più, e tre secondi per la prima ricerca);
  - `shape.is_free(p, false)` a ogni giro;
  - non resta mai più di 60 giri di fila con un passo sotto 0,001.
  Più: con `setup(null)` `next_point` risponde la meta e `road_left` la distanza in linea retta; una meta dentro l'acqua viene corretta su un punto libero; cambiare meta a metà strada non lascia il camminatore fermo per più di 60 giri.
  **Rosso:** con `next_point` che risponde sempre la meta (la prima stesura) le coppie oltre il torrente falliscono "resta fermo".
- [ ] **Step 2: scrivi `AutoplayRoute`.** Una `HordeField` sua, radicata nella meta; `next_point` = `from + heading * LOOK_AHEAD` quando la direzione c'è, la meta quando è zero. `REACH` e `CELLS_PER_FRAME` sono costanti del file: scegli i valori più piccoli con cui ogni coppia dei controlli passa, e scrivi nel rapporto quanto dura la prima ricerca. Se la zona di `HordeField` non basta a coprire il canyon da una riva all'altra, fuori zona si punta la meta in linea retta finché ci si entra (è quello che `heading` già dice con lo zero): dillo nel rapporto, non allargare `HordeField`.
- [ ] **Step 3: verde.** `test_map_obstacles`: tutti i controlli di prima più i nuovi; ultima riga "tutto come previsto".
- [ ] **Step 4: commit** ("Canyon, passo K5: la strada per la partita automatica").

### Task 2: il camminatore usa la strada e la telecamera

**Files:**
- Modify: `scripts/ui/autoplay_test.gd`
- Modify: `scripts/ui/canyon_watch.gd`, `scenes/tests/test_canyon_autoplay.tscn`

**Interfaces:**
- Consumes: `AutoplayRoute` (Task 1); `CameraConfig.turn_ground(vettore, -_tamer._view_turn)`, come fa `zones_autoplay.gd` nel suo `_walk`.
- Produces: in `autoplay_test.gd`, `func _clear_way(goal: Vector2) -> Vector2` (stessa firma di `zones_autoplay.gd`); opzioni `--tour=x,z;x,z;...` e `--turn=gradi`; riga di registro `GIRO: N mete, N raggiunte, la più lenta S s (strada L)`. In `canyon_watch.gd`: `@export var stuck_most_seconds: float = 0.0` (0 = solo riferito, come oggi) e, se superato, la riga `[NO] DOMATORE FERMO contro un ostacolo: S secondi di fila in (x, y), limite L`, che conta fra gli sbagliati dell'ultima riga.

- [ ] **Step 1: l'opzione `--tour`, rossa.** `--tour=x,z;x,z;...` sostituisce le mete del bot con quei punti, in fila (raggiunta = a meno di 1,0; poi la successiva; alla fine la riga GIRO e, con `--quit-at-end`, si chiude). `--turn=gradi` gira la telecamera di tanto prima di ogni meta, mandando al gioco un movimento del mouse vero (`InputEventMouseMotion` con `relative`), e aspetta che `_tamer._view_turn` sia cambiato. Intanto la partita gira come sempre, nemici compresi: il domatore viene curato come nelle altre partite automatiche (senza `--mortal`), quindi il giro non si interrompe. Lancia sul codice di oggi, nel canyon, un giro di sei punti a rive alterne presi dal rapporto del Task 1, prima con `--turn=0`, poi con `--turn=90`: **deve fallire** (mete non raggiunte, o il sorvegliante che scrive decine di secondi fermo).
- [ ] **Step 2: `_walk` della base.** La meta passa da `_clear_way(goal)`, che nella base chiede ad `AutoplayRoute` (creata in `_ready` con la `map_shape` del nodo `Tamer` della partita, vuota nell'arena) dopo `advance`; la direzione verso quel punto si gira con `CameraConfig.turn_ground(..., -_tamer._view_turn)` prima di scegliere i tasti. Le soglie dei tasti restano quelle di oggi (0,3).
- [ ] **Step 3: il limite del sorvegliante.** `stuck_most_seconds` in `canyon_watch.gd`; dato a 2,0 solo nel nodo `CanyonWatch` di `test_canyon_autoplay.tscn`. La scena del Bosco usa lo stesso script: lì resta 0 e il suo registro non cambia. **E un buco del sorvegliante, visto unendo K4b (2026-12-29):** un mostro che una scena tiene per aria (carte del livello, evoluzione: `Squad._play_stage`, `_stage_leaper`) oggi viene contato come "su un punto non libero" se la scena lo posa sopra acqua o roccia. È una posa a gioco fermo, del ramo principale. Il sorvegliante lo conta a parte, in una riga sua (`in posa in una scena: N`), come fa già con chi salta; non lo nasconde. Rosso prima: un controllo che mette `_stage_leaper` su un punto dentro l'acqua e guarda la riga.
- [ ] **Step 4: verde.** Lo stesso giro del passo 1, con `--turn=0`, `90`, `180` e `270`: `GIRO: 6 mete, 6 raggiunte`, nessuna riga `[NO]` del sorvegliante, "Nessuno dentro: 0 sbagliati". Poi una partita corta dell'arena (`test_autoplay -- --seconds=120 --quit-at-end`): finisce senza `SCRIPT ERROR`.
- [ ] **Step 5: commit** ("Canyon, passo K5: la partita automatica passa dai guadi, anche con la telecamera girata").

### Task 3: un tempo massimo per meta

**Files:**
- Modify: `scripts/ui/autoplay_test.gd`

**Interfaces:**
- Consumes: `AutoplayRoute.road_left`, `goal()`.
- Produces: riga di registro a fine partita `METE: N raggiunte, N lasciate (la più lunga S s verso <genere> in (x, y))`; i generi sono `patto`, `rialzo`, `oggetto`, `giro`.

- [ ] **Step 1: il controllo, rosso.** Con `--tour` e un punto dove non si può stare né arrivare vicino (passato dall'opzione: per il canyon, un punto oltre la linea su cui ci si ferma, a 6 unità dal bordo) seguito da un punto normale: oggi il giro non finisce. Deve finire con `GIRO: 2 mete, 1 raggiunte` e `METE: ... 1 lasciate`.
- [ ] **Step 2: il tempo massimo.** Ogni meta, quando viene scelta, riceve `road_left / velocità del domatore * GOAL_SLACK + GOAL_GRACE` secondi di gioco (la velocità si misura dai passi veri del domatore, non si legge dai dati del gioco; costanti con nome). Scaduto, la meta va in un elenco di lasciate per `GOAL_REST` secondi, e `_pact_target` e `_fallen_in_field` la saltano finché è lì: così Focus e All-Out tornano liberi. Una meta raggiunta (a meno di 1,0 dalla meta corretta di `AutoplayRoute`) e che resta meta, come il rialzo, non scade mentre il domatore le sta accanto.
- [ ] **Step 3: verde**, e una partita del canyon di tre minuti con `--pact`: riga `METE` presente, nessuno `SCRIPT ERROR`.
- [ ] **Step 4: commit** ("Canyon, passo K5: un tempo massimo per ogni meta della partita automatica").

### Task 4: prova generale fino al duello, documenti, consegna

**Files:**
- Modify: `CLAUDE.md` ("La partita nel canyon": la riga della partita automatica, "Non c'è ancora"), `docs/PIANO_CANYON.md` (riga K5), `docs/DIARIO.md`
- Create: `docs/superpowers/plans/2026-12-29-canyon-k5-scelte-di-claude.md`

- [ ] **Step 1: tre partite intere nel canyon fino al duello**, una per classe: `test_canyon_autoplay -- --duel --pact --menus=120 --seconds=1700 --class=<cacciatore|specialista|stratega> --squad=<2, 3, 4 mostri> --quit-at-end`, in background. Per ognuna: il duello comincia e finisce; `MENU ... tutto a posto`; "Nessuno dentro: 0 sbagliati"; nessuna riga `[NO] DOMATORE FERMO`; la riga `METE`; nessuno `SCRIPT ERROR`. Nel rapporto, per partita: secondi fermo contro un ostacolo in tutto (prima di K5: 43-52), mete raggiunte e lasciate, patti stretti.
- [ ] **Step 2: chi non doveva cambiare.** Una partita dell'arena fino al duello (`test_autoplay -- --duel ... --seconds=1700`); la brughiera e il Bosco in partita automatica per tre minuti l'una: finiscono senza `SCRIPT ERROR`. `git diff` rispetto al ramo principale vuoto per tutto ciò che i vincoli vietano di toccare.
- [ ] **Step 3: documenti.** `CLAUDE.md`: cosa sa fare ora la partita automatica del canyon, le opzioni `--tour` e `--turn`, il limite del sorvegliante, e la frase "cammina dritta e non sa aggirare gli ostacoli (K5)" tolta da "Non c'è ancora"; "chi aggiunge una meta al bot le dà un genere e passa da `_clear_way`". `PIANO_CANYON.md`: K5 fatto, com'è venuto. Diario: due righe. Documento delle scelte: cosa ha deciso Claude, le misure, cosa non è stato provato.
- [ ] **Step 4: commit, e rapporto finale** con le ultime righe di ogni registro.

## Resta fuori da K5

- La partita automatica di brughiera e Bosco (hanno un camminatore loro).
- K6, da ripensare con Davide: il canyon si apre già dal titolo come modalità.
- La scritta sopra l'élite battuto con la telecamera girata; le sagome durante le scene; l'élite rimpicciolito senza sagoma: aspettano le scelte di Davide.

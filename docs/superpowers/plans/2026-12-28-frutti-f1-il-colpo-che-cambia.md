# I frutti dell'attacco base, F1: il colpo che cambia — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** otto frutti che trasformano l'attacco base di furetto, medusa e colibrì, si sommano fra loro nell'orda e hanno il loro effetto nel duello; si danno con un tasto di prova.

**Architecture:** `FruitRecipe` (solo conti) prende i frutti di un mostro e la scheda del suo attacco e dice com'è il colpo. `SquadFruits`, un pezzo della Squadra, lo fa partire: sul posto coi segnali di sempre, oppure in volo tramite il nodo nuovo `FruitShots`, che muove i colpi in un gruppo riusato e chiede all'orda chi toccano, a segnali. Nel duello tutto sta in `DuelFruits`, un pezzo del duello come `DuelPassives`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati `.tres` scritti da uno script Python, `MultiMesh`, fogli del forno degli effetti.

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md` (approvata da Davide il 2026-12-28).

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28 ("Approvo, costruisci"): tutto di fila, un controllo indipendente alla fine.**

**Cosa potrai fare.** In partita premi **F5**: si apre un pannellino con gli otto frutti. **Q / E** scelgono il mostro, **1-8** gli danno il frutto (due volte lo stesso = maturo), **X** lo svuota, **F5** chiude. Il gioco non si ferma: vedi l'attacco cambiare subito. Lo stesso pannello c'è nel duello di prova (tasto B).

| | Frutto | Nell'orda, i colpi… | Nel duello |
| --- | --- | --- | --- |
| 1 | Doppianana | sono due | +5 danni |
| 2 | Cocomerone | sono enormi, lenti e pesanti | +10 danni a vita piena |
| 3 | Boomerancia | tornano indietro | torna il giro dopo, a metà danno |
| 4 | Orbitangerino | girano attorno al mostro | chi lo colpisce prende 8 danni |
| 5 | Uvalanga | si dividono in tre | tre acini che scoppiano quando colpisce un compagno |
| 6 | Pomodorosso | bruciano | 25% di bruciatura |
| 7 | Fichiodi | lasciano chiodi dove finiscono | il primo attacco del boss gli costa 10 danni |
| 8 | Susinferno | diventano un raggio continuo | una pozza sotto il boss |

**Cosa costruisco, in ordine:** i dati e i conti dei frutti; il nuovo modo di far volare i colpi; l'attacco di furetto, medusa e colibrì; raggio, divisione e chiodi; il duello; il pannello; le misure; un video.

**Scelte mie, da correggere se non ti tornano:**

- **Boomerancia sugli aghi del colibrì:** l'ago torna indietro appena tocca qualcuno, e tornando li trapassa tutti fino al becco. Se si rompesse sul primo nemico, nella folla il ritorno non si vedrebbe mai.
- **Boomerancia sulla medusa:** l'onda si allarga e si richiude. Se ha anche l'Orbitangerino, gli anelli che le girano attorno alla fine si aprono e si richiudono.
- **Susinferno con le strade:** il raggio prende la forma della strada. Con Orbitangerino è un cerchio di fuoco attorno al mostro, con Boomerancia un cappio che va e torna.
- **Cocomerone:** il colpo è largo il doppio e lungo una volta e mezza, fa il doppio del danno e parte più di rado. È l'eccezione alla tua regola "niente di gigante": guardala e dimmi se è troppo.
- **I colpi in più sugli élite** fanno un terzo del danno, così i grossi restano lavoro del Focus.

**Non c'è:** gli altri cinque mostri (il pannello lo dice), gli altri 37 frutti, i modelli 3D, gli alberi. I frutti non escono in partita: senza F5 il gioco è quello di adesso.

**La domanda per te, alla fine:** mangiati due o tre frutti, viene voglia di provarne altri?

## Global Constraints

- **Senza frutti niente cambia:** partita e duello identici a oggi, cifra per cifra. Lo provano `tools/horde_fingerprint.gd` e le prove di sempre.
- Mai un `if` sul nome di un frutto o di un mostro. I frutti sono dati in `data/fruits/`, scritti da `tools/fruits.py` (si cambiano lì); numeri nuovi solo nei `.tres`.
- Nessuna funzione di domanda nuova all'orda (regola 6 di CLAUDE.md): si passa dai segnali `shot_moved` → `Horde` → `shot_struck`.
- Le copie portano tutto, tranne quello che le ha fatte: un acino non si divide, un chiodo non lascia chiodi.
- Ardore, battito, batteria e scatto del corpo valgono solo per il colpo originale.
- Le copie sugli élite fanno `copy_elite_share` (0.35) del danno. All-Out e contrattacco non cambiano. Gli attacchi base coi frutti non fanno reazioni né knockdown.
- Appetito 2, 3, 3 secondo lo stadio (`fruit_slots` di `MonsterData`); oltre lo stadio i frutti dormono, non si perdono.
- Tutto col tempo del gioco (`sim_speed`), mai `TIME` né `Engine.time_scale`; colpi in un gruppo creato all'avvio; a gruppo pieno si perdono le copie, mai l'originale.
- Obiettivo di fluidità: col gruppo pieno e 300 nemici, meno di 3 ms a fotogramma per `FruitShots` più la risposta dell'orda.
- Commenti brevi in italiano, nomi in inglese, GDScript tipizzato. Chi non ha una scheda del colpo (`base_shot` vuoto) non mangia, e il pannello lo dice.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Il mostro se ne va mentre i suoi colpi sono in aria** (KO, riserva, patto, evoluzione): tornano dove era, finiscono, e nessun errore; chi arriva col patto è a digiuno. (Task 3)
2. **Focus aperto, o scena del boss, coi colpi in volo:** rallentano col gioco e nelle scene spariscono, mai appesi davanti alla telecamera. (Task 2)
3. **Nemico che muore e viene sostituito mentre il colpo gli passa sopra:** il nuovo nato può essere colpito, nessuno è saltato o colpito due volte dallo stesso passaggio. (Task 2)
4. **La medusa torna polipo con tre frutti:** il terzo dorme e poi si risveglia. (Task 3, 5)
5. **Un frutto dato mentre un raggio è acceso o una raffica è a metà:** quello vecchio finisce, il nuovo parte dal colpo dopo. (Task 4)

## I file

| File | Cosa tiene |
| --- | --- |
| `scripts/resources/fruit_data.gd` | un frutto: nomi, frasi, quale parte del colpo tocca, numeri normali e da maturo |
| `scripts/resources/base_shot_data.gd` | la versione che vola dell'attacco di un mostro |
| `scripts/resources/fruit_config.gd`, `data/config/fruits.tres` | elenco dei frutti, gruppo dei colpi, quota sugli élite, chiodi |
| `scripts/systems/fruit_recipe.gd` | i conti: frutti + scheda = com'è il colpo. L'unico posto |
| `scripts/systems/shot_road.gd` | la strada: dov'è un colpo dopo tanta strada fatta. Solo geometria |
| `scripts/systems/squad_fruits.gd` | pezzo della Squadra: chi ha mangiato cosa, far partire i colpi |
| `scripts/systems/fruit_shots.gd` | nodo: colpi in volo, raggi, chiodi, e il loro disegno |
| `scripts/systems/duel_fruits.gd` | pezzo del duello: gli otto effetti e la nota sulla carta |
| `scripts/ui/fruit_panel.gd` | il pannello di prova (F5), in partita e nel duello |
| `tools/fruits.py`, `tools/vfx_fruits.py` | dati e disegni |

---

### Task 1: I dati e la ricetta

**Files:** Create `fruit_data.gd`, `base_shot_data.gd`, `fruit_config.gd`, `fruit_recipe.gd`, `shot_road.gd`, `tools/fruits.py`, `data/fruits/*.tres` (8), `data/base_shots/{furetto,medusa,colibri}.tres`, `data/config/fruits.tres`, `scripts/ui/fruit_attacks_test.gd`, `scenes/tests/test_fruit_attacks.tscn`; Modify `scripts/resources/monster_data.gd`, i tre mostri in `data/monsters/`

**Interfaces — Produces:**

```gdscript
class_name FruitData extends Resource
enum Part { COUNT, BUILD, ROAD, TOUCH, STATE, AFTER, BODY }   # nell'ordine in cui si montano
enum Road { NONE, BACK, ORBIT }
enum Duel { NONE, DAMAGE, FULL_LIFE, RETURN, THORNS, PIPS, STATE, TOLL, POOL }
@export var display_name: String; @export var horde_text: String; @export var duel_text: String
@export var part: Part
@export var normal: FruitNumbers; @export var ripe: FruitNumbers
@export var road: Road; @export var state: TypeData; @export var beam: bool
@export var duel: Duel

class_name FruitNumbers extends Resource   # scripts/resources/fruit_numbers.gd
@export var copies := 1; size := 1.0; pace := 1.0; damage := 1.0; interval := 1.0
@export var rounds := 0            # giri dell'orbita, o andate e ritorni
@export var pips := 0; state_power := 0.0; nail_share := 0.0; beam_share := 0.0; beam_reach := 1.0
@export var duel_amount := 0.0; duel_turns := 0; duel_count := 0

class_name BaseShotData extends Resource
@export var sheet: VfxSheet; beam_sheet: VfxSheet
@export var radius: float; speed: float; reach: float
@export var spreads: bool    # l'onda della medusa: la strada dritta e l'andata e ritorno cambiano il raggio
@export var pierces: bool; flies: bool   # flies: vola già di suo
@export var orbit_radius: float; beam_length: float; beam_width: float; beam_spin: float

class_name FruitRecipe extends RefCounted
class Eaten: var fruit: FruitData; var ripe: bool        # numbers() -> FruitNumbers
static func make(eaten: Array[Eaten], shot: BaseShotData) -> FruitRecipe
var copies: int; size: float; pace: float; damage: float; interval: float
var long: float              # (1 + size) / 2: per lunghezze e raggi dei colpi sul posto
var roads: Array[ShotRoad.Step]   # nell'ordine in cui sono stati mangiati
var pips: int; states: Array[Array] # [TypeData, forza]
var nail_share: float; beam: bool; beam_share: float; beam_reach: float
func in_flight() -> bool     # shot.flies, o roads non vuoto
func for_pip() -> FruitRecipe  # la stessa, con copies 1, pips 0, size * 0.5, beam false

class_name ShotRoad extends RefCounted
class Step: var kind: FruitData.Road; var rounds: int
static func make(steps: Array[Step], from: Vector2, heading: float, shot: BaseShotData, phase: float) -> ShotRoad
func length() -> float
func place(travelled: float, owner: Vector2) -> Vector2
func swell(travelled: float) -> float    # raggio dell'onda per chi spreads, 0 se no
func lap(travelled: float) -> int        # quando cambia, il colpo può riprendere chi ha già preso
func turn_back(travelled: float) -> void # BACK: l'andata finisce qui
```

`MonsterData`: `@export var base_shot: BaseShotData`, `@export var fruit_slots: PackedInt32Array = [2, 3, 3]`.

**Numeri** (`tools/fruits.py`; normale / maturo):

| Frutto | Nell'orda | Nel duello |
| --- | --- | --- |
| Doppianana | copies 2 / 4 | DAMAGE 5 / 7.5 |
| Cocomerone | size 2 / 3, pace 0.55 / 0.45, damage 2 / 3, interval 1.5 / 1.5 | FULL_LIFE 10 / 15 |
| Boomerancia | BACK, rounds 1 / 2 | RETURN 0.5 / 0.75 |
| Orbitangerino | ORBIT, rounds 2 / 4 | THORNS 8 / 12 |
| Uvalanga | pips 3 / 6 | PIPS 4 / 6, count 3 |
| Pomodorosso | fuoco, state_power 1 / 2 | STATE 0.25 / 0.375 |
| Fichiodi | nail_share 0.3 / 0.6 | TOLL 10 / 15 |
| Susinferno | beam_share 1.25 / 2.5, beam_reach 1 / 1.5 | POOL 5 / 7.5, turns 2 |

| Scheda | radius | speed | reach | spreads | pierces | flies | orbit | raggio: lungo, largo, giro/s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| furetto | 0.4 | 11 | 7 | no | sì | no | 1.8 | 5, 0.6, 240° (insegue) |
| medusa | 0.8 | 5 | 4 | sì | sì | no | 2.4 | 4.5, 0.7, 120° (gira) |
| colibrì | 0.2 | 14 | 9 | no | no | sì | 2.0 | 7, 0.3, 240° (insegue) |

- [ ] **Step 1: la prova `--only=ricetta` di `test_fruit_attacks`** (niente partita, solo conti), con queste verifiche:

```gdscript
_same(_recipe([]).copies, 1, "senza frutti: un colpo"); _check(not _recipe([]).in_flight(), "senza frutti il furetto colpisce sul posto")
_same(_recipe(["doppianana"]).copies, 2, "Doppianana"); _same(_recipe(["doppianana*"]).copies, 4, "matura")
_near(_recipe(["cocomerone"]).long, 1.5, "Cocomerone: largo il doppio, lungo una volta e mezza")
_check(_recipe(["boomerancia"]).in_flight(), "una strada lo fa volare")
_same(_kinds(_recipe(["orbitangerino", "boomerancia"])), [Road.ORBIT, Road.BACK], "le strade nell'ordine mangiato")
_same(_recipe(["uvalanga", "pomodorosso", "doppianana"]).for_pip().pips, 0, "un acino non si divide")
_same(_recipe(["uvalanga", "pomodorosso", "doppianana"]).for_pip().states.size(), 1, "ma brucia")
# strade: scheda furetto, partenza (0,0), verso est
_near2(_road([]).place(7.0, Vector2.ZERO), Vector2(7, 0), "dritto fino in fondo")
_near2(_road(["BACK"]).place(_road(["BACK"]).length(), Vector2(0, 3)), Vector2(0, 3), "torna dov'è il mostro adesso")
_near(_road(["ORBIT"]).place(3.0, Vector2(5, 5)).distance_to(Vector2(5, 5)), 1.8, "gira attorno a lui")
_check(_road(["ORBIT", "BACK"]).length() > _road(["ORBIT"]).length() + 13.9, "prima il giro, poi va e torna")
# turn_back(2.0) su BACK: dopo 2 unità di ritorno è di nuovo al mostro; lap 0 -> 1 lì
# medusa: swell cresce fino a 4 e basta; con BACK torna a 0; place resta sul mostro
```

- [ ] **Step 2: lanciarla:** fallisce, `FruitRecipe` non esiste.
- [ ] **Step 3: scrivere risorse, `tools/fruits.py` (`--check` come `tools/passives.py`: dice se i file sono diversi dalla tabella) e i due pezzi di conti.** Le strade si percorrono a distanza, non a tempo: ORBIT è `TAU * orbit_radius * rounds`, poi si esce per la tangente; BACK è `reach` avanti e il ritorno interpolato dal punto lontano a `owner`. `states` di fila uguali tengono il più forte.
- [ ] **Step 4: rilanciare:** tutto giusto; `python3 tools/fruits.py --check` dice 0 file da cambiare.
- [ ] **Step 5: commit** "Frutti F1: i dati e i conti del colpo".

### Task 2: I colpi che volano

**Files:** Create `scripts/systems/fruit_shots.gd`, `scenes/fruit_shots.tscn`, `tools/vfx_fruits.py`; Modify `scripts/resources/attack_info.gd`, `scripts/systems/horde.gd`, `scenes/main.tscn`, `scenes/tests/test_canyon_game.tscn`, `tools/moor_scene.py` (e rigenerare `moor.tscn`)

**Interfaces — Consumes:** `FruitRecipe`, `ShotRoad`. **Produces:**

```gdscript
# AttackInfo (non lo ereditano le copie di with_damage)
var trace: Trace          # null = un colpo di sempre
class Trace: var touched: Dictionary[int, bool]; var single: bool; var id: int
# Horde
signal shot_struck(attack: AttackInfo, places: PackedVector2Array)   # solo se attack.trace != null
func on_shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo) -> void
# FruitShots
signal shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo)
class Volley: var recipe: FruitRecipe; var shot: BaseShotData; var attack: AttackInfo; var from: Vector2; var heading: float; var owner: int
func on_volley_fired(volley: Volley) -> void
func on_shot_struck(attack: AttackInfo, places: PackedVector2Array) -> void
func active_count() -> int
```

- [ ] **Step 1: prove `--only=volo`** (scena di gioco vera, nemici messi a mano, squadra ferma):
  - `una lama in mezzo a cinque nemici in fila li prende tutti, una volta a testa`
  - `un ago si ferma sul primo`; `con Boomerancia torna indietro da lì e trapassa gli altri fino al mostro`
  - `un'onda con hollow non riprende chi è già dentro il buco`
  - `nell'orbita lo stesso nemico è preso una volta a giro`
  - `un nemico eliminato e uno nato al suo posto: il nuovo è preso` (ogni nemico ha un numero suo, dato alla nascita e copiato quando gli elenchi si compattano)
  - `a sim_speed 0.1 fa un decimo della strada`; `con staged_changed(true) non si vede`
  - `gruppo pieno: la copia si perde, l'originale parte lo stesso` (prende il posto della copia più vecchia)
  - `contro la roccia del canyon si ferma` (`map_shape.shot_end`); un'orbita la passa
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: l'orda.** `var _uid: PackedInt32Array` (contatore alla nascita). Il corpo di `hit_first_enemy` dopo la scelta del nemico diventa `_land_shot(i: int, center: Vector2, attack: AttackInfo) -> void`, usato anche da `on_shot_moved`, che guarda le celle entro `ceili((radius + _largest_radius) / grid_cell_size)`, salta chi è in `touched`, e con `single` prende solo il più vicino. `on_area_damage_requested` raccoglie i posti di chi ha colpito ed emette `shot_struck` solo se c'è `trace`.
- [ ] **Step 4: `FruitShots`.** Elenchi in fila come `Projectiles` (stesso scambio con l'ultimo in `_release`), `pool_size` 256 dai dati. A ogni fotogramma `travelled += speed * pace * sim_delta`; una chiamata all'orda ogni `maxf(radius, 0.35)` di strada, non a ogni fotogramma. Riceve `sim_speed_changed`, `tilt_changed`, `turn_changed`, `monster_positions_changed`, `staged_changed` (di `EvolutionScene` in `main.tscn`, di `ZonesEntrance` in `moor_scene.py`); campi `terrain` (prima riga del nodo) e `map_shape`.
- [ ] **Step 5: il disegno.** `tools/vfx_fruits.py`, col forno di sempre: `fruit_blade` (lama, in piedi, 24×12), `fruit_ring` (anello steso, `flat`), `fruit_nail` (chiodo steso), `fruit_ray` (un pezzo di raggio, 16×16, che si ripete). Gli aghi usano `bolt.tres`. Un `MultiMeshInstance3D` per foglio, misura presa dal raggio del colpo, riga di colore dell'elemento; con uno stato le copie alternano il colore del suo elemento. Nessuno shader nuovo.
- [ ] **Step 6: prove verdi,** poi l'orda di sempre: `tools/horde_fingerprint.gd` su questo albero e su una copia già importata di `origin/main`: **le cinque righe IMPRONTA uguali**. `test_shots_author`, `test_line_colibri` come prima.
- [ ] **Step 7: commit** "Frutti F1: i colpi che volano".

### Task 3: L'attacco dei tre mostri

**Files:** Create `scripts/systems/squad_fruits.gd`; Modify `scripts/systems/squad.gd`, `scripts/systems/sounds.gd`, `scenes/main.tscn`; Test `fruit_attacks_test.gd`

**Interfaces — Produces:**

```gdscript
# Squad
signal fruits_changed(fruits: Array)            # per mostro, Array[FruitRecipe.Eaten]
signal volley_fired(volley: FruitShots.Volley)  # -> FruitShots
signal fruit_attack_fired(attack: AttackInfo)   # -> Sounds: un suono ad attacco, non a copia
func eat(monster: int, fruit: FruitData) -> bool   # falso: non ha la scheda, non c'è posto, è già maturo
func empty_fruits(monster: int) -> void
# SquadFruits (RefCounted, SquadFruits.new(self))
func recipe(i: int) -> FruitRecipe              # null = nessun frutto sveglio
func fire_area(i: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void
func fire_shot(i: int, from: Vector2, to: Vector2) -> void
func sight(i: int, usual: float) -> float       # fin dove cerca il bersaglio: chi vola usa reach
func advance(sim_delta: float) -> void          # le copie in ritardo
func forget(i: int) -> void                     # se ne va col patto
```

- [ ] **Step 1: prove `--only=mostri`:**
  - `senza frutti: gli stessi segnali di oggi, nello stesso ordine` (le due emissioni registrate per 10 secondi di gioco con e senza `SquadFruits`)
  - furetto, Doppianana: `due stoccate affiancate, a 0.8 una dall'altra`; medusa: `due onde, la seconda più larga (1.35) e 0.18 s dopo`; colibrì: `sei aghi per raffica, a coppie`
  - Cocomerone: furetto `larga 1.4, lunga 3.75, danno doppio, un attacco ogni 1.35 s`; medusa `raggio 3.75`
  - Boomerancia e Orbitangerino: nessun colpo sul posto, un `volley_fired` per attacco; `parte anche con un nemico a 6 unità`
  - Pomodorosso: `chi è colpito brucia`, su tutti e tre; il danno al secondo è `state_amount` del Fuoco per l'Affinità
  - `l'ardore sale di 0.5 ad attacco anche con quattro stoccate`; lo stesso per il battito
  - `le copie su un élite fanno 0.35 del danno, l'originale tutto`
  - appetito: stadio 1 due frutti, il terzo rifiutato; `set_stage` da 3 a 1: il terzo dorme, e tornando si risveglia; lo stesso frutto due volte = maturo, la terza rifiutata
  - patto: il nuovo è a digiuno; KO e riserva coi colpi in aria: nessun errore, i colpi finiscono; chi va in riserva e torna ha ancora i suoi frutti
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere il pezzo.** In `squad.gd` le emissioni di JET, GROUND_SLAM e BURST in `_update_base_attack` e `_repeat_hit` passano da `_fire_base_area(i, ...)` e `_fire_base_shot(i, ...)`: senza ricetta emettono esattamente quello di oggi. `interval` moltiplica `_attack_timer`. Gli altri tipi di attacco non si toccano. Needlestorm e le altre mosse che usano `base_attack_fired` restano fuori. L'originale è la copia 0, l'unica con `counts_struck`. Le orbite si distribuiscono in giro (`phase = TAU * k / copies`).
- [ ] **Step 4: prove verdi**, più `test_base_attacks_lines`, `test_furetto_ardore`, `test_colibri_beat`, `test_line_colibri`, `test_stats`, `test_reserve`, `test_pact_recruit`, `test_monster_ko` come prima.
- [ ] **Step 5: commit** "Frutti F1: furetto, medusa e colibrì".

### Task 4: Dividersi, lasciare chiodi, diventare un raggio

**Files:** Modify `fruit_shots.gd`, `squad_fruits.gd`, `fruit_config.gd`, `data/config/fruits.tres`; Test `fruit_attacks_test.gd`

**Interfaces — Consumes:** `shot_struck`, `for_pip()`. **Produces:** `signal beam_held(i: int, volley: FruitShots.Volley)`, `signal beam_ended(i: int)` della Squadra; `func on_beam_held(...)`, `func on_beam_ended(...)` di `FruitShots`.

Numeri in `fruits.tres`: `nail_radius` 0.45, `nail_seconds` 4, `nail_tick` 0.5, `nails_max` 60 (il più vecchio lascia il posto); `beam_tick` 0.25, `beam_split_seconds` 0.5, `beam_nail_seconds` 1; `pip_spread` 0.9.

- [ ] **Step 1: prove `--only=tocco,raggio`:**
  - `un colpo si divide una volta sola, sul primo nemico che tocca, in tre`; `gli acini non si dividono, e tornano, bruciano, lasciano chiodi`
  - `anche una stoccata sul posto si divide`; medusa: `tre onde piccole attorno al punto toccato, a pip_spread`
  - `un acino non riprende subito il nemico da cui nasce`
  - `un chiodo dove finisce ogni colpo; punge ogni 0.5 s per 4 s; al sessantunesimo il primo sparisce`
  - raggio: `finché c'è un nemico a tiro è acceso, poi si spegne`; `in dieci secondi fa 1.25 volte il danno dell'attacco di sempre sullo stesso nemico` (±10%); `lo stesso nemico è preso una volta a scatto anche dove il raggio si incrocia`
  - raggio e strade: con Orbitangerino `è un cerchio attorno al mostro`; con Boomerancia `finisce dove comincia`; con Doppianana `sono due, affiancati`
  - `l'ardore col raggio sale come con le stoccate` (un colpo che conta ogni `interval`)
  - `un frutto mangiato a raggio acceso: il raggio nuovo parte dallo scatto dopo`; `mostro a terra: il raggio si spegne subito`
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** Sul posto i chiodi restano in punta alla stoccata, e in tre punti a caso del bordo dell'onda. Il raggio è la strada disegnata tutta insieme: punti di `ShotRoad.place` ogni `beam_width`, per la prova di contatto (`shot_moved`, con lo stesso `touched` per tutto lo scatto) e per il disegno (`fruit_ray` a pezzi). `spreads` non conta per i raggi. BACK apre l'andata dal ritorno di mezza larghezza per lato, perché si veda un cappio.
- [ ] **Step 4: prove `--only=tutte --part=1/4` … `4/4`:** ogni gruppo da uno a tre degli otto frutti, i due ordini quando ci sono tutte e due le strade, normali e poi tutti maturi, sui tre mostri, due secondi l'uno in mezzo a 60 nemici. Per ognuno: nessun errore di script, il gruppo non resta pieno finito l'attacco, almeno un nemico colpito, almeno un colpo disegnato.
- [ ] **Step 5: prova `--only=peso`:** 300 nemici, i tre mostri coi frutti maturi peggiori (Doppianana, Uvalanga, Boomerancia), media su 600 fotogrammi. Scrive i millisecondi; oltre 3 ms si abbassa `pool_size` o si alza il passo delle chiamate, e si riscrive qui quanto è venuto.
- [ ] **Step 6: commit** "Frutti F1: acini, chiodi e raggio".

### Task 5: Il duello

**Files:** Create `scripts/systems/duel_fruits.gd`, `scripts/ui/duel_fruits_test.gd`, `scenes/tests/test_duel_fruits.tscn`; Modify `duel.gd`, `duel_config.gd` (`fruits: bool = true`), `duel_fighter.gd`, `duel_gate.gd`, `scenes/main.tscn` (`fruits_changed` → `DuelGate`)

**Interfaces — Produces:**

```gdscript
# DuelFighter
@export var fruits: Array[FruitData] = []; @export var ripe: Array[FruitData] = []
# DuelSystem
signal fruit_worked(fighter: int, fruit: FruitData, text: String)
# DuelFruits (RefCounted, chiave DuelFighter: segue il mostro in riserva)
func bonus(i: int) -> float          # si somma a base_attack_damage, prima di Potenza e debolezze
func struck(i: int) -> void          # dopo l'attacco base: bruciatura, acini, pozza, chiodi, ritorno, spine
func companion_struck(i: int) -> void
func begin_round() -> int            # i ritorni; quanti se ne sono visti
func boss_turn_began() -> void       # la pozza
func boss_attacked(hurt: PackedInt32Array, first: bool) -> void   # chiodi (primo attacco) e spine
func note(i: int) -> String
```

- [ ] **Step 1: prove,** boss senza debolezze né resistenze, Potenza 1, numeri della tabella del Task 1:
  - `Doppianana: 10 -> 15`; `Cocomerone: 20 a vita piena, 10 se ferito`; `contro chi è debole il +5 si moltiplica come il resto`
  - `un mostro da 4 colpi somma il +5 una volta sola`
  - `Boomerancia: all'inizio del giro dopo metà del danno fatto, una volta`
  - `Orbitangerino: il boss che lo colpisce perde 8, chi colpisce un altro niente, dal giro dopo niente`
  - `Uvalanga: tre acini; ogni azione di un compagno che colpisce ne scoppia uno, 4 danni; le sue no; al massimo tre per mostro`
  - `Pomodorosso: su 2000 attacchi con dado fisso fra 22% e 28%`; `la bruciatura conta per le mosse che la sfruttano`
  - `Fichiodi: solo il primo attacco del turno`; `Susinferno: 5 a turno del boss, per due turni, e rinnovarla non la raddoppia`
  - `contrattacco e All-Out: lo stesso danno con e senza frutti`
  - `la carta dice il danno che poi arriva, e "25% bruciatura"`; medusa tornata allo stadio 1: `il terzo frutto non vale`
  - `cambio con la riserva: i frutti seguono il mostro`; `il boss muore di spine o di pozza: il duello finisce bene`
  - `fruits spento, o nessun frutto: duello identico` (stesso seme, stessi eventi)
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** I danni fissi passano da `duel._damage(quanto, power_multiplier, primary_type, reach)`. `_choice_damage` e `_base_attack` usano lo stesso `bonus`. Il dado è `randf()` del gioco, uno ad attacco. Un avviso per effetto con `fruit_worked`, che la schermata mostra come `passive_worked`.
- [ ] **Step 4: prove verdi,** più `test_duel_passives`, `test_duel_moves`, `test_duel_stats`, `test_duel_swap`, `test_duel_hud` come prima. In `test_duel_hud` la nota coi frutti si legge tutta e non copre niente (`--moment=fruit3`).
- [ ] **Step 5: commit** "Frutti F1: il duello".

### Task 6: Il pannello di prova

**Files:** Create `scripts/ui/fruit_panel.gd`, `scenes/fruit_panel.tscn`; Modify `project.godot` (azione `debug_fruits`, F5), `scenes/main.tscn`, `scripts/ui/boss_duel_test.gd`

- [ ] **Step 1: prove `--only=pannello`** coi tasti veri: `parte nascosto`; `F5 lo apre, il gioco va avanti`; `1 dà la Doppianana al mostro scelto, 1 di nuovo la matura`; `E passa al mostro dopo e non apre patti`; `Q non lancia l'All-Out`; `X svuota`; `chiuso, 1-8, Q ed E fanno quello di sempre`; `su un mostro senza scheda: "arriva col prossimo passo"`; `a posti pieni: "è pieno"`; `nel Focus e nella raffica sparisce` (gruppi `HudCurtain.IN_FOCUS` e `IN_BURST`). Nel duello di prova: gli stessi tasti, e a duello aperto il frutto vale dal colpo dopo.
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** `CanvasLayer` in alto al centro, sotto l'orologio, tema di `ElectricUi`, testi da 24. Una riga per frutto: tasto, nome, frase dell'orda (nel duello quella del duello); sotto il mostro scelto e quello che ha mangiato. Legge i tasti in `_input` e li consuma solo da aperto.
- [ ] **Step 4: prove verdi; `test_focus_clean` e `test_hud_zones` come prima.**
- [ ] **Step 5: commit** "Frutti F1: il pannello di prova (F5)".

### Task 7: Le misure

**Files:** Modify `scripts/ui/autoplay*.gd` e `scripts/ui/duel_balance*.gd` (i file delle scene `test_autoplay` e `test_duel_balance`)

- [ ] **Step 1:** opzione `--fruits=furetto_mascherato:doppianana+uvalanga*,...` in tutte e due; un nome sbagliato ferma la prova, come `--squad`. In fondo la riga `FRUTTI`: battuti dagli attacchi base e dalle mosse, incastri scattati, danno agli élite per fonte.
- [ ] **Step 2:** sei partite dell'arena da 10 minuti, stesso codice e stessa squadra (furetto, medusa, colibrì), con: niente; due frutti normali a testa; tre maturi a testa. Si guarda: quota del Focus sui battuti e sul danno agli élite, incastri al minuto, tempo a campo vuoto.
- [ ] **Step 3:** `test_duel_balance -- --squad=3 --duels=60 --level=12` con e senza: giri e vittorie.
- [ ] **Step 4:** scrivere la tabella nella spec, sotto "I passi", con cosa se ne ricava per `copy_elite_share` e per F6. **I numeri di boss e orda in F1 non si toccano.**
- [ ] **Step 5: commit** "Frutti F1: quanto pesano".

### Task 8: Guardarlo, e consegnarlo

- [ ] **Step 1:** `test_fruit_attacks -- --shots=<cartella>` con `xvfb-run`: ogni frutto su ogni mostro, più sei combinazioni, in arena e di notte nella brughiera, a 20, 45 e 70 gradi. Si guardano una per una: il colpo si legge, domatore e segni a terra stanno sopra, niente "SHADER ERROR". Quello che non va si corregge prima di andare avanti.
- [ ] **Step 2:** `--tour` filmato con `--write-movie`, circa 60 secondi: i tre mostri senza niente, poi un frutto alla volta, poi le combinazioni, col nome scritto. MP4 mandato a Davide.
- [ ] **Step 3:** prove intere del pezzo e quelle vicine rilanciate; `test_shader_warmup`; il gioco si apre senza errori.
- [ ] **Step 4:** paragrafo in `CLAUDE.md`, voce nel diario, stato nella spec; commit, push, e a Davide come provarlo: scena, tasti, cosa deve vedere.

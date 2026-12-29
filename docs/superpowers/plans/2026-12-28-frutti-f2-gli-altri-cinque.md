# I frutti dell'attacco base, F2: gli altri cinque mostri — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** gli otto frutti di F1 funzionano anche su talpa, lumaca, lemure, tartaruga e tasso, ognuno col suo modo di attaccare, nell'orda e nel duello.

**Architecture:** si allarga quello che c'è, senza sistemi nuovi. Ogni mostro riceve la sua scheda (`BaseShotData`); i cinque rami di `squad.gd` che ancora emettono il colpo da soli passano da `SquadFruits`. Tre capacità nuove, tutte dati della scheda: il colpo che salta (lemure), la scia che manda pezzi in giro (lumaca), il disegno che sta in piedi e lascia una coda (talpa e lumaca).

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati `.tres` scritti da `tools/fruits.py`, fogli del forno degli effetti (`tools/vfx_fruits.py`).

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`, tabelle "L'attacco che ogni mostro ha già" e "Lo stesso frutto su mostri diversi". Piano di F1: `2026-12-28-frutti-f1-il-colpo-che-cambia.md`; scelte di F1: `2026-12-28-frutti-f1-scelte-di-claude.md`.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28 ("Approvo, costruisci"), compreso il duello come passo a parte subito dopo. Tutto di fila, un controllo indipendente alla fine.**

**Cosa potrai fare.** La stessa cosa di F1, con tutta la squadra che vuoi: in partita **F5**, poi **1-8** danno il frutto, **E** passa al mostro dopo, **X** svuota. Nessuno dirà più "arriva col prossimo passo". Vale anche nel duello di prova (tasto B).

**Cosa vedrai**

| | Oggi | Doppianana | Boomerancia | Orbitangerino | Uvalanga | Susinferno |
| --- | --- | --- | --- | --- | --- | --- |
| **Talpa** | uno spuntone sotto il nemico | due spuntoni | una fila di spuntoni corre nel terreno e torna | spuntoni in cerchio attorno a lei | da ogni spuntone ne escono tre piccoli | una cresta di pietra sempre in piedi |
| **Lumaca** | la scia di rovi | due scie affiancate | pezzi di rovo strisciano via e tornano | rovi che le girano attorno | ogni rovo che punge ne germoglia tre | un tralcio che frusta davanti |
| **Lemure** | una scintilla che salta | due scintille | rifà la strada al contrario | scintille in orbita | a ogni salto si divide in tre | un arco acceso fra lui e i nemici |
| **Tartaruga** | un morso largo | due morsi | una mascella vola, morde e rientra | mascelle che le girano attorno | tre mascelline | una mascella che non smette di masticare |
| **Tasso** | graffi rapidi | il doppio dei graffi | mezzelune che tornano | graffi in cerchio | ogni graffio ne apre tre | una lama d'ombra continua |

Cocomerone (enormi), Pomodorosso (bruciano) e Fichiodi (chiodi a terra) fanno quello che facevano in F1.

**Scelte mie, da correggere se non ti tornano:**

- **La lumaca tiene sempre la sua scia.** Agli altri, con Boomerancia o Orbitangerino, il colpo si stacca e *prende il posto* di quello da vicino. A lei no: tante sue mosse usano i rovi a terra, e senza scia non funzionerebbero più. Quindi la scia resta, e in più ogni secondo un pezzo di rovo si stacca e va a cercare un nemico. Fa male anche da ferma, che oggi non succede.
- **La seconda scia è fatta di rovi veri:** crescono, e le sue mosse li fanno crescere o li strappano insieme agli altri. Quelle mosse guardano quanto i rovi sono cresciuti in media, non quanti sono, quindi non diventano più forti.
- **La carica della talpa vale per uno spuntone solo**, quello vero; i gemelli fanno il danno normale.
- **Col raggio la talpa non esce da sotto terra:** la cresta spunta da sotto. Se la facesse uscire, resterebbe ferma lì finché ci sono nemici.
- **Il tasso con tanti graffi si sazia più in fretta**, e più è sazio meno fa danno: la fame cala con ogni nemico che finisce, gemelli compresi. Lo lascio così, perché si frena da solo.

**Non c'è:**

- gli altri 37 frutti (F3), i modelli, gli alberi;
- **il colpo che cambia aspetto nel duello.** Il progetto lo vuole e in F1 manca. Propongo di farlo subito dopo questo passo, a parte, per tutti e otto i mostri insieme: così lo guardi una volta sola.

**La domanda per te, alla fine:** ce n'è uno, dei cinque, che coi frutti non ti dà gusto?

## Global Constraints

- **Senza frutti niente cambia**, cifra per cifra, anche per questi cinque: `tools/horde_fingerprint.gd` e le prove di sempre.
- Mai un `if` sul nome di un mostro o di un frutto: le differenze sono campi di `BaseShotData`, scritti dalla tabella `SHOTS` di `tools/fruits.py`. Numeri solo nei `.tres`.
- Nessuna funzione di domanda nuova all'orda: per i salti si usa `nearest_enemy_position`, come fa già `Projectiles`.
- Le copie portano tutto, tranne quello che le ha fatte. Batteria del lemure e carica della talpa solo dal colpo originale; `brambles_maxed` una volta per gruppo, come oggi (la seconda scia è nello stesso gruppo della prima). Le copie sugli élite fanno `copy_elite_share` (0.35).
- Un mostro che colpisce sul posto e ha una strada vola *al posto* del colpo; la lumaca (`keeps_trail`) in più.
- Tutto col tempo del gioco; gruppo dei colpi già creato; peggiore dei casi sotto 3 ms a fotogramma con 300 nemici.
- Domatore e segni a terra dei colpi in arrivo si vedono sempre sopra.
- `docs/DESIGN.md` non si tocca senza il sì di Davide.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Un frutto tolto o mangiato a metà:** raffica del tasso a metà e arriva Susinferno, scia già a terra e arriva Doppianana. Quello che è in campo finisce com'era, il colpo dopo è nuovo, nessuna raffica resta bloccata. (Task 2, 4)
2. **Il lemure senza un secondo nemico a cui saltare:** la scintilla finisce, o con Boomerancia torna subito; mai due nemici che si rimbalzano la stessa scintilla per sempre. (Task 3)
3. **Le mosse della lumaca che usano i rovi** (strapparli, farli crescere, spostarli con Flotsam) con due scie: prendono tutte e due, e danno lo stesso danno che con una (`growth` è una media). (Task 4)
4. **La talpa sotto terra, in ogni stadio,** con strada, raggio e tre maturi: attacca, si sposta, la carica si spende una volta. (Task 2)
5. **Medusa, colibrì e furetto dopo le modifiche comuni:** identici a F1. (tutti)

## I file

| File | Cosa cambia |
| --- | --- |
| `scripts/resources/base_shot_data.gd`, `tools/fruits.py`, `data/base_shots/*.tres` | campi nuovi e cinque schede |
| `scripts/systems/squad.gd` | i rami CONE, ROOT, BOUNCING, CLAWS e TRAIL passano da `SquadFruits` |
| `scripts/systems/squad_fruits.gd` | cono, cerchio lontano, colpo caricato, scia |
| `scripts/systems/fruit_shots.gd`, `shot_road.gd` | salti, ritorno per la stessa strada, coda del disegno |
| `scripts/systems/fruit_beams.gd` | l'arco fra i nemici |
| `scripts/systems/combat.gd` | il colore dei rovi, e il segnale quando un pezzo di scia finisce |
| `tools/vfx_fruits.py` | nove disegni |
| `scripts/ui/fruit_attacks_test.gd`, `fruit_tour.gd`, `duel_fruits_test.gd` | prove, foto, filmato |

---

### Task 1: Le schede e i disegni

**Files:** Modify `base_shot_data.gd`, `tools/fruits.py`, `tools/vfx_fruits.py`, `fruit_shots.gd`, i cinque file in `data/monsters/`; Create `data/base_shots/{talpa_geode,lumaca_felce,lemure,tartaruga_cyborg,tasso_occhi}.tres`; Test `fruit_attacks_test.gd`

**Interfaces — Produces** (campi nuovi di `BaseShotData`; coi valori di partenza furetto, medusa e colibrì restano com'erano):

```gdscript
@export var at_target: bool = false      # sul posto è un cerchio sul nemico (spuntone, graffio), non attorno al mostro
@export var jumps: int = 0               # salta su altri nemici dopo il primo (lemure)
@export var jump_range: float = 0.0
@export var keeps_trail: bool = false    # l'attacco di sempre resta, i colpi sono in più (lumaca)
@export var every: float = 0.0           # secondi fra un colpo e l'altro; 0 = base_attack_interval
@export var power: float = 1.0           # quanto fa un colpo rispetto all'attacco di sempre
@export var beam_chains: bool = false    # il raggio va di nemico in nemico (lemure)
@export_group("Disegno")
@export var stands: bool = false         # sta in piedi a terra: non si gira verso dove va
@export var wake: int = 0                # quanti pezzi si vedono ancora dietro di lui, sempre più giù
@export var wake_gap: float = 0.0
```

| Scheda | radius | speed | reach | orbit | copy_gap | raggio: lungo, largo, giro/s | altro |
| --- | --- | --- | --- | --- | --- | --- | --- |
| talpa | 0.7 | 8 | 9 | 2.2 | 1.4 | 5, 1.0, 120° | at_target, stands, wake 4 a 0.7 |
| lumaca | 0.5 | 4 | 6 | 1.8 | 0.9 | 4, 0.6, 300° | keeps_trail, every 1.0, power 2.5, stands, wake 3 a 0.5 |
| lemure | 0.25 | 12 | 9 | 2.0 | 0.5 | 5, 0.3, 240° | flies, pierces no, jumps 2, jump_range 4, beam_chains |
| tartaruga | 1.1 | 7 | 6 | 2.6 | 1.8 | 3, 1.8, 150° | |
| tasso | 0.55 | 12 | 6 | 1.6 | 0.7 | 3.5, 0.7, 360° | at_target |

`jumps` e `jump_range` devono essere uguali a `base_attack_bounces` e `base_attack_range` del lemure: li copia `tools/fruits.py` dal file del mostro, non si riscrivono.

- [ ] **Step 1: prove `--only=ricetta`:** `tutti e otto i mostri hanno la scheda, col suo disegno e quello del raggio`; `il lemure vola già di suo, gli altri quattro no`; `i salti del lemure sono quelli dei suoi dati`; per ognuno dei cinque `una strada lo fa volare`.
- [ ] **Step 2: lanciarle:** falliscono, le schede non ci sono.
- [ ] **Step 3: scrivere campi e tabelle;** `python3 tools/fruits.py`, poi `--check` dice 0 file da cambiare.
- [ ] **Step 4: i disegni** in `tools/vfx_fruits.py`. In volo: `fruit_spike` (spuntone che spunta e ricade, `stands`), `fruit_vine` (ricciolo di rovo, `stands`), `fruit_jaw` (mascella di lato che si apre e si chiude), `fruit_crescent` (mezzaluna di tre graffi); il lemure usa `bolt`. Raggi: `fruit_ray_stone`, `fruit_ray_vine`, `fruit_ray_arc`, `fruit_ray_teeth`, `fruit_ray_shadow`. Regola di F1: niente bagliori, colore dalla riga dell'elemento. In `FruitShots._draw_all`, chi `stands` si disegna dritto coi piedi a terra; `wake` ridisegna il colpo `wake` volte più indietro sulla strada fatta (mai prima di dov'è partito), ogni volta un fotogramma più avanti nella ricaduta.
- [ ] **Step 5: anteprime guardate** (`python3 tools/vfx_bake.py --preview <cartella>`), import, prove verdi; `test_shader_warmup` come prima.
- [ ] **Step 6: commit** "Frutti F2: le schede e i disegni dei cinque".

### Task 2: Talpa, tartaruga e tasso

**Files:** Modify `squad.gd` (rami CONE, ROOT, CLAWS, `_fire_spike`, `_repeat_hit`), `squad_fruits.gd`, `fruit_shots.gd`

**Interfaces — Consumes:** `at_target`. **Produces:**

```gdscript
# SquadFruits: boost e wider valgono solo per il colpo originale (la carica della talpa)
func fire_area(i: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, boost: float = 1.0, wider: float = 1.0) -> bool
# FruitShots.Volley
var boost: float = 1.0
```

- [ ] **Step 1: prove `--only=mostri`,** oltre a quelle di F1:
  - senza frutti: `spuntone, morso e graffi: stessa forma, misura e danno di sempre` per i tre
  - talpa: Doppianana `due spuntoni, 1.4 uno dall'altro, col bersaglio in mezzo`; Cocomerone `raggio 2.0, danno doppio`; Boomerancia `nessuno spuntone sul posto, una fila che parte da lei verso il nemico`; `con la carica piena l'originale fa 3 volte il danno ed è più largo della metà, il gemello no, e la carica torna a zero`; `sotto terra, senza raggio, esce per colpire come sempre`; `sotto terra col raggio resta sotto e si sposta ancora`
  - tartaruga: Doppianana `due morsi, il secondo 0.18 s dopo e più lungo (1.35)`; Cocomerone `lungo 3.75, largo 225 gradi`; mai oltre 300 gradi, nemmeno maturo; Boomerancia `la mascella trapassa e torna`
  - tasso: Doppianana `otto graffi per raffica, a coppie`; Cocomerone `raggio 1.2`; Orbitangerino `quattro giri di graffi, uno per colpo della raffica`; `Susinferno mangiato a metà raffica: la raffica finisce lì, e tolto il frutto i graffi ripartono`
  - tutti e tre: `con una strada attacca anche un nemico più lontano di prima`; `le copie su un élite fanno 0.35`; Fichiodi sul posto `un chiodo nel punto colpito` (non tre attorno, che restano della medusa)
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** Per chi è `at_target` la misura cresce di `size` (la medusa resta a `long`) e le copie stanno di lato rispetto alla direzione mostro-bersaglio. Per il cono: lunghezza per `long`, angolo per `long` fino a 300, le copie in ritardo come le onde. `Late` tiene forma e punto lontano contato dal mostro, così un morso in ritardo parte da dov'è adesso. `hold_beam` azzera `_hits_left[i]` (è anche la piccolezza di F1 sul colibrì). La carica della talpa si spende nel colpo che conta come attacco, raggio compreso.
- [ ] **Step 4: prove verdi,** più `test_line_talpa`, `test_line_tartaruga`, `test_line_tasso`, `test_base_attacks_lines` e il gruppo `mostri` di F1.
- [ ] **Step 5: commit** "Frutti F2: talpa, tartaruga e tasso".

### Task 3: Il lemure

**Files:** Modify `squad.gd` (ramo BOUNCING), `squad_fruits.gd`, `fruit_shots.gd`, `shot_road.gd`, `fruit_beams.gd`

**Interfaces — Produces:**

```gdscript
# ShotRoad: tocca places uno dopo l'altro e poi va dal mostro (l'ultimo pezzo è HOME)
static func back_through(from: Vector2, places: PackedVector2Array, shot: BaseShotData) -> ShotRoad
# FruitShots
@export var horde: Horde                 # solo per nearest_enemy_position; dato in main.tscn
class Shot: var jumps_left: int; var stops: PackedVector2Array   # i nemici da cui è passato
```

- [ ] **Step 1: prove `--only=mostri`:**
  - senza frutti `parte da Projectiles, coi suoi due salti, come sempre`
  - Pomodorosso da solo: `prende tre nemici in fila di salti, e tutti e tre bruciano`; `non torna su chi ha appena preso`; `con un nemico solo si ferma lì`; `due nemici soli: al massimo tre colpi in tutto`
  - Doppianana: `due scintille; con abbastanza nemici attorno, dopo il primo salto vanno da due nemici diversi` (la copia cerca da un punto spostato di lato)
  - Boomerancia: `finiti i salti ripassa dai nemici in ordine contrario e torna al lemure`; `con un nemico solo torna subito`
  - Orbitangerino: `gira, e chi tocca diventa il primo salto`
  - Uvalanga: `si divide a ogni nemico toccato, tre volte in tutto; gli acini saltano ma non si dividono`
  - Susinferno: `l'arco va dal lemure al nemico più vicino e poi agli altri due, e li segue se si muovono`; con Orbitangerino `è un cerchio`, con Boomerancia `si chiude su di lui`
  - `la batteria sale di 1 ad attacco anche con quattro scintille, e col raggio di 1 ogni intervallo`
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** In `on_fruit_struck`, se restano salti: la strada diventa un OUT nuovo verso il nemico trovato, `touched` tiene solo l'ultimo preso, `split` torna falso. Finiti i salti (o i nemici) con un BACK davanti: `back_through`. L'arco si rifà a ogni scatto con la stessa domanda, dal punto appena raggiunto. `_charge_battery` si chiama nel conteggio di `hold_beam`, solo se `battery_sparks > 0`.
- [ ] **Step 4: prove verdi,** più `test_line_lemure`, `test_projectiles` (che non si rompa) e i gruppi `volo` e `raggio` di F1.
- [ ] **Step 5: commit** "Frutti F2: il lemure".

### Task 4: La lumaca

**Files:** Modify `squad.gd` (ramo TRAIL, `_update_trail`), `squad_fruits.gd`, `combat.gd`, `scenes/main.tscn`

**Interfaces — Produces:**

```gdscript
# SquadFruits
func lay_trail(i: int, from: Vector2, to: Vector2, width: float, sting: float, seconds: float) -> bool   # falso = senza frutti
func throw_from_trail(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> void   # i pezzi in più, uno ogni shot.every
# CombatSystem
signal fruit_area_ended(attack: AttackInfo, a: Vector2, b: Vector2)   # -> FruitShots: il rovo è finito, lascia il chiodo
```

- [ ] **Step 1: prove `--only=mostri`:**
  - senza frutti: `la scia posa gli stessi pezzi di sempre`
  - Doppianana: `due scie, 0.9 una dall'altra, tutte e due crescono e pungono`; `brambles_maxed arriva una volta per gruppo, non due`; `Unfurl strappa tutte e due e fa lo stesso danno che con una`; `con Frond Fan e Flotsam si comportano come rovi veri`
  - Cocomerone: `larga il doppio, danno doppio, punge ogni 0.75 s`
  - Boomerancia e Orbitangerino: `la scia resta`; `ogni secondo un pezzo di rovo parte, anche da ferma, solo se c'è un nemico a tiro, e fa 2,5 volte una puntura`
  - Uvalanga: `ogni pezzo di scia che punge germoglia tre pezzetti, una volta sola`
  - Pomodorosso: `chi è punto brucia, e i rovi hanno il colore del fuoco`; Fichiodi: `quando un pezzo di scia sparisce resta un chiodo`
  - Susinferno: `il tralcio è acceso mentre la scia continua`
  - Doppianana mangiata con una scia già a terra: `quella vecchia resta singola`
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** Ogni pezzo di scia porta un `Trace` con un `Volley` suo, il cui attacco è una copia senza `Trace` (così non si tengono a vicenda in memoria). La seconda scia passa dallo stesso `trail_dropped`, spostata di lato: `on_trail_dropped` la mette da sé nel gruppo di quel mostro. Il colore dei rovi passa da `trace.tint` come `AttackEffects.color_of`.
- [ ] **Step 4: prove verdi,** più `test_line_lumaca`, `test_moves_nature_tentacles`, `test_mixed_moves -- --only=radice,onda`, `test_passives_horde`.
- [ ] **Step 5: commit** "Frutti F2: la lumaca".

### Task 5: Tutte le combinazioni, il duello, il peso

- [ ] **Step 1:** `--only=tutte` passa a otto mostri (`--part=1/24` … `24/24`), stessi controlli di F1, negli stadi 1 e 3 per la talpa. Verde.
- [ ] **Step 2:** `test_duel_fruits`: per ognuno dei cinque, gli otto effetti danno il numero scritto sulla carta; il tasso (più colpi) tira il 25% una volta e somma il +5 una volta; tacche della linea e scariche come senza frutti. `test_duel_hud -- --only=fruits` coi cinque.
- [ ] **Step 3:** `--only=peso` coi quattro mostri peggiori maturi e 300 nemici: sotto 3 ms; se no si toccano passo delle domande e `pool_size`, e si riscrive qui quanto è venuto.
- [ ] **Step 4:** due partite automatiche dell'arena e una della brughiera con talpa, lumaca, lemure, tasso (tre maturi a testa) e una senza; `test_duel_balance` con e senza. Numeri nella tabella della spec. **Boss e orda non si toccano.**
- [ ] **Step 5:** `tools/horde_fingerprint.gd` qui e su una copia importata di `origin/main`: cinque righe uguali.
- [ ] **Step 6:** la piccolezza di F1 sui colpi in aria quando si ricomincia: `FruitShots._exit_tree` chiama `clear()`; prova `ricominciando non resta niente in volo`. Le altre restano rimandate.
- [ ] **Step 7: commit** "Frutti F2: combinazioni, duello e misure".

### Task 6: Guardarlo, e consegnarlo

- [ ] **Step 1:** `test_fruit_tour` con la squadra a scelta (`--squad=talpa_geode,lumaca_felce,...`): foto di ogni frutto su ognuno dei cinque e di sei combinazioni, in arena e di notte nella brughiera, a 20, 45 e 70 gradi. Si guardano tutte: si capisce chi attacca e cosa ha mangiato, il domatore si vede, niente "SHADER ERROR". Si corregge prima di andare avanti.
- [ ] **Step 2:** filmato di circa 80 secondi, MP4 a Davide.
- [ ] **Step 3:** revisione indipendente di tutto il passo; un giro solo di correzioni, ognuna con la sua prova.
- [ ] **Step 4:** `CLAUDE.md`, diario, spec, documento delle scelte; commit, push, e a Davide come provarlo.

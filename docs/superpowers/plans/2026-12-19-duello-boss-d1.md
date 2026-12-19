# Duello col boss, passo D1 (prova del cuore) — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una scena di prova giocabile del duello a turni col boss (turni, mosse come danno ed elemento, 4 attacchi del boss, schivata e parata a tempo, vittoria e sconfitta), perché Davide dica se il tasto a tempo diverte.

**Architecture:** un sistema nuovo, `DuelSystem`, tiene tutte le regole e un orologio suo (tempo vero, mai `Engine.time_scale`); non disegna niente e parla solo con segnali. Due viste lo ascoltano: `DuelStage` (sprite e anelli nel mondo 3D, camera fissa) e `DuelHud` (barre, lista, scritte, tasti). La squadra arriva come "fotografia" (`DuelSetup`), per ora scritta a mano in un file di dati.

**Tech Stack:** Godot 4.7, GDScript tipizzato, scene `.tscn` scritte a mano, dati `.tres`.

**Spec:** `docs/PIANO_BOSS.md` (questo piano copre solo il passo D1 della sezione 10; D2-D6 avranno il loro piano dopo il giudizio di Davide su D1).

## Global Constraints

- Regole di `CLAUDE.md`: numeri solo nei `.tres`; un sistema per file; i sistemi si parlano con segnali; GDScript tipizzato, nomi in inglese, commenti brevi in italiano; niente billboard (direzione degli sprite da `CameraConfig.sprite_basis`); mai `Engine.time_scale`.
- Non si tocca `docs/DESIGN.md` (passo D6) né la partita (`scenes/main.tscn`, `run.gd`: passo D5).
- Fuori da D1: Squilibrio, a terra, All-Out, segni, reazioni, contrattacco, famiglie delle mosse, shader della corruzione, disegni delle mosse. In D1 ogni mossa è "danno + elemento".
- Una mossa costa 25 Focus; l'attacco base è gratis. Debolezza ×1,5 e resistenza ×0,5 vengono da `data/types/chart.tres`.
- Tasti: Spazio = parata, Shift = schivata; W/S + Invio oppure 1-5 per scegliere; R ricomincia.
- Verifica: `tools/godot.sh --headless --path . --import` senza errori, poi la prova automatica.
- Commit in italiano con le due righe finali della sessione (`Co-Authored-By`, `Claude-Session`).

## Review Focus

1. Tasto tenuto premuto: la ripetizione automatica della tastiera non deve contare come una seconda pressione (una pressione = un tentativo).
2. Parata e schivata premute nello stesso fotogramma: vale la prima, la seconda non tocca il colpo dopo se il suo anello non è ancora a schermo.
3. Un mostro con meno di 4 mosse, o con zero mosse: la lista mostra solo quello che c'è, senza errori.
4. Focus esattamente uguale al costo: la mossa si può usare.
5. Tasti nel turno sbagliato (scelta durante il turno del boss, difesa durante il proprio): ignorati.
6. Colpo che chiude il duello a metà di una serie: boss a zero dopo il primo mostro (gli altri non agiscono, il boss non attacca); domatore a zero al primo di tre colpi (gli altri saltano).

## File

| File | Cosa fa |
|---|---|
| `scripts/resources/duel_config.gd` | `DuelConfig`: tutti i numeri del duello |
| `scripts/resources/boss_attack_data.gd` | `BossAttackData`: un attacco del boss |
| `scripts/resources/boss_data.gd` | `BossData`: il boss |
| `scripts/resources/duel_fighter.gd` | `DuelFighter`: un mostro della squadra nel duello |
| `scripts/resources/duel_setup.gd` | `DuelSetup`: la fotografia della squadra |
| `data/config/duel.tres` | i numeri |
| `data/bosses/rampasso.tres`, `data/bosses/attacks/*.tres` | il boss di prova e i suoi 4 attacchi |
| `data/duel/prova_squadra.tres` | squadra fissa della prova |
| `scripts/systems/duel.gd` | `DuelSystem`: regole e orologio |
| `scripts/ui/duel_stage.gd` | `DuelStage`: sprite, anelli, piccoli movimenti |
| `scripts/ui/duel_hud.gd` | `DuelHud`: barre, lista, scritte, tasti |
| `scenes/boss_duel.tscn` | il duello (sistema + viste + `Sounds`), con i collegamenti |
| `scenes/tests/test_boss_duel.tscn`, `scripts/ui/boss_duel_test.gd` | la prova: giocabile, e automatica con `--check` |
| `scripts/systems/sounds.gd` (modifica) | tre funzioni `on_duel_*` che riusano suoni esistenti |
| `project.godot` (modifica) | azioni `duel_parry` (Spazio) e `duel_dodge` (Shift) |

Comando della prova automatica, usato in tutti i compiti:

```bash
tools/godot.sh --headless --path . res://scenes/tests/test_boss_duel.tscn -- --check --quit-at-end
```

Riga finale attesa: `Duello col boss: tutto come previsto (N controlli).` Ogni controllo scrive `[ok]` o `[NO]`; con un `[NO]` la riga finale elenca cosa non va e il processo esce con codice 1.

---

### Task 1: Dati e turno del giocatore

**Files:**
- Create: i cinque file di `scripts/resources/`, `data/config/duel.tres`, `data/bosses/rampasso.tres`, `data/bosses/attacks/{zampata,morsi,finta,vampata}.tres`, `data/duel/prova_squadra.tres`, `scripts/systems/duel.gd`
- Test: `scripts/ui/boss_duel_test.gd`, `scenes/tests/test_boss_duel.tscn` (per ora solo un nodo `DuelSystem` e lo script di prova)

**Interfaces — Produces:**

```gdscript
class_name DuelConfig extends Resource
@export var focus_max: float            # 100
@export var move_focus_cost: float      # 25
@export var focus_per_turn: float       # 10
@export var focus_per_parry: float      # 8
@export var base_attack_damage: float   # 10
@export var strike_damage: float        # 30
@export var entry_min_hp_fraction: float  # 0.5
@export var action_seconds: float       # 0.8  durata di un'azione della squadra
@export var parry_window_seconds: float # 0.12
@export var dodge_window_seconds: float # 0.35
@export var late_grace_seconds: float   # 0.05
@export var attacks_per_turn: int       # 2
@export var attacks_low_hp: int         # 3
@export var low_hp_fraction: float      # 0.5
@export var attack_gap_seconds: float   # 0.9  pausa fra un attacco e l'altro

class_name BossAttackData extends Resource
@export var display_name: String
@export var type: TypeData               # solo colore e suono
@export var damage_per_hit: float
@export var hit_delays: PackedFloat32Array  # secondi dall'inizio dell'attacco (il primo) o dal colpo prima
@export var ring_seconds: float          # quanto ci mette l'anello a stringersi

class_name BossData extends Resource
@export var display_name: String
@export var monster: MonsterData
@export_range(1, 3) var stage: int = 3
@export var types: Array[TypeData]
@export var max_hp: float
@export var sprite_size: float
@export var attacks: Array[BossAttackData]

class_name DuelFighter extends Resource
@export var monster: MonsterData
@export_range(1, 3) var stage: int = 1
@export var power_multiplier: float = 1.0
@export var moves: Array[TechniqueData]

class_name DuelSetup extends Resource
@export var fighters: Array[DuelFighter]
@export var tamer_hp: int
@export var tamer_max_hp: int
@export var focus: float

class_name DuelSystem extends Node
enum Side { PLAYER, BOSS }
enum Defense { PARRIED, DODGED, TAKEN }
@export var config: DuelConfig
@export var chart: TypeChart
@export var boss: BossData
signal duel_started(setup: DuelSetup, boss: BossData)
signal turn_changed(side: Side, round: int)          # round parte da 1
## choice 0 = attacco base, 1..N = mosse del mostro
signal choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray)
signal action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int)
signal boss_hp_changed(hp: int, max_hp: int)
signal tamer_hp_changed(hp: int, max_hp: int)
signal focus_changed(focus: float, maximum: float)
signal duel_ended(won: bool)
func start(setup: DuelSetup) -> void
func advance(delta: float) -> void      # _process chiama advance(delta); le prove la chiamano a mano
func on_action_chosen(choice: int) -> void
```

Regole fissate qui:
- Danno = `roundi(base * power_multiplier * m)`, con base = `base_attack_damage` o `strike_damage`, `m` = `chart.weakness_multiplier` se `chart.matchup(elemento, boss.types) > 0`, `chart.resistance_multiplier` se `< 0`, altrimenti 1. L'elemento dell'attacco base è `monster.primary_type`; quello di una mossa è `move.type`.
- Entrata: vita del domatore = `max(setup.tamer_hp, ceil(tamer_max_hp * entry_min_hp_fraction))`.
- Turno del giocatore: i mostri agiscono nell'ordine di `fighters`; dopo una scelta valida passano `action_seconds`, poi tocca al prossimo; dopo il terzo, turno del boss. All'inizio di ogni turno del giocatore dal secondo in poi: Focus + `focus_per_turn` (mai oltre `focus_max`).
- Una scelta non valida (indice fuori lista, Focus insufficiente, non è il momento) non fa niente.
- In questo compito il turno del boss è vuoto: passa subito al giro dopo.

**Dati:**
- `rampasso.tres`: "Rampasso corrotto", `monster` = `data/monsters/tasso_occhi.tres`, stadio 3, tipi Corruzione + Fuoco, `max_hp` 450, `sprite_size` 3.2, attacchi nell'ordine sotto.
- Attacchi: `zampata` "Zampata" (Corruzione, 14, ritardi `[1.0]`, anello 0.9); `morsi` "Morsi a raffica" (Corruzione, 5, `[0.9, 0.5, 0.5]`, 0.8); `finta` "Finta" (Fuoco, 5, `[0.8, 0.4, 1.1]`, 0.7); `vampata` "Vampata" (Fuoco, 7, `[0.6, 0.35]`, 0.45).
- `prova_squadra.tres`: vita 100/100, Focus 100; medusa stadio 2 (`power_multiplier` 1.02, mosse `water/water_jet`, `water/ripple`, `signatures/transfix`); furetto stadio 2 (1.2, `fire/flame_lance`, `fire/flare`, `signatures/fleche`); tartaruga stadio 2 (1.68, `metal/can_opener`, `metal/railshot`). La tartaruga ha due mosse apposta (Review Focus 3).

- [ ] **Step 1: scrivi i controlli (falliscono).** In `boss_duel_test.gd`, con `--check`: processo del sistema spento, si avanza con `advance`. Controlli:
  - dati: 4 attacchi, somma dei ritardi > 0 per ognuno, tipi del boss = 2;
  - all'avvio: `turn_changed(PLAYER, 1)`, `choices_offered` per il mostro 0 con 4 voci (base + 3), costi `[0, 25, 25, 25]`, danni `[15, 46, 46, 46]`, confronti tutti `+1`;
  - mossa della medusa: `action_resolved(0, 1, Acqua, 46, 1)`, boss a 404, Focus a 75;
  - dopo `action_seconds`: offerte al mostro 1 con danni `[12, 36, 36, 36]`, confronti `0`; mostro 2 con 3 voci, danni `[8, 25, 25]`, confronti `-1`;
  - Focus a 25 dopo tre mosse; al giro 2 è 35; con Focus 25 esatto la mossa è `affordable` e parte (Review Focus 4); con Focus 20 la voce è non `affordable` e `on_action_chosen(1)` non cambia vita né Focus;
  - indice 9 e scelta durante l'attesa di `action_seconds`: ignorati;
  - `setup` con vita 30/100: si parte da 50;
  - squadra con un mostro senza mosse: offerta con la sola voce base, nessun errore (Review Focus 3);
  - boss con `max_hp` 40 (copia del dato fatta dalla prova): dopo la mossa del mostro 0 parte `duel_ended(true)`, nessuna offerta al mostro 1 (Review Focus 6).
- [ ] **Step 2: lancia il comando della prova.** Atteso: errori di script o `[NO]`.
- [ ] **Step 3: scrivi risorse, dati e `DuelSystem` (solo turno del giocatore).**
- [ ] **Step 4: `--import` e prova.** Atteso: nessun errore, riga finale "tutto come previsto".
- [ ] **Step 5: commit** — "Duello col boss D1: dati e turno del giocatore".

### Task 2: Turno del boss e tasto a tempo

**Files:**
- Modify: `scripts/systems/duel.gd`, `scripts/ui/boss_duel_test.gd`

**Interfaces — Produces (aggiunte a `DuelSystem`):**

```gdscript
signal boss_attack_started(attack: BossAttackData, index: int)   # index = quale attacco del turno, da 0
signal hit_incoming(hit: int, seconds: float, color: Color)      # parte quando l'anello compare; seconds = quanto manca al colpo
signal hit_resolved(hit: int, result: Defense, damage: int)
func on_parry_pressed() -> void
func on_dodge_pressed() -> void
```

Regole fissate qui:
- Gli attacchi si prendono in ordine da `boss.attacks`, a giro, continuando da un turno all'altro (niente caso: i ritmi si imparano).
- Quanti per turno: `attacks_low_hp` se la vita del boss è ≤ `low_hp_fraction` del massimo all'inizio del suo turno, altrimenti `attacks_per_turn`. Fra un attacco e l'altro, e prima del ritorno al giocatore, `attack_gap_seconds`.
- L'anello del colpo k compare `ring_seconds` prima dell'impatto (o all'inizio dell'attacco, se manca meno): in quel momento parte `hit_incoming`.
- Una pressione vale per il primo colpo dell'attacco non ancora "giocato" il cui anello è a schermo; se non ce n'è, non conta. Detto `t` il tempo che manca all'impatto: parata riuscita se `-late_grace ≤ t ≤ parry_window`; schivata riuscita se `-late_grace ≤ t ≤ dodge_window`. Riuscita: `hit_resolved` subito, danno 0 (parata: Focus + `focus_per_parry`). Fuori finestra: il colpo è "giocato" e all'impatto fa danno pieno (`TAKEN`).
- Un colpo mai giocato fa `TAKEN` a `impatto + late_grace`.
- Danno preso = `roundi(damage_per_hit)`. Domatore a zero: `duel_ended(false)` subito, i colpi che restano saltano.
- Finito il duello, `advance` e le pressioni non fanno più niente.

- [ ] **Step 1: scrivi i controlli (falliscono).**
  - dopo tre azioni parte `turn_changed(BOSS, 1)` e `boss_attack_started(Zampata, 0)`; `hit_incoming(0, 0.9, …)` arriva a 0,1 s dall'inizio dell'attacco;
  - parata a `t = 0.10`: `PARRIED`, danno 0, Focus + 8; parata a `t = 0.30`: nessun esito subito, poi `TAKEN` 14 all'impatto; schivata a `t = 0.30`: `DODGED`, Focus invariato; schivata a `t = 0.50`: `TAKEN` 14;
  - nessuna pressione: `TAKEN` 14 a `impatto + 0.05`;
  - pressione prima che l'anello compaia: ignorata, e la parata giusta dopo riesce;
  - due pressioni sullo stesso colpo (Review Focus 1 e 2): la seconda non cambia l'esito e non tocca il colpo dopo se il suo anello non è a schermo;
  - "Morsi a raffica": tre parate giuste → tre `PARRIED`, Focus + 24;
  - turno intero: due attacchi (Zampata, Morsi), poi `turn_changed(PLAYER, 2)` con Focus + 10; il turno dopo parte da Finta;
  - boss a metà vita o meno: tre attacchi nel turno;
  - pressioni di difesa durante il turno del giocatore e scelte durante il turno del boss: ignorate (Review Focus 5);
  - domatore con 5 di vita contro "Morsi": `duel_ended(false)` al primo colpo, nessun `hit_resolved` per gli altri due (Review Focus 6);
  - tre partite intere giocate dal controllo con la regola "mossa se il Focus basta, altrimenti base": chi para sempre a `t = 0.05` vince; chi schiva sempre a `t = 0.20` vince in non più di 10 giri e in più giri di chi para; chi non preme mai perde.
- [ ] **Step 2: lancia la prova.** Atteso: `[NO]` sui controlli nuovi.
- [ ] **Step 3: scrivi il turno del boss in `duel.gd`.**
- [ ] **Step 4: prova.** Atteso: "tutto come previsto".
- [ ] **Step 5: commit** — "Duello col boss D1: turno del boss, schivata e parata a tempo".

### Task 3: Scena giocabile (viste, tasti, suoni)

**Files:**
- Create: `scripts/ui/duel_stage.gd`, `scripts/ui/duel_hud.gd`, `scenes/boss_duel.tscn`
- Modify: `scenes/tests/test_boss_duel.tscn` (istanzia `boss_duel.tscn`), `scripts/ui/boss_duel_test.gd`, `scripts/systems/sounds.gd`, `project.godot`

**Interfaces:**
- Consumes: tutti i segnali di `DuelSystem` dei compiti 1 e 2.
- Produces:

```gdscript
class_name DuelHud extends Control
signal action_chosen(choice: int)
signal parry_pressed
signal dodge_pressed
signal restart_requested
# funzioni on_* per ogni segnale di DuelSystem che mostra

class_name DuelStage extends Node3D
# funzioni on_duel_started, on_choices_offered, on_action_resolved, on_boss_attack_started,
# on_hit_incoming, on_hit_resolved, on_duel_ended

# in SoundSystem:
func on_duel_action_resolved(_fighter: int, _choice: int, element: TypeData, _damage: int, matchup: int) -> void
func on_duel_hit_incoming(_hit: int, _seconds: float, _color: Color) -> void
func on_duel_hit_resolved(_hit: int, result: int, _damage: int) -> void
```

Cosa si vede (grafica minima, tutto segnaposto):
- **Stage:** camera fissa di lato e un po' dall'alto; terreno scuro; a sinistra il domatore (capsula bianca) e davanti a lui i tre mostri in colonna, a destra il boss, grande. Sprite = quad con la texture dello stadio (`MonsterData.sprite_at(stage)`), girati una volta con `CameraConfig.sprite_basis(inclinazione, 0)`, specchiati perché squadra e boss si guardino (`sprite_faces_right`). Il boss è tinto di viola (lo shader della corruzione arriva in D4). Il mostro di turno fa un passo avanti; chi colpisce scatta verso il boss e torna; il boss lampeggia quando è colpito, il domatore quando prende danno. **Anello:** per ogni `hit_incoming` un anello a terra attorno al domatore, del colore dell'attacco, che si stringe in `seconds` fino a un anello fisso bianco; all'esito sparisce con un lampo (oro = parata, bianco = schivata, rosso = preso).
- **Hud** (ornamenti di `OrnateUi`): in alto nome, icone dei due elementi e vita del boss; in basso a sinistra la lista del mostro di turno (tasto, nome, elemento, costo, danno, e "DEBOLE!" o "resiste"), con le voci che non ci si può permettere in grigio; in basso a destra vita del domatore e Focus; al centro il nome dell'attacco del boss, le scritte degli esiti ("PARATA!", "SCHIVATA", numero del danno) e i numeri di danno sul boss; in basso una riga di aiuto con i tasti; alla fine "VITTORIA" o "SCONFITTA" e "R per ricominciare".
- **Tasti** (li legge l'Hud in `_unhandled_input`, ignorando `event.is_echo()`): `move_up`/`move_down` muovono il cursore, `focus_accept` conferma, `pick_1`…`pick_5` scelgono subito la voce 0…4, `duel_parry`, `duel_dodge`, `restart_run`.
- **Suoni** (riuso, nessun file nuovo): azione della squadra → suono dell'elemento (come `on_technique_launched`) più `hit_weak` o `hit`; anello che compare → `menu_move`; parata → `technique_queued`; schivata → `menu_switch`; colpo preso → `tamer_hurt`.

`boss_duel_test.gd` senza opzioni carica `prova_squadra.tres` e chiama `start`; `restart_requested` ricarica la scena. Opzione `--bot=parry|dodge|none`: gioca da sola a velocità vera (per i video).

- [ ] **Step 1: aggiungi i controlli (falliscono).** Con `--check`, dopo quelli di prima, sulla scena intera: la scena parte senza errori; un `InputEventAction` `pick_2` premuto arriva al sistema (`action_resolved` con scelta 1); lo stesso evento con `echo` vero non fa niente; `duel_parry` nel turno del boss arriva al sistema; a duello finito `restart_run` emette `restart_requested`.
- [ ] **Step 2: lancia la prova.** Atteso: `[NO]` sui controlli nuovi.
- [ ] **Step 3: scrivi viste, scena, tasti e suoni.**
- [ ] **Step 4: `--import` e prova.** Atteso: "tutto come previsto", nessun errore nell'Output.
- [ ] **Step 5: guarda le immagini.** Con `xvfb-run` e `--bot=parry`, salva fotogrammi di: turno del giocatore con la lista, anello che si stringe, parata, colpo preso, vittoria. Controlla che si legga tutto e che i mostri guardino il boss.
- [ ] **Step 6: commit** — "Duello col boss D1: scena giocabile".

### Task 4: Chiusura del passo

**Files:**
- Modify: `docs/DIARIO.md`, `CLAUDE.md` (solo l'elenco dei sistemi e delle cartelle: `duel`, `data/bosses/`, `data/duel/`)

- [ ] **Step 1:** tutte le scene (`scenes/main.tscn` e `scenes/tests/*.tscn`) partono ancora senza errori di script (`--quit-after 60` in headless su ognuna).
- [ ] **Step 2:** video di una partita del bot che para e di una del bot che non preme (Movie Maker, come per `test_sounds_video`), da mandare a Davide.
- [ ] **Step 3:** voce nel diario (cosa c'è, cosa è segnaposto, cosa resta aperto) e aggiornamento di `CLAUDE.md`.
- [ ] **Step 4: commit e push**, pull request in bozza aggiornata con "Come provarlo": scena `scenes/tests/test_boss_duel.tscn`, tasti, cosa si deve vedere.

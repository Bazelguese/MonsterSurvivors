# Il legame, passo B1: "Passo a due" nella partita. Piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nella brughiera, dal Focus, si lancia il primo colpo di coppia: domatore e furetto, con la sua scena e i suoi tre gradi, sbloccati con un tasto di prova.

**Architecture:** il colpo non entra nella coda della Squadra, che ragiona per numeri di mossa con prezzi, gemme e ricariche: lo tiene a parte `PairStrikes`, che lo fa partire **quando la raffica è finita**. La lista del Focus gli riserva un posto in coda e lo mette in fondo. La scena è `PairScene`, fatta come `EvolutionScene` (stessi agganci di telecamera, compagni, interfaccia); il danno va all'orda coi segnali di sempre.

**Tech Stack:** Godot 4.7, GDScript tipizzato; forni Python per movimenti, effetti e suoni.

**Spec:** `docs/superpowers/specs/2026-12-28-legame-colpi-di-coppia-design.md`, sezioni 3 ("Nella partita"), 4, 5, 7.

## In parole semplici (per Davide)

**Stato: da approvare.**

1. In brughiera premi **Maiusc+F8** (prova): il furetto prende il grado 1, poi il 2, poi il 3. Al grado 3, ripremerlo ridà gli usi.
2. Apri il Focus sul furetto. In fondo alle sue mosse c'è **Passo a due**, tasto **V**, diverso dalle altre e senza prezzo.
3. Miri: a terra vedi una X col cerchio in mezzo, e quanti nemici prende. Clic.
4. Va in coda all'ultimo posto; dopo non si aggiunge altro. Col clic destro lo togli.
5. Chiudi il Focus. Partono prima le altre mosse, poi la scena: vi incrociate di corsa, vi fermate di spalle, silenzio, i due tagli si accendono e i nemici cadono al rallentatore.
6. Grado 2: i tagli restano a terra e bruciano. Grado 3: due usi, e alla fine vi voltate e gli fai un cenno.

**Scelte mie, da correggere se non ti tornano:**

- **La X è girata a metà** fra te e il punto mirato, così la corsa si vede sempre di fianco.
- **I nemici si vedono cadere dentro la scena**, al rallentatore. Il resto del gioco è fermo e nessuno ti può colpire.
- **Se in coda c'è solo lui**, parte appena chiudi il Focus.
- **Il fuoco a terra del grado 2** fa mezzo attacco base al secondo.
- **Spento** in arena, canyon, bosco e partenza da soli.

**Non c'è ancora:** il duello (B2), i punti e il salvataggio (B3).

**La domanda per te, alla fine:** la scena è bella? Hai voglia di rilanciarlo?

## Global Constraints

- Numeri dalla spec: mira entro **10**; due strisce **larghe 2, lunghe 10**; cerchio di raggio **3** con danno **doppio** e bruciatura; **4×** attacco base per striscia; grado 2 = fuoco a terra **4 s**; usi **1, 1, 2**; scena **3-4 s**, si salta con Invio.
- Non costa Focus, niente ricarica. Non lega né spezza, non carica l'All-Out, niente carattere, gemme, bonus di classe, carte sulle mosse, cimeli, passive. Debolezze, stati, reazioni, knockdown sì.
- Saltata o guardata: stessi danni, stessi posti alla fine.
- Il domatore non vola. La corsa è solo da vedere: la posizione vera di domatore e mostro non cambia.
- Numeri in `.tres`, segnali fra sistemi, mai `Engine.time_scale`, mai un `if` sul nome di mostro o colpo.
- Con `PairStrikes.enabled` spento, o senza il nodo, tutto è come oggi: `tools/horde_fingerprint.gd` dà le stesse cinque righe IMPRONTA di `origin/main`.
- Prove con `tools/godot.sh --headless --path . --fixed-fps 60 res://scenes/tests/<scena>.tscn -- --quit-at-end`; si legge l'ultima riga ("0 sbagliati"), che comprende il controllo di `ScriptErrors`. Shader e foto con `xvfb-run`.

## Review Focus

1. **Il furetto va a terra** (o è cambiato con la riserva) dopo che il colpo è in coda: niente scena, uso restituito, il Focus si riapre. → Compito 2.
2. **Q, Spazio, Esc o M premuti nel mezzo secondo fra l'ultima mossa e la scena**: non si apre niente e la scena parte. → Compito 6.
3. **L'ultima mossa fa salire di livello, evolvere, o riempie la barra del gigante**: prima la scena, poi la schermata o la caduta, e non si perde niente. → Compito 6.
4. **Mira contro il bordo, una costruzione o una collina**: l'incrocio resta dentro la mappa e la telecamera vede tutti e due. → Compiti 3 e 5.
5. **Due mostri della stessa linea in squadra**: gli usi sono in comune e il colpo parte da quello scelto. → Compito 2.

---

### Task 1: Il colpo arriva all'orda

**Files:**
- Modify: `scripts/resources/attack_info.gd`, `scripts/resources/technique_data.gd` (`line_pieces`), `scripts/systems/horde.gd` (`_apply_damage`, `_strike`, `_set_hitter`, conto della mira), `scripts/systems/horde_interlocks.gd:326`, `scripts/systems/horde_hints.gd:90`, `scripts/systems/combat.gd` (`_add_burn`, riga 1329), `scripts/systems/all_out.gd`, `scripts/zones_spike/zones_giant.gd` (`reaches`)
- Create: `scripts/resources/pair_strike_data.gd`, `tools/pair_strikes.py`, `data/pairs/passo_a_due.tres`
- Test: `scripts/ui/pair_rules_test.gd`, `scenes/tests/test_pair_rules.tscn`

**Interfaces — Produces:**
- `AttackInfo.is_pair: bool`: l'orda salta `_downed_bonus` (Cacciatore) e le passive per autore (`_rebounders`, `_stubborn`); `_inborn.keeps` non allunga la sua area.
- `TechniqueData.cross_radius: float = 0.0`. Se > 0, `line_pieces(a, b, width)` dà `[a, b, c, d]`, con c-d = la stessa linea girata di 90° attorno al suo mezzo; `ZonesGiant.reaches` conta anche il cerchio al centro.
- `Horde.on_aim_cross_changed(radius: float)`: la mira a linea conta e segna anche la seconda striscia e il cerchio (0 = come oggi). Passa da un solo `_in_aim(i: int) -> bool`, usato anche da incastri e reazioni.
- `CombatSystem.on_burn_laid(a: Vector2, b: Vector2, width: float, seconds: float, attack: AttackInfo)`: area a terra a scatti di `BURN_TICK`; `attack.damage` è il danno di uno scatto.
- `AllOutSystem.on_pair_striking_changed(active: bool)`: mentre è vero le cadute non danno carica.
- `PairStrikeData` (Resource): `line: MonsterData`, `display_name`, `text`, `grade_texts: PackedStringArray`, `attack_range`, `width`, `length`, `center_radius`, `power`, `center_share`, `uses: PackedInt32Array`, `burn_from_grade`, `burn_seconds`, `burn_power`, `scene: PairSceneConfig` (Compito 5; vuoto = senza scena). Metodi: `move() -> TechniqueData` (LINE, tipo della linea, `cross_radius`, nessuno scheletro), `arms(a: Vector2, b: Vector2) -> PackedVector2Array` (le quattro braccia fuori dal cerchio, a coppie), `attacks(base_damage: float, affinity: float, source: int) -> Array[AttackInfo]` (`[braccia, cerchio]`).

Il colpo sono cinque richieste: il cerchio (8× attacco base, `fill_states` = bruciatura) e quattro braccia lunghe 2 (4×, segno del Fuoco senza bruciatura). Così ognuno è preso una volta sola.

- [ ] **Step 1: scrivere la prova** con l'orda vera e nemici fermi:

```gdscript
_check("al centro il doppio", is_equal_approx(_lost(CENTER), base * 8.0))
_check("sulla striscia, fuori dal cerchio, 4 volte", is_equal_approx(_lost(ARM), base * 4.0))
_check("fra le due strisce, fuori dal cerchio, niente", _lost(BETWEEN) == 0.0)
_check("brucia solo chi è nel cerchio", _burns(CENTER) and not _burns(ARM))
_check("chi è debole va a terra e ha il danno della debolezza", _is_down(WEAK))
_check("reagisce col segno d'Acqua", reactions == 1)
_check("col Cacciatore un nemico a terra prende quanto con lo Stratega", is_equal_approx(hunter, strategist))
_check("l'All-Out non si carica, il Focus sì", charge == before and focus > focus_before)
_check("la mira ne conta quanti ne prende il colpo", aimed == struck)
_check("il fuoco a terra dura 4 secondi e poi smette", burned_ticks == expected and later == 0)
_check("reaches: la zampa nel cerchio, fra le strisce, conta", ZonesGiant.reaches(move, a, a, b, BETWEEN_NEAR, 0.1))
```

- [ ] **Step 2: lanciarla.** Atteso: errore, `PairStrikeData` non esiste.
- [ ] **Step 3: costruire** quanto sta in Produces. `tools/pair_strikes.py` scrive il file di dati (come `tools/common_moves.py`; `--check`). Danno del fuoco: `burn_power` 0,5 attacchi base al secondo.
- [ ] **Step 4: rilanciarla** (0 sbagliati), poi `test_interlocks`, `test_reaction_hints`, `test_class_rules`, e `tools/horde_fingerprint.gd` su questo albero e su una copia di `origin/main`: cinque righe uguali.
- [ ] **Step 5: commit** "Colpi di coppia: il colpo a croce nell'orda".

### Task 2: Chi tiene il colpo, gli usi, la partenza

**Files:**
- Create: `scripts/systems/pair_strikes.gd`, `scripts/resources/pair_offer.gd`, `scripts/resources/pair_cast.gd`
- Modify: `scripts/systems/time.gd` (`_unhandled_input`, `_update_scene`), `scripts/systems/all_out.gd` (`_launch`), `scripts/systems/reserve.gd:64`
- Test: `scripts/ui/pair_strikes_test.gd`, `scenes/tests/test_pair_strikes.tscn`

**Interfaces:**
- Consumes: Compito 1.
- Produces: `PairStrikes` (Node), `@export var strikes: Array[PairStrikeData]`, `@export var enabled: bool = true`, `@export var stats_config: MonsterStatsConfig`. Segnali:
  - `offers_changed(offers: Array[PairOffer])`: uno per mostro, `null` = niente. `PairOffer`: `strike`, `grade: int`, `uses_left: int`, `is_ready: bool`, `why: String` ("a terra", "dorme", "già usato").
  - `planned_changed(monster: int, a: Vector2, b: Vector2)` (-1 = nessuno), `waiting_changed(active: bool)`, `dismount_wanted`, `strike_started(cast: PairCast)`
  - `striking_changed(active: bool)`, `area_damage_requested(...)` (stessa firma del combattimento), `burn_laid(...)`, `pair_landed(owner: MonsterData, move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)`, `message_told(zone, from, message)`
  - Riceve: `on_pair_confirmed(monster: int, a: Vector2, b: Vector2)`, `on_pair_unqueued()`, `on_cut_landed()`, `on_scene_closed()`, e dai segnali di Squadra, riserva, vita, Tempo e telecamera: tecniche, stadi, posizioni, danni base, valori, chi dorme, campo, KO, rialzo, Focus, coda, `view_mode_changed`, fine partita, duello annunciato.
  - `PairCast`: `monster`, `data`, `stage`, `strike`, `grade`, `at`, `a`, `b`.
- `TimeSystem.on_pair_waiting_changed(active: bool)`: il Focus non si apre e per le schermate la scena non è finita. Lo stesso aggancio su `AllOutSystem` ferma Q.

Regole che non si vedono dalle firme:
- **Attesa:** comincia alla chiusura del Focus col colpo in coda; finisce a scena chiusa o se il colpo salta.
- **Partenza:** nel primo fotogramma in cui il Focus è chiuso, la coda della Squadra è vuota e la telecamera è `CLASSIC` (nella raffica lo diventa quando *comincia* a tornare, quindi la scena la prende lì, senza andirivieni).
- **L'uso si spende alla partenza**, quindi un colpo che salta non va restituito. Gli usi sono per `PairStrikeData`, non per mostro.
- **Senza nessuno in ascolto** di `strike_started`, o con `strike.scene` vuota, il colpo si abbatte subito.
- **Debug:** `debug_reserve` con Maiusc dà il grado dopo a ogni linea in squadra che ha un colpo, con un avviso; al grado 3 azzera gli usi spesi. `ReserveSystem` ignora il tasto con Maiusc, come fa la progressione con F9. Niente su disco.

- [ ] **Step 1: scrivere la prova** (sistema e Tempo veri, il resto a segnali):

```gdscript
_check("grado 0: nessuna offerta", offers[0] == null)
_check("grado 1 e 2 un uso, grado 3 due", uses == [1, 1, 2])
_check("aspetta la fine della raffica", started_at_queue == 0 and started_at_mode == CameraRig.Mode.CLASSIC)
_check("da solo in coda parte alla chiusura del Focus", alone_started)
_check("a terra dopo la conferma: non parte, l'uso resta, il Focus si riapre", not started and offer.uses_left == 1 and time.focus_active)
_check("cambiato con la riserva: lo stesso", not started_after_swap and uses_after_swap == 1)
_check("due della stessa linea: un uso solo in due", offers[0].uses_left == 0 and offers[1].uses_left == 0)
_check("parte da quello scelto", cast.monster == 1)
_check("senza scena il colpo si abbatte lo stesso", landed == 1)
_check("il fuoco a terra dal grado 2, non al grado 1", burns_by_grade == [0, 2, 2])
_check("spento: nessun segnale, mai", signals_when_off == 0)
_check("Maiusc+F8 non aggiunge un mostro alla riserva", reserve_before == reserve_after)
```

- [ ] **Step 2: lanciarla.** Atteso: errore, manca `PairStrikes`.
- [ ] **Step 3: costruire.** L'affinità del colpo: `stats_config.multiplier_at(valori[MonsterData.Stat.AFFINITY])`.
- [ ] **Step 4: rilanciarla** (0 sbagliati), più `test_reserve` e `test_burst_exit`.
- [ ] **Step 5: commit** "Colpi di coppia: usi, gradi e partenza a fine raffica".

### Task 3: Sceglierlo e mirarlo nel Focus

**Files:**
- Create: `scripts/ui/pair_aim.gd`
- Modify: `scripts/ui/technique_wheel.gd`, `scripts/ui/focus_moves.gd` (`Row.is_pair`), `scripts/ui/focus_queue.gd` (`Place.is_pair`), `project.godot` (azione `focus_pair`, V: oggi V serve solo nel titolo)
- Test: gruppo `coppia` in `scripts/ui/focus_look_test.gd`; `scripts/ui/pair_aim_test.gd`, `scenes/tests/test_pair_aim.tscn`

**Interfaces:**
- Consumes: `PairOffer`, `planned_changed`, `Horde.on_aim_cross_changed`.
- Produces:
  - `TechniqueWheel`: stato `State.PAIR`; segnali `pair_chosen(monster: int)`, `pair_unqueue_requested`; `on_offers_changed`, `on_pair_planned_changed`, `on_pair_confirmed`. `shown()` in più ha `"pair"` (nome, stato) e il colpo in `"queue"`.
  - `PairAim` (Node3D): segnali `pair_confirmed(monster, a, b)`, `aim_area_changed` (firma di `AimPreview`), `aim_cross_changed(radius)`, `pair_aimed(owner: MonsterData, move: TechniqueData, a: Vector2, b: Vector2)` (`move` null = non si mira più); `on_pair_chosen`, `on_choice_cancelled`, `on_offers_changed`, `on_monster_positions_changed`, `on_aim_preview_count_changed`; `static func cross_for(monster: Vector2, cursor: Vector2, strike: PairStrikeData, map_shape: MapShape, arena: ArenaConfig, right: Vector2) -> PackedVector2Array` (`[a, b]`).

Regole:
- La riga sta dopo le mosse e prima di "Cambia" e "Protegge". Lama a due colori (elemento e oro), nota "1 uso" / "2 usi" o il perché no, nessuna gemma di costo. Sotto, `text` e la riga del grado.
- Il colpo occupa il posto dopo l'ultima mossa. Finché c'è, `_queue_full` è vero per tutte e il clic destro toglie lui. Si sceglie solo se in coda c'è posto (Quarta corda compresa) e il mostro è in piedi e sveglio.
- "lancia" al posto di "esci" anche con la sola coppia in coda.
- `cross_for`: centro entro 10 dal mostro e dentro la mappa (`nearest_inside`, o `ArenaConfig.clamped`); la linea a-b è la direzione mostro→centro girata di 45°; cursore sul mostro = si usa `right`.
- Disegno: `GroundShapes.strip` × 2 e `circle`, col contorno sopra lo schermo come `AimPreview`; numeri con un `AimCard`. Confermato, l'area resta a terra, più spenta, finché è in coda.

- [ ] **Step 1: scrivere le prove:**

```gdscript
_check("V apre la mira, Invio sulla riga pure", by_key == &"pair" and by_row == &"pair")
_check("occupa il terzo posto e la lista si chiude", places == 3 and not wheel.shown()["available"].has(true))
_check("il clic destro toglie lui, poi la mossa", removed == ["pair", "move"])
_check("con tre mosse in coda non si sceglie", wheel.shown()["pair"][1] == "coda piena")
_check("non tocca il Focus", focus_after == focus_before)
_check("mai oltre 10 unità", at.distance_to(monster) <= 10.0001)
_check("contro il bordo il centro resta dentro", map.nearest_inside(at).distance_to(at) < 0.01)
_check("cursore sul mostro: la X ha comunque un verso", a.distance_to(b) > 9.99)
```

`test_focus_look` fa già passare ogni riga con 2, 3 e 4 mostri: la riga nuova deve starci, leggersi e non coprire niente.

- [ ] **Step 2: lanciarle.** Atteso: sbagliate (`"pair"` manca).
- [ ] **Step 3: costruire.**
- [ ] **Step 4: rilanciarle** (0 sbagliati), più `test_link_focus`, `test_reserve_swap`, `test_burst_camera -- --only=screens`; guardare le foto di `test_focus_look` con `xvfb-run ... --shots=<cartella>`.
- [ ] **Step 5: commit** "Colpi di coppia: la voce nel Focus e la mira a croce".

### Task 4: I movimenti

**Files:**
- Modify: `tools/tamer_moves.py` (`CLIPS`), `tools/rig_ferret.py`, `tools/rig_furetto.py`, `tools/rig_mascardo.py`, `tools/rig_fioretto.py`; risfornati `art/tamer/`, `art/tamer/wardrobe/`, `art/tamer/base/`, `data/rig/furetto_1..3.tres`
- Test: `scripts/ui/tamer_model_test.gd` (`_check_coat`), `scripts/ui/rig_test.gd`

**Interfaces — Produces:**
- Domatore: `cross` (0,8 s: ultimi passi bassi, il guantone taglia a **0,20 s**, scivola e resta di spalle, basso, braccio steso) e `nod` (0,9 s: si raddrizza, gira la testa indietro, un cenno). La corsa prima è `run`, più svelta.
- Furetti: ruolo `pair_cut` (0,8 s, taglio a **0,20 s**, finisce fermo di spalle) in tutti e tre gli stadi, ognuno col suo gesto. La corsa è `gallop`, la risposta al cenno `joy`.

- [ ] **Step 1: aggiungere `cross` e `nod`** all'elenco di `_check_coat`. Lanciare la vetrina: sbagliata, mancano.
- [ ] **Step 2: scrivere i movimenti** come `Body` e sfornare: `python3 tools/tamer_model.py`, `python3 tools/tamer_wardrobe.py --only hat`, `python3 tools/tamer_base.py`, `python3 tools/rig_bake.py furetto` (poi `mascardo`, `fioretto`); importare. `git diff --stat`: cambiano solo i file dei movimenti.
- [ ] **Step 3: prove.** `test_tamer_model -- --check --quit-at-end --part=0..3`, `test_tamer_wardrobe` (parti 0-15), `test_rig -- --who=0..2 --check`, `python3 -B tools/rig_twins.py furetto`: 0 sbagliati, il cappotto non è mai bucato.
- [ ] **Step 4: guardarli nel motore**, filmati di fianco e da dietro, con `tools/rig_gaps.py` per i pezzi staccati. Si rifanno finché la sagoma si legge in piccolo.
- [ ] **Step 5: commit** "Passo a due: movimenti di domatore e furetti".

### Task 5: La scena

**Files:**
- Create: `scripts/systems/pair_scene.gd`, `scripts/ui/pair_view.gd`, `scripts/resources/pair_scene_config.gd`, `data/pairs/passo_a_due_scene.tres`, `tools/vfx_pair.py` (due effetti a volume: `pair_slash` lungo la linea, `pair_bloom` a cerchio), due ricette in `tools/sfx_bake.py` (`pair_dash`, `pair_cut`)
- Modify: `scripts/systems/tamer.gd` (`on_paired`), `tools/pair_strikes.py` (campo `scene`), `data/config/volume_effects.tres`, `data/config/attack_effects.tres`
- Test: `scripts/ui/pair_scene_test.gd`, `scenes/tests/test_pair_scene.tscn` (modello: `evolution_scene_test.gd`)

**Interfaces:**
- Consumes: `strike_started(cast)`; `on_actor_wanted` / `actor_told` / `on_actor_released` della Squadra; `on_directed` / `on_released` della telecamera; `SightLine`; `EvolutionView.make_skin`, `make_shade`, `add_body`.
- Produces: `PairScene` (Node): `plays: bool = true`, `on_strike_started(cast: PairCast)`, `advance(delta: float)`, `is_playing() -> bool`; segnali `cut_landed`, `scene_closed`, `effect_shown(shape, a, b, size, color, vfx, sheet)`, `effects_hidden(active: bool)`, `pace_wanted(pace: float)`, `tamer_led(at: Vector2, way: Vector2, movement: StringName, speed: float)` (`at` = INF: torna al suo posto), e gli altri coi nomi di `EvolutionScene`.
- `Tamer.on_paired(at, way, movement, speed)`: sposta solo `_model`, mai `global_position`, e non manda `position_changed`.

| Momento | Secondi | Cosa si vede |
| --- | --- | --- |
| `CLOSE` | 0,45 | la telecamera scende di fianco all'incrocio, bassa; i due ai due capi, già in corsa |
| `RUN` | 0,85 | si vengono incontro lungo i due tagli, si incrociano, si fermano di spalle; un filo di luce resta sulla strada di ognuno |
| `SILENCE` | 0,50 | tutto fermo, la musica tace; solo stoffa e respiro |
| `CUT` | 1,30 | i tagli si accendono, `cut_landed`, scossa, nome (`EnamelWord`); l'orda va a `pace` 0,35 |
| `NOD` | 0,90 | solo grado 3: si voltano, il cenno, la risposta |

Regole:
- 3,1 secondi, 4,0 al grado 3. Un movimento di telecamera solo, morbido.
- Il gioco resta fermo per tutta la scena (`on_staged_changed`); da `CUT` in poi orda, effetti e numeri ricevono `pace_wanted`, e gli effetti nascosti all'inizio ricompaiono (`effects_hidden(false)`).
- L'orda usa `on_shot_framed` (chi sta davanti diventa trasparente), non `on_stage_framed`: qui i nemici si devono vedere.
- Il lato della telecamera lo sceglie `SightLine`, fra i due di fianco alla corsa. Se una delle due strade passa in una costruzione o oltre il bordo, i due partono da dove sono liberi: la corsa si accorcia, il danno no.
- Il `CanvasLayer` di `PairView` (nome e "INVIO salta") resta fuori dai gruppi di `HudCurtain`; quello di `PairAim` sta in `IN_BURST`.
- Il guantone si accende del colore dell'elemento da `RUN` in poi.
- Saltarla prima di `CUT` manda `cut_landed` una volta sola, poi chiude. Se `actor_told` non arriva (senza ossa), il colpo si abbatte senza scena.

- [ ] **Step 1: scrivere la prova** (brughiera, tre stadi, 1-4 mostri):

```gdscript
_check("dura fra 3 e 4 secondi", seconds >= 3.0 and seconds <= 4.0)
_check("il taglio arriva una volta, guardata o saltata", cuts_watched == 1 and cuts_skipped == 1)
_check("stesso danno guardata e saltata", is_equal_approx(lost_watched, lost_skipped))
_check("domatore e mostro sono dov'erano", tamer.distance_to(tamer_before) < 0.001 and monster.distance_to(monster_before) < 0.001)
_check("si vedono interi tutti e due, dall'inizio alla fine", out_of_view == 0)
_check("nessuna costruzione fra loro e la telecamera", hidden_most < 0.5)
_check("la telecamera non fa scatti", jump_most < 0.8)
_check("il domatore non perde vita", life_after == life_before)
_check("i nemici cadono dentro la scena", fallen_before_end > 0)
_check("i piedi non pattinano", slide_most < 0.12)
_check("dopo: interfaccia, compagni, musica e mouse come prima", _all_back())
```

I posti: `--spot=0..7` i luoghi e `8..56` la griglia della mappa, come `test_zones_checks -- --only=film --part=9`.

- [ ] **Step 2: lanciarla.** Atteso: errore, manca `PairScene`.
- [ ] **Step 3: costruire** scena, vista, effetti e suoni (`python3 tools/vfx_bake.py --preview <cartella>`, `python3 tools/sfx_bake.py --preview <cartella>`, importare, `python3 tools/wire_volume_effects.py`).
- [ ] **Step 4: rilanciarla** in parti (`--part=1/4` … `4/4`), 0 sbagliati; con `xvfb-run` nessun "SHADER ERROR"; `test_shader_warmup`; i due effetti nuovi si guardano anche in `test_vfx3d`.
- [ ] **Step 5: guardarla.** Foto (`--shots`) di giorno e di notte, tre stadi, quattro vestiti molto diversi (`--look=N`), e il filmato (`--tour`). Si rifà finché l'incrocio si capisce a colpo d'occhio.
- [ ] **Step 6: commit** "Passo a due: la scena".

### Task 6: Nella brughiera

**Files:**
- Modify: `tools/moor_scene.py` (nodi `PairStrikes`, `PairAim`, `PairScene`, `PairView`, collegamenti in fondo a `LINKS`), `tools/wood_scene.py` (`enabled = false`), `scenes/moor_solo.tscn` (`enabled = false`), `scripts/zones_spike/zones_giant.gd`, `zones_errands.gd`, `zones_obstacles.gd`; riscritti `scenes/moor.tscn`, `scenes/wood.tscn`
- Test: gruppo `pair` in `scripts/zones_spike/zones_checks.gd` (`test_zones_checks -- --only=pair`)

**Interfaces:**
- Consumes: `pair_landed(owner, move, origin, a, b)`, `pair_aimed(owner, move, a, b)`, `dismount_wanted` → `ZonesRide.dismount()`.
- Produces: `on_pair_landed` e `on_pair_aimed` su `ZonesGiant`, `ZonesErrands`, `ZonesObstacles`: stesso conto di `on_shot_landed` e `on_aim_moved`, con cui condividono il codice; agli ostacoli l'elemento lo dice `owner`.

Il colpo **non** passa da `technique_launched` né da `shot_landed`: così registro, All-Out, cimeli, telecamera e costellazione non lo vedono.

- [ ] **Step 1: scrivere la prova**, coi tasti veri:

```gdscript
_check("Maiusc+F8, Focus, V, clic, Spazio: il colpo parte", landed == 1)
_check("con due mosse prima: mossa, mossa, colpo", order == ["move", "move", "pair"])
_check("Q, Spazio, Esc e M prima della scena non aprono niente", opened == [] and landed == 1)
_check("un livello preso con l'ultima mossa: carte dopo la scena", cards_at > closed_at)
_check("un'evoluzione dovuta: dopo la scena", evolution_at > closed_at)
_check("zampa piantata: le tacche di una mossa sola", hits == 1)
_check("ultima tacca col colpo di coppia: prima la scena, poi cade", fall_at > closed_at)
_check("vena una crepa, pietra svegliata, ostacolo rotto", [vein, stone, obstacle] == [1, 1, 1])
_check("in sella: si scende prima, e dopo si è a piedi", ride.mounted() == -1)
_check("bosco, da soli, arena, canyon: nessuna voce nel Focus", rows_elsewhere == 0)
```

- [ ] **Step 2: lanciarla.** Atteso: sbagliata.
- [ ] **Step 3: costruire**, `python3 tools/moor_scene.py`, `python3 tools/wood_scene.py`; `git diff` delle due scene: solo righe aggiunte.
- [ ] **Step 4: rilanciarla** (0 sbagliati), più `test_zones_checks` per `giant`, `errands`, `obstacles`, `ride`, `relics`, `trip`; `test_wood`, `test_solo_rules`, `test_start_scene`, `test_focus_clean`, `test_hud_zones`, `test_evolution_scene -- --in=moor`.
- [ ] **Step 5: commit** "Passo a due nella brughiera".

### Task 7: Prova generale e consegna

**Files:**
- Modify: `scripts/zones_spike/zones_autoplay.gd` (`--pairs`: grado 3 all'inizio, lo lancia ogni volta che può), `CLAUDE.md`, `docs/DIARIO.md`, `docs/DESIGN.md`

- [ ] **Step 1: tre partite automatiche intere**, una per classe, col furetto in squadra: `test_zones_autoplay -- --pairs --pact --duel --class=<nome> --squad=...`. Nel log: nessuno `SCRIPT ERROR`, nessuna schermata bloccata, zone dell'interfaccia che si toccano 0.
- [ ] **Step 2: misurare** quanti nemici cadono per colpo, quanta parte di una roccaforte e di un élite pieno di vita. Limite della spec (sezione 9): da solo non libera una roccaforte né batte un élite. Se lo passa, si abbassa `power`. La tabella va nel diario.
- [ ] **Step 3: fluidità:** `test_zones_autoplay -- --frames --pairs`: nessun fotogramma lento nuovo alla prima scena.
- [ ] **Step 4: filmato** con l'audio per Davide: grado 1, 2 e 3, i tre stadi, giorno e notte.
- [ ] **Step 5: documenti** (stato del passo, prove coi loro numeri, come provarlo), commit, push. Poi si aspetta il suo giudizio: B2 non comincia prima.

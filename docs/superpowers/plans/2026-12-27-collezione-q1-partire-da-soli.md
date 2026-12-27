# Partire da soli (Q1), come prova a parte: piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una partita di prova nella brughiera che comincia con un mostro solo e una creatura da catturare vicino alla partenza, aperta con un tasto dalla prima schermata, senza cambiare la partita di sempre.

**Architecture:** una scena nuova, `scenes/moor_solo.tscn`, eredita `scenes/moor.tscn` come fa la prova del canyon, e accende campi che altrove restano vuoti. I numeri stanno in una risorsa sola, `ZonesSoloConfig`. `ZonesDraw` sorteggia la creatura e il suo posto, l'orda la fa vivere, `ZonesFirst` ne tiene le regole e `ZonesFirstHud` la segnala.

**Tech Stack:** Godot 4.7, GDScript tipizzato, scene di prova in `scenes/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md`, sezioni 3, 4 e "In che ordine".

## In parole semplici (per Davide)

**Stato: da approvare.** Deciso da te il 2026-12-27: *"per ora mettilo come test, per le prove continuo a giocare con la squadra"*. È quindi un'eccezione alla fase 3, solo per Q1.

- **La partita di sempre resta identica.** Il gioco si apre come oggi, con la squadra offerta.
- **La prova si apre con O** dalla prima schermata (o da "le prove", tasto P): scegli un mostro e la classe, e parti da solo. V ti riporta alla partita di sempre.
- **I posti della classe ci sono già, vuoti:** Cacciatore 2, Specialista 3, Stratega 4. Chi prendi col patto entra subito in campo.
- **Se il tuo unico mostro va a terra non perdi:** si rialza, come oggi. Perdi solo se cadi tu.
- **Una creatura sola vicino alla partenza**, piccola, segnata da una freccia e sul radar. A terra ti aspetta finché decidi. Se rifiuti il patto se ne va e non ne arriva un'altra.
- **La prima roccaforte ha meno nemici**, misurati perché in due si liberi in 2-3 minuti. Solo in questa prova.
- **Al boss si può arrivare anche in uno:** il duello funziona, la conferma della tana avverte. Non sarà equilibrato.

Non ci sono ancora: tre tracce (Q2), collezione che resta (Q3), domande e sciarpa (Q4).

**La domanda per te, alla fine:** i primi minuti da soli tengono?

## Global Constraints

- `scenes/moor.tscn` cambia solo per il comando O; `scenes/main.tscn` e il canyon non cambiano. Ogni campo nuovo è spento o vuoto di base.
- Posti: Cacciatore 2, Specialista 3, Stratega 4. "Solo" = uno in tutto, fra campo, riserva e chi è via.
- La creatura è allo stadio 1, piccola, mai della linea del primo mostro; se si può, batte un elemento a cui il primo è debole. Va a terra in circa mezzo minuto contro un mostro solo di livello 1.
- Prima roccaforte: 2-3 minuti con due mostri. Numeri uguali per tutti, niente che si adatta alla squadra.
- Numeri in `data/`, mai negli script. Sistemi collegati solo a segnali. Nomi in inglese, commenti brevi in italiano.
- Scritte: niente sotto i 16 punti, nessun cartello disegnato a mano (si manda un `HudMessage`), nessun genere dato a chi gioca.
- `docs/DESIGN.md` non si tocca finché Davide non dice sì alla prova.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. Si legge l'ultima riga, non il codice d'uscita.

## Review Focus

1. **Il secondo mostro arriva mentre il primo è a terra:** niente sconfitta; se poi cadono tutti e due, sconfitta. (Task 1)
2. **Ricominciare con R, o tornare dal duello:** si resta nella prova, con lo stesso mostro e una creatura nuova; la partita di sempre non eredita niente. (Task 2)
3. **Ci si allontana dalla creatura ferita, o la si lascia a terra e si va via:** al ritorno è lì, con la vita che aveva o ancora a terra. (Task 4)
4. **La prima roccaforte cade, o sbuca il gigante, senza averla presa:** scappa, e freccia e punto sul radar spariscono. (Task 4)
5. **La creatura cade durante una raffica o un level-up:** il patto si apre dopo, come per gli altri élite, e lei aspetta. (Task 4)

---

### Task 1: Posti dalla classe e regola del mostro solo

**Files:**
- Modify: `scripts/systems/reserve.gd`, `scripts/systems/monster_health.gd`
- Create: `scripts/ui/solo_rules_test.gd`, `scenes/tests/test_solo_rules.tscn`

**Interfaces:**
- Produces: `ReserveSystem.places_from_class: bool = false`; `MonsterHealth.lone_gets_up: bool = false` (tutti e due `@export`).

- [ ] **Step 1: Scrivere la prova**, con i due sistemi creati a mano come in `monster_health_test.gd`:

```gdscript
# ReserveSystem, places_from_class = true, config = zones_reserve.tres, un mostro solo
for row: Array in [[CACCIATORE, 2, 2], [SPECIALISTA, 3, 2], [STRATEGA, 4, 1]]:
	_check(_places_of(row[0]) == [row[1], row[2]], "posti in campo e in riserva della classe")
_check(_after_pact(STRATEGA).field() == PackedInt32Array([0, 1]), "il primo patto va in campo")
# quattro patti con lo Stratega: field [0,1,2,3], reserve [4]
# places_from_class = false: un mostro solo = 1 posto in campo, come oggi

# MonsterHealth, lone_gets_up = true, un mostro solo
_check(_count("all_down") == 0 and s.is_down(0), "da solo a terra: non è finita")
# dopo 10,1 secondi: in piedi, metà vita
# due mostri, tutti e due a terra: all_down una volta
# il primo a terra, arriva il secondo (on_vitals_changed(1, ...)): all_down 0; cade anche lui: 1
# uno in campo a terra e uno in riserva (on_field_changed([0], [1])): all_down 1
# lone_gets_up = false: un mostro solo a terra = all_down 1
```

- [ ] **Step 2: Lanciarla.** Atteso: errore, i due campi non esistono.
- [ ] **Step 3: `reserve.gd`.** `on_class_chosen` ricorda `tamer_class.field_monsters`; `on_squad_chosen` mette `_field_places` al più grande fra quello e i mostri scelti, solo con `places_from_class`.
- [ ] **Step 4: `monster_health.gd`.** `_check_all_down` non dice niente se `lone_gets_up` e i mostri conosciuti (`_known`) sono uno.
- [ ] **Step 5: Rilanciare** `test_solo_rules`, `test_monster_health`, `test_monster_ko`, `test_reserve`, `test_class_squads`. Atteso: 0 sbagliati.
- [ ] **Step 6: Commit** "Partire da soli: posti dalla classe, e il mostro solo si rialza".

### Task 2: La scena di prova e il tasto O

**Files:**
- Create: `scenes/moor_solo.tscn` (a mano, eredita `moor.tscn`)
- Modify: `scripts/ui/squad_select.gd`, `scripts/zones_spike/zones_squad_select.gd`, `tools/moor_scene.py` (poi rilanciarlo), `scripts/zones_spike/zones_hud.gd`, `project.godot`
- Test: `scripts/ui/start_scene_test.gd`, `scripts/ui/squad_screen_test.gd`

**Interfaces:**
- Consumes: i due campi del Task 1.
- Produces: `SquadSelect.solo_game_scene: String`, azione `open_solo_game` (tasto O), voce `["open_solo_game", "O", "parti da un mostro solo"]` in `TRIALS`; `ZonesSquadSelect.solo: bool = false`.

- [ ] **Step 1: Aggiungere i controlli.** In `start_scene_test`: O dalla brughiera apre `moor_solo.tscn`; `1, Z, Invio` fa partire con `squad.monsters.size() == 1` e senza schermata delle offerte; R riparte nella stessa scena con lo stesso mostro; F7 due volte e uscita dal duello riportano a `moor_solo.tscn`; V riporta a `moor.tscn`, dove `ZonesSquadSelect.offers` è vero e `solo` falso. In `squad_screen_test`: nell'arena le prove restano `["B", "M", "N", "V"]`; nella brughiera sono cinque con O, e niente si copre (`_apart()`).
- [ ] **Step 2: Lanciarle.** Atteso: falliscono su O.
- [ ] **Step 3: `squad_select.gd`.** Campo, azione, voce e ramo in `_open_trial` (`_leave_for`). `moor_scene.py` scrive `solo_game_scene` nella riga di `SquadSelect`.
- [ ] **Step 4: `zones_squad_select.gd`.** Con `solo` si sceglie un mostro (`_is_single`, `_picks_for` = 1), Invio dice "inizia la partita", e `_emit_choice` chiama quella di `SquadSelect` senza passare dalle offerte.
- [ ] **Step 5: `moor_solo.tscn`.** `SquadSelect`: `solo = true`, `solo_game_scene = ""`, `other_game_scene` = `moor.tscn`, `other_game_text = "La brughiera con la squadra"`. `Reserve.places_from_class = true`, `MonsterHealth.lone_gets_up = true`, `DuelGate.back_scene` = `moor_solo.tscn`.
- [ ] **Step 6: `zones_hud.gd`.** Con un mostro solo i tasti della sella si scrivono "1", non "1-1"; `_team_size` segue i mostri che arrivano dopo (`field_changed`, collegato in `moor_solo.tscn`).
- [ ] **Step 7: Rilanciare** le due prove e `test_zones_squad` (`--class=0`, `1`, `2`). Atteso: 0 sbagliati. `git diff scenes/moor.tscn` deve mostrare solo la riga di O.
- [ ] **Step 8: Commit** "Partire da soli: la prova si apre con O".

### Task 3: Il sorteggio della creatura e la prima roccaforte

**Files:**
- Create: `scripts/zones_spike/zones_solo_config.gd`, `data/config/zones_solo.tres`, `scripts/zones_spike/zones_solo_checks.gd`, `scenes/tests/test_zones_solo.tscn` (dentro ha `moor_solo.tscn`)
- Modify: `scripts/zones_spike/zones_draw.gd`, `scripts/zones_spike/zones_offers.gd`, `scripts/zones_spike/zones_config.gd`, `scenes/moor_solo.tscn`

**Interfaces:**
- Produces:
  - `ZonesSoloConfig`: `creature_life: float = 150.0` (HP veri), `creature_damage: float = 4.0`, `creature_attack_damage: float = 6.0`, `creature_size: float = 1.8`, `creature_far: Vector2 = Vector2(45, 70)`, `creature_clear: float = 22.0`, `creature_near: float = 14.0`, `creature_waits: float = 3600.0`, `creature_leaves: float = 8.0`, `first_army: int = 300`, `first_field: int = 80`. Valori di partenza: li fissa il Task 7.
  - `ZonesDraw.solo: ZonesSoloConfig` (vuoto = tutto come oggi); `ZonesConfig.first_kind: EnemyData` e `first_at: Vector2`, vuoti prima di `run_drawn`.
  - `static func ZonesOffers.covers(chart: TypeChart, first: MonsterData, other: MonsterData) -> bool`; `helps` la chiama.

- [ ] **Step 1: Scrivere la prova**, gruppo `draw`: per gli 8 primi mostri e 200 codici ciascuno, contando gli errori:
  - `first_kind.monster` non è mai il primo mostro, e lo copre (`covers`) ogni volta che nel roster c'è chi può;
  - `first_at` dista dalla partenza fra `creature_far.x` e `creature_far.y`; è fuori da ogni luogo e dalla tana, ad almeno `creature_clear` dal bordo e dalle attività;
  - stesso codice e stesso mostro danno la stessa creatura; su 200 codici escono almeno 3 linee per ogni primo mostro che ne ha almeno 3 possibili;
  - `strongholds[0].army == first_army` e `field == first_field`; le altre quattro come oggi;
  - con `solo` vuoto il sorteggio di 200 codici è identico a quello di `moor.tscn` (elementi, premi, eventi, attività, partenza).
- [ ] **Step 2: Lanciarla.** Atteso: errore, `ZonesSoloConfig` non esiste.
- [ ] **Step 3: `zones_draw.gd`.** `_first(drawn, monsters)` alla fine di `draw`, col suo caso (`code + " prima creatura"`), così gli altri sorteggi non si spostano. Il posto: 24 direzioni mescolate per 3 distanze, il primo che rispetta tutto; se non ce n'è, quello più lontano da luoghi e attività.
- [ ] **Step 4: Rilanciare.** Atteso: 0 sbagliati. Anche `test_zones_checks -- --only=draw`.
- [ ] **Step 5: Commit** "Partire da soli: sorteggio della creatura e prima roccaforte".

### Task 4: La creatura nell'orda e le sue regole

**Files:**
- Create: `scripts/zones_spike/zones_first.gd`
- Modify: `scripts/zones_spike/zones_horde.gd`, `scenes/moor_solo.tscn`
- Test: `scripts/zones_spike/zones_solo_checks.gd`, gruppo `creature`

**Interfaces:**
- Consumes: `first_kind`, `first_at`, `ZonesSoloConfig`.
- Produces:
  - `ZonesFirst` (Node), `enum State { NONE, WAITING, OUT, DOWN, TAKEN, GONE }`; segnali `creature_wanted(kind: EnemyData, at: Vector2, share: float)`, `creature_dismissed()`, `first_changed(state: State, at: Vector2, kind: EnemyData)`.
  - `ZonesHorde.solo: ZonesSoloConfig`; ricevitori `on_first_wanted(kind, at, share)`, `on_first_dismissed()`, `on_first_declined(elite_id: int)`; segnali `first_left(at: Vector2, share: float)`, `first_moved(at: Vector2)`, `first_down(elite_id: int)`.

- [ ] **Step 1: Scrivere la prova**, spostando il domatore come fa `zones_checks.gd`:
  - lontano: in campo non c'è nessun élite; a meno di `elite_wake` compare, stadio 1, con `creature_life`; sta ferma finché il domatore non è a meno di `creature_near`, poi lo attacca;
  - ferita al 40% e lasciata oltre `elite_leave`: sparisce; tornando ha il 40%, dov'era;
  - battuta: a terra; dopo 60 secondi di gioco è ancora lì e si può fare il patto; lasciata a 100 unità per 30 secondi, è ancora lì;
  - patto: due mostri, il nuovo in campo nel posto 1, stadio 1; stato `TAKEN`;
  - patto rifiutato: dopo `creature_leaves` secondi non c'è più; stato `GONE`; non ne arriva un'altra;
  - mai presa e prima roccaforte libera: `GONE`, sia da lontano sia se era in campo; lo stesso con `surfaced` del gigante e con `arena_entered`;
  - battuta durante una raffica: il patto si apre solo dopo, e lei c'è ancora.
- [ ] **Step 2: Lanciarla.** Atteso: errore, `ZonesFirst` non esiste.
- [ ] **Step 3: `zones_horde.gd`.** Solo con `solo`: in `_ready` una copia di ogni guardiano allo stadio 1 (misura, vita e danni da `ZonesSoloConfig`, `defeated_seconds = creature_waits`, solo la prima mossa dell'élite). Un campo `_first_id` e un ramo suo in `_guide`, accanto a `_guide_roamer`. Senza `solo` l'elenco delle specie non cambia.
- [ ] **Step 4: `zones_first.gd`** e i collegamenti in `moor_solo.tscn`: `run_drawn`, `position_changed` del domatore, `stronghold_freed`, `surfaced`, `arena_entered`, `pact_accepted`, `pact_declined`, `run_ended`.
- [ ] **Step 5: Rilanciare.** Atteso: 0 sbagliati. Anche `test_zones_checks` con `--only=errands`, `events_rare`, `guard`, e `test_corruption`.
- [ ] **Step 6: Commit** "Partire da soli: la creatura vicino alla partenza".

### Task 5: Quello che si vede

**Files:**
- Create: `scripts/zones_spike/zones_first_hud.gd`
- Modify: `scripts/zones_spike/zones_hud.gd`, `scripts/zones_spike/zones_lair_screen.gd`, `scenes/moor_solo.tscn`
- Test: `scripts/zones_spike/zones_solo_checks.gd`, gruppo `seen`

**Interfaces:**
- Consumes: `first_changed`, `ZonesHud.arrow(...)`, `HudMessage`.
- Produces: `ZonesFirstHud` (CanvasLayer nei gruppi `HudCurtain.IN_FOCUS` e `IN_BURST`) con `message_told(zone, source, message)`; `ZonesHud.on_first_changed(state, at, kind)`; `ZonesLairScreen.on_field_changed(field, reserve)`.

- [ ] **Step 1: Scrivere la prova:**
  - dal primo secondo il radar ha un punto in più, in `first_at`, col colore dell'elemento; sparisce con `TAKEN` e `GONE`;
  - la freccia attorno al domatore c'è finché la creatura è oltre `ARROW_FAR * 2`; da vicino, sopra di lei, elemento e nome;
  - testi: avviso all'inizio "Una creatura qui vicino" / "Mandala a terra e fai il patto: verrà con te"; a terra e lontano dal domatore "Ti aspetta: torna da lei"; presa, nessun avviso; andata, "La creatura è scappata";
  - nel Focus e nella raffica non si vede niente di questo;
  - la conferma della tana, con un mostro in tutto, dice "Hai un mostro solo: nel duello, se va a terra è finita"; con due no;
  - ogni testo sta nella sua zona a 16 punti o più.
- [ ] **Step 2: Lanciarla.** Atteso: fallisce.
- [ ] **Step 3: Costruire** i tre pezzi e i collegamenti.
- [ ] **Step 4: Rilanciare**, più `test_hud_zones` e `test_focus_clean`. Atteso: 0 sbagliati.
- [ ] **Step 5: Fotografare** con `xvfb-run`: partenza, creatura in vista, creatura a terra col tasto del patto, conferma della tana, con la telecamera a 20, 45 e 70 gradi. Guardarle una per una.
- [ ] **Step 6: Commit** "Partire da soli: freccia, radar e scritte".

### Task 6: Il duello con un mostro

**Files:**
- Modify: `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`, e solo i pezzi del duello che la prova trova rotti
- Test: `scripts/ui/duel_sizes_test.gd` e le prove del duello che girano su `[2, 3, 4]`

**Interfaces:**
- Produces: `DuelStageConfig.places_one: PackedVector3Array`, un posto solo, al centro dell'arco; `places(1)` lo restituisce (vuoto = `places_two`, come oggi).

- [ ] **Step 1: Mettere `[1, 2, 3, 4]`** al posto di `[2, 3, 4]` in `duel_sizes_test`, `duel_hud_test`, `duel_help_test`, `duel_alarm_test`, `duel_moments_test` e `duel_boss_attacks_test`. Un controllo che parla di un compagno (chi prepara e chi chiude, colpi sparsi su più mostri) con uno solo si salta, dicendolo nel log.
- [ ] **Step 2: Lanciarle** e scrivere l'elenco di cosa si rompe. Atteso: almeno il posto.
- [ ] **Step 3: Correggere**, partendo da `places_one`. Nessun numero di forza del boss cambia. Si deve poter fare un duello intero: vincere, e perdere quando il mostro cade.
- [ ] **Step 4: Rilanciarle.** Atteso: 0 sbagliati, e con 2, 3 e 4 gli stessi controlli di prima.
- [ ] **Step 5: Misurare**, solo per saperlo: `test_duel_balance -- --squad=1 --duels=60`. Fotografare vista generale, vista vicina e turno del boss.
- [ ] **Step 6: Commit** "Duello: ci si può arrivare con un mostro solo".

### Task 7: Partita automatica e numeri

**Files:**
- Create: `scenes/tests/test_zones_solo_autoplay.tscn` (script `zones_autoplay.gd`, dentro `moor_solo.tscn`)
- Modify: `scripts/zones_spike/zones_autoplay.gd`, `data/config/zones_solo.tres`

**Interfaces:**
- Consumes: `first_changed`.
- Produces: righe di log "PRIMA CREATURA: raggiunta a N s, a terra in N s, a terra il mostro N volte, patto a N s" e, a fine lancio, i secondi della prima roccaforte. Opzioni: `--alone` rifiuta il patto, `--army=N` prova un altro esercito, `--creature-life=X` un'altra vita.

- [ ] **Step 1: Insegnare al bot** ad andare dalla creatura per prima, girarle attorno, e fare il patto con le opzioni che ha già (`--pact`).
- [ ] **Step 2: Misurare** con gli 8 mostri come primo e 3 codici ciascuno, `--class=specialista --freed=1`, in parallelo quanti ne regge la macchina. Obiettivi: creatura a terra in 20-45 secondi di mediana; prima roccaforte in due, 2-3 minuti di mediana.
- [ ] **Step 3: Cambiare** `creature_life`, danni, `first_army` e `first_field` e rimisurare finché ci stanno. Se un mostro resta fuori di molto, si scrive nel diario: non si danno numeri diversi a ognuno.
- [ ] **Step 4: Misurare da soli** (`--alone`): la prima roccaforte si deve poter liberare con tutti e 8. Scrivere i tempi.
- [ ] **Step 5: Tre partite intere** fino al boss (`--duel`, una per classe, con `--menus=60`): nessun `SCRIPT ERROR`, righe "MENU" e "INTERFACCIA" pulite.
- [ ] **Step 6: Commit** "Partire da soli: numeri misurati".

### Task 8: Chiusura e consegna

**Files:**
- Modify: `CLAUDE.md`, `docs/DIARIO.md`, la spec (stato), questo piano (caselle e misure)

- [ ] **Step 1:** Prova finale sull'intera partita di sempre: `test_zones_checks` senza `--only`, `test_zones_squad`, `test_start_scene`, `test_hud_zones`, e una partita automatica di `test_zones_autoplay` da 300 secondi. Atteso: 0 sbagliati.
- [ ] **Step 2:** Revisione di un lettore nuovo su tutto il ramo, con questo piano e la spec; sistemare quello che trova.
- [ ] **Step 3:** Video dei primi due minuti (partenza, creatura, patto, arrivo alla roccaforte), guardato prima di mandarlo.
- [ ] **Step 4:** `CLAUDE.md`: un paragrafo breve su `moor_solo.tscn` e le sue prove. Diario: fatto, misure, cosa resta aperto.
- [ ] **Step 5:** Commit, push, bozza di PR; a Davide come provarla e la domanda di Q1. **Q2 non comincia senza il suo sì.**

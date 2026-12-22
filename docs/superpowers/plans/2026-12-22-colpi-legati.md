# Colpi legati: piano di costruzione

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** portare i colpi legati, i 12 caratteri e le 9 gemme dalla demo alla partita vera.

**Architecture:** le regole pure (posto in coda, misura, costo) stanno in un file senza stato, `LinkRules`, usato da chi lancia, da chi paga e da chi disegna. I fili vivono nell'orda, in uno script che estende quello di oggi; la Squadra dice all'orda, con un segnale, quale mossa sta partendo e con quali caratteri. Tutto è spento finché il campo `links_config` è vuoto, come per il rilievo: le altre scene non cambiano.

**Tech Stack:** Godot 4.7, GDScript tipizzato, risorse `.tres`, prove come scene in `scenes/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-22-colpi-legati-design.md` (approvata da Davide il 2026-12-22)

## I passi in parole semplici

| Passo | Cosa c'è alla fine | Davide può provarlo? |
| --- | --- | --- |
| L1 | Ogni mossa ha il suo carattere nei dati | no |
| L2 | Le regole: quale carattere vale, quanto cresce una mossa, quanto costa | no |
| L3 | I fili fra i nemici | no |
| L4 | La raffica vera coi caratteri | no |
| L5 | Le gemme e i loro prezzi | no |
| L6 | Fili, caratteri e conteggi nel Focus | **sì**, nella scena di prova |
| L7 | Le carte gemma al level-up | **sì** |
| L8 | Il carattere scritto dove si sceglie una mossa | **sì** |
| L9 | Tutto nella partita normale, via la demo | **sì, è la prova vera** |

## Global Constraints

- Regole di `CLAUDE.md`: numeri solo nei `.tres`; niente `Engine.time_scale`; niente nodo per nemico; sistemi collegati a segnali; nessuna funzione di domanda nuova sull'orda; GDScript tipizzato; commenti brevi in italiano.
- I mostri in campo sono 2, 3 o 4, più fino a 2 in riserva.
- A terra si disegna solo con `TerrainData.ground(terrain, punto, alzata)`.
- Massimo 20 legati; filo di chi muore entro 6; fili 2 s dopo la raffica, 8 s con Chiusura; tetto di crescita 2,2; attesa dei colpi lenti al massimo 1 s; cadute lungo i fili al massimo 25 Focus e 20 di carica per raffica.
- `trait` è una parola riservata di GDScript: nel codice il carattere si chiama `character`.
- Le firme dei segnali che esistono non cambiano (Godot dà errore se un segnale manda più argomenti di quanti ne prende chi ascolta): si aggiungono segnali nuovi.
- Con `links_config` vuoto ogni prova che esiste oggi deve dare lo stesso risultato di prima.
- Ogni passo finisce con: importazione senza errori di script, la sua prova, le prove vicine, una voce nel diario, un commit con le righe di attribuzione.

Comando delle prove (codice d'uscita 0 = tutto bene): `tools/godot.sh --headless --path . res://scenes/tests/<nome>.tscn -- --quit-at-end`

## Review Focus

1. **Il mostro con Quarta corda va KO con quattro mosse in coda:** la sua mossa si perde senza rimborso, ne restano tre e la raffica parte. (L5)
2. **Un level-up, un'evoluzione o il patto si apre mentre i fili sono accesi:** a gioco fermo i fili non scadono. (L3)
3. **Un cambio con la riserva toglie la prima mossa della coda:** l'anteprima e i caratteri si ricontano, e torna solo il Focus di quella mossa. (L5, L6)
4. **Tutti i nemici muoiono al primo colpo e nessuno è vicino:** la catena è vuota, la mossa dopo colpisce normalmente, niente errori. (L3)
5. **Nessuna mossa può ricevere una gemma al primo level-up:** escono tre carte normali, niente posti vuoti. (L7)

## Una correzione al progetto (da confermare)

Il progetto dice: "Se Quarta corda esce con quattro mosse in coda, esce anche l'ultima". È un errore di conto di Claude: tolta lei ne restano tre, che ci stanno. Togliere anche l'ultima sarebbe una punizione senza motivo. In questo piano **le altre tre restano**. Con l'ok al piano si corregge anche il progetto.

## I file

| File | Compito |
| --- | --- |
| `scripts/resources/move_character_data.gd`, `data/characters/*.tres` (12) | un carattere: chiave, nome, quando vale, frasi |
| `scripts/resources/move_gem_data.gd`, `data/gems/*.tres` (9) | una gemma: chiave, nome, frasi, prezzo |
| `scripts/resources/links_config.gd`, `data/config/links.tres` | tutti i numeri e gli elenchi |
| `scripts/systems/link_rules.gd` | regole pure, senza stato |
| `scripts/systems/link_shot.gd` | una mossa della raffica in volo |
| `scripts/systems/horde_links.gd` | i fili (estende `horde.gd`; lo usa `scenes/horde.tscn`) |
| `scripts/ui/link_view.gd`, `scenes/link_view.tscn` | i fili sul campo e "N LEGATI" |
| `squad.gd`, `time.gd`, `all_out.gd`, `progression.gd` | gli agganci, pochi e raggruppati |

---

### Task 1 (L1): i dati

**Files:**
- Create: `scripts/resources/move_character_data.gd`, `move_gem_data.gd`, `links_config.gd`; `data/characters/` (12), `data/gems/` (9), `data/config/links.tres`
- Modify: `scripts/resources/technique_data.gd` (campo `character`), i 90 file delle mosse, `scripts/ui/technique_info.gd`
- Test: `scenes/tests/test_link_data.tscn`, `scripts/ui/link_data_test.gd`

**Interfaces — Produces:**
- `MoveCharacterData`: `enum Id { NONE, OPENER, ANCHOR, HELPER, PIVOT, SNOWBALL, SAP, FUSE, CLOSER, BLASTER, HARVEST, HOOK, DOMINO }`, `enum When { ALWAYS, FIRST, NOT_LAST, MIDDLE, NOT_FIRST, LAST }`; `id`, `when`, `display_name`, `when_text`, `text`.
- `MoveGemData`: `enum Id { NONE, DOUBLE, MIRROR, FOURTH, RECALL, STUBBORN, RELAY, LONG_THREAD, DOUBLE_KNOT, LOAN }`; `id`, `display_name`, `text`, `price_text`, `focus_cost: float`, `cooldown_multiplier: float`, `damage_multiplier: float`; `var second: MoveCharacterData` (solo sulla copia di Doppia natura).
- `LinksConfig`: `characters: Array[MoveCharacterData]`, `gems: Array[MoveGemData]`, i numeri della demo coi nomi di `linked_config.gd`, più `growth_cap = 2.2`, `landing_wait_max = 1.0`, `settle_seconds = 0.25`, `linked_focus_max = 25`, `linked_charge_max = 20`.
- `TechniqueData.character: MoveCharacterData`; `TechniqueData.strikes_at_launch() -> bool` (falso per scudi, potenziamenti, trappole, evocazioni, barriere, esche, aghi e ritorno: l'elenco è `_is_neutral` della demo).
- `TechniqueInfo.character_line(move: TechniqueData, gem: MoveGemData = null) -> String`: `"Detonatore · se è l'ultima, ogni legato scoppia…"`, e su una seconda riga la gemma col prezzo. `TechniqueInfo.notes(move, gem = null) -> String`: quella più `duel_line`.

- [ ] **Step 1: scrivi la prova** con questi controlli: tutte le 90 mosse (firme, 8 elementi, corpo) hanno un carattere; i numeri per carattere sono Apripista 8, Ancora 7, Spalla 12, Perno 7, Valanga 8, Linfa 7, Miccia 5, Chiusura 9, Detonatore 6, Raccolto 6, Gancio 8, Domino 7; ogni mossa con `strikes_at_launch() == false` ha solo HELPER, CLOSER, PIVOT o SAP; nessun carattere contraddice le alterazioni `FIRST`/`LAST` della mossa e del suo gesto; le quattro mosse d'inizio di ogni linea hanno quattro caratteri diversi; ogni gemma ha `price_text` non vuoto; prezzi: DOUBLE, MIRROR e RECALL 10 Focus, STUBBORN danno ×0,75, RELAY danno ×0,5, FOURTH, LONG_THREAD e DOUBLE_KNOT ricarica ×1,5.
- [ ] **Step 2: lanciala**, deve fallire (campi mancanti).
- [ ] **Step 3: scrivi le risorse e i dati.** L'assegnazione è la tabella della spec, parte 2. I 90 file si modificano con uno script Python usa e getta che aggiunge solo la riga `character` e il suo `ext_resource`.
- [ ] **Step 4: rilancia**, tutto bene; `git diff --stat data/moves` mostra 90 file con le sole righe aggiunte.
- [ ] **Step 5: commit** "Colpi legati, passo L1: un carattere per ogni mossa".

### Task 2 (L2): le regole pure

**Files:**
- Create: `scripts/systems/link_rules.gd`
- Test: `scenes/tests/test_link_rules.tscn`, `scripts/ui/link_rules_test.gd`

**Interfaces — Produces** (`class_name LinkRules extends RefCounted`, tutte `static`):
- `holds(when: MoveCharacterData.When, place: int, total: int) -> bool`
- `active_at(moves: Array[TechniqueData], gems: Array[MoveGemData], place: int) -> Array[MoveCharacterData.Id]`
- `scale_at(moves, gems, place, linked: int, config: LinksConfig) -> float`: Apripista × Spalla prima × Valanga, mai oltre `growth_cap`.
- `grow(move: TechniqueData, outside: Dictionary, scale: float, config: LinksConfig) -> Dictionary`: allarga `radius`, `width`, `hit_radius`, `burst_radius`, `angle_degrees` (massimo 360) e, per linee e coni, `attack_range` della metà. `outside` sono i valori fuori dalla raffica. Risponde i valori cambiati, da rimettere dopo. Per ogni numero: `maxf(adesso, minf(adesso × scala, fuori × tetto))`, così un'alterazione che da sola supera il tetto resta com'è.
- `capacity(gems: Array[MoveGemData], base: int) -> int`: `base`, o `base + 1` se c'è FOURTH.
- `is_free(gems: Array[MoveGemData], place: int) -> bool`: LOAN su sé, o RELAY sulla mossa prima.
- `cost(base: float, repeat_cost: float, share: float, repeat: int, gems: Array[MoveGemData], place: int) -> float`: 0 se gratis; altrimenti `(base + repeat_cost × repeat) × share + focus_cost`; `repeat` conta 0 se in coda c'è FOURTH.
- `useful_gems(move: TechniqueData, config: LinksConfig) -> Array[MoveGemData]`: toglie LONG_THREAD se la mossa non colpisce; RELAY e STUBBORN se non fa danno (`damage` e `damage_per_second` a 0); STUBBORN su HOOK, DOMINO e HELPER.
- `second_characters(move, config) -> Array[MoveCharacterData]`: mai il suo; per chi non colpisce solo HELPER, CLOSER, PIVOT, SAP.

- [ ] **Step 1: scrivi la prova**: `holds` per code da 1 a 4 in tutti i posti; Perno mai attivo con 2 mosse; Testarda attiva ovunque; Specchio al primo posto non aggiunge niente e copia solo il carattere fisso di una Doppia natura; Apripista + Valanga con 20 legati non supera 2,2; una linea che cresce ×2 è lunga ×1,5; un'alterazione che raddoppia un cono, con Apripista, resta ×2 di lunghezza; costi: 25, 35 per la seconda dello stesso mostro, 0 dopo Staffetta anche per la seconda dello stesso mostro con Specchio, quattro mosse con Quarta corda messa per prima = 100 anche con 2 mostri; con lo sconto di Affilatura il supplemento della gemma resta 10.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi `link_rules.gd`.**
- [ ] **Step 4: rilancia**, tutto bene.
- [ ] **Step 5: commit** "Colpi legati, passo L2: le regole".

### Task 3 (L3): i fili nell'orda

**Files:**
- Create: `scripts/systems/link_shot.gd`, `scripts/systems/horde_links.gd`
- Modify: `scripts/systems/horde.gd` (l'annuncio dei nemici a terra in `on_area_damage_requested` passa da un metodo `_report_knockdowns(count: int)`), `scenes/horde.tscn` (usa `horde_links.gd`)
- Test: `scenes/tests/test_link_horde.tscn`, `scripts/ui/link_horde_test.gd`

**Interfaces — Produces:**
- `LinkShot extends RefCounted`: `technique: TechniqueData`, `active: Array[MoveCharacterData.Id]`, `gem: MoveGemData`, `double_hit: bool`, `last: bool`, `strikes: bool`, `point: Vector2`, `landing: float`.
- `HordeLinks extends Horde`: `@export var links_config: LinksConfig`; `on_link_shot_started(shot: LinkShot)`, `on_focus_changed_links(active: bool)`; segnali `links_changed(count: int)`, `links_hit(count: int, point: Vector2)`, `links_broken`, `links_burst(points: PackedVector2Array, radius: float, color: Color)`, `link_positions_changed(positions: PackedVector2Array)`, `linked_knocked_down(count: int)`, `link_heal_requested(fraction: float)`, `link_focus_requested(amount: float)`.

**Come lavora, dove cambia dalla demo** (il resto segue `linked_horde.gd`):
- Ogni nemico legato è "di prima" o "fresco" (legato dalla mossa in corso). Una mossa può arrivare a pezzi (foglie, cerchi divisi): **corre lungo i fili una volta sola**, al primo pezzo che tocca uno "di prima".
- La mossa **si chiude** dopo `settle_seconds` di gioco dal suo primo colpo, o quando ne parte un'altra. Solo allora si decide se la catena è spezzata (ha preso qualcuno ma nessuno "di prima", e non è un Gancio) e agiscono Perno, Linfa, Raccolto, Detonatore e Prestito. Ancora, Miccia e Domino agiscono sul colpo.
- Chi non colpisce si chiude subito: Perno, Linfa e Chiusura valgono sui legati che ci sono, attorno a `point`.
- Chi muore da legato, o ucciso dal colpo che lo legava, passa il filo al più vicino entro `heir_radius` che sia slegato e non preso dallo stesso colpo. Gli élite no.
- Mentre un colpo corre lungo i fili, gli élite prendono danno ma non tacche di Squilibrio, e le cadute si annunciano con `linked_knocked_down` invece che con `enemies_knocked_down`. `enemies_knocked_down_by` (obiettivi) resta.
- Il tempo dei fili scorre col tempo di gioco, non scorre nel Focus, e comincia dopo `landing` dell'ultima mossa.

- [ ] **Step 1: scrivi la prova** (12 nemici fermi con molta vita, come `_stage` della demo; i colpi passano da `on_area_damage_requested`). Controlli: 6 presi = 6 legati; un colpo su uno arriva a tutti e 6; un colpo su slegati spezza e lega i nuovi; un colpo a vuoto non cambia niente; massimo 20; una mossa in tre pezzi con solo il terzo su un legato non spezza e colpisce ogni legato una volta; una seconda ondata di danno a terra lega ma non corre; un carattere per volta con l'effetto della spec e i tetti (Linfa 15%, Raccolto 40 Focus); Nodo doppio = due colpi a chi era già legato; Prestito = zero fili dopo; élite legato: danno sì, tacche 0, ma colpito direttamente 1, e Perno e Ancora non lo muovono e non lo inchiodano; fili accesi, Focus riaperto e nuova raffica su un legato: la catena continua; 20 deboli a terra lungo il filo = `linked_knocked_down(19)` e `enemies_knocked_down(1)`; Domino non annuncia niente; filo di chi muore al più vicino, e mai oltre 6; **tutti morti e nessuno vicino: 0 legati e il colpo dopo funziona**; **con `sim_speed` 0 per 5 s i fili restano**, a gioco normale spariscono dopo 2 s, 8 con Chiusura; attacco base con Chiusura: corre se tocca un legato, non lega e non spezza se tocca uno slegato; con `links_config` vuoto zero fili e gli stessi danni di `Horde`.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi `link_shot.gd` e `horde_links.gd`**, e i due ritocchi.
- [ ] **Step 4: rilancia**; poi le prove di oggi che usano l'orda (`test_reactions*`, `test_elite*`, `test_moves*`, `test_monster_ko`): stesso esito di prima.
- [ ] **Step 5: commit** "Colpi legati, passo L3: i fili fra i nemici".

### Task 4 (L4): la raffica coi caratteri

**Files:**
- Modify: `scripts/systems/squad.gd` (`_launch`, `_update_queue`, `_start_cooldown`), `scripts/systems/time.gd`, `scripts/systems/all_out.gd`, `scripts/systems/tamer.gd`, `scripts/resources/technique_data.gd`, `scenes/main.tscn` (collegamenti; `links_config` ancora vuoto)
- Test: `scenes/tests/test_links.tscn`, `scripts/ui/links_test.gd`: apre `scenes/main.tscn` e dà `links_config` a orda, Squadra e viste prima di metterla in scena. È anche la scena che prova Davide.

**Interfaces — Produces:**
- `TechniqueData.landing_seconds(origin: Vector2, target: Vector2) -> float`: distanza / `dash_speed` per LEAP_AND_BURN e BURROW, `fuse_seconds` per gli scoppi a tempo, altrimenti 0 (gli stessi conti di `combat.gd`).
- `Squad.links_config: LinksConfig`; segnali `link_shot_started(shot: LinkShot)` (subito prima di `technique_launched`) e `landing_awaited(seconds: float)`; `on_links_changed(count: int)`.
- `TimeSystem.on_landing_awaited(seconds)`: la carica del colpo dopo comincia solo a colpo arrivato. `TimeSystem.on_linked_knocked_down(count)` e `AllOutSystem.on_linked_knocked_down(count)`: il conto di sempre, col tetto per raffica; si azzera alla chiusura del Focus.
- `Tamer.on_link_heal_requested(fraction)`; `link_focus_requested` va a `TimeSystem.on_focus_granted`.
- `linked_knocked_down` va anche alle funzioni `on_enemies_knocked_down` di suoni, camera e cinema.

- [ ] **Step 1: scrivi la prova**: Apripista al primo posto ha raggio ×1,6 nel colpo e il numero di prima subito dopo; al secondo no; Spalla allarga quella dopo; Powder Keg poi Skybolt: il primo colpo di Skybolt arriva dopo lo scoppio, e l'attesa non supera 1 s; due mosse normali partono a 0,18 s come oggi; una coda di cui la prima mossa è saltata riconta i posti; 20 cadute lungo i fili danno 25 Focus e, col Cacciatore, 20 di carica, e la raffica dopo può darne altri.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi gli agganci.** In `_launch`: prima `_burst_alterations`, poi `LinkRules.grow` coi valori di `burst_before` come `outside`; si rimette tutto dopo il lancio.
- [ ] **Step 4: rilancia**, più `test_autoplay` per 60 s con `links_config` vuoto e pieno: nessun errore.
- [ ] **Step 5: commit** "Colpi legati, passo L4: la raffica coi caratteri".

### Task 5 (L5): le gemme e i prezzi

**Files:**
- Modify: `scripts/systems/squad.gd`, `scripts/systems/time.gd`, `scripts/ui/technique_wheel.gd`, `scripts/ui/focus_cut_in.gd`, `scenes/main.tscn`
- Test: `scenes/tests/test_link_gems.tscn`, `scripts/ui/link_gems_test.gd`

**Interfaces — Produces:**
- `Squad._technique_gems: Array[MoveGemData]`, in parallelo a `_technique_upgrades` in **tutti** i punti dove quello cambia (aggiunta, sostituzione, riordino); `Squad.set_gem(slot: int, gem: MoveGemData)`; segnale `technique_gems_changed(gems: Array[MoveGemData])`.
- Segnali nuovi della Squadra: `technique_priced(gem_cost: float, free: bool, gifted: bool, no_repeat: bool)`, subito prima di `technique_queued`; `technique_lost(place: int)` quando una mossa salta per KO.
- `TimeSystem`: segnale `queue_paid_changed(paid: PackedFloat32Array)`; lista del Focus e presentazione leggono da lì il costo delle mosse in coda, invece di rifare il conto. Il costo di quella ancora da scegliere lo dà `LinkRules.cost`.

**Regole:** il rimborso di Staffetta è il pagato meno il risparmio dato, mai sotto zero; se si toglie la mossa regalata il risparmio torna a zero. La coda si controlla con `LinkRules.capacity` contando anche la mossa che entra, quindi Quarta corda può essere la quarta. Se lei esce, le altre tre restano (vedi "Una correzione al progetto"). `technique_lost` toglie dal conto il posto giusto (oggi si toglie sempre il primo).

- [ ] **Step 1: scrivi la prova**: prezzo e rimborso di ogni gemma; con 0 Focus si conferma Prestito e la mossa dopo Staffetta, non le altre; Staffetta tolta dal cambio con la riserva dopo aver regalato 25: tornano 0; quattro mosse con Quarta corda, una quinta rifiutata; **KO del mostro con Quarta corda, quattro mosse di mostri diversi in coda (Specialista): Focus della sua perso, le altre tre partono, e una quarta non entra più**; KO in mezzo alla coda e poi cambio con la riserva: torna il costo giusto; **cambio che toglie la prima mossa: torna solo il suo**; Richiamo ultima = ricarica 0, seconda di tre = ricarica normale; ricarica ×1,5; danno ×0,75 e ×0,5 solo per quel lancio; gemma tenuta con evoluzione e riserva, persa con la mossa sostituita.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi il codice.**
- [ ] **Step 4: rilancia**, più `test_reserve_swap`, `test_monster_ko`, `test_cut_in`, `test_reactions_systems`.
- [ ] **Step 5: commit** "Colpi legati, passo L5: le gemme e i prezzi".

### Task 6 (L6): cosa si vede e si sente nel Focus

**Files:**
- Create: `scripts/ui/link_view.gd`, `scenes/link_view.tscn`, `data/sounds/link_run.tres`, `data/sounds/link_snap.tres`
- Modify: `horde_links.gd` (anteprima), `aim_preview.gd`, `technique_wheel.gd`, `focus_cut_in.gd`, `tools/sfx_bake.py`, `sounds.gd`, `data/config/sounds.tres`, `scenes/main.tscn`
- Test: `scenes/tests/test_link_focus.tscn`, `scripts/ui/link_focus_test.gd`

**Interfaces — Produces:**
- `LinkView.link_preview_requested(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array)`, al più ogni 0,08 s; `aims` ha due punti per mossa, e la mossa che si mira è l'ultima.
- `HordeLinks.on_link_preview_requested(...)` risponde con `link_preview_changed(reach: PackedInt32Array, broken: PackedByteArray, scales: PackedFloat32Array, linked: PackedVector2Array)`.
- `AimPreview.on_link_preview_changed`: disegna l'area della mossa mirata alla misura che avrà davvero; alla conferma manda i punti della mossa **non** allargata, perché la allarga la Squadra.
- `TechniqueWheel` e `FocusCutIn` ascoltano lo stesso segnale: carattere acceso o spento accanto a ogni posto, "prende N", "arriva a N", o "si spezza" in rosso; la coda disegna 4 posti quando la capacità è 4.

- [ ] **Step 1: scrivi la prova**: con nemici fermi che non muoiono, per 20 code a caso senza Perno e senza Thunderhead, Downpour, Crystal Shower e Needlestorm, `reach` è uguale ai nemici colpiti davvero; un'area allargata disegnata è grande come quella del colpo; carattere acceso o spento secondo `LinkRules.active_at`; **togliere la prima mossa ricalcola le altre**; con `links_config` vuoto non si vede niente di nuovo; le scritte stanno nei riquadri con 4 mosse e i nomi più lunghi.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi il codice e sforna i due suoni.**
- [ ] **Step 4: rilancia**, più `test_terrain_focus`, `test_aim`, `test_cut_in`. Con `xvfb-run` fotografa il Focus con 2, 3 e 4 mostri, su una collina e con la camera girata, e **guarda** le immagini: niente scritte una sull'altra, fili leggibili.
- [ ] **Step 5: commit** "Colpi legati, passo L6: i fili nel Focus". Da qui Davide può provare `test_links.tscn`.

### Task 7 (L7): le carte gemma

**Files:**
- Create: `data/cards/gemma.tres`
- Modify: `scripts/resources/card_data.gd` (`Kind.GEM` in fondo, campo `gem`), `scripts/resources/progression_config.gd` e `data/config/progression.tres` (`monster_gem_share`), `scripts/systems/progression.gd`, `scripts/systems/squad.gd` (`on_card_applied`), `scripts/ui/playtest_log.gd`, `scenes/main.tscn`
- Test: `scenes/tests/test_gem_cards.tscn`, `scripts/ui/gem_cards_test.gd`

**Interfaces — Consumes:** `LinkRules.useful_gems`, `second_characters`, `Squad.set_gem`, `technique_gems_changed`. **Produces:** `ProgressionSystem.gem_options_of(slot: int) -> Array` di `[mossa, gemma]`, senza quella che la mossa ha già.

**Regole:** quote dentro le carte di un mostro 15, 25, 15, 15, 10 e gemma 20 (nell'ordine della spec). Con `links_config` vuoto la carta gemma non è fra le candidate e tornano le quote di oggi. Fino alla prima scelta fatta, una delle tre carte è una gemma, in un posto a caso, anche dopo una rimescolata. La fascia mostra "GEMMA: prima ▶ dopo", la frase col prezzo e "Nel duello non vale".

- [ ] **Step 1: scrivi la prova**: 2000 proposte con seme fisso danno le quote entro 2 punti; la prima scelta ha sempre almeno una gemma, anche rimescolata; mai una gemma che `useful_gems` scarta; mai a chi è in riserva; Doppia natura scrive il secondo carattere e la Squadra applica proprio quello; prendere una seconda gemma sostituisce la prima e lascia i potenziamenti; una mossa con 3 tipi può prendere la gemma; **senza gemme possibili escono tre carte normali**.
- [ ] **Step 2: lanciala**, deve fallire.
- [ ] **Step 3: scrivi il codice.**
- [ ] **Step 4: rilancia**, più `test_card_facts` e `test_level_up`; guarda una schermata con la carta gemma.
- [ ] **Step 5: commit** "Colpi legati, passo L7: le carte gemma".

### Task 8 (L8): il carattere dove si sceglie una mossa

**Files:**
- Modify: `move_choice.gd`, `learn_move_screen.gd`, `evolution_screen.gd`, `pact_screen.gd`, `squad_select.gd`, `progression.gd` (carta "mossa nuova"), `technique_wheel.gd` (foglietto in fondo)
- Test: le prove delle schermate che ci sono (`test_learn_screen`, `test_evolution_screen`, `test_pact_screen`, `test_squad_screen`, `test_card_facts`), con un controllo in più ciascuna

**Come:** dove oggi si usa `TechniqueInfo.duel_line` per `facts.duel` si usa `TechniqueInfo.notes`, così il carattere sta nella banda della frase del duello. Il carattere si scrive solo se la schermata ha `links_config`. Nella pagina "quale mossa lasci" si legge anche la gemma che si perde.

- [ ] **Step 1: aggiungi i controlli**: il carattere si legge su ogni mossa proposta; il testo più lungo (carattere, gemma e duello) sta nel bordo anche nelle fasce `compact` e `slim`; senza `links_config` i testi sono quelli di oggi.
- [ ] **Step 2: lanciale**, devono fallire i soli controlli nuovi.
- [ ] **Step 3: scrivi il codice.**
- [ ] **Step 4: rilanciale**, e guarda una schermata per tipo.
- [ ] **Step 5: commit** "Colpi legati, passo L8: il carattere nelle schermate di scelta".

### Task 9 (L9): nella partita vera

**Files:**
- Modify: `scenes/main.tscn` (`links_config` a tutti), `scripts/ui/autoplay_test.gd`, `scripts/ui/squad_select.gd`, `scenes/squad_select.tscn`, `project.godot`, `docs/DESIGN.md`, `docs/MOSSE.md`, `docs/DIARIO.md`, `CLAUDE.md`
- Delete: `scripts/linked_spike/`, `scenes/tests/test_linked_shots.tscn`, `data/config/linked_shots.tres`, l'azione `open_linked_demo` (la rimozione della demo è approvata nella spec, parte 6)

- [ ] **Step 1: accendi i colpi legati** in `scenes/main.tscn` e aggiungi il tasto di debug **F9: una gemma a caso** (azione `debug_gem`, come F7 e F8).
- [ ] **Step 2: la partita automatica** scrive nel registro raffiche, legati per colpo, catene spezzate, gemme prese e Focus tornato dai fili; tre partite fino a 10:00, una per classe, e una con `--pact --duel`: nessun errore di script.
- [ ] **Step 3: prova con 300 nemici e 20 legati**: tempo per fotogramma dell'orda con e senza fili, scritto nel diario. Se cresce più del 10% si alleggerisce prima di andare avanti.
- [ ] **Step 4: togli la demo**; `grep -rn "linked_spike\|linked_demo\|linked_shots"` fuori da `docs/` non trova niente.
- [ ] **Step 5: lancia tutte le scene di `scenes/tests/`** e confronta gli esiti con quelli di `main`.
- [ ] **Step 6: aggiorna i documenti**: regole in `DESIGN.md` (Sistema Focus, Level-up, Decisioni), carattere di ogni mossa in `MOSSE.md`, sezione in `CLAUDE.md` con "una mossa nuova deve avere anche il suo carattere", voce nel diario.
- [ ] **Step 7: commit** "Colpi legati, passo L9: nella partita vera", e a Davide la spiegazione di come provarlo.

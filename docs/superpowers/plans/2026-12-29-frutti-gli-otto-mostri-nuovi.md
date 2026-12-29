# I frutti dell'attacco base: gli otto mostri nuovi — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** i 45 frutti funzionano anche su falena, scarabeo, barracuda, sfinge, squalo, lombrico, coniglio e leone, ognuno col suo modo di attaccare, nell'orda e nel duello.

**Architecture:** nessun sistema nuovo. Ogni mostro riceve la sua scheda (`BaseShotData`) e i suoi disegni; i tre rami di `Squad._update_base_attack` che ancora colpiscono da soli (PROJECTILE, GLANCE, SENTRY) passano da `SquadFruits`, come gli altri dal passo F2. Tre capacità nuove, tutte dati: il colpo che parte dal domatore, quello che sceglie chi ha meno presagi e li lascia, quello che cresce con la riserva.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati scritti da `tools/fruits.py`, disegni di `tools/vfx_fruits.py` e `tools/vfx_duel_base.py`.

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`. Modello: `2026-12-28-frutti-f2-gli-altri-cinque.md` e `2026-12-28-frutti-duello-il-colpo-che-cambia-aspetto.md`, con le loro scelte.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-29 ("Approvo, costruisci"), compresi i colpi di sfinge e coniglio che partono dal domatore. Tutto di fila, un controllo indipendente alla fine.**

**Cosa potrai fare.** Quello che fai già con gli altri otto: **F5** in partita o nel duello di prova, **Q** la pagina, **1-9** il frutto, **E** il mostro dopo, **X** svuota. Nessuno dirà più che non può mangiare.

**Cosa vedrai**

| | Oggi | Se il colpo vola (Boomerancia, Orbitangerino e simili) | Raggio (Susinferno) |
| --- | --- | --- | --- |
| **Falena** | un occhio si apre su un nemico lontano e gli lascia un presagio | occhi rosa che volano fra i nemici e lasciano un presagio a chi toccano | uno sguardo fisso, con occhi che si aprono lungo la linea |
| **Scarabeo** | una vampata attorno a sé | una palla di brace che rotola: più è caldo, più è grossa | una lingua di brace corta e larga |
| **Barracuda** | un colpo dritto | un siluro d'acqua con un anello acceso attorno | un getto sottile e lunghissimo |
| **Sfinge** | una scheggia sul nemico più vicino a te | schegge di pietra che partono **da te** e ti girano attorno | una raffica di sabbia e schegge che parte da te |
| **Squalo** | una testata lenta e forte | una testa di martello d'acciaio che travolge la fila | magli che battono uno dietro l'altro |
| **Lombrico** | una scintilla veloce | la scintilla corre nel terreno e lascia una fila di vetri appuntiti | una siepe di vetro sempre accesa |
| **Coniglio** | una spina sul nemico più vicino a te | spine curve che partono **da te** e ti girano attorno | un tralcio di spine che parte da te |
| **Leone** | un soffio su un nemico lontano | un ricciolo di vento che rotola e spettina la fila | una corrente larga e lunga |

Gli altri frutti fanno quello che fanno già: raddoppiano, ingrandiscono, bruciano, scoppiano. Nel duello ognuno ha il suo colpo disegnato addosso al boss, che i frutti cambiano come per i primi otto.

**Scelte mie, da correggere se non ti tornano:**

- **Sfinge e coniglio attaccano da te, non da loro.** Sono i due che ti difendono: oggi colpiscono chi ti sta più vicino, dovunque siano. Quindi coi frutti le schegge e le spine girano attorno a te, e diventano uno scudo che fa danno. È la cosa che li rende diversi da tutti gli altri.
- **La falena lascia presagi solo col colpo vero,** non con le copie. Però se quello vero vola e passa in mezzo a dieci nemici, ne lascia uno a testa: è il suo modo di guadagnarci. Il massimo per nemico resta tre.
- **Falena e leone oggi colpiscono un nemico solo.** Resta così coi frutti normali. Con Cocomerone, o se il colpo vola, prendono tutti quelli che toccano.
- **Le riserve non si riempiono coi frutti:** anelli, sigilli, pressione, sorriso e semi restano legati alle mosse, come oggi. L'unica che conta è il calore dello scarabeo, che già allarga il suo attacco.
- **Il lombrico che ti fa da scudo smette di attaccare,** come oggi: anche il raggio si spegne. I colpi già in giro restano.

**Non c'è:** i modelli dei frutti (F4), gli alberi (F5), il bilanciamento (F6). Albiscossa resta forte com'è finché non decidi.

**La domanda per te:** ti va che i colpi di sfinge e coniglio partano da te?

## Global Constraints

- **Senza frutti niente cambia**, cifra per cifra: `tools/horde_fingerprint.gd` uguale al ramo principale, e le prove di ognuno degli otto (`test_moth`, `test_scarab`, `test_barracuda`, `test_sphinx`, `test_shark`, `test_worm`, `test_rabbit`, `test_lion`, e quelle del duello).
- Mai un `if` sul nome di un mostro o di un frutto: le differenze sono campi di `BaseShotData`, scritti dalle tabelle `SHOTS` e `SHEETS` di `tools/fruits.py`.
- Nessuna funzione di domanda nuova all'orda: la falena usa `nearest_enemy_position(..., least_omens = true)`, che c'è già.
- Le meccaniche del mostro (presagi) solo dal colpo originale. Le copie sugli élite fanno `copy_elite_share`.
- La portata di un colpo che vola non è mai più corta di quanto il mostro vede oggi.
- Tutto col tempo del gioco; niente nodi per colpo; il peggiore dei casi non pesa più di quello di oggi (3,4 ms con 300 nemici).
- Domatore e segni a terra si vedono sempre sopra i colpi, anche con schegge e spine attorno a lui.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Braccio destro della sfinge** (risponde a chi ti colpisce con `_throw_splinter`): coi frutti la scheggia di risposta è cambiata come le altre, e non sposta né carica né attesa dell'attacco normale. (Task 3)
2. **Il domatore salta di colpo** (scatto, scesa dalla sella, scena) con schegge in orbita attorno a lui: ripartono dal posto nuovo, nessuna traversa la mappa facendo danno. (Task 3)
3. **La falena con Orbitangerino o Boomerancia maturo:** i presagi arrivano al massimo di sempre e non oltre, élite compresi, e Doomlight li accende. (Task 2)
4. **Lo scarabeo che passa da freddo a pieno a metà volo o a metà raggio:** il colpo in aria resta com'è nato, il dopo è più grosso; mai oltre `size_most`. (Task 2)
5. **Il lombrico che copre il domatore con Susinferno,** e chi cambia posto con la riserva: niente raggio acceso senza padrone. (Task 4)
6. **Camamelonte fra un mostro che attacca da sé e uno che attacca dal domatore:** chi prende la forma della sfinge parte dal domatore, la sfinge che prende quella del furetto parte da sé. (Task 3)

## I file

| File | Cosa cambia |
| --- | --- |
| `scripts/resources/base_shot_data.gd`, `tools/fruits.py`, `data/base_shots/*.tres`, `data/monsters/*.tres` | tre campi, otto schede |
| `scripts/systems/squad.gd` | rami PROJECTILE, GLANCE, SENTRY e GROUND_SLAM; `_throw_splinter` |
| `scripts/systems/squad_fruits.gd`, `fruit_shots.gd`, `fruit_beams.gd`, `fruit_guests.gd` | da dove parte il colpo, presagi, misura del calore |
| `tools/vfx_fruits.py`, `tools/vfx_duel_base.py` | 16 disegni per l'orda, 16 per il duello |
| `scripts/ui/fruit_eight_test.gd`, `scenes/tests/test_fruit_eight.tscn` | le prove degli otto, un gruppo per mostro |
| `fruit_attacks_test.gd`, `fruit_body_test.gd`, `duel_fruits_test.gd`, `duel_fruit_look_test.gd`, `fruit_tour.gd` | gli elenchi di mostri si leggono da chi ha la scheda, non scritti a mano |

---

### Task 1: Le schede e i disegni dell'orda

**Interfaces — Produces** (in `BaseShotData`; coi valori di partenza le otto schede di oggi restano identiche):

```gdscript
@export var from_tamer: bool = false   # parte dal domatore, e gli gira attorno (sfinge, coniglio)
@export var one_only: bool = false     # sul posto prende un nemico solo, finché un frutto non lo ingrandisce
@export var least_omens: bool = false  # cerca chi ha meno presagi, e il colpo vero ne lascia uno (falena)
```

| Scheda | radius | speed | reach | orbit | copy_gap | raggio: lungo, largo, gradi/s | altro |
| --- | --- | --- | --- | --- | --- | --- | --- |
| falena | 0.6 | 9 | 12 | 2.2 | 1.2 | 7, 0.5, 150 | at_target, one_only, least_omens |
| scarabeo | 0.8 | 6 | 6 | 2.0 | 1.4 | 3, 1.3, 200 | sul posto attorno a sé |
| barracuda | 0.35 | 16 | 9 | 2.2 | 0.6 | 9, 0.35, 90 | flies, pierces no |
| sfinge | 0.6 | 10 | 8 | 2.4 | 1.1 | 5, 0.8, 200 | at_target, one_only, from_tamer |
| squalo | 0.9 | 7 | 7 | 2.0 | 1.5 | 3.5, 1.2, 120 | at_target |
| lombrico | 0.45 | 13 | 7 | 1.6 | 0.8 | 4.5, 0.6, 300 | at_target, wake 3, beam_stands |
| coniglio | 0.35 | 12 | 7.5 | 2.0 | 0.7 | 4.5, 0.4, 300 | at_target, one_only, from_tamer |
| leone | 0.7 | 7 | 12 | 2.4 | 1.3 | 6, 1.1, 150 | at_target, one_only |

I 9 del barracuda sono quelli di `projectile_config.attack_range`: il colpo che vola vede lontano come oggi. Chi gira attorno a qualcuno che si sposta di più di `OWNER_JUMP` (3) in un fotogramma non lo insegue: vale già per i mostri, e deve valere per il domatore.

- [ ] **Step 1:** prove in `test_fruit_eight -- --only=schede`: ogni mostro del roster (`RosterLines.files()`) ha `base_shot`, `sheet`, `beam_sheet`; per ognuno `reach` ≥ quanto vede oggi; `python3 tools/fruits.py --check` dice 0. Falliscono.
- [ ] **Step 2:** campi, tabelle, schede.
- [ ] **Step 3:** disegni in `tools/vfx_fruits.py`. In volo: `fruit_eye`, `fruit_ember` (rotola), `fruit_torpedo`, `fruit_splinter`, `fruit_hammer`, `fruit_glass` (in piedi), `fruit_thorn`, `fruit_curl`. Raggi: `fruit_ray_gaze`, `fruit_ray_embers`, `fruit_ray_jet`, `fruit_ray_sand`, `fruit_ray_hammers`, `fruit_hedge` (in piedi), `fruit_ray_thorns`, `fruit_ray_wind`. Regole: colore dalla riga dell'elemento, niente bagliori, cose che corrono in avanti e mai strisce (diventano una stuoia), `fruit_eye` mai rosso.
- [ ] **Step 4:** anteprime guardate, import, prove verdi, `test_shader_warmup`; commit.

### Task 2: Falena, leone, scarabeo, barracuda

**Interfaces — Consumes:** i campi del Task 1. **Produces:** `SquadFruits.aim` cerca con `least_omens` se la scheda lo dice; `fire_area(..., boost, wider)` come oggi.

- [ ] **Step 1:** prove (`--only=falena|leone|scarabeo|barracuda`), che falliscono:
  - falena: senza frutti un colpo, un presagio, stessi segnali di prima; Doppianana = due nemici colpiti, **un** presagio; Boomerancia in mezzo a cinque nemici = un presagio a testa dal colpo vero; Orbitangerino maturo per 10 secondi = mai più di `omen_max` (élite `omen_elite_max`); sceglie chi ne ha meno anche coi frutti;
  - leone: un soffio non semina e non toglie semi, coi frutti nemmeno; uno solo col colpo normale, tutti quelli dentro con Cocomerone;
  - scarabeo: a calore pieno il colpo in volo ha raggio `radius * (1 + base_area_bonus)`; a zero quello della scheda; il colpo in aria non cambia se il calore cambia; Fragolosa maturo e calore pieno non passano `size_most`;
  - barracuda: senza frutti `base_attack_fired` come prima; Doppianana = due colpi; fermo a caricare gli anelli continua a farlo con qualunque frutto.
- [ ] **Step 2:** il ramo `_:` passa da `_fruits.aim` e `_fruits.fire_shot`; GLANCE da `aim` e `fire_area`; i presagi si mettono in `_volley` e `FruitShots.nth` li toglie alle copie; `one_only` diventa `single_target` in `_strike_spot` finché `made.size` è 1; il GROUND_SLAM passa il calore come misura della raffica (campo di `Volley`, letto alla nascita del colpo e a ogni scatto del raggio).
- [ ] **Step 3:** prove verdi, `test_moth`, `test_lion`, `test_scarab`, `test_barracuda`; commit.

### Task 3: Sfinge e coniglio

**Interfaces — Produces:** `SquadFruits.start_of(i: int, made: FruitRecipe, origin: Vector2) -> Vector2` (il domatore se `made.shot.from_tamer`, se no `origin`), usata da colpo, raggio e orbita; `FruitShots.home_of` riceve la scheda e risponde uguale.

- [ ] **Step 1:** prove (`--only=sfinge|coniglio`), che falliscono: senza frutti una scheggia sul più vicino al domatore, segnali di prima; Orbitangerino = gira attorno al domatore, col mostro lontano 8 unità; Boomerancia torna al domatore; Susinferno parte da lui; domatore spostato di 20 unità = nessun nemico colpito fra i due posti; Braccio destro coi frutti tira il colpo cambiato e `_attack_timer` resta com'era; Camamelonte nei due versi (Review Focus 6).
- [ ] **Step 2:** `_throw_splinter` passa da `aim` e `fire_area` con origine il domatore; `hold_beam` e `home_of` usano `start_of`.
- [ ] **Step 3:** foto con `test_fruit_tour`: con sei schegge e sei spine attorno, il domatore si vede sempre. Prove verdi, `test_sphinx`, `test_rabbit`; commit.

### Task 4: Squalo e lombrico

- [ ] **Step 1:** prove (`--only=squalo|lombrico`): passano già da `_repeat_hit`, quindi qui si guarda che la testata in volo travolga la fila e non spenda pressione; che la scintilla lasci tre vetri e li tolga; che `_bodyguard` spenga il raggio e lo riaccenda dopo; che uscendo in riserva non resti niente di acceso.
- [ ] **Step 2:** quello che manca (di sicuro: oggi `_bodyguard` esce prima di `hold_beam`, e un raggio acceso resta acceso); prove verdi, `test_shark`, `test_worm`; commit.

### Task 5: Il duello

- [ ] **Step 1:** gli elenchi di `test_duel_fruits` e `test_duel_fruit_look` presi da chi ha la scheda: falliscono per gli otto.
- [ ] **Step 2:** in `BASE_HITS`, colpo e raggio di ognuno (reazione del boss fra parentesi): falena occhio che si apre sul petto e sguardo fisso (SQUEEZE); scarabeo palla di brace che si spacca (PRESS); barracuda siluro che buca (PUSH); sfinge tre schegge piantate (TWIST); squalo martellata dall'alto (PRESS); lombrico vetri che spuntano dai piedi, `ROOTED` (SHOCK); coniglio spina curva che aggancia (PULL); leone ricciolo che lo spinge indietro (PUSH). Poi `vfx_bake`, `link_duel_hits.py`, `fruits.py`, import.
- [ ] **Step 3:** la tacca della falena resta una per attacco base; lo dice una prova con Doppianana. Lo stesso per `base_keeps` dello scarabeo.
- [ ] **Step 4:** foto di tutti e sedici col boss normale e col Padrone; prove `colpo`, `frutti`, `resta`, `test_duel_hud -- --only=fruits`, `test_duel_moth` … `test_duel_lion`; commit.

### Task 6: Prova generale

- [ ] Combinazioni: tre squadre in più in `CREWS` (`falena,scarabeo,barracuda`, `sfinge,squalo,lombrico`, `coniglio,leone,falena`), tutte le coppie e un sesto delle terne; nel duello `--only=tutte`. Nessun errore, nessun colpo dimenticato.
- [ ] Peso (`--only=peso --crew=4|5|6`), classifica dei 45 su falena, sfinge e lombrico: nessun frutto sotto il minimo di oggi (0,9; 0,75 per chi trattiene).
- [ ] Impronte senza frutti uguali al ramo principale.
- [ ] Misure: `test_autoplay` e `test_duel_balance` con e senza frutti per due squadre degli otto, nella tabella della spec.
- [ ] Revisione indipendente, correzioni con la prova prima.
- [ ] Filmati per Davide (orda e duello), documenti (CLAUDE.md, spec, DIARIO, scelte), PR.

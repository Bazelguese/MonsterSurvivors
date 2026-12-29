# I frutti dell'attacco base, F3: gli altri 37 — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** tutti i 45 frutti del catalogo funzionano su tutti e otto i mostri, da normali e da maturi, nell'orda e nel duello.

**Architecture:** la catena del colpo resta quella di F1 (`FruitRecipe` fa i conti, `FruitShots` muove, `HordeFruits` applica ai nemici, `DuelFruits` fa il duello). I frutti nuovi sono dati; il codice cresce di pochi pezzi per parte del colpo: come si dispongono le copie, cinque strade, quello che succede al tocco, quello che resta addosso a un nemico, tre trasformazioni.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati `.tres` scritti da `tools/fruits.py`, fogli del forno (`tools/vfx_fruits.py`).

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md` (catalogo, "Casi particolari", vincoli). Piani e scelte di F1, F2 e del duello: stessa cartella, `2026-12-28-frutti-*`.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28 ("Approvo, parti da F3a"): un giro alla volta, dopo ognuno il suo giudizio.**

**Sono tanti, quindi propongo tre giri.** Ogni giro finisce con un video e col tuo giudizio, e il successivo parte solo dopo.

| Giro | Quanti | Cosa cambia | Quali |
| --- | --- | --- | --- |
| **F3a** | 15 | la forma e la strada del colpo | Ventananas, Kumquattro, Ciliegemelle, Mirtilotto, Fantasmango, Concedro; Dattilografo, Mangostanco, Pompelmotore, Fragolosa; Pesca grossa, Trottoliva, Carambolata, Ananascosto, Avvocado |
| **F3b** | 19 | cosa succede a chi viene colpito | Trapera, Melagranata, Lamponembo, Coccolpo, Semelone, Succhiamora, Dominespola, Tamarapido; Languria, Scivolanana, Fiacco d'India, Cacaos, Albiscossa, Limalimone, Melamarcia, Ribrezzo, Nocciolo duro, Inchiodurian; Corazzucca |
| **F3c** | 3 | cos'è il colpo | Melontano, Camamelonte, Macedonia, e la prova di tutti e 45 insieme |

**Come li provi.** Sempre **F5**. I frutti diventano troppi per otto tasti: il pannello ha **pagine**, una per parte del colpo. **Q** volta pagina, **1-9** danno il frutto, **E** passa al mostro dopo, **X** svuota.

**Cosa fa ognuno, coi numeri** (segnaposto): è la tabella "I 37 frutti" qui sotto. Le frasi sono quelle che hai approvato; di nuovo c'è cosa fa ognuno da maturo.

**Scelte mie, da correggere se non ti tornano:**

- **Succhiamora, a vita piena, cura il domatore.** Nell'orda i mostri perdono vita solo contro gli élite: senza questo, per quasi tutta la partita il frutto non farebbe niente.
- **Fragolosa su chi si ferma al primo nemico** (aghi, scintille): ne attraversa due in più, se no non avrebbe tempo di crescere. Su chi colpisce sul posto cresce il colpo dopo.
- **Fantasmango si vede:** una sagoma chiara del mostro resta dove stava e ripete il gesto.
- **Avvocado:** i colpi in attesa attorno al domatore sono al massimo 8 per mostro, piccoli e bassi, così lui si vede sempre.
- **Corazzucca:** al massimo tre muretti per mostro; il quarto fa sparire il più vecchio.
- **Macedonia nel duello sorteggia a inizio giro**, non quando attacchi: la carta ti dice già quale frutto hai avuto e puoi decidere.
- **Mirtilotto nel duello** scrive sulla carta da quanto a quanto può fare.
- **Terrore, stordito e inchiodato** non hanno un elemento, quindi il colpo prende tre colori nuovi: viola pallido, bianco, arancio scuro.

**Non c'è:** i modelli (F4), gli alberi (F5), l'equilibrio (F6). Con F1 e F2 ho misurato che tre frutti maturi a testa rendono il Focus quasi inutile nell'arena; questi non lo risolvono. In F3c ti porto una classifica dei 45, dal più debole al più forte, che servirà per F6.

## Global Constraints

- **Senza frutti niente cambia**, cifra per cifra: `tools/horde_fingerprint.gd` (cinque righe uguali a `origin/main`), `test_duel_balance --squad=3 --duels=20 --seed=5` identico. Gli otto frutti di F1 restano identici.
- Mai un `if` sul nome di un mostro o di un frutto. Numeri solo nelle tabelle di `tools/fruits.py`.
- **Le copie portano tutto, tranne quello che le ha fatte, e nemmeno quello che ha fatto chi le ha fatte.** Uno sboccio nato da un acino non si divide e non pianta semi. Lo tiene `FruitRecipe.spent`, che passa di copia in copia.
- Esplosioni, fulmini e picciolo portano gli stati e basta: niente strade, niente altre esplosioni.
- Le meccaniche dei mostri (ardore, battito, batteria, carica) solo dal colpo vero. Le copie sugli élite fanno `copy_elite_share` (0.35), e così esplosioni, fulmini, semi, succhi e contagio del danno.
- Confusione, terrore, stordito, inchiodato: sullo stesso nemico al massimo una volta ogni 6 secondi, contando insieme tutti e quattro. Solo per i frutti: le mosse non cambiano.
- Uno stato lasciato da un frutto è uno stato vero. Reazioni e knockdown restano alle mosse.
- Gruppi già creati, niente nodi a ogni colpo; peggiore dei casi sotto 3 ms a fotogramma con 300 nemici. A gruppo pieno si perdono prima le copie.
- Domatore e segni a terra dei colpi in arrivo si vedono sempre sopra.
- Nel duello la carta e il colpo vero usano lo stesso conto (`DuelFruits`).
- Nessuna funzione di domanda nuova all'orda: solo `nearest_enemy_position` e segnali. `docs/DESIGN.md` non si tocca.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Frutti che generano colpi, insieme** (Uvalanga, Semelone, Fantasmango, Concedro, Mirtilotto, tutti maturi): il numero di colpi si ferma da solo, mai un giro senza fine. (Task 1, 2, 9)
2. **Il mostro se ne va** (riserva, a terra, patto, ricomincia) con fantasmi, semi, colpi in attesa e muretti ancora in campo: finiscono da soli e non passano al mostro che prende il suo posto. (Task 2, 4, 9)
3. **Un mostro solo in campo:** Concedro, Camamelonte e Ciliegemelle nel duello non fanno niente, senza errori, e la schermata lo dice. (Task 2, 5, 13)
4. **Élite e nemici che non si possono spostare** con Coccolpo, Inchiodurian, Nocciolo duro: valgono le riduzioni di sempre, e un inchiodato non vola via. (Task 7, 8)
5. **Il cambio con la riserva e il KO nel duello** con contatori a metà ("ogni due attacchi", giri di fila, seme piantato): il contatore segue il mostro. (Task 5, 10)

## I 37 frutti

Danno, misura e tempo sono volte il colpo di sempre. "Come normale" = da maturo cambiano solo i numeri scritti. Nel duello, dove non c'è scritto altro, maturo = metà in più.

| Frutto | Orda, normale | Orda, maturo | Duello, normale → maturo |
| --- | --- | --- | --- |
| **Ventananas** | tre colpi in 40° | cinque in 70° | 3 colpi al 45% → 3 al 60% |
| **Kumquattro** | quattro, uno per lato | otto, ogni 45° | giri 4, 8, 12: danno x4 → x6 |
| **Ciliegemelle** | due a 1,8 passi di lato, picciolo che fa metà danno | picciolo a danno pieno | +50% dell'attacco del compagno più forte in piedi → +75% |
| **Fantasmango** | un'eco dopo 0,6 s da dove stava | due echi, a 0,6 e 1,2 s | ogni 2 attacchi: fantasma, 8 a fine giro per 2 giri → 12 |
| **Concedro** | un compagno, a turno, in forma che vola | due compagni | il prossimo compagno +15% → +22% |
| **Mirtilotto** | da 1 a 5 | da 3 a 7 | da 0 a 30 → da 0 a 45 |
| **Dattilografo** | misura 0,6, velocità 1,8, danno 0,7, attesa 0,35 (fino a F3c misura 0,5 e danno 0,45: contro la folla rendeva meno di nessun frutto) | misura 0,5, danno 0,55, attesa 0,2 (prima 0,4 e 0,35) | 5 colpetti al 20% l'uno, percentuali tirate 2 volte → 3 volte |
| **Mangostanco** | attesa 1,5; misura e danno crescono fino a +150% in 3 s | fino a +300% | +20, quel turno non interviene → +30 |
| **Pompelmotore** | attesa x0,92 a ogni attacco, fino a 0,45; si azzera dopo 1,5 s fermo | x0,86, fino a 0,25 | +4 per giro di fila, fino a +20 → +6, fino a +30 |
| **Fragolosa** | +12% misura e danno a nemico, fino a x3 | +20%, fino a x5 | +10 carica All-Out → +15 |
| **Pesca grossa** | gira verso il nemico vicino, 240°/s | 540°/s, e va lontano il doppio | +5 Focus → +8 |
| **Trottoliva** | due giri a spirale fino alla portata | quattro giri | boss "distratto" per i compagni, questo giro → anche il prossimo |
| **Carambolata** | 4 rimbalzi su nemici, bordo dello schermo e rocce | 8 | mezza tacca → tre quarti |
| **Ananascosto** | sparisce 0,35 s, riappare su un nemico a caso a portata, danno 1,6 (fino a F3c 1: con la tartaruga rendeva meno di nessun frutto) | lo rifà un'altra volta, danno 1,4 | x2 se nel giro prima non ha agito → x2,5 |
| **Avvocado** | fino a 8 in attesa per 8 s, scattano a 4 unità dal domatore | fino a 12, e tornano una volta | prossimo colpo sul domatore -25% → -37% |
| **Trapera** | trapassa nemici e rocce, portata x1,3 | portata x2 | la resistenza non conta → e +5 danni |
| **Melagranata** | scoppio di raggio 1,2 a metà danno | raggio 1,8, danno pieno | ogni 2 attacchi +15 → +22 |
| **Lamponembo** | un fulmine su 2 vicini, 40% | su 5, 60% | ogni 2 attacchi 12 → 18 |
| **Coccolpo** | spinta 3; chi vola fa metà danno a chi urta | spinta 5, danno pieno | a terra +50% → +75% |
| **Semelone** | dopo 2 s, o quando cade, spara 4 colpi piccoli | 8 colpi | il giro dopo 12 → 18 |
| **Succhiamora** | attaccato 2 s, 30% ogni mezzo secondo; torna il 10% del danno come vita, mai più del 2% della vita massima al secondo | 60%; torna il 15%, fino al 3% | recupera il 30% del danno → 45% |
| **Dominespola** | il danno avanzato passa al vicino entro 4, fino a 5 volte | passa doppio, fino a 10 | uno stato del boss +1 giro → due stati |
| **Tamarapido** | -0,15 s a nemico toccato, fino a 1 s ad attacco | -0,3 s, fino a 2 s | interviene a forza piena anche se ha agito → e +25% |
| **Languria** | lo stato di Acqua | doppio | 25% → 37% |
| **Scivolanana** | sbilanciato, e scivola via di 1,2 | doppio, 2 | 20% → 30% |
| **Fiacco d'India** | indebolito | doppio | 25% → 37% |
| **Cacaos** | confuso | dura il doppio | 20% → 30% |
| **Albiscossa** | carico | doppio | 25% → 37% |
| **Limalimone** | armatura rotta | doppio | 25% → 37% |
| **Melamarcia** | corrotto | doppio | 20% → 30% |
| **Ribrezzo** | terrore 1,2 s | 2,4 s | 25%: prossimo attacco del boss -30% → 37% |
| **Nocciolo duro** | stordito 0,6 s | 1,2 s | ogni 2 attacchi il prossimo attacco ha un colpo in meno → due in meno |
| **Inchiodurian** | inchiodato 0,8 s | 1,6 s | in quel turno il boss attacca solo lui → e lui prende un quarto in meno |
| **Corazzucca** | muretto largo 1,2 per 2 s | largo 1,8 per 4 s | scudo di 10 a chi ha meno vita → 15 |
| **Melontano** | cade sul gruppo più fitto dopo 0,5 s, area x1,5, danno x1,3 | area x2,2, danno x2 | al primo attacco del turno il boss lo nota la metà → un quarto |
| **Camamelonte** | la forma dell'attacco di un compagno, a turno, col suo elemento | in più anche la sua | lascia il segno del compagno che ha agito prima → e il danno vale di quell'elemento, se conviene |
| **Macedonia** | un frutto a caso di tutto il catalogo a ogni attacco | due | l'effetto di un frutto a caso a ogni giro → due |

"Doppio" per uno stato vuol dire `state_power` 2: più forte dove lo stato ha una forza (rallentato, indebolito, armatura, bruciatura), più lungo dove ha solo una durata (sbilanciato, confuso, carico, corrotto). Rallentato e indebolito non passano mai l'80%. Un attacco del boss che ha un colpo solo, col Nocciolo duro, fa la metà.

**Le strade nuove col raggio di Susinferno:** Pesca grossa, il raggio curva di nemico in nemico come l'arco del lemure; Trottoliva, è una spirale accesa; Carambolata, si spezza e rimbalza; Ananascosto, comincia addosso al nemico invece che dal mostro; Avvocado, parte dal domatore. **Con un'onda (medusa):** viaggia come un anello di misura fissa, come già con Orbitangerino.

**Colpi sul posto** (furetto, medusa, talpa, tartaruga, tasso) senza strada: Ventananas e Kumquattro girano il gesto attorno al mostro; le onde nascono spostate da quel lato di `copy_gap`, o di 1,2 se la scheda ha zero.

## I file

| File | Cosa cambia |
| --- | --- |
| `tools/fruits.py`, `data/fruits/*.tres`, `data/config/fruits.tres` | 37 frutti, le pagine del pannello, i tetti |
| `scripts/resources/fruit_data.gd`, `fruit_numbers.gd`, `fruit_config.gd` | i campi nuovi |
| `scripts/systems/fruit_recipe.gd`, `shot_road.gd`, `fruit_shots.gd`, `squad_fruits.gd`, `fruit_beams.gd` | disposizione, ritmo, strade, raggi |
| `scripts/systems/fruit_guests.gd` (nuovo) | un pezzo di `SquadFruits`: fantasmi, compagni, forma presa in prestito, sorteggio |
| `scripts/systems/fruit_touch.gd` (nuovo) | un pezzo di `FruitShots`: scoppi, fulmini, sbocci, muretti, ricariche |
| `scripts/systems/horde_fruits.gd` (nuovo) | un pezzo dell'orda: stati coi 6 secondi, chi vola addosso agli altri, semi e succhi addosso ai nemici, danno che avanza. Ci passa anche `on_shot_moved` |
| `scripts/resources/attack_info.gd` | `lend_state`, `hold`, i campi del tocco dentro `Trace` |
| `scripts/systems/combat.gd`, `squad.gd`, `monster_health.gd` | muretti, ricariche, vita che torna |
| `scripts/systems/duel_fruits.gd`, `duel.gd`, `duel_moves.gd`, `duel_interventions.gd` | 27 effetti nuovi |
| `scripts/ui/duel_fruit_view.gd`, `duel_acts.gd`, `fruit_panel.gd` | disegni nel duello, pagine |
| `tools/vfx_fruits.py`, `data/config/vfx_ramps.tres` | nove disegni (picciolo, scoppio, seme, bocca, muretto, danno che passa, colpo dall'alto, colonna, frutto in guardia), tre colori |
| `scripts/ui/fruit_shape_test.gd`, `fruit_touch_test.gd`, `fruit_body_test.gd` (nuovi, con le loro scene), `duel_fruits_test.gd`, `duel_fruit_look_test.gd`, `fruit_attacks_test.gd`, `fruit_tour.gd` | prove, foto, filmati |

---

# F3a — La forma e la strada

### Task 1: I dati, il pannello a pagine, e come si dispongono le copie

**Files:** Modify `fruit_data.gd`, `fruit_numbers.gd`, `fruit_config.gd`, `tools/fruits.py`, `fruit_recipe.gd`, `squad_fruits.gd`, `fruit_shots.gd`, `fruit_panel.gd`; Create `fruit_shape_test.gd`, `scenes/tests/test_fruit_shape.tscn`

**Interfaces — Produces:**

```gdscript
# FruitData
enum Layout { SIDE, FAN, AROUND, TIED }        # come stanno le copie; SIDE = Doppianana
enum Body { NONE, BEAM, SKY, MATE, SURPRISE }  # al posto di beam: bool
enum Road { NONE, BACK, ORBIT, SEEK, SPIRAL, BOUNCE, HIDE, GUARD }
@export var layout: Layout
@export var page: int                           # la pagina del pannello
# FruitNumbers: copies_most (0 = sempre copies), fan, tie_share
# FruitRecipe
class Copy: var side: float; var turn: float; var tied_to: int   # tied_to: la copia all'altro capo del picciolo, -1
func arrange() -> Array[Copy]      # il prodotto delle disposizioni; la prima è il colpo vero; con copies_most sorteggia
var spent: Dictionary[FruitData.Part, bool]     # cosa non può più rifare
func for_copy(spends: FruitData.Part) -> FruitRecipe   # for_pip() diventa questa a metà misura
```

- [ ] **Step 1: prove `--only=quanti`:** `Ventananas: tre, a -20, 0 e +20 gradi, quello vero in mezzo`; `matura: cinque in 70 gradi`; `Kumquattro: 0, 90, 180, 270`; `Doppianana e Ventananas: sei, tre coppie`; `Mirtilotto: su 500 attacchi escono tutti i numeri da 1 a 5 e nessun altro`; `Ciliegemelle: chi sta in mezzo ai due è tagliato una volta, a metà danno; chi sta fuori no`; `sul posto: il furetto con Kumquattro stocca in quattro versi, la talpa fa uscire tre spuntoni a ventaglio, la medusa quattro onde spostate di 1.2`; `col raggio: tre raggi a ventaglio, quattro in croce`; `una copia di una copia non rifà quello che ha fatto lei né chi l'ha fatta`.
- [ ] **Step 2: prova `--only=pannello` in `test_fruit_attacks`:** `Q volta pagina, e dopo l'ultima torna la prima`; `ogni frutto sta in una pagina sola, al massimo nove per pagina`; `le frasi stanno nella riga`; `1-9 da chiuso non fanno niente`.
- [ ] **Step 3: lanciarle:** falliscono.
- [ ] **Step 4: scrivere.** Pagine: quanti (7), come (5), strada (7), tocco (9), stati (8, uno per elemento), altro (5: Ribrezzo, Nocciolo, Inchiodurian, Fichiodi, Corazzucca), cosa (4); si vedono solo quelle con almeno un frutto. Il picciolo è un `draw_ribbon` col foglio nuovo `fruit_stem` fra due colpi con lo stesso `tied_to`, e colpisce con `shot_moved` lungo il segmento, un `Trace` suo.
- [ ] **Step 5: prove verdi,** più tutto `test_fruit_attacks` e `test_fruit_five` di prima.
- [ ] **Step 6: commit** "Frutti F3: disposizione delle copie e pannello a pagine".

### Task 2: Fantasmi e compagni

**Files:** Create `fruit_guests.gd`; Modify `squad_fruits.gd`, `fruit_shots.gd`, `scenes/main.tscn`; Test `fruit_shape_test.gd`

**Interfaces — Consumes:** `for_copy`. **Produces:**

```gdscript
# FruitGuests (pezzo di SquadFruits)
func echo(i: int, volley: FruitShots.Volley) -> void       # Fantasmango: lo stesso attacco fra ghost_gap, da dove stava
func mate_of(i: int) -> int                                # il prossimo compagno in campo e in piedi, a turno; -1 = nessuno
func call_mates(i: int, volley: FruitShots.Volley) -> void # Concedro
# Squad
signal ghosts_changed(places: PackedVector2Array, monsters: PackedInt32Array, ages: PackedFloat32Array)
```

- [ ] **Step 1: prove `--only=ospiti`:** `il fantasma colpisce dove stava il mostro 0.6 s prima, con la stessa forma e lo stesso danno`; `maturo: due`; `il fantasma non carica ardore, battito e batteria, e non ha a sua volta un fantasma`; `Concedro: a turno un compagno diverso, coi frutti del compagno, dal posto di chi l'ha mangiato`; `il compagno chiamato con Concedro non chiama nessuno`; `l'esperienza va al compagno che ha colpito`; `uno solo in campo: niente, e nessun errore`; `se il mostro va in riserva o a terra i suoi fantasmi spariscono`; `il mostro nuovo nello stesso posto non eredita niente`.
- [ ] **Step 2: lanciarle:** falliscono.
- [ ] **Step 3: scrivere.** Il compagno chiamato usa sempre la versione che vola. La sagoma la disegna `FruitShots` con otto `Sprite3D` già pronti: il disegno dello stadio, chiaro, trasparente al 45%, con la posa d'attacco (piega in avanti di 12 gradi).
- [ ] **Step 4: prove verdi,** più `test_passives_horde`, `test_reserve_swap`. **Step 5: commit** "Frutti F3: fantasmi e compagni".

### Task 3: Com'è fatto il colpo

**Files:** Modify `fruit_recipe.gd`, `squad_fruits.gd`, `fruit_shots.gd`; Test `fruit_shape_test.gd`

**Interfaces — Produces:** `FruitNumbers.wait_growth/wait_seconds`, `rush_step/rush_least/rush_rest`, `touch_growth/touch_most/extra_pierces`; `FruitRecipe.tune(waited: float, rush: int, eaten: int) -> FruitRecipe` (una copia coi numeri di adesso: la ricetta di base non cambia mai).

- [ ] **Step 1: prove `--only=ritmo`:** `Dattilografo: in 5 s fa quasi il triplo degli attacchi, larghi la metà, e il danno al secondo resta fra 1.2 e 1.4 volte`; `Mangostanco: dopo 3 s fermo il colpo è 2.5 volte, subito dopo un altro è 1; la prima volta parte pieno`; `Pompelmotore: l'attesa scende fino a 0.45 e torna 1 dopo 1.5 s senza nemici`; `Fragolosa: il quarto nemico toccato prende il 36% in più e il colpo è largo il 36% in più, mai oltre 3 volte`; `un ago del colibrì ne attraversa tre`; `il morso della tartaruga dopo averne presi quattro è più grosso del 48%`; `Mangostanco e Dattilografo insieme: tanti e quasi mai carichi`.
- [ ] **Step 2: falliscono. Step 3: scrivere. Step 4: verdi. Step 5: commit** "Frutti F3: ritmo e misura".

### Task 4: Cinque strade

**Files:** Modify `shot_road.gd`, `fruit_shots.gd`, `fruit_beams.gd`, `scenes/main.tscn` (domatore e bordo dello schermo a `FruitShots`: `position_changed`, `ground_view_changed`); Test `fruit_shape_test.gd`

**Interfaces — Produces:**

```gdscript
# ShotRoad
enum Leg { OUT, HOME, RING, SEEK, SPIRAL, BOUNCE, HIDE, GUARD }
func bend(travelled: float, heading: float) -> void   # da qui in poi va di là: il pezzo riparte dal punto in cui è
var is_hidden: bool                                   # non si disegna e non tocca
```

`SPIRAL` è una formula (raggio proporzionale all'angolo, strada = metà del quadrato dell'angolo). `SEEK`, `BOUNCE`, `HIDE` e `GUARD` decidono a ogni domanda, come già i salti del lemure: `FruitShots` cerca con `next_foe` e chiama `bend`.

- [ ] **Step 1: prove `--only=strade`,** su furetto, medusa, colibrì, lemure: `Pesca grossa: un nemico a 60 gradi viene preso, senza no; la curva non passa mai i 240 gradi al secondo; senza nemici va dritto`; `Trottoliva: fa due giri e finisce alla portata, seguendo il mostro`; `Carambolata: quattro rimbalzi, non riprende subito lo stesso, rimbalza sul bordo dello schermo e sulla roccia; anche chi si ferma al primo rimbalza`; `Ananascosto: per 0.35 s non tocca e non si vede, poi è addosso a un nemico a portata; le copie scelgono nemici diversi; senza nemici riappare alla portata`; `Avvocado: girano attorno al domatore, non più di otto, scattano a chi arriva a 4, dopo 8 s spariscono; se il domatore corre lo seguono`; `due strade insieme, nell'ordine mangiato` per le dieci coppie nuove più quelle con Boomerancia e Orbitangerino; `ognuna col raggio fa quello che dice il piano`; `un colpo in attesa di un mostro uscito dal campo finisce lì`.
- [ ] **Step 2: falliscono. Step 3: scrivere.** Per il lemure la strada nuova viene prima dei salti, come Orbitangerino. In canyon `BOUNCE` riflette sulla `stop_line` e sulle rocce con `shot_end`.
- [ ] **Step 4: verdi,** più `test_projectiles`, `test_canyon_checks -- --only=base,shots`. **Step 5: commit** "Frutti F3: cinque strade".

### Task 5: Il duello dei primi quindici

**Files:** Modify `duel_fruits.gd`, `duel.gd`, `duel_moves.gd`, `duel_fruit_view.gd`, `duel_acts.gd`, `tools/vfx_fruits.py`; Test `duel_fruits_test.gd`, `duel_fruit_look_test.gd`

**Interfaces — Produces** (`FruitData.Duel`): `HITS` (Ventananas, Dattilografo: `duel_count` colpi, `duel_amount` a testa, `duel_rolls`), `NTH_ROUND`, `MATE_ADDS`, `GHOST`, `MATE_BOOST`, `GAMBLE`, `TIRED`, `STREAK`, `CHARGE`, `FOCUS`, `DISTRACT`, `STAGGER`, `AMBUSH`, `GUARD_TAMER`. I contatori stanno in un `Tally` per `DuelFighter` (attacchi fatti, giri di fila, ultimo giro in cui ha agito), così seguono il mostro.

- [ ] **Step 1: prove `test_duel_fruits`,** per ognuno, normale e maturo: il numero della tabella è quello sulla carta ed è quello che perde il boss. E in più: `Ventananas e Dattilografo insieme: quindici colpetti, e Pomodorosso tira due volte`; `Mirtilotto: la carta dice "da X a Y" e 200 colpi stanno tutti lì dentro`; `Kumquattro: al giro 4 la carta lo dice già`; `Mangostanco: dopo l'attacco la sua casella non può intervenire, il turno dopo sì`; `Trottoliva apre una chiusura "distratto" a un compagno, non a sé`; `Concedro si spende sul prossimo compagno che colpisce, anche con una mossa, e la carta lo mostra`; `Pesca grossa non dà Focus negli attacchi regalati`; `Ananascosto al primo giro non vale`; `Avvocado: la carta dell'intervento mostra il danno già ridotto`; `Ciliegemelle e Concedro con un mostro solo: niente, e la carta dice "nessun compagno"`; `scambio con la riserva e ritorno: i contatori sono i suoi`.
- [ ] **Step 2: prova `test_duel_fruit_look -- --only=frutti`:** `si vedono tre, quattro, cinque, tanti piccoli`; `picciolo fra i due`; `il fantasma sta accanto al mostro finché dura`; `il colpo della strada nuova arriva dalla sua parte: di lato (Pesca), a spirale, da due rimbalzi, da dietro (Ananascosto)`. Resta sul campo: fantasma, frutto in guardia davanti al domatore.
- [ ] **Step 3: falliscono. Step 4: scrivere. Step 5: verdi,** più `test_duel_preparations`, `test_duel_guard`, `test_duel_swap`, `test_duel_hud -- --only=fruits`. **Step 6: commit** "Frutti F3a: il duello".

### Task 6: Combinazioni, foto, filmato — e si aspetta Davide

- [ ] **Step 1:** `test_fruit_attacks -- --only=tutte` coi 23 frutti: tutte le coppie normali e mature su ogni mostro, e un terzo delle terne (`--seed=` sceglie quale), in parti insieme. Controlli di F1: nessun errore, il colpo vero parte sempre, il numero di colpi si ferma, niente resta in volo dopo 12 s senza nemici.
- [ ] **Step 2:** `--only=peso`: la terna peggiore trovata nello Step 1 (più colpi in volo) a quattro mostri maturi, 300 nemici: sotto 3 ms. Se no si abbassano i tetti in `fruits.tres`.
- [ ] **Step 3:** impronte dell'orda e `test_duel_balance` uguali a `origin/main` senza frutti; `test_shader_warmup`.
- [ ] **Step 4:** `test_fruit_tour`: foto di ognuno dei quindici su tre mostri e di otto combinazioni, in arena e di notte in brughiera, a 20, 45 e 70 gradi, e nel duello. Si guardano tutte: si capisce chi attacca e cosa ha mangiato, il domatore si vede, nessun disegno sembra una macchia. Si corregge prima di andare avanti.
- [ ] **Step 5:** filmato di circa 90 secondi, un frutto dopo l'altro col nome scritto, poi quattro combinazioni.
- [ ] **Step 6:** revisione indipendente, un giro di correzioni con la loro prova; `CLAUDE.md`, diario, spec, documento delle scelte `2026-12-28-frutti-f3-scelte-di-claude.md`; commit, push. **Ci si ferma: il giudizio di Davide.**

---

# F3b — Cosa succede a chi viene colpito

### Task 7: Dieci stati

**Files:** Create `horde_fruits.gd`, `fruit_touch_test.gd`, `scenes/tests/test_fruit_touch.tscn`; Modify `attack_info.gd`, `horde.gd`, `squad_fruits.gd`, `duel_fruits.gd` (la parola fissa "bruciatura"), `vfx_ramps.tres`, `tools/fruits.py`

**Interfaces — Produces:**

```gdscript
# AttackInfo
func lend_state(element: TypeData, by_affinity: float, power: float = 1.0) -> void   # al posto di lend_burn, per tutti e otto
# FruitData
enum Hold { NONE, TERROR, STUN, PIN }
@export var hold: Hold
@export var tint: Color          # per chi non ha un elemento; vuoto = quello dello stato
# HordeFruits (pezzo dell'orda)
func may_hold(i: int) -> bool    # falso nei 6 secondi dopo l'ultima confusione, terrore, stordito o inchiodato da un frutto
```

- [ ] **Step 1: prove `--only=stati`,** per ognuno: `chi è toccato ha lo stato, con forza e durata del suo elemento; maturo il doppio; nessuna reazione e nessuna caduta`; `rallentato e indebolito mai oltre l'80%`; `Scivolanana: sbilanciato e spostato di 1.2 nel verso del colpo`; `colpito dieci volte in 6 s: stordito una volta sola, e intanto né confuso né terrorizzato da un frutto; una mossa invece lo stordisce`; `un élite: metà durata, e la stessa attesa`; `Cocomerone e Languria maturi insieme non fermano nessuno del tutto`; `due stati: tutti e due, e i colori si alternano`; `una mossa che sfrutta lo stato lo trova` (Chomp, un incastro).
- [ ] **Step 2: falliscono. Step 3: scrivere.** `_strike` chiede a `HordeFruits` solo se `attack.trace != null`. `lend_burn` di Lama rovente passa da `lend_state` e dà gli stessi numeri. **Step 4: verdi,** più `test_enemy_states`, `test_interlocks`, `test_mixed_moves -- --only=fiaccola,lama`, impronte. **Step 5: commit** "Frutti F3: gli stati".

### Task 8: Sei cose che succedono subito

**Files:** Create `fruit_touch.gd`; Modify `fruit_shots.gd`, `horde_fruits.gd`, `horde.gd`, `squad.gd`, `scenes/main.tscn`; Test `fruit_touch_test.gd`

**Interfaces — Produces:**

```gdscript
# FruitShots
signal bolts_wanted(from: PackedVector2Array, count: int, attack: AttackInfo)   # -> Horde: salta sui vicini, disegno chain_struck
signal recharge_wanted(monster: int, seconds: float)                            # -> Squad
# AttackInfo.Trace: shove, shove_share (Coccolpo), spill, spill_most (Dominespola), given (quanto ha già ridato il Tamarapido)
# Horde
signal damage_spilled(from: Vector2, to: Vector2)                               # -> FruitShots, il disegno
```

- [ ] **Step 1: prove `--only=tocco`:** `Trapera: l'ago attraversa tutti e passa la roccia, a portata 1.3`; `Melagranata: prende chi sta entro 1.2 dal toccato a metà danno; uno scoppio non ne fa partire altri; al massimo 6 per attacco`; `lo scoppio brucia se c'è Pomodorosso`; `Lamponembo: due vicini, mai chi ha appena preso, il 40%`; `Coccolpo: vola di 3 e chi urta prende metà danno, una volta a testa; un inchiodato non si muove; un élite metà strada`; `Dominespola: 30 di danno su chi ha 10 di vita, il vicino ne prende 20, e se cade il resto va avanti; al massimo cinque volte; il colpo più grosso della partita conta il danno di uno solo`; `Tamarapido: cinque toccati, 0.75 s in meno; mai più di 1 s ad attacco; solo le mosse di quel mostro; e il segnale delle ricariche parte una volta per attacco`; `ognuna col raggio: una volta ogni mezzo secondo, non a ogni scatto`; `le uccisioni danno esperienza al mostro giusto`.
- [ ] **Step 2: falliscono. Step 3: scrivere.** Disegni: `fruit_blast` (scoppio che resta basso), il fulmine è quello delle catene. **Step 4: verdi,** più `test_links`, `test_link_horde`, `test_class_rules -- --only=conti`. **Step 5: commit** "Frutti F3: scoppi, fulmini, spinte".

### Task 9: Semi, succhi, muretti

**Files:** Modify `fruit_touch.gd`, `horde_fruits.gd`, `fruit_nails.gd`, `combat.gd`, `monster_health.gd`, `scenes/main.tscn`; Test `fruit_touch_test.gd`

**Interfaces — Produces:**

```gdscript
# Horde
signal clinging_changed(kinds: PackedByteArray, places: PackedVector2Array, ages: PackedFloat32Array, rows: PackedInt32Array)  # -> FruitShots: 0 seme, 1 bocca
signal seed_bloomed(attack: AttackInfo, place: Vector2)      # -> FruitShots
signal fruit_drained(source: int, damage: float)             # -> CombatSystem: vita al mostro, o al domatore se è pieno
# FruitShots
signal wall_wanted(at: Vector2, radius: float, seconds: float, attack: AttackInfo)   # -> CombatSystem
```

- [ ] **Step 1: prove `--only=resta`:** `il seme segue il nemico e sboccia dopo 2 s in quattro versi; se cade prima sboccia lì; un nemico ne porta uno solo per mostro`; `lo sboccio porta strada e stati, non pianta semi, e se viene da un acino non si divide`; `Succhiamora: quattro morsi in 2 s, poi si stacca; torna il 10% in vita e mai più del 2% al secondo; a vita piena va al domatore, con lo stesso tetto; a terra non torna niente; al massimo tre bocche per colpo di chi trapassa`; `Corazzucca: un muretto dove finisce il colpo, l'orda ci gira attorno per 2 s, al quarto sparisce il primo; il domatore e i mostri ci passano`; `con Fichiodi: muro e chiodo insieme`; `col raggio: un seme ogni mezzo secondo, un muretto al secondo in punta`; `mostro in riserva: quello che c'è finisce, senza curare nessun altro`.
- [ ] **Step 2: falliscono. Step 3: scrivere.** Chi porta semi e bocche si ricorda per `_uid`, e si toglie in `_remove_dead`. Il muretto è un `BarrierInfo` ad anello senza danno, con vita infinita e solo la durata. Al massimo 40 cose addosso ai nemici in tutto. **Step 4: verdi,** più `test_moves_metal` (le barriere), `test_monster_health`. **Step 5: commit** "Frutti F3: semi, succhi e muretti".

### Task 10: Il duello degli altri diciannove

**Interfaces — Produces** (`FruitData.Duel`): `PIERCE`, `EVERY_OTHER` (con `duel_what`: danno, fulmine, colpo in meno), `DOWNED`, `SEED`, `LEECH`, `LENGTHEN`, `READY`, `STATE` (già c'è, per tutti e otto gli elementi), `FRIGHTEN`, `LURE`, `SHIELD`.

- [ ] **Step 1: prove `test_duel_fruits`,** per ognuno normale e maturo: carta = colpo. E in più: `la frase dello stato è il nome giusto, non sempre "bruciatura"`; `con Dattilografo la percentuale si tira due volte, e la carta la scrive una volta con "x2"`; `Trapera: contro un boss che resiste il numero è quello pieno, e anche i semi e i fulmini di quel mostro`; `ogni due attacchi: la carta dice "adesso" o "al prossimo"`; `Nocciolo duro: un colpo in meno su tre; se ne ha uno solo fa la metà; insieme a "il boss perde un attacco" non gliene toglie due`; `Inchiodurian: l'occhio nel mirino va su di lui per tutto il turno; se va a terra il boss sceglie come sempre; contro una spazzata la prendono tutti lo stesso`; `Tamarapido: ha agito e interviene a forza piena, e la carta lo scrive`; `Dominespola: allunga una volta sola lo stesso stato`; `Corazzucca: 10 assorbiti, contati nella previsione degli interventi`; `Succhiamora non rialza chi è a terra`.
- [ ] **Step 2: prova dell'aspetto:** scoppio e fulmine sul boss, seme sul petto che fiorisce, succo che torna al mostro, colore di ogni stato, scudo su chi l'ha avuto.
- [ ] **Step 3: falliscono. Step 4: scrivere. Step 5: verdi,** più `test_duel_interventions`, `test_duel_guard`, `test_duel_blows`, `test_duel_hud -- --only=fruits`, e tutto anche con `--boss=padrone`. **Step 6: commit** "Frutti F3b: il duello".

### Task 11: Combinazioni, foto, filmato — e si aspetta Davide

- [ ] Come il Task 6, coi 42 frutti: tutte le coppie, un sesto delle terne; peso della terna peggiore; impronte; foto; filmato; revisione; documenti; push. In più tre partite automatiche dell'arena (nessun frutto, tre con stati, tre con scoppi, fulmini e semi) con gli incastri al minuto. **Ci si ferma: il giudizio di Davide.**

---

# F3c — Cos'è il colpo

### Task 12: Melontano

**Files:** Create `fruit_body_test.gd`, `scenes/tests/test_fruit_body.tscn`; Modify `fruit_shots.gd`, `squad_fruits.gd`, `fruit_beams.gd`, `scenes/main.tscn` (`threat_updated` a `Squad` c'è già)

- [ ] **Step 1: prove `--only=cielo`:** `cade sul gruppo più fitto sullo schermo, non sul più vicino, dopo 0.5 s, con l'ombra che si stringe a terra`; `senza nemici sullo schermo non parte`; `le copie cadono attorno, o su gruppi diversi`; `con una strada, da dove cade il colpo la fa partendo da lì (Boomerancia: torna a quel punto)`; `con Susinferno: una colonna di luce che resta sul gruppo e lo segue a 3 unità al secondo`; `la carica della talpa vale sul primo che cade`.
- [ ] **Step 2: falliscono. Step 3: scrivere,** coi disegni `fruit_drop` (il colpo del mostro dall'alto con la sua ombra) e `fruit_column`. L'ombra è scura e morbida, diversa dai segni rossi e verdi. **Step 4: verdi. Step 5: commit** "Frutti F3: Melontano".

### Task 13: Camamelonte e Macedonia

**Files:** Modify `fruit_guests.gd`, `squad_fruits.gd`, `fruit_recipe.gd`; Test `fruit_body_test.gd`

- [ ] **Step 1: prove `--only=maschere`:** `Camamelonte: il furetto lancia a turno anello, ago, morso... coi suoi frutti e il suo danno, col segno e il colore del compagno; maturo, in più anche la stoccata`; `uno solo in campo: attacca come sempre`; `la lumaca tiene la sua scia e lancia la forma dell'altro`; `se l'altro va in riserva a metà, dal colpo dopo si passa al prossimo`; `Macedonia: in 2000 attacchi escono tutti e 44 gli altri; ognuno vale per quell'attacco e basta; se esce uno che ha già, per quel colpo è maturo`; `con Susinferno o un raggio pescato cambia ogni 2 s, non a ogni scatto`; `le sei coppie di trasformazioni funzionano` (Susinferno, Melontano, Camamelonte, Macedonia fra loro).
- [ ] **Step 2: falliscono. Step 3: scrivere. Step 4: verdi. Step 5: commit** "Frutti F3: Camamelonte e Macedonia".

### Task 14: Il duello degli ultimi tre

**Interfaces — Produces** (`FruitData.Duel`): `UNNOTICED`, `MATE_MARK`, `SURPRISE`; `DuelFruits.drawn(i: int) -> Array[FruitData]` (quelli della Macedonia in questo giro, sorteggiati in `begin_round`).

- [ ] **Step 1: prove `test_duel_fruits`:** `Melontano: chi ha fatto lo stesso danno viene puntato prima di lui; l'occhio nel mirino dice già la verità`; `Camamelonte: il segno è del compagno che ha agito prima nel giro; se è il primo a muoversi è il suo; maturo il danno usa la debolezza migliore, e la carta lo dice`; `Macedonia: la carta scrive il nome del frutto di questo giro, il colpo fa quello, e il giro dopo cambia; se pesca un contatore ("ogni due attacchi") vale subito`; `scambio con la riserva: chi entra ha già il suo sorteggio`.
- [ ] **Step 2: aspetto:** il colpo cade dall'alto; ha la forma del compagno; ha l'aspetto del frutto pescato. **Step 3: falliscono. Step 4: scrivere. Step 5: verdi. Step 6: commit** "Frutti F3c: il duello".

### Task 15: Tutti e quarantacinque, e la classifica

- [ ] **Step 1:** `--only=tutte` completo: tutte le coppie e tutte le terne su ogni mostro, a parti in sottofondo. Gli stati che differiscono solo per l'elemento contano come uno (Languria al posto di Pomodorosso, Fiacco d'India, Albiscossa, Limalimone e Melamarcia, provati già uno per uno): le terne scendono da 14.190 a 9.880 senza perdere niente.
- [ ] **Step 2:** peso della terna peggiore di tutte: sotto 3 ms con 300 nemici.
- [ ] **Step 3: la classifica.** `test_fruit_attacks -- --only=classifica`: ogni frutto da solo, normale e maturo, su tre mostri (furetto, colibrì, tartaruga) contro la stessa folla di 150 per 20 secondi: danno al secondo e nemici battuti, rispetto a nessun frutto. Nel duello lo stesso con `test_duel_balance`. Tabella nella spec, dal più debole al più forte, coi casi fuori scala segnati. **Non si ritocca niente senza Davide**, tranne chi rende meno di 1 (un frutto che peggiora l'attacco è un errore).
- [ ] **Step 4:** due partite automatiche della brughiera con frutti presi a caso, una normale una matura; quattro dell'arena come in F1. Numeri nella spec.
- [ ] **Step 5:** impronte, foto, filmato, revisione, documenti (`CLAUDE.md`: come si aggiunge un frutto), push. **Giudizio di Davide su F3.**

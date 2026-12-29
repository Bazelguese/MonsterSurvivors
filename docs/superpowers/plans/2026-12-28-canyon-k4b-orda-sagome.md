# Canyon, passo K4b: il mucchio, i bersagli, gli evocati, il radar e le sagome viola — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Nota del 2026-12-29:** tre cose scritte in questo piano erano sbagliate; il resto del piano è lasciato com'era. (1) La proposta 8 (lo spigolo) non vale per i nemici: corretto nel documento delle scelte (`2026-12-28-canyon-k4b-scelte-di-claude.md`) e in `docs/PIANO_CANYON.md`. (2) `ZonesPack` chiama il padre in nascita, rimozione e pulizia: corretto in `CLAUDE.md`. (3) `shown_water` e `shown_rocks` del radar danno punti del mondo, non dello schermo: lo dice il commento nel codice.

**Goal:** nella partita di prova del canyon la folla non si ammucchia più contro i muri, i mostri che tirano proiettili preferiscono un bersaglio che possono colpire, le creature evocate girano attorno agli ostacoli, il radar disegna torrente e rocce, e i nemici nascosti dalla mappa si vedono come sagoma viola con gli occhi rossi.

**Architecture:** cinque lavori che non si toccano fra loro, più gli attrezzi per misurarli. (1) La regola della folla impara due cose solo quando c'è una mappa: chi ha avuto la spinta tagliata da un muro fa cedere l'altro nel fotogramma dopo, e chi sta fuori dalla finestra della strada conta sempre come più lontano di chi sta dentro. (2) `nearest_enemy_position` riceve, in fondo e facoltativo, il punto da cui parte il colpo: con una mappa preferisce il più vicino che il colpo raggiunge, e se non ce n'è nessuno risponde come oggi. (3) Le creature evocate cercano la strada da sole, in una zona piccola della griglia delle strade già sfornata, e lasciano la preda che non possono raggiungere. (4) Il radar disegna gli ostacoli che `MapShape` ha già. (5) L'orda ha un terzo disegno dello stesso MultiMesh, acceso solo con `map_look`. Prima di (5) si prova una tecnica più semplice per tutte le sagome ("la mappa lascia il segno") e si decide coi numeri.

**Tech Stack:** Godot 4.7 (GDScript tipizzato, `gl_compatibility`). Nessuna sfornata della mappa.

**Spec:** `docs/PIANO_CANYON.md` (sezione 7, passo K4 e "Resta a K4b"); regole in `CLAUDE.md` (paragrafi "La partita nel canyon", "Mappe", "Nemici corrotti", regole di architettura). Decisioni di Davide del 2026-12-25 e del 2026-12-28 qui sotto. La lettura del codice su cui il piano si appoggia (righe al commit c0789901, da ricontrollare: si spostano) è nei tre rapporti di ricerca; chi esegue li copia nella cartella di lavoro del piano prima del primo compito, perché la cartella provvisoria può sparire: `research-pile-radar.md`, `research-targets-summons.md`, `research-silhouettes.md` (oggi in `/tmp/claude-0/s/865208157292/scratchpad/k4b/`).

## Per Davide (cosa ottieni, cosa no)

- **Ottieni**, nella partita del canyon (tasto N):
  - **niente più mucchio**: con le folle enormi (F2 premuto tante volte) i nemici non si schiacciano più in un angolo e il gioco non rallenta col passare dei secondi;
  - **colibrì e lemure tirano a chi possono colpire**: se il nemico più vicino è dietro una roccia e ce n'è un altro a tiro, scelgono quello. Vale anche per i rimbalzi del lemure e per gli aghi di Needlestorm;
  - **le creature evocate** (Sproutlings, Shadow Brood) **girano attorno** a massi, parete e torrente passando dai guadi, invece di restare ferme contro la pietra;
  - **il radar** disegna il torrente coi due guadi, la parete bassa e i massi;
  - **i nemici dietro le rocce** si vedono come sagoma viola con gli occhi rossi;
  - **il trattino chiaro sull'élite** sparisce, se la prova del compito 8 riesce (se no ti porto i numeri e decidi tu).
- **Decisioni tue.** Del 2026-12-25: i mostri scelgono un bersaglio colpibile; gli evocati aggirano gli ostacoli; le sagome viola solo per i nemici, non per gli evocati. Del 2026-12-28 (domande a scelta): **tutto in una consegna sola**; **occhi rossi anche sulla sagoma**; se nessun nemico è colpibile il mostro **spara lo stesso** al più vicino; **sì** all'aggiunta di un'informazione (da dove parte il colpo) a una delle tre domande dell'orda.
- **Proposte di Claude dentro questo piano, da approvare con lui:**
  1. **"Colpibile" riguarda solo i colpi che le rocce fermano**: l'attacco base di colibrì e lemure (rimbalzi compresi) e gli aghi di Needlestorm. Gli altri sei attacchi base colpiscono attraverso la roccia per le regole di oggi, e restano così. Anche lo scatto di "In formazione" resta com'è.
  2. **Gli evocati lasciano la preda che non raggiungono.** Attorno a un ostacolo cercano la strada in una zona piccola (16 unità attorno a loro). Una preda sull'altra riva lontano da un guado, o che fluttua sopra l'acqua, la lasciano e ne scelgono un'altra; senza prede raggiungibili tornano al loro posto. Vivono 6-8 secondi: un giro lungo li porterebbe via per tutta la loro vita.
  3. **Il mucchio si corregge senza cambiare come si muove la folla in campo aperto.** Le due correzioni valgono solo contro i muri. Se non bastano mi fermo e ti porto i numeri: la terza possibile ("chi è stato respinto non avanza") cambia la sensazione della folla ovunque, e la decidi tu.
  4. **Il radar:** torrente azzurro spento con i guadi come varchi, parete e massi grigi, sotto i puntini dei nemici. Non gira con la telecamera, come oggi.
  5. **Le sagome: prima una prova.** Provo a far lasciare alla mappa stessa un segno dove copre. Se supera tutti i controlli di oggi senza allargarne nessuno, la adotto anche per le tue sagome chiare: stesso aspetto, più leggere, e il trattino sull'élite sparisce. Se no resto alla tecnica di oggi e il trattino lo decidi tu coi numeri.
  6. **Occhi rossi spenti solo mentre un élite si purifica** col patto: è l'eccezione che avevi già deciso per i nemici che si vedono.
  7. **Nel Focus e nella raffica le sagome viola restano**: sono parte del mondo, non dell'interfaccia.
  8. **Lo scivolone allo spigolo**: accanto a uno spigolo di roccia un passo corto oggi può diventare quasi il doppio, tagliando l'angolo. Lo correggo; vale per domatore, mostri, nemici ed evocati.
  9. **Resta fuori: la scritta sopra l'élite battuto**, che con la telecamera girata finisce di fianco al corpo. Serve una tua scelta e tocca anche arena e brughiera: è un passo a parte, subito dopo.
- **Quanto ci vuole:** non ti do una stima, le ultime le ho sbagliate. Ti aggiorno a ogni compito chiuso.

## Global Constraints

- **Senza mappa non cambia un numero**, e la brughiera, che è la partita vera, non se ne accorge. Con `map_shape` vuoto (e `map_look` vuoto): stessa sequenza di `randf()` / `randi()`, stessi conti della folla, stesse risposte di `nearest_enemy_position` con i parametri di oggi, stesse creature evocate, nessun nodo di disegno in più, `BackCanvas` del radar mai ridisegnato. Lo provano le impronte di `tools/horde_fingerprint.gd`, che il compito 1 porta da cinque a sette righe: ogni compito che tocca `horde.gd`, `horde_links.gd`, `horde_field.gd`, `zones_horde.gd`, `spatial_grid.gd`, `summons.gd`, `zones_pack.gd` o `map_shape.gd` lo lancia due volte, sul suo albero e su una copia importata del ramo principale, e le righe devono essere uguali (fa eccezione la quinta nel compito 6, che cambia apposta e si spiega).
- **La brughiera eredita l'orda e gli evocati.** Non cambia la firma di nessuna funzione che `HordeLinks`, `ZonesHorde` o `ZonesPack` ridefiniscono (per gli evocati: `step`, `clear`, `_find_prey(group, at)`, `_bite(i, group)`, `_spawn(group, at, spot)`, `_remove(i)`; `ZonesPack` non chiama il padre: un elenco nuovo per creatura non si legge mai senza mappa). Un elenco nuovo per nemico si dimensiona in `_ready`, si azzera alla nascita e si copia in `_remove_dead`. Ogni compito che tocca l'orda rilancia i gruppi `war`, `guard`, `giant` ed `events_muster` di `test_zones_checks`; chi tocca gli evocati anche `errands`, `events_charge` e `road`.
- **Regola 6 di `CLAUDE.md`.** Nessuna funzione di domanda nuova sull'orda. L'unico cambio permesso (Davide, 2026-12-28) è un parametro in fondo a `nearest_enemy_position`, facoltativo, che con il valore di partenza dà le risposte di oggi. `hit_first_enemy` e `strongest_enemy_position` non si toccano. `MapShape` è un dato condiviso: farle domande è lecito.
- **I numeri stanno nei dati**: `data/config/horde.tres` (gruppo "Ostacoli della mappa"), `data/config/summons.tres`, `data/config/minimap.tres`. I colori della sagoma sono già in `MapLook` (`silhouette_enemy`, `silhouette_alpha`, `silhouette_margin`). Nessun numero del canyon nel codice del gioco; niente dà per scontata la misura del canyon.
- **Nessuna sfornata.** `python3 tools/map_bake.py canyon --check` resta a 26 controlli; `contour_views` e `CONTOUR_TILTS` non si toccano. `scenes/main.tscn`, `scenes/moor.tscn` e `docs/DESIGN.md` non cambiano. Campi e collegamenti nuovi solo in `scenes/tests/test_canyon_game.tscn`, **dopo** la riga `terrain` del nodo; dopo ogni modifica a quella scena `python3 tools/moor_scene.py` lascia identica `scenes/moor.tscn`.
- **Costo, misurato prima e dopo, con lanci alternati** (`test_canyon_bench.tscn`, senza schermo, `--fixed-fps 60`; "prima" è il ramo principale a c0789901). Con 300 e con 2000 nemici il giro dell'orda non peggiora di più del 10% in nessuna delle due righe (fermo, che corre), alla partenza e al guado 1. Con 1000 nemici fermi 55 secondi al guado 1 la media degli ultimi 10 secondi non supera di più del 25% quella dei primi 10. **Se un obiettivo non si raggiunge ci si ferma e si riferisce coi numeri: non si allarga da soli**, e non si accende una regola che cambia la folla in campo aperto senza il sì di Davide.
- **Gli shader non cambiano il risultato compilato di chi non c'entra.** `enemy_disc.gdshader`, `enemy_shadow.gdshader`, `enemy_anim.gdshaderinc`, `terrain.gdshaderinc` e `corruption.gdshaderinc` non si modificano (`enemy_states_test.gd` legge il testo di `enemy_disc`). Uno shader nuovo della partita va in `data/config/shader_warmup.tres` (`test_shader_warmup.tscn`). Dopo ogni modifica a uno shader la scena si lancia con lo schermo finto e nel log non c'è "SHADER ERROR".
- **Occhi sempre rossi** (regola di Davide): la sagoma dei nemici li ha; si spengono solo mentre un élite si purifica.
- GDScript tipizzato, nomi in inglese, commenti brevi in italiano. Commit in italiano, uno per compito che funziona; le due righe di diario vanno nel rapporto (il diario lo scrive l'ultimo compito).
- Comandi di prova. Ogni lancio di Godot: `flock -o <lock> timeout <secondi> <comando>`, uscita in un file. Con lo schermo: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. **Si leggono le ultime righe, non il codice d'uscita**; nessun `SCRIPT ERROR` né `SHADER ERROR`. `test_canyon_checks` a gruppi con `--only=`; un file di controlli nuovo è `scripts/ui/canyon_checks_<gruppo>.gd` (`class_name`, `const CHECKS`, `static func run(test: CanyonGameTest)`), elencato in `_files()` di `canyon_game_test.gd` prima di `CanyonChecksShots`; un gruppo lascia l'orda vuota (`test._empty_horde()`) e il gioco a velocità normale. Un albero appena portato su un commit nuovo si importa due volte prima di lanciare Godot.
- **Un controllo nuovo si vede rosso prima di vederlo verde**: sul codice di oggi, o togliendo per prova la riga che lo fa passare. Il rapporto dice come.

## Review Focus

1. **Una coda che deve passare da un guado non deve bloccarsi per colpa della correzione del mucchio.** Trecento nemici sull'altra riva, domatore fermo: passano come oggi (`_queue_check`, `_crowd_check` restano verdi, coi limiti di oggi). (Task 2)
2. **Nessun bersaglio colpibile, trecento nemici a tiro, dieci domande al secondo per mostro.** Il mostro spara lo stesso, e la domanda non fa più di un numero fisso di conti esatti, letto dai dati. (Task 4)
3. **La preda di una creatura evocata che si sposta, muore o fluttua sopra l'acqua a metà strada.** La creatura non resta ferma contro la riva e non cammina dritta dentro la pietra; la strada vecchia si butta. (Task 5)
4. **La brughiera con gli evocati.** `ZonesPack` ridefinisce nascita, rimozione e pulizia senza chiamare il padre: un elenco nuovo letto senza mappa è un errore di indice nella partita vera. (Task 5)
5. **Nemici in vista, in campo aperto, uno dietro l'altro: zero pixel viola.** E un alleato davanti a un nemico coperto: vince l'alleato. (Task 9)
6. **Senza `map_look` l'orda non crea nessun nodo, materiale o conto in più**, e F11 spento riporta l'immagine di prima, pixel per pixel. (Task 9)

## File

| File | Compito | Cosa |
|---|---|---|
| `tools/horde_fingerprint.gd` | 1 | due righe in più: risposte di `nearest_enemy_position`, creature evocate senza mappa |
| `scripts/ui/canyon_bench.gd` | 1 | il quadretto più pieno, ogni 10 secondi e nel riepilogo |
| `scripts/ui/canyon_checks_crowd.gd` (nuovo) | 1, 2, 3 | il mucchio a 1000, l'ordine per strada, il tetto |
| `scripts/ui/canyon_checks_births.gd`, `scripts/systems/horde.gd` (commento) | 1 | i punti cattivi accettati correndo; il commento di `_birth_detour` |
| `scripts/systems/horde.gd`, `horde_field.gd`, `scripts/resources/horde_config.gd`, `data/config/horde.tres` | 2, 3, 4 | folla, tetto, parametro del colpo |
| `scripts/systems/squad.gd`, `projectiles.gd` | 4 | chi chiama passa da dove parte il colpo |
| `scripts/ui/canyon_checks_targets.gd` (nuovo) | 4 | chi viene scelto |
| `scripts/systems/short_path.gd` (nuovo), `summons.gd`, `scripts/resources/summons_config.gd`, `data/config/summons.tres` | 5 | la strada corta degli evocati |
| `scripts/ui/canyon_checks_things.gd` | 5 | `_around_check` stretto, guado, preda che fluttua |
| `scripts/resources/map_shape.gd`, `scripts/ui/map_obstacles_test.gd` | 6 | lo spigolo |
| `scripts/ui/minimap.gd`, `scripts/resources/minimap_config.gd`, `data/config/minimap.tres`, `scripts/ui/canyon_checks_radar.gd` (nuovo) | 7 | il radar |
| `shaders/map_terrain.gdshader`, `shaders/figure_silhouette.gdshader`, `shaders/map_cover.gdshaderinc`, `scripts/systems/figure_silhouette.gd` | 8 | la prova del segno |
| `shaders/enemy_silhouette.gdshader` (nuovo), `scripts/systems/horde.gd`, `scenes/tests/test_canyon_game.tscn`, `data/config/shader_warmup.tres`, `scripts/ui/silhouette_key.gd`, `scripts/ui/canyon_checks_enemy_silhouette.gd` (nuovo) | 9 | le sagome viola |
| `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`, `docs/superpowers/plans/2026-12-28-canyon-k4b-scelte-di-claude.md` (nuovo) | 10 | documenti |

**Ordine.** 1 per primo. Poi 2 → 3 → 4 in fila (stesso file, `horde.gd`). In parallelo a quelli, ognuno nel suo albero: 6, 7, 8. Il 5 dopo il 6 (usa `stepped`). Il 9 dopo l'8 e dopo il 4. Il 10 per ultimo.

---

### Task 1: Gli attrezzi di misura e la guardia allargata

**Files:**
- Modify: `tools/horde_fingerprint.gd`, `scripts/ui/canyon_bench.gd`, `scripts/ui/canyon_game_test.gd` (`_files()`), `scripts/ui/canyon_checks_births.gd`, `scripts/systems/horde.gd` (solo il commento sopra `_birth_detour` e sopra `_birth_point`)
- Create: `scripts/ui/canyon_checks_crowd.gd`

**Interfaces:**
- Produces: righe `IMPRONTA domande dell'orda: <sha>` e `IMPRONTA evocati senza mappa, main: <sha>` / `moor: <sha>` (in tutto 8 righe, o 7 se le due degli evocati si uniscono: il numero si scrive nel rapporto e nel compito 10); riga del banco `MUCCHIO a <s> s: al più <n> in un quadretto da 1, in (<x>, <z>)` ogni 10 secondi e nel riepilogo; gruppo `crowd` di `test_canyon_checks` con `CanyonChecksCrowd.CHECKS`; funzione di prova `CanyonChecksCrowd.fullest_square(test) -> int`, che il compito 2 e il 3 riusano.

- [ ] **Step 1: le impronte nuove.** In `tools/horde_fingerprint.gd`: durante il giro "semplice" di `main.tscn`, ogni 30 fotogrammi, 16 chiamate a `nearest_enemy_position` da punti fissi (4 punti × `max_distance` 9 e 14 × `min_distance` 0 e 2, e con `avoid` di un elemento), accumulate in un'impronta. Per gli evocati: in `main.tscn` e `moor.tscn`, un lancio di Sproutlings e uno di Shadow Brood in mezzo all'orda, 600 fotogrammi, impronta di posizioni e numero di creature a ogni fotogramma. Lanciato sul ramo principale importato: i valori si scrivono nel rapporto.
- [ ] **Step 2: prova che le impronte nuove vedono.** Con una modifica di prova, poi tolta (per esempio `max_distance` confrontato con `<=`, e la velocità degli evocati × 1,001), ogni riga nuova cambia. Il rapporto lo dice.
- [ ] **Step 3: il quadretto più pieno nel banco.** `canyon_bench.gd` conta `_pos.floor()` in un dizionario ogni 10 secondi di gioco e alla fine, e scrive la riga `MUCCHIO`. Nessun punto fisso del canyon nel codice.
- [ ] **Step 4: il controllo del mucchio, rosso.**

```gdscript
# canyon_checks_crowd.gd
const PILE_COUNT := 1000        # nemici attorno al primo guado
const PILE_SECONDS := 60.0      # di gioco, col domatore fermo accanto al guado
const PILE_MOST := 8            # al più in un quadretto da 1 unità
# test._check("la folla ferma al guado non si ammucchia", fullest <= PILE_MOST, "al più %d ..." % fullest)
```
  Sul codice di oggi deve dare rosso (misurato a mano prima di K4b: 43 a 50 secondi). Se dà verde il compito si ferma e riferisce.
- [ ] **Step 5: il controllo dell'ordine per strada.** Due nemici sovrapposti sulla stessa riva: A più vicino al domatore in linea d'aria ma con la strada più lunga (deve passare dal guado), B il contrario. Dopo un fotogramma si è spostato A. Verde oggi; visto rosso sostituendo per prova `_ways[i] * _ways[i]` con la distanza in linea d'aria.
- [ ] **Step 6: i punti cattivi accettati correndo.** In `canyon_checks_births.gd`, accanto al controllo di chi corre: dei punti che la ricerca fatta dal controllo dice **sicuramente cattivi** (giro oltre `birth_detour` × 1,1) `_birth_detour` ne accetta al più il 5%. Se oggi è rosso, è un difetto vero: si riferisce coi numeri e si corregge nel compito 2 solo se la causa è nella misura della strada.
- [ ] **Step 7: i due commenti.** Sopra `_birth_detour` e `_birth_point`: la strada e la linea retta arrivano a dov'era il domatore quando la ricerca è cominciata, non a dov'è adesso.
- [ ] **Step 8:** `--only=crowd,births` (il mucchio rosso e dichiarato, il resto verde), impronte uguali sui due alberi per le righe vecchie, commit.

### Task 2: Il mucchio: la pressione torna indietro, e una misura sola

**Files:**
- Modify: `scripts/systems/horde.gd` (`_ready`, nascita, `_remove_dead`, i tre giri di `_update_enemies`), `scripts/systems/horde_field.gd` (`look`), `scripts/resources/horde_config.gd`, `data/config/horde.tres`, `scripts/ui/canyon_checks_crowd.gd`

**Interfaces:**
- Consumes: `CanyonChecksCrowd.fullest_square`, la riga `MUCCHIO` del banco (Task 1).
- Produces: `HordeField.look(...)` dice per ogni nemico se la strada è nota (un elenco in più, o un valore riservato in `_ways`: lo decide chi esegue, e lo scrive nel rapporto); `HordeConfig.crowd_cut_below: float` (0,5), gruppo "Ostacoli della mappa"; elenco per nemico `_cut: PackedByteArray`.

- [ ] **Step 1: una misura sola (b).** Con una mappa e `goal == target`: chi è fuori dalla finestra, o in una cella che la ricerca non ha raggiunto e senza direzione, misura `FAR + distanza in linea d'aria al quadrato`, con `FAR` più grande di ogni strada al quadrato dentro la finestra e ricavato da `field_reach` (non un numero scritto). Mai `INF`: fra chi è fuori deve restare l'ordine per distanza. Senza campo (`field == null`) niente cambia.
- [ ] **Step 2: la pressione torna indietro (a).** Nel terzo giro, ramo della folla: se della spinta `_push[i] * push_share` la mappa ha lasciato passare, lungo la spinta, meno di `crowd_cut_below` di quanto il tetto `thrown_step` avrebbe concesso, `_cut[i] = 1` per il fotogramma dopo. Nel secondo giro, nella coppia, chi ha `_cut` fa cedere l'altro; **agisce solo su chi cede**, non ferma chi è segnato (non è `held`). Chi cede a uno segnato mentre gli è sovrapposto è segnato a sua volta per il fotogramma dopo, così la pressione risale di una fila a fotogramma. `_pin_left` e gli altri fermi veri hanno la precedenza. Due segnati: vale la distanza, come oggi.
- [ ] **Step 3: gli elenchi.** `_cut` dimensionato in `_ready`, azzerato alla nascita, copiato in `_remove_dead`; nello stesso posto si copia anche `_push`, che oggi non lo è (per un fotogramma la coda dei risucchi legge la spinta di un altro).
- [ ] **Step 4: la spinta persa in campo aperto.** Nel ramo di chi è stato spinto da un colpo (`_knock != ZERO`): se la spinta si azzera si giudica contro il punto col tetto (`from + (p - from).limit_length(short_step)`), non contro `p`, così il solo tetto non conta come ostacolo. Controllo in `canyon_checks_crowd.gd`: un nemico spinto in campo aperto in mezzo a una folla tiene la sua spinta; rosso prima.
- [ ] **Step 5: misure, separate e insieme.** Tabella nel rapporto, tre lanci alternati per riga: quadretto più pieno a 0-50 secondi e giro dell'orda (primi 10 secondi, ultimi 10) con 1000 e 2000 nemici al guado 1, per: oggi; solo (a); solo (b); (a) e (b); (a) e (b) con `field_reach` 60. `field_reach` resta 48 se (a) e (b) bastano; se serve 60 si controlla "la strada è pronta entro un secondo" (`READY_SECONDS`) e si riferisce.
- [ ] **Step 6: obiettivi.** `--only=crowd` verde (il mucchio a 1000 ≤ 8); `--only=horde,births,elites` verdi coi limiti di oggi; costo dentro i Global Constraints; con 2000 il quadretto più pieno si scrive nel rapporto, non è un obiettivo. **Se il mucchio a 1000 resta sopra 8, o `_queue_check` / `_crowd_check` diventano rossi: fermarsi e riferire.** La regola "chi è stato respinto non avanza" non si accende.
- [ ] **Step 7:** impronte uguali (7 o 8 righe), gruppi della brughiera, partita automatica del canyon 300 secondi "Nessuno dentro: 0 sbagliati", commit.

### Task 3: Il tetto al costo e due sprechi

**Files:**
- Modify: `scripts/systems/horde.gd` (secondo e terzo giro, `_fused_place`), `scripts/resources/horde_config.gd`, `data/config/horde.tres`, `scripts/ui/canyon_checks_crowd.gd`, se serve `scripts/ui/canyon_checks_horde.gd` (`_cost_check`)

**Interfaces:**
- Produces: `HordeConfig.crowd_pairs_most: int` (24), gruppo "Ostacoli della mappa".

- [ ] **Step 1: il tetto alle coppie (c).** Con una mappa, per ogni elenco `beside` di una cella non si guardano più di `crowd_pairs_most` coppie. Non può scendere sotto 16: i controlli della pila (`_pile_checks`) chiedono una spinta più lunga di `sure_step`. Senza mappa il ciclo è quello di oggi, riga per riga.
- [ ] **Step 2: il controllo del tetto.** In `canyon_checks_crowd.gd`: 300 nemici messi nello stesso quadretto contro la parete; in un fotogramma le coppie guardate (contatore di prova) non superano 300 × 5 × `crowd_pairs_most`, e dopo 5 secondi nessuno è oltre o dentro la pietra. Rosso prima (il contatore supera il limite).
- [ ] **Step 3: i membri della Fusione.** `_fused_place` ricorda la risposta di `obstacles.reached` per lo stesso numero di fotogrammi di `HordeField.REMEMBERED`, e la butta se il centro del blocco cambia cella. `_block_check` e `_block_cost_check` verdi; nel rapporto il costo con 5 blocchi prima e dopo.
- [ ] **Step 4: chi sta fermo in una cella segnata.** Un nemico già giudicato libero in quel punto, per quel genere (cammina o fluttua), non rifà la domanda esatta finché non si sposta, non cambia genere, non va a terra e non viene messo altrove a mano. `_kind_check` e `_lifted_check` verdi; `_cost_check` aggiornato se il suo conto cambia, col motivo nel rapporto.
- [ ] **Step 5:** banco con 2000 al guado 1 prima e dopo (lanci alternati), `--only=crowd,horde`, impronte, brughiera, commit.

### Task 4: I colpi scelgono chi possono colpire

**Files:**
- Modify: `scripts/systems/horde.gd` (`nearest_enemy_position`), `scripts/resources/horde_config.gd`, `data/config/horde.tres`, `scripts/systems/squad.gd` (`_base_target`, `_fire_needle`, il secondo ago), `scripts/systems/projectiles.gd` (il rimbalzo), `scripts/ui/map_obstacles_test.gd` (il tempo di `shot_end`)
- Create: `scripts/ui/canyon_checks_targets.gd`

**Interfaces:**
- Produces:

```gdscript
## shot_from: da dove parte un colpo che le rocce fermano. Con una mappa, fra i nemici a tiro
## risponde il più vicino che quel colpo raggiunge; se nessuno, quello di oggi.
## Vector2.INF (di partenza) = le risposte di sempre.
func nearest_enemy_position(point: Vector2, max_distance: float, min_distance: float = 0.0,
		avoid: TypeData = null, shot_from: Vector2 = Vector2.INF) -> Vector2
```
  `HordeConfig.shot_tests_most: int` (8), gruppo "Ostacoli della mappa": quanti candidati, dal più vicino, ricevono la domanda esatta.

- [ ] **Step 1: quanto costa `shot_end`.** `map_obstacles_test.gd` stampa, come fa per `stepped`, il tempo di `shot_end` in campo aperto, accanto a un masso e lungo il bordo. I numeri vanno nel rapporto e decidono se serve il filtro svelto del passo 3.
- [ ] **Step 2: i controlli, rossi** (`canyon_checks_targets.gd`, gruppo `targets`, con gli attacchi base veri di colibrì e lemure e con Needlestorm):
  - A più vicino dietro la parete, B più lontano e libero: il colpo parte verso B (oggi verso A: rosso);
  - solo A dietro la parete: il colpo parte verso A lo stesso;
  - il rimbalzo del lemure sceglie il prossimo che può colpire dal punto in cui è;
  - gli aghi di Needlestorm, la cui ricerca parte dall'ultimo bersaglio e non dal mostro: colpibile si giudica dal mostro;
  - la talpa (radice sotto il bersaglio, attraversa la roccia) sceglie ancora il più vicino, anche dietro la parete;
  - 300 nemici a tiro tutti dietro la parete: una domanda fa al più `shot_tests_most` conti esatti (contatore di prova);
  - con `shot_from` non dato, cento domande a caso danno le risposte di oggi anche sulla mappa;
  - `avoid` (chi preferisce i nemici senza un certo segno) vale ancora: fra i colpibili prima i "puliti".
- [ ] **Step 3: la domanda.** Un colpo raggiunge un nemico se `map_shape.shot_end(shot_from, nemico)` arriva a meno del raggio del nemico più il raggio di contatto dei proiettili da lui. Si guarda prima il più vicino: se passa (il caso quasi di sempre) la risposta è quella di oggi con un conto esatto in più; se no si raccolgono i candidati a tiro e si provano dal più vicino, al più `shot_tests_most`. Se il passo 1 lo consiglia, prima del conto esatto una lettura dei segni lungo il segmento (`blocks` con `floats` vero: tutti falsi = libero di sicuro). Senza mappa, o con `shot_from` infinito, nessuna riga nuova viene eseguita.
- [ ] **Step 4: chi chiama.** `_base_target` passa l'origine solo per i generi che tirano proiettili (BURST, BOUNCING, PROJECTILE); cono, getto, radice, artigli e schianto no. Gli aghi passano la posizione del mostro. Il rimbalzo passa la posizione del colpo. "In formazione" non cambia (`_formation_check` resta verde). `launch_forecast.gd` non cambia.
- [ ] **Step 5:** `--only=targets,shots,squad,moves` verdi, impronte uguali (la riga "domande dell'orda" compresa), `test_shots_author`, le scene delle linee di colibrì e lemure, brughiera, commit.

### Task 5: Le creature evocate girano attorno agli ostacoli

**Files:**
- Create: `scripts/systems/short_path.gd`
- Modify: `scripts/systems/summons.gd`, `scripts/resources/summons_config.gd`, `data/config/summons.tres`, `scripts/ui/canyon_checks_things.gd`

**Interfaces:**
- Consumes: `MapShape.has_routes()`, `route_index`, `route_point`, `route_size`, `routes()`, `reached`, `stepped`, `is_free`, `nearest_free`.
- Produces:

```gdscript
class_name ShortPath
## I punti da toccare, in fila, per andare a piedi da `from` a `to` restando entro `window` caselle
## da `from`; vuoto = non c'è strada lì dentro. Non guarda più di `most_cells` caselle.
static func find(shape: MapShape, from: Vector2, to: Vector2, window: int, most_cells: int) -> PackedVector2Array
```
  `SummonsConfig.path_window: int` (16), `path_cells_most: int` (600), `path_tries: int` (3), `path_keep_seconds: float` (1,0: per quanto si ricorda che una preda non si raggiunge).

- [ ] **Step 1: i controlli, rossi** (in `canyon_checks_things.gd`):
  - `_around_check` non conta più, **fallisce**: nessuna creatura resta schiacciata dietro il lato lungo di un masso o la parete curva per più di un secondo;
  - preda sull'altra riva a meno di 10 unità da un guado: le creature passano dal guado e mordono;
  - preda che fluttua sopra l'acqua, e un'altra a terra più lontana: mordono quella a terra;
  - preda sull'altra riva lontano dai guadi, nessun'altra: dopo un secondo sono al loro posto, non contro la riva;
  - un posto di riposo che cade nell'acqua o nella roccia viene spostato sul punto libero più vicino;
  - la preda si sposta dall'altra parte del masso a metà strada: la strada si rifà;
  - in un fotogramma non partono più ricerche di `path_tries` per creatura che ha cambiato preda, e nessuna per chi ha la linea libera;
  - senza mappa le creature fanno gli stessi passi di oggi (`_no_map_check` com'è).
- [ ] **Step 2: `ShortPath.find`.** Ricerca in larghezza sulla griglia delle strade di chi cammina, otto vicini, partendo dalla casella libera più vicina a `from` (chi è appoggiato a una riva sta in una casella chiusa). Restituisce pochi punti (solo dove la direzione cambia). Controllo a parte in `test_map_obstacles`: attorno a ogni masso e alla parete, da 40 coppie di punti, la strada trovata si percorre con `stepped` senza fermarsi; da riva a riva lontano dai guadi, entro 16 caselle, vuoto.
- [ ] **Step 3: la preda e la strada.** In `_find_prey` (firma invariata) e nel passo di ogni creatura, solo con una mappa: se la preda non è su un punto libero per chi cammina, o la linea dritta è chiusa (`reached` non arriva) e `ShortPath.find` non trova strada, la preda è ricordata come irraggiungibile per `path_keep_seconds` e si chiede la prossima con `min_distance`, al più `path_tries` volte; poi il posto di riposo. Con una strada, la creatura va al prossimo punto con `stepped`; se in un passo avanza meno di `STOPPED_SHARE` la strada si butta. Stessa cosa per tornare al posto di riposo e per seguire il domatore oltre un guado.
- [ ] **Step 4: gli elenchi.** Quelli nuovi per creatura si dimensionano, spostano e svuotano dove lo fanno `_target` e `_retarget`; nessuna lettura senza mappa (in brughiera `ZonesPack` non li tocca).
- [ ] **Step 5:** `--only=things,moves` verdi, impronte uguali (le righe degli evocati comprese), `test_moves_summons`, brughiera (`errands`, `events_charge`, `road`), la partita automatica del canyon con una squadra che evoca (lumaca e tasso), commit.

### Task 6: Lo spigolo

**Files:**
- Modify: `scripts/resources/map_shape.gd` (`stepped` e chi le fa i conti), `scripts/ui/map_obstacles_test.gd`

- [ ] **Step 1: il controllo, rosso.** In `test_map_obstacles`: accanto allo spigolo vicino a (-35,19, -28,23) e a ogni altro spigolo vivo di rocce e bordo (li trova il controllo, non sono scritti), 200 passi a caso lunghi 0,18: nessuno sposta più della lunghezza del passo più 0,01. Oggi uno arriva a 0,32.
- [ ] **Step 2: la correzione**, la più piccola che fa passare il controllo senza cambiare le risposte lontano dagli spigoli: su 120.000 passi a caso lontani più di 1 unità da ogni spigolo le risposte sono identiche a prima (confronto nel controllo, con le risposte di prima prese dal ramo principale e salvate dalla prova).
- [ ] **Step 3:** la quinta impronta cambia, e solo quella: il rapporto dà il valore nuovo e quanti dei 120.000 passi dell'impronta danno un'altra risposta. `test_map_obstacles`, `test_terrain_shape`, `--only=base,border,squad,leaps` (il controllo "nessuno passa di là senza un salto" lanciato cinque volte: sempre verde), commit.

### Task 7: Il radar disegna torrente, guadi, parete e massi

**Files:**
- Modify: `scripts/ui/minimap.gd`, `scripts/resources/minimap_config.gd`, `data/config/minimap.tres`, `scripts/ui/canyon_game_test.gd` (`_files()`)
- Create: `scripts/ui/canyon_checks_radar.gd`

**Interfaces:**
- Produces: `Minimap.shown_water() -> PackedVector2Array` e `Minimap.shown_rocks() -> PackedVector2Array` (coppie di punti sullo schermo, come `shown_border()`, che **non cambia**); `MinimapConfig.water_color`, `rock_color`.

- [ ] **Step 1: i controlli, rossi** (gruppo `radar`): l'acqua disegnata sta dentro la linea su cui ci si ferma e dentro il cerchio; a ogni guado c'è un varco largo almeno l'80% di `ford_width` in scala; la parete e i cinque massi sono disegnati al loro posto (entro 2 pixel); niente gira con la telecamera; cambiando mappa cambia il disegno; `shown_border()` dà i punti di prima.
- [ ] **Step 2: il disegno.** Quando `map_shape` viene dato si prepara una volta l'elenco dei pezzi nel mondo (il torrente tagliato alla linea su cui ci si ferma e ai guadi; rocce come segmenti spessi il loro raggio), svuotato nello stesso setter che svuota `_dashes`. Si disegnano su `BackCanvas`, sotto i puntini, ritagliati al cerchio pezzo per pezzo. `BackCanvas` si ridisegna quando il domatore si muove **solo se ci sono ostacoli**.
- [ ] **Step 3: `_arena_near()`** non chiama più `nearest_on` a ogni passo del domatore: risponde dai tratti già preparati per `shown_border()`. I controlli del radar in `canyon_checks_aim.gd` restano verdi senza toccarli.
- [ ] **Step 4:** senza mappa `BackCanvas` non si ridisegna mai (contatore nel controllo `_square_check` o accanto) e l'immagine del radar è identica a prima (foto con lo schermo finto, in arena e brughiera). `test_minimap` (senza schermo finto: misura il tempo vero), `--only=radar,aim`, `test_zones_checks --only=events_fog`, `test_zones_map`, `test_hud_zones`, una foto del radar nel canyon per Davide, commit.

### Task 8: La prova del segno

Una prova con la sua regola per decidere. Il risultato è uno dei due: la tecnica nuova adottata con tutti i controlli verdi, oppure tutto rimesso com'era e un rapporto coi numeri.

**Files:**
- Modify (se adottata): `shaders/map_terrain.gdshader`, `shaders/figure_silhouette.gdshader`, `shaders/map_cover.gdshaderinc`, `scripts/systems/figure_silhouette.gd`, `scripts/ui/canyon_checks_silhouette.gd` (`ELITE_SLIVERS`, e la regola dei pixel fuori posto solo per stringerla)

**Interfaces:**
- Produces: nel rapporto, la riga `SEGNO: adottato` o `SEGNO: non adottato`, che il compito 9 legge. Se adottato: la mappa (terreno e rocce, che usano lo stesso shader) scrive nello stencil il valore 2; le sagome passano solo dove quel valore c'è e scrivono 1, così due sagome non si sommano.

- [ ] **Step 1: la variante**, in un commit di prova: lo shader della mappa lascia il segno; la sagoma degli alleati lo usa al posto della lettura della profondità (`is_map`, `faces_eye`, `is_tip`, `map_covers`), tenendo margine e `is_buried`. La vetrina (`map_figure`, `map_silhouette`) non si tocca: `tools/map_check.sh` resta 50 su 50.
- [ ] **Step 2: i numeri.** `test_figure_silhouette` (47), `--only=base,silhouette` (71), `tools/map_check.sh`; e, per i posti di `SLIVER_SPOTS`, i pixel del trattino nelle quattro viste (oggi 19, 37, 39, 72).
- [ ] **Step 3: la regola.** Si adotta se **tutti** i controlli di oggi passano **coi limiti di oggi, nessuno allargato**, e il trattino è 0 pixel in ogni posto e vista. Allora: `ELITE_SLIVERS` a 0, e via dal codice le parti che non servono più (la copia della profondità non viene più chiesta). Se anche un solo controllo non passa: il commit di prova si toglie, e il rapporto dice quale, di quanto, con una foto.
- [ ] **Step 4 (solo se non adottata):** `ground_at` di `map_cover.gdshaderinc` cambia nome (oggi fa a pugni con quella di `terrain.gdshaderinc`, e il compito 9 deve includerle tutte e due); nessun'altra modifica.
- [ ] **Step 5:** nessun "SHADER ERROR", `test_shader_warmup`, `--only=silhouette` due volte da solo e una nel giro intero (stessi numeri), commit.

### Task 9: Le sagome viola dell'orda, con gli occhi rossi

**Files:**
- Create: `shaders/enemy_silhouette.gdshader`, `scripts/ui/canyon_checks_enemy_silhouette.gd`
- Modify: `scripts/systems/horde.gd` (`_ready`, i numeri che ogni fotogramma vanno agli shader, `on_silhouettes_toggled`), `scripts/systems/figure_silhouette.gd` (le priorità), `scenes/tests/test_canyon_game.tscn`, `data/config/shader_warmup.tres`, `scripts/ui/canyon_game_test.gd` (`_files()`), `scripts/ui/canyon_checks_silhouette.gd` (`_silhouettes`, `_switch_check`)

**Interfaces:**
- Consumes: la riga `SEGNO` del compito 8; `MapLook.silhouette_enemy`, `silhouette_alpha`, `silhouette_margin`; le maschere degli occhi che l'orda già prepara (`eye_masks`, una per disegno) e `eye_color` di `corruption.tres`.
- Produces: `@export var map_look: MapLook` su `Horde` (vuoto = niente); nodo `Silhouettes` (un terzo `MultiMeshInstance3D` sullo stesso MultiMesh) creato solo con `map_look` e una mappa che ha le sue tabelle; `Horde.on_silhouettes_toggled(on: bool)`, collegato a `SilhouetteKey` solo in `test_canyon_game.tscn`; priorità: alleati prima, nemici subito dopo, tutti e due prima di ombre e acqua.

- [ ] **Step 1: i controlli, rossi** (gruppo `enemy_silhouette`; pose messe dal controllo, `_anim_time` fermo, icone e tacche degli elementi spente durante le foto; la maschera di un nemico è ciò che cambia nascondendo l'orda):
  - un nemico dietro la parete: i pixel coperti hanno il viola di `silhouette_enemy` alla copertura di `silhouette_alpha` (almeno il 99%), e fuori dalla parte coperta cambia al più lo 0,01% della figura;
  - dentro la sagoma, dove stanno gli occhi del disegno, ci sono pixel del rosso degli occhi (almeno la metà di quelli che ha lo stesso nemico in vista);
  - un élite che si sta purificando, coperto: sagoma senza occhi;
  - 60 nemici in campo aperto, uno dietro l'altro: zero pixel cambiati fra sagome accese e spente;
  - un alleato coperto e un nemico coperto sullo stesso pixel: il colore è quello dell'alleato;
  - un élite coperto; un nemico a terra coperto (la metà sepolta non fa sagoma); un nemico senza disegno (il disco): sagoma tonda;
  - le icone sopra i nemici non diventano sagoma;
  - F11: spente, l'immagine è identica pixel per pixel a quella senza il nodo; riaccese tornano;
  - senza `map_look` (la scena `main.tscn`, e la brughiera): il nodo `Silhouettes` non esiste.
- [ ] **Step 2: lo shader.** Ripete, nell'ordine dell'orda: lo strato dell'atlante dal colore dell'istanza, lo specchio, `enemy_pose`, l'alzata del terreno, poi il margine verso l'occhio. Il disco quando non c'è disegno. Il colore è il viola piatto; dove la maschera degli occhi dello stesso strato è accesa, il rosso degli occhi pieno; niente occhi se l'istanza si sta purificando. Dove appare lo decide la tecnica scelta nel compito 8 (il segno della mappa, o i conti di `map_cover.gdshaderinc`).
- [ ] **Step 3: l'orda.** Il nodo e il materiale nascono in `_ready` solo con `map_look` e tabelle; i numeri di posa passano dalla stessa lista di quelli dell'ombra (`POSE_PARAMETERS`), quelli di ogni fotogramma solo se il materiale esiste. La scena del canyon dà `map_look` all'orda dopo `terrain`; `tools/moor_scene.py` lascia la brughiera identica.
- [ ] **Step 4:** nessun "SHADER ERROR", `test_shader_warmup`, `--only=base,silhouette,enemy_silhouette`, impronte uguali, brughiera, e un foglio di foto per Davide: nemici dietro la parete, una folla dietro la parete, da vicino nel Focus, a 20 e a 70 gradi. Commit.

### Task 10: Prova generale, documenti, consegna

**Files:**
- Modify: `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`
- Create: `docs/superpowers/plans/2026-12-28-canyon-k4b-scelte-di-claude.md`

- [ ] **Step 1: tutto insieme.** `test_canyon_checks` intero (il numero nuovo si scrive in `CLAUDE.md`); forno `--check` 26; `tools/map_check.sh` 50; impronte sui due alberi; `test_map_obstacles`, `test_terrain_shape`, `test_figure_silhouette`, `test_minimap`, `test_shader_warmup`; colpi legati, élite, patto, mosse, linee, riserva; telecamera libera, raffica; brughiera a gruppi; partenza e ritorni.
- [ ] **Step 2: tre partite automatiche intere** (canyon fino a 10:00 con `--menus=120`: "Nessuno dentro: 0 sbagliati"; arena; brughiera breve), nessun `SCRIPT ERROR`.
- [ ] **Step 3: le tabelle.** Costo con 300, 1000 e 2000 (partenza, guado 1, fermo 55 secondi col quadretto più pieno), prima e dopo. Nemici a schermo nei sei posti della tabella di K4a (partenza, torrente, bordo, due guadi, camminando), canyon contro colline: la regola della folla è cambiata, va rimisurata.
- [ ] **Step 4: le foto**, guardate una per una: il guado con 1000 nemici dopo un minuto; colibrì accanto alla parete che tira a chi è libero; gli evocati attorno a un masso e al guado; il radar; le sagome viola.
- [ ] **Step 5: i documenti.** `CLAUDE.md`: come funzionano i cinque lavori e le regole per chi viene dopo; e due frasi da correggere, trovate dal revisore di K4a: quella sui pixel fuori posto delle sagome ("al più due, attaccati" vale per un controllo solo, e lì è il maggiore fra due e un decimillesimo della figura), e l'elenco di chi deve lanciare le impronte (mancano `map_shape.gd`, `zones_horde.gd`, `spatial_grid.gd` e ora `summons.gd` e `zones_pack.gd`; `horde_field.gd` non è coperto da nessuna riga). Diario. `PIANO_CANYON.md`: K4b fatto, cosa resta. Il documento delle scelte: cosa ho deciso io, cosa deve decidere Davide, le misure, **come provarla** passo per passo coi tasti, e gli fps che servono dal suo PC (con F11, 300 nemici, in campo aperto e con la folla dietro la parete).

## Resta fuori da K4b

- **La scritta sopra l'élite battuto** con la telecamera girata: serve la scelta di Davide (il corpo tiene la direzione del mondo in cui è caduto, oppure contano solo i piedi), tocca arena e brughiera. Passo a parte.
- `grid_cell_size` (1,0) più piccola dei nemici di stadio 2 e degli élite: è così anche nel gioco vero, e cambiarla cambia ogni impronta.
- `SHOVE_PIECE` che dà per scontati 60 fotogrammi al secondo; `EliteAttacks.moves_elite` chiamata dall'orda; `ZonesHorde` che finisce i lanci con `_kept_inside` (diventa un difetto solo quando la brughiera avrà una mappa); la tempesta di sabbia e due risucchi sovrapposti senza un controllo loro.
- La partita automatica che aggira gli ostacoli (K5); il canyon nel gioco vero (K6, da ripensare con Davide).

# Canyon, passo K1b (il contorno per la camera che gira) — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ridisegnare il contorno del canyon perché regga la telecamera che gira tutto attorno, con la roccia vicina e le sagome scelte da Davide, e mostrarglielo nella vetrina prima di toccare il gioco.

**Architecture:** tutto resta nel forno e nella vetrina. Il forno impara la regola della camera (l'occhio mai dentro terreno o rocce, da ogni punto del bordo, in ogni direzione e vista) e la regola del "mondo chiuso" (da nessuna vista si vede la fine del terreno), e la ricetta del contorno viene ridisegnata finché le rispetta. Il file della mappa si divide in forma, aspetto e limiti. La vetrina mostra le sagome delle figure coperte dalla roccia e fa i controlli sull'immagine in tutte le direzioni.

**Tech Stack:** Python 3 con numpy e Pillow; Godot 4.7, renderer `gl_compatibility`; GDScript tipizzato; dati `.tres` scritti dal forno.

**Spec:** `docs/PIANO_CANYON.md` (questo piano copre solo il passo K1b della sezione 7; K2-K6 avranno il loro piano dopo il giudizio di Davide). La vetrina e il forno come sono oggi: `CLAUDE.md`, paragrafo "Mappe (dal 2026-12-22)".

## Global Constraints

- Regole di `CLAUDE.md`: numeri solo nei `.tres` o nella ricetta del forno (`tools/map_canyon.py`) che li scrive nei dati; GDScript tipizzato, nomi in inglese, commenti brevi in italiano; niente billboard (`CameraConfig.sprite_basis`); mai `Engine.time_scale`, mai `TIME` negli shader della mappa.
- **Il gioco non si tocca**: niente modifiche a `scenes/main.tscn`, `scenes/arena.tscn`, `scripts/systems/*` tranne `map_terrain.gd` e `map_props.gd`, `scripts/resources/*` tranne `map_*.gd`, `data/config/*`, `data/terrain/*`, shader che non siano della mappa. In questo passo `TerrainData` e la camera del gioco non cambiano (sono K2 e K3).
- **Scelte di Davide (2026-12-22)**: roccia vicina, cioè al bordo ci si ferma contro roccia alta come nella vetrina di oggi; sagome per vedere chi è coperto (chiare per domatore e mostri, viola per l'orda). Nessuna "roccia che si dirada".
- **La camera, coi numeri letti dai file** `data/config/camera.tres` e `data/config/free_camera.tres`, mai copiati a mano: vista normale a 18,5 con inclinazione da 35° a 50°; Focus 38° e 11; mira 46° fino a 22; raffica 48° fino a 26; rincorsa 30° da 7 fino alla distanza più corta che spinta e colpo di camera permettono; margine dell'occhio sopra il terreno 1,5 (`ground_margin`). Il punto guardato sta sempre dentro il campo (la mira si fermerà al bordo: K2).
- **Dentro il campo non cambia niente**: forma del terreno calpestabile, torrente, guadi, parete bassa, massi e punto di partenza restano quelli di oggi. Cambia solo ciò che sta fuori dal punto in cui ci si ferma. Atmosfere, toni e oggetti non si ritoccano: li giudica Davide.
- Limiti che restano: ostacoli dentro il campo alti al massimo 2,5; decorazione nel campo al massimo 0,4; rocce in tutto al massimo 60.000 triangoli e terreno al massimo 400.000 (dire i numeri); `max_ground_luma` 0,18 e `max_ground_saturation` 0,40 non si alzano.
- La mappa è sempre uguale: due sfornate lasciano `git status --short` pulito; il manifesto resta deterministico.
- Verifica: `python3 tools/map_bake.py canyon --check`; `tools/map_check.sh`; `tools/godot.sh --headless --path . --import` senza errori; `tools/godot.sh --headless --path . res://scenes/main.tscn --quit-after 60` senza `SCRIPT ERROR`. Le righe finali attese cambiano coi controlli aggiunti: ogni compito dice il suo numero.
- Commit in italiano con le righe finali della sessione; `git add` per percorso.

## Review Focus

1. **Passaggi fra una vista e l'altra.** L'occhio non deve entrare nella roccia nemmeno a metà strada fra vista normale e rincorsa o Focus: la regola si prova anche su coppie intermedie di inclinazione e distanza. (Task 3)
2. **Schermi non 16:9.** Il mondo chiuso vale anche a 2560×1080 e 1280×1024, in tutte le direzioni. (Task 6)
3. **Figura coperta a metà.** La sagoma compare solo sulla parte coperta, senza orlo doppio né buco sul confine. (Task 5)
4. **Figura coperta da un'altra figura.** Uno sprite davanti a un altro non deve far comparire sagome: solo terreno, rocce e oggetti della mappa coprono. (Task 5)
5. **Mappa senza un pezzo.** Una ricetta senza gola a nord o senza orlo a sud deve dare un controllo che fallisce con un messaggio chiaro, non un errore di Python. (Task 3)
6. **Sfornata ripetuta e manifesto.** Dopo la divisione dei dati, due sfornate non cambiano nessun file e il controllo del manifesto fallisce se manca un file atteso. (Task 2)

## File

| File | Cosa fa |
|---|---|
| `scripts/resources/map_shape.gd` (nuovo) | `MapShape`: la forma: rettangolo, altezze, tetto, campo, partenza, ostacoli, guadi |
| `scripts/resources/map_look.gd` (nuovo) | `MapLook`: l'aspetto: materiali, rocce, oggetti, atmosfere, numeri del disegno |
| `scripts/resources/map_limits.gd` (nuovo) | `MapLimits`: i limiti usati dai controlli |
| `scripts/resources/map_data.gd` | resta il "pacco" che tiene insieme i tre |
| `tools/map_view.py` (nuovo) | la camera del gioco per il forno: viste lette dai `.tres`, occhio, raggi dello schermo |
| `tools/map_canyon.py`, `map_rocks.py`, `map_bake.py`, `map_core.py` | ricetta del contorno, tetto, controlli nuovi, scrittura dei tre file |
| `scripts/ui/map_view_measure.gd` (nuovo) | le misure sulle immagini, tolte da `map_view_test.gd` |
| `scripts/ui/map_view_figures.gd`, `shaders/map_figure.gdshader` | le sagome delle figure coperte |
| `scripts/ui/map_checks_view.gd`, `map_view_test.gd`, `map_view_report.gd` | controlli sull'immagine in tutte le direzioni |
| `data/maps/canyon*.tres`, `art/maps/canyon/*` | scritti dal forno |

---

### Task 1: Pulizia del forno prima di risfornare

**Files:** Modify `tools/map_bake.py`, `tools/map_core.py`, `scripts/systems/map_terrain.gd`, `scripts/ui/map_view_test.gd`, `CLAUDE.md`; Create `scripts/ui/map_view_measure.gd`.

Sono le cose che la revisione finale di M0 ha chiesto "prima della prossima sfornata" (`docs/superpowers/plans/2026-12-22-mappe-m0-scelte-di-claude.md`, sezione 2).

- [ ] **Step 1:** il controllo `manifesto` del forno fallisce se il manifesto non elenca tutti i file che il forno scrive (oggi passa con un manifesto vuoto). Provarlo a mano con un manifesto svuotato: `[NO] manifesto`.
- [ ] **Step 2:** la larghezza dei guadi si misura a passi di 0,05 (oggi 0,2); il controllo `guadi` deve ancora passare, col valore vero scritto nella riga.
- [ ] **Step 3:** `_water_edge` in `map_terrain.gd` cerca l'orlo della cascata solo fuori dal campo calpestabile; l'immagine della cascata prima e dopo è uguale (differenza media per canale < 1/255).
- [ ] **Step 4:** le misure sulle immagini (vuoto, tinte piatte, scuro, non nero, confronto fra due immagini, cattura a due fotogrammi) escono da `map_view_test.gd` in `map_view_measure.gd` (funzioni statiche tipizzate); la cattura e il confronto restano scritti una volta sola e li usano anche `map_view_arena.gd` e `map_checks_water.gd`.
- [ ] **Step 5:** `CLAUDE.md`: dire che `--check` **fallisce apposta** su una macchina con altre versioni di Python, numpy o Pillow, e cosa fare (risfornare lì e guardare cosa cambia).
- [ ] **Step 6:** `python3 tools/map_bake.py canyon --check` → `tutto come previsto (18 controlli)`; `tools/map_check.sh` → `tutto come previsto (44 controlli)`; due sfornate, `git status --short` pulito. Commit `Canyon, K1b: pulizia del forno prima di risfornare`.

---

### Task 2: Il file della mappa diviso in forma, aspetto e limiti

**Files:** Create `scripts/resources/map_shape.gd`, `map_look.gd`, `map_limits.gd`; Modify `scripts/resources/map_data.gd`, `tools/map_bake.py`, `tools/map_core.py`, `scripts/systems/map_terrain.gd`, `scripts/systems/map_props.gd`, `scripts/ui/map_*.gd`; Generated `data/maps/canyon.tres`, `canyon_shape.tres`, `canyon_look.tres`, `canyon_limits.tres`.

**Interfaces — Produces:**

```gdscript
class_name MapShape extends Resource     # ciò che serve a sapere dove si sta e dove non si passa
@export var rect: Rect2
@export var cell: float
@export var field: Rect2
@export var start: Vector2
@export var height_image: Texture2D
@export var height_min: float
@export var height_max: float
@export var obstacles: Array[MapObstacle]
@export var fords: PackedVector2Array
@export var ford_width: float
@export var ford_ramp: float
@export var probe_points: PackedVector2Array
@export var probe_heights: PackedFloat32Array
func heights() -> PackedFloat32Array
func grid_size() -> Vector2i
func height_at(p: Vector2) -> float

class_name MapLook extends Resource      # tutto ciò che serve solo a disegnare
# i campi di oggi di MapData su: luce e maschera, atmosfere, materiali di terreno, acqua e oggetti,
# pezzi del terreno, numeri dell'acqua, rocce (forme e posti), foglio e posti degli oggetti
# con le loro funzioni (rock_transform, prop_spot, ...), coi nomi di oggi

class_name MapLimits extends Resource    # i numeri che usano solo i controlli
# max_ground_luma, max_ground_saturation, contrast_slack, max_prop_luma, max_prop_saturation,
# prop_ink_luma, max_walk_slope_degrees, max_screen_drop, max_field_obstacle_height,
# max_decor_height, view_clearance, max_border_gap, border_check_step, border_fall_probe,
# border_fall, border_water_margin, max_mouth_width

class_name MapData extends Resource      # il pacco
@export var label: String
@export var shape: MapShape
@export var look: MapLook
@export var limits: MapLimits
```

`MapData` non tiene più altri campi né funzioni di comodo che rimandano ai tre: chi usa un dato lo chiede al suo pezzo (`map.shape.height_at(p)`). La divisione non cambia nessun numero.

- [ ] **Step 1: la prova che deve restare vera.** Prima di toccare: `--tour` in una cartella "prima". Dopo: `--tour` in una cartella "dopo". Uno script di confronto (fuori dal repository) deve dare tutte le immagini uguali byte per byte, o con differenza media per canale < 1/255 dove l'acqua si muove.
- [ ] **Step 2:** aggiungere al controllo `dati` della vetrina: `map.shape`, `map.look`, `map.limits` non nulli; `map.shape.rect == Rect2(-150, -150, 300, 260)`; `map.limits.max_ground_luma == 0.18`. Lanciarlo: fallisce.
- [ ] **Step 3:** le tre Resource, il forno che scrive quattro file, i consumatori aggiornati. Il manifesto elenca i file nuovi.
- [ ] **Step 4:** `--check` del forno 18; `tools/map_check.sh` 44; confronto delle immagini dello Step 1; due sfornate pulite; importazione senza errori.
- [ ] **Step 5:** commit `Canyon, K1b: la mappa divisa in forma, aspetto e limiti`.

---

### Task 3: La regola della camera e del mondo chiuso, nel forno

**Files:** Create `tools/map_view.py`; Modify `tools/map_bake.py`, `tools/map_core.py`, `tools/map_rocks.py`, `scripts/resources/map_shape.gd`, `scripts/resources/map_limits.gd`; Generated `art/maps/canyon/roof.png`.

**Interfaces — Produces:**

```python
# tools/map_view.py
@dataclass
class View:
    name: str          # "normale", "focus", "mira", "raffica", "rincorsa"
    tilt: float        # gradi sotto l'orizzonte
    distance: float    # dal punto guardato all'occhio
    fov: float         # apertura verticale, gradi

def game_views(root: Path) -> list[View]
    # tutte le viste del gioco, agli estremi che possono raggiungere, lette da
    # data/config/camera.tres e data/config/free_camera.tres; più le coppie intermedie
    # fra vista normale e rincorsa e fra vista normale e Focus (5 passi ciascuna)
def eye(look_at_xz, ground_y, view: View, turn_deg: float) -> np.ndarray   # punto nel mondo
def screen_rays(view: View, turn_deg: float, aspect: float, columns: int, rows: int) -> np.ndarray

# tools/map_core.py
def roof(build: MapBuild) -> np.ndarray   # sul passo delle altezze: il più alto fra terreno e cima delle rocce
def stop_line(build: MapBuild, step: float) -> np.ndarray   # i punti dove il domatore si ferma, lungo tutto il bordo
```

```gdscript
# MapShape, in più
@export var roof_image: Texture2D      # come height_image: terreno più rocce
func roof_at(p: Vector2) -> float
# MapLimits, in più (scritti dalla ricetta)
@export var eye_margin: float          # dal ground_margin di free_camera.tres
@export var view_directions: int       # 36
@export var view_step: float           # 1.0: passo lungo il bordo
```

Controlli nuovi del forno (da 18 a 21), ognuno con la sua riga e i suoi numeri:

```
occhio fuori: per ogni punto di stop_line (passo view_step), per ognuna delle view_directions
  direzioni e per ogni vista di game_views: l'occhio sta ad almeno eye_margin sopra roof.
  Riga: quante prove, il margine peggiore, dove (punto, direzione, vista).
mondo chiuso: stesse prove, più gli stessi punti con aspect 2560/1080 e 1280/1024: nessun raggio
  di screen_rays (17 colonne x 9 righe) esce dal rettangolo della mappa senza toccare il terreno.
  Riga: quante prove, quanti raggi usciti, il peggiore.
orlo sud: lungo tutto il bordo, torrente escluso, c'è roccia entro max_border_gap dal punto in cui
  ci si ferma: il tratto "dove il terreno scende" non è più un'eccezione.
```

- [ ] **Step 1: i controlli che falliscono.** Scriverli e lanciarli sul canyon di oggi. Atteso: `[NO] occhio fuori` (la prova K1a ha mostrato la camera dentro la parete a 35°), `[NO] mondo chiuso` (verso sud si vede il vuoto), `[NO] orlo sud`. Mettere nel rapporto le tre righe coi numeri.
- [ ] **Step 2:** provare che i controlli non passano a vuoto: una ricetta finta senza rocce al bordo e una con una parete alta 30 a 3 unità dal bordo devono dare le righe giuste; una ricetta senza gola a nord non deve rompere Python (Review Focus 5).
- [ ] **Step 3:** il tetto: `roof()` e `roof.png`, `MapShape.roof_at` (in questo compito si sforna con `--force`, perché i tre controlli nuovi sono ancora rossi e il forno altrimenti non scrive); controllo della vetrina `tetto`: nei punti delle rocce `roof_at >= height_at`, altrove uguali; su 64 sonde scritte dal forno l'errore è <= 0,05.
- [ ] **Step 4:** `tools/map_check.sh` → `tutto come previsto (45 controlli)`. Commit `Canyon, K1b: la regola della camera e del mondo chiuso nel forno`. Il `--check` del forno a questo punto esce con errore su `occhio fuori`, `mondo chiuso` e `orlo sud`, e solo su quelli: è voluto, li rende verdi il compito 4; dirlo nel messaggio del commit.

---

### Task 4: Il contorno ridisegnato

**Files:** Modify `tools/map_canyon.py`, `tools/map_rocks.py`, `tools/map_bake.py`; Generated: tutto ciò che il forno scrive.

Fuori dal punto in cui ci si ferma, tutto attorno:

- **Al bordo, roccia alta** come oggi (il controllo `bordo chiuso` continua a valere, ora anche a sud).
- **Subito dietro, le pareti**, vicine quanto la regola `occhio fuori` permette e non di più: è la scelta di Davide ("roccia vicina"). Dove la regola obbliga ad arretrare, lo spazio fra bordo e parete si riempie di gradoni e pietrisco che salgono, non di piano vuoto.
- **A sud** resta la gola con la cascata, ma con un orlo di roccia dove ci si ferma, e **la parete di fronte**, oltre la gola, che chiude la vista.
- **Il terreno arriva abbastanza lontano**, in tutte le direzioni, da rendere vero `mondo chiuso`; se serve si allarga il rettangolo della mappa (cambiano allora i numeri fissi dei controlli che lo citano: aggiornarli e dirlo).
- **Il taglio dritto** del terreno lungo l'orlo sud sparisce.

- [ ] **Step 1:** ridisegnare la ricetta finché `python3 tools/map_bake.py canyon --check` dà `tutto come previsto (21 controlli)`. Dentro il campo le altezze non cambiano: provarlo confrontando le altezze di prima e di dopo sulle celle calpestabili (differenza massima < 0,001).
- [ ] **Step 2:** `--preview` e **guardare** la pianta: le pareti stanno alla stessa distanza tutto attorno, o si capisce perché no.
- [ ] **Step 3:** sfornare (senza `--force`), importare, `tools/map_check.sh`: i 45 controlli devono passare; se un controllo sull'immagine fallisce per il contorno nuovo, si corregge il contorno, non il controllo. Unica modifica voluta a un controllo: `bordo chiuso` della vetrina non esclude più il tratto "dove il terreno scende" (ora anche a sud c'è roccia), e i numeri che servivano solo a quell'eccezione (`border_fall_probe`, `border_fall`) si tolgono da ricetta e dati.
- [ ] **Step 4: guardare.** `--tour` con il giro della camera: da ogni lato del campo (nord, est, sud, ovest, e i quattro angoli), da dentro guardando fuori e da fuori guardando dentro, a 45° e a 35°, più Focus e rincorsa. Correggere e rilanciare finché: da dentro sembra un canyon e non un anfiteatro; la camera non è mai dentro la roccia; le pietre in primo piano non riempiono il basso dello schermo più di quanto la roccia vicina comporti (dire quanto: quota dell'ultimo quarto di schermo coperta, per lato); a sud si vede la gola, la cascata e la parete di fronte, senza vuoto e senza tagli.
- [ ] **Step 5:** triangoli di terreno e rocce nel rapporto; due sfornate pulite; commit `Canyon, K1b: il contorno ridisegnato per la camera che gira`.

---

### Task 5: Le sagome nella vetrina

**Files:** Modify `scripts/ui/map_view_figures.gd`, `shaders/map_figure.gdshader`, `scripts/ui/map_checks_view.gd`, `scripts/ui/map_view_test.gd`, `tools/map_canyon.py` (colori), `scripts/resources/map_look.gd`.

**Interfaces — Produces:** in `MapLook`, scritti dalla ricetta: `silhouette_ally: Color`, `silhouette_enemy: Color`, `silhouette_alpha: float`.

Ogni figura di prova coperta da terreno, rocce o oggetti della mappa si vede come sagoma piatta nel punto coperto: chiara per domatore e mostri, viola per le dodici figure dell'orda. È solo nella vetrina, per giudicarne l'aspetto su tutto il canyon: nel gioco le sagome arrivano con K3 e K4. Il codice della prova K1a non esiste più: si riscrive pulito. Il tasto **B** le accende e le spegne.

- [ ] **Step 1: i controlli che falliscono** (da 45 a 49; servono lo schermo):

```
sagoma coperta: il domatore messo dietro la parete bassa, visto da 35°: nei pixel dove senza
  sagome c'era roccia compare il colore silhouette_ally (almeno 200 pixel)
sagoma scoperta: lo stesso domatore in campo aperto: 0 pixel del colore della sagoma
sagoma a metà: coperto per metà: i pixel della sagoma stanno solo dove c'era roccia; fra sprite e
  sagoma non resta una riga di pixel di roccia più alta di 1 pixel
sagoma fra figure: un mostro davanti a un altro, in campo aperto: 0 pixel del colore della sagoma
```

- [ ] **Step 2:** lanciarli: falliscono.
- [ ] **Step 3:** shader e figure; colori nella ricetta.
- [ ] **Step 4:** `tools/map_check.sh` → 49. `--tour`: guardare le sagome al bordo da fuori a 45° e 35°, dietro la parete bassa e dietro un masso, in Focus e in rincorsa, nelle tre atmosfere. Scrivere nel rapporto, senza abbellire, dove convincono e dove no (da vicino la prova K1a le dava "figurine piatte").
- [ ] **Step 5:** commit `Canyon, K1b: le sagome delle figure coperte, nella vetrina`.

---

### Task 6: I controlli sull'immagine in tutte le direzioni, documenti e consegna

**Files:** Modify `scripts/ui/map_checks_view.gd`, `scripts/ui/map_view_test.gd`, `scripts/ui/map_view_report.gd`, `CLAUDE.md`, `docs/DIARIO.md`, `docs/PIANO_CANYON.md`.

- [ ] **Step 1:** i controlli `vuoto`, `scuro`, `non nero`, `schermo largo`, `schermo stretto` e `camera fuori terra` guardano in **otto direzioni** (ogni 45°) invece che solo a nord, in tutti i punti del giro; `camera fuori terra` usa il tetto (`roof_at`) e non solo il terreno. Il loro numero non cambia (49). Se `scuro` fallisce guardando da dietro le pareti in luce, si dice quanto e dove nel rapporto e ci si ferma: i toni li decide Davide.
- [ ] **Step 2:** `--orbit-report` e `--contrast-report` coprono le otto direzioni.
- [ ] **Step 3:** `tools/map_check.sh` → `tutto come previsto (49 controlli)`, nessuno `SHADER ERROR`; sotto `--headless` i controlli che non hanno bisogno dello schermo passano e gli altri sono scritti come saltati; forno 21; importazione pulita; `scenes/main.tscn` parte senza `SCRIPT ERROR`; due sfornate pulite.
- [ ] **Step 4:** `CLAUDE.md` ("Mappe": i tre file della mappa, il tetto, i 21 e i 49 controlli, le sagome e il tasto B, i controlli che ora guardano tutto attorno; togliere la frase che dice che guardano solo a nord). `docs/PIANO_CANYON.md`: K1b fatto, con la data. `docs/DIARIO.md`: una voce con ciò che è stato fatto, i numeri (distanza delle pareti dal bordo lato per lato, margine peggiore dell'occhio, triangoli), e **cosa non convince ancora**, senza abbellire.
- [ ] **Step 5:** preparare in una cartella fuori dal repository le immagini per Davide, coi nomi in italiano che dicono cosa sono: da ogni lato, da dentro e da fuori; l'orlo sud con la gola; le sagome al bordo, dietro la parete bassa e dietro un masso; le viste ravvicinate; una tavola "prima e dopo" dello stesso punto del bordo est. Nel rapporto, il testo "come provarla" per chi non programma, col tasto B.
- [ ] **Step 6:** commit `Canyon, K1b: controlli tutto attorno, documenti`. **Ci si ferma qui**: K2 parte solo dopo il giudizio di Davide sul contorno, sulle sagome e sulla vetrina (atmosfera, quanto scuro, oggetti, fps).

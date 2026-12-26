# Mappe in 3D, passo M0 (la vetrina del canyon) — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una scena col solo canyon, senza gioco, vista con le distanze e le inclinazioni della camera della partita e del Focus com'erano allora (sempre verso nord), in tre atmosfere, perché Davide scelga l'atmosfera e dica cosa non va in forme, colori e ostacoli prima che si tocchi il gioco.

**Architecture:** il "forno delle mappe" (Python) ha una ricetta scritta a mano per mappa e scrive altezze, luci del rilievo, forme degli ostacoli, rocce e oggetti; un file di dati `MapData` li porta in Godot; `MapTerrain` costruisce e disegna il terreno. La vetrina ha una camera sua, con gli stessi numeri di `data/config/camera.tres`. Nessun sistema del gioco viene toccato.

**Tech Stack:** Python 3 con numpy e Pillow (niente scipy); Godot 4.7, renderer `gl_compatibility`; GDScript tipizzato; scene `.tscn` scritte a mano; dati `.tres`.

**Spec:** `docs/PIANO_MAPPE.md` (questo piano copre solo il passo M0 della sezione 7; M1-M7 avranno il loro piano dopo il giudizio di Davide sulla vetrina, perché quel giudizio può cambiare forme e misure).

> **Dopo la revisione finale (2026-12-22)** sono cambiati due particolari di questo piano: `shaders/terrain.gdshader` si chiama `shaders/map_terrain.gdshader`, e i controlli del forno sono 18 (si è aggiunto il manifesto), non 17.

## Global Constraints

- Regole di `CLAUDE.md`: numeri solo nei `.tres` (o nella ricetta del forno, che li scrive nel `.tres`); un sistema per file; GDScript tipizzato, nomi in inglese, commenti brevi in italiano; niente billboard (gli oggetti disegnati seguono `CameraConfig.sprite_basis`); mai `Engine.time_scale` e mai `TIME` negli shader (l'acqua va col tempo del gioco).
- **Non si tocca il gioco**: niente modifiche a `scenes/main.tscn`, `scenes/arena.tscn`, né a script esistenti in `scripts/systems/` e `scripts/ui/`. Si aggiungono solo file nuovi.
- Dalla spec, valori esatti: campo circa **140×140**; pendenza calpestabile **≤ 10°**; dislivello dentro una schermata **≤ 2 unità**; ostacoli dentro il campo alti **≤ 2,5**; parete bassa lunga circa **20** e alta **2-2,5**; **4-5** gruppi di massi larghi **2-4**; **due** guadi; decorazione dentro il campo bassa (qui: **≤ 0,4**); a sud il terreno scende, a nord, est e ovest sale.
- **Assi**: l'origine del mondo è il centro del campo (la partenza sta lì vicino); la camera sta a +z e guarda verso -z, quindi **nord = -z**, sud = +z, est = +x.
- Luce da sinistra e da dietro, nella direzione delle ombre degli sprite (`shadow_reach = (0.4, 0.7)` in `data/config/sprite_shade.tres`: l'ombra cade verso +x e +z); pareti rivolte alla camera in penombra, mai nere.
- Terreno sempre più scuro e meno colorato dei mostri: tre toni netti, niente sfumature morbide (style bible, R2).
- La mappa è sempre uguale: il forno usa semi fissi e due sfornate danno file identici byte per byte.
- Verifica: `tools/godot.sh --headless --path . --import` senza errori; poi le prove qui sotto. Gli shader si compilano solo con uno schermo: ogni prova di Godot va lanciata con `xvfb-run` e l'uscita non deve contenere `SHADER ERROR`.
- Commit in italiano con le due righe finali della sessione (`Co-Authored-By`, `Claude-Session`).

## Review Focus

1. **Vuoto oltre la mappa.** Dalla vista più bassa (rincorsa: inclinazione 30°, distanza 7, girata di ±20°) ai quattro estremi del campo non si deve mai vedere la fine del terreno. (Task 4 e 8)
2. **Schermo non 16:9.** Con finestra 2560×1080 e 1280×1024 vale lo stesso: niente vuoto ai lati. (Task 8)
3. **Punto fuori mappa.** `height_at` con un punto oltre il bordo, o con valori non finiti, restituisce l'altezza del bordo più vicino senza errori. (Task 3)
4. **Tempo fermo o lento.** Con `sim_speed` 0,1 l'acqua va a un decimo; con 0 è ferma; dopo molti minuti non fa scatti. (Task 6)
5. **Cambio di atmosfera avanti e indietro.** Passare 1→2→1 dà la stessa immagine di una partenza pulita con la 1. (Task 4)
6. **Sfornata ripetuta.** Sfornare due volte non cambia nessun file. (Task 2)

## File

| File | Cosa fa |
|---|---|
| `tools/map_core.py` | strumenti del forno: rumore, distanza da una spezzata, pendenze, luce cotta, griglie dei punti vietati, scrittura di PNG, OBJ e `.tres` |
| `tools/map_canyon.py` | la ricetta del canyon: ogni cosa al suo posto, con i suoi numeri |
| `tools/map_bake.py` | il forno: `--check`, `--preview DIR`, scrive `art/maps/` e `data/maps/` |
| `scripts/resources/map_obstacle.gd` | `MapObstacle`: una forma che non si attraversa |
| `scripts/resources/map_mood.gd` | `MapMood`: un'atmosfera (colori di cielo, foschia, luce, ombra, acqua) |
| `scripts/resources/map_data.gd` | `MapData`: la mappa come dati, con `height_at` |
| `data/maps/canyon.tres`, `data/maps/canyon_moods/*.tres` | scritti dal forno |
| `art/maps/canyon/` | `height.png`, `light.png`, `mask.png`, `rock_*.obj`, `props.png`: scritti dal forno, non si ritoccano a mano |
| `scripts/systems/map_terrain.gd` | `MapTerrain`: costruisce terreno, rocce e acqua, applica l'atmosfera |
| `scripts/systems/map_props.gd` | `MapProps`: gli oggetti disegnati, in piedi, girati come la camera |
| `shaders/terrain.gdshader`, `shaders/map_water.gdshader`, `shaders/map_prop.gdshader` | roccia e sabbia; torrente; oggetti disegnati |
| `scenes/map.tscn` | la mappa pronta da mettere in una scena (prenderà il posto di `arena.tscn` al passo M7) |
| `scenes/tests/test_map_view.tscn`, `scripts/ui/map_view_test.gd` | la vetrina: da guardare, automatica con `--check`, immagini con `--tour=DIR` |

Comandi usati in tutti i compiti:

```bash
python3 tools/map_bake.py canyon --check
python3 tools/map_bake.py canyon --preview <cartella>
xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . res://scenes/tests/test_map_view.tscn -- --check --quit-at-end
xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . res://scenes/tests/test_map_view.tscn -- --tour=<cartella> --quit-at-end
```

Righe finali attese: `Forno delle mappe, canyon: tutto come previsto (N controlli).` e `Vetrina della mappa: tutto come previsto (N controlli).` Ogni controllo scrive `[ok]` o `[NO]`; con un `[NO]` la riga finale elenca cosa non va e il processo esce con codice 1.

---

### Task 1: Documenti dell'approvazione

**Files:**
- Modify: `docs/PIANO_MAPPE.md`, `docs/DESIGN.md`, `CLAUDE.md`, `docs/DIARIO.md`

- [ ] **Step 1:** in `docs/PIANO_MAPPE.md` sostituire la riga "Da approvare" con: *Approvato da Davide il 2026-12-22. Si costruisce nei passi M0-M7.*
- [ ] **Step 2:** in `docs/DESIGN.md`, riga "Fuori dal prototipo": al posto di "più mappe o biomi" scrivere "più di una mappa o bioma (la prima mappa in 3D, il canyon, è in lavorazione dal 2026-12-22: `docs/PIANO_MAPPE.md`)". In "Decisioni prese durante lo sviluppo" aggiungere la voce **Mappe** con le decisioni di Davide del 2026-12-22 (sezioni 1 e 9 della spec), tenendole distinte dalle proposte di Claude (sezione 10). Non toccare "una run dura 10 minuti in un'unica arena": resta vero fino a M7.
- [ ] **Step 3:** in `CLAUDE.md`, sezione "Fase attuale", dopo il paragrafo della vita dei mostri, aggiungere un paragrafo **Mappe in 3D**: eccezione approvata da Davide il 2026-12-22 alla regola delle fasi; progetto in `docs/PIANO_MAPPE.md`; passi M0-M7; fino a M7 la partita resta sul pavimento a griglia.
- [ ] **Step 4:** in `docs/DIARIO.md` una voce "2026-12-22 — Mappe in 3D: progetto approvato" con le decisioni, e una voce "Piano: le mappe in 3D" con l'elenco M0-M7 della spec.
- [ ] **Step 5:** verificare con `grep -n "Mappe" CLAUDE.md docs/DESIGN.md docs/DIARIO.md` che le tre voci ci siano; commit `Mappe in 3D: progetto approvato, design e regole aggiornati`.

---

### Task 2: Il forno e la forma del canyon

**Files:**
- Create: `tools/map_core.py`, `tools/map_canyon.py`, `tools/map_bake.py`

**Interfaces — Produces** (usati dai compiti 3-7):

```python
# tools/map_core.py
@dataclass
class Obstacle:
    kind: str          # "rock" | "water" | "border"
    points: list[tuple[float, float]]   # spezzata, in unità del mondo (x, z)
    radius: float      # metà spessore
    height: float      # quanto sporge dal terreno (0 per l'acqua)
    closed: bool       # la spezzata si richiude (il bordo)
    stops_shots: bool  # ferma i proiettili (roccia e bordo sì, acqua no)

@dataclass
class MapBuild:
    name: str
    rect: tuple[float, float, float, float]   # tutto il terreno disegnato: x e z dell'angolo nord-ovest, larghezza, profondità
    cell: float                   # lato di una cella delle altezze
    height: np.ndarray            # float32 [righe z, colonne x], in unità
    obstacles: list[Obstacle]
    start: tuple[float, float]
    rocks: list[tuple]            # (x, z, yaw, scale, mesh_index)        riempito al compito 5
    props: list[tuple]            # (x, z, cell_index, height, mirror)    riempito al compito 7
    moods: list[dict]             # riempito al compito 4

def blocked_grid(build: MapBuild, kinds: set[str]) -> np.ndarray   # bool, celle da 1 unità
def slope_degrees(height: np.ndarray, cell: float) -> np.ndarray
def bake_light(height: np.ndarray, cell: float, sun: tuple[float, float, float]) -> np.ndarray  # 0..1

# tools/map_canyon.py
def build() -> MapBuild
```

In `tools/map_canyon.py`, in cima, come costanti con un commento in italiano ciascuna: `FIELD = 140.0`, `APRON_NORTH = APRON_SIDE = 80.0`, `APRON_SOUTH = 40.0`, `CELL = 0.5`, `MAX_WALK_SLOPE = 10.0`, `MAX_SCREEN_DROP = 2.0`, `SCREEN_WINDOW = (28.0, 22.0)`, `MAX_FIELD_OBSTACLE = 2.5`, `FORD_WIDTH = 6.0`, `START_CLEARANCE = 8.0`, `MIN_OPEN = 0.85`, `SEED = 20261222`.

- [ ] **Step 1: scrivere i controlli che falliscono.** In `tools/map_bake.py`, `check(build) -> list[str]` con questi controlli, e `map_canyon.build()` che per ora restituisce un terreno piatto senza ostacoli:

```
campo: il riquadro delle celle libere è largo e profondo fra 130 e 150
pendenza: sulle celle libere slope_degrees(...).max() <= MAX_WALK_SLOPE
dislivello: in ogni finestra SCREEN_WINDOW, max - min delle altezze libere <= MAX_SCREEN_DROP
rilievo: fra tutte le celle libere, max - min >= 4.0 (il campo non è piatto)
aperto: celle libere / celle dentro il bordo >= MIN_OPEN
unito a piedi: le celle libere (acqua e roccia vietate) sono una sola regione, a partire da start
unito in volo: le celle libere per chi fluttua (solo roccia vietata) sono una sola regione
torrente: un solo ostacolo "water" che taglia il campo in due rive, senza i guadi
guadi: esattamente 2 varchi nell'acqua, ognuno largo >= FORD_WIDTH
parete: un ostacolo "rock" lungo fra 18 e 24, alto fra 2.0 e 2.5
massi: 4 o 5 gruppi "rock", ognuno largo fra 2 e 4
altezze: nessun ostacolo dentro il campo con height > MAX_FIELD_OBSTACLE
partenza: start libero, a >= START_CLEARANCE da ogni ostacolo
sud: la media delle altezze nei 10 u oltre il bordo sud è <= minimo del campo - 3
nord: entro 20 u oltre il bordo nord il terreno sale di >= 12 sopra il massimo del campo
contorno: rect copre il campo più APRON_* su ogni lato, cioè (-150, -150, 300, 260)
ripetibile: build() chiamata due volte dà height identiche (np.array_equal) e gli stessi ostacoli
```

- [ ] **Step 2:** lanciare `python3 tools/map_bake.py canyon --check`. Atteso: esce con codice 1, con `[NO]` almeno su rilievo, torrente, guadi, parete, massi, sud, nord.
- [ ] **Step 3: scrivere la ricetta.** `build()` compone il canyon come nello schema della sezione 5 della spec: fondo ondulato largo (rumore a bassa frequenza, limato finché la pendenza resta sotto il limite), torrente in diagonale da nord-ovest a sud-est come spezzata morbida scavata di 0,6-1 nel fondo, due guadi dove il letto risale al livello delle rive, parete bassa a est della partenza, massi sparsi, bordo come spezzata chiusa irregolare, grande parete a nord e ai lati, terreno che scende a sud. Il rilievo delle pareti si aggiunge solo fuori dal bordo, sfumando sul bordo stesso.
- [ ] **Step 4:** `--preview DIR` scrive `plan.png` (altezze in grigio con curve di livello, ostacoli colorati per tipo, guadi segnati, partenza, e sopra il riquadro di ciò che la camera inquadra da `start`) e `slope.png` (pendenze, con le celle libere oltre 8° in rosso). Lanciarlo e **guardare** `plan.png`: il torrente attraversa tutto il campo, i guadi sono distanti fra loro, niente ostacolo sta nel riquadro della camera alla partenza.
- [ ] **Step 5:** `python3 tools/map_bake.py canyon --check`. Atteso: `Forno delle mappe, canyon: tutto come previsto (17 controlli).` (18 dalla revisione finale)
- [ ] **Step 6:** commit `Mappe, M0: il forno delle mappe e la forma del canyon`.

---

### Task 3: La mappa come file di dati

**Files:**
- Create: `scripts/resources/map_obstacle.gd`, `scripts/resources/map_data.gd`, `scenes/tests/test_map_view.tscn`, `scripts/ui/map_view_test.gd`
- Modify: `tools/map_core.py`, `tools/map_bake.py` (scrittura dei file)
- Generated: `art/maps/canyon/height.png` (+ `.import`), `data/maps/canyon.tres`

**Interfaces — Produces:**

```gdscript
class_name MapObstacle extends Resource
enum Kind { ROCK, WATER, BORDER }
@export var kind: Kind
@export var points: PackedVector2Array
@export var radius: float
@export var height: float
@export var closed: bool
@export var stops_shots: bool

class_name MapData extends Resource
@export var label: String
@export var rect: Rect2              # tutto il terreno, in unità del mondo
@export var cell: float
@export var field: Rect2             # il riquadro del campo calpestabile
@export var start: Vector2
@export var height_image: Texture2D  # rosso = byte alto, verde = byte basso
@export var height_min: float
@export var height_max: float
@export var obstacles: Array[MapObstacle]
@export var max_walk_slope_degrees: float
@export var max_screen_drop: float
@export var max_field_obstacle_height: float
@export var max_decor_height: float
@export var probe_points: PackedVector2Array    # punti di controllo scritti dal forno
@export var probe_heights: PackedFloat32Array
func heights() -> PackedFloat32Array   # decodificate una volta e tenute
func grid_size() -> Vector2i           # colonne (x), righe (z)
func height_at(p: Vector2) -> float    # bilineare; fuori mappa vale il bordo più vicino
```

Negli script i valori di partenza sono zero o vuoti: i valori veri li scrive il forno nel `.tres` (come in `arena_config.gd`). `height.png` senza trasparenza; nel suo `.import`: `compress/mode=0`, `mipmaps/generate=false`, `detect_3d/compress_to=0` (il forno scrive anche il `.import` la prima volta, copiando quello di uno sprite e cambiando queste voci). Il forno sceglie 64 `probe_points` a caso col seme (metà nel campo, metà fuori) e ne scrive l'altezza vera.

- [ ] **Step 1: la prova che fallisce.** `test_map_view.tscn`: un `Node3D` con lo script `map_view_test.gd` e il campo `map` = `data/maps/canyon.tres`. Con `--check`:

```
dati: label == "canyon", rect == Rect2(-150, -150, 300, 260), cell == 0.5, field largo e profondo fra 130 e 150
ostacoli: 1 WATER, 1 BORDER chiuso, almeno 5 ROCK; i ROCK e il BORDER hanno stops_shots, il WATER no
altezze: heights().size() == grid_size().x * grid_size().y
sonde: per ognuna delle 64 probe_points, abs(height_at(p) - probe_heights[i]) <= 0.02
fuori mappa: height_at(Vector2(1e6, -1e6)) == height_at dell'angolo più vicino; nessun errore
non finito: height_at(Vector2(NAN, 0)) restituisce un numero finito
partenza: height_at(start) è finito e start sta dentro field
```

- [ ] **Step 2:** lanciare la prova. Atteso: fallisce perché `data/maps/canyon.tres` non esiste.
- [ ] **Step 3:** scrivere le due Resource e la scrittura nel forno (`write_height_png`, `write_tres`).
- [ ] **Step 4:** `python3 tools/map_bake.py canyon`, poi `tools/godot.sh --headless --path . --import`, poi la prova. Atteso: `Vetrina della mappa: tutto come previsto (7 controlli).`
- [ ] **Step 5:** sfornare una seconda volta e controllare con `git status --short` che nessun file risulti cambiato (Review Focus 6).
- [ ] **Step 6:** commit `Mappe, M0: la mappa come file di dati`.

---

### Task 4: Il terreno, la luce e le tre atmosfere

**Files:**
- Create: `scripts/systems/map_terrain.gd`, `scripts/resources/map_mood.gd`, `shaders/terrain.gdshader`, `scenes/map.tscn`
- Modify: `tools/map_core.py`, `tools/map_canyon.py`, `tools/map_bake.py`, `scripts/resources/map_data.gd`, `scripts/ui/map_view_test.gd`, `scenes/tests/test_map_view.tscn`
- Generated: `art/maps/canyon/light.png`, `mask.png`, `data/maps/canyon_moods/{crepuscolo,luna,temporale}.tres`

**Interfaces — Produces:**

```gdscript
# MapData, in più
@export var light_image: Texture2D   # luce cotta del rilievo: rosso = sole/ombra, verde = angoli chiusi
@export var mask_image: Texture2D    # rosso = sabbia/roccia, verde = bagnato, blu = variazione larga
@export var moods: Array[MapMood]
@export var default_mood: int
@export var max_ground_luma: float        # partenza 0.30
@export var max_ground_saturation: float  # partenza 0.40

class_name MapMood extends Resource
@export var label: String
@export var sky_color: Color
@export var fog_color: Color
@export var fog_density: float
@export var light_color: Color     # tono in luce
@export var mid_color: Color       # tono di mezzo
@export var shade_color: Color     # tono in ombra
@export var rim_color: Color       # riga di luce sui bordi in alto
@export var water_color: Color

class_name MapTerrain extends Node3D
signal mood_changed(index: int)
@export var map: MapData
func apply_mood(index: int) -> void
func triangle_count() -> int
func sample_vertices(count: int) -> PackedVector3Array   # per le prove: vertici del terreno, nel mondo
```

`scenes/map.tscn`: radice `Map` (`MapTerrain`), figlio `WorldEnvironment`. Nessuna luce di Godot e nessuna ombra in tempo reale: lo shader è `unshaded` e calcola da solo i tre toni dalla luce cotta e dalla direzione del sole. Il terreno è diviso in pezzi (decide chi costruisce quanti), col contorno più rado.

La vetrina prende una camera sua: `Camera3D` con `fov` = `fov_degrees` di `data/config/camera.tres`, posizione = punto guardato + `CameraConfig.eye_offset_for(tilt, distance)` (funzione statica) girato dell'angolo di girata attorno all'asse verticale, punto guardato a quota `map.height_at`. Tre viste, coi numeri di `camera.tres`: classica (`tilt_degrees`, `distance`), Focus (`focus_tilt_degrees`, `focus_distance`), rincorsa (`windup_tilt_degrees`, `windup_distance`). Dentro la scena anche `scenes/hd2d_filter.tscn`, così l'aspetto è quello vero.

Punti di vista del giro (`TOUR`, in `map_view_test.gd`): partenza; guado nord; guado sud; parete bassa; un gruppo di massi; estremo nord, sud, est e ovest del campo (presi da `map.field`).

- [ ] **Step 1: i controlli che falliscono**, aggiunti a `--check`:

```
terreno: per ognuno dei sample_vertices(2000), y == map.height_at(x, z) entro 0.01
triangoli: triangle_count() <= 400000
atmosfere: map.moods.size() == 3 e le tre label sono diverse
vuoto: con il colore di fondo forzato a magenta puro, senza foschia e senza filtro, in ognuno dei 9 punti del giro, nelle viste classica, Focus e rincorsa, con girata -20, 0 e +20, i pixel magenta sono 0
scuro: per ogni atmosfera, vista classica nei 9 punti, senza figure, col filtro HD-2D acceso: media della luminosità (0.2126 R + 0.7152 G + 0.0722 B) <= map.max_ground_luma e media della saturazione <= map.max_ground_saturation
non nero: stesse immagini, meno del 2% dei pixel con luminosità < 0.02
avanti e indietro: apply_mood(0), apply_mood(1), apply_mood(0) dà un'immagine uguale a quella dopo il solo apply_mood(0) (differenza media per canale < 1/255)
shader: l'uscita del processo non contiene "SHADER ERROR"
```

- [ ] **Step 2:** lanciare la prova con `xvfb-run`. Atteso: fallisce su tutti i controlli nuovi.
- [ ] **Step 3:** nel forno, `bake_light` (ombra del sole lungo la direzione delle ombre degli sprite, più angoli chiusi) e la maschera dei materiali; le tre atmosfere come dizionari nella ricetta (crepuscolo rosso spento, notte con la luna, cielo coperto prima del temporale), scritte come `.tres`.
- [ ] **Step 4:** `MapTerrain` e `shaders/terrain.gdshader`: roccia a strati secondo l'altezza del mondo (righe nette, ondulate da un rumore), sabbia sul piano, senza stiramenti sulle pareti ripide; tre toni netti; riga di luce sui bordi in alto; foschia verso il fondo e in lontananza.
- [ ] **Step 5:** `--tour=DIR` salva, per ogni atmosfera e punto del giro, vista classica e Focus girata di +20°: `<atmosfera>_<punto>_<vista>.png`, 1920×1080, con il filtro HD-2D.
- [ ] **Step 6:** lanciare `--check`. Atteso: tutti `[ok]`. Poi lanciare `--tour` e **guardare** almeno 12 immagini (le tre atmosfere per partenza, guado nord, estremo nord, estremo sud). Correggere e rilanciare finché valgono tutte: gli strati di roccia si leggono; nessuna parete ha la trama stirata; la parete a nord fa da fondo scuro con la riga di luce in alto; a sud si capisce che il terreno scende; i dislivelli del campo si vedono; le tre atmosfere sono chiaramente diverse fra loro.
- [ ] **Step 7:** commit `Mappe, M0: terreno, luce cotta e tre atmosfere`.

---

### Task 5: Rocce e massi

**Files:**
- Modify: `tools/map_core.py`, `tools/map_canyon.py`, `tools/map_bake.py`, `scripts/resources/map_data.gd`, `scripts/systems/map_terrain.gd`, `scripts/ui/map_view_test.gd`
- Generated: `art/maps/canyon/rock_0.obj` … `rock_5.obj`

**Interfaces — Produces:**

```gdscript
# MapData, in più
@export var rock_meshes: Array[Mesh]
@export var rocks: PackedFloat32Array   # passo 5: x, z, girata in radianti, scala, indice della forma
const ROCK_STRIDE: int = 5
```

Le rocce sono forme a facce piatte generate dal forno (sei, da un seme), disegnate con lo stesso `terrain.gdshader` in coordinate del mondo, così strati e toni continuano dal terreno alla roccia. Un `MultiMeshInstance3D` per forma. Coprono la parete bassa, i gruppi di massi e il piede delle pareti del bordo.

- [ ] **Step 1: i controlli che falliscono:**

```
rocce: map.rocks.size() % 5 == 0 e ci sono almeno 20 rocce
dentro le forme: ogni roccia con cima oltre max_decor_height sopra il terreno ha il centro dentro un ostacolo ROCK o BORDER (distanza dalla spezzata <= radius)
basse nel campo: nessuna roccia dentro il campo ha la cima oltre max_field_obstacle_height sopra il terreno
appoggiate: la base di ogni roccia sta sotto il terreno in tutti i punti del suo contorno (niente fessure)
ostacoli coperti: lungo ogni ostacolo ROCK, ogni 1.5 unità c'è una roccia entro radius
```

- [ ] **Step 2:** lanciare `--check`: fallisce sui cinque controlli.
- [ ] **Step 3:** generazione delle forme e dei posti nel forno; disegno in `MapTerrain`.
- [ ] **Step 4:** `--check` tutto `[ok]`; `--tour` e guardare parete bassa e massi nelle tre atmosfere: si capisce che non si passa, non sembrano appoggiati sopra, non coprono più di una fascia stretta di terreno dietro di sé.
- [ ] **Step 5:** commit `Mappe, M0: rocce e massi`.

---

### Task 6: Il torrente

**Files:**
- Create: `shaders/map_water.gdshader`
- Modify: `scripts/systems/map_terrain.gd`, `scripts/ui/map_view_test.gd`

**Interfaces — Produces:**

```gdscript
# MapTerrain, in più
func on_sim_speed_changed(sim_speed: float) -> void
func water_time() -> float    # i secondi di gioco che l'acqua ha visto, dentro [0, water_period())
func water_period() -> float
func set_water_time(seconds: float) -> void   # per le prove
```

L'acqua è un nastro costruito dalla spezzata dell'ostacolo `WATER`, poco sotto le rive; ai guadi è bassa e lascia vedere il fondo, con increspature attorno ai sassi. `MapTerrain` porta avanti un suo contatore con `delta * sim_speed` e lo passa allo shader; il contatore torna a zero a un multiplo del periodo del disegno, così non fa scatti.

- [ ] **Step 1: i controlli che falliscono:**

```
niente TIME: il testo di shaders/map_water.gdshader e di shaders/terrain.gdshader non contiene "TIME"
tempo normale: dopo 60 fotogrammi con sim_speed 1.0, water_time() è cresciuto di circa 60 * delta (entro il 5%)
Focus: dopo on_sim_speed_changed(0.1) e 60 fotogrammi, è cresciuto di un decimo (entro il 5%)
fermo: dopo on_sim_speed_changed(0.0) e 60 fotogrammi, non è cresciuto
ritorno: dopo set_water_time(water_period() - 0.01) e qualche fotogramma, water_time() resta dentro [0, water_period()) e l'immagine del guado un attimo prima e un attimo dopo il ritorno è uguale (differenza media per canale < 2/255)
guadi: nei due guadi il nastro dell'acqua sta a meno di 0.15 sopra il fondo; altrove a più di 0.4
```

- [ ] **Step 2:** lanciare `--check`: fallisce sui sei controlli.
- [ ] **Step 3:** nastro, shader e contatore.
- [ ] **Step 4:** `--check` tutto `[ok]`; `--tour` e guardare i due guadi: si capisce a colpo d'occhio dove si passa e dove no, in tutte e tre le atmosfere.
- [ ] **Step 5:** commit `Mappe, M0: il torrente e i guadi`.

---

### Task 7: Piante e oggetti disegnati dal codice

**Files:**
- Create: `scripts/systems/map_props.gd`, `shaders/map_prop.gdshader`
- Modify: `tools/map_core.py`, `tools/map_canyon.py`, `tools/map_bake.py`, `scripts/resources/map_data.gd`, `scenes/map.tscn`, `scripts/ui/map_view_test.gd`
- Generated: `art/maps/canyon/props.png`

**Interfaces — Produces:**

```gdscript
# MapData, in più
@export var prop_sheet: Texture2D
@export var prop_cells: Vector2i        # colonne e righe del foglio
@export var props: PackedFloat32Array   # passo 5: x, z, indice della casella, altezza in unità, specchiato (0/1)
const PROP_STRIDE: int = 5

class_name MapProps extends Node3D
@export var map: MapData
@export var camera_config: CameraConfig
func on_tilt_changed(tilt_degrees: float) -> void
func on_turn_changed(turn_degrees: float) -> void
```

Il forno disegna un foglio di oggetti del canyon (ciuffi secchi, rami, sterpi, ossa; almeno 8 caselle) con le regole della style bible: contorno quasi nero continuo, tre toni per colore, luce dall'alto a sinistra, niente sfumature. `MapProps` li mette in piedi in un solo `MultiMeshInstance3D`, girati con `camera_config.sprite_basis(tilt, turn)`, coi piedi a `map.height_at`. I sassi piccoli sono rocce del compito 5 in scala ridotta, non disegni.

- [ ] **Step 1: i controlli che falliscono:**

```
oggetti: map.props.size() % 5 == 0, almeno 60 oggetti, almeno 8 caselle usate
bassi nel campo: ogni oggetto dentro map.field ha altezza <= map.max_decor_height
liberi: nessun oggetto dentro il campo sta nell'acqua (dentro la forma WATER, fuori dai guadi)
radi: in nessun riquadro di 10×10 unità del campo ci sono più di 6 oggetti
partenza pulita: nessun oggetto entro 6 unità da map.start
girati: dopo on_tilt_changed(30) e on_turn_changed(20), la base di ogni quad è uguale a camera_config.sprite_basis(30, 20)
appoggiati: i piedi di ogni oggetto stanno a map.height_at entro 0.02
```

- [ ] **Step 2:** lanciare `--check`: fallisce sui sette controlli.
- [ ] **Step 3:** disegno del foglio e dei posti nel forno (`--preview` scrive anche `props.png` ingrandito su fondo scuro: guardarlo prima di andare avanti); `MapProps` e shader.
- [ ] **Step 4:** `--check` tutto `[ok]`; `--tour` e guardare. Domanda a cui rispondere onestamente nel diario: accanto a uno sprite dei mostri (compito 8) questi oggetti sembrano della stessa mano, o più poveri?
- [ ] **Step 5:** commit `Mappe, M0: piante e oggetti disegnati dal forno`.

---

### Task 8: La vetrina completa e la consegna a Davide

**Files:**
- Modify: `scripts/ui/map_view_test.gd`, `scenes/tests/test_map_view.tscn`, `CLAUDE.md`, `docs/DIARIO.md`

Nella vetrina, senza `--check` e senza `--tour`: **WASD** sposta il punto guardato (20 unità al secondo, fermato dentro `map.field`); **1, 2, 3** le atmosfere; **F** passa da vista classica a Focus a rincorsa; **Q / E** girano la camera di -20° / +20°; **G** mostra e nasconde le figure di prova; **H** accende e spegne il filtro HD-2D; **T** rallenta il tempo a 0,1 e lo riporta a 1. In alto a sinistra una riga con atmosfera, vista e tasti.

Figure di prova (solo `Sprite3D` e un quad, niente sistemi del gioco), attorno al punto guardato e coi piedi a `map.height_at`: tre mostri (`art/sprites/furetto_mascherato_1.png`, `medusa_ciclope_2.png`, `tartaruga_cyborg_3.png`), una capsula bianca alta 1,6 per il domatore, e dodici sagome viola scure per dare la misura dell'orda. Girate con `CameraConfig.sprite_basis`, mai billboard.

- [ ] **Step 1: i controlli che falliscono:**

```
figure: 3 mostri, 1 domatore, 12 sagome; i piedi di ognuna a map.height_at entro 0.02
figure girate: dopo Q, la base di ogni figura è sprite_basis(tilt, -20)
risalto: per ogni atmosfera, alla partenza, la luminosità media dei pixel dei tre mostri supera di almeno 0.15 quella del terreno attorno
tasti: 1/2/3 cambiano atmosfera (mood_changed con l'indice giusto); F fa il giro delle tre viste; T porta water_time() a un decimo della velocità
confine: tenendo W per 30 secondi il punto guardato resta dentro map.field
schermo largo: con la finestra a 2560×1080 il controllo "vuoto" del compito 4 passa
schermo stretto: con la finestra a 1280×1024 il controllo "vuoto" del compito 4 passa
```

- [ ] **Step 2:** lanciare `--check`: fallisce sui sette controlli.
- [ ] **Step 3:** tasti, figure, e nel giro (`--tour`) le immagini con e senza figure.
- [ ] **Step 4:** `--check` completo. Atteso: `Vetrina della mappa: tutto come previsto (N controlli).` senza `SHADER ERROR`. Poi `tools/godot.sh --headless --path . --import` senza errori, e la scena di gioco che parte ancora: `tools/godot.sh --headless --path . res://scenes/main.tscn --quit-after 60` senza errori di script.
- [ ] **Step 5: l'ultima passata con gli occhi.** `--tour` e guardare **tutte** le immagini. Per ognuna, la lista di "Da evitare" della spec: niente copre le figure; niente galleggia o sprofonda; lo sfondo non ruba la scena; in più le liste dei compiti 4-7. Ogni difetto trovato si corregge nel forno o negli shader e si rilancia tutto. Nel diario si scrive cosa resta che non convince, senza abbellirlo.
- [ ] **Step 6:** `CLAUDE.md`: in "Struttura delle cartelle" aggiungere `data/maps/`, `art/maps/`, gli script `tools/map_*.py` e, in `scripts/systems/`, `map_terrain` e `map_props`; in "Grafica nel prototipo" un paragrafo **Mappe (dal 2026-12-22)** con forno, comandi e scena della vetrina. `docs/DIARIO.md`: cosa è stato fatto, numeri della ricetta, cosa resta aperto.
- [ ] **Step 7:** commit `Mappe, M0: la vetrina del canyon`, push.
- [ ] **Step 8: consegna.** Mandare a Davide una scelta di immagini (le tre atmosfere alla partenza e a un guado, la parete bassa, l'estremo sud, la pianta dall'alto) e le istruzioni per provarla: aprire `scenes/tests/test_map_view.tscn` in Godot, premere F6, tasti come sopra. Chiedergli: quale atmosfera; cosa non va in forme, colori, ostacoli; se gli oggetti disegnati dal codice reggono accanto ai mostri; se il campo di 140×140 è della misura giusta. **Ci si ferma qui**: M1 parte solo dopo la sua risposta.

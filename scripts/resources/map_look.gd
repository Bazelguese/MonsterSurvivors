class_name MapLook
extends Resource
## L'aspetto della mappa: tutto ciò che serve solo a disegnarla (luce cotta, materiali,
## atmosfere, acqua, rocce, oggetti disegnati). Dove si cammina lo dice MapShape. I
## valori li scrive il forno delle mappe (tools/map_bake.py) in
## data/maps/<mappa>_look.tres.

const ROCK_STRIDE: int = 5
const PROP_STRIDE: int = 5

## La luce cotta di rilievo e rocce, più fitta delle altezze (gli estremi
## coincidono): rosso = sole (sopra metà) o ombra portata (sotto); verde = angoli
## chiusi (sotto metà) o spigoli sporgenti (sopra); blu = fin dove l'ombra arriva
## in alto sopra il terreno, per le rocce. Il sole è quello delle ombre degli sprite
## (shadow_reach in data/config/sprite_shade.tres).
@export var light_image: Texture2D
## I materiali, un punto per ogni altezza: rosso = roccia (sopra metà) o
## sabbia (sotto); verde = bagnato (sopra metà); blu = variazione larga, che
## fa ondeggiare gli strati sulle pareti.
@export var mask_image: Texture2D
## Le atmosfere fra cui scegliere, e quella con cui si parte.
@export var moods: Array[MapMood] = []
@export var default_mood: int = 0
## Come si disegna il terreno: il materiale (shaders/map_terrain.gdshader) coi
## numeri dell'aspetto di questa mappa.
@export var terrain_material: ShaderMaterial
## Il terreno si disegna a pezzi: lato di un pezzo, in celle delle altezze.
@export var terrain_chunk_cells: int = 0
## Entro questa distanza dal campo (unità) un pezzo ha tutte le altezze; entro
## la seconda una su due; più lontano una su quattro.
@export var terrain_full_detail_margin: float = 0.0
@export var terrain_half_detail_margin: float = 0.0
## Come si disegna l'acqua: il materiale (shaders/map_water.gdshader) coi suoi numeri.
@export var water_material: ShaderMaterial
## Quanto è scavato il letto del torrente, e quanto l'acqua sta sotto le rive: di
## solito (x) e ai guadi (y).
@export var water_bed: Vector2 = Vector2.ZERO
@export var water_drop: Vector2 = Vector2.ZERO
## Mezza larghezza del nastro dell'acqua: i suoi orli finiscono dentro le rive.
@export var water_half_width: float = 0.0
## Ogni quanto il nastro ha una fila di punti, e di quanto prosegue a monte
## dentro la roccia, perché non si veda dove comincia.
@export var water_step: float = 0.0
@export var water_source: float = 0.0
## Da che pendenza del fondo l'acqua comincia a cadere (x) e da quale cade del tutto
## (y), in unità per unità; e quanto è lunga la schiuma al piede.
@export var water_fall_slope: Vector2 = Vector2.ZERO
@export var water_froth: float = 0.0
## La cascata non segue gli spigoli del fondo: li smussa su questo spazio.
@export var water_fall_smooth: float = 0.0
## Le rocce: le forme, e dove sta ognuna. Una roccia sono ROCK_STRIDE numeri di
## fila: x, z, girata in radianti, scala, quale forma. Nella forma la quota 0 è
## il livello del terreno: quello che sta sotto è interrato.
@export var rock_meshes: Array[Mesh] = []
@export var rocks: PackedFloat32Array = PackedFloat32Array()
## Gli oggetti disegnati (ciuffi secchi, rami, ossa): il foglio coi disegni, a
## caselle uguali (colonne, righe), ognuno appoggiato in basso al centro della sua
## casella. Per ogni casella prop_cell_fill dice quanta parte dell'altezza occupa il
## disegno (0-1), e prop_cell_sway quanto si muove al vento (1 = tutto, 0 = fermo).
@export var prop_sheet: Texture2D
@export var prop_cells: Vector2i = Vector2i.ZERO
@export var prop_cell_fill: PackedFloat32Array = PackedFloat32Array()
@export var prop_cell_sway: PackedFloat32Array = PackedFloat32Array()
## Come si disegnano: il materiale (shaders/map_prop.gdshader) e quello della loro
## ombra a terra (shaders/map_prop_shadow.gdshader), coi numeri di questa mappa.
@export var prop_material: ShaderMaterial
@export var prop_shadow_material: ShaderMaterial
## Dove sta ognuno: PROP_STRIDE numeri di fila: x, z, quale casella, altezza del
## disegno in unità, specchiato (0 o 1).
@export var props: PackedFloat32Array = PackedFloat32Array()
## Le sagome di chi è coperto da terreno, rocce o oggetti della mappa: il colore per
## domatore e mostri, quello per l'orda, e quanto coprono ciò che hanno davanti (0-1).
@export var silhouette_ally: Color = Color.WHITE
@export var silhouette_enemy: Color = Color.WHITE
@export var silhouette_alpha: float = 0.0
## Ciò che copre deve stare almeno tanto più vicino alla camera della figura (unità),
## se no non c'è sagoma: un piede nel pendio o un ciuffo proprio davanti coprono e basta.
@export var silhouette_margin: float = 0.0


func rock_count() -> int:
	return rocks.size() / ROCK_STRIDE


## Quale forma (indice in rock_meshes) ha la roccia numero `index`.
func rock_shape(index: int) -> int:
	return int(rocks[index * ROCK_STRIDE + 4])


## Dove sta la roccia numero `index`: appoggiata al terreno di `shape` sotto il suo
## centro.
func rock_transform(index: int, shape: MapShape) -> Transform3D:
	var at: int = index * ROCK_STRIDE
	var spot := Vector2(rocks[at], rocks[at + 1])
	return Transform3D(Basis(Vector3.UP, rocks[at + 2]).scaled(Vector3.ONE * rocks[at + 3]),
			Vector3(spot.x, shape.height_at(spot), spot.y))


func prop_count() -> int:
	return props.size() / PROP_STRIDE


## Dove stanno i piedi dell'oggetto numero `index` (x, z).
func prop_spot(index: int) -> Vector2:
	return Vector2(props[index * PROP_STRIDE], props[index * PROP_STRIDE + 1])


## Quale casella del foglio ha l'oggetto numero `index`.
func prop_cell(index: int) -> int:
	return int(props[index * PROP_STRIDE + 2])


## Quanto è alto il disegno dell'oggetto numero `index`, in unità.
func prop_height(index: int) -> float:
	return props[index * PROP_STRIDE + 3]


func prop_mirrored(index: int) -> bool:
	return props[index * PROP_STRIDE + 4] > 0.5


## Il riquadro su cui si disegna l'oggetto numero `index` (largo, alto, in unità):
## tutta la sua casella, più grande del disegno che ci sta dentro.
func prop_quad(index: int) -> Vector2:
	var cell: int = prop_cell(index)
	if (prop_sheet == null or prop_cells.x <= 0 or prop_cells.y <= 0 or cell < 0
			or cell >= prop_cell_fill.size() or prop_cell_fill[cell] <= 0.0):
		return Vector2.ZERO
	var tall: float = prop_height(index) / prop_cell_fill[cell]
	var side: Vector2 = Vector2(prop_sheet.get_size()) / Vector2(prop_cells)
	return Vector2(tall * side.x / side.y, tall)

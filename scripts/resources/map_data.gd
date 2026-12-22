class_name MapData
extends Resource
## La mappa come dati. I valori veri sono in data/maps/, scritti dal forno delle
## mappe (tools/map_bake.py): non si ritoccano a mano.
## Assi: x verso est, z verso sud (verso la camera); il centro del campo è
## vicino all'origine. Nei Vector2 la y è la z del mondo.

@export var label: String = ""
## Tutto il terreno, in unità del mondo.
@export var rect: Rect2 = Rect2()
## Lato di una cella delle altezze.
@export var cell: float = 0.0
## Il riquadro del campo calpestabile.
@export var field: Rect2 = Rect2()
## Dove parte il domatore.
@export var start: Vector2 = Vector2.ZERO
## Le altezze: rosso = byte alto, verde = byte basso, fra height_min e
## height_max. Riga = z, colonna = x.
@export var height_image: Texture2D
@export var height_min: float = 0.0
@export var height_max: float = 0.0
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
## Lo sfondo non deve rubare la scena: i limiti di luminosità e di
## saturazione medie del terreno a schermo, senza figure.
@export var max_ground_luma: float = 0.0
@export var max_ground_saturation: float = 0.0
## Quanto le creature possono risaltare di meno che sul pavimento della partita di oggi
## (scenes/arena.tscn): differenza di luminosità col terreno, da 0 a 1.
@export var contrast_slack: float = 0.0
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
@export var obstacles: Array[MapObstacle] = []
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
## Sono sfondo, più scuri e meno colorati delle creature: per ogni disegno e ogni
## atmosfera, luminosità e saturazione medie (pixel pieni, tinti come al sole) restano
## sotto questi limiti. Un pixel più scuro di prop_ink_luma è contorno e non si conta.
@export var max_prop_luma: float = 0.0
@export var max_prop_saturation: float = 0.0
@export var prop_ink_luma: float = 0.0
## Dove sta ognuno: PROP_STRIDE numeri di fila: x, z, quale casella, altezza del
## disegno in unità, specchiato (0 o 1).
@export var props: PackedFloat32Array = PackedFloat32Array()
## I centri dei guadi.
@export var fords: PackedVector2Array = PackedVector2Array()
## Diametro del cerchio di un guado: si è "in acqua" entro il raggio
## dell'ostacolo d'acqua e più lontani di ford_width / 2 da ogni guado. Sulle
## rive il varco dove si passa è più stretto di così.
@export var ford_width: float = 0.0
## In quanto spazio, oltre il cerchio del guado, il letto torna profondo.
@export var ford_ramp: float = 0.0
## Le misure della ricetta con cui la mappa è stata sfornata.
@export var max_walk_slope_degrees: float = 0.0
@export var max_screen_drop: float = 0.0
@export var max_field_obstacle_height: float = 0.0
@export var max_decor_height: float = 0.0
## Quanto la camera sta sopra il terreno e le rocce che ha sotto, almeno (unità).
@export var view_clearance: float = 0.0
## Il bordo di roccia: fra dove ci si ferma e la roccia al massimo questo spazio,
## guardando ogni border_check_step unità di bordo.
@export var max_border_gap: float = 0.0
@export var border_check_step: float = 0.0
## Dove il bordo non è roccia, apposta: l'orlo in cui il terreno cade (a
## border_fall_probe unità oltre il bordo è più basso di almeno border_fall), e le
## due bocche del torrente, dove entra e dove esce (l'acqua, e border_water_margin unità da ogni parte).
@export var border_fall_probe: float = 0.0
@export var border_fall: float = 0.0
@export var border_water_margin: float = 0.0
## Quanto può essere larga, al massimo, una bocca del torrente.
@export var max_mouth_width: float = 0.0
## Punti di controllo scritti dal forno, con la loro altezza vera.
@export var probe_points: PackedVector2Array = PackedVector2Array()
@export var probe_heights: PackedFloat32Array = PackedFloat32Array()

const ROCK_STRIDE: int = 5
const PROP_STRIDE: int = 5

var _heights: PackedFloat32Array = PackedFloat32Array()


## Le altezze di tutta la griglia, riga dopo riga. Si decodificano alla prima
## richiesta e poi si tengono.
func heights() -> PackedFloat32Array:
	if _heights.is_empty():
		_heights = _decode_heights()
	return _heights


## Quante altezze per riga (x) e quante righe (z), estremi compresi.
func grid_size() -> Vector2i:
	return Vector2i(roundi(rect.size.x / cell) + 1, roundi(rect.size.y / cell) + 1)


## L'altezza del terreno in un punto (x, z), mediata fra le quattro vicine.
## Fuori mappa vale il bordo più vicino.
func height_at(p: Vector2) -> float:
	var table: PackedFloat32Array = heights()
	var size: Vector2i = grid_size()
	# Un punto senza numero (NAN) non ha un bordo vicino: vale l'angolo nord-ovest.
	var x: float = rect.position.x if is_nan(p.x) else p.x
	var z: float = rect.position.y if is_nan(p.y) else p.y
	var column: float = clampf((x - rect.position.x) / cell, 0.0, size.x - 1)
	var row: float = clampf((z - rect.position.y) / cell, 0.0, size.y - 1)
	var left: int = mini(int(column), size.x - 2)
	var top: int = mini(int(row), size.y - 2)
	var at: int = top * size.x + left
	var along: float = column - left
	return lerpf(lerpf(table[at], table[at + 1], along),
			lerpf(table[at + size.x], table[at + size.x + 1], along), row - top)


func rock_count() -> int:
	return rocks.size() / ROCK_STRIDE


## Quale forma (indice in rock_meshes) ha la roccia numero `index`.
func rock_shape(index: int) -> int:
	return int(rocks[index * ROCK_STRIDE + 4])


## Dove sta la roccia numero `index`: appoggiata al terreno sotto il suo centro.
func rock_transform(index: int) -> Transform3D:
	var at: int = index * ROCK_STRIDE
	var spot := Vector2(rocks[at], rocks[at + 1])
	return Transform3D(Basis(Vector3.UP, rocks[at + 2]).scaled(Vector3.ONE * rocks[at + 3]),
			Vector3(spot.x, height_at(spot), spot.y))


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


func _decode_heights() -> PackedFloat32Array:
	var size: Vector2i = grid_size()
	var table := PackedFloat32Array()
	table.resize(size.x * size.y)
	var image: Image = height_image.get_image() if height_image != null else null
	if image == null or image.get_size() != size:
		push_error("MapData '%s': immagine delle altezze assente o di misura sbagliata." % label)
		return table  # tutto piatto, ma il gioco non si rompe
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = image.get_data()
	var step: float = (height_max - height_min) / 65535.0
	for i: int in table.size():
		table[i] = height_min + (bytes[i * 3] * 256 + bytes[i * 3 + 1]) * step
	return table

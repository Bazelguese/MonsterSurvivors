class_name MapShape
extends Resource
## La forma della mappa: dove si sta, a che quota, e dove non si passa. Serve a chi
## cammina, non a chi disegna (MapLook). I valori li scrive il forno delle mappe
## (tools/map_bake.py) in data/maps/<mappa>_shape.tres.
## Le domande su dove si può stare sono di due tipi: quelle esatte, sulla linea su cui ci
## si ferma (nearest_inside, walked, clipped), per pochi; e quelle sulla griglia
## (is_outside, slid), svelte, per i tanti. Senza linea ogni risposta è "sì, dove vuoi".
## Assi: x verso est, z verso sud (verso la camera); il centro del campo è
## vicino all'origine. Nei Vector2 la y è la z del mondo.

## In walk_image: oltre la linea su cui ci si ferma.
const OUTSIDE: int = 1
## Quanto un punto può scostarsi dalla linea ed esserci ancora sopra (unità).
const ON_LINE: float = 0.001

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
## Il tetto: il più alto fra il terreno e la cima delle rocce (tutte, anche quelle
## dentro il campo). Scritto come height_image, fra roof_min e roof_max. Non sta mai
## sotto la pietra vera; attorno a ogni roccia è largo fino a una cella di più.
@export var roof_image: Texture2D
@export var roof_min: float = 0.0
@export var roof_max: float = 0.0
## Dove si può stare, un byte per ognuna delle altezze: 0 = sì, 1 = oltre la linea su cui
## ci si ferma. 2 (roccia) e 3 (acqua) sono riservati: il forno per ora non li scrive.
@export var walk_image: Texture2D
@export var obstacles: Array[MapObstacle] = []
## I centri dei guadi.
@export var fords: PackedVector2Array = PackedVector2Array()
## Diametro del cerchio di un guado: si è "in acqua" entro il raggio
## dell'ostacolo d'acqua e più lontani di ford_width / 2 da ogni guado. Sulle
## rive il varco dove si passa è più stretto di così.
@export var ford_width: float = 0.0
## In quanto spazio, oltre il cerchio del guado, il letto torna profondo.
@export var ford_ramp: float = 0.0
## Punti di controllo scritti dal forno, con la loro altezza vera.
@export var probe_points: PackedVector2Array = PackedVector2Array()
@export var probe_heights: PackedFloat32Array = PackedFloat32Array()
## Lo stesso per il tetto: la prima metà dei punti sta sulle rocce.
@export var roof_probe_points: PackedVector2Array = PackedVector2Array()
@export var roof_probe_heights: PackedFloat32Array = PackedFloat32Array()

var _heights: PackedFloat32Array = PackedFloat32Array()
var _roofs: PackedFloat32Array = PackedFloat32Array()
# La linea su cui ci si ferma, il suo riquadro e la griglia di dove si può stare. Possono
# essere vuote davvero: a parte, se sono già state lette.
var _line: PackedVector2Array = PackedVector2Array()
var _bounds: Rect2 = Rect2()
var _line_read: bool = false
var _walk: PackedByteArray = PackedByteArray()
var _walk_read: bool = false


## Le altezze di tutta la griglia, riga dopo riga. Si decodificano alla prima
## richiesta e poi si tengono.
func heights() -> PackedFloat32Array:
	if _heights.is_empty():
		_heights = _decode_table(height_image, height_min, height_max, "delle altezze")
	return _heights


## Il tetto su tutta la griglia, nello stesso ordine.
func roofs() -> PackedFloat32Array:
	if _roofs.is_empty():
		_roofs = _decode_table(roof_image, roof_min, roof_max, "del tetto")
	return _roofs


## Quante altezze per riga (x) e quante righe (z), estremi compresi.
func grid_size() -> Vector2i:
	return Vector2i(roundi(rect.size.x / cell) + 1, roundi(rect.size.y / cell) + 1)


## L'altezza del terreno in un punto (x, z), mediata fra le quattro vicine.
## Fuori mappa vale il bordo più vicino.
func height_at(p: Vector2) -> float:
	return _read_table(heights(), p)


## La quota del tetto (terreno o roccia) in un punto (x, z). Fuori mappa vale il bordo
## più vicino.
func roof_at(p: Vector2) -> float:
	return _read_table(roofs(), p)


## La linea su cui si ferma chi cammina: dentro il bordo, a un raggio da lui. È chiusa (il
## primo punto è ripetuto in fondo); vuota se non c'è bordo, o se rientrando si spezza in
## più pezzi.
func stop_line() -> PackedVector2Array:
	_read_line()
	return _line


## Il riquadro che contiene la linea su cui ci si ferma; senza linea, quello del campo.
func bounds() -> Rect2:
	_read_line()
	return field if _line.is_empty() else _bounds


## Vero se un punto (x, z) sta oltre la linea su cui ci si ferma, o fuori dalla mappa.
## Risponde la griglia (la cella più vicina): a ridosso della linea può sbagliare di
## mezza diagonale di una cella. Senza linea o senza griglia è sempre falso.
func is_outside(p: Vector2) -> bool:
	if not _walk_read:
		_read_walk()
	if _walk.is_empty():
		return false
	# Scritto così anche un punto senza numero (NAN) è fuori.
	if not (p.x >= rect.position.x and p.x <= rect.end.x
			and p.y >= rect.position.y and p.y <= rect.end.y):
		return true
	var column: int = roundi((p.x - rect.position.x) / cell)
	var row: int = roundi((p.y - rect.position.y) / cell)
	return _walk[row * grid_size().x + column] == OUTSIDE


## Il punto stesso se è dentro la linea su cui ci si ferma, se no il punto più vicino della
## linea.
func nearest_inside(p: Vector2) -> Vector2:
	var line: PackedVector2Array = stop_line()
	if line.is_empty() or _is_within(p, line):
		return p
	return nearest_on(p, line)


## Dove arriva chi cammina da `from` verso `to`: si ferma sulla linea, e spinto di sbieco
## ci scivola lungo. Un passo lungo si fa a pezzi di una cella, e a ogni pezzo chi esce
## torna sul punto più vicino della linea. Anche un passo lungo zero riporta dentro.
func walked(from: Vector2, to: Vector2) -> Vector2:
	if stop_line().is_empty():
		return to
	var step: Vector2 = to - from
	if step.is_zero_approx() or not step.is_finite():
		return nearest_inside(from)
	var pieces: int = ceili(step.length() / cell)
	var at: Vector2 = from
	for i: int in pieces:
		at = nearest_inside(at + step / pieces)
	return at


## Il passo dei tanti, sulla griglia: se `to` è oltre la linea si prova a muoversi solo
## lungo x, poi solo lungo z, e se no si resta dove si è.
## Metà dei punti della linea sta in celle segnate oltre: chi parte da lì resterebbe
## piantato, e fa il passo esatto (walked).
func slid(from: Vector2, to: Vector2) -> Vector2:
	if is_outside(from):
		return walked(from, to)
	if not is_outside(to):
		return to
	var along_x := Vector2(to.x, from.y)
	if not is_outside(along_x):
		return along_x
	var along_z := Vector2(from.x, to.y)
	return from if is_outside(along_z) else along_z


## `to` se andandoci dritti da `from` non si esce dalla linea, se no il primo punto in cui
## la si attraversa. Chi sta proprio sulla linea può andare verso dentro. Un `from` oltre
## la linea vale il suo punto più vicino.
func clipped(from: Vector2, to: Vector2) -> Vector2:
	var line: PackedVector2Array = stop_line()
	if line.is_empty():
		return to
	var start: Vector2 = nearest_inside(from)
	# Quanto è lontano da `start` ogni punto in cui il tratto tocca la linea, e la fine.
	var length: float = start.distance_to(to)
	var marks := PackedFloat32Array([length])
	for i: int in line.size() - 1:
		var hit: Variant = Geometry2D.segment_intersects_segment(start, to, line[i], line[i + 1])
		if hit != null:
			marks.append(start.distance_to(hit))
	marks.sort()
	# Fra un tocco e l'altro si è tutti dentro o tutti fuori: basta guardare a metà.
	var reached: float = 0.0
	for mark: float in marks:
		if mark - reached > ON_LINE:
			var middle: Vector2 = start.move_toward(to, (reached + mark) * 0.5)
			if nearest_inside(middle).distance_to(middle) > ON_LINE:
				return start.move_toward(to, reached)
		reached = mark
	return to


## Il punto di una spezzata più vicino a `p`.
static func nearest_on(p: Vector2, line: PackedVector2Array) -> Vector2:
	var nearest := Vector2.INF
	for i: int in line.size() - 1:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		if p.distance_squared_to(near) < p.distance_squared_to(nearest):
			nearest = near
	return nearest


# Vero se un punto sta dentro una linea chiusa: verso est la attraversa un numero dispari
# di volte. Non si usa Geometry2D.is_point_in_polygon: qualche volta su un milione sbaglia,
# e chi sta in mezzo al campo finirebbe sul bordo.
static func _is_within(p: Vector2, line: PackedVector2Array) -> bool:
	var within: bool = false
	var from: Vector2 = line[0]
	for to: Vector2 in line:
		if (from.y > p.y) != (to.y > p.y) and p.x < from.x + (p.y - from.y) * (to.x - from.x) / (to.y - from.y):
			within = not within
		from = to
	return within


func _read_line() -> void:
	if _line_read:
		return
	_line_read = true
	for obstacle: MapObstacle in obstacles:
		if obstacle.kind != MapObstacle.Kind.BORDER:
			continue
		var lines: Array[PackedVector2Array] = Geometry2D.offset_polygon(obstacle.points,
				-obstacle.radius, Geometry2D.JOIN_ROUND)
		if lines.size() == 1:
			_line = lines[0]
			_line.append(_line[0])
			_bounds = Rect2(_line[0], Vector2.ZERO)
			for point: Vector2 in _line:
				_bounds = _bounds.expand(point)
			return


# La griglia arriva intera, coi byte dell'immagine: niente cicli sulle celle. Senza una
# linea su cui fermarsi non si legge: nessuno è fuori.
func _read_walk() -> void:
	_walk_read = true
	if walk_image == null or stop_line().is_empty():
		return
	var image: Image = walk_image.get_image()
	if image == null or image.get_size() != grid_size():
		push_error("MapShape '%s': immagine di dove si può stare assente o di misura sbagliata." % resource_path)
		return
	if image.get_format() != Image.FORMAT_R8:
		image.convert(Image.FORMAT_R8)
	_walk = image.get_data()


func _read_table(table: PackedFloat32Array, p: Vector2) -> float:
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


func _decode_table(texture: Texture2D, low: float, high: float, what: String) -> PackedFloat32Array:
	var size: Vector2i = grid_size()
	var table := PackedFloat32Array()
	table.resize(size.x * size.y)
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.get_size() != size:
		push_error("MapShape '%s': immagine %s assente o di misura sbagliata." % [resource_path, what])
		return table  # tutto piatto, ma il gioco non si rompe
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = image.get_data()
	var step: float = (high - low) / 65535.0
	for i: int in table.size():
		table[i] = low + (bytes[i * 3] * 256 + bytes[i * 3 + 1]) * step
	return table

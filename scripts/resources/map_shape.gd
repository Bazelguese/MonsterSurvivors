class_name MapShape
extends Resource
## La forma della mappa: dove si sta, a che quota, e dove non si passa. Serve a chi
## cammina, non a chi disegna (MapLook). I valori li scrive il forno delle mappe
## (tools/map_bake.py) in data/maps/<mappa>_shape.tres.
## Assi: x verso est, z verso sud (verso la camera); il centro del campo è
## vicino all'origine. Nei Vector2 la y è la z del mondo.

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

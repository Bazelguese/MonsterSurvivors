class_name ZonesMapBookData
extends Resource
## Il libro della mappa: modello, pagina dipinta e misure. Lo scrive tools/book_model.py, non si
## ritocca a mano. Uno per terra (ZonesConfig.map_book). Le quote sono in unità del libro, i sentieri in quelle della terra.

@export var model: PackedScene
@export var page: Texture2D
@export var oak: Texture2D
## Quante unità della terra fanno una del libro, e quanto è grande il libro aperto.
@export var unit: float = 100.0
## Il punto della terra che sta in mezzo al libro, e fin dove arrivano i segni (x, z).
@export var origin: Vector2 = Vector2.ZERO
@export var area: Rect2 = Rect2(-236.0, -236.0, 472.0, 472.0)
## Fin dove può arrivare il temporale, che viene anche da fuori.
@export var sky: Rect2 = Rect2(-240.0, -240.0, 480.0, 480.0)
## Dove si può andare, se il bordo non è quel rettangolo.
@export var shape: MapShape
@export var size: Vector2 = Vector2.ONE
## Attorno a che quota girano le due metà quando si chiude.
@export var fold: float = 0.3
## I luoghi, nell'ordine di StrongholdData.Landmark, e in fondo la tana: come si chiamano i loro pezzi,
## il raggio del cartoncino, quanto è alta la costruzione.
@export var names: PackedStringArray = PackedStringArray()
@export var radii: PackedFloat32Array = PackedFloat32Array()
@export var talls: PackedFloat32Array = PackedFloat32Array()
## A che quota sta il cartoncino: dei luoghi, e della tana in ognuno dei suoi posti possibili.
@export var tops: PackedFloat32Array = PackedFloat32Array()
@export var lair_tops: PackedFloat32Array = PackedFloat32Array()
## Quanto pesa camminare fuori dai sentieri: nel bosco di più che nell'erba.
@export var off_road: float = 1.5
## I sentieri, nell'ordine di ZonesConfig.paths; a che tana porta ognuno (-1 = a nessuna).
@export var roads: Array[PackedVector2Array] = []
@export var spurs: PackedInt32Array = PackedInt32Array()
## Dove si possono spargere cose: fuori da luoghi e sentieri, alla rinfusa.
@export var spots: PackedVector2Array = PackedVector2Array()
## Le quote della pagina, riga per riga.
@export var columns: int = 0
@export var heights: PackedFloat32Array = PackedFloat32Array()


func lair_radius() -> float:
	return radii[-1]


## Il numero della tana fra i pezzi: l'ultimo.
func lair() -> int:
	return names.size() - 1


## Quel punto della terra è sulla pagina, e ci si può andare?
func holds(at: Vector2) -> bool:
	return area.grow(0.01).has_point(at) and (shape == null or not shape.is_outside(at))


## Quel punto della terra, riportato dentro la pagina.
func kept(at: Vector2) -> Vector2:
	return at.clamp(area.position, area.end)


func kept_in_sky(at: Vector2) -> Vector2:
	return at.clamp(sky.position, sky.end)


## Il punto della terra sotto un posto della pagina.
func land_at(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.z) * unit + origin


## Il posto sulla pagina di un punto della terra.
func ground(at: Vector2, lift: float = 0.0) -> Vector3:
	var spot: Vector2 = (at - origin) / unit
	return Vector3(spot.x, height_at(spot) + lift, spot.y)


## La quota della pagina, in unità del libro.
func height_at(spot: Vector2) -> float:
	var rows: int = heights.size() / columns
	var cell: Vector2 = ((spot / size + Vector2.ONE * 0.5) * Vector2(columns - 1, rows - 1)).clamp(Vector2.ZERO, Vector2(columns - 1.001, rows - 1.001))
	var from: int = int(cell.y) * columns + int(cell.x)
	var part: Vector2 = cell - cell.floor()
	return lerpf(lerpf(heights[from], heights[from + 1], part.x), lerpf(heights[from + columns], heights[from + columns + 1], part.x), part.y)

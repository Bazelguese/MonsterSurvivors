class_name ZonesMapBookData
extends Resource
## Il libro della mappa: modello, pagina dipinta e misure. Lo scrive tools/book_model.py, non si
## ritocca a mano. Le quote sono in unità del libro, i sentieri in unità della brughiera.

@export var model: PackedScene
@export var page: Texture2D
@export var oak: Texture2D
## Quante unità della brughiera fanno una del libro, e quanto è grande il libro aperto.
@export var unit: float = 100.0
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


## Il posto sulla pagina di un punto della brughiera.
func ground(at: Vector2, lift: float = 0.0) -> Vector3:
	var spot: Vector2 = at / unit
	return Vector3(spot.x, height_at(spot) + lift, spot.y)


## La quota della pagina, in unità del libro.
func height_at(spot: Vector2) -> float:
	var rows: int = heights.size() / columns
	var cell: Vector2 = ((spot / size + Vector2.ONE * 0.5) * Vector2(columns - 1, rows - 1)).clamp(Vector2.ZERO, Vector2(columns - 1.001, rows - 1.001))
	var from: int = int(cell.y) * columns + int(cell.x)
	var part: Vector2 = cell - cell.floor()
	return lerpf(lerpf(heights[from], heights[from + 1], part.x), lerpf(heights[from + columns], heights[from + columns + 1], part.x), part.y)

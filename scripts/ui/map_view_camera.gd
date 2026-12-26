class_name MapViewCamera
extends RefCounted
## Di quanto alzare la camera della vetrina (map_view_test.gd) perché non finisca
## sotto il terreno o dentro la roccia, e perché fra lei e il punto che guarda non ci
## sia una collina. Solo per la vetrina: quella della partita (CameraRig) fa
## una cosa simile con un conto suo, dalla tabella del forno (MapShape.eye_floor_at).
## Lavora su un "tetto": la quota più alta di terreno e rocce attorno a ogni punto
## di una griglia. Attorno a ogni cosa alta il tetto scende piano, così camminando
## l'occhio comincia a salire prima di arrivarci e non fa salti.

## Ogni quanto ha un punto il tetto (unità), e fin dove arriva oltre il campo: di più
## di quanto la camera stia lontana dal punto che guarda.
const STEP: float = 1.0
const REACH: float = 24.0
## Quanto scende il tetto allontanandosi da una cosa alta (unità per unità).
const FALL: float = 2.0
## La retta fra l'occhio e il punto guardato: in quanti punti si guarda, fin dove conta
## il tetto (una roccia più vicina di così al punto guardato resta: scavalcarla vorrebbe
## guardare quasi dall'alto) e fin dove conta il terreno nudo (oltre, è quello su cui
## sta il punto guardato).
const LINE_SAMPLES: int = 32
const ROCKS_END: float = 0.6
const LINE_END: float = 0.8
## E la retta passa sopra di almeno tanto (unità).
const LINE_ROOM: float = 0.15

var _map: MapData
var _origin: Vector2 = Vector2.ZERO
var _size: Vector2i = Vector2i.ZERO
# La cosa più alta entro STEP da ogni punto; e lo stesso, coi fianchi che scendono piano.
var _top: PackedFloat32Array = PackedFloat32Array()
var _roof: PackedFloat32Array = PackedFloat32Array()


func _init(map: MapData) -> void:
	_map = map
	_origin = (map.shape.field.position - Vector2.ONE * REACH).floor()
	_size = Vector2i(((map.shape.field.end + Vector2.ONE * REACH - _origin) / STEP).ceil()) + Vector2i.ONE
	_top.resize(_size.x * _size.y)
	_add_ground()
	_add_rocks()
	_roof = _top.duplicate()
	_spread(range(0, _size.y), range(0, _size.x), -1)
	_spread(range(_size.y - 1, -1, -1), range(_size.x - 1, -1, -1), 1)


## Di quanto alzare l'occhio (unità) sopra la sua altezza di sempre: x = quanto serve
## per stare map.limits.view_clearance sopra terreno e rocce, y = quanto serve anche perché
## il terreno e le rocce non coprano il punto guardato.
func lift_for(at: Vector2, tilt: float, distance: float, turn: float) -> Vector2:
	var target := Vector3(at.x, _map.shape.height_at(at), at.y)
	var eye: Vector3 = target + CameraConfig.eye_offset_for(tilt, distance).rotated(
			Vector3.UP, deg_to_rad(turn))
	var under := Vector2(eye.x, eye.z)
	var least: float = maxf(_read(_roof, under) + _map.limits.view_clearance - eye.y, 0.0)
	var clear: float = least
	for i: int in range(1, LINE_SAMPLES + 1):
		# Alzando l'occhio la retta sale, a questa quota della strada, di (1 - along).
		var along: float = LINE_END * i / LINE_SAMPLES
		var line: float = lerpf(eye.y, target.y, along)
		var below: Vector2 = under.lerp(at, along)
		var ground: float = _read(_top, below) if along <= ROCKS_END else _map.shape.height_at(below)
		clear = maxf(clear, (ground + LINE_ROOM - line) / (1.0 - along))
	return Vector2(least, clear)


func _add_ground() -> void:
	var shape: MapShape = _map.shape
	var heights: PackedFloat32Array = shape.heights()
	var grid: Vector2i = shape.grid_size()
	var reach: int = roundi(STEP / shape.cell)
	for row: int in _size.y:
		var middle_z: int = roundi((_origin.y + row * STEP - shape.rect.position.y) / shape.cell)
		for column: int in _size.x:
			var middle_x: int = roundi((_origin.x + column * STEP - shape.rect.position.x) / shape.cell)
			var top: float = -INF
			for z: int in range(maxi(middle_z - reach, 0), mini(middle_z + reach, grid.y - 1) + 1):
				for x: int in range(maxi(middle_x - reach, 0), mini(middle_x + reach, grid.x - 1) + 1):
					top = maxf(top, heights[z * grid.x + x])
			_top[row * _size.x + column] = top


# Ogni triangolo di ogni roccia alza i punti del tetto che ha entro STEP.
func _add_rocks() -> void:
	var look: MapLook = _map.look
	var last: Vector2i = _size - Vector2i.ONE
	var margin: Vector2 = Vector2.ONE * STEP
	for i: int in look.rock_count():
		var faces: PackedVector3Array = (look.rock_transform(i, _map.shape)
				* look.rock_meshes[look.rock_shape(i)].get_faces())
		for at: int in range(0, faces.size(), 3):
			var a: Vector3 = faces[at]
			var b: Vector3 = faces[at + 1]
			var c: Vector3 = faces[at + 2]
			var low: Vector3 = a.min(b).min(c)
			var high: Vector3 = a.max(b).max(c)
			var from: Vector2i = Vector2i(((Vector2(low.x, low.z) - margin - _origin) / STEP).ceil()).clamp(
					Vector2i.ZERO, last)
			var to: Vector2i = Vector2i(((Vector2(high.x, high.z) + margin - _origin) / STEP).floor()).clamp(
					Vector2i.ZERO, last)
			for row: int in range(from.y, to.y + 1):
				for column: int in range(from.x, to.x + 1):
					var node: int = row * _size.x + column
					_top[node] = maxf(_top[node], high.y)


# Una passata sulla griglia: ogni punto sta almeno alla quota dei vicini già visti,
# meno la discesa. Due passate, da angoli opposti, bastano per tutte le direzioni.
func _spread(rows: Array, columns: Array, back: int) -> void:
	var straight: float = FALL * STEP
	var diagonal: float = straight * sqrt(2.0)
	for row: int in rows:
		for column: int in columns:
			var node: int = row * _size.x + column
			var top: float = _roof[node]
			var has_side: bool = column + back >= 0 and column + back < _size.x
			if has_side:
				top = maxf(top, _roof[node + back] - straight)
			if row + back >= 0 and row + back < _size.y:
				var beside: int = node + back * _size.x
				top = maxf(top, _roof[beside] - straight)
				if has_side:
					top = maxf(top, _roof[beside + back] - diagonal)
				if column - back >= 0 and column - back < _size.x:
					top = maxf(top, _roof[beside - back] - diagonal)
			_roof[node] = top


# La quota in un punto (x, z), mediata fra i quattro punti vicini: tutti e quattro
# hanno già visto quello che c'è lì, quindi non è mai più bassa del vero.
func _read(table: PackedFloat32Array, spot: Vector2) -> float:
	var at: Vector2 = ((spot - _origin) / STEP).clamp(Vector2.ZERO, Vector2(_size - Vector2i.ONE))
	var left: int = mini(int(at.x), _size.x - 2)
	var above: int = mini(int(at.y), _size.y - 2)
	var node: int = above * _size.x + left
	var along: float = at.x - left
	return lerpf(lerpf(table[node], table[node + 1], along),
			lerpf(table[node + _size.x], table[node + _size.x + 1], along), at.y - above)

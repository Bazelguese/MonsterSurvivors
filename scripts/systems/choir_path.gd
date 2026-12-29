class_name ChoirPath
extends RefCounted
## Un pezzo di ChoirModel: la strada del corpo. Il collo va dove gli si dice e tutto il resto gli va dietro
## lungo la stessa strada, come un serpente: la stoffa è sempre lunga uguale, e chi si allunga srotola le spire.

## In quanti punti si segue il corpo, dalla coda (0) alla cima.
const POINTS: int = 28
## In quanti pezzi si segue ogni tratto delle spire.
const PARTS: int = 4

var _config: ChoirModelConfig
## Quanto dista dalla cima, lungo la strada, ogni punto del corpo a riposo.
var _back: PackedFloat32Array = PackedFloat32Array()
var _whole: float = 0.0


func _init(config: ChoirModelConfig) -> void:
	_config = config
	var rest: PackedVector3Array = spread(config.spine)
	_back.resize(POINTS)
	for i: int in range(POINTS - 2, -1, -1):
		_back[i] = _back[i + 1] + _long(rest[i], rest[i + 1], config.spine, float(i) / (POINTS - 1), float(i + 1) / (POINTS - 1))
	_whole = _back[0]


## Una strada di pochi punti, seguita in POINTS punti.
static func spread(keys: PackedVector3Array) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in POINTS:
		out.append(along(keys, float(i) / (POINTS - 1)))
	return out


static func along(keys: PackedVector3Array, part: float) -> Vector3:
	var x: float = clampf(part, 0.0, 1.0) * (keys.size() - 1)
	var i: int = mini(int(x), keys.size() - 2)
	return keys[i].cubic_interpolate(keys[i + 1], keys[maxi(i - 1, 0)], keys[mini(i + 2, keys.size() - 1)], x - i)


# Quanto è lunga la curva fra due punti vicini.
func _long(a: Vector3, b: Vector3, keys: PackedVector3Array, from: float, to: float) -> float:
	var middle: Vector3 = along(keys, (from + to) * 0.5)
	return a.distance_to(middle) + middle.distance_to(b)


## Il corpo su questa strada: le spire (già mosse) e poi il collo. La coda sta dove arriva.
func laid(coils: PackedVector3Array, neck: PackedVector3Array) -> PackedVector3Array:
	var road: PackedVector3Array = PackedVector3Array()
	# Se il collo si ritira la coda torna indietro: la strada comincia un po' prima di dove sta di solito.
	for more: Vector3 in _config.tail_more:
		road.append(more)
	var root: int = _config.neck_root
	for i: int in root:
		for k: int in PARTS:
			road.append(coils[i].cubic_interpolate(coils[i + 1], coils[maxi(i - 1, 0)], coils[mini(i + 2, coils.size() - 1)], float(k) / PARTS))
	road.append_array(neck)
	var out: PackedVector3Array = PackedVector3Array()
	out.resize(POINTS)
	var at: int = road.size() - 1
	var gone: float = 0.0
	out[POINTS - 1] = road[at]
	for i: int in range(POINTS - 2, -1, -1):
		var step: float = road[at].distance_to(road[at - 1]) if at > 0 else 0.0
		while at > 1 and gone + step < _back[i]:
			gone += step
			at -= 1
			step = road[at].distance_to(road[at - 1])
		out[i] = road[at].lerp(road[at - 1], (_back[i] - gone) / maxf(step, 0.001))
	return out


## Quanta strada serve al massimo per questo collo, in parti di quella che c'è (oltre 1 la coda si staccherebbe
## dalle spire): per le prove.
func used(neck: PackedVector3Array) -> float:
	var long: float = 0.0
	for q: int in range(1, neck.size()):
		long += neck[q].distance_to(neck[q - 1])
	return long / _whole

class_name ScarfFlight
extends RefCounted
## La sciarpa scelta che va dal ramo al collo del domatore: scivola giù dal ramo, gli passa davanti, gli gira
## attorno larga, poi due volte attorno al collo, e quando lui tira si stringe; le due code gli cadono dietro
## la spalla sinistra. È sempre una stoffa sola che scorre lungo una strada: la strada è rifatta a ogni
## fotogramma, perché il collo si muove, e la sciarpa ne occupa un tratto.
## Alla fine sta esattamente dove sta la sciarpa del suo modello. Tempi: LakeConfig.

## I due giri della sciarpa del modello (tools/tamer_model.py, scarf): inclinazione, quota, larghezza,
## profondità, centro, metà altezza e metà spessore, e le ossa che li portano.
const LOW: Dictionary = {"tilt": -5.0, "y": 1.432, "rx": 0.130, "rz": 0.120, "z": -0.004, "size": Vector2(0.044, 0.042), "bones": {"chest": 0.45, "neck": 0.55}}
const HIGH: Dictionary = {"tilt": -7.0, "y": 1.500, "rx": 0.112, "rz": 0.116, "z": 0.008, "size": Vector2(0.050, 0.038), "bones": {"neck": 0.7, "head": 0.3}}
## Da che parte cadono le code, in gradi attorno a lui (0 = davanti, 90 = la sua sinistra).
const TAILS_AT: float = 136.0
## Dove comincia il giro largo e fin dove arrivano i due stretti.
const WIDE_FROM: float = 15.0
const WOUND_TO: float = TAILS_AT + 720.0
const STEP: float = 9.0
const TAIL: Array[StringName] = [&"tail0", &"tail1", &"tail2", &"tail3"]
const SHORT: Array[StringName] = [&"short0", &"short1"]
const TAIL_SIZES: Array[float] = [0.052, 0.078, 0.088, 0.096, 0.100]
const TAIL_THICK: float = 0.016
const TAIL_LONG: float = 0.70
const TAIL_ACROSS: Vector3 = Vector3(0.848, 0.530, 0.0)
## Di quanto è più grossa di quella vera mentre la copre.
const OVER: float = 1.10
## Quanto dura lo strattone.
const TUG: float = 0.26
## Metà altezza e metà spessore dei giri finché sono larghi: una fascia che pende, non un tubo.
const LOOSE: Vector2 = Vector2(0.078, 0.026)

var _config: LakeConfig
var _skeleton: Skeleton3D
var _start: PackedVector3Array
var _start_sides: PackedVector3Array
var _hook: Vector3
var _tip: Vector3
# La strada di adesso: punti, da che parte è larga la stoffa, misure, quanto è sul collo, quanta strada.
var _road: PackedVector3Array = PackedVector3Array()
var _road_sides: PackedVector3Array = PackedVector3Array()
var _road_sizes: PackedVector2Array = PackedVector2Array()
var _road_worn: PackedFloat32Array = PackedFloat32Array()
var _miles: PackedFloat32Array = PackedFloat32Array()
var _tails_mile: float = 0.0
# Dove porta ogni osso del collo un punto della figura ferma, adesso (nel mondo).
var _carriers: Dictionary[String, Transform3D] = {}


func setup(config: LakeConfig, scarf: LakeScarf, skeleton: Skeleton3D) -> void:
	_config = config
	_skeleton = skeleton
	_hook = scarf.hook
	_start = scarf.spots.duplicate()
	_start_sides = scarf.sides.duplicate()
	_tip = _start[-1]


## Mette i punti della sciarpa dove devono stare a questo secondo.
func place(scarf: LakeScarf, seconds: float) -> void:
	var tight: float = _tightness(seconds)
	_lay_road(tight)
	var from: float = _hook.distance_to(_tip)
	var share: float = _pace((seconds - _config.leave_seconds) / (_config.wound_seconds - _config.leave_seconds))
	var lead: float = lerpf(from, _miles[-1], share)
	var full: float = _miles[-1] - _tails_mile + TAIL_LONG
	var long: float = lerpf(from, full, smoothstep(0.25, 1.0, share))
	var rested: float = clampf((seconds - _config.wound_seconds + 1.2) / (_config.tug_seconds - _config.wound_seconds + 1.35), 0.0, 1.0)
	var let_go: float = smoothstep(0.0, _config.leave_seconds + 0.25, seconds)
	var tail: Array[Transform3D] = _chain(TAIL)
	for k: int in LakeScarf.POINTS:
		var part: float = k / (LakeScarf.POINTS - 1.0)
		var mile: float = lead - long * (1.0 - part)
		var at: float = _find(mile)
		var low: int = mini(int(at), _road.size() - 2)
		var rest: float = at - low
		var spot: Vector3 = _road[low].cubic_interpolate(_road[low + 1], _road[maxi(low - 1, 0)], _road[mini(low + 2, _road.size() - 1)], rest)
		var side: Vector3 = _road_sides[low].lerp(_road_sides[low + 1], rest)
		var size: Vector2 = _road_sizes[low].lerp(_road_sizes[low + 1], rest)
		var free: float = 1.0 - lerpf(_road_worn[low], _road_worn[low + 1], rest)
		# In volo ondeggia e si torce, sempre meno avvicinandosi al collo.
		var wave: float = free * let_go * (1.0 - rested)
		spot += Vector3.UP * sin(mile * 3.6 - seconds * 5.2) * 0.075 * wave + Vector3.BACK * cos(mile * 2.7 - seconds * 4.1) * 0.05 * wave
		side = side.rotated((_road[low + 1] - _road[low]).normalized(), sin(mile * 2.9 - seconds * 3.7) * 0.65 * wave)
		var behind: float = _tails_mile - mile
		if behind > 0.0 and rested > 0.0:
			# La coda lunga cade dietro la spalla: prima vicino al collo, poi la punta.
			var drop: float = smoothstep(0.0, 1.0, clampf(rested * 1.3 - behind * 0.42, 0.0, 1.0))
			var bone: float = clampf(behind / TAIL_LONG, 0.0, 1.0) * (tail.size() - 1.0)
			var link: int = mini(int(bone), tail.size() - 2)
			spot = spot.lerp(tail[link].origin.lerp(tail[link + 1].origin, bone - link), drop)
			side = side.normalized().slerp((tail[link].basis * TAIL_ACROSS).normalized(), drop)
			size = size.lerp(Vector2(lerpf(TAIL_SIZES[link], TAIL_SIZES[link + 1], bone - link), TAIL_THICK), drop)
		if let_go < 1.0:
			spot = _start[k].lerp(spot, let_go)
			side = _start_sides[k].lerp(side, let_go)
		scarf.spots[k] = spot
		scarf.sides[k] = side.normalized()
		scarf.sizes[k] = size
	scarf.show_line(long)


# Larga mentre gira, poi si chiude piano; allo strattone si stringe di colpo e cede appena.
func _tightness(seconds: float) -> float:
	var closing: float = 0.45 * smoothstep(_config.flight_seconds + 0.8, _config.wound_seconds, seconds)
	var tug: float = smoothstep(_config.tug_seconds - TUG, _config.tug_seconds, seconds)
	var give: float = sin(clampf((seconds - _config.tug_seconds) / 0.35, 0.0, 1.0) * PI) * 0.06
	return lerpf(closing, 1.0, tug) + give * tug


# Parte piano, corre, e arriva piano.
static func _pace(share: float) -> float:
	var x: float = clampf(share, 0.0, 1.0)
	var rise: float = 0.18
	var fall: float = 0.38
	var full: float = 1.0 - (rise + fall) * 0.5
	if x < rise:
		return x * x / (2.0 * rise) / full
	if x > 1.0 - fall:
		return 1.0 - (1.0 - x) * (1.0 - x) / (2.0 * fall) / full
	return (x - rise * 0.5) / full


func _lay_road(tight: float) -> void:
	_road.clear()
	_road_sides.clear()
	_road_sizes.clear()
	_road_worn.clear()
	for id: String in ["chest", "neck", "head"]:
		var bone: int = _skeleton.find_bone(id)
		_carriers[id] = _skeleton.global_transform * _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse()
	var flat: Vector2 = Vector2(_config.scarf_width * 0.5, LakeScarf.THIN)
	# Giù per dov'era appesa, poi in curva fino al giro largo.
	for k: int in 6:
		_add(_hook.lerp(_tip, k / 6.0), Vector3.RIGHT, flat, 0.0)
	var enter: Vector3 = _around(WIDE_FROM, tight).origin
	var ahead: Vector3 = (_around(WIDE_FROM + STEP, tight).origin - enter).normalized()
	var fall: Vector3 = (_tip - _hook).normalized()
	var reach: float = _tip.distance_to(enter)
	for k: int in 12:
		var share: float = k / 12.0
		_add(_tip.bezier_interpolate(_tip + fall * reach * 0.42, enter - ahead * reach * 0.45, enter, share), Vector3.RIGHT.lerp(Vector3.UP, smoothstep(0.1, 0.9, share)), flat, 0.0)
	var turn: float = WIDE_FROM
	_tails_mile = 0.0
	while turn <= WOUND_TO + 0.01:
		var on: float = smoothstep(TAILS_AT - 50.0, TAILS_AT + 70.0, turn)
		var frame: Transform3D = _around(turn, tight)
		# Dove si ammucchia è più grossa, dove è tesa più sottile.
		var heap: float = 1.0 + (0.20 * sin(deg_to_rad(turn * 1.7 + 40.0)) + 0.10 * sin(deg_to_rad(turn * 3.9))) * (1.0 - 0.7 * minf(tight, 1.0))
		var size: Vector2 = LOOSE.lerp((LOW.size as Vector2).lerp(HIGH.size, _upper(turn)) * OVER, minf(tight, 1.0)) * Vector2(heap, 2.0 - heap)
		_add(frame.origin, frame.basis.y, flat.lerp(size, on), on)
		if turn < TAILS_AT:
			_tails_mile = _road.size()
		turn += STEP
	var mark: int = int(_tails_mile)
	# La coda corta: dal giro di sopra scende dietro la spalla.
	var short: Array[Transform3D] = _chain(SHORT)
	for k: int in range(1, short.size()):
		_add(short[k].origin, short[k].basis * TAIL_ACROSS, Vector2(lerpf(0.062, 0.076, k / 2.0), TAIL_THICK), 1.0)
	_miles.clear()
	var sum: float = 0.0
	for k: int in _road.size():
		sum += _road[k].distance_to(_road[k - 1]) if k > 0 else 0.0
		_miles.append(sum)
	_tails_mile = _miles[mark]


func _add(spot: Vector3, side: Vector3, size: Vector2, on: float) -> void:
	_road.append(spot)
	_road_sides.append(side.normalized())
	_road_sizes.append(size)
	_road_worn.append(on)


# A quanti giri è già quello di sopra (0-1): ci sale dietro la nuca.
static func _upper(turn: float) -> float:
	return smoothstep(TAILS_AT + 300.0, TAILS_AT + 400.0, turn)


# Il punto della strada attorno a lui, a questi gradi; la y della base è da che parte è larga la stoffa.
func _around(turn: float, tight: float) -> Transform3D:
	var up: float = _upper(turn)
	var way: Vector3 = Vector3(sin(deg_to_rad(turn)), 0.0, cos(deg_to_rad(turn)))
	var loose: float = 1.0 + _config.loose * (1.0 - tight)
	var spots: Array[Vector3] = []
	for ring: Dictionary in [LOW, HIGH]:
		var spot: Vector3 = Vector3(way.x * ring.rx, 0.0, way.z * ring.rz) * loose
		spot = spot.rotated(Vector3(1.0, 0.0, 0.5).normalized(), deg_to_rad(ring.tilt)) + Vector3(0.0, ring.y, ring.z)
		# Larga, davanti pende sul petto e non è mai un cerchio perfetto.
		var uneven: float = 1.0 + (0.10 * sin(deg_to_rad(turn * 2.3 + 70.0)) + 0.06 * sin(deg_to_rad(turn * 4.1))) * (1.0 - tight)
		spot.x *= uneven
		spot.z = (spot.z - ring.z) * uneven + ring.z
		spot.y -= (0.030 + 0.055 * maxf(way.z, 0.0) * way.z - 0.012 * sin(deg_to_rad(turn * 3.1))) * (1.0 - tight)
		spots.append(_carried(spot, ring.bones))
	var close: Vector3 = spots[0].lerp(spots[1], up)
	# Prima del collo: un giro largo che si stringe e sale.
	var off: float = 1.0 - smoothstep(WIDE_FROM, TAILS_AT + 60.0, turn)
	var wide: float = lerpf(0.0, _config.wide_radius, off * off)
	close += _skeleton.global_basis * way * wide + Vector3.DOWN * _config.wide_drop * sin(off * PI)
	return Transform3D(Basis(_skeleton.global_basis * way, Vector3.UP, Vector3.BACK), close)


# Un punto della figura ferma, portato da queste ossa dove stanno adesso (nel mondo).
func _carried(spot: Vector3, bones: Dictionary) -> Vector3:
	var out: Vector3 = Vector3.ZERO
	for id: String in bones:
		out += _carriers[id] * spot * float(bones[id])
	return out


# Le ossa di una coda e la sua punta, nel mondo.
func _chain(names: Array[StringName]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for id: StringName in names:
		out.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(id)))
	var last: int = _skeleton.find_bone(names[-1])
	out.append(Transform3D(out[-1].basis, out[-1] * _skeleton.get_bone_rest(last).origin))
	return out


func _find(mile: float) -> float:
	if mile <= 0.0:
		return 0.0
	var k: int = clampi(_miles.bsearch(mile), 1, _miles.size() - 1)
	return k - 1 + clampf((mile - _miles[k - 1]) / maxf(_miles[k] - _miles[k - 1], 0.0001), 0.0, 1.0)

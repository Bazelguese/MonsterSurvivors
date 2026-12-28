class_name ChoirMover
extends RefCounted
## Un pezzo di ChoirModel: suona i movimenti (ChoirMove). Dice in ogni istante dove passa il collo e i numeri
## della posa; il passaggio da un movimento all'altro parte da com'era. Va avanti solo con advance.

## In quanti punti si segue il collo.
const POINTS: int = 16

var move: ChoirMove
var at: float = 0.0
## Il collo adesso, dalle spire alla cima, e i numeri della posa (ChoirPose).
var neck: PackedVector3Array = PackedVector3Array()
var now: PackedFloat32Array = PackedFloat32Array()
## Quale volto ha (-1 = quello che ha a riposo).
var look: int = -1
## Quello che è successo nell'ultimo passo.
var events: Array[ChoirMove.Event] = []
var hits: int = 0

var _config: ChoirModelConfig
var _moves: ChoirMovesData
var _rest: ChoirPose = ChoirPose.new()
var _target: Vector3 = Vector3(0.0, 0.0, 4.5)
## I colli delle pose del movimento, già messi al loro posto.
var _necks: Array[PackedVector3Array] = []
var _numbers: Array[PackedFloat32Array] = []
var _rate: float = 1.0
var _loaded_at: float = 0.0
var _from_neck: PackedVector3Array = PackedVector3Array()
var _from: PackedFloat32Array = PackedFloat32Array()
var _blend: float = 0.0
var _blended: float = 0.0


func _init(config: ChoirModelConfig, moves: ChoirMovesData) -> void:
	_config = config
	_moves = moves
	settle()


## Fermo a riposo, di colpo.
func settle() -> void:
	start(&"", 0.0)
	advance(0.0)


func has(id: StringName) -> bool:
	return _moves.find(id) != null


func find(id: StringName) -> ChoirMove:
	return _moves.find(id)


## Comincia un movimento (vuoto = a riposo). seconds = in quanto lascia quello di prima; da from, a rate volte
## la sua velocità fino a loaded.
func start(id: StringName, seconds: float, from: float = 0.0, rate: float = 1.0, loaded: float = 0.0) -> void:
	_from_neck = neck.duplicate()
	_from = now.duplicate()
	_blend = seconds if not _from.is_empty() else 0.0
	_blended = 0.0
	move = _moves.find(id)
	at = from
	_rate = rate
	_loaded_at = loaded
	_lay_keys()


## Il punto (nello spazio del corpo, a terra) a cui mira.
func aim_at(target: Vector3) -> void:
	_target = target
	_lay_keys()


func target() -> Vector3:
	return _target


## Fra quanti secondi arriva il prossimo colpo (INF = non ce n'è più).
func next_hit_in() -> float:
	if move == null:
		return INF
	for hit: float in move.hits:
		if hit >= at:
			var loading: float = clampf(_loaded_at - at, 0.0, hit - at) if _rate != 1.0 else 0.0
			return loading / _rate + (hit - at - loading)
	return INF


func advance(seconds: float) -> void:
	events.clear()
	hits = 0
	var left: float = seconds
	if _rate != 1.0:
		var loading: float = minf(left, maxf(_loaded_at - at, 0.0) / _rate)
		_run(loading * _rate)
		left -= loading
		if left > 0.0:
			_rate = 1.0
	_run(left)
	_blended += seconds
	# La cima è in ritardo: il movimento finisce quando è arrivata anche lei.
	if move != null and at >= move.seconds + move.lag and not move.holds:
		var next: StringName = move.next
		# Finisce già dove comincia il prossimo: niente passaggio.
		start(next, 0.0)
	_sample()


func _run(seconds: float) -> void:
	if move != null:
		for k: int in move.events.size():
			if move.event_at[k] >= at and move.event_at[k] < at + seconds:
				events.append(move.events[k] as ChoirMove.Event)
		for hit: float in move.hits:
			hits += int(hit >= at and hit < at + seconds)
	at += seconds


func _lay_keys() -> void:
	_necks.clear()
	_numbers.clear()
	if move == null:
		_necks.append(_curve(_rest))
		_numbers.append(_rest.numbers())
		return
	for pose: ChoirPose in move.keys:
		_necks.append(_curve(pose))
		_numbers.append(pose.numbers())


# La curva del collo di una posa, a passi uguali: passa per i suoi punti partendo dalle spire.
func _curve(pose: ChoirPose) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array([_config.spine[_config.neck_root - 1], _config.spine[_config.neck_root]])
	if pose.neck.is_empty():
		points.append_array(_config.spine.slice(_config.neck_root + 1))
	var flat: Vector3 = Vector3(_target.x, 0.0, _target.z)
	var way: Vector3 = flat.normalized()
	var side: Vector3 = Vector3.UP.cross(way)
	# Attorno al bersaglio ci si chiude dalla parte di fuori: dall'altra c'è il resto della squadra.
	var hook: float = -1.0 if _target.x > _config.hook_from else 1.0
	for i: int in pose.neck.size():
		var p: Vector3 = pose.neck[i]
		match pose.frames[i]:
			ChoirPose.Frame.BODY:
				points.append(p)
			ChoirPose.Frame.WAY:
				points.append(flat * p.z + side * p.x + Vector3.UP * p.y)
			_:
				points.append(_target + way * p.z + side * p.x * hook + Vector3.UP * p.y)
	var out: PackedVector3Array = PackedVector3Array()
	var last: int = points.size() - 1
	for q: int in POINTS:
		var x: float = 1.0 + float(q) / (POINTS - 1) * (last - 1)
		var i: int = mini(int(x), last - 1)
		out.append(points[i].cubic_interpolate(points[i + 1], points[i - 1], points[mini(i + 2, last)], x - i))
	return out


func _sample() -> void:
	var when: Vector2 = _spot(at)
	var k: int = int(when.x)
	now = _numbers[k].duplicate()
	look = -1 if move == null else move.keys[k + int(when.y > 0.0)].look
	if when.y > 0.0:
		for n: int in now.size():
			now[n] = lerpf(now[n], _numbers[k + 1][n], when.y)
	neck.resize(POINTS)
	for q: int in POINTS:
		var there: Vector2 = _spot(at - (move.lag * q / (POINTS - 1) if move != null else 0.0))
		var a: int = int(there.x)
		neck[q] = _necks[a][q] if there.y <= 0.0 else _necks[a][q].lerp(_necks[a + 1][q], there.y)
	if _blended < _blend:
		var u: float = smoothstep(0.0, 1.0, _blended / _blend)
		for n: int in now.size():
			now[n] = lerpf(_from[n], now[n], u)
		for q: int in POINTS:
			neck[q] = _from_neck[q].lerp(neck[q], u)


# Fra quali due pose è a un certo istante, e quanto è andato avanti.
func _spot(when: float) -> Vector2:
	if move == null:
		return Vector2.ZERO
	var keys: Array[ChoirPose] = move.keys
	if when <= keys[0].at:
		return Vector2.ZERO
	for k: int in range(1, keys.size()):
		if when < keys[k].at:
			return Vector2(k - 1, keys[k].eased((when - keys[k - 1].at) / (keys[k].at - keys[k - 1].at)))
	return Vector2(keys.size() - 1, 0.0)

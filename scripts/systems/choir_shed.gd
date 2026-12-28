class_name ChoirShed
extends RefCounted
## Un pezzo di ChoirModel: le maschere che nessuno regge. Cadono (ognuna finisce in un posto suo, a terra,
## senza coprirne un'altra), restano lì, e tornano volando al loro posto. Tutto nello spazio del corpo.

enum State { HELD, FALLING, FLYING }

var _config: ChoirModelConfig
var _states: PackedInt32Array = PackedInt32Array()
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _clocks: PackedFloat32Array = PackedFloat32Array()
var _times: PackedFloat32Array = PackedFloat32Array()
var _wild: PackedFloat32Array = PackedFloat32Array()
var _loose: int = 0


func _init(config: ChoirModelConfig, count: int) -> void:
	_config = config
	_states.resize(count)
	_from.resize(count)
	_to.resize(count)
	_clocks.resize(count)
	_times.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in count:
		_wild.append(rng.randf_range(-1.0, 1.0))


func reset() -> void:
	_states.fill(State.HELD)
	_loose = 0


func is_loose(i: int) -> bool:
	return _states[i] != State.HELD


func any() -> bool:
	return _loose > 0


## Tutte a terra o in caduta: nessuna ha bisogno di un posto sulla stoffa.
func all_fallen(count: int) -> bool:
	for i: int in count:
		if _states[i] != State.FALLING:
			return false
	return true


## Dove finisce una maschera che cade.
func spot(i: int) -> Vector3:
	return _to[i].origin


func advance(seconds: float) -> void:
	for i: int in _states.size():
		if _states[i] == State.HELD:
			continue
		_clocks[i] += seconds
		if _states[i] == State.FLYING and _clocks[i] >= _times[i]:
			_states[i] = State.HELD
			_loose -= 1


## Cadono tutte nello stesso istante da dove sono. cloth = la stoffa a terra (punto e raggio): lì sopra non ci
## finisce nessuna. dead = tutte a faccia in giù.
func drop(places: Array[Transform3D], count: int, cloth: PackedVector4Array, dead: bool) -> void:
	var size: float = places[0].basis.x.length()
	var step: float = size * _config.drop_apart
	var spots: PackedVector2Array = PackedVector2Array()
	var wide: int = ceili(_config.drop_reach / step)
	for a: int in range(-wide, wide + 1):
		for b: int in range(-wide, wide + 1):
			var spot: Vector2 = Vector2((a + 0.5 * absi(b % 2)) * step, b * step * 0.87)
			var free: bool = spot.length() < _config.drop_reach and spot.y < _config.drop_front
			for ball: Vector4 in cloth:
				free = free and spot.distance_to(Vector2(ball.x, ball.z)) > ball.w + size * 0.36
			if free:
				spots.append(spot)
	# Chi è più in basso sceglie per prima: cade più vicina.
	var order: Array[int] = []
	for i: int in count:
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return places[a].origin.y < places[b].origin.y)
	for i: int in order:
		var from: Vector3 = places[i].origin
		var flat: Vector2 = Vector2(from.x, from.z) + Vector2(places[i].basis.z.x, places[i].basis.z.z).normalized() * _config.drop_push * (0.4 + from.y * 0.3)
		var best: int = 0
		for s: int in spots.size():
			if spots[s].distance_squared_to(flat) < spots[best].distance_squared_to(flat):
				best = s
		var down: bool = dead or absf(_wild[i]) > 0.62
		var lean: float = deg_to_rad(_config.drop_lean) * _wild[i]
		var turn: Basis = Basis(Vector3.UP, _wild[i] * PI + i) * Basis(Vector3.RIGHT, (PI * 0.5 if down else -PI * 0.5) + lean) * Basis(Vector3.BACK, _wild[i] * 2.0)
		# A faccia in giù poggia sul naso, a faccia in su sul bordo.
		var high: float = size * ((0.30 if down else 0.03) + absf(sin(lean)) * 0.42)
		_send(i, State.FALLING, places[i], Transform3D(turn.scaled_local(Vector3.ONE * size), Vector3(spots[best].x, high, spots[best].y)))
		_times[i] = sqrt(maxf(from.y - high, 0.02) * 2.0 / _config.drop_gravity)
		spots.remove_at(best)


## Torna al suo posto: parte fra wait secondi e ci mette seconds. from = da dove (se non è già in giro).
func recall(i: int, from: Transform3D, wait: float, seconds: float) -> void:
	_send(i, State.FLYING, from, from)
	_clocks[i] = -wait
	_times[i] = seconds


func _send(i: int, state: State, from: Transform3D, to: Transform3D) -> void:
	_loose += int(_states[i] == State.HELD)
	_states[i] = state
	_from[i] = from
	_to[i] = to
	_clocks[i] = 0.0


## Dov'è adesso una maschera libera; seat = il posto che ha sulla stoffa, dove torna.
func place(i: int, seat: Transform3D) -> Transform3D:
	var from: Transform3D = _from[i]
	var clock: float = maxf(_clocks[i], 0.0)
	if _states[i] == State.FLYING:
		var u: float = smoothstep(0.0, 1.0, clock / _times[i])
		var way: Vector3 = seat.origin - from.origin
		var side: Vector3 = way.cross(Vector3.UP).normalized() * _wild[i]
		var at: Vector3 = from.origin.lerp(seat.origin, u) + (side * 0.35 + Vector3.UP * 0.25) * way.length() * _config.fly_arc * sin(PI * u)
		return _between(from, seat, smoothstep(0.0, 0.8, clock / _times[i]), at)
	var to: Transform3D = _to[i]
	var fall: float = _times[i]
	if clock < fall:
		var v: float = clock / fall
		var here: Vector3 = from.origin.lerp(to.origin, v)
		here.y = lerpf(from.origin.y, to.origin.y, v * v)
		return _between(from, to, v * v, here)
	# Sbatte, rimbalza una volta e trema come un piatto posato male.
	var after: float = clock - fall
	var hop: float = maxf(0.0, 1.0 - pow(after / _config.bounce_seconds * 2.0 - 1.0, 2.0)) * _config.bounce * fall if after < _config.bounce_seconds else 0.0
	var shake: float = deg_to_rad(_config.rattle) * exp(-after * 6.0) * sin(after * 26.0 + i)
	return Transform3D(Basis(Vector3.RIGHT.rotated(Vector3.UP, i), shake) * to.basis, to.origin + Vector3.UP * (hop + absf(shake) * 0.2))


func _between(a: Transform3D, b: Transform3D, u: float, at: Vector3) -> Transform3D:
	var turn: Quaternion = a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)
	return Transform3D(Basis(turn).scaled_local(Vector3.ONE * lerpf(a.basis.x.length(), b.basis.x.length(), u)), at)

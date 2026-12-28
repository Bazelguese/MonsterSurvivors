class_name ChoirLimbs
extends RefCounted
## Un pezzo di ChoirModel: le braccia che non reggono più una maschera. Cadono come quelle di un burattino a cui
## hanno tagliato i fili (prima penzolano dallo strappo, poi si staccano, sbattono a terra e restano lì), tornano su,
## oppure scivolano dentro la stoffa. Tutto nello spazio del corpo. Un braccio è la mano (dove sta e com'è girata)
## e la spalla: il gomito lo trova ChoirModel.elbow_of, come lo shader.

enum State { HELD, FALLING, BACK, SLIDING }

## I versi in cui una mano può poggiare a terra (giri attorno al braccio), e quanti posti prova chi cade.
const ROLLS: int = 12
const TRIES: int = 30
## Quanto è grosso un braccio (parte della grandezza di una maschera), e quanto resta steso cadendo (1 = dritto).
const THICK: float = 0.11
const STRETCHED: float = 0.94

var _config: ChoirModelConfig
var _states: PackedInt32Array = PackedInt32Array()
var _clocks: PackedFloat32Array = PackedFloat32Array()
var _times: PackedFloat32Array = PackedFloat32Array()
var _sides: PackedFloat32Array = PackedFloat32Array()
var _wild: PackedFloat32Array = PackedFloat32Array()
## Da dove parte (mano e spalla), dove finisce, e il gomito alla partenza e all'arrivo.
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _root_from: PackedVector3Array = PackedVector3Array()
var _root_to: PackedVector3Array = PackedVector3Array()
var _swing_from: PackedFloat32Array = PackedFloat32Array()
var _swing_to: PackedFloat32Array = PackedFloat32Array()
## Adesso.
var _places: Array[Transform3D] = []
var _roots: PackedVector3Array = PackedVector3Array()
var _swings: PackedFloat32Array = PackedFloat32Array()
## Per ogni braccio com'è girata la mano quando poggia (il braccio lungo +X) e quanto scende sotto il suo centro.
var _rests: Array[Basis] = []
var _lows: PackedFloat32Array = PackedFloat32Array()
## Come sta il gomito: (mano, spalla nel suo spazio, da che parte, giro) -> gomito.
var _elbow: Callable


## hands = la forma della mano di ogni braccio; sides = da che parte sta; elbow = ChoirModel.elbow_of.
func _init(config: ChoirModelConfig, hands: Array[Mesh], sides: PackedFloat32Array, elbow: Callable) -> void:
	_config = config
	_sides = sides
	_elbow = elbow
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 23
	var known: Dictionary[Mesh, PackedVector3Array] = {}
	for i: int in hands.size():
		if not known.has(hands[i]):
			known[hands[i]] = _hand_points(hands[i])
		_wild.append(rng.randf_range(-1.0, 1.0))
		_find_rest(known[hands[i]], sides[i], i)
	_states.resize(hands.size())
	_clocks.resize(hands.size())
	_times.resize(hands.size())
	_from.resize(hands.size())
	_to.resize(hands.size())
	_root_from.resize(hands.size())
	_root_to.resize(hands.size())
	_swing_from.resize(hands.size())
	_swing_to.resize(hands.size())
	_places.resize(hands.size())
	_roots.resize(hands.size())
	_swings.resize(hands.size())


func reset() -> void:
	_states.fill(State.HELD)


## Non è al suo posto sulla stoffa.
func is_free(i: int) -> bool:
	return _states[i] != State.HELD


## Dentro la stoffa: non si vede più.
func is_gone(i: int) -> bool:
	return _states[i] == State.SLIDING and _clocks[i] >= _times[i]


func place(i: int) -> Transform3D:
	return _places[i]


## La spalla, nello spazio della mano, e di quanto gira il gomito.
func root(i: int) -> Vector3:
	return _places[i].affine_inverse() * _roots[i]


func swing(i: int) -> float:
	return _swings[i]


## Si stacca e cade: from = la sua mano adesso, shoulder = la spalla; masks = dove sono finite le maschere, cloth =
## la stoffa a terra (punto e raggio): cerca un posto dove non copre né le une né l'altra.
func drop(i: int, from: Transform3D, shoulder: Vector3, bend: float, masks: PackedVector3Array, cloth: PackedVector4Array) -> void:
	var size: float = _config.mask_size
	_states[i] = State.FALLING
	_clocks[i] = 0.0
	_from[i] = from
	_root_from[i] = shoulder
	_swing_from[i] = bend
	var out: Vector2 = Vector2(from.origin.x - shoulder.x, from.origin.z - shoulder.z)
	var spot: Vector2 = Vector2(from.origin.x, from.origin.z) + out.normalized() * _config.drop_push * (0.4 + from.origin.y * 0.3)
	var facing: float = atan2(out.y, -out.x) + _wild[i]
	var best: float = INF
	for k: int in TRIES:
		var turn: Basis = Basis(Vector3.UP, facing + k * 2.4) * _rests[i]
		var here: Vector2 = spot + Vector2.from_angle(k * 2.4 + i) * 0.22 * sqrt(k)
		var lies: Transform3D = Transform3D(turn.scaled_local(Vector3.ONE * size), Vector3(here.x, _lows[i] * size, here.y))
		var end: Vector3 = lies * _far_end(i)
		end.y = THICK * size
		var cost: float = 0.12 * sqrt(k) + _crowding(i, lies, end, masks, cloth)
		if cost < best:
			best = cost
			_to[i] = lies
			_root_to[i] = end
		if best < 0.12 * sqrt(k + 1.0):
			break
	_swing_to[i] = _flat_swing(i)
	_times[i] = maxf(sqrt(maxf(_limp_place(i, 1.0).origin.y - _to[i].origin.y, 0.0) * 2.0 / _config.drop_gravity), 0.16)


## Torna al suo posto fra wait secondi, in seconds.
func recall(i: int, wait: float, seconds: float) -> void:
	if _states[i] == State.HELD:
		return
	_states[i] = State.BACK
	_from[i] = _places[i]
	_root_from[i] = _roots[i]
	_swing_from[i] = _swings[i]
	_clocks[i] = -wait
	_times[i] = seconds


## Scivola dentro la stoffa: comincia fra wait secondi.
func slide(i: int, wait: float, seconds: float) -> void:
	_states[i] = State.SLIDING
	_clocks[i] = -wait
	_times[i] = seconds


func advance(seconds: float) -> void:
	for i: int in _states.size():
		if _states[i] == State.HELD:
			continue
		_clocks[i] += seconds
		if _states[i] == State.BACK and _clocks[i] >= _times[i]:
			_states[i] = State.HELD


## Mette il braccio dov'è adesso. held, shoulder, bend = come starebbe sulla stoffa; inside = la strada dentro la
## stoffa, dallo strappo in giù, per chi ci scivola.
func follow(i: int, held: Transform3D, shoulder: Vector3, bend: float, inside: PackedVector3Array) -> void:
	match _states[i]:
		State.FALLING:
			_fall(i)
		State.BACK:
			var u: float = clampf(_clocks[i] / _times[i], 0.0, 1.0)
			# Lo tirano su per la spalla: la mano viene dietro.
			var lead: float = smoothstep(0.0, 0.8, u)
			var trail: float = smoothstep(0.1, 1.0, u)
			var high: Vector3 = Vector3.UP * _config.fly_arc * (held.origin - _from[i].origin).length() * 0.35
			_places[i] = _between(_from[i], held, trail)
			_places[i].origin += high * sin(PI * trail)
			_roots[i] = _root_from[i].lerp(shoulder, lead) + high * sin(PI * lead)
			_keep_length(i, shoulder.distance_to(held * _wrist(i)))
			_swings[i] = lerp_angle(_swing_from[i], bend, trail)
		State.SLIDING:
			_slip(i, held, shoulder, bend, inside)


func _fall(i: int) -> void:
	var limp: float = _config.limp_seconds
	var clock: float = _clocks[i]
	if clock < limp:
		# Tagliati i fili: la mano cade e resta appesa alla spalla.
		var u: float = clock / limp
		_places[i] = _limp_place(i, u * u)
		_roots[i] = _root_from[i]
		_swings[i] = lerp_angle(_swing_from[i], 0.0, u)
		return
	var fall: float = _times[i]
	var after: float = clock - limp - fall
	var hung: Transform3D = _limp_place(i, 1.0)
	if after < 0.0:
		var v: float = 1.0 + after / fall
		_places[i] = _between(hung, _to[i], v)
		_places[i].origin.y = lerpf(hung.origin.y, _to[i].origin.y, v * v)
		_roots[i] = _root_from[i].lerp(_root_to[i], v)
		_roots[i].y = maxf(lerpf(_root_from[i].y, _root_to[i].y, v * v), _root_to[i].y)
		_keep_length(i, 0.0)
		_swings[i] = lerp_angle(0.0, _swing_to[i], v)
		return
	# Legno sul terreno: rimbalza una volta, prima la mano e poi la spalla, e finisce di tremare.
	var tremble: float = deg_to_rad(_config.rattle) * 0.6 * exp(-after * 8.0) * sin(after * 34.0 + i)
	_places[i] = Transform3D(Basis((_root_to[i] - _to[i].origin).normalized(), tremble) * _to[i].basis, _to[i].origin + Vector3.UP * _hop(after, fall))
	_roots[i] = _root_to[i] + Vector3.UP * _hop(after - 0.07, fall)
	_swings[i] = _swing_to[i]


func _hop(after: float, fall: float) -> float:
	if after < 0.0 or after > _config.bounce_seconds:
		return 0.0
	return (1.0 - pow(after / _config.bounce_seconds * 2.0 - 1.0, 2.0)) * _config.bounce * fall


# Appesa alla spalla: gira attorno a lei finché pende (u da 0 a 1).
func _limp_place(i: int, u: float) -> Transform3D:
	var arm: Vector3 = _from[i].origin - _root_from[i]
	var hangs: Vector3 = Vector3(arm.x, 0.0, arm.z).normalized() * 0.25 + Vector3.DOWN
	var axis: Vector3 = arm.cross(hangs)
	var turn: Basis = Basis(axis.normalized(), arm.angle_to(hangs) * u) if axis.length() > 0.001 else Basis.IDENTITY
	var at: Vector3 = _root_from[i] + turn * arm
	at.y = maxf(at.y, _lows[i] * _config.mask_size * 1.6)
	return Transform3D(turn * _from[i].basis, at)


# Tirato per la spalla dentro lo strappo: ogni punto passa dove è passato quello davanti.
func _slip(i: int, held: Transform3D, shoulder: Vector3, bend: float, inside: PackedVector3Array) -> void:
	var u: float = clampf(_clocks[i] / _times[i], 0.0, 1.0)
	var wrist: Vector3 = held * _wrist(i)
	var elbow: Vector3 = _elbow.call(held, held.affine_inverse() * shoulder, _sides[i], bend)
	var road: PackedVector3Array = PackedVector3Array([wrist, elbow, shoulder])
	road.append_array(inside)
	var long: float = wrist.distance_to(elbow) + elbow.distance_to(shoulder)
	# Parte con uno strattone, e la mano sparisce per ultima.
	var gone: float = (long + _config.mask_size * 0.5) * u * u
	var now: Vector3 = _on_road(road, gone)
	_roots[i] = _on_road(road, gone + long)
	var before: Vector3 = (shoulder - wrist).normalized()
	# In fondo alla stoffa non c'è più un davanti: tiene il verso da cui è arrivata.
	var ahead: Vector3 = _on_road(road, gone + long * 0.4) - now
	if ahead.length() < 0.01:
		ahead = now - _on_road(road, maxf(gone - long * 0.4, 0.0))
	ahead = ahead.normalized() if ahead.length() > 0.001 else before
	var turned: Basis = Basis(Quaternion(before, ahead)) if before.dot(ahead) > -0.98 else Basis.IDENTITY
	var basis: Basis = (Basis(Quaternion.IDENTITY.slerp(turned.get_rotation_quaternion(), smoothstep(0.0, 0.5, u))) * held.basis).scaled_local(Vector3.ONE * lerpf(1.0, 0.55, u * u))
	_places[i] = Transform3D(basis, now - basis * _wrist(i))
	_swings[i] = bend


func _on_road(road: PackedVector3Array, far: float) -> Vector3:
	var left: float = far
	for k: int in range(1, road.size()):
		var step: float = road[k - 1].distance_to(road[k])
		if left <= step:
			return road[k - 1].lerp(road[k], left / maxf(step, 0.0001))
		left -= step
	return road[road.size() - 1]


# La spalla non si allontana dalla mano più di quanto è lungo il braccio.
func _keep_length(i: int, least: float) -> void:
	var wrist: Vector3 = _places[i] * _wrist(i)
	_roots[i] = wrist + (_roots[i] - wrist).limit_length(maxf(_config.arm_length * _config.mask_size, least))


func _wrist(i: int) -> Vector3:
	return _config.arm_wrist * Vector3(_sides[i], 1.0, 1.0)


# La spalla di un braccio steso, nello spazio della mano.
func _far_end(i: int) -> Vector3:
	return _wrist(i) + Vector3(0.12 * _sides[i], -0.96, -0.22).normalized() * _config.arm_length * STRETCHED


# Quanto dà fastidio steso lì: sopra le maschere, le altre braccia o la stoffa, o troppo lontano.
func _crowding(i: int, lies: Transform3D, end: Vector3, masks: PackedVector3Array, cloth: PackedVector4Array) -> float:
	var size: float = _config.mask_size
	var wrist: Vector3 = lies * _wrist(i)
	var cost: float = 0.0
	for part: float in [-0.25, 0.1, 0.4, 0.7, 1.0]:
		var at: Vector3 = wrist.lerp(end, part)
		var point: Vector2 = Vector2(at.x, at.z)
		for mask: Vector3 in masks:
			cost += maxf(size * (0.62 if part <= 0.0 else 0.5) - point.distance_to(Vector2(mask.x, mask.z)), 0.0) * 8.0
		for ball: Vector4 in cloth:
			cost += maxf(ball.w * 0.8 - point.distance_to(Vector2(ball.x, ball.z)), 0.0)
		cost += maxf(point.length() - _config.drop_reach * 1.15, 0.0) * 3.0
	for j: int in _states.size():
		if j == i or _states[j] != State.FALLING or wrist.distance_squared_to(_to[j].origin) > 5.0:
			continue
		var nearest: PackedVector3Array = Geometry3D.get_closest_points_between_segments(lies.origin, end, _to[j].origin, _root_to[j])
		cost += maxf(size * 0.34 - nearest[0].distance_to(nearest[1]), 0.0) * 8.0
	return cost


# Il giro del gomito che lo tiene per terra invece che per aria.
func _flat_swing(i: int) -> float:
	var out: float = 0.0
	var best: float = INF
	var end: Vector3 = _to[i].affine_inverse() * _root_to[i]
	for k: int in 16:
		var turn: float = k * TAU / 16.0
		var high: float = (_elbow.call(_to[i], end, _sides[i], turn) as Vector3).y - THICK * _config.mask_size
		if high >= -0.01 and high < best:
			best = high
			out = turn
	return out


func _hand_points(hand: Mesh) -> PackedVector3Array:
	var arrays: Array = hand.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var out: PackedVector3Array = PackedVector3Array()
	for k: int in points.size():
		if marks[k].x < 150.0:
			out.append(points[k])
	return out


# Come poggia una mano: il giro in cui sta più bassa, o il secondo.
func _find_rest(points: PackedVector3Array, side: float, i: int) -> void:
	var axis: Vector3 = Vector3(0.12 * side, -0.96, -0.22).normalized()
	var along: Basis = Basis(Quaternion(axis, Vector3.RIGHT))
	var found: Array[Vector3] = []
	for k: int in ROLLS:
		var basis: Basis = Basis(Vector3.RIGHT, k * TAU / ROLLS) * along
		var low: float = INF
		var top: float = -INF
		for point: Vector3 in points:
			var high: float = (basis * point).y
			low = minf(low, high)
			top = maxf(top, high)
		found.append(Vector3(top - low, k, -low))
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var mine: Vector3 = found[0 if _wild[i] < 0.3 else 1]
	_rests.append(Basis(Vector3.RIGHT, mine.y * TAU / ROLLS) * along)
	_lows.append(mine.z)


func _between(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	var turn: Quaternion = a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)
	return Transform3D(Basis(turn).scaled_local(Vector3.ONE * lerpf(a.basis.x.length(), b.basis.x.length(), u)), a.origin.lerp(b.origin, u))

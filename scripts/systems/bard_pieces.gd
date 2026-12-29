class_name BardPieces
extends Node3D
## I finimenti della Bardatura smontati: ogni piastra di art/bard/armor.glb per conto suo.
## build = si montano: escono da terra attorno al domatore, girano, e ognuna va al suo posto a spirale, nell'ordine di
## BUILD_AT: il dorso gli passa sotto e lo raccoglie, le zampe si aprono, il collo si chiude a onda, la testiera per
## ultima. fall = si smontano al contrario (UNDO_AT), dalla testa agli zoccoli, o tutti insieme: cadono, rimbalzano e
## spariscono, e qualcuno vola in mano al domatore e diventa una piastra della lanterna (TamerLantern).
## Il corpo a cui si attaccano è quello vero, che intanto corre e si alza o si abbassa (sink di BardModel): le zampe
## che finirebbero sotto terra restano ripiegate sul terreno. È un disegno solo: lo stesso ferro, con un osso per pezzo.
## Va dove va il domatore (follow); chi è già caduto resta dov'è. Col tempo del gioco. Numeri: BardModelConfig.

## I pezzi sono al loro posto: da qui si vede il ferro vero.
signal closed
## Un pezzo è scattato al suo posto, lì (nel mondo).
signal snapped(at: Vector3)
## Questa piastra della lanterna è arrivata nella mano del domatore.
signal plate_arrived(plate: int)

enum State { IDLE, BUILD, FALL }

## Un pezzo più piccolo di così (triangoli) va attaccato al più vicino: borchie, bordi, spuntoni.
const SMALL: int = 36
## Un pezzo che si piega, con meno punti di così sull'osso che ne tiene di più, non vola.
const LOOSE: float = 0.6
## Quanto sono sparsi attorno a lui prima di andare a posto.
const RING: float = 1.30
const GOLDEN: float = 2.39996
## Quando parte ognuno, da 0 a 1, montando e smontando: per osso, o per l'ultima lettera delle zampe (a = in alto, h = zoccolo).
const BUILD_AT: Dictionary[String, float] = {"spine": 0.0, "saddle": 0.02, "hips": 0.08, "chest": 0.12, "a": 0.20, "b": 0.30, "c": 0.38, "h": 0.46, "neck0": 0.58, "neck1": 0.68, "neck2": 0.78, "head": 1.0, "earL": 1.0, "earR": 1.0}
const UNDO_AT: Dictionary[String, float] = {"head": 0.0, "earL": 0.0, "earR": 0.0, "neck2": 0.14, "neck1": 0.26, "neck0": 0.38, "chest": 0.50, "hips": 0.56, "spine": 0.62, "saddle": 0.72, "a": 0.70, "b": 0.80, "c": 0.90, "h": 1.0}
## Quanta parte del montaggio dura il volo di un pezzo, e di quanto è più grande quando scatta.
const FLIGHT: float = 0.40
const POP: float = 0.20
const POP_SECONDS: float = 0.09

# Il ferro tagliato, uguale per tutti.
static var _mesh: ArrayMesh
static var _centers: PackedVector3Array = PackedVector3Array()
static var _bones: PackedInt32Array = PackedInt32Array()
static var _binds: Array[Transform3D] = []
static var _build_at: PackedFloat32Array = PackedFloat32Array()
static var _undo_at: PackedFloat32Array = PackedFloat32Array()
static var _sizes: PackedFloat32Array = PackedFloat32Array()

var config: BardModelConfig
var state: State = State.IDLE
## Dove sta la lanterna adesso, nel mondo.
var lantern_at: Vector3 = Vector3.ZERO

var _loose: Skeleton3D
var _paint: ShaderMaterial
var _shade: ShaderMaterial
var _terrain: TerrainData
var _bard: BardModel
# Dove sta il centro di ogni pezzo e com'è girato, contati da questo nodo.
var _at: PackedVector3Array = PackedVector3Array()
var _turns: Array[Quaternion] = []
var _from: PackedVector3Array = PackedVector3Array()
var _from_turns: Array[Quaternion] = []
var _speeds: PackedVector3Array = PackedVector3Array()
var _spins: PackedVector3Array = PackedVector3Array()
# Quanto è grande ogni pezzo (1 = com'è sulla bestia), e quale piastra della lanterna diventa (-1 = nessuna).
var _grown: PackedFloat32Array = PackedFloat32Array()
var _plate: PackedInt32Array = PackedInt32Array()
var _fold: LanternConfig
# Da quando un pezzo non è più attaccato alla bestia (secondi da fall), e se è già al suo posto montando.
var _loose_at: PackedFloat32Array = PackedFloat32Array()
var _landed: PackedFloat32Array = PackedFloat32Array()
var _push: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _seconds: float = 1.0


## bard = la bestia di cui sono i finimenti; iron = il suo ferro (qui se ne usa una copia, spenta).
func setup(bard: BardModel, iron: ShaderMaterial, terrain: TerrainData, fold: LanternConfig) -> void:
	_fold = fold
	_bard = bard
	config = bard.config
	_terrain = terrain
	if _mesh == null:
		_cut(bard.armor_mesh(), bard.skeleton())
	_loose = Skeleton3D.new()
	add_child(_loose)
	var skin: Skin = Skin.new()
	for k: int in _centers.size():
		_loose.add_bone("piece%d" % k)
		skin.add_bind(k, Transform3D.IDENTITY)
	_paint = iron.duplicate() as ShaderMaterial
	_shade = iron.next_pass.duplicate() as ShaderMaterial
	_paint.next_pass = _shade
	_paint.set_shader_parameter(&"kindled", 0.0)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = _mesh
	view.skin = skin
	view.material_override = _paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Volano lontano da dove il disegno è nato.
	view.custom_aabb = AABB(Vector3(-20.0, -10.0, -20.0), Vector3(40.0, 20.0, 40.0))
	_loose.add_child(view)
	view.skeleton = ^".."
	var many: int = _centers.size()
	_at.resize(many)
	_from.resize(many)
	_speeds.resize(many)
	_spins.resize(many)
	_turns.resize(many)
	_from_turns.resize(many)
	_grown.resize(many)
	_plate.resize(many)
	_loose_at.resize(many)
	_landed.resize(many)
	stop()


func count() -> int:
	return _centers.size()


func age() -> float:
	return _age


func stop() -> void:
	state = State.IDLE
	visible = false


## Si montano in tanti secondi. Con plates sopra zero, tanti partono dalla lanterna, che si apre.
func build(seconds: float, plates: int = 0) -> void:
	_begin(State.BUILD, seconds)
	_choose(plates, _build_at)
	_landed.fill(-1.0)
	for k: int in _centers.size():
		_from_turns[k] = Quaternion.from_euler(Vector3(randf_range(-0.6, 0.6) + PI * 0.5, randf() * TAU, 0.0))
		_spins[k] = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 4.0
	_assemble()
	_put()


## A che punto è il montaggio (0-1).
func share() -> float:
	return clampf(_age / _seconds, 0.0, 1.0) if state == State.BUILD else 0.0


## Si smontano in tanti secondi, dalla testa agli zoccoli (0 = tutti insieme), e cadono. push = quanto andava veloce lei,
## o dove li si lancia. Con plates sopra zero, tanti diventano la lanterna. Se si stavano montando, chi non era ancora
## arrivato cade subito.
func fall(push: Vector3, plates: int = 0, spread: float = 0.0) -> void:
	var half_built: bool = state == State.BUILD
	if not half_built:
		for k: int in _centers.size():
			_stick(k)
	for k: int in _centers.size():
		_loose_at[k] = 0.0 if half_built and _landed[k] < 0.0 else _undo_at[k] * spread
	_push = push
	_begin(State.FALL, spread + config.fall_seconds + config.fall_fade)
	_choose(plates, _loose_at)
	for k: int in _centers.size():
		if _loose_at[k] <= 0.0:
			_throw(k)


## Va dove va il domatore: chi è ancora attaccato con lui, chi è già libero resta dov'è.
func follow(to: Vector3) -> void:
	var shift: Vector3 = to - global_position
	global_position = to
	if state == State.FALL:
		for k: int in _centers.size():
			if _loose_at[k] <= _age and _grown[k] > 0.001:
				_at[k] -= shift
				_from[k] -= shift


## La lanterna non serve più: chi ci stava volando cade con gli altri.
func let_go() -> void:
	_plate.fill(-1)


# Presi un po' dappertutto e numerati nell'ordine in cui si muovono: così la lanterna si chiude un pezzo dopo l'altro.
func _choose(plates: int, when: PackedFloat32Array) -> void:
	_plate.fill(-1)
	var taken: Array = range(plates).map(func(n: int) -> int: return n * _centers.size() / plates)
	taken.sort_custom(func(a: int, b: int) -> bool: return when[a] < when[b])
	for n: int in plates:
		_plate[taken[n]] = n


## Un passo del tempo del gioco.
func advance(step: float) -> void:
	if state == State.IDLE or step <= 0.0:
		return
	_age += step
	match state:
		State.BUILD:
			_assemble()
			if _age >= _seconds + POP_SECONDS:
				stop()
				closed.emit()
				return
		State.FALL:
			if _age >= _seconds:
				stop()
				return
			_drop(step)
			var gone: float = clampf((_age - _seconds + config.fall_fade) / config.fall_fade, 0.0, 1.0)
			_paint.set_shader_parameter(&"faded", gone)
			_shade.set_shader_parameter(&"gone", gone)
	_put()


func _begin(next: State, seconds: float) -> void:
	state = next
	_age = 0.0
	_seconds = maxf(seconds, 0.001)
	visible = true
	_grown.fill(1.0)
	_paint.set_shader_parameter(&"faded", 0.0)
	_shade.set_shader_parameter(&"gone", 0.0)


# Prima gira attorno a lui, poi a spirale al suo posto, dove scatta.
func _assemble() -> void:
	var out: float = clampf(_age / (_seconds * 0.45), 0.0, 1.0)
	out = 1.0 - (1.0 - out) * (1.0 - out)
	for k: int in _centers.size():
		var u: float = clampf((_age / _seconds - _build_at[k] * (1.0 - FLIGHT)) / FLIGHT, 0.0, 1.0)
		if u >= 1.0:
			_stick(k)
			if _landed[k] < 0.0:
				_landed[k] = _age
				snapped.emit(global_position + _at[k])
			_grown[k] = 1.0 + POP * maxf(1.0 - (_age - _landed[k]) / POP_SECONDS, 0.0)
			continue
		var luck: float = fposmod(k * 0.618, 1.0)
		var way: float = k * GOLDEN + _age * 5.0
		var far: float = RING * (0.75 + 0.5 * luck)
		var high: float = lerpf(-0.15, 0.10 + 0.75 * luck, out)
		var turn: Quaternion = (Quaternion.from_euler(_spins[k] * _age) * _from_turns[k]).normalized()
		_at[k] = Vector3(sin(way) * far, high, cos(way) * far)
		if _plate[k] >= 0:
			# Era lanterna: si apre a ventaglio.
			_at[k] = (lantern_at - global_position).lerp(_at[k], out)
			_grown[k] = lerpf(_fold.fold_size, 1.0, out)
		if u > 0.0:
			# Verso il suo posto girando attorno alla bestia: parte piano e arriva di colpo.
			var e: float = u * u * (1.6 - 0.6 * u)
			var place: Transform3D = _place_on_bard(k)
			var to: Vector3 = place * _centers[k]
			var angle: float = lerp_angle(atan2(_at[k].x, _at[k].z), atan2(to.x, to.z), e)
			var ring: float = lerpf(Vector2(_at[k].x, _at[k].z).length(), Vector2(to.x, to.z).length(), e)
			_at[k] = Vector3(sin(angle) * ring, lerpf(_at[k].y, to.y, e), cos(angle) * ring)
			turn = turn.slerp(place.basis.get_rotation_quaternion(), e)
		_turns[k] = turn
		if u > 0.0:
			_at[k].y = maxf(_at[k].y, _ground(_at[k]) + _sizes[k])


# Al suo posto sulla bestia com'è adesso; se è troppo bassa, ripiegato sul terreno.
func _stick(k: int) -> void:
	var place: Transform3D = _place_on_bard(k)
	_at[k] = place * _centers[k]
	_at[k].y = maxf(_at[k].y, _ground(_at[k]) + _sizes[k])
	_turns[k] = place.basis.get_rotation_quaternion()


func _throw(k: int) -> void:
	var out: Vector3 = Vector3(_at[k].x, 0.0, _at[k].z).normalized()
	_speeds[k] = _push * randf_range(0.45, 1.0) + out * randf_range(0.5, 1.7) + Vector3.UP * randf_range(0.4, 2.2)
	_spins[k] = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 10.0
	_from[k] = _at[k]


func _drop(step: float) -> void:
	for k: int in _centers.size():
		var free: float = _age - _loose_at[k]
		if free < 0.0:
			_stick(k)
			continue
		if free < step and _loose_at[k] > 0.0:
			_throw(k)
		if _plate[k] >= 0 and free >= _fold.fold_after:
			_fly_home(k, free - _fold.fold_after)
			continue
		if _grown[k] < 0.001:
			continue
		_from[k] = _at[k]
		_speeds[k].y -= config.fall_gravity * step
		_at[k] += _speeds[k] * step
		var spin: Vector3 = _spins[k] * step
		_turns[k] = (Quaternion.from_euler(spin) * _turns[k]).normalized()
		var floor_at: float = _ground(_at[k]) + _sizes[k]
		if _at[k].y < floor_at:
			_at[k].y = floor_at
			_speeds[k] = Vector3(_speeds[k].x * 0.55, absf(_speeds[k].y) * config.fall_bounce, _speeds[k].z * 0.55)
			_spins[k] *= 0.5


# Verso la mano, facendosi piccolo: gira attorno al domatore, parte piano e arriva di colpo.
func _fly_home(k: int, since: float) -> void:
	var u: float = clampf(since / _fold.fold_seconds, 0.0, 1.0)
	var hand: Vector3 = lantern_at - global_position
	var side: Vector3 = Vector3.UP.cross(hand - _from[k]).normalized()
	_at[k] = _from[k].lerp(hand, u * u) + (Vector3.UP * 0.35 + side * 0.45) * sin(PI * u)
	_turns[k] = (Quaternion.from_euler(_spins[k] * 0.012) * _turns[k]).normalized()
	_grown[k] = lerpf(1.0, _fold.fold_size, u)
	if u >= 1.0:
		_grown[k] = 0.0001
		var plate: int = _plate[k]
		_plate[k] = -1
		_at[k] = Vector3.DOWN * 50.0
		plate_arrived.emit(plate)


func _ground(at: Vector3) -> float:
	if _terrain == null:
		return 0.0
	return _terrain.height_at(Vector2(global_position.x + at.x, global_position.z + at.z)) - global_position.y


# Il posto del pezzo sulla bestia com'è adesso, contato da qui.
func _place_on_bard(k: int) -> Transform3D:
	var body: Skeleton3D = _bard.skeleton()
	return Transform3D(Basis.IDENTITY, -global_position) * body.global_transform * body.get_bone_global_pose(_bones[k]) * _binds[k]


func _put() -> void:
	for k: int in _centers.size():
		_loose.set_bone_pose_rotation(k, _turns[k])
		_loose.set_bone_pose_scale(k, Vector3.ONE * _grown[k])
		_loose.set_bone_pose_position(k, _at[k] - _turns[k] * (_centers[k] * _grown[k]))


# Divide il ferro nei suoi pezzi: i triangoli che si toccano. La coperta, che si piega, vola rigida.
static func _cut(armor: MeshInstance3D, body: Skeleton3D) -> void:
	var arrays: Array = armor.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var amounts: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each: int = joints.size() / points.size()
	var same: Dictionary[Vector3i, int] = {}
	var parent: PackedInt32Array = PackedInt32Array()
	parent.resize(points.size())
	for i: int in points.size():
		var key: Vector3i = Vector3i((points[i] * 10000.0).round())
		parent[i] = same.get_or_add(key, i)
	for t: int in range(0, corners.size(), 3):
		var root: int = _root(parent, corners[t])
		parent[_root(parent, corners[t + 1])] = root
		parent[_root(parent, corners[t + 2])] = root
	# I pezzi: quanti triangoli, su quale osso, se è rigido.
	var sizes: Dictionary[int, int] = {}
	var joint_of: Dictionary[int, int] = {}
	var held: Dictionary[int, Dictionary] = {}
	var low: Dictionary[int, Vector3] = {}
	var high: Dictionary[int, Vector3] = {}
	for t: int in range(0, corners.size(), 3):
		var root: int = _root(parent, corners[t])
		sizes[root] = sizes.get(root, 0) + 1
	for i: int in points.size():
		var root: int = _root(parent, i)
		var best: int = 0
		for q: int in each:
			if amounts[i * each + q] > amounts[i * each + best]:
				best = q
		var joint: int = joints[i * each + best]
		var tally: Dictionary = held.get_or_add(root, {})
		tally[joint] = tally.get(joint, 0) + 1
		if not joint_of.has(root) or tally[joint] > tally[joint_of[root]]:
			joint_of[root] = joint
		low[root] = (low.get(root, points[i]) as Vector3).min(points[i])
		high[root] = (high.get(root, points[i]) as Vector3).max(points[i])
	# Le redini, tese fra tante ossa e senza un osso che le tenga: rigide sembrerebbero fil di ferro. Tornano alla fine.
	var loose: Dictionary[int, bool] = {}
	for root: int in held:
		var all: int = 0
		for joint: int in held[root]:
			all += held[root][joint]
		if held[root][joint_of[root]] < all * LOOSE:
			loose[root] = true
	var big: Array = sizes.keys().filter(func(root: int) -> bool: return sizes[root] > SMALL and not loose.has(root))
	var piece_of: Dictionary[int, int] = {}
	for k: int in big.size():
		piece_of[big[k]] = k
		_centers.append((low[big[k]] + high[big[k]]) * 0.5)
	for root: int in sizes:
		if piece_of.has(root) or loose.has(root):
			continue
		var nearest: int = -1
		for k: int in big.size():
			if joint_of[big[k]] == joint_of[root] and (nearest < 0 or _centers[k].distance_to(low[root]) < _centers[nearest].distance_to(low[root])):
				nearest = k
		if nearest >= 0:
			piece_of[root] = nearest
	for k: int in big.size():
		var joint: int = joint_of[big[k]]
		var bone: int = armor.skin.get_bind_bone(joint)
		if bone < 0:
			bone = body.find_bone(armor.skin.get_bind_name(joint))
		_bones.append(bone)
		_binds.append(armor.skin.get_bind_pose(joint))
		var id: String = body.get_bone_name(bone)
		_build_at.append(BUILD_AT.get(id, BUILD_AT.get(id.right(1), 0.5)))
		_undo_at.append(UNDO_AT.get(id, UNDO_AT.get(id.right(1), 0.5)))
		var size: Vector3 = high[big[k]] - low[big[k]]
		_sizes.append(minf(size.x, minf(size.y, size.z)) * 0.4)
	var kept: PackedInt32Array = PackedInt32Array()
	for t: int in range(0, corners.size(), 3):
		if piece_of.has(_root(parent, corners[t])):
			kept.append_array(corners.slice(t, t + 3))
	var new_joints: PackedInt32Array = PackedInt32Array()
	var new_amounts: PackedFloat32Array = PackedFloat32Array()
	new_joints.resize(points.size() * 4)
	new_amounts.resize(points.size() * 4)
	for i: int in points.size():
		new_joints[i * 4] = piece_of.get(_root(parent, i), 0)
		new_amounts[i * 4] = 1.0
	var made: Array = []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	made[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
	made[Mesh.ARRAY_BONES] = new_joints
	made[Mesh.ARRAY_WEIGHTS] = new_amounts
	made[Mesh.ARRAY_INDEX] = kept
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i

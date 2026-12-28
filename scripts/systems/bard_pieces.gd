class_name BardPieces
extends Node3D
## I finimenti della Bardatura smontati: ogni piastra di art/bard/armor.glb per conto suo (passo BD4). Si alzano da terra
## attorno al domatore (rise), si chiudono sulla bestia una dopo l'altra, la testiera per ultima (close), o cadono,
## rimbalzano e spariscono (fall). È un disegno solo: lo stesso ferro, ma con un osso per pezzo.
## Cadendo, qualcuno invece vola in mano al domatore e si fa piccolo: diventa una piastra della lanterna (TamerLantern); e
## salendo riparte da lì.
## Sta dove sta il domatore, coi piedi a terra: i pezzi che si alzano e si chiudono vanno con lui. Va col tempo del gioco.
## Numeri: BardModelConfig, "La trasformazione".

## I pezzi sono al loro posto: da qui si vede il ferro vero.
signal closed
## Questa piastra della lanterna è arrivata nella mano del domatore.
signal plate_arrived(plate: int)

enum State { IDLE, RISE, CLOSE, FALL }

## Un pezzo più piccolo di così (triangoli) va attaccato al più vicino: borchie, bordi, spuntoni.
const SMALL: int = 36
## Fino a quanto sono sparsi attorno a lui (unità).
const RING: Vector2 = Vector2(0.95, 1.55)
const GOLDEN: float = 2.39996
## In che ordine si chiudono: dagli zoccoli alla testa.
const ORDER: Dictionary[String, float] = {"h": 0.0, "c": 0.12, "b": 0.22, "a": 0.32, "hips": 0.42, "spine": 0.5, "chest": 0.52, "saddle": 0.6, "neck0": 0.72, "neck1": 0.8, "neck2": 0.88, "head": 1.0, "earL": 1.0, "earR": 1.0}

# Il ferro tagliato, uguale per tutti.
static var _mesh: ArrayMesh
static var _centers: PackedVector3Array = PackedVector3Array()
static var _bones: PackedInt32Array = PackedInt32Array()
static var _binds: Array[Transform3D] = []
static var _ranks: PackedFloat32Array = PackedFloat32Array()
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
	stop()


func count() -> int:
	return _centers.size()


func age() -> float:
	return _age


func stop() -> void:
	state = State.IDLE
	visible = false


## Si alzano da terra attorno a lui: in tanti secondi sono in aria, e lì girano piano finché non si chiama close.
## Con plates sopra zero, tanti partono dalla lanterna, che si apre.
func rise(seconds: float, plates: int = 0) -> void:
	_begin(State.RISE, maxf(seconds, 0.001))
	_choose(plates)
	for k: int in _centers.size():
		_from_turns[k] = Quaternion.from_euler(Vector3(randf_range(-0.5, 0.5) + PI * 0.5, randf() * TAU, 0.0))
		_spins[k] = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 1.7
	_float()
	_put()


## Da dove sono corrono al loro posto sulla bestia.
func close(seconds: float) -> void:
	_from = _at.duplicate()
	_from_turns = _turns.duplicate()
	_begin(State.CLOSE, seconds)


## Cadono: dalla bestia se erano al loro posto, se no da dove sono. push = quanto andava veloce lei (o dove li si lancia).
## Con plates sopra zero, tanti diventano la lanterna.
func fall(push: Vector3, plates: int = 0) -> void:
	if state == State.IDLE:
		for k: int in _centers.size():
			var place: Transform3D = _place_on_bard(k)
			_at[k] = place * _centers[k]
			_turns[k] = place.basis.get_rotation_quaternion()
	_begin(State.FALL, config.fall_seconds + config.fall_fade)
	_choose(plates)
	for k: int in _centers.size():
		var out: Vector3 = Vector3(_at[k].x, 0.0, _at[k].z).normalized()
		_speeds[k] = push * randf_range(0.45, 1.0) + out * randf_range(0.5, 1.9) + Vector3.UP * randf_range(0.6, 2.8)
		_spins[k] = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 11.0


## La lanterna non serve più: chi ci stava volando cade con gli altri.
func let_go() -> void:
	_plate.fill(-1)


# Presi un po' dappertutto, dagli zoccoli alla testa.
func _choose(plates: int) -> void:
	_plate.fill(-1)
	for n: int in plates:
		_plate[n * _centers.size() / plates] = n


## Un passo del tempo del gioco.
func advance(step: float) -> void:
	if state == State.IDLE or step <= 0.0:
		return
	_age += step
	match state:
		State.RISE:
			_float()
		State.CLOSE:
			if _age >= _seconds:
				stop()
				closed.emit()
				return
			_go_home()
		State.FALL:
			if _age >= _seconds:
				stop()
				return
			_drop(step)
			_paint.set_shader_parameter(&"faded", clampf((_age - config.fall_seconds) / config.fall_fade, 0.0, 1.0))
			_shade.set_shader_parameter(&"gone", clampf((_age - config.fall_seconds) / config.fall_fade, 0.0, 1.0))
	_put()


func _begin(next: State, seconds: float) -> void:
	state = next
	_age = 0.0
	_seconds = seconds
	visible = true
	_grown.fill(1.0)
	_paint.set_shader_parameter(&"faded", 0.0)
	_shade.set_shader_parameter(&"gone", 0.0)


func _float() -> void:
	var up: float = clampf(_age / _seconds, 0.0, 1.0)
	up = up * up * (3.0 - 2.0 * up)
	for k: int in _centers.size():
		var angle: float = k * GOLDEN + _age * 1.3
		var far: float = lerpf(RING.y, RING.x, up) * (0.8 + 0.4 * fposmod(k * 0.618, 1.0))
		# Chi sta in alto sulla bestia si alza di più.
		_at[k] = Vector3(sin(angle) * far, lerpf(-0.12, 0.25 + _ranks[k] * 1.15 + 0.06 * sin(_age * 7.0 + k), up), cos(angle) * far)
		_turns[k] = (Quaternion.from_euler(_spins[k] * _age) * _from_turns[k]).normalized()
		if _plate[k] >= 0:
			_at[k] = (lantern_at - global_position).lerp(_at[k], up)
			_grown[k] = lerpf(_fold.fold_size, 1.0, up)


func _go_home() -> void:
	for k: int in _centers.size():
		# Ognuno parte a suo tempo e arriva di colpo.
		var late: float = _ranks[k] * 0.5
		var u: float = clampf((_age / _seconds - late) / (1.0 - 0.5), 0.0, 1.0)
		var place: Transform3D = _place_on_bard(k)
		_at[k] = _from[k].lerp(place * _centers[k], u * u * u)
		_turns[k] = _from_turns[k].slerp(place.basis.get_rotation_quaternion(), u * u)


func _drop(step: float) -> void:
	for k: int in _centers.size():
		if _plate[k] >= 0 and _age >= _fold.fold_after + _plate[k] * _fold.fold_step:
			_fly_home(k)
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


# Verso la mano, facendosi piccolo: parte piano e arriva di colpo.
func _fly_home(k: int) -> void:
	var u: float = clampf((_age - _fold.fold_after - _plate[k] * _fold.fold_step) / _fold.fold_seconds, 0.0, 1.0)
	_at[k] = _from[k].lerp(lantern_at - global_position, u * u) + Vector3.UP * sin(PI * u) * 0.3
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


# Divide il ferro nei suoi pezzi: i triangoli che si toccano. Quello che si piega (la coperta, le redini) qui non c'è:
# compare quando il ferro è chiuso.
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
	var soft: Dictionary[int, bool] = {}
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
		if joint_of.has(root) and joint_of[root] != joint:
			soft[root] = true
		joint_of[root] = joint
		low[root] = (low.get(root, points[i]) as Vector3).min(points[i])
		high[root] = (high.get(root, points[i]) as Vector3).max(points[i])
	var big: Array = sizes.keys().filter(func(root: int) -> bool: return sizes[root] > SMALL and not soft.has(root))
	var piece_of: Dictionary[int, int] = {}
	for k: int in big.size():
		piece_of[big[k]] = k
		_centers.append((low[big[k]] + high[big[k]]) * 0.5)
	for root: int in sizes:
		if piece_of.has(root) or soft.has(root):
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
		_ranks.append(ORDER.get(id, ORDER.get(id.right(1), 0.5)))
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

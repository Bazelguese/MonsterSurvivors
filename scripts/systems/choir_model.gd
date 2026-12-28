class_name ChoirModel
extends Node3D
## Il Coro, il boss fatto di maschere (tools/choir_model.py sforna stoffa e maschere in art/choir/). La
## stoffa ha le ossa in fila lungo una strada; le maschere sono sei calchi dello stesso volto, ripetuti,
## ognuna col suo posto, la sua bocca, il suo colore e, sul corpo, una mano che la regge da dietro: il
## braccio esce da uno strappo della stoffa, e di chi sia non si vede mai. Le facce scivolano sulla stoffa per restare dalla parte di chi
## guarda (see_from) e guardano dove si dice (watch): una sola arriva sempre in ritardo.
## Il volto grande è la loro stessa faccia, enorme (data/config/choir_face.tres): stanno sul suo rilievo, in
## luce o in ombra, davanti a un cappuccio solo; chi si volta lascia il buio, e così cambia espressione.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/choir_model.tres.

enum Form { BODY, FACE }
enum Look { CALM, GAPE, SMILE }

@export var config: ChoirModelConfig
@export var sheath_scene: PackedScene
@export var sheath_cloth: Texture2D
## Le sei maschere: near_0..5 per il corpo, far_0..5 (più povere) per il volto grande.
@export var mask_scene: PackedScene
@export var mask_cloth: Texture2D
@export var face: ChoirFaceData
@export var shroud_scene: PackedScene
@export var shroud_cloth: Texture2D
@export var body_shader: Shader
@export var mask_shader: Shader
@export var shadow_shader: Shader

const DYED: int = 3
## Ogni quanti secondi si ricorda dove guardavano: serve a quella in ritardo.
const MEMORY_STEP: float = 0.05
## Mezza larghezza e mezza altezza di una maschera a grandezza 1 (tools/choir_model.py), e in quanti punti
## si guarda la stoffa per starne fuori.
const HALF: Vector2 = Vector2(0.37, 0.5)
## Quante espressioni ci sono, e in che ordine si danno (mai due uguali vicine).
const KINDS: int = 6
## L'espressione delle due pupille.
const PUPIL: int = 0
## Da qui in su la trasparenza del colore dice che la maschera è tinta (il resto è il gomito).
const TINTED: float = 2.0
## I versi del gomito fra cui sceglie un braccio (radianti da come cadrebbe).
const SWINGS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, 3.0]
## Da che parte sta la mano di ogni espressione (GRIPS in tools/choir_faces.py).
const GRIPS: Array[float] = [1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
const ORDER: Array[int] = [0, 1, 4, 2, 5, 0, 3, 4, 1, 0, 2, 5]
## Da questo numero in su, nel secondo tessuto, un punto è della mano o del braccio (tools/choir_faces.py).
const LIMB_FROM: float = 50.0
const SQUARE: float = 3.0
const STUFF: int = 46
const PUSHES: int = 10
const STEADY: float = 0.02
## Quante volte si riprova a mettere una maschera fuori dalla stoffa e davanti alle altre.
const ROUNDS: int = 6
const RIM: Array[Vector3] = [Vector3(0.36, 0.1, 0.0), Vector3(-0.36, 0.1, 0.0), Vector3(0.33, 0.31, 0.0), Vector3(-0.33, 0.31, 0.0), Vector3(0.25, -0.29, 0.0), Vector3(-0.25, -0.29, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, -0.5, 0.0)]

var form: Form = Form.BODY
var expression: Look = Look.CALM

var _sheath: MeshInstance3D
## Dove sta ogni maschera adesso, nel suo spazio (il MultiMesh, senza schermo, non lo ricorda).
var _places: Array[Transform3D] = []
## La stoffa dietro il volto grande.
var _shroud: MeshInstance3D
var _bones: Skeleton3D
## Un disegno solo per ogni espressione, e le sue due forme: da vicino e nel volto grande.
var _crowds: Array[MultiMesh] = []
var _near: Array[Mesh] = []
var _far: Array[Mesh] = []
## Per ogni maschera: che espressione ha e quale è fra le sue; e quante se ne vedono adesso.
var _kinds: PackedInt32Array = PackedInt32Array()
var _ranks: PackedInt32Array = PackedInt32Array()
var _visible: int = 0
var _materials: Array[ShaderMaterial] = []
var _shadows: Array[ShaderMaterial] = []
## Per ogni maschera sul corpo: parte della strada, gradi dal davanti.
var _seats: PackedVector2Array = PackedVector2Array()
## Per ogni maschera del volto quale posto ha (le prime sono quelle del corpo; le ultime due sono le
## pupille, che non hanno un posto fisso).
var _cells: PackedInt32Array = PackedInt32Array()
## Dove sta (di lato, in alto), quanto è avanti, quanto è in luce e verso dove è voltata la pelle sotto ognuna, adesso.
var _spots: PackedVector2Array = PackedVector2Array()
var _deep: PackedFloat32Array = PackedFloat32Array()
var _lit: PackedFloat32Array = PackedFloat32Array()
var _skin: PackedVector3Array = PackedVector3Array()
var _crooked: PackedFloat32Array = PackedFloat32Array()
## Verso dove sta girata sulla stoffa ognuna (radianti), e il volto.
var _yaws: PackedFloat32Array = PackedFloat32Array()
var _face_yaw: float = 0.0
## Quanto in alto sta chi guarda (l'altezza su uno).
var _rise: float = 0.0
## Di quanto ognuna si scosta in avanti per non bucare la vicina o la stoffa.
var _offs: PackedVector3Array = PackedVector3Array()
## Da che parte della stoffa sta ognuna.
var _outs: PackedVector3Array = PackedVector3Array()
## Dove sta il gomito di ognuna adesso e dove sta andando (radianti), e a chi tocca ripensarci.
var _swings: PackedFloat32Array = PackedFloat32Array()
var _swing_goals: PackedFloat32Array = PackedFloat32Array()
var _thinking: int = 0
## Quanto mostra la faccia ognuna nel volto grande (0 = schiena, 1 = faccia).
var _shown: PackedFloat32Array = PackedFloat32Array()
var _eye: Vector3 = Vector3(0.0, 3.0, 10.0)
var _watched: Vector3 = Vector3.ZERO
var _watches_viewer: bool = true
## Dove guardano adesso, e dove guardavano prima (dal più recente).
var _aim: Vector3 = Vector3(0.0, 3.0, 10.0)
var _past: PackedVector3Array = PackedVector3Array()
var _memory: float = 0.0
var _open: float = 0.0
var _mark: Color = Color.WHITE
var _marked: bool = false
var _seconds: float = 0.0
var _sim_speed: float = 1.0
var _way: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	_lay_out()
	var body: Node3D = sheath_scene.instantiate() as Node3D
	add_child(body)
	_bones = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_sheath = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_sheath.material_override = _dress(body_shader, sheath_cloth)
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le ossa la portano lontano da dov'è nata: senza margine sparirebbe ai bordi dello schermo.
	_sheath.extra_cull_margin = 20.0
	var one: Node = mask_scene.instantiate()
	var dress: ShaderMaterial = _dress(mask_shader, mask_cloth)
	dress.set_shader_parameter(&"tint", config.tint)
	for what: StringName in [&"arm_wrist", &"arm_length", &"arm_bend", &"arm_low"]:
		dress.set_shader_parameter(what, config.get(what))
		(dress.next_pass as ShaderMaterial).set_shader_parameter(what, config.get(what))
	for kind: int in KINDS:
		_near.append((one.find_child("near_%d" % kind, true, false) as MeshInstance3D).mesh)
		_far.append((one.find_child("far_%d" % kind, true, false) as MeshInstance3D).mesh)
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = _near[kind]
		many.instance_count = _kinds.count(kind)
		many.custom_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 7.0, 12.0))
		_crowds.append(many)
		var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
		crowd.multimesh = many
		crowd.material_override = dress
		crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(crowd)
	one.free()
	var back: Node = shroud_scene.instantiate()
	add_child(back)
	_shroud = back.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_shroud.material_override = _dress(body_shader, shroud_cloth)
	_shroud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * config.size
	set_form(form)


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da dove lo si guarda, nel mondo: le maschere restano da quella parte.
func see_from(eye: Vector3) -> void:
	_eye = to_local(eye)


## Guardano questo punto del mondo, tutte insieme tranne una.
func watch(point: Vector3) -> void:
	_watched = to_local(point)
	_watches_viewer = false


## Guardano chi lo guarda.
func watch_viewer() -> void:
	_watches_viewer = true


## Quanto cantano, da 0 (zitte) a 1 (spalancate).
func open_mouths(amount: float) -> void:
	_open = clampf(amount, 0.0, 1.0)


## Una maschera sola prende questo colore (l'enigma); unmark la fa tornare come le altre.
func mark(color: Color) -> void:
	_mark = color
	_marked = true


func unmark() -> void:
	_marked = false


## Si rimette fermo, già voltato verso chi guarda.
func reset() -> void:
	_aim = _eye if _watches_viewer else _watched
	_past.fill(_aim)
	_yaws.fill(atan2(_eye.x, _eye.z))
	_face_yaw = atan2(_eye.x, _eye.z)
	_rise = _eye_rise()
	_ease_face(INF)
	_pose(INF)


## Cambia forma di colpo: il corpo col collo, o il volto grande con la stoffa vuota sotto.
func set_form(which: Form) -> void:
	form = which
	_visible = _cells.size() if form == Form.FACE else _seats.size()
	for kind: int in KINDS:
		_crowds[kind].mesh = (_far if form == Form.FACE else _near)[kind]
		_crowds[kind].visible_instance_count = _kinds.slice(0, _visible).count(kind)
	_shroud.visible = form == Form.FACE
	reset()


## Il volto cambia espressione: si voltano solo le maschere che servono.
func set_expression(which: Look) -> void:
	expression = which


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_seconds += seconds
	var goal: Vector3 = _eye if _watches_viewer else _watched
	_aim = goal + (_aim - goal) * exp(-3.0 * seconds / config.turn_seconds)
	_memory += seconds
	while _memory >= MEMORY_STEP:
		_memory -= MEMORY_STEP
		for i: int in range(_past.size() - 1, 0, -1):
			_past[i] = _past[i - 1]
		_past[0] = _aim
	var side: float = atan2(_eye.x, _eye.z)
	for i: int in _seats.size():
		_yaws[i] = lerp_angle(_yaws[i], side, 1.0 - exp(-seconds * lerpf(config.slide_tail, config.slide_top, _seats[i].x)))
	_rise = lerpf(_rise, _eye_rise(), 1.0 - exp(-seconds * config.slide_top))
	_face_yaw = lerp_angle(_face_yaw, side, 1.0 - exp(-seconds * config.face_turn))
	if form == Form.FACE:
		_ease_face(seconds)
	_pose(seconds)


## Gli occhi del boss, nel mondo: quelli della maschera in cima, o i due grandi del volto.
func eyes() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		if form == Form.FACE:
			out.append(to_global(_places[_places.size() - (2 if side < 0.0 else 1)].origin))
		else:
			out.append(to_global(_places[0] * Vector3(side * 0.152, 0.085, 0.1)))
	return out


## Quante maschere si vedono adesso.
func masks_shown() -> int:
	return _visible


## Dove sta una maschera, nel suo spazio.
func mask_place(i: int) -> Transform3D:
	return _places[i]


## La forma di una maschera adesso, con mano e braccio.
func mask_mesh(i: int) -> Mesh:
	return _crowds[_kinds[i]].mesh


func faces_shown(i: int) -> float:
	return _shown[i]


## Un punto della strada del corpo adesso (0 = coda, 1 = cima), nel suo spazio, e quanto è grosso lì.
func spine_at(part: float) -> Vector3:
	return _along(_way, part)


func girth_at(part: float) -> float:
	var out: float = config.girth[0].y
	for i: int in range(1, config.girth.size()):
		if part >= config.girth[i - 1].x:
			out = remap(minf(part, config.girth[i].x), config.girth[i - 1].x, config.girth[i].x, config.girth[i - 1].y, config.girth[i].y)
	return out


## Quanti triangoli si disegnano, ombra esclusa.
func triangles() -> int:
	var out: int = _count(_sheath.mesh) + (_count(_shroud.mesh) if form == Form.FACE else 0)
	for many: MultiMesh in _crowds:
		out += _count(many.mesh) * many.visible_instance_count
	return out


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	for shadow: ShaderMaterial in _shadows:
		TerrainData.teach(terrain, shadow)


## Un numero degli shader del corpo (paint) o dell'ombra (shade).
func paint(what: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	for shadow: ShaderMaterial in _shadows:
		shadow.set_shader_parameter(what, value)


func _count(mesh: Mesh) -> int:
	var out: int = 0
	for surface: int in mesh.get_surface_count():
		out += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return out


func _dress(shader: Shader, cloth: Texture2D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"cloth", cloth)
	for what: StringName in [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"moon_direction", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]:
		material.set_shader_parameter(what, config.get(what))
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = shadow_shader
	shadow.set_shader_parameter(&"shadow_reach", config.shadow_reach)
	shadow.set_shader_parameter(&"shadow_color", config.shadow_color)
	shadow.set_shader_parameter(&"ground_height", config.shadow_lift)
	TerrainData.teach(null, shadow)
	material.next_pass = shadow
	_materials.append(material)
	_shadows.append(shadow)
	return material


# Chi sta dove, sempre uguale: i posti sul corpo e quelli nel volto grande.
func _lay_out() -> void:
	for i: int in config.neck_count:
		_seats.append(Vector2(config.neck_from - config.neck_step * i, config.neck_degrees[i % config.neck_degrees.size()]))
	for i: int in config.coil_count:
		_seats.append(Vector2(config.coil_from - config.coil_step * i, config.coil_degrees[i % config.coil_degrees.size()]))
	for i: int in face.count:
		_cells.append(i)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	for i: int in range(_cells.size() - 1, 0, -1):
		_swap_cells(i, rng.randi_range(0, i))
	# Quella in ritardo finisce in mezzo al volto: è l'ultima a voltarsi.
	var middle: int = 0
	for i: int in _cells.size():
		if face.cells[_cells[i]].length() < face.cells[_cells[middle]].length():
			middle = i
	_swap_cells(config.late, middle)
	_cells.append_array(PackedInt32Array([-1, -1]))
	for i: int in _cells.size():
		_crooked.append(deg_to_rad(clampf(rng.randfn(0.0, config.crooked), -2.0 * config.crooked, 2.0 * config.crooked)))
	var seen: PackedInt32Array = PackedInt32Array()
	seen.resize(KINDS)
	for i: int in _cells.size():
		var kind: int = ORDER[i % ORDER.size()] if i < _seats.size() else rng.randi_range(0, KINDS - 1)
		if _cells[i] < 0:
			kind = PUPIL
		_kinds.append(kind)
		_ranks.append(seen[kind])
		seen[kind] += 1
	_yaws.resize(_seats.size())
	_offs.resize(_seats.size())
	_outs.resize(_seats.size())
	_swings.resize(_seats.size())
	_swing_goals.resize(_seats.size())
	_shown.resize(_cells.size())
	_spots.resize(_cells.size())
	_deep.resize(_cells.size())
	_lit.resize(_cells.size())
	_skin.resize(_cells.size())
	_places.resize(_cells.size())
	_past.resize(ceili(config.late_seconds / MEMORY_STEP))


func _swap_cells(a: int, b: int) -> void:
	var kept: int = _cells[a]
	_cells[a] = _cells[b]
	_cells[b] = kept


# seconds = quanto è passato: le maschere si scostano piano (INF = subito al loro posto).
func _pose(seconds: float) -> void:
	_find_way()
	_pose_sheath()
	if form == Form.BODY:
		for i: int in _seats.size():
			_places[i] = _on_body(i, _goal_of(i))
		_stack(seconds)
		_swing_arms(seconds)
	for i: int in _visible:
		if form == Form.FACE:
			_places[i] = _on_face(i, _goal_of(i))
		# Trasparenza a zero: il colore è solo quanta luce prende.
		var light: float = lerpf(config.coil_light, 1.0, _seats[i].x) if form == Form.BODY else 1.0
		var dye: Color = Color(light, light, light, 0.0)
		var gaze: float = 1.0
		if form == Form.FACE and _cells[i] < 0:
			dye = Color(config.pupil_color, TINTED)
		elif form == Form.FACE:
			dye = Color(config.face_shadow.lerp(config.face_light, _lit[i]), 0.0)
			gaze = config.face_eyes
		if _marked and i == DYED:
			dye = Color(_mark, TINTED)
		# Bocca e occhi stanno in un numero solo: la parte intera è la bocca in 64 passi, il resto gli occhi.
		var root: Vector3 = _root_of(i) if form == Form.BODY else Vector3.ZERO
		var many: MultiMesh = _crowds[_kinds[i]]
		many.set_instance_transform(_ranks[i], _places[i])
		if form == Form.BODY:
			dye.a += fposmod(_swings[i] / TAU + 0.5, 1.0)
		many.set_instance_color(_ranks[i], dye)
		many.set_instance_custom_data(_ranks[i], Color(roundf(_open * 64.0) + 0.5 * gaze, root.x, root.y, root.z))
	_shroud.transform = Transform3D(Basis(Vector3.UP, _face_yaw).scaled(Vector3.ONE * config.face_height), config.face_center)
	for material: ShaderMaterial in _materials + _shadows:
		material.set_shader_parameter(&"ground", global_position.y)


# La strada del corpo adesso: striscia sul posto e la cima ondeggia. Vuoto, sta fermo.
func _find_way() -> void:
	if form == Form.FACE:
		_way = config.fallen
		return
	_way = config.spine.duplicate()
	var last: int = _way.size() - 1
	for i: int in _way.size():
		_way[i] += Vector3(sin(_seconds * 1.3 - i * 0.9), 0.0, 0.7 * cos(_seconds * 1.1 - i * 0.8)) * config.crawl
		var high: float = pow(maxf(float(i) / last - 0.6, 0.0) / 0.4, 2.0)
		_way[i] += Vector3(sin(_seconds * 0.9), 0.16 * cos(_seconds * 0.63), 0.33 * cos(_seconds * 0.63)) * config.sway * high


func _pose_sheath() -> void:
	var count: int = _bones.get_bone_count()
	var across: Vector3 = Vector3.RIGHT
	var flat: float = config.fallen_flat if form == Form.FACE else 1.0
	for i: int in count:
		var part: float = float(i) / (count - 1)
		var way: Vector3 = _heading(part)
		across = (across - way * across.dot(way)).normalized()
		if form == Form.FACE:
			across = Vector3.UP.cross(way).normalized()
		var swell: float = 1.0 + (config.breath * sin(_seconds * config.breath_speed - part * 14.0) if form == Form.BODY else 0.0)
		var turn: Basis = Basis(across * swell, way.cross(across) * swell * flat, way)
		_bones.set_bone_pose(i, Transform3D(turn, _along(_way, part)))


func _along(keys: PackedVector3Array, part: float) -> Vector3:
	var x: float = clampf(part, 0.0, 1.0) * (keys.size() - 1)
	var i: int = mini(int(x), keys.size() - 2)
	return keys[i].cubic_interpolate(keys[i + 1], keys[maxi(i - 1, 0)], keys[mini(i + 2, keys.size() - 1)], x - i)


func _heading(part: float) -> Vector3:
	return (_along(_way, minf(part + 0.02, 1.0)) - _along(_way, maxf(part - 0.02, 0.0))).normalized()


func _goal_of(i: int) -> Vector3:
	return _past[_past.size() - 1] if i == config.late else _aim


func _eye_rise() -> float:
	return (_eye - _along(config.spine, 0.7)).normalized().y


# Sulla stoffa, dalla parte di chi guarda, e voltata verso goal.
func _on_body(i: int, goal: Vector3) -> Transform3D:
	var seat: Vector2 = _seats[i]
	var spot: Vector3 = _along(_way, seat.x)
	var way: Vector3 = _heading(seat.x)
	var flat: float = sqrt(maxf(1.0 - _rise * _rise, 0.01))
	var out: Vector3 = Vector3(sin(_yaws[i]) * flat, _rise + 0.12, cos(_yaws[i]) * flat)
	out = (out - way * out.dot(way)).normalized().rotated(way, deg_to_rad(seat.y))
	_outs[i] = out
	var at: Vector3 = spot + out * (girth_at(seat.x) + config.gap * (1.0 + config.gap_wild * sin(i * 2.4)))
	at.y = maxf(at.y, config.lowest)
	return Transform3D(_facing(at, goal, _crooked[i] + 0.03 * sin(_seconds * 1.1 + i * 2.0)).scaled_local(Vector3.ONE * config.mask_size), at)


# Da dove esce il braccio che regge una maschera, nel suo spazio: appena dentro la stoffa, un po' più giù.
func _root_of(i: int) -> Vector3:
	var part: float = maxf(_seats[i].x - config.arm_back, 0.0)
	return _places[i].affine_inverse() * (_along(_way, part) + _outs[i] * girth_at(part) * config.arm_root)


## Il braccio che regge una maschera sul corpo, nello spazio del modello: polso, gomito, spalla. Gli stessi
## conti di shaders/choir_arm.gdshaderinc.
func arm_of(i: int) -> PackedVector3Array:
	return _arm(i, _swings[i])


func _arm(i: int, swing: float) -> PackedVector3Array:
	var place: Transform3D = _places[i]
	var side: float = GRIPS[_kinds[i]]
	var root: Vector3 = _root_of(i)
	var wrist: Vector3 = config.arm_wrist * Vector3(side, 1.0, 1.0)
	var whole: Vector3 = root - wrist
	var reach: float = maxf(whole.length(), 0.01)
	var axis: Vector3 = whole / reach
	var down: Vector3 = (place.basis.transposed() * Vector3.DOWN).normalized()
	var high: float = place.origin.y * config.size
	var bend: Vector3 = (-down).lerp(down, smoothstep(config.arm_low.x, config.arm_low.y, high)) + Vector3(config.arm_bend.x * side, 0.0, config.arm_bend.y)
	bend = (bend - axis * bend.dot(axis)).normalized().rotated(axis, swing)
	var longer: float = maxf(config.arm_length, reach * 1.02)
	var elbow: Vector3 = wrist + whole * 0.5 + bend * 0.5 * sqrt(longer * longer - reach * reach)
	return PackedVector3Array([place * wrist, place * elbow, place * root])


# Ogni braccio cerca dove mettere il gomito per girare attorno alle altre facce: pochi per volta, e piano.
func _swing_arms(seconds: float) -> void:
	var all: bool = seconds == INF
	for k: int in (_seats.size() if all else config.arm_thinks):
		var i: int = _thinking
		_thinking = (_thinking + 1) % _seats.size()
		var best: float = INF
		for swing: float in SWINGS:
			# A parità resta dov'è, o dove cadrebbe da solo.
			var cost: float = _arm_cost(i, swing) + 0.04 * absf(swing) + (0.12 if absf(angle_difference(swing, _swing_goals[i])) > 0.1 and not all else 0.0)
			if cost < best:
				best = cost
				_swing_goals[i] = swing
	for i: int in _seats.size():
		_swings[i] = _swing_goals[i] if all else lerp_angle(_swings[i], _swing_goals[i], 1.0 - exp(-config.arm_speed * seconds))


# Quanto questo braccio, col gomito lì, passa vicino alle facce delle altre o finisce sotto terra.
func _arm_cost(i: int, swing: float) -> float:
	var arm: PackedVector3Array = _arm(i, swing)
	var clear: float = config.arm_clear * config.mask_size
	var cost: float = maxf(0.12 - arm[1].y, 0.0) * 20.0
	for j: int in _seats.size():
		if j == i:
			continue
		if _places[j].origin.distance_squared_to(arm[1]) > 2.2:
			continue
		# Una faccia è alta: due palle, una sulla fronte e una sul mento.
		for high: float in [0.2, -0.22]:
			var face: Vector3 = _places[j] * Vector3(0.0, high, 0.1)
			for bone: int in 2:
				var away: float = Geometry3D.get_closest_point_to_segment(face, arm[bone], arm[bone + 1]).distance_to(face)
				cost += maxf(1.0 - away / clear, 0.0) * 3.0
	return cost


# Dalla più lontana alla più vicina a chi guardano: ognuna si scosta in avanti finché non tocca né la
# stoffa né quelle che copre.
func _stack(seconds: float) -> void:
	var way: Vector3 = (_aim - _along(_way, 0.6)).normalized()
	var order: Array[int] = []
	for i: int in _seats.size():
		order.append(i)
	# A parità sta davanti chi è più in alto sul corpo: così due vicine non si scambiano di continuo.
	order.sort_custom(func(a: int, b: int) -> bool: return _places[a].origin.dot(way) - a * STEADY < _places[b].origin.dot(way) - b * STEADY)
	var cloth: PackedVector4Array = PackedVector4Array()
	for k: int in STUFF:
		var point: Vector3 = _along(_way, float(k) / (STUFF - 1))
		cloth.append(Vector4(point.x, point.y, point.z, girth_at(float(k) / (STUFF - 1)) + config.gap * 0.2))
	var wide: float = config.mask_size * HALF.x * 2.0
	var tall: float = config.mask_size * HALF.y * 2.0 * 1.06
	var blend: float = 1.0 - exp(-config.lift_speed * seconds)
	var settled: PackedInt32Array = PackedInt32Array()
	for i: int in order:
		# Dove andrebbe: fuori dalla stoffa, poi davanti a chi c'è già, e da capo finché vanno bene tutte e due.
		var place: Transform3D = _places[i]
		for again: int in ROUNDS:
			place.origin += _off_cloth(place, cloth)
			var lift: float = _over_others(place, settled, wide, tall)
			if lift == 0.0:
				break
			place.origin += place.basis.z.normalized() * lift
		_offs[i] = _offs[i].lerp((place.origin - _places[i].origin).limit_length(config.most_lift), blend)
		_places[i].origin += _offs[i]
		# Mentre si sposta può ancora sfiorare la stoffa: quella non la tocca mai.
		_places[i].origin += _off_cloth(_places[i], cloth)
		settled.append(i)


# Di quanto si alza, nel verso in cui guarda lei, per stare davanti a quelle già a posto che le stanno sotto.
func _over_others(place: Transform3D, settled: PackedInt32Array, wide: float, tall: float) -> float:
	var facing: Vector3 = place.basis.z.normalized()
	var lift: float = 0.0
	for j: int in settled:
		var apart: Vector3 = _places[j].origin - place.origin
		if apart.length_squared() > 1.2 * tall * tall:
			continue
		var deep: float = apart.dot(facing)
		var aside: Vector3 = apart - facing * deep
		var up: float = aside.y / maxf(sqrt(1.0 - facing.y * facing.y), 0.3)
		# Un ovale squadrato: la fronte è larga, e gli angoli di due vicine si toccano prima di un'ellisse.
		var over: float = 1.0 - pow(pow(sqrt(maxf(aside.length_squared() - up * up, 0.0)) / wide, SQUARE) + pow(absf(up) / tall, SQUARE), 1.0 / SQUARE)
		if over > 0.0:
			lift = maxf(lift, deep + config.tile * config.mask_size * sqrt(minf(over * 6.0, 1.0)))
	return lift


# Di quanto va spostata perché il suo contorno esca dalla stoffa, anche da quella di un'altra spira: via
# dal punto in cui è più dentro, qualche volta di seguito.
func _off_cloth(place: Transform3D, cloth: PackedVector4Array) -> Vector3:
	var moved: Vector3 = Vector3.ZERO
	var near: Array[Vector4] = []
	for ball: Vector4 in cloth:
		if place.origin.distance_squared_to(Vector3(ball.x, ball.y, ball.z)) < pow(ball.w + config.mask_size * 0.5 + 0.3, 2.0):
			near.append(ball)
	for again: int in PUSHES:
		var deepest: float = 0.0
		var push: Vector3 = Vector3.ZERO
		for point: Vector3 in RIM:
			var at: Vector3 = place * point + moved
			for ball: Vector4 in near:
				var from: Vector3 = at - Vector3(ball.x, ball.y, ball.z)
				var deep: float = ball.w - from.length()
				if deep > deepest:
					deepest = deep
					push = from.normalized() * deep
		if deepest == 0.0:
			break
		moved += push
		moved.y = maxf(moved.y, config.lowest - place.origin.y)
	return moved


# Al suo posto nel volto grande: la faccia verso goal (e un po' come la pelle lì sotto), o voltata.
func _on_face(i: int, goal: Vector3) -> Transform3D:
	var turned: Basis = Basis(Vector3.UP, _face_yaw)
	var spot: Vector2 = _pupil_spot(i) if _cells[i] < 0 else _spots[i]
	var at: Vector3 = config.face_center + turned * (Vector3(spot.x, spot.y, _deep[i]) * config.face_height)
	var way: Vector3 = (goal - at).normalized().lerp(turned * _skin[i], 0.0 if _cells[i] < 0 else config.face_follow)
	var back: float = PI * (1.0 - smoothstep(0.0, 1.0, _shown[i])) * (1.0 if i % 2 == 0 else -1.0)
	var size: float = face.size * config.face_height * (config.pupil_scale if _cells[i] < 0 else 1.0)
	return Transform3D((_facing(at, at + way, _crooked[i] * 0.6) * Basis(Vector3.UP, back)).scaled_local(Vector3.ONE * size), at)


# Le pupille vanno, dentro gli occhi, dalla parte di chi guardano.
func _pupil_spot(i: int) -> Vector2:
	var to: Vector3 = Basis(Vector3.UP, -_face_yaw) * (_aim - config.face_center)
	var moved: Vector2 = (Vector2(to.x, to.y) * 1.6 / maxf(to.length(), 0.01)).limit_length(1.0) * config.pupil_reach
	return Vector2(face.eye_at.x * (1.0 if i == _cells.size() - 1 else -1.0), face.eye_at.y) + moved


func _facing(from: Vector3, to: Vector3, roll: float) -> Basis:
	var way: Vector3 = (to - from).normalized()
	return Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -asin(clampf(way.y, -0.999, 0.999))) * Basis(Vector3.BACK, roll)


# Ogni maschera va verso l'espressione di adesso: chi si deve voltare si volta, e la pelle si muove.
func _ease_face(seconds: float) -> void:
	var turn: float = seconds / (config.turn_seconds * 2.0)
	var blend: float = 1.0 - exp(-3.0 * seconds / config.face_change)
	for i: int in _cells.size():
		if _cells[i] < 0:
			_shown[i] = 1.0
			_deep[i] = face.eye_depth + config.pupil_ahead
			_skin[i] = Vector3.BACK
			continue
		var at: int = expression * face.count + _cells[i]
		_shown[i] = move_toward(_shown[i], face.shown[at], turn)
		_spots[i] = _spots[i].lerp(face.cells[at], blend)
		_deep[i] = lerpf(_deep[i], face.depths[at], blend)
		_lit[i] = lerpf(_lit[i], face.lights[at], blend)
		_skin[i] = _skin[i].lerp(face.normals[at], blend)

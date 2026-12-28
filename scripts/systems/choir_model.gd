class_name ChoirModel
extends Node3D
## Il Coro, il boss fatto di maschere (tools/choir_model.py sforna stoffa e maschera in art/choir/). La
## stoffa ha le ossa in fila lungo una strada; le maschere sono la stessa forma ripetuta, ognuna col suo
## posto, la sua bocca e il suo colore. Le facce scivolano sulla stoffa per restare dalla parte di chi
## guarda (see_from) e guardano dove si dice (watch): una sola arriva sempre in ritardo.
## Nel volto grande chi mostra la faccia è pelle, chi mostra la schiena vuota è buio: così il volto
## cambia espressione voltando le maschere.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/choir_model.tres.

enum Form { BODY, FACE }
enum Look { CALM, GAPE, SMILE }

@export var config: ChoirModelConfig
@export var sheath_scene: PackedScene
@export var sheath_cloth: Texture2D
@export var mask_scene: PackedScene
@export var mask_cloth: Texture2D
@export var body_shader: Shader
@export var mask_shader: Shader
@export var shadow_shader: Shader

const DYED: int = 3
## Ogni quanti secondi si ricorda dove guardavano: serve a quella in ritardo.
const MEMORY_STEP: float = 0.05
## Mezza larghezza e mezza altezza di una maschera a grandezza 1 (tools/choir_model.py), e in quanti punti
## si guarda la stoffa per starne fuori.
const HALF: Vector2 = Vector2(0.38, 0.5)
const STUFF: int = 46
const PUSHES: int = 10
const STEADY: float = 0.02
## Quante volte si riprova a mettere una maschera fuori dalla stoffa e davanti alle altre.
const ROUNDS: int = 3
const RIM: Array[Vector3] = [Vector3(0.38, 0.06, 0.0), Vector3(-0.38, 0.06, 0.0), Vector3(0.33, 0.28, 0.0), Vector3(-0.33, 0.28, 0.0), Vector3(0.27, -0.3, 0.0), Vector3(-0.27, -0.3, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, -0.5, 0.0)]

var form: Form = Form.BODY
var expression: Look = Look.CALM

var _sheath: MeshInstance3D
## Dove sta ogni maschera adesso, nel suo spazio (il MultiMesh, senza schermo, non lo ricorda).
var _places: Array[Transform3D] = []
## Le maschere che fanno le pupille del volto grande.
var _pupils: PackedInt32Array = PackedInt32Array()
var _bones: Skeleton3D
var _masks: MultiMesh
var _materials: Array[ShaderMaterial] = []
var _shadows: Array[ShaderMaterial] = []
var _mask_mesh: Mesh
## Per ogni maschera sul corpo: parte della strada, gradi dal davanti.
var _seats: PackedVector2Array = PackedVector2Array()
## Per ogni maschera del volto: dove sta (di lato, in alto); le prime sono quelle del corpo.
var _cells: PackedVector2Array = PackedVector2Array()
var _crooked: PackedFloat32Array = PackedFloat32Array()
## Verso dove sta girata sulla stoffa ognuna (radianti), e il volto.
var _yaws: PackedFloat32Array = PackedFloat32Array()
var _face_yaw: float = 0.0
## Quanto in alto sta chi guarda (l'altezza su uno).
var _rise: float = 0.0
## Di quanto ognuna si scosta in avanti per non bucare la vicina o la stoffa.
var _offs: PackedVector3Array = PackedVector3Array()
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
	_mask_mesh = (one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	one.free()
	_masks = MultiMesh.new()
	_masks.transform_format = MultiMesh.TRANSFORM_3D
	_masks.use_colors = true
	_masks.use_custom_data = true
	_masks.mesh = _mask_mesh
	_masks.instance_count = _cells.size()
	_masks.custom_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 7.0, 12.0))
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = _masks
	crowd.material_override = _dress(mask_shader, mask_cloth)
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)
	scale = Vector3.ONE * config.size
	reset()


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
	_find_pupils()
	for i: int in _cells.size():
		_shown[i] = _light(i)
	_pose(INF)


## Cambia forma di colpo: il corpo col collo, o il volto grande con la stoffa vuota sotto.
func set_form(which: Form) -> void:
	form = which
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
		_find_pupils()
		for i: int in _cells.size():
			_shown[i] = move_toward(_shown[i], _light(i), seconds / (config.turn_seconds * 2.0))
	_pose(seconds)


## Gli occhi del boss, nel mondo: quelli della maschera in cima, o i due grandi del volto.
func eyes() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		if form == Form.FACE:
			out.append(to_global(_cell_place(Vector2(side * config.socket_at.x, config.socket_at.y))))
		else:
			out.append(to_global(_places[0] * Vector3(side * 0.13, 0.075, 0.12)))
	return out


## Quante maschere si vedono adesso.
func masks_shown() -> int:
	return _masks.visible_instance_count


## Dove sta una maschera, nel suo spazio.
func mask_place(i: int) -> Transform3D:
	return _places[i]


func mask_mesh() -> Mesh:
	return _mask_mesh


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
	return _count(_sheath.mesh) + _count(_mask_mesh) * masks_shown()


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
	var rows: int = floori(config.face_half.y / config.face_step.y)
	var columns: int = ceili(config.face_half.x / config.face_step.x)
	for row: int in range(-rows, rows + 1):
		var high: float = row * config.face_step.y
		var wide: float = config.face_half.x * sqrt(maxf(1.0 - pow(high / config.face_half.y, 2.0), 0.0))
		if high < 0.0:
			wide *= lerpf(1.0, config.jaw, -high / config.face_half.y)
		for column: int in range(-columns - 1, columns + 1):
			var across: float = (column + (0.5 if row % 2 != 0 else 0.0)) * config.face_step.x
			if absf(across) <= wide:
				_cells.append(Vector2(across, high))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	for i: int in range(_cells.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var kept: Vector2 = _cells[i]
		_cells[i] = _cells[j]
		_cells[j] = kept
	# Quella in ritardo finisce in mezzo al volto: è l'ultima a voltarsi.
	var middle: int = 0
	for i: int in _cells.size():
		if _cells[i].length() < _cells[middle].length():
			middle = i
	var other: Vector2 = _cells[config.late]
	_cells[config.late] = _cells[middle]
	_cells[middle] = other
	for i: int in _cells.size():
		_crooked.append(deg_to_rad(clampf(rng.randfn(0.0, config.crooked), -2.0 * config.crooked, 2.0 * config.crooked)))
	_yaws.resize(_seats.size())
	_offs.resize(_seats.size())
	_shown.resize(_cells.size())
	_places.resize(_cells.size())
	_past.resize(ceili(config.late_seconds / MEMORY_STEP))


# seconds = quanto è passato: le maschere si scostano piano (INF = subito al loro posto).
func _pose(seconds: float) -> void:
	_find_way()
	_pose_sheath()
	if form == Form.BODY:
		for i: int in _seats.size():
			_places[i] = _on_body(i, _goal_of(i))
		_stack(seconds)
	_masks.visible_instance_count = _cells.size() if form == Form.FACE else _seats.size()
	for i: int in _masks.visible_instance_count:
		if form == Form.FACE:
			_places[i] = _on_face(i, _goal_of(i))
		_masks.set_instance_transform(i, _places[i])
		var dyed: float = 0.0
		var dye: Color = Color.WHITE
		if form == Form.FACE and i in _pupils:
			dyed = config.pupil_tint
			dye = config.pupil_color
		if _marked and i == DYED:
			dyed = 0.95
			dye = _mark
		_masks.set_instance_color(i, dye)
		_masks.set_instance_custom_data(i, Color(_open, 1.0, dyed, float(i) / _cells.size()))
	for shadow: ShaderMaterial in _shadows:
		shadow.set_shader_parameter(&"ground", global_position.y)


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
	var at: Vector3 = spot + out * (girth_at(seat.x) + config.gap)
	at.y = maxf(at.y, config.lowest)
	return Transform3D(_facing(at, goal, _crooked[i] + 0.03 * sin(_seconds * 1.1 + i * 2.0)).scaled_local(Vector3.ONE * config.mask_size), at)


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
		var over: float = 1.0 - Vector2(sqrt(maxf(aside.length_squared() - up * up, 0.0)) / wide, up / tall).length()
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


# Al suo posto nel volto grande: la faccia verso goal, o la schiena.
func _on_face(i: int, goal: Vector3) -> Transform3D:
	var at: Vector3 = _cell_place(_cells[i]) + Vector3.UP * 0.015 * sin(_seconds * 1.6 + i * 1.7)
	var turned: float = PI * (1.0 - smoothstep(0.0, 1.0, _shown[i])) * (1.0 if i % 2 == 0 else -1.0)
	var turn: Basis = _facing(at, goal, _crooked[i] * 0.6) * Basis(Vector3.UP, turned)
	# Di schiena la pancia va all'indietro: viene un po' avanti, se no bucherebbe quella dietro.
	at += (goal - at).normalized() * config.face_back_ahead * (1.0 - _shown[i])
	return Transform3D(turn.scaled_local(Vector3.ONE * config.face_mask_size), at)


func _cell_place(cell: Vector2) -> Vector3:
	var center: Vector3 = Vector3(config.face_center.x, 0.0, config.face_center.z)
	# Tre strati a scacchi: due vicine non stanno mai nello stesso.
	var row: float = cell.y / config.face_step.y
	var ahead: float = config.face_layer * (posmod(roundi(cell.x / config.face_step.x + 1.5 * row), 3) - 1)
	return center + Basis(Vector3.UP, _face_yaw) * Vector3(cell.x, config.face_center.y + cell.y, ahead - config.face_bend * cell.x * cell.x)


func _facing(from: Vector3, to: Vector3, roll: float) -> Basis:
	var way: Vector3 = (to - from).normalized()
	return Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -asin(clampf(way.y, -0.999, 0.999))) * Basis(Vector3.BACK, roll)


# Le pupille vanno dalla parte di chi guardano: in ogni occhio la maschera più vicina, sempre almeno una.
func _find_pupils() -> void:
	var to: Vector3 = Basis(Vector3.UP, -_face_yaw) * (_aim - config.face_center)
	var moved: Vector2 = (Vector2(to.x, to.y) * 1.6 / maxf(to.length(), 0.01)).limit_length(1.0) * config.pupil_reach
	_pupils.clear()
	for side: float in [-1.0, 1.0]:
		var middle: Vector2 = Vector2(side * config.socket_at.x, config.socket_at.y) + moved
		var nearest: int = 0
		for i: int in _cells.size():
			if _cells[i].distance_to(middle) < _cells[nearest].distance_to(middle):
				nearest = i
			if _cells[i].distance_to(middle) < config.pupil_radius:
				_pupils.append(i)
		if nearest not in _pupils:
			_pupils.append(nearest)


# Chi mostra la faccia (1) e chi la schiena (0), secondo l'espressione.
func _light(i: int) -> float:
	if i in _pupils:
		return 1.0
	var cell: Vector2 = _cells[i]
	var wide: float = absf(cell.x)
	if Vector2((wide - config.socket_at.x) / config.socket_half.x, (cell.y - config.socket_at.y) / config.socket_half.y).length() < 1.0:
		return 0.0
	if expression == Look.SMILE:
		var line: float = -config.smile.y + config.smile.z * wide * wide
		return 0.0 if wide < config.smile.x and absf(cell.y - line) < config.smile.w else 1.0
	var tall: float = config.mouth_tall.y if expression == Look.GAPE else config.mouth_tall.x
	return 0.0 if Vector2(wide / config.mouth_half, (cell.y + config.mouth_down) / tall).length() < 1.0 else 1.0

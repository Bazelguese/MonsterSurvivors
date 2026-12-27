class_name BrambleView
extends Node3D
## Sistema Rovi a schermo (passo M16): disegna i rovi che crescono della
## lumaca e i fiori di Fiori di spine. Solo disegno, nessun danno: i rovi li
## tiene il combattimento, che avvisa quando nascono, crescono, spariscono o
## vengono strappati (bramble_grown, bramble_removed, flower_bloomed,
## flower_gone).
## Ogni rovo è fatto di ciuffi (il foglio dei rovi del forno): in fila lungo
## un pezzo di scia, sparsi dentro un Campo di rovi. I ciuffi crescono a ogni
## gradino del rovo; quando il rovo sparisce appassiscono. Stanno in piedi
## girati verso la camera, come gli altri effetti: seguono la sua
## inclinazione e la sua rotazione (CameraConfig.sprite_basis). Tutto in due
## MultiMesh con un pool creato all'avvio. I tempi sono secondi di gioco.

## Numeri per istanza nel buffer: 12 di posizione/forma, 4 di dato extra
## (fotogramma, scala di colori, quanto si vede, di quanto più vicino alla camera).
const STRIDE: int = 16

@export var config: BrambleViewConfig
## Per l'inclinazione di partenza della camera (poi arriva da tilt_changed).
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

# I ciuffi: [id del rovo, centro del rovo, posto (unità del rovo), forma,
# scala adesso, scala voluta, età, età a cui ha cominciato ad appassire
# (-1 = vivo), riga della scala, sfasamento]. I posti: lungo una striscia il
# punto vero; in un cerchio un punto nel cerchio di raggio 1, da allargare.
var _tufts: Array = []
# I fiori: [id, centro, età, età a cui ha cominciato ad appassire, riga, sfasamento].
var _flowers: Array = []
var _sim_speed: float = 1.0
var _view_tilt: float = 45.0
var _view_turn: float = 0.0
var _right: Vector3 = Vector3.RIGHT
var _up: Vector3 = Vector3.UP
var _nearer_per_unit: float = 1.0
var _tuft_mesh: MultiMesh
var _flower_mesh: MultiMesh


func _ready() -> void:
	if camera_config != null:
		_view_tilt = camera_config.tilt_degrees
	_set_view()
	_tuft_mesh = _new_multimesh(config.bramble_sheet)
	_flower_mesh = _new_multimesh(config.flower_sheet)


func _new_multimesh(sheet: VfxSheet) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.material = sheet.material(config.ramps, config.brightness)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = config.capacity
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multimesh


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_draw(_tufts, config.bramble_sheet, _tuft_mesh, sim_delta, true)
	_draw(_flowers, config.flower_sheet, _flower_mesh, sim_delta, false)


## Quanti ciuffi di rovi e quanti fiori si vedono adesso (per le prove).
func tuft_count() -> int:
	return _tufts.size()


func flower_count() -> int:
	return _flowers.size()


## La scala più grande fra i ciuffi del rovo id (0 se non c'è): per le prove.
func tuft_scale_of(id: int) -> float:
	var best: float = 0.0
	for tuft: Array in _tufts:
		if tuft[0] == id and tuft[7] < 0.0:
			best = maxf(best, tuft[5])
	return best


## Da collegare al segnale bramble_grown del combattimento: un rovo è nato o
## è cresciuto di un gradino.
func on_bramble_grown(id: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, level: int, steps: int, _seconds_left: float, color: Color) -> void:
	var share: float = float(level) / maxi(steps, 1)
	var grow: float = lerpf(config.small_scale, 1.0, share)
	var known: bool = false
	for tuft: Array in _tufts:
		if tuft[0] != id or tuft[7] >= 0.0:
			continue
		known = true
		tuft[5] = _tuft_scale(shape, size) * grow
		# Passo M24: un rovo che segue la lumaca si sposta (i ciuffi di una
		# linea stanno dove sono, quelli di un cerchio attorno al centro).
		var moved: Vector2 = a - (tuft[1] as Vector2)
		if not moved.is_zero_approx():
			if shape == TechniqueData.Shape.LINE:
				tuft[2] = (tuft[2] as Vector2) + moved
			tuft[1] = a
		if shape != TechniqueData.Shape.LINE:
			# Il cerchio si allarga: i ciuffi si spargono su tutto (_draw).
			tuft[9] = size
	if known:
		return
	var row: int = config.ramps.row_of(color)
	var scale: float = _tuft_scale(shape, size) * grow
	if shape == TechniqueData.Shape.LINE:
		var count: int = maxi(ceili(a.distance_to(b) / maxf(config.line_spacing, 0.1)), 1)
		for k: int in count:
			_add_tuft([id, a, a.lerp(b, (k + 0.5) / count), shape, scale * 0.3, scale, 0.0, -1.0, row, size])
	else:
		var count: int = clampi(ceili(pow(size / config.field_tuft_radius, 2.0) * 0.5), 1, maxi(config.field_tuft_max, 1))
		for k: int in count:
			var spot: Vector2 = Vector2.from_angle(k * 2.39996) * sqrt((k + 0.5) / count)
			_add_tuft([id, a, spot, shape, scale * 0.3, scale, -0.03 * k, -1.0, row, size])


## Da collegare al segnale bramble_removed del combattimento: il rovo id
## appassisce (scaduto, o strappato da Unfurl).
func on_bramble_removed(id: int, _stripped: bool) -> void:
	for tuft: Array in _tufts:
		if tuft[0] == id and tuft[7] < 0.0:
			tuft[7] = tuft[6]


## Da collegare al segnale flower_bloomed del combattimento (Fiori di spine).
func on_flower_bloomed(id: int, center: Vector2, _seconds: float, color: Color) -> void:
	if _flowers.size() >= config.capacity:
		return
	var scale: float = config.flower_radius / maxf(config.flower_sheet.radius, 0.01)
	_flowers.append([id, center, center, TechniqueData.Shape.CIRCLE, scale, scale, 0.0, -1.0, config.ramps.row_of(color), 0.0])


## Da collegare al segnale flower_gone del combattimento.
func on_flower_gone(id: int, _popped: bool) -> void:
	for flower: Array in _flowers:
		if flower[0] == id and flower[7] < 0.0:
			flower[7] = flower[6]


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tilt_changed della camera: i ciuffi restano
## rivolti alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()


## Da collegare al segnale turn_changed della camera: nel Focus e nella
## raffica la camera gira, e i ciuffi con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y
	_nearer_per_unit = 1.0 / tan(deg_to_rad(clampf(_view_tilt, 5.0, 89.0)))


# La scala del foglio per un ciuffo al massimo di un rovo di quella forma e misura.
func _tuft_scale(shape: TechniqueData.Shape, size: float) -> float:
	var radius: float = size * config.line_tuft_scale if shape == TechniqueData.Shape.LINE else config.field_tuft_radius
	return radius / maxf(config.bramble_sheet.radius, 0.01)


func _add_tuft(tuft: Array) -> void:
	if _tufts.size() < config.capacity:
		_tufts.append(tuft)


# Fa avanzare i ciuffi (o i fiori) di items, toglie quelli appassiti e
# scrive gli altri nel MultiMesh.
func _draw(items: Array, sheet: VfxSheet, multimesh: MultiMesh, sim_delta: float, grows: bool) -> void:
	var outro: float = (sheet.frame_count - sheet.intro_frames - sheet.loop_frames) / sheet.fps
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var k: int = 0
	var ease: float = clampf(sim_delta / maxf(config.grow_seconds, 0.01), 0.0, 1.0)
	while k < items.size():
		var item: Array = items[k]
		item[6] += sim_delta
		if item[7] >= 0.0 and item[6] - item[7] >= outro:
			items.remove_at(k)
			continue
		k += 1
		if item[6] < 0.0:
			continue
		if grows:
			item[4] = lerpf(item[4], item[5], ease)
		var at: Vector2 = item[2]
		if item[3] != TechniqueData.Shape.LINE and grows:
			# Nel cerchio: il posto si allarga col raggio del rovo.
			at = (item[1] as Vector2) + (item[2] as Vector2) * maxf(item[9] - config.field_tuft_radius * 0.5, 0.0)
		var phase: float = fposmod((item[2] as Vector2).x * 0.37 + (item[2] as Vector2).y * 0.61, 1.0)
		buffer.append_array(_quad(sheet, at, item[4], _frame(sheet, item[6], item[7], phase), item[8]))
	var written: int = buffer.size() / STRIDE
	multimesh.visible_instance_count = written
	if written > 0:
		buffer.resize(config.capacity * STRIDE)
		multimesh.buffer = buffer


# Quale fotogramma: l'inizio una volta, poi il pezzo che si ripete (sfasato
# di phase secondi), e la chiusura da quando ha cominciato ad appassire.
func _frame(sheet: VfxSheet, age: float, dying: float, phase: float) -> float:
	var last: int = sheet.frame_count - 1
	if dying >= 0.0:
		return minf(sheet.intro_frames + sheet.loop_frames + floorf((age - dying) * sheet.fps), last)
	var intro: float = sheet.intro_frames / sheet.fps
	if age < intro or sheet.loop_frames <= 0:
		return minf(floorf(age * sheet.fps), last)
	return sheet.intro_frames + fposmod(floorf((age - intro + phase) * sheet.fps), sheet.loop_frames)


# Un riquadro in piedi, appoggiato in at (come gli effetti in piedi di
# AttackEffects): i suoi STRIDE numeri per il MultiMesh.
func _quad(sheet: VfxSheet, at: Vector2, scale: float, frame: float, row: int) -> PackedFloat32Array:
	var unit: float = 1.0 / sheet.pixels_per_unit
	var wide: float = sheet.frame_size.x * unit * scale
	var tall: float = sheet.frame_size.y * unit * scale
	var right: float = (sheet.frame_size.x * 0.5 - sheet.origin.x) * unit * scale
	var above: float = (sheet.origin.y - sheet.frame_size.y * 0.5) * unit * scale
	var z_axis: Vector3 = _right.cross(_up)
	var nearer: float = (sheet.frame_size.y - sheet.origin.y) * unit * scale * _nearer_per_unit
	if terrain != null:
		nearer = TerrainData.nearer(terrain, at, (sheet.frame_size.y - sheet.origin.y) * unit * scale, Basis(_right, _up, z_axis))
	var center: Vector3 = TerrainData.ground(terrain, at, GroundShapes.HEIGHT) + _right * right + _up * above
	return PackedFloat32Array([
		_right.x * wide, _up.x * tall, z_axis.x, center.x,
		_right.y * wide, _up.y * tall, z_axis.y, center.y,
		_right.z * wide, _up.z * tall, z_axis.z, center.z,
		frame, float(row), 1.0, nearer,
	])


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active

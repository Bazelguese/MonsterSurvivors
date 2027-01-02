class_name BarrierView
extends Node3D
## Sistema Barriere a schermo (passo M23): disegna i muri (Rampart) e gli
## anelli (Hedgehog) finché sono in campo. Solo disegno: le barriere le tiene
## il combattimento, che manda l'elenco di quelle in campo (barriers_changed).
## Una barriera nuova spunta pezzo per pezzo lungo il muro o attorno
## all'anello; quando non c'è più (rotta o scaduta) i suoi pezzi si ritirano.
## I pezzi stanno in piedi girati verso la camera, come gli altri effetti:
## seguono la sua inclinazione e la sua rotazione (CameraConfig.sprite_basis).
## Tutto in un MultiMesh con un pool creato all'avvio. Tempi in secondi di gioco.

## Numeri per istanza nel buffer: 12 di posizione/forma, 4 di dato extra
## (fotogramma, scala di colori, quanto si vede, di quanto più vicino alla camera).
const STRIDE: int = 16

@export var config: BarrierViewConfig
## Per l'inclinazione di partenza della camera (poi arriva da tilt_changed).
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

# I pezzi: [id della barriera, posto, scala, età, età a cui ha cominciato a
# ritirarsi (-1 = in piedi), riga della scala, sfasamento].
var _pieces: Array = []
# Le barriere che si vedono adesso (id -> true).
var _shown: Dictionary = {}
var _sim_speed: float = 1.0
var _view_tilt: float = 45.0
var _view_turn: float = 0.0
var _right: Vector3 = Vector3.RIGHT
var _up: Vector3 = Vector3.UP
var _nearer_per_unit: float = 1.0
var _mesh: MultiMesh


func _ready() -> void:
	if camera_config != null:
		_view_tilt = camera_config.tilt_degrees
	_set_view()
	var quad: QuadMesh = QuadMesh.new()
	quad.material = config.piece_sheet.material(config.ramps, config.brightness)
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_custom_data = true
	_mesh.mesh = quad
	_mesh.instance_count = config.capacity
	_mesh.visible_instance_count = 0
	_mesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _process(delta: float) -> void:
	_draw(delta * _sim_speed)


## Quanti pezzi si vedono adesso (per le prove; anche quelli che si ritirano).
func piece_count() -> int:
	return _pieces.size()


## Quanti pezzi in piedi ha la barriera id (per le prove).
func standing_pieces_of(id: int) -> int:
	var count: int = 0
	for piece: Array in _pieces:
		if piece[0] == id and piece[4] < 0.0:
			count += 1
	return count


## Da collegare al segnale barriers_changed del combattimento: spuntano i
## pezzi delle barriere nuove, si ritirano quelli delle barriere sparite.
func on_barriers_changed(barriers: Array[BarrierInfo]) -> void:
	var now: Dictionary = {}
	for info: BarrierInfo in barriers:
		if info.in_person or info.castle:
			continue  # è il mostro, o ha il suo disegno
		now[info.id] = true
		if not _shown.has(info.id):
			_raise(info)
	for id: int in _shown.keys():
		if not now.has(id):
			for piece: Array in _pieces:
				if piece[0] == id and piece[4] < 0.0:
					piece[4] = maxf(piece[3], 0.0)
	_shown = now


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tilt_changed della camera.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()


## Da collegare al segnale turn_changed della camera: nel Focus e nella
## raffica la camera gira, e i pezzi con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y
	_nearer_per_unit = 1.0 / tan(deg_to_rad(clampf(_view_tilt, 5.0, 89.0)))


# I pezzi di una barriera nuova: in fila lungo il muro, o in giro sull'anello.
func _raise(info: BarrierInfo) -> void:
	var row: int = config.ramps.row_of(info.color)
	var radius: float = maxf(info.thickness * config.piece_scale, config.min_radius)
	var scale: float = radius / maxf(config.piece_sheet.radius, 0.01)
	var spots: PackedVector2Array = PackedVector2Array()
	if info.ring:
		var count: int = maxi(ceili(TAU * info.radius / maxf(config.spacing, 0.1)), 3)
		for k: int in count:
			spots.append(info.center + Vector2.from_angle(TAU * k / count) * info.radius)
	else:
		var ends: PackedVector2Array = info.ends()
		var count: int = maxi(ceili(ends[0].distance_to(ends[1]) / maxf(config.spacing, 0.1)), 1)
		for k: int in count:
			spots.append(ends[0].lerp(ends[1], (k + 0.5) / count))
	for k: int in spots.size():
		if _pieces.size() >= config.capacity:
			break
		var phase: float = fposmod(spots[k].x * 0.37 + spots[k].y * 0.61, 1.0)
		_pieces.append([info.id, spots[k], scale, -config.stagger_seconds * k, -1.0, row, phase])


# Fa avanzare i pezzi, toglie quelli ritirati e scrive gli altri nel MultiMesh.
func _draw(sim_delta: float) -> void:
	var sheet: VfxSheet = config.piece_sheet
	var outro: float = (sheet.frame_count - sheet.intro_frames - sheet.loop_frames) / sheet.fps
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var k: int = 0
	while k < _pieces.size():
		var piece: Array = _pieces[k]
		piece[3] += sim_delta
		if piece[4] >= 0.0 and piece[3] - piece[4] >= outro:
			_pieces.remove_at(k)
			continue
		k += 1
		if piece[3] < 0.0:
			continue
		buffer.append_array(_quad(sheet, piece[1], piece[2], _frame(sheet, piece[3], piece[4], piece[6]), piece[5]))
	var written: int = buffer.size() / STRIDE
	_mesh.visible_instance_count = written
	if written > 0:
		buffer.resize(config.capacity * STRIDE)
		_mesh.buffer = buffer


# Quale fotogramma: l'inizio una volta, poi il pezzo che si ripete (sfasato
# di phase secondi), e la chiusura da quando ha cominciato a ritirarsi.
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

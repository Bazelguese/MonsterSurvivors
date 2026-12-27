class_name LakeMonsters
extends Node3D
## I tre mostri che arrivano sul lago delle domande: corrono sull'acqua dai lati, in ombra contro la luna con
## gli occhi accesi; quello che si guarda fa un balzo avanti e prende i suoi colori; quello scelto esulta e gli
## altri tornano da dove sono venuti. Hanno le ossa (RigFigure), come nel duello e nel bivacco. Sta nel mondo
## di LakeStage, che gli dice quando; ogni passo sull'acqua è un cerchio (stepped). Numeri: LakeConfig, "I mostri".

## Un passo sull'acqua: dove, e quanto è forte il cerchio.
signal stepped(at: Vector3, strength: float)

const SKIN: Shader = preload("res://shaders/lake_monster.gdshader")
const EYES: int = 6
## Da che parte arriva ognuno: il primo da sinistra, gli altri da destra.
const SIDES: Array[float] = [-1.0, 1.0, 1.0]
## Di quanto ognuno comincia a respirare dopo quello prima, in secondi.
const BREATH_APART: float = 0.77
## Di quanto le zampe stanno nell'acqua, in parti della figura.
const WET: float = 0.022
## Come si ferma: 1 = di colpo, 2 = piano.
const SLOWING: float = 1.6

enum Going { WAITS, COMES, STAYS, LEAVES }

var config: LakeConfig

var _data: Array[MonsterData] = []
var _figures: Array[RigFigure] = []
var _going: Array[Going] = []
# I posti: indietro in fila, e avanti per chi si guarda.
var _back: PackedVector3Array = PackedVector3Array()
var _front: PackedVector3Array = PackedVector3Array()
var _ahead: Array[bool] = []
var _light: PackedFloat32Array = PackedFloat32Array()
var _veil: PackedFloat32Array = PackedFloat32Array()
var _since: PackedFloat32Array = PackedFloat32Array()
var _next_step: PackedFloat32Array = PackedFloat32Array()
var _time: float = 0.0
var _looked: int = -1
var _chosen: int = -1
var _moves: DuelStageConfig


func _ready() -> void:
	# Le figure chiedono i loro movimenti alla configurazione del duello; sull'acqua niente ombre.
	_moves = DuelStageConfig.new()
	_moves.shadow_color = Color.TRANSPARENT


## Partono. eye e way = da dove li guarderà la camera quando sarà ferma, e verso dove.
func call_them(monsters: Array[MonsterData], camera: Transform3D, fov: float) -> void:
	dismiss()
	_data = monsters
	for k: int in monsters.size():
		monsters[k].prepare_rig(0)
		# Sotto le zampe il disegno ha un margine vuoto: senza toglierlo il riflesso resterebbe staccato.
		var sunk: Vector3 = Vector3.DOWN * (_margin(monsters[k].sprite_at(0)) + WET) * config.monster_tall
		_back.append(_place(camera, fov, config.monster_x[k], config.monster_far.x) + sunk)
		_front.append(_place(camera, fov, config.monster_x[k], config.monster_far.y) + sunk)
		var figure: RigFigure = RigFigure.new()
		figure.skin_shader = SKIN
		add_child(figure)
		figure.setup(monsters[k].sprite_at(0), config.monster_tall, _start_of(k), _is_mirrored(k, true), _moves)
		figure.face(0.0, 0.0)
		figure.shown = 0.0
		_figures.append(figure)
		_going.append(Going.WAITS)
		_ahead.append(false)
		_light.append(0.0)
		_veil.append(0.0)
		_since.append(0.0)
		_next_step.append(0.0)


## Via tutti, subito.
func dismiss() -> void:
	for figure: RigFigure in _figures:
		figure.queue_free()
	_figures.clear()
	_going.clear()
	_ahead.clear()
	_light = PackedFloat32Array()
	_veil = PackedFloat32Array()
	_since = PackedFloat32Array()
	_next_step = PackedFloat32Array()
	_back = PackedVector3Array()
	_front = PackedVector3Array()
	_data = []
	_time = 0.0
	_looked = -1
	_chosen = -1


func look(which: int) -> void:
	_looked = which


## Quello scelto esulta, gli altri se ne vanno.
func choose(which: int) -> void:
	_chosen = which
	_looked = which
	for k: int in _figures.size():
		if k != which:
			_going[k] = Going.LEAVES
			_since[k] = 0.0
			_figures[k].home = _figures[k].feet
			_figures[k].snap_home()
			_turn(k, false)
	if _going[which] == Going.STAYS:
		_cheer()


func count() -> int:
	return _figures.size()


func figure(k: int) -> RigFigure:
	return _figures[k]


## Se è arrivato al suo posto.
func is_here(k: int) -> bool:
	return _going[k] == Going.STAYS


## Quanto è acceso (0 = un'ombra con gli occhi, 1 = i suoi colori).
func light_of(k: int) -> float:
	return _light[k]


## Quanto si può leggere chi è: da quando arriva (0-1).
func told(k: int) -> float:
	return smoothstep(0.0, 0.7, _since[k]) if _going[k] == Going.STAYS else 0.0


## Dove sta di solito, i piedi: lì sotto si scrive chi è.
func seat(k: int) -> Vector3:
	return _back[k]


func front(k: int) -> Vector3:
	return _front[k]


## Quanto ci mettono ad arrivare tutti.
func arrival_seconds() -> float:
	return config.monster_after + config.monster_gap * maxf(_data.size() - 1.0, 0.0) + config.monster_seconds


func advance(delta: float, dim: float) -> void:
	_time += delta
	for k: int in _figures.size():
		_since[k] += delta
		match _going[k]:
			Going.WAITS:
				if _time >= config.monster_after + k * config.monster_gap and _wear(k):
					_going[k] = Going.COMES
					_since[k] = 0.0
			Going.COMES:
				_come(k, delta)
			Going.STAYS:
				_stay(k)
			Going.LEAVES:
				_leave(k, delta)
		var wanted: float = 1.0 if k == _looked and _going[k] == Going.STAYS else 0.0
		_light[k] = lerpf(_light[k], wanted, 1.0 - exp(-delta * 6.0))
		_figures[k].paint(&"lit", _light[k])
		_figures[k].paint(&"dim", dim)
		# Dove si scrive il riflesso si fa da parte; tolte le scritte torna piano.
		var written: float = told(k) if _chosen < 0 else 0.0
		_veil[k] = move_toward(_veil[k], written, delta * (0.9 if written < _veil[k] else 4.0))
		_figures[k].paint(&"mirrored", lerpf(config.monster_mirror.x, config.monster_mirror.y, _veil[k]))


# --- Il cammino ------------------------------------------------------------------------------

func _come(k: int, delta: float) -> void:
	var share: float = minf(_since[k] / config.monster_seconds, 1.0)
	var from: Vector3 = _start_of(k)
	_walk(k, from.lerp(_back[k], 1.0 - pow(1.0 - share, SLOWING)), delta)
	# Esce dal buio strada facendo.
	_figures[k].shown = smoothstep(0.0, 0.45, share)
	if share >= 1.0:
		_going[k] = Going.STAYS
		_since[k] = 0.0
		_figures[k].body.pace = 1.0
		_figures[k].body.play(_figures[k].move_name("stand"), RigFigure.REST_BLEND)
		stepped.emit(_back[k], 1.3)
		if k == _chosen:
			_cheer()


# Chi si guarda viene avanti, e chi c'era torna in fila.
func _stay(k: int) -> void:
	var ahead: bool = k == _looked
	if ahead == _ahead[k]:
		return
	_ahead[k] = ahead
	var figure: RigFigure = _figures[k]
	figure.home = _front[k] if ahead else _back[k]
	figure.hop_home(config.monster_hop, config.monster_hop_seconds)
	stepped.emit(figure.feet, 0.7)
	get_tree().create_timer(config.monster_hop_seconds * 0.95).timeout.connect(_splash.bind(figure))


func _splash(figure: RigFigure) -> void:
	if is_instance_valid(figure) and not figure.is_queued_for_deletion():
		stepped.emit(figure.home, 1.5)


func _leave(k: int, delta: float) -> void:
	var figure: RigFigure = _figures[k]
	if figure.body == null or figure.shown <= 0.0:
		figure.shown = 0.0
		return
	var share: float = minf(_since[k] / config.monster_leaves, 1.0)
	var from: Vector3 = figure.home
	_walk(k, from.lerp(_start_of(k), share * share * 0.8), delta)
	figure.shown = minf(figure.shown, 1.0 - smoothstep(0.35, 1.0, share))


# Un tratto di strada, col passo che regge questa velocità, e un cerchio a ogni appoggio.
func _walk(k: int, to: Vector3, delta: float) -> void:
	var figure: RigFigure = _figures[k]
	if delta <= 0.0:
		return
	var speed: float = figure.feet.distance_to(to) / delta
	figure.feet = to
	var role: String = "gallop" if figure.body.data.roles.has("gallop") else "go"
	if speed < figure.body.ground_speed(figure.move_name(role), figure.side) * 0.45:
		role = "go"
	var clip: StringName = figure.move_name(role)
	if figure.body.clip != clip:
		figure.body.play(clip, 0.16)
	figure.body.pace = clampf(speed / figure.body.ground_speed(clip, figure.side), 0.35, 1.5)
	_next_step[k] -= delta
	if _next_step[k] <= 0.0 and figure.shown > 0.3:
		_next_step[k] = config.monster_step
		stepped.emit(to, 0.8)


func _cheer() -> void:
	_figures[_chosen].play(config.monster_joy, Vector3.ZERO)


# --- Com'è fatto -----------------------------------------------------------------------------

# Le ossa, appena lette (falso = non ancora). Senza ossa resterebbe un disegno che scivola: si aspetta.
func _wear(k: int) -> bool:
	if not _data[k].is_rig_ready(0):
		return false
	var figure: RigFigure = _figures[k]
	figure.wear(_data[k].rig_at(0), _data[k].sprite_at(0), _is_mirrored(k, true))
	var eyes: PackedVector4Array = PackedVector4Array()
	for eye: Vector3 in config.eye_map.eyes_for(_data[k].sprite_at(0)):
		eyes.append(Vector4(eye.x, eye.y, eye.z, 0.0))
	eyes.resize(EYES)
	figure.paint(&"eyes", eyes)
	figure.lie(false, k * BREATH_APART)
	return true


# Guarda dove va: arrivando verso il mezzo, andandosene dalla parte opposta.
func _is_mirrored(k: int, arriving: bool) -> bool:
	return _faces_right(k, arriving) != _data[k].sprite_faces_right


func _faces_right(k: int, arriving: bool) -> bool:
	return (SIDES[k % SIDES.size()] < 0.0) == arriving


func _turn(k: int, arriving: bool) -> void:
	if _figures[k].body != null:
		_figures[k].turn_round(_faces_right(k, arriving))


func _start_of(k: int) -> Vector3:
	return _back[k] + Vector3(config.monster_from.x * SIDES[k % SIDES.size()], 0.0, -config.monster_from.y)


static func _margin(picture: Texture2D) -> float:
	var image: Image = picture.get_image()
	return 1.0 - image.get_used_rect().end.y / float(image.get_height())


# Il punto dell'acqua lontano far che la camera vede alla x dello schermo.
static func _place(camera: Transform3D, fov: float, x: float, far: float) -> Vector3:
	var aside: float = (x / LakeStage.FRAME.x - 0.5) * 2.0 * tan(deg_to_rad(fov) * 0.5) * LakeStage.FRAME.x / LakeStage.FRAME.y
	var ahead: Vector3 = Vector3(-camera.basis.z.x, 0.0, -camera.basis.z.z).normalized()
	var right: Vector3 = Vector3(camera.basis.x.x, 0.0, camera.basis.x.z).normalized()
	var spot: Vector3 = camera.origin + (ahead + right * aside) * far
	return Vector3(spot.x, 0.0, spot.z)

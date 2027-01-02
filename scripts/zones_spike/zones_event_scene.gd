class_name ZonesEventScene
extends Node
## Le scene corte degli eventi: Colosso, guerra fra corrotti, schieramento, grande carica e luna rossa si aprono
## con un'inquadratura di due o tre secondi su quello che arriva. Il gioco è fermo, si muove solo l'orda;
## Invio la salta; si spengono dalle Opzioni. Mai durante Focus, raffica o un'altra scena. La luce e le bande
## nere sono di ZonesEntranceView. Parla solo a segnali.

signal staged_changed(active: bool)
signal pace_wanted(speed: float)
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float, roll: float)
signal released(turn: float, at_once: bool)
signal grass_parted(at: Vector2, way: Vector2, radius: float, amount: float)
signal sound_wanted(sound: SoundData)
## Per ZonesEntranceView: la luce, a che punto si è, il nome, quanto è nero, la fine.
signal shot_started(shot: ZonesShot, moon: Vector3, home: Vector2, way: Vector2)
signal shot_moved(seconds: float)
signal title_shown(text: String)
signal dimmed(amount: float)
signal closed

enum Step { AWAY, SHUTTING, SEEN, OPENING }

@export var config: ZonesEventScenesConfig
@export var zones: ZonesConfig
@export var terrain: TerrainData
@export var map_shape: MapShape
## Spento, gli eventi cominciano e basta: per le prove che parlano d'altro.
@export var plays: bool = true

const LONGEST_STEP: float = 0.1
## Di quanto si può girare l'inquadratura perché niente stia in mezzo (gradi), e quanto pesa girarla.
const TURNS: Array[float] = [0.0, 20.0, -20.0, 45.0, -45.0, 70.0, -70.0]
const TURN_WEIGHT: float = 0.6
const SIGHT_FAR: float = 30.0

var step: Step = Step.AWAY
var _show: ZonesEvents.Show
var _done: bool = false
var _ready_for: float = 0.0
var _waited: float = 0.0
var _allowed: bool = true
var _focus: bool = false
var _busy: bool = false
var _choosing: bool = false
var _tamer: Vector2 = Vector2.ZERO
var _crowd: PackedVector2Array = PackedVector2Array()
var _solids: PackedVector3Array = PackedVector3Array()
var _shot: ZonesShot
var _clock: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.DOWN
var _side: Vector2 = Vector2.RIGHT
var _turn_was: float = 0.0
# Quante ne ha girate, per le prove.
var played: int = 0


func _process(delta: float) -> void:
	if step == Step.AWAY:
		_consider(delta)
	else:
		_advance(minf(delta, LONGEST_STEP))


## Nessun tasto arriva al gioco; Invio (o Esc, o un clic) la salta.
func _input(event: InputEvent) -> void:
	if step != Step.SHUTTING and step != Step.SEEN:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or (event is InputEventMouseButton and event.is_pressed()):
			_clock = maxf(_clock, _shot.seconds - config.cut_seconds if step == Step.SEEN else 0.0)


func is_playing() -> bool:
	return step != Step.AWAY


func shot() -> ZonesShot:
	return _shot


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	zones = drawn


func on_event_shown(show: ZonesEvents.Show) -> void:
	if show != _show:
		_done = false
		_ready_for = 0.0
		_waited = 0.0
	_show = show


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Dall'orda, coi puntini del radar: dove sono i nemici attorno al domatore.
func on_radar_changed(_center: Vector2, positions: PackedVector2Array) -> void:
	_crowd = positions


func on_solids_built(solids: PackedVector3Array) -> void:
	_solids = solids


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_scene_changed(active: bool) -> void:
	_busy = active


func on_choosing_changed(active: bool) -> void:
	_choosing = active


## Dalle Opzioni.
func on_scenes_allowed(active: bool) -> void:
	_allowed = active


## Da collegare per ultimo al segnale sim_speed_changed del Tempo: la scena si muove anche a gioco fermo.
func on_sim_speed_changed(_sim_speed: float) -> void:
	if step == Step.SHUTTING or step == Step.SEEN:
		pace_wanted.emit(config.pace)


# --- Quando -----------------------------------------------------------------------------

func _consider(delta: float) -> void:
	if _done or _show == null or not plays or not _allowed or _show.phase != ZonesEvents.Phase.RUNNING:
		return
	var wanted: ZonesShot = _find()
	if wanted == null:
		_ready_for = 0.0
		return
	# Nella carica la scena è tenuta aperta dalla carica stessa.
	if _focus or _choosing or (_busy and _show.event.kind != ZonesEventData.Kind.CHARGE):
		_waited += delta
		if _waited > config.patience and _show.event.kind in [ZonesEventData.Kind.CHARGE, ZonesEventData.Kind.MOON, ZonesEventData.Kind.VISIT, ZonesEventData.Kind.LAST_NIGHT]:
			_done = true
		return
	_ready_for += delta
	if _ready_for < config.settle_seconds and _show.event.kind != ZonesEventData.Kind.CHARGE:
		return
	_done = true
	_shot = wanted
	_face(_clearest())
	_begin()


# Cosa c'è da guardare adesso, e da dove si contano i punti (null = ancora niente).
func _find() -> ZonesShot:
	match _show.event.kind:
		ZonesEventData.Kind.COLOSSUS:
			_home = _show.at
			_way = _show.from.direction_to(_show.to)
			return config.colossus if _show.seen and _tamer.distance_to(_show.at) < config.colossus_near else null
		ZonesEventData.Kind.WAR:
			_home = _show.at
			_way = zones.strongholds[_show.rivals.x].center.direction_to(zones.strongholds[_show.rivals.y].center)
			return config.war if _show.fighting and _tamer.distance_to(_show.at) < config.war_near and _is_crowded() else null
		ZonesEventData.Kind.MUSTER:
			if _show.left > _show.total - 4.0 and _show.home != null and _show.home.depth(_tamer) < config.leavers_near:
				_way = _show.home.center.direction_to(zones.lair)
				_home = _show.home.center + _way * _show.home.radius
				return config.leavers if _is_crowded(_show.home.center, _show.home.radius + config.crowd_radius) else null
			_way = _tamer.direction_to(zones.lair)
			_home = zones.lair - _way * (zones.lair_radius + zones.muster_ring.y)
			return config.ranks if _show.left < _show.total - zones.muster_seconds and _tamer.distance_to(_home) < config.ranks_near and _is_crowded() else null
		ZonesEventData.Kind.CHARGE:
			_home = _tamer
			_way = _tamer.direction_to(_show.at)
			return config.charge
		ZonesEventData.Kind.MOON:
			_home = _tamer
			_way = Vector2.UP
			return config.moon
		ZonesEventData.Kind.LAST_NIGHT:
			_home = _show.at
			_way = _show.at.direction_to(_tamer) if _show.at.distance_to(_tamer) > 0.1 else Vector2.DOWN
			return config.night if _show.seen else null
		ZonesEventData.Kind.VISIT:
			_home = _show.at
			_way = _show.at.direction_to(_tamer) if _show.at.distance_to(_tamer) > 0.1 else Vector2.DOWN
			return _show.event.visit.shot if _show.seen else null
	return null


# Lì c'è davvero folla da guardare?
func _is_crowded(around: Vector2 = _home, radius: float = config.crowd_radius) -> bool:
	var count: int = 0
	for at: Vector2 in _crowd:
		count += 1 if at.distance_to(around) < radius else 0
	return count >= config.crowd


# Girata quanto basta perché colline, rocce e costruzioni non stiano in mezzo.
func _clearest() -> Vector2:
	var wanted: Vector2 = _way
	var best: Vector2 = wanted
	var least: float = INF
	var between: PackedVector3Array = SightLine.around(_home, SIGHT_FAR, _solids, terrain, map_shape)
	for turned: float in TURNS:
		_face(wanted.rotated(deg_to_rad(turned)))
		var hidden: float = TURN_WEIGHT * absf(turned) / 90.0
		for share: float in [0.0, 1.0]:
			hidden += SightLine.hidden(_eye(share), _look(share), terrain, map_shape, between)
		if hidden < least:
			least = hidden
			best = _way
	return best


func _face(way: Vector2) -> void:
	_way = way
	_side = -way.orthogonal()


# --- La scena ---------------------------------------------------------------------------

func _begin() -> void:
	played += 1
	step = Step.SHUTTING
	_clock = 0.0
	staged_changed.emit(true)
	pace_wanted.emit(config.pace)
	dimmed.emit(0.0)


func _advance(delta: float) -> void:
	_clock += delta
	match step:
		Step.SHUTTING:
			dimmed.emit(clampf(_clock / config.cut_seconds, 0.0, 1.0))
			if _clock >= config.cut_seconds:
				_cut_in()
		Step.SEEN:
			dimmed.emit(maxf(1.0 - _clock / config.cut_seconds, 1.0 - (_shot.seconds - _clock) / config.cut_seconds))
			_frame(clampf(_clock / _shot.seconds, 0.0, 1.0))
			shot_moved.emit(_clock)
			if _clock >= _shot.seconds:
				_cut_out()
		Step.OPENING:
			dimmed.emit(1.0 - clampf(_clock / config.cut_seconds, 0.0, 1.0))
			if _clock >= config.cut_seconds:
				step = Step.AWAY


func _cut_in() -> void:
	step = Step.SEEN
	_clock = 0.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	_turn_was = camera.global_rotation_degrees.y if camera != null else 0.0
	var eye: Vector3 = _eye(0.0)
	grass_parted.emit(Vector2(eye.x, eye.z), _side, config.grass, 1.0)
	shot_started.emit(_shot, (_spot(_shot.moon_behind) - eye).normalized(), _home, _way)
	title_shown.emit(_show.event.display_name if _show != null else "")
	if _shot.sound != null:
		sound_wanted.emit(_shot.sound)
	_frame(0.0)


func _cut_out() -> void:
	step = Step.OPENING
	_clock = 0.0
	var eye: Vector3 = _eye(0.0)
	grass_parted.emit(Vector2(eye.x, eye.z), _side, config.grass, 0.0)
	released.emit(_turn_was, true)
	closed.emit()
	dimmed.emit(1.0)
	staged_changed.emit(false)


func _frame(share: float) -> void:
	var soft: float = lerpf(share, smoothstep(0.0, 1.0, share), _shot.eased)
	var look: Vector3 = _look(soft)
	framed.emit(look, lerpf(_shot.tilt.x, _shot.tilt.y, soft), _turn_of(lerpf(_shot.heading.x, _shot.heading.y, soft)), lerpf(_shot.distance.x, _shot.distance.y, soft), _shot.lens, 0.0)


func _look(share: float) -> Vector3:
	return _spot(_shot.look_from.lerp(_shot.look_to, share))


func _eye(share: float) -> Vector3:
	return _look(share) + Basis(Vector3.UP, deg_to_rad(_turn_of(lerpf(_shot.heading.x, _shot.heading.y, share)))) * CameraConfig.eye_offset_for(lerpf(_shot.tilt.x, _shot.tilt.y, share), lerpf(_shot.distance.x, _shot.distance.y, share))


func _spot(at: Vector3) -> Vector3:
	return TerrainData.ground(terrain, _home + _side * at.x + _way * at.z, at.y)


func _turn_of(heading: float) -> float:
	return rad_to_deg(-Vector2.UP.angle_to(_way.rotated(deg_to_rad(heading))))

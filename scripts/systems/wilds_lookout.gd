class_name WildsLookout
extends Node
## L'affaccio della Terra intatta (passo T1): chi si ferma sulle lastre sopra la gola vede la telecamera aprirsi
## da sola, abbassarsi all'altezza dei suoi occhi e girare piano dal canyon al Dente nero. Basta muoversi, o
## toccare il mouse, e la telecamera torna alla mano, girata com'era in quel momento. Parla solo a segnali;
## numeri in data/config/wilds.tres, gruppo Affaccio.

## Da collegare a on_directed e on_released della camera.
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float)
signal released(turn: float, at_once: bool)
signal opened_changed(open: bool)

## Quanti pixel di mouse bastano per riprendersela, e quanto deve muoversi il domatore.
const MOUSE_WAKES: float = 12.0
const STEP_WAKES: float = 0.02

@export var config: WildsConfig
@export var terrain: TerrainData

var _tamer: Vector3 = Vector3.ZERO
var _still: float = 0.0
var _open: bool = false
# Ripresa la mano, si riapre solo dopo essersi mossi.
var _spent: bool = false
var _time: float = 0.0
var _mouse: float = 0.0
var _from_look: Vector3
var _from_tilt: float
var _from_turn: float
var _from_lens: float
var _from_distance: float
var _turn: float = 0.0


func is_open() -> bool:
	return _open


func on_tamer_position_changed(at: Vector3) -> void:
	if Vector2(at.x - _tamer.x, at.z - _tamer.z).length() > STEP_WAKES:
		_still = 0.0
		_spent = false
		_close()
	_tamer = at


func _input(event: InputEvent) -> void:
	if _open and event is InputEventMouseMotion:
		_mouse += (event as InputEventMouseMotion).relative.length()
		if _mouse > MOUSE_WAKES:
			_spent = true
			_close()


func _process(delta: float) -> void:
	if not _open:
		_still += delta
		if not _spent and _still >= config.lookout_wait and Vector2(_tamer.x, _tamer.z).distance_to(config.lookout_at) < config.lookout_radius:
			_begin()
		return
	_time += delta
	var opened: float = smoothstep(0.0, 1.0, _time / config.lookout_open_seconds)
	var panned: float = smoothstep(0.0, 1.0, (_time - config.lookout_open_seconds * 0.6) / config.lookout_pan_seconds)
	var turn: float = lerpf(config.lookout_turns.x, config.lookout_turns.y, panned)
	_turn = _from_turn + rad_to_deg(angle_difference(deg_to_rad(_from_turn), deg_to_rad(turn))) * opened
	# Il domatore resta in basso, un po' di lato, e guarda lontano anche lui.
	var look: Vector3 = _tamer + Vector3.UP * config.lookout_height
	framed.emit(_from_look.lerp(look, opened), lerpf(_from_tilt, config.lookout_tilt, opened), _turn, lerpf(_from_distance, config.lookout_distance, opened), lerpf(_from_lens, config.lookout_lens, opened))


func _begin() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_open = true
	_time = 0.0
	_mouse = 0.0
	# Si parte da dove la telecamera sta guardando adesso.
	_from_distance = camera.global_position.distance_to(_tamer)
	_from_look = camera.global_position - camera.global_basis.z * _from_distance
	_from_tilt = -camera.rotation_degrees.x
	_from_turn = camera.rotation_degrees.y
	_from_lens = camera.fov
	_turn = _from_turn
	opened_changed.emit(true)


func _close() -> void:
	if not _open:
		return
	_open = false
	released.emit(_turn, false)
	opened_changed.emit(false)

class_name HubCamera
extends Camera3D
## La telecamera dell'hub (HubVisit). Due modi di guardare: vicina, alle spalle del domatore, che gira
## tutto attorno e può guardare in su; e, solo dentro, dalla parte del muro tolto, come una casa di
## bambole. Vicina non passa mai attraverso muri, ballatoi e terreno: si accorcia.

const STEP: float = 0.08

var config: HubConfig
## Se si guarda dalla parte del muro tolto.
var doll: bool = false
## Dice se in quel punto la telecamera può stare: Callable(Vector3) -> bool.
var is_open: Callable = Callable()
var far_range: Vector3 = Vector3.ONE
var tilt_range: Vector2 = Vector2.ZERO

var _turn: float = 0.0
var _tilt: float = 0.0
var _wanted_turn: float = 0.0
var _wanted_tilt: float = 0.0
var _far: float = 0.0
var _wanted_far: float = 0.0
var _room: float = 100.0
var _at: Vector3 = Vector3.ZERO


## Prepara un modo di guardare. turn = da che parte sta la telecamera (0 = a sud, gradi).
func settle(new_doll: bool, turn: float, start_tilt: float, fars: Vector3, tilts: Vector2, lens: float) -> void:
	doll = new_doll
	far_range = fars
	tilt_range = tilts
	fov = lens
	_wanted_turn = turn
	_wanted_tilt = start_tilt
	_wanted_far = fars.y
	_turn = turn
	_tilt = start_tilt
	_far = fars.y
	_room = fars.y


func look(pixels: Vector2) -> void:
	_wanted_turn -= pixels.x * config.turn_per_pixel
	_wanted_tilt = clampf(_wanted_tilt + pixels.y * config.turn_per_pixel, tilt_range.x, tilt_range.y)
	if doll:
		_wanted_turn = clampf(_wanted_turn, -config.doll_turn, config.doll_turn)


func zoom(steps: float) -> void:
	_wanted_far = clampf(_wanted_far + steps * config.zoom_step * (2.0 if doll else 1.0), far_range.x, far_range.z)


## Verso dove si va premendo "avanti" (x, z).
func forward() -> Vector2:
	return Vector2(-sin(deg_to_rad(_wanted_turn)), -cos(deg_to_rad(_wanted_turn)))


func turn() -> float:
	return _turn


## Segue chi cammina. at_once = senza dolcezza (si è appena arrivati).
func follow(tamer: Vector3, delta: float, at_once: bool = false) -> void:
	var soft: float = 1.0 if at_once else 1.0 - exp(-config.turn_follow * delta)
	_turn = lerpf(_turn, _wanted_turn, soft)
	_tilt = lerpf(_tilt, _wanted_tilt, soft)
	_far = lerpf(_far, _wanted_far, soft)
	var goal: Vector3 = tamer
	if doll:
		goal = Vector3(tamer.x, config.doll_high, tamer.z * config.doll_depth)
	_at = goal if at_once else _at.lerp(goal, 1.0 - exp(-config.walk_follow * delta * (1.0 if doll else 3.0)))
	var way: Basis = Basis(Vector3.UP, deg_to_rad(_turn)) * Basis(Vector3.RIGHT, -deg_to_rad(_tilt))
	if doll:
		global_transform = Transform3D(way, _at + way.z * _far)
		return
	var head: Vector3 = _at + Vector3.UP * config.pivot_high
	var pivot: Vector3 = head + way.x * _reach(head, way.x, config.shoulder)
	var room: float = _reach(pivot, way.z, _far)
	# Un muro la accorcia subito; quando si libera torna indietro piano.
	_room = room if room < _room or at_once else lerpf(_room, room, 1.0 - exp(-4.0 * delta))
	# Uno spigolo sottile può stare fra un passo e l'altro della ricerca: allora ci si avvicina ancora.
	var away: float = minf(_room, _far)
	while away > 0.0 and not is_open.call(pivot + way.z * away):
		away -= STEP
	global_transform = Transform3D(way, pivot + way.z * maxf(away, 0.0))


# Fin dove arriva da lì in quella direzione, senza entrare in niente.
func _reach(from: Vector3, way: Vector3, most: float) -> float:
	var free: float = 0.0
	while free < most:
		if not is_open.call(from + way * minf(free + STEP * 2.5, most + STEP)):
			return free
		free += STEP
	return most

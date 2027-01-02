class_name SquadCircle
extends RefCounted
## La squadra attorno alla luce di un premio (PrizeFilm), la parte della Squadra: chi si guarda viene avanti, in luce;
## gli altri, riserva compresa, aspettano dietro, al buio. Chi prova una mossa resta solo. È solo da vedere: finita la
## scena SquadCards rimette ognuno com'era, ma chi è in campo riparte da dove lo si è visto per ultimo, accanto al
## domatore, così niente salta.

## Chi è più lontano di così dal suo posto ci arriva da qui (unità).
const COMES_FROM: float = 3.5
const LEAST_STEP: float = 0.001
const LIT_SECONDS: float = 0.3

var config: PrizeFilmConfig
var _squad: Squad
var _at: PackedVector2Array = PackedVector2Array()
var _seats: PackedVector2Array = PackedVector2Array()
var _home: Vector2 = Vector2.ZERO
var _turn: float = 0.0
var _called: int = -1
var _front: Vector2 = Vector2.ZERO
var _can: bool = true
var _pace: float = 0.0
var _lit: PackedFloat32Array = PackedFloat32Array()
var _tries: bool = false
var _veiled: bool = false


func _init(squad: Squad, film: PrizeFilmConfig) -> void:
	_squad = squad
	config = film
	_lit.resize(squad.monsters.size())


## Dove aspetta ognuno, attorno a quale luce, e da che parte li si guarda.
func place(seats: PackedVector2Array, home: Vector2, turn: float) -> void:
	_seats = seats
	_home = home
	_turn = turn
	_at.resize(seats.size())
	for i: int in seats.size():
		var from: Vector2 = _squad._cards._spot(i)
		if not _squad._cards._is_here(i) or _squad._is_down(i):
			_at[i] = seats[i]
		else:
			_at[i] = seats[i] + (from - seats[i]).limit_length(COMES_FROM)


## Questo viene avanti (-1 = nessuno).
func call_up(monster: int, front: Vector2, can: bool) -> void:
	_called = monster
	_front = front
	_can = can
	# Chi viene da più lontano corre di più: arriva sempre nello stesso tempo.
	_pace = _way_length(_at[monster], front) / config.walk_seconds if monster >= 0 else 0.0
	# Chi è a terra non cammina: si vede già lì.
	if monster >= 0 and _squad._is_down(monster):
		_at[monster] = front
		_lit[monster] = 0.0


func let_try(active: bool) -> void:
	_tries = active


## Chi è davanti è coperto dal suo corpo di luce.
func veil(active: bool) -> void:
	_veiled = active


func cheer(monster: int) -> void:
	if _squad._bones_of(monster) != null and not _squad._is_down(monster):
		_squad._bones[monster].cheer()


## Per le prove.
func at(monster: int) -> Vector2:
	return _at[monster]


func called() -> int:
	return _called


## Da qui si riparte a giocare.
func settle() -> void:
	for i: int in _at.size():
		if _squad._cards._is_here(i) and i != _squad._ridden and not _squad._is_down(i):
			_squad._cards.put(i, _at[i])


func advance(delta: float) -> void:
	for i: int in _at.size():
		if _tries and i != _called:
			_squad._views[i].visible = false
			continue
		# Chi è appena stato chiamato finisce di arrivare.
		if _tries and _at[i].distance_to(_front) < 0.01:
			_squad._cards._try(i, delta)
			_squad._view_sprites[i].modulate = Color.WHITE
		else:
			_stand(i, delta)
		if _squad._bones_of(i) != null:
			_squad._bones[i].follow(_squad._shadow_look(i))
			_squad._bones[i].stand_on(_squad._cards._footing(i), _squad._views[i].global_position, _squad._sprite_size(i))


func _stand(i: int, delta: float) -> void:
	var is_called: bool = i == _called
	var step: Vector2 = Vector2.ZERO
	if _squad._is_down(i):
		_at[i] = _front if is_called else _seats[i]
	else:
		step = (_way_to(_front if is_called else _seats[i], _at[i]) - _at[i]).limit_length((maxf(config.step_speed, _pace) if is_called else config.step_speed) * delta)
		_at[i] += step
	_squad._views[i].visible = not (is_called and _veiled)
	(_squad._views[i].get_node("Halo") as Node3D).visible = false
	(_squad._views[i].get_node("Ring") as Node3D).visible = false
	_squad._place_view(i, _at[i])
	var sprite: Sprite3D = _squad._view_sprites[i]
	# Tutti rivolti alla luce; chi cammina, dove va.
	var ahead: Vector2 = step if step.length() > LEAST_STEP * 8.0 else _home - _at[i]
	sprite.flip_h = (ahead.dot(CameraConfig.turn_ground(Vector2.RIGHT, _turn)) > 0.0) != _squad._faces_right(i)
	if _squad._is_down(i):
		_squad._lay_down(i, 0.0, delta)
	else:
		_squad._animate(i, _squad.monsters[i], step, delta)
	var near: bool = is_called and _at[i].distance_to(_front) < 1.6
	_lit[i] = move_toward(_lit[i], 1.0 if near else 0.0, delta / LIT_SECONDS)
	sprite.modulate = config.mates_tint.lerp(Color.WHITE if _can else config.barred_tint, _lit[i])


# Quanta strada c'è, girando dietro alla luce.
func _way_length(here: Vector2, goal: Vector2) -> float:
	var by: Vector2 = _way_to(goal, here)
	return here.distance_to(by) + by.distance_to(goal)


# Si gira attorno alla luce da dietro, mai davanti.
func _way_to(goal: Vector2, here: Vector2) -> Vector2:
	var from: Vector2 = CameraConfig.turn_ground(here - _home, -_turn)
	var to: Vector2 = CameraConfig.turn_ground(goal - _home, -_turn)
	if from.x * to.x >= 0.0 or absf(from.x - to.x) < 0.5:
		return goal
	var aside: float = from.x if from.y > config.behind + 0.7 else to.x
	return _home + CameraConfig.turn_ground(Vector2(aside, config.behind), _turn)

class_name HordeChase
extends RefCounted
## Il ghepardo nell'orda. Hot Pursuit (TechniqueData.Effect.CHASE): corre dietro a un nemico solo e lo
## morde, ogni volta più in fretta; se cade passa al più grosso lì vicino e ricomincia piano. Con lui lo
## Sgambetto: chi si rialza vicino a un ghepardo che ha fiato torna giù. È un pezzo dell'orda: i segnali
## sono i suoi.

## L'inseguimento non dura mai di più.
const LONGEST: float = 12.0
## Quanto si allontana dalla preda fra un morso e l'altro, e di quanto gira attorno a lei ogni volta.
const SWING: float = 1.15
const TURN: float = 2.4
## Il primo morso arriva appena la tocca.
const FIRST_AFTER: float = 0.03
## Fin dove cerca la preda attorno al punto mirato.
const LOOK: float = 3.0

class Hunt:
	var source: int = -1
	## Il primo morso può fare reazione, gli altri no.
	var attack: AttackInfo
	var again: AttackInfo
	var at: Vector2
	var prey: int = 0
	var speed: float = 20.0
	var left: int = 0
	var first: float = 0.4
	var last: float = 0.12
	var most: int = 12
	var reach: float = 0.0
	## Quanti morsi di fila alla stessa preda, quanto manca al prossimo, e se le è già addosso.
	var streak: int = 0
	var wait: float = 0.0
	var pause: float = 1.0
	var near: bool = false
	var angle: float = 0.0
	var time: float = 0.0
	var bitten: bool = false

var _horde: Horde
var _hunts: Array[Hunt] = []
## Chi ha lo Sgambetto acceso (dall'elenco delle passive), e dov'è se ha fiato.
var trippers: Dictionary[int, PassiveData] = {}
var _spots: Dictionary[int, Vector2] = {}
## Chi è già caduto per lo sgambetto.
var _tripped: PackedByteArray = PackedByteArray()


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_tripped.resize(capacity)


func born(i: int) -> void:
	_tripped[i] = 0


func copied(i: int, last: int) -> void:
	_tripped[i] = _tripped[last]


# --- Hot Pursuit --------------------------------------------------------------

## Il mostro source parte da from verso chi sta nel punto aimed.
func start(move: TechniqueData, attack: AttackInfo, source: int, from: Vector2, aimed: Vector2) -> void:
	stop(source)
	var hunt: Hunt = Hunt.new()
	hunt.source = source
	hunt.attack = attack
	hunt.attack.single_target = true
	hunt.again = attack.with_damage(attack.damage)
	hunt.again.can_react = false
	hunt.at = from
	hunt.speed = maxf(move.dash_speed, 0.1)
	hunt.left = maxi(move.hits, 1)
	hunt.first = move.chase_first
	hunt.last = move.chase_last
	hunt.most = maxi(move.chase_most, 2)
	hunt.reach = move.chase_reach
	hunt.prey = _uid_of(prey_at(aimed))
	hunt.angle = from.angle_to_point(aimed) if from.distance_to(aimed) > 0.01 else 0.0
	_hunts.append(hunt)


## Chi sarebbe la preda mirando in aimed: il più vicino a quel punto (-1 = nessuno).
func prey_at(aimed: Vector2) -> int:
	var best: int = -1
	var nearest: float = LOOK
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			continue
		var gap: float = _horde._pos[i].distance_to(aimed) - _horde._radius[i]
		if gap < nearest:
			nearest = gap
			best = i
	return best


# Caduta la preda, il più grosso lì vicino: prima gli élite, poi chi ha più vita di suo.
func _biggest(at: Vector2, reach: float) -> int:
	var best: int = -1
	for i: int in _horde._mixed.around(at, reach):
		if _horde._hp[i] <= 0.0:
			continue
		if best < 0 or _size_of(i) > _size_of(best) or _size_of(i) == _size_of(best) and _horde._pos[i].distance_squared_to(at) < _horde._pos[best].distance_squared_to(at):
			best = i
	return best


func _size_of(i: int) -> float:
	return _horde._kind_max_hp[_horde._type[i]] + (1.0e6 if _horde._elite_id[i] >= 0 else 0.0)


func _uid_of(i: int) -> int:
	return _horde._uid[i] if i >= 0 else 0


func _index_of(prey: int) -> int:
	var i: int = _horde._uid.find(prey) if prey != 0 else -1
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


func stop(source: int) -> void:
	_hunts = _hunts.filter(func(hunt: Hunt) -> bool: return hunt.source != source)


func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for hunt: Hunt in _hunts.duplicate():
		hunt.time += sim_delta
		var i: int = _index_of(hunt.prey)
		if i < 0:
			i = _change(hunt)
		if i < 0 or hunt.left <= 0 or hunt.time > LONGEST:
			_hunts.erase(hunt)
			_horde.chase_ended.emit(hunt.source, hunt.at)
			continue
		var prey: Vector2 = _horde._pos[i]
		if not hunt.near:
			hunt.at = hunt.at.move_toward(prey, hunt.speed * sim_delta)
			if hunt.at.distance_to(prey) <= _horde._radius[i] + 0.35:
				hunt.near = true
				hunt.wait = FIRST_AFTER
				hunt.pause = FIRST_AFTER
		else:
			hunt.wait -= sim_delta
			# Fra un morso e l'altro va e torna, ogni volta da un'altra parte.
			var out: float = sin(PI * clampf(1.0 - hunt.wait / hunt.pause, 0.0, 1.0)) if hunt.streak > 0 else 0.0
			hunt.at = prey + Vector2.from_angle(hunt.angle) * out * (SWING + _horde._radius[i])
			if hunt.wait <= 0.0:
				_bite(hunt, i)
		_horde.chase_moved.emit(hunt.source, hunt.at)


func _bite(hunt: Hunt, i: int) -> void:
	var at: Vector2 = _horde._pos[i]
	var prey: int = hunt.prey
	hunt.left -= 1
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, hunt.again if hunt.bitten else hunt.attack)
	hunt.bitten = true
	_horde.chase_bitten.emit(at, hunt.attack)
	hunt.streak += 1
	hunt.angle = fposmod(hunt.angle + TURN, TAU)
	hunt.pause = maxf(hunt.first * pow(hunt.last / hunt.first, float(hunt.streak - 1) / float(hunt.most - 1)), 0.02)
	hunt.wait += hunt.pause
	if _index_of(prey) < 0:
		_horde._notes.count(&"CHASE_KILLS", hunt.source)
		_horde.chase_felled.emit(hunt.source, at)


# La preda non c'è più: un'altra lì vicino, e si ricomincia piano. Chi è (-1 = nessuna).
func _change(hunt: Hunt) -> int:
	var next: int = _biggest(hunt.at, hunt.reach) if hunt.left > 0 else -1
	hunt.prey = _uid_of(next)
	hunt.streak = 0
	hunt.near = false
	return next


# --- Lo sgambetto -------------------------------------------------------------

## Il ghepardo m è in at; ready = ha fiato per farlo.
func told(m: int, at: Vector2, ready: bool) -> void:
	_spots[m] = at if ready else Vector2.INF


func forget(m: int) -> void:
	_spots.erase(m)


## Il nemico i si è appena rialzato: se un ghepardo lo aspetta lì, torna giù. Una volta sola.
func rose(i: int) -> void:
	if trippers.is_empty() or _tripped[i] == 1 or _horde._hp[i] <= 0.0:
		return
	for m: int in trippers:
		var spot: Vector2 = _spots.get(m, Vector2.INF)
		if spot.is_finite() and spot.distance_to(_horde._pos[i]) <= trippers[m].radius + _horde._radius[i]:
			_tripped[i] = 1
			_horde._lay_down(i)
			_horde._down_left[i] *= _horde._effect_share(i)
			_horde._report_knockdowns(1)
			return


func clear() -> void:
	_hunts.clear()
	_spots.clear()

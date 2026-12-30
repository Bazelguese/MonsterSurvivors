class_name HordeScent
extends RefCounted
## La preda della formica (GaugeData.Fill.SCENT): chi è, dov'è, chi l'ha colpita, quando cade. Con lei
## Breccia (la prossima mossa di un compagno su chi lei ha colpito nel suo punto debole vale come se
## lo fosse anche per lui) e Uno di noi (i nemici vicini alla preda la mordono). È un pezzo dell'orda:
## i segnali sono i suoi.

const Effect := PassiveData.Effect
## Di quanto può allontanarsi la preda prima di cominciare a perderla.
const LEASH: float = 1.35
## Quanti la mordono al più per volta.
const BITERS_MOST: int = 8

class Hunt:
	var uid: int = 0
	var is_elite: bool = false
	var away: float = 0.0
	var smell: float = 0.0
	var bite_in: float = 0.0
	## Follow the Leader: finché dura non cambia preda da sé.
	var pointed: float = 0.0

var _horde: Horde
var hunts: Dictionary[int, Hunt] = {}
var breachers: Dictionary[int, PassiveData] = {}
var turncoats: Dictionary[int, PassiveData] = {}
## Per nemico: chi l'ha colpito nel punto debole (0 = nessuno, se no il suo numero più uno).
var breach: PackedInt32Array = PackedInt32Array()


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	breach.resize(capacity)


func born(i: int) -> void:
	breach[i] = 0


func copied(i: int, last: int) -> void:
	breach[i] = breach[last]


func _index(hunt: Hunt) -> int:
	if hunt.uid == 0:
		return -1
	var i: int = _horde._uid.find(hunt.uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


## Il mostro m è in at e segue la sua preda: un élite entro elite_reach, se no chi ha più vita entro
## reach. smell = quanto odore ha adesso. Risponde con scent_told.
func follow(m: int, at: Vector2, elite_reach: float, reach: float, far_seconds: float, smell: float, strength: float, sim_delta: float) -> void:
	if not hunts.has(m):
		hunts[m] = Hunt.new()
	var hunt: Hunt = hunts[m]
	hunt.smell = smell
	hunt.pointed = maxf(hunt.pointed - sim_delta, 0.0)
	var i: int = _index(hunt)
	var fresh: bool = false
	if i >= 0:
		var gap: float = _horde._pos[i].distance_to(at) - _horde._radius[i]
		hunt.away = hunt.away + sim_delta if gap > maxf(elite_reach, reach) * LEASH else 0.0
		if hunt.away >= far_seconds and hunt.pointed <= 0.0:
			i = -1
		elif not hunt.is_elite and hunt.pointed <= 0.0:
			# È arrivato un élite: è lui.
			var chief: int = _choose(at, elite_reach, true)
			if chief >= 0:
				i = -1
	if i < 0:
		i = _choose(at, elite_reach, true)
		if i < 0:
			i = _choose(at, reach, false)
		fresh = true
		_take(hunt, i)
	_horde.scent_told.emit(m, _horde._pos[i] if i >= 0 else Vector2.INF, _horde._kind_draw_half[_horde._type[i]] * 2.0 if i >= 0 else 0.0, fresh)
	if i >= 0 and turncoats.has(m) and sim_delta > 0.0:
		_turn(m, i, hunt, strength, sim_delta)


func _take(hunt: Hunt, i: int) -> void:
	hunt.uid = _horde._uid[i] if i >= 0 else 0
	hunt.is_elite = i >= 0 and _horde._elite_id[i] >= 0
	hunt.away = 0.0


## Chi ha più vita entro reach da at (a pari, il più vicino). -1 = nessuno.
func _choose(at: Vector2, reach: float, elites: bool) -> int:
	var best: int = -1
	var most: float = 0.0
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or elites and _horde._elite_id[i] < 0:
			continue
		var gap: float = _horde._pos[i].distance_to(at) - _horde._radius[i]
		if gap > reach:
			continue
		var worth: float = _horde._hp[i] - gap * 0.001
		if best < 0 or worth > most:
			best = i
			most = worth
	return best


## Follow the Leader: la preda di m è il più grosso entro radius da at, per seconds secondi.
func point_at(m: int, at: Vector2, radius: float, seconds: float) -> void:
	if not hunts.has(m):
		return
	var i: int = _horde._crowd.biggest(at, radius)
	hunts[m].pointed = seconds
	if i < 0 or _horde._uid[i] == hunts[m].uid:
		return
	_take(hunts[m], i)
	_horde.scent_told.emit(m, _horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, true)


func forget(m: int) -> void:
	hunts.erase(m)


## Il colpo attack ha preso il nemico i. at_weak = era il suo punto debole.
func struck(i: int, attack: AttackInfo, deals_damage: bool, at_weak: bool) -> void:
	if attack.source < 0 or not deals_damage:
		return
	var launched: bool = attack.technique == null or attack.can_react
	if at_weak and breachers.has(attack.source) and _horde._hp[i] > 0.0:
		breach[i] = attack.source + 1
	if not launched:
		return
	for m: int in hunts:
		if m != attack.source and hunts[m].uid != 0 and hunts[m].uid == _horde._uid[i]:
			_horde.prey_struck.emit(m, attack.source)


## Breccia: il colpo attack, di un compagno, vale come su una debolezza per il nemico i?
func opens(i: int, attack: AttackInfo) -> bool:
	return breach[i] != 0 and attack.source >= 0 and attack.source != breach[i] - 1 and attack.technique != null and attack.can_react and attack.damage > 0.0


## Il nemico i è appena caduto.
func died(i: int) -> void:
	for m: int in hunts:
		if hunts[m].uid == 0 or hunts[m].uid != _horde._uid[i]:
			continue
		hunts[m].uid = 0
		_horde._notes.count(&"PREY_FELLED", m)
		_horde.prey_fell.emit(m, _horde._hit_source, _horde._hit_technique)
		if hunts[m].pointed > 0.0:
			# Follow the Leader: si passa al più grosso vicino a dov'era.
			var next: int = _choose(_horde._pos[i], 6.0, false)
			if next >= 0:
				_take(hunts[m], next)


# Uno di noi: chi sta vicino alla preda i la morde.
func _turn(m: int, i: int, hunt: Hunt, strength: float, sim_delta: float) -> void:
	var passive: PassiveData = turncoats[m]
	hunt.bite_in -= sim_delta
	if hunt.bite_in > 0.0 or hunt.smell < passive.count:
		return
	hunt.bite_in = passive.interval
	var biters: int = 0
	for j: int in _horde._count:
		if j != i and _horde._hp[j] > 0.0 and _horde._state[j] != Horde.STATE_DOWNED \
				and _horde._pos[j].distance_to(_horde._pos[i]) - _horde._radius[i] <= passive.radius:
			biters += 1
	if biters == 0:
		return
	_horde._set_hitter(m, null)
	_horde._hit_cause = Horde.KILL_HIT
	_horde.pack_bit.emit(_horde._pos[i], _horde._radius[i])
	_horde._apply_damage(i, passive.bonus * strength * mini(biters, BITERS_MOST), 0, false, 1.0, false)


func clear() -> void:
	hunts.clear()

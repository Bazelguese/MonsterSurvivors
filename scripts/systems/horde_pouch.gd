class_name HordePouch
extends RefCounted
## La sacca della fregata nell'orda (GaugeData.Fill.POUCH): gli stati di chi cade lì vicino le finiscono in gola, e
## Daylight Robbery li copia a chi tocca. Con lei Trabocca. È un pezzo dell'orda: i segnali sono i suoi.

## Da quanti stati un soffio è ricco, e su quanti nemici.
const RICH_STATES: int = 3
const RICH_FOES: int = 5
## Quanti stati diversi in gola valgono per l'obiettivo di Backdraft.
const BRIMMING: int = 4

## La gola di una fregata: dove sta, fin dove prende, quanti ne tiene, il suo elemento (non le serve) e se trabocca.
class Pouch:
	var at: Vector2 = Vector2.INF
	var reach: float = 0.0
	var most: int = 0
	var element: TypeData
	var spills: bool = false
	var affinity: float = 1.0
	## Quello che c'è dentro, dal più vecchio.
	var types: Array[TypeData] = []

var _horde: Horde
var pouches: Dictionary[int, Pouch] = {}
## Le braci che stanno per cadere: [di chi, elemento].
var _embers: Array[Array] = []
## Fra quanto può rubare un altro colpo a un élite.
var _rob_rest: Dictionary[int, float] = {}
## Il soffio che sta colpendo: quale, e quanti ne ha presi con tanti stati.
var _breath: AttackInfo
var _breath_foes: int = 0


func _init(horde: Horde) -> void:
	_horde = horde


## La squadra dice come sta la gola di m.
func placed(m: int, pouch: Pouch) -> void:
	if pouches.has(m):
		pouch.types = pouches[m].types
	pouches[m] = pouch
	if pouch.types.size() > pouch.most:
		pouch.types = pouch.types.slice(pouch.types.size() - pouch.most)
		_tell(m)


func forget(m: int) -> void:
	pouches.erase(m)
	_rob_rest.erase(m)


func emptied(m: int) -> void:
	if pouches.has(m):
		pouches[m].types = []
		_tell(m)


func _tell(m: int) -> void:
	_horde.pouch_told.emit(m, pouches[m].types)


## Un altro stato in gola. Se c'è già riparte da capo: è rubato lo stesso.
func gulp(m: int, type: TypeData) -> void:
	var pouch: Pouch = pouches.get(m)
	if pouch == null or type == null or type == pouch.element or type.element_state == TypeData.ElementState.NONE:
		return
	if pouch.types.has(type):
		pouch.types = pouch.types.filter(func(old: TypeData) -> bool: return old != type)
		pouch.types.append(type)
	else:
		if pouch.types.size() >= pouch.most:
			if not pouch.spills:
				return
			_embers.append([m, pouch.types[0]])
			pouch.types = pouch.types.slice(1)
		pouch.types = pouch.types + ([type] as Array[TypeData])
		if pouch.types.size() == BRIMMING:
			_horde._notes.count(&"FULL_POUCH", m)
	_horde._notes.count(&"STATES_STOLEN", m)
	_tell(m)


# Gli elementi degli stati che ci sono in status.
func _types_in(status: int) -> Array[TypeData]:
	var out: Array[TypeData] = []
	for type: TypeData in _horde._type_bit:
		var bit: int = Horde._state_bit(type.element_state)
		if bit != 0 and status & bit != 0:
			out.append(type)
	return out


func died(i: int) -> void:
	for m: int in pouches:
		if pouches[m].at.is_finite() and pouches[m].at.distance_to(_horde._pos[i]) <= pouches[m].reach:
			for type: TypeData in _types_in(_horde._status[i]):
				gulp(m, type)


## La mossa attack sta per colpire il nemico i: Daylight Robbery gli copia gli stati, e a un élite ruba il colpo.
func before(i: int, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	if move.steals_states:
		for type: TypeData in _types_in(_horde._status[i]):
			gulp(attack.source, type)
	if move.robs_every > 0.0 and _horde._elite_id[i] >= 0 and _horde._in_charge.has(_horde._elite_id[i]) and not _rob_rest.has(attack.source):
		_rob_rest[attack.source] = move.robs_every
		_horde._apply_statuses(i, 0.0, 0.0, Horde.CLASH_SECONDS, true)
		_horde.clashed.emit(attack.source, 0.0)
		_horde.blow_robbed.emit(attack.source, _horde._pos[i])


## La mossa attack ha appena colpito il nemico i, che ha già gli stati nuovi.
func struck(i: int, attack: AttackInfo) -> void:
	if attack != _breath:
		_breath = attack
		_breath_foes = 0
	if _horde._states_on(i) >= RICH_STATES:
		_breath_foes += 1
		if _breath_foes == RICH_FOES:
			_horde._notes.count(&"RICH_BREATHS", attack.source)


## Picchiata: chi ha addosso più stati, se no il più vicino a from.
func stoop(m: int, from: Vector2, reach: float) -> void:
	var best: int = -1
	var best_states: int = -1
	var best_far: float = INF
	for i: int in _horde._mixed.around(from, reach):
		if _horde._hp[i] <= 0.0:
			continue
		var states: int = _horde._states_on(i)
		var far: float = _horde._pos[i].distance_to(from)
		if states > best_states or states == best_states and far < best_far:
			best = i
			best_states = states
			best_far = far
	if best >= 0:
		_horde.stoop_aimed.emit(m, _horde._pos[best])


func advance(sim_delta: float) -> void:
	if pouches.is_empty() or sim_delta <= 0.0:
		return
	for m: int in _rob_rest.keys():
		_rob_rest[m] -= sim_delta
		if _rob_rest[m] <= 0.0:
			_rob_rest.erase(m)
	if _embers.is_empty():
		return
	var falling: Array[Array] = _embers
	_embers = []
	for ember: Array in falling:
		var pouch: Pouch = pouches.get(ember[0])
		if pouch == null or not pouch.at.is_finite():
			continue
		var i: int = _horde._chase._biggest(pouch.at, pouch.reach)
		if i < 0:
			continue
		var blow: AttackInfo = AttackInfo.new(0.0, ember[1], false)
		blow.source = ember[0]
		blow.affinity = pouch.affinity
		blow.lend_state(ember[1], pouch.affinity)
		_horde._set_hitter(ember[0], null)
		_horde._apply_attack_states(i, blow)
		_horde.ember_fell.emit(ember[0], _horde._pos[i], ember[1])


func clear() -> void:
	for m: int in pouches:
		emptied(m)
	_embers.clear()
	_rob_rest.clear()
	_breath = null

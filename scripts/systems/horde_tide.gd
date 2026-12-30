class_name HordeTide
extends RefCounted
## La marea della megattera nell'orda (GaugeData.Fill.TIDE): salendo allontana i nemici dal domatore e li bagna,
## scendendo li ammucchia attorno a lei; l'onda di Turn the Tide e l'anello di bolle di Swallow Whole. È un pezzo
## dell'orda: i segnali sono i suoi.

## Quanto spazio lascia attorno a chi raccoglie.
const ROOM: float = 0.9

## Com'è adesso la marea di un mostro: lo dice la Squadra.
class Tide:
	var at: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var rising: bool = true
	var push: float = 0.0
	var pull: float = 0.0
	## Entro quanto da lei uno è ammucchiato, o spiaggiato.
	var reach: float = 0.0
	## Con quanti nemici dentro un giro conta, e conta come grande.
	var crowd: int = 0
	var big: int = 0
	var element: TypeData
	var affinity: float = 1.0
	var strands: bool = false

class Ring:
	var owner: int = -1
	var at: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var left: float = 0.0
	var move: TechniqueData

var _horde: Horde
var tides: Dictionary[int, Tide] = {}
var rings: Array[Ring] = []
## Chi è già stato ammucchiato in questa discesa.
var _heaped: Dictionary[int, Dictionary] = {}


func _init(horde: Horde) -> void:
	_horde = horde


## Com'è la marea di m. Se il verso è cambiato, ha appena girato.
func tended(m: int, tide: Tide) -> void:
	var before: Tide = tides.get(m)
	tides[m] = tide
	if before != null and before.rising != tide.rising:
		_turned(m, tide)


func dropped(m: int) -> void:
	tides.erase(m)
	_heaped.erase(m)


func _turned(m: int, tide: Tide) -> void:
	_heaped.erase(m)
	var inside: int = _horde._mixed.around(tide.at, tide.radius).size()
	if inside >= tide.crowd:
		_horde._notes.count(&"TIDES_TURNED", m)
	if inside >= tide.big:
		_horde._notes.count(&"BIG_TURNS", m)
	if tide.rising and tide.strands:
		_horde._set_hitter(m, null)
		for i: int in _horde._mixed.around(tide.at, tide.reach):
			_horde._topple(i)


## Turn the Tide di m: l'onda della marea com'è adesso, larga radius. Chi non ha una marea spinge.
func wave(m: int, at: Vector2, radius: float, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	if tides.has(m) and not tides[m].rising:
		attack.tugs_to = at
		attack.knockback = radius
	else:
		attack.knockback = move.knockback_distance
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, attack)
	_horde._set_hitter(m, move)
	for i: int in _horde._mixed.around(at, radius):
		if _horde._elite_id[i] >= 0:
			_horde._apply_statuses(i, move.slow_fraction, move.slow_seconds, 0.0)


## Swallow Whole di m: un anello di bolle si chiude su at in seconds.
func bubbles(m: int, at: Vector2, radius: float, seconds: float, move: TechniqueData) -> void:
	var ring: Ring = Ring.new()
	ring.owner = m
	ring.at = at
	ring.radius = radius
	ring.left = maxf(seconds, 0.01)
	ring.move = move
	rings.append(ring)


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if tides.is_empty() and rings.is_empty() or sim_delta <= 0.0:
		return
	for m: int in tides:
		_flow(m, tides[m], sim_delta)
	for k: int in range(rings.size() - 1, -1, -1):
		var ring: Ring = rings[k]
		_close(ring, sim_delta)
		ring.left -= sim_delta
		if ring.left <= 0.0:
			rings.remove_at(k)


func _flow(m: int, tide: Tide, sim_delta: float) -> void:
	var mark: int = _horde._type_index.get(tide.element, 0)
	for i: int in _horde._mixed.around(tide.at, tide.radius):
		if tide.rising and mark != 0 and _horde._mark[i] == 0:
			_horde._set_mark(i, mark, 1.0, tide.affinity)
		if _horde._elite_id[i] >= 0:
			continue
		var p: Vector2 = _horde._pos[i]
		if tide.rising:
			_drag(i, p + (p - _horde._tamer_pos).normalized() * tide.push * sim_delta)
			continue
		var gap: float = p.distance_to(tide.at)
		if gap > ROOM:
			_drag(i, p.move_toward(tide.at, minf(tide.pull * sim_delta, gap - ROOM)))
		if gap <= tide.reach:
			if not _heaped.has(m):
				_heaped[m] = {}
			if not _heaped[m].has(_horde._uid[i]):
				_heaped[m][_horde._uid[i]] = true
				_horde._notes.count(&"HEAPED", m)


# L'anello arriva a chiudersi proprio quando lei morde.
func _close(ring: Ring, sim_delta: float) -> void:
	for i: int in _horde._mixed.around(ring.at, ring.radius):
		var gap: float = _horde._pos[i].distance_to(ring.at) - ROOM
		if gap <= 0.0:
			continue
		if _drag(i, _horde._pos[i].move_toward(ring.at, gap * minf(sim_delta / ring.left, 1.0) * _horde._effect_share(i))) and _horde._locks != null:
			_horde._locks.moved(i, ring.move, _horde._status[i])


# L'acqua porta il nemico i in to. Chi è inchiodato, in aria, in una campana o già spinto, no.
func _drag(i: int, to: Vector2) -> bool:
	if _horde._pin_left[i] > 0.0 or _horde._is_airborne(i) or _horde._knock[i] != Vector2.ZERO or _horde._bell.inside[i] >= 0:
		return false
	_horde._pos[i] = _horde._kept_free(to, _horde._radius[i], _horde._floats(i))
	if not _horde._quills.skewerers.is_empty():
		_horde._quills.pushed(i)
	return true


func clear() -> void:
	rings.clear()
	_heaped.clear()

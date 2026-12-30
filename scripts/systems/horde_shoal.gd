class_name HordeShoal
extends RefCounted
## Il banco del martin pescatore (GaugeData.Fill.SHOAL): il punto dove i nemici attorno al domatore sono
## più fitti, quanti ce ne sono, quanti hanno il segno d'Acqua. I suoi colpi lì dentro fanno più male.
## Con lui la passiva Contro il ramo. È un pezzo dell'orda: i segnali sono i suoi.

## Ogni quanti secondi di gioco si guarda di nuovo, e quanti punti si provano al più.
const LOOK_EVERY: float = 0.25
const TRIES_MOST: int = 48
## Un altro mucchio vince solo se è più grosso di un terzo.
const BIGGER: float = 4.0 / 3.0
## Da quanti nemici un banco è grosso (l'impresa del martin).
const BIG_SHOAL: int = 15
## Contro il ramo: in quante direzioni si cerca un muro.
const SIDES: int = 8

class Bank:
	var near: Vector2
	var reach: float = 0.0
	var radius: float = 0.0
	var crowd: int = 0
	var elite_worth: int = 1
	var each: float = 0.0
	var most: float = 0.0
	var at: Vector2 = Vector2.INF
	var count: int = 0
	var wet: float = 0.0
	var look_in: float = 0.0

var _horde: Horde
var banks: Dictionary[int, Bank] = {}
## Contro il ramo: chi l'ha, e dove sono le cose della squadra.
var branchers: Dictionary[int, PassiveData] = {}
var things: PackedVector2Array = PackedVector2Array()
var _water: TypeData = load("res://data/types/water.tres")


func _init(horde: Horde) -> void:
	_horde = horde


## Il mostro m cerca il suo banco entro reach da near.
func seek(m: int, near: Vector2, reach: float, radius: float, gauge: GaugeData) -> void:
	if not banks.has(m):
		banks[m] = Bank.new()
	var bank: Bank = banks[m]
	bank.near = near
	bank.reach = reach
	bank.radius = radius
	bank.crowd = gauge.crowd
	bank.elite_worth = gauge.elite_worth
	bank.each = gauge.crowd_damage
	bank.most = gauge.crowd_damage_most


func forget(m: int) -> void:
	banks.erase(m)


func advance(sim_delta: float) -> void:
	for m: int in banks:
		var bank: Bank = banks[m]
		bank.look_in -= sim_delta
		if bank.look_in <= 0.0:
			bank.look_in = LOOK_EVERY
			_look(bank)
			_horde.shoal_told.emit(m, bank.at, bank.count, bank.wet)


func _look(bank: Bank) -> void:
	var old: Array = [Vector2.INF, 0]
	if bank.at.is_finite():
		# Il banco segue i suoi nemici: il centro è in mezzo a loro.
		old = _count_at(bank, bank.at)
		if (old[0] as Vector2).is_finite():
			old = _count_at(bank, old[0])
			if (old[0] as Vector2).is_finite() and (old[0] as Vector2).distance_to(bank.near) > bank.reach + bank.radius:
				old = [Vector2.INF, 0]
	var near: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(bank.near) <= bank.reach:
			near.append(i)
	var best: Array = [Vector2.INF, 0]
	var step: int = maxi(ceili(float(near.size()) / TRIES_MOST), 1)
	for k: int in range(0, near.size(), step):
		var tried: Array = _count_at(bank, _horde._pos[near[k]])
		if tried[1] > best[1]:
			best = tried
	if best[1] < bank.crowd and old[1] < bank.crowd:
		bank.at = Vector2.INF
		bank.count = 0
		bank.wet = 0.0
		return
	if old[1] < bank.crowd or best[1] > old[1] * BIGGER:
		var centred: Array = _count_at(bank, best[0])
		best = centred if centred[1] >= best[1] else best
		old = best
	bank.at = old[0]
	bank.count = old[1]
	bank.wet = _wetness(bank)


# [il centro di chi sta entro radius da at, quanti sono]; un élite ne vale di più.
func _count_at(bank: Bank, at: Vector2) -> Array:
	var count: int = 0
	var middle: Vector2 = Vector2.ZERO
	for i: int in _horde._mixed.around(at, bank.radius):
		var worth: int = bank.elite_worth if _horde._elite_id[i] >= 0 else 1
		count += worth
		middle += _horde._pos[i] * worth
	return [middle / count if count > 0 else Vector2.INF, count]


func _wetness(bank: Bank) -> float:
	var mark: int = _horde._type_index.get(_water, 0)
	var all: int = 0
	var wet: int = 0
	for i: int in _horde._mixed.around(bank.at, bank.radius):
		var worth: int = bank.elite_worth if _horde._elite_id[i] >= 0 else 1
		all += worth
		wet += worth if _horde._mark[i] == mark or _horde._second_mark[i] == mark else 0
	return float(wet) / all if all > 0 else 0.0


# --- I suoi colpi -------------------------------------------------------------

## Quante volte vale il colpo attack sul nemico i, se è del martin e nel suo banco. Deep Dive ha il suo
## premio al posto di questo.
func worth(i: int, attack: AttackInfo) -> float:
	if not banks.has(attack.source):
		return 1.0
	var bank: Bank = banks[attack.source]
	if not bank.at.is_finite() or _horde._pos[i].distance_to(bank.at) > bank.radius + _horde._radius[i]:
		return 1.0
	_horde._notes.count(&"SHOAL_CAUGHT", attack.source)
	return 1.0 if attack.crowd_growth > 0.0 else 1.0 + minf(bank.each * bank.count, bank.most)


## Un tuffo ne ha presi tanti insieme.
func dived(attack: AttackInfo, inside: int) -> void:
	if inside >= BIG_SHOAL:
		_horde._notes.count(&"SHOALS_HIT", attack.source)


# --- Contro il ramo -----------------------------------------------------------

## Il colpo di source ha ferito il nemico i: se ha accanto un muro o una cosa della squadra, ci sbatte.
func smashed(i: int, source: int) -> void:
	var passive: PassiveData = branchers[source]
	if _horde._state[i] != Horde.STATE_DOWNED and _has_branch(i, passive.radius):
		_horde._topple(i)
		_horde.branch_struck.emit(_horde._pos[i])


func _has_branch(i: int, reach: float) -> bool:
	var at: Vector2 = _horde._pos[i]
	var far: float = _horde._radius[i] + reach
	for spot: Vector2 in things:
		if spot.distance_to(at) <= far:
			return true
	for k: int in _horde._bar_count:
		if _horde._barrier_out(k, at, far, 1.0, i) != Vector2.ZERO or _horde._barrier_out(k, at, far, -1.0, i) != Vector2.ZERO:
			return true
	var shape: MapShape = _horde._obstacles()
	if shape != null and shape.has_marks():
		for k: int in SIDES:
			var spot: Vector2 = at + Vector2.from_angle(TAU * k / SIDES) * far
			if shape.blocks(spot, false) and not shape.is_free(spot, false):
				return true
	return false


func clear() -> void:
	banks.clear()

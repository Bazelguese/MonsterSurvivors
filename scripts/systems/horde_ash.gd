class_name HordeAsh
extends RefCounted
## I mucchietti di cenere dell'upupa (GaugeData.Fill.ASH): uno dove cade chi stava bruciando, chiunque
## l'abbia acceso. Rekindle li riaccende, Full Bloom li fa fiorire. È un pezzo dell'orda: i segnali
## sono i suoi.

const Effect := PassiveData.Effect

class Pile:
	var at: Vector2
	var left: float = 0.0
	## Tutto fa cenere: gli stati che aveva chi è caduto (null = niente).
	var states: AttackInfo
	## Cenere negli occhi: ha già accecato qualcuno.
	var used: bool = false

var _horde: Horde
var piles: Array[Pile] = []
## Chi tiene la cenere: per ogni mostro quanti mucchietti al più, e per quanti secondi.
var _keepers: Dictionary[int, Vector2] = {}
var all_ash: Dictionary[int, PassiveData] = {}
var blinders: Dictionary[int, PassiveData] = {}
var _changed: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


## Il mostro m tiene al più most mucchietti, per seconds secondi (0 = non ne tiene).
func kept(m: int, most: int, seconds: float) -> void:
	if most <= 0:
		_keepers.erase(m)
		if _keepers.is_empty():
			clear()
	else:
		_keepers[m] = Vector2(most, seconds)
		_changed = true
	_trim()


func _most() -> int:
	var most: int = 0
	for m: int in _keepers:
		most = maxi(most, int(_keepers[m].x))
	return most


func _trim() -> void:
	while piles.size() > _most():
		piles.pop_front()
		_changed = true


## Il nemico i è appena caduto.
func died(i: int) -> void:
	if _keepers.is_empty():
		return
	var burned: bool = _horde._status[i] & Horde.STATUS_BURN != 0
	if not burned and (all_ash.is_empty() or _horde._states_on(i) == 0):
		return
	var pile: Pile = Pile.new()
	pile.at = _horde._pos[i]
	if not all_ash.is_empty():
		pile.states = _horde._eaten_states(i)
	for m: int in _keepers:
		pile.left = maxf(pile.left, _keepers[m].y)
		_horde._notes.count(&"ASH_LEFT", m)
	piles.append(pile)
	_changed = true
	_trim()


func advance(sim_delta: float) -> void:
	if not piles.is_empty() and sim_delta > 0.0:
		for k: int in range(piles.size() - 1, -1, -1):
			piles[k].left -= sim_delta
			if piles[k].left <= 0.0:
				piles.remove_at(k)
				_changed = true
		if not blinders.is_empty():
			_blind()
	tell()


func tell() -> void:
	if not _changed:
		return
	_changed = false
	var spots: PackedVector2Array = PackedVector2Array()
	var lasting: PackedFloat32Array = PackedFloat32Array()
	for pile: Pile in piles:
		spots.append(pile.at)
		lasting.append(pile.left)
	_horde.ash_told.emit(spots, lasting)


# Cenere negli occhi: il primo che passa su un mucchietto resta confuso.
func _blind() -> void:
	var source: int = blinders.keys()[0]
	var passive: PassiveData = blinders[source]
	for pile: Pile in piles:
		if pile.used:
			continue
		for i: int in _horde._count:
			if _horde._hp[i] <= 0.0 or _horde._is_airborne(i) or _horde._status[i] & Horde.STATUS_CONFUSED != 0:
				continue
			if _horde._pos[i].distance_to(pile.at) > passive.radius + _horde._radius[i] * 0.5:
				continue
			pile.used = true
			var dust: AttackInfo = AttackInfo.new(0.0, null, false)
			dust.source = source
			dust.leaves_mark = false
			dust.confuse_seconds = passive.seconds
			_horde._set_hitter(source, null)
			_horde._apply_attack_states(i, dust)
			_horde._write_look(i)
			break


## La mossa ha riacceso o fatto fiorire i mucchietti lit: non ci sono più. burned = chi ha preso il
## colpo di ognuno: con Tutto fa cenere riprende anche gli stati che c'erano lì.
func harvested(lit: Array[Pile], burned: Dictionary[int, Pile], attack: AttackInfo) -> void:
	for i: int in burned:
		if burned[i].states != null and _horde._hp[i] > 0.0:
			burned[i].states.source = attack.source
			_horde._apply_attack_states(i, burned[i].states)
			_horde._write_look(i)
	piles = piles.filter(func(pile: Pile) -> bool: return not lit.has(pile))
	_changed = true
	if attack.technique != null and attack.technique.bloom_seconds > 0.0 and not lit.is_empty():
		var spots: PackedVector2Array = PackedVector2Array()
		for pile: Pile in lit:
			spots.append(pile.at)
		_horde.ash_bloomed.emit(spots, attack.technique, attack.source)
	tell()


func clear() -> void:
	_changed = _changed or not piles.is_empty()
	piles.clear()
	tell()

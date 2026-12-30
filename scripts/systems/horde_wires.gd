class_name HordeWires
extends RefCounted
## La rana pescatrice nell'orda (GaugeData.Fill.WIRES): la corrente che passa nei fili e chi la prende, chi ha
## abboccato a Hook, Line and Sinker, e le frustate di Bigger Fish to Fry. I fili li tende la Squadra
## (SquadWires). È un pezzo dell'orda: i segnali sono i suoi.

## Chi è portato dalla frustata si ferma a tanto dal bersaglio, e fin dove arriva una frustata sola.
const NEAR_PREY: float = 0.8
const HAUL: float = 6.0

class Hooked:
	var owner: int = -1
	var prey: int = 0
	var left: float = 0.0
	## Fin dove salta il filo quando cade.
	var reach: float = 0.0
	var at: Vector2

var _horde: Horde
var hooked: Array[Hooked] = []
## I morsi che restano da dare: [dove, colpo].
var _again: Array[Array] = []
var _seen: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


# --- La corrente --------------------------------------------------------------

## La scossa del mostro m corre lungo i pezzi [da, a], larga radius; in più prende il più vicino a home, entro
## reach (0 = no). Ognuno la prende una volta sola.
func zap(m: int, pieces: Array[PackedVector2Array], radius: float, home: Vector2, reach: float, blow: AttackInfo) -> void:
	var taken: Dictionary[int, bool] = {}
	for piece: PackedVector2Array in pieces:
		for i: int in _along(piece[0], piece[1], radius):
			taken[_horde._uid[i]] = true
	if reach > 0.0:
		var near: int = _horde._single_target(home, reach)
		if near >= 0:
			taken[_horde._uid[near]] = true
	if taken.is_empty():
		return
	blow.single_target = true
	var spots: PackedVector2Array = PackedVector2Array()
	for uid: int in taken:
		var i: int = _index_of(uid)
		if i >= 0:
			spots.append(_horde._pos[i])
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, blow)
	_horde._notes.count(&"WIRE_HITS", m, taken.size())
	_horde._notes.count(&"WIRE_AT_ONCE", m, taken.size())
	_horde.wire_struck.emit(m, spots)


# I nemici sulla linea da a a b.
func _along(a: Vector2, b: Vector2, radius: float) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._mixed.around((a + b) * 0.5, a.distance_to(b) * 0.5 + radius):
		if _horde._hp[i] > 0.0 and Geometry2D.get_closest_point_to_segment(_horde._pos[i], a, b).distance_to(_horde._pos[i]) <= radius + _horde._radius[i]:
			out.append(i)
	return out


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid) if uid != 0 else -1
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# --- Hook, Line and Sinker ----------------------------------------------------

## Il colpo attack ha preso il nemico i, che è vivo: abbocca.
func struck(i: int, attack: AttackInfo) -> void:
	if attack.technique.wire_seconds > 0.0 and attack.can_react:
		_hook(i, attack.source, attack.technique.wire_seconds * attack.technique.affinity_time * _horde._effect_share(i), attack.technique.wire_reach)


func _hook(i: int, m: int, seconds: float, reach: float) -> void:
	hooked = hooked.filter(func(one: Hooked) -> bool: return one.owner != m)
	var made: Hooked = Hooked.new()
	made.owner = m
	made.prey = _horde._uid[i]
	made.left = seconds
	made.reach = reach
	made.at = _horde._pos[i]
	hooked.append(made)
	_horde._wiles.bite(i, m, seconds)
	if _horde._elite_id[i] >= 0:
		_horde._notes.count(&"ELITES_HOOKED", m)


func forget(m: int) -> void:
	hooked = hooked.filter(func(one: Hooked) -> bool: return one.owner != m)


# --- Bigger Fish to Fry -------------------------------------------------------

## I fili frustano dai capi ends verso prey: chi trovano prende blow e finisce lì vicino, una volta sola.
func whip(m: int, ends: PackedVector2Array, prey: Vector2, radius: float, blow: AttackInfo) -> void:
	var taken: Dictionary[int, bool] = {}
	for end: Vector2 in ends:
		for i: int in _along(end, prey, radius):
			taken[_horde._uid[i]] = true
	blow.single_target = true
	blow.tugs_to = prey
	blow.knockback = HAUL
	for uid: int in taken:
		var i: int = _index_of(uid)
		if i >= 0 and _horde._pos[i].distance_to(prey) > NEAR_PREY:
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, blow)
	_horde._notes.count(&"WIRE_HITS", m, taken.size())


## Il morso attack ha finito il nemico che stava in at: ne morde un altro, una volta sola.
func fell(at: Vector2, attack: AttackInfo) -> void:
	if attack.technique == null or attack.technique.next_bite_reach <= 0.0 or not attack.can_react:
		return
	_again.append([at, attack])


func _bite_again() -> void:
	var bites: Array[Array] = _again
	_again = []
	for one: Array in bites:
		var attack: AttackInfo = one[1]
		var next: int = _horde._chase._biggest(one[0], attack.technique.next_bite_reach)
		if next < 0:
			continue
		var bite: AttackInfo = attack.with_damage(attack.damage)
		bite.can_react = false
		bite.single_target = true
		bite.technique = attack.technique
		bite.launch = attack.launch
		var at: Vector2 = _horde._pos[next]
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, bite)
		_horde.wire_bit_again.emit(at, bite)


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if not _again.is_empty() and sim_delta > 0.0:
		_bite_again()
	if hooked.is_empty() and not _seen:
		return
	for k: int in range(hooked.size() - 1, -1, -1):
		var one: Hooked = hooked[k]
		one.left -= sim_delta
		var i: int = _index_of(one.prey)
		if i < 0 and one.left > 0.0 and one.reach > 0.0:
			# È caduto: il filo salta al più grosso vicino.
			i = _horde._chase._biggest(one.at, one.reach)
			if i >= 0:
				one.prey = _horde._uid[i]
				_horde._wiles.bite(i, one.owner, one.left)
				if _horde._elite_id[i] >= 0:
					_horde._notes.count(&"ELITES_HOOKED", one.owner)
		if i < 0 or one.left <= 0.0:
			hooked.remove_at(k)
			continue
		one.at = _horde._pos[i]
	var spots: Dictionary[int, Vector2] = {}
	for one: Hooked in hooked:
		spots[one.owner] = one.at
	_seen = not hooked.is_empty()
	_horde.hooked_told.emit(spots)


func clear() -> void:
	hooked.clear()
	_again.clear()

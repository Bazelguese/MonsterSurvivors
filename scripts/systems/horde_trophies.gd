class_name HordeTrophies
extends RefCounted
## Il gipeto nell'orda: gli élite che Bone to Pick ha corrotto (cadendo valgono di più), l'elemento che sceglie
## con Souvenir, e le ossa su chi è a terra di Ultimo a tavola. È un pezzo dell'orda: i segnali sono i suoi.

var _horde: Horde
## Gli élite corrotti da Bone to Pick: il loro numero, e da chi.
var _marks: Dictionary[int, int] = {}


func _init(horde: Horde) -> void:
	_horde = horde


## Il colpo attack ha preso il nemico i, che è vivo.
func struck(i: int, attack: AttackInfo) -> void:
	if _horde._elite_id[i] >= 0 and attack.source >= 0:
		_marks[_horde._elite_id[i]] = attack.source


## Il nemico i cade: se è un élite ancora corrotto da un gipeto, lo dice.
func died(i: int) -> void:
	var id: int = _horde._elite_id[i]
	if id < 0 or not _marks.has(id):
		return
	if _horde._status[i] & Horde.STATUS_CORRUPTED != 0:
		_horde.trophy_marked.emit(id, _marks[id])
	_marks.erase(id)


## Souvenir: fra gli elementi delle sue ossa, quello a cui chi sta in at è più debole.
func choose(attack: AttackInfo, at: Vector2, size: float) -> void:
	var i: int = _horde._single_target(at, size, -1)
	if i < 0:
		return
	var best: TypeData = attack.attack_type
	for element: TypeData in attack.souvenirs:
		if _worth(i, element) > _worth(i, best):
			best = element
	attack.attack_type = best


func _worth(i: int, element: TypeData) -> int:
	var bit: int = _horde._type_bit.get(element, 0)
	return int(_horde._kind_weak_bits[_horde._type[i]] & bit != 0) - int(_horde._kind_resist_bits[_horde._type[i]] & bit != 0)


## Ultimo a tavola: un osso su ogni nemico a terra, dovunque sia, i più vicini al domatore per primi.
func clear_table(attack: AttackInfo, most: int) -> void:
	var lying: Array[int] = []
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and _horde._state[i] == Horde.STATE_DOWNED:
			lying.append(i)
	lying.sort_custom(func(x: int, y: int) -> bool: return _horde._pos[x].distance_squared_to(_horde._tamer_pos) < _horde._pos[y].distance_squared_to(_horde._tamer_pos))
	var spots: PackedVector2Array = PackedVector2Array()
	for i: int in lying.slice(0, most):
		spots.append(_horde._pos[i])
	attack.single_target = true
	for at: Vector2 in spots:
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, attack)
	if not spots.is_empty():
		_horde.table_bones_fell.emit(spots, attack)


func clear() -> void:
	_marks.clear()

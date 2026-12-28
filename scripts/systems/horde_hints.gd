class_name HordeHints
extends RefCounted
## Quali reazioni farebbe la mossa che si sta guardando nel Focus, su chi e su quanti
## (docs/DESIGN.md, "Le reazioni si vedono prima"). È un pezzo dell'orda: legge i segni dei
## nemici e lo dice con reaction_hints_told. Finché si scorre la lista contano i nemici a
## portata della mossa; mentre si mira, quelli dentro l'area.

## Ogni quanti secondi veri si ricontano.
const EVERY: float = 0.1
## Più di così sono troppi da segnare uno per uno: ne basta qualcuno.
const MOST_SPOTS: int = 60


## Una reazione: quale, su quanti, sopra chi scriverla, quanto è alto, e dove stanno gli altri.
class Hint:
	var reaction: ReactionData
	var count: int = 0
	var at: Vector2 = Vector2.ZERO
	var height: float = 0.0
	var spots: PackedVector2Array = PackedVector2Array()


var _horde: Horde
var _element: int = 0
var _at: Vector2 = Vector2.ZERO
var _reach: float = 0.0
var _fulfils: bool = false
var _left: float = 0.0
var _told: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


## La mossa guardata (null = nessuna), da dove parte e fin dove arriva.
func watch(technique: TechniqueData, at: Vector2) -> void:
	var before: int = _element
	_element = _horde._type_index.get(technique.type, 0) if technique != null and technique.can_start_reactions() else 0
	_at = at
	_reach = technique.full_reach() if technique != null else 0.0
	_fulfils = technique != null and technique.fulfils_omens
	if _element != before:
		_left = 0.0


func tick(delta: float) -> void:
	if _element == 0:
		if _told:
			_told = false
			_horde.reaction_hints_told.emit([] as Array[HordeHints.Hint])
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	var hints: Array[Hint] = _count()
	if _told or not hints.is_empty():
		_horde.reaction_hints_told.emit(hints)
	_told = not hints.is_empty()


func _count() -> Array[Hint]:
	var found: Dictionary[int, PackedInt32Array] = {}
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or _horde._mark[i] == 0 and _horde._second_mark[i] == 0 or not _is_taken(i):
			continue
		var one: int = _reaction(_horde._mark[i])
		var two: int = _reaction(_horde._second_mark[i])
		if one != -1:
			_note(found, one, i)
		if two != -1 and two != one:
			_note(found, two, i)
	var out: Array[Hint] = []
	for reaction: int in found:
		out.append(_hint(_horde._reactions[reaction], found[reaction]))
	out.sort_custom(func(a: Hint, b: Hint) -> bool: return a.count > b.count)
	return out


func _note(found: Dictionary[int, PackedInt32Array], reaction: int, i: int) -> void:
	var those: PackedInt32Array = found.get(reaction, PackedInt32Array())
	those.append(i)
	found[reaction] = those


func _reaction(mark: int) -> int:
	return _horde._reaction_of[mark * Horde.ELEMENT_SLOTS + _element] if mark != 0 else -1


func _is_taken(i: int) -> bool:
	if _fulfils:
		return _horde._omens.has(i)
	if _horde._aim_active:
		return _horde._inside_area(i, _horde._aim_shape, _horde._aim_a, _horde._aim_direction, _horde._aim_length, _horde._aim_size, _horde._aim_half_angle)
	var reach: float = _reach + _horde._radius[i]
	return _horde._pos[i].distance_squared_to(_at) <= reach * reach


# Il nome sta sopra quello più in mezzo agli altri.
func _hint(reaction: ReactionData, those: PackedInt32Array) -> Hint:
	var hint: Hint = Hint.new()
	hint.reaction = reaction
	hint.count = those.size()
	var middle: Vector2 = Vector2.ZERO
	for i: int in those:
		middle += _horde._pos[i] / those.size()
	var best: int = those[0]
	for i: int in those:
		if _horde._pos[i].distance_squared_to(middle) < _horde._pos[best].distance_squared_to(middle):
			best = i
		if hint.spots.size() < MOST_SPOTS:
			hint.spots.append(_horde._pos[i])
	hint.at = _horde._pos[best]
	hint.height = _horde._kind_draw_half[_horde._type[best]] * 2.0
	return hint

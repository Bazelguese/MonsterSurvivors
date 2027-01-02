class_name SquadTrophies
extends RefCounted
## Il gipeto (GaugeData.Fill.TROPHIES): un osso per ogni élite che cade mentre è in campo, e gli resta fino
## al boss. Bare Bones li presta alla squadra. Con lui le passive Panchinaro, Ultimo a tavola e Souvenir. È
## un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
## Di che elemento era l'élite di ogni osso, dal primo: per Souvenir.
var _elements: Dictionary[int, Array] = {}
## Le ossa in prestito: quante, e per quanto ancora.
var _lent: Dictionary[int, Vector2] = {}
## Gli élite che Bone to Pick ha corrotto, appena caduti: il loro numero, e chi è stato.
var _marked: Dictionary[int, int] = {}
var _rest: Dictionary[int, float] = {}
var _told: Dictionary[int, float] = {}
var _noted: Dictionary[int, String] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.TROPHIES else null


func reset(m: int = -1) -> void:
	for memory: Dictionary in [_elements, _lent, _rest, _told]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)
	for k: int in _noted.keys():
		if m == -1 or k == m:
			_note(k, "")


## Quante ossa ha in tutto, anche quelle in prestito.
func total(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001) + int((_lent.get(m, Vector2.ZERO) as Vector2).x) if gauge_of(m) != null else 0


## Quante ne ha addosso adesso, senza quelle in prestito.
func own(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001) if gauge_of(m) != null else 0


## Gli elementi delle sue ossa: il primo è quello con cui nasce.
func elements_of(m: int) -> Array[TypeData]:
	var out: Array[TypeData] = []
	if gauge_of(m) == null:
		return out
	for element: TypeData in _elements.get(m, []):
		out.append(element)
	while out.size() < total(m):
		out.push_front(_squad.monsters[m].primary_type)
	return out


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		_rest[m] = maxf(_rest.get(m, 0.0) - sim_delta, 0.0)
		if _lent.has(m):
			_lent[m].y -= sim_delta
			if _lent[m].y <= 0.0:
				var back: float = _lent[m].x
				_lent.erase(m)
				_squad._gauges.gain(m, back)
			_note(m, "ossa in prestito, %d s" % ceili(_lent[m].y) if _lent.has(m) else "")
		var guard: float = _squad._gauges.value(m) * gauge.guard_each
		if _told.get(m, -1.0) != guard:
			_told[m] = guard
			_squad.trophies_worn.emit(m, guard)
			_squad.trophies_told.emit(m, elements_of(m))


func _note(m: int, words: String) -> void:
	if _noted.get(m, "") == words:
		return
	_noted[m] = words
	_squad.gauge_note_changed.emit(m, words)


## Lo stadio è cambiato: le ossa che ha già contano per il prossimo.
func grown(m: int) -> void:
	if gauge_of(m) != null:
		_squad.deed_done.emit(&"TROPHIES_HELD", total(m), m)


# --- Come li prende -----------------------------------------------------------

## L'élite id, appena caduto, era corrotto da Bone to Pick del mostro source.
func marked(id: int, source: int) -> void:
	_marked[id] = source


## Un élite di quella specie è caduto: un osso a chi è in campo, di più a chi l'aveva corrotto.
func elite_fell(id: int, kind: EnemyData) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null or not _squad._stands(m):
			continue
		var more: int = gauge.marked_worth if _marked.get(id, -1) == m else 1
		more = mini(more, floori(_squad._gauges.usual(m)) - total(m))
		if more <= 0:
			continue
		if not _elements.has(m):
			_elements[m] = []
		var element: TypeData = kind.monster.primary_type if kind != null and kind.monster != null else null
		for k: int in more if element != null else 0:
			_elements[m].append(element)
		if _lent.has(m):
			_squad._gauges._put(m, _squad._gauges.value(m) + more)
		else:
			_squad._gauges.gain(m, more)
		_told.erase(m)
		_squad.deed_done.emit(&"TROPHIES_HELD", total(m), m)
	_marked.erase(id)


# --- Osso in testa ------------------------------------------------------------

## Chi mira l'attacco base: un élite a portata, se no il più vicino al domatore (INF = nessuno).
func target(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	# Coi frutti il colpo può arrivare più lontano.
	var usual: float = reach
	reach = _squad._fruits.sight(m, usual)
	var best: Vector2 = Vector2.INF
	for id: int in _squad._eyes._elites:
		var at: Vector2 = _squad._eyes._elites[id]
		if at.is_finite() and at.distance_to(origin) <= reach and (not best.is_finite() or at.distance_to(origin) < best.distance_to(origin)):
			best = at
	if best.is_finite() or _squad.horde == null:
		return best
	var near: Vector2 = _squad.horde.nearest_enemy_position(_squad._tamer_pos, reach)
	return near if near.is_finite() and near.distance_to(origin) <= reach else _squad._fruits.aim(m, data, origin, usual)


# --- Le mosse -----------------------------------------------------------------

## La mossa move del mostro m sta partendo: con Souvenir Bone to Pick sceglie fra gli elementi delle sue ossa.
func lend(m: int, move: TechniqueData, _before: Dictionary) -> void:
	move.souvenirs = choices(m, move)


func choices(m: int, move: TechniqueData) -> Array[TypeData]:
	var out: Array[TypeData] = []
	if not move.marks_trophy or _squad._inborn.with(m, Effect.SOUVENIR) == null:
		return out
	for element: TypeData in elements_of(m):
		if not out.has(element):
			out.append(element)
	return out if out.size() > 1 or not out.is_empty() and out[0] != move.type else [] as Array[TypeData]


## La mossa è partita; last = è l'ultima della raffica, alone = era anche l'unica.
func launched(m: int, move: TechniqueData, last: bool, alone: bool) -> void:
	if move.effect == TechniqueData.Effect.BONES:
		_lend_bones(m, move)
	var table: PassiveData = _squad._inborn.with(m, Effect.LAST_AT_TABLE)
	if table != null and last and not alone:
		_squad.table_cleared.emit(m, _squad._base_attack(m, _squad.monsters[m]), table.count)


# Bare Bones: due ossa al domatore, le altre una a testa ai mostri più feriti. Quelle che avanzano restano a lui.
func _lend_bones(m: int, move: TechniqueData) -> void:
	var have: int = floori(_squad._gauges.value(m) + 0.001)
	var spots: PackedVector2Array = PackedVector2Array()
	var gone: int = mini(have, move.bones_tamer)
	if gone > 0:
		_squad.bones_given.emit(gone, move.duration)
		_squad._yarns_shown().lend(-1, gone, move.duration)
		spots.append(_squad._tamer_pos)
	var mates: Array = range(_squad.monsters.size()).filter(func(k: int) -> bool: return k != m and _squad._stands(k))
	mates.sort_custom(func(x: int, y: int) -> bool: return _life(x) < _life(y))
	for mate: int in mates:
		if gone >= have:
			break
		gone += 1
		_squad.bone_lent.emit(mate, move.duration)
		_squad._yarns_shown().lend(mate, 1, move.duration)
		spots.append(_squad._world_positions[mate])
	if gone > 0:
		_lent[m] = Vector2(gone + (_lent.get(m, Vector2.ZERO) as Vector2).x, move.duration)
		_squad._gauges._put(m, have - gone)
		_squad.bones_shown.emit(spots, move)


func _life(m: int) -> float:
	return _squad._life_shares[m] if m < _squad._life_shares.size() else 1.0


## Cosa promette la mossa ("" = niente); last = sarà l'ultima della raffica, alone = anche l'unica.
func note_for(m: int, move: TechniqueData, last: bool, alone: bool) -> String:
	var out: String = ""
	var elements: Array[TypeData] = choices(m, move)
	if not elements.is_empty():
		out = "usa l'elemento a cui è più debole: %s" % ", ".join(elements.map(func(element: TypeData) -> String: return element.display_name))
	if last and not alone and _squad._inborn.with(m, Effect.LAST_AT_TABLE) != null:
		out = Squad._joined(out, "ultimo a tavola: un osso su ogni nemico a terra")
	return out


# --- Panchinaro ---------------------------------------------------------------

## Il mostro mate è appena andato a terra: chi ha la passiva ed è in riserva entra al suo posto.
func mate_fell(mate: int) -> void:
	for m: int in _squad.monsters.size():
		if m == mate or not _squad._is_out(m) or _squad._is_down(m) or not _squad._inborn.has(m, Effect.SUBSTITUTE) or _rest.get(m, 0.0) > 0.0:
			continue
		_rest[m] = _squad._passives[m].interval
		_squad.stand_in_wanted.emit(mate, m)
		return

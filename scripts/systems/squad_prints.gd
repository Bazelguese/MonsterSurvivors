class_name SquadPrints
extends RefCounted
## Le impronte dell'elefante d'argilla (GaugeData.Fill.PRINTS): una per ogni mossa di un compagno che
## ha un elemento, col posto in cui ha colpito. Clay Cast lascia lo stato dell'ultima, Memory Lane
## colpisce in ogni posto ricordato. Con loro le passive Non dimentica, Terracotta e Due manate. È un
## pezzo della Squadra: i segnali sono i suoi. Quante ne tiene lo dice SquadGauges.

const Effect := PassiveData.Effect
## Quanto è larga al meno e al più un'impronta.
const NARROWEST: float = 1.4
const WIDEST: float = 5.0
## Quante ne servono perché una Memory Lane sia lunga (l'obiettivo di Flotsam).
const LONG: int = 4

var _squad: Squad
var _prints: Dictionary[int, Array] = {}
## Terracotta: chi è cotto.
var _baked: Dictionary[int, bool] = {}
## Quante ne aveva la mossa che sta partendo.
var _spent: int = 0


func _init(squad: Squad) -> void:
	_squad = squad


## m = -1: tutti (squadra nuova).
func reset(m: int = -1) -> void:
	if m == -1:
		_prints.clear()
		_baked.clear()
	else:
		_prints.erase(m)
		_baked.erase(m)
	_tell_baked()


func has(m: int) -> bool:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge != null and gauge.fill == GaugeData.Fill.PRINTS


func of(m: int) -> Array[PrintMark]:
	var out: Array[PrintMark] = []
	out.assign(_prints.get(m, []))
	return out


func is_baked(m: int) -> bool:
	return _baked.has(m)


## L'impronta che lascia una mossa mirata da a a b.
static func mark_of(move: TechniqueData, a: Vector2, b: Vector2) -> PrintMark:
	if move.type == null or move.type.element_state == TypeData.ElementState.NONE:
		return null
	var mark: PrintMark = PrintMark.new()
	mark.element = move.type
	mark.a = a
	mark.b = b
	mark.shape = move.shape
	match move.shape:
		TechniqueData.Shape.LINE:
			mark.size = maxf(move.width, NARROWEST)
		TechniqueData.Shape.CONE:
			mark.size = move.angle_degrees
		_:
			mark.shape = TechniqueData.Shape.CIRCLE
			mark.b = a
			mark.size = clampf(maxf(move.radius, move.hit_radius) if move.radius <= WIDEST else move.hit_radius, NARROWEST, WIDEST)
	if mark.shape != TechniqueData.Shape.CIRCLE and a.distance_to(b) < 0.05:
		mark.shape = TechniqueData.Shape.CIRCLE
		mark.size = NARROWEST
	return mark


## La mossa move del mostro owner è partita: chi ha la memoria se la segna. seen = le impronte di
## ognuno nella previsione dei colpi legati (vuoto = quelle vere).
func launched(owner: int, move: TechniqueData, a: Vector2, b: Vector2) -> void:
	for m: int in _squad.monsters.size():
		if m == owner or not _awake(m):
			continue
		var baker: PassiveData = _squad._inborn.with(m, Effect.BAKED)
		if baker != null and move.type != null and move.type.element_state == TypeData.ElementState.BURN:
			if not _baked.has(m):
				_baked[m] = true
				_tell_baked()
			continue
		if _baked.has(m):
			continue
		var mark: PrintMark = mark_of(move, a, b)
		if mark != null:
			_take(m, mark)


func _awake(m: int) -> bool:
	return has(m) and not _squad._is_out(m) and not _squad._is_down(m) and _squad._arriving[m] == 0


func _take(m: int, mark: PrintMark) -> void:
	mark.left = _squad._gauges.of(m).hold_seconds
	var mine: Array = _prints.get(m, [])
	mine.append(mark)
	while mine.size() > int(_squad._gauges.maximum(m)):
		mine.pop_front()
	_prints[m] = mine
	_squad.deed_done.emit(&"PRINTS_TAKEN", 1, m)
	_sync(m)


func _sync(m: int) -> void:
	_squad._gauges._put(m, (_prints.get(m, []) as Array).size())


## Non dimentica: il colpo di un élite, di questo elemento, ha preso il mostro m in at.
func struck(m: int, element: TypeData, at: Vector2) -> void:
	if not _awake(m) or element == null or element.element_state == TypeData.ElementState.NONE or _baked.has(m) or _squad._inborn.with(m, Effect.REMEMBERS) == null:
		return
	var mark: PrintMark = PrintMark.new()
	mark.element = element
	mark.a = at
	mark.b = at
	mark.size = NARROWEST * 1.4
	_take(m, mark)


## Terracotta: la crosta ha fermato il colpo, e si è rotta.
func cracked(m: int) -> void:
	if _baked.erase(m):
		_tell_baked()


func _tell_baked() -> void:
	var baked: PackedInt32Array = PackedInt32Array(_baked.keys())
	_squad.baked_changed.emit(baked)


func advance(sim_delta: float) -> void:
	for m: int in _prints.keys():
		var mine: Array = _prints[m]
		if not _awake(m):
			mine.clear()
		var before: int = mine.size()
		for k: int in range(mine.size() - 1, -1, -1):
			mine[k].left -= sim_delta
			if mine[k].left <= 0.0:
				mine.remove_at(k)
		if mine.is_empty():
			_prints.erase(m)
		if mine.size() != before or _squad._gauges.value(m) != mine.size():
			_sync(m)
	for slot: int in _squad._techniques.size():
		var move: TechniqueData = _squad._techniques[slot]
		if move.picks == TechniqueData.Picks.AROUND_PRINTS:
			move.prints = of(_squad._technique_owner[slot])


## La mossa move del mostro m sta partendo: cosa cambia per questo lancio (before si ricorda com'era).
func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	_spent = 0
	if not has(m):
		return
	if move.picks == TechniqueData.Picks.AROUND_PRINTS:
		move.prints = of(m)
		_spent = move.prints.size()
	if move.casts_print:
		before["type"] = move.type
		var second: TypeData = cast(m, move, of(m))
		before["second_cast"] = null
		move.second_cast = second


## Clay Cast: dà alla mossa l'elemento dell'ultima di queste impronte, e risponde il secondo stato che
## lascia (Due manate; null = nessuno).
func cast(m: int, move: TechniqueData, mine: Array[PrintMark]) -> TypeData:
	if mine.is_empty():
		return null
	move.type = mine[-1].element
	if mine.size() > 1 and _squad._inborn.with(m, Effect.TWO_HANDFULS) != null:
		return mine[-2].element
	return null


## La mossa move del mostro m è partita: le impronte che ha usato non ci sono più.
func used(m: int, move: TechniqueData) -> void:
	if not has(m):
		return
	if move.picks == TechniqueData.Picks.AROUND_PRINTS:
		if _spent >= LONG:
			_squad.deed_done.emit(&"LONG_MEMORY", 1, m)
		_prints.erase(m)
		_sync(m)
	elif move.casts_print and _squad._inborn.with(m, Effect.TWO_HANDFULS) != null and _prints.has(m):
		var mine: Array = _prints[m]
		mine.resize(maxi(mine.size() - 2, 0))
		_sync(m)


# --- La previsione ------------------------------------------------------------

## Come saranno le impronte di tutti quando tocca alla mossa, che parte da a a b: seen si aggiorna.
func foresee(owner: int, move: TechniqueData, a: Vector2, b: Vector2, seen: Dictionary, held: Dictionary) -> void:
	for m: int in _squad.monsters.size():
		if m == owner or not _awake(m) or _baked.has(m):
			continue
		var mark: PrintMark = mark_of(move, a, b)
		if mark == null or _squad._inborn.with(m, Effect.BAKED) != null and move.type.element_state == TypeData.ElementState.BURN:
			continue
		var mine: Array[PrintMark] = foreseen(m, seen)
		mine.append(mark)
		while mine.size() > int(_squad._gauges.maximum(m)):
			mine.pop_front()
		seen[m] = mine
		held[m] = float(mine.size())


func foreseen(m: int, seen: Dictionary) -> Array[PrintMark]:
	if not seen.has(m):
		seen[m] = of(m)
	return seen[m]


## Cosa lascerà Clay Cast, da leggere.
func note_for(m: int, move: TechniqueData, seen: Dictionary) -> String:
	if not move.casts_print or not has(m):
		return ""
	var mine: Array[PrintMark] = foreseen(m, seen)
	if mine.is_empty():
		return "nessuna impronta: li sbilancia"
	var words: String = "ultima impronta: %s" % mine[-1].element.display_name
	return "%s e %s" % [words, mine[-2].element.display_name] if move.second_cast != null else words


## I pallini accanto a chi si ricorda: di che colore sono, dalla più vecchia.
func colors(m: int) -> PackedColorArray:
	var out: PackedColorArray = PackedColorArray()
	for mark: PrintMark in of(m):
		out.append(mark.element.color)
	return out

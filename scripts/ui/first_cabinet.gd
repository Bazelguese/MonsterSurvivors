class_name FirstCabinet
extends FirstPart
## Lo schedario della prima schermata: i mostri tutti insieme, una fila per elemento, quello guardato più grande;
## "Chi ha più…" (Tab) scrive su ognuno la statistica scelta e spegne chi ne ha poca. Sotto, la passiva.

const PANEL: PackedVector2Array = [Vector2(-20.0, -20.0), Vector2(832.0, -20.0), Vector2(730.0, 704.0), Vector2(761.0, 717.0), Vector2(700.0, 1100.0), Vector2(-20.0, 1100.0)]
const EDGE: PackedVector2Array = [Vector2(-20.0, -20.0), Vector2(846.0, -20.0), Vector2(744.0, 700.0), Vector2(776.0, 712.0), Vector2(714.0, 1100.0), Vector2(-20.0, 1100.0)]
const LEFT: float = 64.0
const INSET: float = 100.0
const TITLE_AT: float = 112.0
const TITLE_SIZE: int = 80
const COUNT_AT: Vector2 = Vector2(770.0, 110.0)
const HEAT_AT: float = 718.0
const PASSIVE_AT: float = 772.0
const PASSIVE_ROOM: float = 556.0
const BOTTOM: float = 1054.0
const NEW_WORD: String = "nuovo"

var _since: float = INF
var _looked: int = -1


func _init() -> void:
	super()
	enters_from = Vector2(-960.0, 0.0)


func is_moving() -> bool:
	return _since < page.config.turn_seconds


func advance(delta: float) -> void:
	if state != null and _looked != state.looked:
		_looked = state.looked
		_since = 0.0
	_since += delta


## Dove sta ogni mostro sullo schermo, e quanto è grande il suo rombo.
static func places(monsters: Array[MonsterData], config: FirstScreenConfig) -> PackedVector3Array:
	var all: PackedVector3Array = PackedVector3Array()
	all.resize(monsters.size())
	var drawers: Array[PackedInt32Array] = drawers_of(monsters)
	var longest: int = config.grid_columns
	for drawer: PackedInt32Array in drawers:
		longest = maxi(longest, drawer.size())
	# Una fila più lunga di quelle per cui è disegnato: si stringono tutti.
	var share: float = ((config.grid_columns - 1) * config.grid_step.x + config.grid_step.x * 0.5) / ((longest - 1) * config.grid_step.x + config.grid_step.x * 0.5)
	for row: int in drawers.size():
		for column: int in drawers[row].size():
			var x: float = (column + (0.5 if row % 2 == 1 else 0.0)) * config.grid_step.x * share
			all[drawers[row][column]] = Vector3(config.grid_from.x + x, config.grid_from.y + row * config.grid_step.y, config.grid_radius * share)
	return all


## I mostri di ogni elemento (il primo che hanno), nell'ordine del roster.
static func drawers_of(monsters: Array[MonsterData]) -> Array[PackedInt32Array]:
	var drawers: Array[PackedInt32Array] = []
	for element: TypeData in FirstPage.CHART.elements():
		var drawer: PackedInt32Array = PackedInt32Array()
		for k: int in monsters.size():
			if monsters[k].elements(0)[0] == element:
				drawer.append(k)
		if not drawer.is_empty():
			drawers.append(drawer)
	return drawers


func _carve() -> void:
	_low.flat(EDGE, BONE)
	_low.flat(PANEL, Enamel.CONFIG.ink)
	_put(Vector2(LEFT, TITLE_AT), "Con chi parti?" if state.single else "Chi viene con te?", TITLE_SIZE, BONE)
	_grid()
	# Con le prove aperte, o una domanda a cui rispondere, lì sotto c'è il loro riquadro.
	if state.trials_open or state.sure != "":
		return
	_passives()
	var rows: Array[Array] = [["W A S D", "guarda", &"next", 0]]
	if not state.single and not state.team.is_empty():
		rows.append(["Esc", "lascia l'ultimo", &"back", 0])
	elif state.has_title:
		rows.append(["Esc", "torna al titolo", &"back", 0])
	if not state.trials.is_empty():
		rows.append(["P", "le prove", &"trials", 0])
	_keys(Vector2(LEFT, BOTTOM), rows, 26)


func _grid() -> void:
	var said: String = ""
	if not state.single:
		said = "%d di %d" % [state.team.size(), state.places]
	elif not state.missing_lines.is_empty():
		said = "%d di %d" % [state.monsters.size() - state.missing_lines.size(), state.monsters.size()]
	_put(COUNT_AT, said, 34, GOLD, 1.0)
	var all: PackedVector3Array = places(state.monsters, page.config)
	var bright: PackedInt32Array = brightest()
	for k: int in all.size():
		if k != state.looked:
			_one(_low, _mid, _mid_calls, k, Vector2(all[k].x, all[k].y), all[k].z, state.team.has(k) and not state.single, state.heat >= 0 and not bright.has(k))
	var mine: Vector3 = all[state.looked]
	var grown: float = lerpf(mine.z, page.config.looked_radius, 1.0 - pow(1.0 - clampf(_since / page.config.turn_seconds, 0.0, 1.0), 3.0))
	_one(_high, _ink, _ink_calls, state.looked, Vector2(mine.x, mine.y), grown, true, false)
	_high.gem(Vector2(mine.x, mine.y - grown - 2.0), 10.0, Enamel.tinted(GOLD), 1.0, 5.0)
	# Quello davanti prende il clic per primo.
	spots.reverse()
	if state.heat < 0:
		_keys(Vector2(LEFT, HEAT_AT), [["Tab", "chi ha più vita, potenza, portata…", &"heat", 0]] as Array[Array], 27)
	else:
		var x: float = LEFT + _put(Vector2(LEFT, HEAT_AT), "Tab", 27, GOLD) + 10.0
		x += _put(Vector2(x, HEAT_AT), "Chi ha più", 27, _lit(DIM, &"heat", 0)) + 8.0
		x += _put(Vector2(x, HEAT_AT), MonsterData.STAT_NAMES[state.heat].left(1).to_lower() + MonsterData.STAT_NAMES[state.heat].substr(1), 27, GOLD)
		_spot(Rect2(LEFT - 8.0, HEAT_AT - 29.0, x - LEFT + 16.0, 42.0), &"heat", 0)


func _one(sheet: EnamelSheet, canvas: Control, calls: Array[Callable], k: int, at: Vector2, radius: float, has_rim: bool, is_off: bool) -> void:
	var is_missing: bool = state.is_missing(k)
	_rhomb(sheet, canvas, calls, state.monsters[k], at, radius, has_rim or page.pointed() == [&"figure", k], is_off or is_missing, is_missing)
	_spot(Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), &"figure", k, true)
	if state.heat >= 0 and not is_missing:
		_put(at + Vector2(0.0, radius * 0.62 + 6.0), str(roundi(state.monsters[k].values.value(state.heat))), 24 if is_off else 30, DIM if is_off else GOLD, 0.5)
	elif not state.single and state.team.has(k):
		_put(at + Vector2(radius * 0.5, radius * 0.62), str(state.team.find(k) + 1), 34, GOLD, 0.5)
	elif k == state.newest:
		_put(at + Vector2(0.0, radius * 0.62 + 6.0), NEW_WORD, 24, GOLD, 0.5)


## Chi resta acceso in "Chi ha più…": i primi, e chi è pari all'ultimo di loro.
func brightest() -> PackedInt32Array:
	if state.heat < 0:
		return PackedInt32Array()
	var known: Array = range(state.monsters.size()).filter(func(k: int) -> bool: return not state.is_missing(k))
	var values: Array = known.map(func(k: int) -> float: return state.monsters[k].values.value(state.heat))
	values.sort()
	var least: float = values[maxi(values.size() - page.config.heat_count, 0)]
	return PackedInt32Array(known.filter(func(k: int) -> bool: return state.monsters[k].values.value(state.heat) >= least))


func _passives() -> void:
	if state.passives.is_empty() or state.is_missing(state.looked):
		return
	_put(Vector2(LEFT, PASSIVE_AT), "La sua passiva", 32, GOLD)
	var y: float = PASSIVE_AT + 42.0
	for k: int in state.passives.size():
		var is_in: bool = k == state.passive
		var top: float = y
		if is_in:
			_low.plate(Enamel.blade(Vector2(LEFT - 14.0, y - 31.0), Vector2(590.0, 42.0), -0.012, 20.0), tones_of(state.monster()), 5.0, Vector2(LEFT, y - 10.0), Vector2(640.0, y - 10.0), 42.0)
		_put(Vector2(LEFT + 8.0, y), str(k + 1), 27, BONE if is_in else GOLD)
		_put(Vector2(INSET, y), state.passives[k].display_name, 30, _lit(BONE if is_in else DIM, &"passive", k))
		y += 36.0
		if is_in:
			var passive: PassiveData = state.passives[k]
			var late: String = "%s." % passive.late_text() if passive.late_text() != "" else ""
			y = _say(Vector2(INSET, y), [[passive.description, BONE], [late, GOLD]] as Array[Array], 24, PASSIVE_ROOM)
			if passive.duel_text != "":
				y = _say(Vector2(INSET, y), [["Nel duello:", GOLD], [FirstPage.capital(passive.duel_text), DIM]] as Array[Array], 24, PASSIVE_ROOM)
			y += 8.0
		_spot(Rect2(LEFT - 14.0, top - 31.0, 590.0, y - top - 2.0), &"passive", k)

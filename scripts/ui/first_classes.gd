class_name FirstClasses
extends FirstPart
## Il secondo passo della prima schermata, "Come combatti?": le tre classi una sotto l'altra, quella guardata
## aperta con quanti mostri porta e cosa fa nell'orda e nel duello. Sotto, cosa si indossa (G, il guardaroba).

const PANEL: PackedVector2Array = [Vector2(-20.0, -20.0), Vector2(974.0, -20.0), Vector2(834.0, 1100.0), Vector2(-20.0, 1100.0)]
const EDGE: PackedVector2Array = [Vector2(-20.0, -20.0), Vector2(988.0, -20.0), Vector2(848.0, 1100.0), Vector2(-20.0, 1100.0)]
const KEYS: PackedStringArray = ["Z", "X", "C"]
const LEFT: float = 64.0
const INSET: float = 112.0
const SAYS_AT: float = 290.0
const SAYS_ROOM: float = 570.0
const ROOM: float = 740.0
const FIRST_AT: float = 158.0
const OPEN_TALL: float = 88.0
const SHUT_TALL: float = 66.0
const GAP: float = 12.0
const PLACES: int = 4
const HELP_TEXT: String = "In partita: Spazio apre il Focus, Tab la scheda dei mostri, R ricomincia con la stessa squadra, C torna qui."
const BOTTOM: float = 1054.0

var _since: float = INF
var _looked: int = -1


func _init() -> void:
	super()
	enters_from = Vector2(-1040.0, 0.0)


func is_moving() -> bool:
	return _since < page.config.turn_seconds


func advance(delta: float) -> void:
	if state != null and _looked != state.class_index:
		_looked = state.class_index
		_since = 0.0
	_since += delta


func _carve() -> void:
	_low.flat(EDGE, BONE)
	_low.flat(PANEL, Enamel.CONFIG.ink)
	_put(Vector2(LEFT, 112.0), "Come combatti?", 80, BONE)
	var y: float = FIRST_AT
	for k: int in state.classes.size():
		y = _one(k, y)
	y += 30.0
	if not state.left_out.is_empty():
		y = _say(Vector2(LEFT, y), [["Resta fuori %s." % " e ".join(Array(state.left_out).map(func(index: int) -> String: return state.monsters[index].name_at(0))), GOLD]] as Array[Array], 27, ROOM) + 4.0
	elif not state.single and state.team.size() < state.places:
		y = _say(Vector2(LEFT, y), [[state.missing, GOLD]] as Array[Array], 27, ROOM) + 4.0
	if state.worn != "":
		var top: float = y
		y = _say(Vector2(LEFT, y), [["G", GOLD], ["il guardaroba.", _lit(BONE, &"wardrobe", 0)], ["Adesso: %s." % state.worn, DIM]] as Array[Array], 27, ROOM) + 4.0
		_spot(Rect2(LEFT - 10.0, top - 30.0, ROOM, y - top), &"wardrobe", 0)
	_say(Vector2(LEFT, y), [[HELP_TEXT, DIM]] as Array[Array], 24, ROOM)
	var rows: Array[Array] = [["W S", "le altre classi", &"next", 0], ["Esc", "indietro", &"back", 0]]
	if not state.trials.is_empty():
		rows.append(["P", "le prove", &"trials", 0])
	# Con le prove aperte lì c'è il loro riquadro.
	if state.trials_open or state.sure != "":
		return
	_keys(Vector2(LEFT, BOTTOM), rows, 26)


func _one(k: int, y: float) -> float:
	var data: ClassData = state.classes[k]
	var is_open: bool = k == state.class_index
	var tall: float = OPEN_TALL if is_open else SHUT_TALL
	var share: float = 1.0 - pow(1.0 - clampf(_since / page.config.turn_seconds, 0.0, 1.0), 3.0)
	if is_open:
		_low.plate(Enamel.blade(Vector2(-20.0, y), Vector2(lerpf(700.0, 940.0, share), tall), -0.008, 24.0), Enamel.cloth_of(data.tamer_scarf), 7.0, Vector2(0.0, y + 40.0), Vector2(920.0, y + 40.0), tall)
	else:
		_low.flat(Enamel.blade(Vector2(-20.0, y), Vector2(720.0, tall), -0.008, 20.0), Color(0.17, 0.16, 0.19) if page.pointed() == [&"figure", k] else Color(0.11, 0.10, 0.12))
	_put(Vector2(LEFT, y + tall * 0.68), KEYS[k], 32, BONE if is_open else GOLD)
	_put(Vector2(INSET, y + tall * 0.68), data.display_name, 56 if is_open else 40, _lit(BONE if is_open else DIM, &"figure", k))
	var filled: EnamelTones = Enamel.tinted(GOLD)
	for n: int in PLACES:
		var has: bool = n < state.class_sizes[k]
		_low.gem(Vector2(560.0 + n * 40.0, y + tall * 0.5), 14.0, (filled if is_open else Enamel.dimmed(filled)) if has else Enamel.CONFIG.off, 1.0 if has else 0.0, 5.0)
	_spot(Rect2(0.0, y - 4.0, 930.0 if is_open else 720.0, tall + 8.0), &"figure", k)
	y += tall + GAP
	return _tell(k, y) if is_open else y


func _tell(k: int, y: float) -> float:
	var data: ClassData = state.classes[k]
	y += 26.0
	var count: int = state.class_sizes[k]
	var words: String = "%d mostri in campo, e %d in riserva." % [count, data.reserve_monsters]
	if not is_equal_approx(data.monster_damage_multiplier, 1.0):
		words += " Danno per %s." % String.num(data.monster_damage_multiplier, 2).replace(".", ",")
	_put(Vector2(INSET, y), words, 29, BONE)
	y += 42.0
	for line: String in [data.bonus_text, data.duel_text, data.charge_text, data.all_out_text]:
		var at: int = line.find(": ")
		_put(Vector2(INSET, y), line.left(at), 27, GOLD)
		y = _say(Vector2(SAYS_AT, y), [[FirstPage.capital(line.substr(at + 2)).replace(" · ", ", ").trim_suffix(".") + ".", BONE]] as Array[Array], 27, SAYS_ROOM) + 9.0
	return y

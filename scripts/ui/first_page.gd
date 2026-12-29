class_name FirstPage
extends MenuPage
## Le scritte della prima schermata: la domanda, i nomi sotto la fila, chi è in luce, i tre passi,
## la colonna di quello che se ne sa, i comandi in fondo. Riceve un FirstState e lo impagina: ogni
## colonna si stringe finché ci sta. Tiene anche i posti da cliccare (spot_at).

const CHART: TypeChart = preload("res://data/types/chart.tres")
## Quanti mostri hanno un tasto diretto (1-8); gli altri si raggiungono scorrendo.
const KEYED: int = 8
const HELP_TEXT: String = "In partita: Spazio apre il Focus, Tab la scheda dei mostri, R ricomincia con la stessa squadra, C torna qui, F1 il pannello di debug."
const ZONE_WORDS: PackedStringArray = ["Sta attorno a te.", "Sta nel campo, in mezzo ai nemici.", "Sta sul perimetro, lontano da te."]
const STEP_NAMES: PackedStringArray = ["Chi viene con te", "La passiva e le mosse", "La tua classe"]
const CLASS_KEYS: PackedStringArray = ["Z", "X", "C"]
const UNKNOWN: String = "???"
const NEW_WORD: String = "nuovo"
const EMBER: Color = Color(0.95, 0.51, 0.25)
const KEY: Color = Color(0.965, 0.64, 0.22)
const DUSK: Color = Color(0.78, 0.67, 0.6)
const BOTTOM: float = 1046.0
const TRIALS_WIDE: float = 1200.0
const TRIALS_STEP: float = 46.0
const KEY_SIZE: int = 24
const HELP_WIDTH: float = 720.0
const SHRINK: float = 0.95
const LINE: float = 1.2


class Item:
	var font: Font
	var at: Vector2
	var text: String
	var size: int
	var color: Color
	## Dove sta, sullo schermo.
	var box: Rect2


## Un posto da cliccare: cosa fa e su chi.
class Spot:
	var box: Rect2
	var what: StringName
	var which: int


@export var config: FirstScreenConfig

var _state: FirstState
var _stage: SunsetStage
var _items: Array[Item] = []
var _cloths: Array[Vector3] = []
var _spots: Array[Spot] = []
var _pointed: Array = [&"", -1]
var _share: float = 1.0
var _y: float = 0.0
var _column: Rect2


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	tint(CHART.elements())


func setup(stage: SunsetStage) -> void:
	_stage = stage


func show_state(state: FirstState) -> void:
	_state = state
	_lay_out()


## Il mouse è qui: il posto sotto si accende. Torna vero se è cambiato.
func point_at(place: Vector2) -> bool:
	var spot: Spot = spot_at(place)
	var now: Array = [spot.what, spot.which] if spot != null else [&"", -1]
	if now == _pointed:
		return false
	_pointed = now
	_lay_out()
	return true


func spot_at(place: Vector2) -> Spot:
	for spot: Spot in _spots:
		if spot.box.has_point(place):
			return spot
	return null


# --- Per le prove --------------------------------------------------------------------------

func items() -> Array[Item]:
	return _items


func spot_of(what: StringName, which: int = -1) -> Rect2:
	for spot: Spot in _spots:
		if spot.what == what and (which == -1 or spot.which == which):
			return spot.box
	return Rect2()


func spots(what: StringName) -> int:
	return _spots.filter(func(spot: Spot) -> bool: return spot.what == what).size()


## Tutto quello che c'è scritto, di fila.
func told() -> String:
	return " ".join(_items.map(func(item: Item) -> String: return item.text))


func column_end() -> float:
	return _y


func column() -> Rect2:
	return _column


func share() -> float:
	return _share


# --- Impaginare ----------------------------------------------------------------------------

func _lay_out() -> void:
	if _state == null:
		return
	_items.clear()
	_cloths.clear()
	_spots.clear()
	_question()
	_steps()
	if _state.step == FirstState.Step.CLASS:
		_class_row()
	elif _state.step == FirstState.Step.WHO:
		_row()
	_front_name()
	_fit_column()
	_commands()
	if _state.trials_open:
		_trials()
	queue_redraw()


func _question() -> void:
	var words: String = "Che domatore sei?"
	if _state.step == FirstState.Step.MOVES:
		words = "Cosa sa fare?"
	elif _state.step == FirstState.Step.WHO:
		words = "Con chi parti?" if _state.single else "Chi viene con te?"
	_put(NAME_FONT, Vector2(config.left, config.title_y), words, config.title_size, BONE)
	var y: float = config.title_y + 52.0
	if _state.step == FirstState.Step.WHO and not _state.missing_lines.is_empty():
		var kept: int = _state.monsters.size() - _state.missing_lines.size()
		_put(ElectricUi.small_font(), Vector2(config.left + 4.0, y), "%d di %d %s con te" % [kept, _state.monsters.size(), "è" if kept == 1 else "sono"], config.line_size, DUSK)
	if _state.single or _state.step == FirstState.Step.CLASS:
		return
	if _state.step == FirstState.Step.WHO:
		_put(ElectricUi.small_font(), Vector2(config.left + 4.0, y), "%d di %d" % [_state.team.size(), _state.places], config.line_size, DUSK)
		return
	# A squadra intera si guarda un mostro alla volta: i nomi di tutti, quello di adesso sulla stoffa.
	var x: float = config.left + 4.0
	for index: int in _state.team:
		var is_now: bool = index == _state.looked
		var wide: float = _put(NAME_FONT, Vector2(x, y + 8.0), _state.monsters[index].name_at(0), config.option_size, _lit(BONE if is_now else BONE.lerp(DUSK, 0.35), &"mate", index))
		if is_now:
			_cloths.append(Vector3(x - 4.0, y + 24.0, wide + 6.0))
		_spot(Rect2(x - 12.0, y - 30.0, wide + 24.0, 62.0), &"mate", index)
		x += wide + 44.0


# I tre passi, con quello che si è già scelto.
func _steps() -> void:
	var small: Font = ElectricUi.small_font()
	for k: int in STEP_NAMES.size():
		var y: float = config.steps_y + k * config.steps_line
		var is_now: bool = k == _state.step
		_put(small, Vector2(config.left, y), STEP_NAMES[k], config.steps_size, _lit(EMBER.lightened(0.15) if is_now else DUSK.darkened(0.22), &"step", k))
		var said: String = _chosen_words(k)
		var size_fit: int = ElectricUi.fit(small, said, config.steps_size - 5, config.steps_width, 0.0, 14)
		_put(small, Vector2(config.left, y + 25.0), said, size_fit, BONE if is_now else DUSK)
		_spot(Rect2(config.left - 12.0, y - 25.0, config.steps_width, config.steps_line - 2.0), &"step", k)


func _chosen_words(k: int) -> String:
	if k == FirstState.Step.CLASS:
		return _state.classes[_state.class_index].display_name if _state.class_index >= 0 else "ancora da scegliere"
	if _state.team.is_empty() or _state.single and _state.is_missing(_state.looked):
		return "ancora nessuno" if k == 0 else ""
	if k == FirstState.Step.WHO:
		return ", ".join(Array(_state.team).map(func(index: int) -> String: return _state.monsters[index].name_at(0)))
	if not _state.single and _state.step != FirstState.Step.MOVES:
		return "già pronte, se vuoi le cambi"
	var words: PackedStringArray = PackedStringArray()
	if not _state.passives.is_empty():
		words.append(_state.passives[_state.passive].display_name)
	for choice: int in _state.picked:
		words.append(_state.moves[choice].display_name)
	return ", ".join(words)


# I nomi sotto la fila, col tasto che li sceglie al volo.
func _row() -> void:
	var count: int = _state.monsters.size()
	for k: int in count:
		# Fuori dalla fila: arriva scorrendo.
		if k != _state.looked and not config.has_room(posmod(k - _state.looked, count), count):
			continue
		var place: Vector3 = _stage.place_of(k)
		_spot(_stage.body(_stage._monsters, k), &"figure", k)
		if k == _state.looked:
			continue
		var words: String = _name(k)
		var is_in: bool = not _state.single and _state.team.has(k)
		var color: Color = DUSK.darkened(0.3) if _state.is_missing(k) else EMBER
		_under(place.x, str(k + 1) if k < KEYED else "", words, BONE if is_in or k == _state.pointed else color, is_in)
		if k == _state.newest:
			_put(ElectricUi.small_font(), Vector2(place.x - _wide(ElectricUi.small_font(), NEW_WORD, 21) * 0.5, config.row_name_y + 27.0), NEW_WORD, 21, KEY)


func _name(index: int) -> String:
	return UNKNOWN if _state.is_missing(index) else _state.monsters[index].name_at(0)


func _class_row() -> void:
	for k: int in _state.classes.size():
		_spot(_stage.body(_stage._tamers, k), &"figure", k)
		if k != _state.class_index:
			_under(_stage.place_of(k).x, CLASS_KEYS[k], _state.classes[k].display_name, BONE if k == _state.pointed else EMBER, false)


func _under(x: float, key: String, words: String, color: Color, has_cloth: bool) -> void:
	var small: Font = ElectricUi.small_font()
	var key_wide: float = _wide(small, key, 21) + 8.0 if key != "" else 0.0
	var wide: float = _wide(NAME_FONT, words, config.row_name_size)
	var from: float = x - (key_wide + wide) * 0.5
	if key != "":
		_put(small, Vector2(from, config.row_name_y), key, 21, KEY)
	_put(NAME_FONT, Vector2(from + key_wide, config.row_name_y), words, config.row_name_size, color)
	if has_cloth:
		_cloths.append(Vector3(from + key_wide - 4.0, config.row_name_y + 15.0, wide))


func _front_name() -> void:
	var words: String = _state.tamer_class().display_name if _state.step == FirstState.Step.CLASS else _name(_state.looked)
	var room: float = config.columns[_state.step].position.x - config.name_x - 40.0
	if _state.step == FirstState.Step.CLASS:
		room = 640.0
	var fit: int = config.name_size
	while _wide(NAME_FONT, words, fit) > room:
		fit -= 4
	var wide: float = _put(NAME_FONT, Vector2(config.name_x, config.name_y), words, fit, BONE)
	# La stoffa sotto a chi è scelto: chi si guarda soltanto non ce l'ha ancora.
	if _state.step == FirstState.Step.WHO and _state.newest == _state.looked:
		_put(ElectricUi.small_font(), Vector2(config.name_x + 6.0, config.name_y - config.name_size * 0.78), NEW_WORD, config.line_size, KEY)
	if _state.step == FirstState.Step.WHO and _state.is_missing(_state.looked):
		return
	if _state.single or _state.step != FirstState.Step.WHO or _state.team.has(_state.looked):
		_cloths.append(Vector3(config.name_x - 6.0, config.name_y + 30.0, minf(wide + 24.0, room)))


# --- La colonna ----------------------------------------------------------------------------

func _fit_column() -> void:
	_column = config.columns[_state.step]
	_share = 1.0
	if _state.step == FirstState.Step.MOVES:
		# Si stringe quanto serve alla mossa più lunga da raccontare: passando il mouse da una
		# all'altra niente si sposta.
		var told_now: int = _state.told
		var before: Vector3i = Vector3i(_items.size(), _cloths.size(), _spots.size())
		for k: int in _state.moves.size():
			_state.told = k
			_try_column()
			_items.resize(before.x)
			_cloths.resize(before.y)
			_spots.resize(before.z)
		_state.told = told_now
	_try_column()


# Impagina la colonna, stringendola da com'è finché ci sta.
func _try_column() -> void:
	var items_before: int = _items.size()
	var cloths_before: int = _cloths.size()
	var spots_before: int = _spots.size()
	while true:
		_items.resize(items_before)
		_cloths.resize(cloths_before)
		_spots.resize(spots_before)
		_y = _column.position.y
		match _state.step:
			FirstState.Step.WHO:
				_tell_monster()
			FirstState.Step.MOVES:
				_tell_moves()
			FirstState.Step.CLASS:
				_tell_class()
		if _y <= _column.end.y or config.line_size * _share * SHRINK < config.least_size:
			return
		_share *= SHRINK


func _tell_monster() -> void:
	var data: MonsterData = _state.monster()
	var element: String = data.element_words()
	if _state.is_missing(_state.looked):
		_say([[element + ".", BONE], ["Non è ancora con te.", BONE]], config.line_size, 0.0)
		_say([["Fai un patto con una creatura così, nella brughiera.", DUSK]], config.line_size, 0.0)
		return
	_say([[element + ".", BONE], ["%s: %s" % [data.role, data.pitch], BONE]], config.line_size, 0.0)
	_say([[ZONE_WORDS[data.zone], DUSK]], config.line_size, 0.0)
	if TechniqueInfo.nature_line(data) != "":
		_say(_split(TechniqueInfo.nature_line(data) + "."), config.line_size, 0.0)
	for move: TechniqueData in data.signature_moves_at(0):
		_say([["Firma:", KEY], ["%s, %s." % [move.display_name, _numbers(move)], BONE]], config.line_size, 0.0)
	_say([["Forte su %s." % _names(true) if _names(true) != "" else "Non è forte su nessuno.", DUSK], ["Debole contro %s." % _names(false), DUSK]], config.line_size, 0.0)
	if _state.note != "":
		_say([[_state.note.trim_suffix(".") + ".", EMBER]], config.line_size, 0.0)


# Gli elementi che batte (o che lo battono), "A, B e C".
func _names(beats: bool) -> String:
	var own: Array[TypeData] = _state.monster().elements(0)
	var found: PackedStringArray = PackedStringArray()
	for other: TypeData in CHART.elements():
		if (CHART.beats(own, other) if beats else CHART.hits_weakness(other, own)):
			found.append(other.display_name)
	if found.size() < 2:
		return "".join(found)
	return "%s e %s" % [", ".join(found.slice(0, -1)), found[-1]]


# Cosa fa una passiva: nella partita e, più spento, nel duello.
func _passive_words(passive: PassiveData, is_in: bool) -> Array[Array]:
	var words: Array[Array] = [[passive.description, BONE if is_in else DUSK]]
	if passive.late_text() != "":
		words.append([passive.late_text() + ".", OCHRE if is_in else DUSK])
	if passive.duel_text != "":
		words.append(["Nel duello: " + passive.duel_text, DUSK])
	return words


func _tell_moves() -> void:
	_head("La sua passiva", "")
	for k: int in _state.passives.size():
		_option("", _state.passives[k].display_name, "", k == _state.passive, &"passive", k, _passive_words(_state.passives[k], k == _state.passive))
	_y += 14.0 * _share
	_head("Le sue mosse", "%d di %d" % [_state.picked.size(), _state.move_count])
	for k: int in _state.moves.size():
		var move: TechniqueData = _state.moves[k]
		var is_in: bool = _state.picked.has(k)
		var element: TypeData = move.element_in(_state.monster(), 0)
		var words: Array[Array] = []
		if element != null and element != _state.monster().primary_type:
			words.append([element.display_name + ".", BONE])
		# Una mossa comune si racconta solo quando la si guarda: per sei descrizioni non c'è posto.
		if not _is_common(move):
			words.append([_does(move, element) + ".", BONE if is_in else DUSK])
		_option(MoveChoice.start_key_name(k), move.display_name, _numbers(move), is_in, &"move", k, words)
	for move: TechniqueData in _state.monster().signature_moves_at(0):
		_say([["%s, la sua firma, ce l'ha già." % move.display_name, KEY], ["%s: %s." % [_capital(_numbers(move)), _low(_does(move, move.element_in(_state.monster(), 0)))], DUSK]], config.note_size, 10.0)
	_tell_all(_state.moves[_state.told])


func _is_common(move: TechniqueData) -> bool:
	return _state.monster().common_moves != null and _state.monster().common_moves.entries.any(func(entry: MoveEntry) -> bool: return entry.move == move)


# Tutto quello che si sa della mossa guardata: carattere, duello, aiuto.
func _tell_all(move: TechniqueData) -> void:
	_y += 16.0 * _share
	_head(move.display_name, "")
	if _is_common(move):
		_say([["La imparano tutti.", KEY], [_capital(_does(move, move.element_in(_state.monster(), 0))) + ".", BONE]], config.note_size, 0.0)
	if TechniqueInfo.trains_line(move) != "":
		_say([[TechniqueInfo.trains_line(move) + ".", BONE]], config.note_size, 0.0)
	if _state.has_characters and move.character != null:
		_say([[move.character.display_name + ".", KEY], ["%s, %s." % [_capital(move.character.when_text), move.character.text], BONE]], config.note_size, 0.0)
	# Come aiuta lo dice per intero la seconda frase: nella prima sarebbe scritto due volte.
	for line: String in [TechniqueInfo.duel_line(move).get_slice(" · se attacca il boss", 0), TechniqueInfo.help_line(move)]:
		if line != "":
			_say(_split(line), config.note_size, 0.0)


func _tell_class() -> void:
	var data: ClassData = _state.tamer_class()
	_say([[_capital(_team_words(maxi(_state.class_index, 0))) + ".", BONE]], config.line_size + 6, 0.0)
	for line: String in [data.bonus_text, data.duel_text, data.charge_text, data.all_out_text]:
		_say(_split(line), config.line_size, 12.0)
	if not _state.left_out.is_empty():
		_say([["Resta fuori %s." % " e ".join(Array(_state.left_out).map(func(index: int) -> String: return _state.monsters[index].name_at(0))), EMBER]], config.line_size, 18.0)
	elif not _state.single and _state.team.size() < _state.places:
		_say([[_state.missing, EMBER]], config.line_size, 18.0)
	if _state.worn != "":
		var top: float = _y + 18.0 * _share
		_say([["G", KEY], ["il guardaroba.", _lit(BONE, &"wardrobe", 0)], ["Adesso: %s." % _state.worn, DUSK]], config.line_size, 18.0)
		_spot(Rect2(_column.position.x - 10.0, top, _column.size.x, _y - top + 6.0), &"wardrobe", 0)


## "3 mostri in campo", e quanto danno fanno se cambia.
func _team_words(k: int) -> String:
	var words: String = "%d mostri in campo" % _state.class_sizes[k]
	var damage: float = _state.classes[k].monster_damage_multiplier
	return words if is_equal_approx(damage, 1.0) else "%s, danno per %s" % [words, String.num(damage, 2).replace(".", ",")]


# "Nell'orda: ..." con le prime parole accese; i puntini diventano virgole.
func _split(line: String) -> Array[Array]:
	var plain: String = line.replace(" · ", ", ").trim_suffix(".") + "."
	var at: int = plain.find(": ")
	if at == -1:
		return [[plain, BONE]]
	return [[plain.left(at + 1), KEY], [_capital(plain.substr(at + 2)), BONE]]


static func _numbers(move: TechniqueData) -> String:
	var said: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in MoveChoice.numbers(move):
		said.append("ogni %s" % row[1] if row[0] == "RICARICA" else "%s %s" % [row[0].to_lower(), row[1]])
	return ", ".join(said)


static func _does(move: TechniqueData, element: TypeData) -> String:
	var said: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element)).replace(" · ", ", ").trim_suffix(".")
	return said if said != "" else "Solo danno"  # Whiplash


static func _capital(said: String) -> String:
	return said.left(1).to_upper() + said.substr(1)


static func _low(said: String) -> String:
	return said.left(1).to_lower() + said.substr(1)


func _head(words: String, right_words: String) -> void:
	var size_now: int = roundi(config.head_size * _share)
	_y += size_now * 0.95
	_put(NAME_FONT, Vector2(_column.position.x, _y), words, size_now, EMBER)
	if right_words != "":
		var small: int = maxi(roundi(config.line_size * _share), config.least_size)
		_put(ElectricUi.small_font(), Vector2(_column.end.x - _wide(ElectricUi.small_font(), right_words, small), _y), right_words, small, DUSK)
	_y += size_now * 0.22


# Una scelta: tasto, nome (sulla stoffa se è presa), numeri a destra, cosa fa.
func _option(key: String, words: String, numbers: String, is_in: bool, what: StringName, which: int, says: Array[Array]) -> void:
	var small: Font = ElectricUi.small_font()
	var top: float = _y
	var size_now: int = roundi(config.option_size * _share)
	var least: int = maxi(roundi(config.note_size * _share), config.least_size)
	var x: float = _column.position.x
	_y += size_now * 0.98
	if key != "":
		_put(small, Vector2(x, _y), key, least + 2, KEY)
	x += 34.0
	var wide: float = _put(NAME_FONT, Vector2(x, _y), words, size_now, _lit(BONE if is_in else DUSK.darkened(0.12), what, which))
	if is_in:
		_cloths.append(Vector3(x - 4.0, _y + 11.0 * _share, wide + 4.0))
	if numbers != "":
		_put(small, Vector2(_column.end.x - _wide(small, numbers, least + 1), _y), numbers, least + 1, BONE if is_in else DUSK)
	_y += 14.0 * _share
	if not says.is_empty():
		_say(says, config.note_size, 0.0, 34.0)
	_y += 5.0 * _share
	_spot(Rect2(_column.position.x - 10.0, top, _column.size.x + 20.0, _y - top), what, which)


func _say(pieces: Array[Array], size_wanted: int, before: float, inset: float = 0.0) -> void:
	var fit: int = maxi(roundi(size_wanted * _share), config.least_size)
	_y += before * _share
	for words: Array in _wrap(pieces, fit, _column.size.x - inset):
		_y += fit * LINE
		var at: Vector2 = Vector2(_column.position.x + inset, _y)
		for word: Array in words:
			_put(ElectricUi.small_font(), at, word[0], fit, word[1])
			at.x += _wide(ElectricUi.small_font(), (word[0] as String) + " ", fit)


# --- In fondo, e in alto a destra ----------------------------------------------------------

func _commands() -> void:
	var rows: Array[Array] = []
	if _state.sure != "":
		var asked: float = _put(ElectricUi.small_font(), Vector2(config.left, BOTTOM), _state.sure, KEY_SIZE, BONE)
		_line([["INVIO", "sì", &"yes", 0], ["ESC", "no", &"no", 0]] as Array[Array], Vector2(config.left + asked + 40.0, BOTTOM))
		return
	match _state.step:
		FirstState.Step.WHO:
			rows.append(["A D", "guarda gli altri", &"next", 0])
		FirstState.Step.MOVES:
			if not _state.single and _state.team.size() > 1:
				rows.append(["A D", "un altro mostro", &"next", 0])
			if _state.passives.size() > 1:
				rows.append(["W S", "l'altra passiva", &"other", 0])
			if _state.monster().has_two_elements(0):
				rows.append(["J", own_words(_state.monster()), &"element", 0])
		FirstState.Step.CLASS:
			rows.append(["A D", "le altre classi", &"next", 0])
	rows.append(["INVIO", _state.go, &"go", 0])
	if _state.step != FirstState.Step.WHO:
		rows.append(["ESC", "indietro", &"back", 0])
	elif not _state.single and not _state.team.is_empty():
		rows.append(["ESC", "lascia l'ultimo", &"back", 0])
	elif _state.has_title:
		rows.append(["ESC", "torna al titolo", &"back", 0])
	if not _state.trials.is_empty():
		rows.append(["P", "chiudi le prove" if _state.trials_open else "le prove", &"trials", 0])
	_line(rows, Vector2(config.left, BOTTOM))
	if _state.step == FirstState.Step.CLASS:
		var small: Font = ElectricUi.small_font()
		var lines: Array[Array] = _wrap([[HELP_TEXT, DUSK.darkened(0.2)]], 19, HELP_WIDTH)
		for k: int in lines.size():
			var words: String = " ".join(lines[k].map(func(word: Array) -> String: return word[0]))
			_put(small, Vector2(config.right - HELP_WIDTH, BOTTOM - (lines.size() - 1 - k) * 22.0), words, 19, DUSK.darkened(0.2))


## Per chi ha due elementi: quale usa per le mosse che prendono il suo (tasto J).
static func own_words(data: MonsterData, stage: int = 0) -> String:
	return "Assalto e Stuzzica di %s" % data.own_element(stage).display_name


# Le prove, in un angolo: si aprono con P, ma i loro tasti valgono sempre.
func _trials() -> void:
	var rows: Array[Array] = []
	for k: int in _state.trials.size():
		rows.append([_state.trials[k][1], _state.trials[k][2], &"trial", k])
	# In una riga sola, se non arriva al titolo; se no in due.
	var each: int = rows.size() if _trials_wide(rows) <= TRIALS_WIDE else ceili(rows.size() / 2.0)
	var lines: int = ceili(rows.size() / float(maxi(each, 1)))
	for k: int in lines:
		var some: Array[Array] = rows.slice(k * each, (k + 1) * each)
		_line(some, Vector2(config.right - _trials_wide(some), 62.0 + k * TRIALS_STEP))


func _trials_wide(rows: Array[Array]) -> float:
	var wide: float = -34.0
	for row: Array in rows:
		wide += _wide(ElectricUi.small_font(), row[0], KEY_SIZE) + 8.0 + _wide(ElectricUi.small_font(), row[1], KEY_SIZE) + 34.0
	return wide


func _line(rows: Array[Array], at: Vector2) -> void:
	var small: Font = ElectricUi.small_font()
	for row: Array in rows:
		var from: float = at.x
		at.x += _put(small, at, row[0], KEY_SIZE, KEY) + 8.0
		at.x += _put(small, at, row[1], KEY_SIZE, _lit(BONE.darkened(0.12), row[2], row[3]))
		_spot(Rect2(from - 10.0, at.y - 29.0, at.x - from + 20.0, 42.0), row[2], row[3])
		at.x += 34.0


# --- Attrezzi ------------------------------------------------------------------------------

# Sotto il mouse si accende.
func _lit(color: Color, what: StringName, which: int) -> Color:
	return Color.WHITE if _pointed == [what, which] else color


func _put(font: Font, at: Vector2, words: String, size_now: int, color: Color) -> float:
	var wide: float = _wide(font, words, size_now)
	if words == "":
		return 0.0
	var item: Item = Item.new()
	item.font = font
	item.at = at
	item.text = words
	item.size = size_now
	item.color = color
	item.box = Rect2(at.x, at.y - size_now * 0.72, wide, size_now * 0.9)
	_items.append(item)
	return wide


func _spot(box: Rect2, what: StringName, which: int) -> void:
	var spot: Spot = Spot.new()
	spot.box = box
	spot.what = what
	spot.which = which
	_spots.append(spot)


func _draw() -> void:
	for cloth: Vector3 in _cloths:
		_cloth(Vector2(cloth.x, cloth.y), cloth.z)
	for item: Item in _items:
		_text(item.font, item.at, item.text, item.size, item.color)

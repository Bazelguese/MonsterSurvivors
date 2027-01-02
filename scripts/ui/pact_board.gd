class_name PactBoard
extends FieldBoard
## Le scritte del patto, sotto cui si vede il campo (PactFilm): in alto la domanda, in basso lo strappo nero con le
## scelte come lame, e di quella guardata tutto quello che se ne sa. Le quattro pagine (prezzo, passiva, chi lasci,
## mosse d'inizio) sono fatte uguali: cambia quello che si guarda. Se la scena non si gira (is_filmed spento) dietro
## c'è PactBackdrop. Solo disegno: i testi li prepara PactScreen. Tempo reale.

const SLOT_LEFT: float = 34.0
const SLOT_RIGHT: float = 1900.0
const SLOT_TOP: float = 716.0
## Le lame seguono lo strappo, che sale verso destra.
const SLOT_RISE: float = 32.0
const SLOT_TALL: float = 94.0
const SLOT_GAP: float = 20.0
const SLOT_TURN: float = -0.016
const SLOT_UP: float = 22.0
## Quanto si allarga quella guardata, quando sono tante.
const SLOT_MORE: float = 0.5
const MANY: int = 4
const NAME: int = 54
const KEY: int = 40
## Sotto questa non si scrive.
const LEAST: int = 24
const LAST_END: float = 1886.0
const LINES_AT: Vector2 = Vector2(64.0, 868.0)
const LINES_ROOM: float = 1130.0
const LINES_END: float = 1064.0
const LINE_SIZES: PackedInt32Array = [30, 29, 28, 27, 26, 25, 24]
const RIGHT: float = 1270.0
const RIGHT_END: float = 1876.0
const NUMBERS_AT: float = 872.0
const NUMBER_STEP: float = 46.0
const ASIDE: int = 25
const ASIDE_STEP: float = 29.0
## Il nome di chi è libera.
const WORD_AT: Vector2 = Vector2(120.0, 900.0)
const WORD: int = 190
const WORD_ROOM: float = 1100.0
const WORD_TURN: float = -0.04
const WORD_SECONDS: float = 0.22


## Una scelta.
class Item:
	var key: String = ""
	var name: String = ""
	var tones: EnamelTones = Enamel.CONFIG.off
	## Dove se ne prendono più d'una: 1 = presa, 0 = no, -1 = qui non si usa.
	var picked: int = -1
	## Cosa se ne sa: [testo, colore]. E in fondo, solo se ci sta.
	var lines: Array[Array] = []
	var spare: String = ""
	## A destra: [etichetta, prima ("" = non c'è), dopo], e sotto altre righe [testo, colore].
	var numbers: Array[PackedStringArray] = []
	var aside: Array[Array] = []
	var picture: Texture2D


## Il campo si vede: niente raggi.
var is_filmed: bool = false:
	set(value):
		is_filmed = value
		_back.visible = not value

var _items: Array[Item] = []
var _torn: bool = false
var _back: PactBackdrop = PactBackdrop.new()
var _word: EnamelWord = EnamelWord.new()
var _word_in: float = 0.0
var _said: String = ""


func _init() -> void:
	super()
	add_child(_back)
	move_child(_back, 0)
	add_child(_word)
	_word.visible = false
	pointed.connect(_show_back)


## torn: al prezzo la creatura è strappata a metà (serve solo senza la scena).
func open(title_text: String, items: Array[Item], start: int, restart: bool, torn: bool) -> void:
	_title = title_text
	_side_text = ""
	_items = items
	_torn = torn
	_open(items.size(), start, restart)


## Le stesse scelte con altre cose scritte (una mossa presa o lasciata).
func refresh(items: Array[Item]) -> void:
	if is_same(items, _items):
		_paint()


func items() -> Array[Item]:
	return _items


## Il nome di chi è libera, grande; "" = via.
func say(text: String, tones: EnamelTones) -> void:
	_said = text
	_word_in = 0.0
	_word.visible = text != ""
	if text != "":
		_word.say(text, WORD_AT, Enamel.fit(text, WORD, WORD_ROOM), tones, WORD_TURN)
		visible = true


func shown_word() -> String:
	return _said


func word_rooms() -> Array[Rect2]:
	return _word.rooms()


func backdrop() -> PactBackdrop:
	return _back


func _process(delta: float) -> void:
	super(delta)
	if _said != "":
		visible = true
		_word_in = minf(_word_in + delta / WORD_SECONDS, 1.0)
		_word.position.x = -260.0 * pow(1.0 - _word_in, 3.0)
		_word.modulate.a = _word_in


func _show_back(k: int) -> void:
	if not is_filmed and k >= 0 and k < _items.size():
		_back.show_one(_items[k].picture, _items[k].tones, _torn)


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var more: float = SLOT_MORE if _items.size() > MANY else 0.0
	var narrow: float = (SLOT_RIGHT - SLOT_LEFT + SLOT_GAP) / (_items.size() + more) - SLOT_GAP
	var x: float = SLOT_LEFT
	for n: int in k:
		x += narrow + (narrow + SLOT_GAP) * more * share_of(n, at_rest) + SLOT_GAP
	var share: float = share_of(k, at_rest)
	return Rect2(x, SLOT_TOP - SLOT_RISE * k / _items.size() - SLOT_UP * share, narrow + (narrow + SLOT_GAP) * more * share - 30.0, SLOT_TALL)


# --- Le scritte -----------------------------------------------------------------------------------

## Tutte le scritte, meno la banda in alto: [testo, grandezza, dove comincia, colore, giro, ombra].
func texts() -> Array[Array]:
	var out: Array[Array] = []
	var paper: Color = Enamel.CONFIG.paper
	for k: int in _items.size():
		var is_lit: bool = k == _cursor
		var rect: Rect2 = rect_of(k)
		var at: Vector2 = rect.position + Vector2(34.0, 65.0)
		var key_wide: float = Enamel.wide(_items[k].key, KEY)
		var room: float = rect_of(k, true).size.x - 34.0 - key_wide - 14.0 - 34.0
		# L'ultima lama arriva al bordo: il nome no.
		room = minf(room, LAST_END - at.x - key_wide - 14.0)
		out.append([_items[k].key, KEY, at, Enamel.CONFIG.bright if is_lit else ChoiceSlab.DIM, SLOT_TURN, true])
		out.append([_items[k].name, maxi(Enamel.fit(_items[k].name, NAME, room), LEAST), at + Vector2(key_wide + 14.0, 0.0), paper if is_lit else Color(0.78, 0.76, 0.74), SLOT_TURN, true])
	if _cursor < 0 or _cursor >= _items.size():
		return out
	var item: Item = _items[_cursor]
	_tell_lines(out, item)
	var y: float = NUMBERS_AT
	for row: PackedStringArray in item.numbers:
		var last: int = 64 if item.numbers.size() == 1 else 50
		var from: float = RIGHT_END - Enamel.wide(row[2], last)
		out.append([row[2], last, Vector2(from, y + 10.0), Enamel.CONFIG.bright, 0.0, true])
		if row[1] != "":
			from = _arrow_at(row, last) - 22.0 - Enamel.wide(row[1], 44)
			out.append([row[1], 44, Vector2(from, y + 6.0), paper, 0.0, true])
		out.append([row[0], Enamel.fit(row[0], 28, from - RIGHT - 20.0), Vector2(RIGHT, y), ChoiceSlab.DIM, 0.0, false])
		y += NUMBER_STEP
	y -= 8.0
	for row: Array in item.aside:
		for piece: String in Enamel.wrapped(row[0], ASIDE, RIGHT_END - RIGHT):
			out.append([piece, ASIDE, Vector2(RIGHT, y), row[1], 0.0, false])
			y += ASIDE_STEP
	return out


func _arrow_at(row: PackedStringArray, last: int) -> float:
	return RIGHT_END - Enamel.wide(row[2], last) - 62.0


# Alla grandezza più grande che ci sta; la riga in più solo se resta posto.
func _tell_lines(out: Array[Array], item: Item) -> void:
	for spare: bool in [item.spare != "", false]:
		for line: int in LINE_SIZES:
			var rows: Array[Array] = []
			for part: Array in item.lines + ([[item.spare, ChoiceSlab.DIM]] if spare else []):
				for piece: String in str(part[0]).split("\n", false):
					for row: String in Enamel.wrapped(piece, line, LINES_ROOM):
						rows.append([row, part[1]])
			var step: float = line + 7.0
			if LINES_AT.y + step * (rows.size() - 1) > LINES_END and (spare or line != LINE_SIZES[-1]):
				continue
			for k: int in rows.size():
				out.append([rows[k][0], line, LINES_AT + Vector2(0.0, step * k), rows[k][1], 0.0, false])
			return


# --- I pezzi --------------------------------------------------------------------------------------

func _carve_board() -> void:
	_carve_tear()
	for k: int in _items.size():
		var rect: Rect2 = rect_of(k)
		_carve_one(rect, _items[k].tones, SLOT_TURN, Vector2(44.0, 20.0), share_of(k, false), 9.0)
		if _items[k].picked == 1:
			_high.gem(rect.position + Vector2(rect.size.x - 28.0, 2.0), 18.0, Enamel.CONFIG.charge, 1.0, 5.0)
	if _cursor < 0 or _cursor >= _items.size():
		return
	var numbers: Array[PackedStringArray] = _items[_cursor].numbers
	for k: int in numbers.size():
		if numbers[k][1] != "":
			var at: Vector2 = Vector2(_arrow_at(numbers[k], 64 if numbers.size() == 1 else 50), NUMBERS_AT + NUMBER_STEP * k - 10.0)
			_high.flat(PackedVector2Array([at + Vector2(0.0, -14.0), at + Vector2(28.0, 0.0), at + Vector2(0.0, 14.0)]), Enamel.CONFIG.paper)

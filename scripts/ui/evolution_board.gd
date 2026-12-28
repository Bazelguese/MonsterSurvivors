class_name EvolutionBoard
extends Control
## Lo sfondo dell'evoluzione (smalto, passo S5, bozzetto H2). A sinistra, fino a uno strappo, i raggi
## dell'elemento col mostro nuovo enorme; quello di prima è piccolo, su uno strappo suo; il nome nuovo è a
## lettere ritagliate. A destra di quanto cresce e la firma nuova; in mezzo ci stanno le strade (EvolutionScreen).
## Nella pagina della firma lo strappo si sposta a sinistra e la destra diventa nera, coi testi della domanda.
## Solo disegno: i testi li prepara EvolutionScreen. Tempo reale.

const RIP: PackedVector2Array = [Vector2(1180, -20), Vector2(1080, 150), Vector2(1186, 300), Vector2(1050, 470), Vector2(1146, 640), Vector2(1010, 820), Vector2(1060, 1100)]
## Di quanto lo strappo va a sinistra nella pagina della firma.
const RIP_BACK: float = 360.0
const ROOM: Rect2 = Rect2(300.0, 140.0, 740.0, 670.0)
const ROOM_SIGNATURE: Rect2 = Rect2(70.0, 160.0, 600.0, 600.0)
const EVOLVES_AT: Vector2 = Vector2(56.0, 96.0)
const EVOLVES: int = 62
const EVOLVES_ROOM: float = 700.0
const STAGE_AT: Vector2 = Vector2(86.0, 200.0)
const STAGE_STEP: float = 72.0
const HOW: int = 30
const OLD_AT: Vector2 = Vector2(180.0, 596.0)
const OLD_NAME: int = 46
const LETTERS_AT: Vector2 = Vector2(110.0, 962.0)
const LETTERS: float = 190.0
const LETTERS_ROOM: float = 900.0
const LETTERS_ROOM_SIGNATURE: float = 560.0
const GAIN_AT: Vector2 = Vector2(1300.0, 124.0)
const GAIN: int = 118
const LINE: int = 28
const LINE_STEP: float = 34.0
const SIDE_ROOM: float = 640.0
const HINT_AT: Vector2 = Vector2(1236.0, 186.0)
const NEWS_AT: Vector2 = Vector2(1236.0, 966.0)
const TITLE_AT: Vector2 = Vector2(890.0, 92.0)
const TITLE: int = 60
const TITLE_ROOM: float = 970.0
const SIGNATURE_LINE: int = 26
const SIGNATURE_STEP: float = 31.0
const SECONDS: float = 0.26
const POP_SECONDS: float = 0.2

var _is_signature: bool = false
var _old_name: String = ""
var _old_picture: Texture2D
var _name: String = ""
var _picture: Texture2D
var _tones: EnamelTones = Enamel.CONFIG.off
var _stage: int = 1
var _stages: int = 3
var _how: String = ""
var _gain: String = ""
var _hint: String = ""
var _news: Array[Array] = []  # [testo, colore]
var _title: String = ""
var _notes: Array[Array] = []
var _enter: float = 1.0
var _pop: float = 1.0
var _back: float = 0.0
var _low: EnamelSheet = EnamelSheet.new()
var _faces: Control = Control.new()
var _high: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()
var _word: EnamelWord = EnamelWord.new()


func _init() -> void:
	for part: Control in [self, _low, _faces, _high, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if part != self:
			add_child(part)
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_faces.draw.connect(_draw_faces)
	_ink.draw.connect(_write)
	add_child(_word)


## Chi cambia: nomi, disegni, stadio nuovo (da 1), quanti stadi ha, come ci è arrivato, di quanto cresce.
func set_change(old_name: String, old_picture: Texture2D, new_name: String, picture: Texture2D, tones: EnamelTones, stage: int, stages: int, how: String, gain: String) -> void:
	_old_name = old_name
	_old_picture = old_picture
	_name = new_name
	_picture = picture
	_tones = tones
	_stage = stage
	_stages = stages
	_how = how
	_gain = gain


## Le strade, o "Continua". hint: cosa vuol dire; news: la firma nuova, [testo, colore].
func show_change(hint: String, news: Array[Array], restart: bool) -> void:
	_is_signature = false
	_hint = hint
	_news = news
	if restart:
		_enter = 0.0
		_pop = 0.0
		_back = 0.0
	_paint()


## La firma coi posti pieni: la domanda e quello che c'è da sapere, [testo, colore].
func show_signature(title: String, notes: Array[Array]) -> void:
	_is_signature = true
	_title = title
	_notes = notes
	_paint()


# --- Per le prove ------------------------------------------------------------------------------

func shown_name() -> String:
	return _name


func shown_picture() -> Texture2D:
	return _picture


func shown_before() -> String:
	return "" if _is_signature else _old_name


## Tutte le scritte: [testo, grandezza, dove comincia, colore]. Il nome a lettere ritagliate è a parte.
func texts() -> Array[Array]:
	var out: Array[Array] = []
	var colors: EnamelConfig = Enamel.CONFIG
	if _is_signature:
		out.append([_title, Enamel.fit(_title, TITLE, TITLE_ROOM), TITLE_AT, colors.paper])
		_lines(out, _notes, TITLE_AT + Vector2(4.0, 40.0), SIGNATURE_LINE, SIGNATURE_STEP, TITLE_ROOM)
		return out
	var evolves: String = "%s evolve in" % _old_name
	out.append([evolves, Enamel.fit(evolves, EVOLVES, EVOLVES_ROOM), EVOLVES_AT, colors.paper])
	out.append(["stadio %d" % _stage, 46, STAGE_AT + Vector2(STAGE_STEP * _stages - 14.0, 15.0), colors.paper])
	out.append([_how, Enamel.fit(_how, HOW, 460.0), STAGE_AT + Vector2(-26.0, 74.0), _tones.tones[4]])
	out.append([_old_name, Enamel.fit(_old_name, OLD_NAME, 270.0), Vector2(OLD_AT.x - Enamel.wide(_old_name, Enamel.fit(_old_name, OLD_NAME, 270.0)) * 0.5, OLD_AT.y + 196.0), Color(0.86, 0.84, 0.9)])
	if _gain != "":
		out.append([_gain, GAIN, GAIN_AT, colors.paper])
		out.append(["a tutte le statistiche", 38, GAIN_AT + Vector2(Enamel.wide(_gain, GAIN) + 24.0, -8.0), colors.bright])
	if _hint != "":
		_lines(out, [[_hint, colors.paper]], HINT_AT, LINE - 1, LINE_STEP, SIDE_ROOM)
	_lines(out, _news, NEWS_AT, LINE, LINE_STEP, SIDE_ROOM)
	return out


static func _lines(out: Array[Array], rows: Array, at: Vector2, size_px: int, step: float, room: float) -> void:
	var y: float = at.y
	for row: Array in rows:
		for piece: String in Enamel.wrapped(row[0], size_px, room):
			out.append([piece, size_px, Vector2(at.x, y), row[1]])
			y += step


## Dove finiscono le righe della domanda: sotto cominciano le mosse.
func notes_end() -> float:
	return (texts()[-1][2] as Vector2).y


func letters() -> Array[Array]:
	var text: String = _name + "!"
	var room: float = LETTERS_ROOM_SIGNATURE if _is_signature else LETTERS_ROOM
	var big: float = LETTERS * minf(1.0, room / EnamelLetters.width(text, LETTERS))
	return EnamelLetters.placed(text, LETTERS_AT, big, 0.0 if _is_signature else 5.0)


# --- Disegno -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var goal: float = 1.0 if _is_signature else 0.0
	if _enter >= 1.0 and _pop >= 1.0 and _back == goal:
		return
	_enter = minf(_enter + delta / SECONDS, 1.0)
	if _enter >= 0.6:
		_pop = minf(_pop + delta / POP_SECONDS, 1.0)
	_back = move_toward(_back, goal, delta / SECONDS)
	_paint()


func _paint() -> void:
	position.x = -1300.0 * pow(1.0 - _enter, 3.0)
	_carve()
	_faces.queue_redraw()
	_ink.queue_redraw()


func _slide() -> float:
	return smoothstep(0.0, 1.0, _back)


func _left_side(by: float) -> PackedVector2Array:
	var out: PackedVector2Array = Enamel.shifted(RIP, Vector2(by - RIP_BACK * _slide(), 0.0))
	return out + PackedVector2Array([Vector2(-1400.0, 1100.0), Vector2(-1400.0, -20.0)])


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_low.begin()
	_high.begin()
	if _is_signature:
		var dark: PackedVector2Array = Enamel.shifted(RIP, Vector2(-RIP_BACK * _slide(), 0.0))
		_low.flat(dark + PackedVector2Array([Vector2(1960.0, 1100.0), Vector2(1960.0, -20.0)]), colors.ink)
	_low.flat(_left_side(30.0), colors.shadow)
	_low.flat(_left_side(16.0), colors.paper)
	_low.rays(_left_side(0.0), _tones, _room().get_center(), 0.05, 620.0, 0.0)
	if not _is_signature:
		var spot: PackedVector2Array = Enamel.shifted(PackedVector2Array([Vector2(-164.0, -130.0), Vector2(-6.0, -166.0), Vector2(166.0, -146.0), Vector2(152.0, 40.0), Vector2(168.0, 146.0), Vector2(-146.0, 162.0), Vector2(-172.0, 20.0)]), OLD_AT)
		_low.flat(Enamel.shifted(spot, Vector2(8.0, 10.0)), colors.shadow)
		_low.rays(spot, Enamel.dimmed(_tones), OLD_AT, 0.3, 130.0, 9.0)
		_high.flat(Enamel.shifted(PackedVector2Array([Vector2(-168.0, 148.0), Vector2(150.0, 136.0), Vector2(164.0, 214.0), Vector2(-158.0, 226.0)]), OLD_AT), colors.ink)
		var wide: float = Enamel.wide(texts()[0][0], texts()[0][1])
		_high.flat(PackedVector2Array([Vector2(-40.0, 26.0), Vector2(200.0, 14.0), Vector2(wide + 110.0, 20.0), Vector2(wide + 84.0, 124.0), Vector2(-40.0, 136.0)]), colors.ink)
		var end: float = STAGE_STEP * _stages + maxf(Enamel.wide("stadio %d" % _stage, 46), Enamel.wide(_how, HOW) - STAGE_STEP * _stages) + 90.0
		_high.flat(PackedVector2Array([Vector2(-40.0, 150.0), Vector2(end + 20.0, 144.0), Vector2(end, 296.0), Vector2(-40.0, 302.0)]), colors.ink)
		for k: int in _stages:
			_high.gem(STAGE_AT + Vector2(STAGE_STEP * k, 0.0), 28.0, colors.charge if k < _stage else colors.off, 1.0, 6.0)
		if _gain != "":
			_high.flat(PackedVector2Array([Vector2(1240.0, 40.0), Vector2(1420.0, 18.0), Vector2(1960.0, 10.0), Vector2(1960.0, 136.0), Vector2(1262.0, 148.0)]), colors.ink)
		if _hint != "":
			_high.flat(_shard(HINT_AT, _last(HINT_AT.x, 0.0, 400.0)), colors.ink)
		if not _news.is_empty():
			_high.flat(_shard(NEWS_AT, _last(NEWS_AT.x, 900.0, 2000.0)), colors.ink)
	var text: String = _name + "!"
	_word.say(text, LETTERS_AT + Vector2(-10.0, 46.0), Enamel.fit(text, 215 if EnamelWord.look == EnamelWord.Look.ENAMEL else 180, 520.0 if _is_signature else 900.0), _tones, -0.03)
	_low.commit()
	_high.commit()


func _shard(at: Vector2, end: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-38.0, -36.0), Vector2(1960.0, at.y - 44.0), Vector2(1960.0, end + 14.0), Vector2(at.x - 26.0, end + 20.0)])


# L'ultima riga scritta in quella colonna, fra due altezze.
func _last(x: float, from: float, to: float) -> float:
	var end: float = from
	for text: Array in texts():
		var at: Vector2 = text[2]
		if at.x == x and at.y > from and at.y < to:
			end = maxf(end, at.y)
	return end


func _room() -> Rect2:
	return Rect2(ROOM.position.lerp(ROOM_SIGNATURE.position, _slide()), ROOM.size.lerp(ROOM_SIGNATURE.size, _slide()))


func _draw_faces() -> void:
	if _old_picture != null and not _is_signature:
		var small: Rect2 = ChoiceHero.used_of(_old_picture)
		var little: float = minf(270.0 / small.size.x, 250.0 / small.size.y)
		Enamel.face(_faces, _old_picture, small, OLD_AT + Vector2(0.0, 140.0 - small.size.y * little * 0.5), small.size.x * little, PackedVector2Array(), 0.0, Color(0.72, 0.72, 0.78))
	if _picture == null:
		return
	var room: Rect2 = _room()
	var used: Rect2 = ChoiceHero.used_of(_picture)
	var zoom: float = minf(room.size.x / used.size.x, room.size.y / used.size.y) * (1.0 + 0.22 * pow(1.0 - _pop, 2.0))
	Enamel.face(_faces, _picture, used, Vector2(room.get_center().x, room.end.y - used.size.y * zoom * 0.5), used.size.x * zoom)


func _write() -> void:
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3])

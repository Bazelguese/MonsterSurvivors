class_name ZonesLairBoard
extends EnamelBoard
## Prima di scendere nella tana (smalto, passo S6): lo schermo è una bocca coi denti, e il boss ci sta dentro.
## Ai lati le due strade, "Entra adesso" e "Non ancora", coi numeri del boss uno di fronte all'altro; sotto di
## lui quello che se ne sa. Guardando "Entra" i denti si chiudono un po'. Col Seme testardo c'è una seconda
## pagina: sotto il boss, una gemma per ogni segno. Solo disegno: la schermata è ZonesLairScreen.

const TITLE_AT: Vector2 = Vector2(64.0, 84.0)
const TITLE: int = 72
## Il colore di "Non ancora".
const CALM: Color = Color(0.36, 0.62, 0.9)
const ASK: int = 46
const GUM_TOP: float = 122.0
const GUM_LOW: float = 912.0
const GUM_END: float = 950.0
const TEETH: int = 12
const TOOTH: float = 78.0
const BITE: float = 34.0
const CARD_WIDE: float = 580.0
const CARD_LEAST: float = 560.0
const CARD_TOP: float = 184.0
const CARD_LEFT: float = 52.0
const HEAD: float = 92.0
const NUMBER: int = 116
const LINE: int = 28
const LINE_STEP: float = 33.0
const BOSS: Rect2 = Rect2(556.0, 128.0, 808.0, 700.0)
const BOSS_HIGH: Rect2 = Rect2(640.0, 128.0, 640.0, 470.0)
const PLATE: Rect2 = Rect2(656.0, 640.0, 608.0, 256.0)
const SEED_AT: Vector2 = Vector2(960.0, 676.0)
const SEED_STEP: float = 330.0


## Una strada: [testo, colore] sotto i numeri.
class Way:
	var title: String = ""
	var when: String = ""
	## [etichetta, valore].
	var numbers: Array[PackedStringArray] = []
	var lines: Array[Array] = []


## Un segno del Seme testardo.
class Mark:
	var name: String = ""
	var tones: EnamelTones
	var lines: Array[Array] = []


var _ways: Array[Way] = []
var _marks: Array[Mark] = []
var _title: String = ""
var _ask: String = ""
var _boss: String = ""
var _boss_lines: Array[Array] = []
var _portrait: Texture2D
var _tones: EnamelTones = Enamel.tinted(ZonesLair.COLOR)
var _calm: EnamelTones = Enamel.tinted(CALM)
# Quanto sono alte le due strade: quanto serve alla più lunga.
var _tall: float = CARD_LEAST


func show_ways(ways: Array[Way], title: String, ask: String, boss: String, boss_lines: Array[Array], portrait: Texture2D, start: int = 0) -> void:
	_ways = ways
	_marks = []
	_title = title
	_ask = ask
	_boss = boss
	_boss_lines = boss_lines
	_portrait = portrait
	_tall = CARD_LEAST
	for way: Way in ways:
		var rows: Array[Array] = []
		_tall = maxf(_tall, EnamelBoard.lines(rows, way.lines, Vector2(0.0, _lines_at(way)), LINE, LINE_STEP, CARD_WIDE - 84.0) - LINE_STEP + 36.0)
	begin(ways.size(), start, true)


func show_marks(marks: Array[Mark], title: String, ask: String) -> void:
	_marks = marks
	_ways = []
	_title = title
	_ask = ask
	begin(marks.size(), 0, false)


# Dove cominciano le righe di una strada, dalla sua cima.
static func _lines_at(way: Way) -> float:
	return HEAD + 74.0 + 112.0 * way.numbers.size() + 62.0


func shown_title() -> String:
	return _title


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var share: float = share_of(k, at_rest)
	if not _marks.is_empty():
		return Rect2(_seed_at(k) - Vector2(SEED_STEP * 0.46, 110.0), Vector2(SEED_STEP * 0.92, 250.0))
	return Rect2(CARD_LEFT if k == 0 else 1920.0 - CARD_LEFT - CARD_WIDE, CARD_TOP - 12.0 * share, CARD_WIDE, _tall + 12.0 * share)


func _seed_at(k: int) -> Vector2:
	return SEED_AT + Vector2((k - (_count - 1) * 0.5) * SEED_STEP, 0.0)


func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([_title, TITLE, TITLE_AT, colors.paper])
	out.append([_ask, ASK, Vector2(1872.0 - Enamel.wide(_ask, ASK), 80.0), colors.bright])
	if not _marks.is_empty():
		for k: int in _count:
			out.append(EnamelBoard.centered(_marks[k].name, 46 if k == _cursor else 36, _seed_at(k).x, SEED_AT.y + 134.0, colors.paper if k == _cursor else DIM))
		EnamelBoard.lines(out, _marks[_cursor].lines, Vector2(960.0, SEED_AT.y + 178.0), LINE, LINE_STEP, 1700.0, true)
		return out
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var at: Vector2 = rect_of(k, true).position
		var white: Color = colors.paper if is_lit else Color(0.78, 0.76, 0.82)
		out.append([_ways[k].title, 58, at + Vector2(116.0, 28.0 + HEAD * 0.5 + 19.0), white])
		var y: float = at.y + HEAD + 74.0
		out.append([_ways[k].when, 34, Vector2(at.x + 40.0, y), colors.bright if is_lit else DIM])
		for row: PackedStringArray in _ways[k].numbers:
			y += 112.0
			out.append([row[0], 32, Vector2(at.x + 40.0, y - 6.0), DIM])
			out.append([row[1], NUMBER, Vector2(at.x + CARD_WIDE - 44.0 - Enamel.wide(row[1], NUMBER), y), white])
		var rows: Array[Array] = []
		for row: Array in _ways[k].lines:
			rows.append([row[0], row[1] if is_lit else DIM])
		EnamelBoard.lines(out, rows, Vector2(at.x + 40.0, at.y + _lines_at(_ways[k])), LINE, LINE_STEP, CARD_WIDE - 84.0)
	var middle: float = PLATE.get_center().x
	var name_size: int = Enamel.fit(_boss, 60, PLATE.size.x - 50.0)
	out.append(EnamelBoard.centered(_boss, name_size, middle, PLATE.position.y + 58.0, colors.paper))
	EnamelBoard.lines(out, _boss_lines, Vector2(middle, PLATE.position.y + 98.0), 27, 31.0, PLATE.size.x - 50.0, true)
	return out


## Quanto è chiusa la bocca.
func _bite() -> float:
	return BITE * (_shares[0] if _marks.is_empty() and not _shares.is_empty() else 1.0)


func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var is_calm: bool = _marks.is_empty() and _cursor == 1
	_low.rays(PackedVector2Array([Vector2(-20.0, 60.0), Vector2(1940.0, 60.0), Vector2(1940.0, GUM_LOW + 20.0), Vector2(-20.0, GUM_LOW + 20.0)]), Enamel.dimmed(_tones) if is_calm else _tones, Vector2(960.0, 430.0), 0.07, 620.0, 0.0)
	# I denti sopra, dietro al boss; quelli sotto gli passano davanti.
	for side: int in 2:
		var sheet: EnamelSheet = _low if side == 0 else _high
		var base: float = GUM_TOP - 10.0 if side == 0 else GUM_LOW + 10.0
		var down: float = 1.0 if side == 0 else -1.0
		for k: int in TEETH:
			var wide: float = 1960.0 / TEETH
			var x: float = -20.0 + wide * k
			var chance: float = fposmod(sin(k * 12.9898 + side * 4.1) * 43758.5, 1.0)
			var tip: Vector2 = Vector2(x + wide * (0.36 + 0.28 * chance), base + down * (TOOTH * (0.7 + 0.6 * chance) + _bite()))
			sheet.flat(PackedVector2Array([Vector2(x - 6.0, base), Vector2(x + wide + 2.0, base), tip + Vector2(8.0, 14.0 * down)]), colors.shadow)
			sheet.flat(PackedVector2Array([Vector2(x + 6.0, base), Vector2(x + wide - 6.0, base), tip]), colors.paper if not is_calm else Color(0.62, 0.6, 0.66))
	_low.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(1960.0, -20.0), Vector2(1960.0, GUM_TOP - 6.0), Vector2(1100.0, GUM_TOP + 6.0), Vector2(-20.0, GUM_TOP)]), colors.ink)
	_high.flat(PackedVector2Array([Vector2(-20.0, GUM_LOW), Vector2(860.0, GUM_LOW - 6.0), Vector2(1960.0, GUM_LOW + 4.0), Vector2(1960.0, GUM_END - 4.0), Vector2(-20.0, GUM_END)]), colors.ink)
	EnamelLetters.carve_initial(_high, TITLE_AT, _title, TITLE)
	if not _marks.is_empty():
		_high.flat(PackedVector2Array([Vector2(-20.0, 560.0), Vector2(960.0, 542.0), Vector2(1960.0, 564.0), Vector2(1960.0, GUM_LOW + 10.0), Vector2(-20.0, GUM_LOW + 10.0)]), colors.paper)
		_high.flat(PackedVector2Array([Vector2(-20.0, 572.0), Vector2(960.0, 554.0), Vector2(1960.0, 576.0), Vector2(1960.0, GUM_LOW + 12.0), Vector2(-20.0, GUM_LOW + 12.0)]), colors.ink)
		for k: int in _count:
			_high.gem(_seed_at(k), lerpf(56.0, 80.0, _shares[k]), _marks[k].tones if k == _cursor else Enamel.dimmed(_marks[k].tones), 1.0, 10.0)
			_high.gem(_seed_at(k) + Vector2(-92.0, 20.0), 30.0, colors.charge if k == _cursor else colors.off, 1.0, 6.0)
		return
	var plate: PackedVector2Array = Enamel.shifted(PackedVector2Array([Vector2(12.0, 14.0), Vector2(300.0, 0.0), Vector2(608.0, 10.0), Vector2(590.0, 256.0), Vector2(26.0, 256.0)]), PLATE.position)
	_high.flat(plate, colors.ink)
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var rect: Rect2 = rect_of(k)
		var tilt: float = 10.0 if k == 0 else -10.0
		var shape: Callable = func(by: float) -> PackedVector2Array: return PackedVector2Array([rect.position + Vector2(-by, tilt - by), Vector2(rect.end.x + by, rect.position.y - tilt - by), Vector2(rect.end.x + by - tilt, rect.end.y + by), Vector2(rect.position.x - by - tilt, rect.end.y + by * 0.8)])
		_high.flat(Enamel.shifted(shape.call(12.0), Vector2(10.0, 12.0)), colors.shadow)
		if is_lit:
			_high.flat(shape.call(13.0), colors.paper)
		_high.flat(shape.call(0.0 if is_lit else 6.0), colors.ink)
		var skin: EnamelTones = _tones if k == 0 else _calm
		_high.plate(Enamel.blade(rect.position + Vector2(-16.0, 28.0), Vector2(rect.size.x + 34.0, HEAD), 0.0, 34.0, -8.0), skin if is_lit else Enamel.dimmed(skin), 10.0, rect.position, rect.position + Vector2(rect.size.x, 0.0), HEAD - 8.0, EnamelSheet.FULL, 0.0, null, null, true)
		_high.gem(_key_at(k), 50.0 if is_lit else 40.0, colors.charge if is_lit else colors.off, 1.0, 8.0, true)


func _key_at(k: int) -> Vector2:
	return rect_of(k).position + Vector2(44.0, 28.0 + HEAD * 0.5)


func _draw_figures() -> void:
	if _cursor < 0:
		return
	var is_calm: bool = _marks.is_empty() and _cursor == 1
	_stand(_portrait, BOSS if _marks.is_empty() else BOSS_HIGH, PackedVector2Array(), Color.WHITE if not is_calm else Color(0.6, 0.58, 0.66))


func _write() -> void:
	for text: Array in texts():
		if text[2] == TITLE_AT:
			EnamelLetters.write_initial(_ink, TITLE_AT, _title, TITLE)
		else:
			Enamel.write(_ink, text[2], text[0], text[1], text[3])
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var key: int = (62 if is_lit else 50) if _marks.is_empty() else 38
		var at: Vector2 = _key_at(k) if _marks.is_empty() else _seed_at(k) + Vector2(-92.0, 20.0)
		Enamel.write(_ink, at + Vector2(-1.0, key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if is_lit else Enamel.CONFIG.paper, 0.5, 0.0, not is_lit)

class_name PactBoard
extends Control
## Lo sfondo del patto (smalto, passo S5, bozzetto H1). Al prezzo: una fascia larga strappata in mezzo alla
## creatura; a sinistra è ancora corrotta, sagoma viola e occhi rossi, a destra è già del suo colore, col nome
## e quello che se ne sa. Deciso il prezzo lo strappo se ne va a sinistra e il viola sparisce: la fascia si
## abbassa, la creatura resta a destra, e a sinistra ci sono la domanda e quello che si sta guardando.
## Solo disegno: i testi li prepara PactScreen. Tempo reale.

const CORRUPTED: Shader = preload("res://shaders/enamel_corrupted.gdshader")
const EYES: EyeMap = preload("res://data/config/eyes.tres")
const PURPLE: PackedColorArray = [Color(0.07, 0.024, 0.122), Color(0.137, 0.051, 0.239), Color(0.231, 0.094, 0.4), Color(0.353, 0.165, 0.58), Color(0.541, 0.31, 0.816)]
const LILAC: Color = Color(0.85, 0.72, 1.0)
const LETTERS_AT: Vector2 = Vector2(84.0, 110.0)
const LETTERS: float = 112.0
const HINT: int = 38
const HINT_AT: Vector2 = Vector2(84.0, 248.0)
const HINT_ROOM: float = 600.0
## Il fondo della fascia al prezzo, e dopo.
const LOW: Vector2 = Vector2(600.0, 392.0)
## La strappo, a fascia alta: x e altezza (0-1).
const RIP: PackedVector2Array = [Vector2(1010, 0), Vector2(930, 0.27), Vector2(1000, 0.49), Vector2(900, 0.76), Vector2(960, 1)]
const TOP: float = 66.0
## Quanto lo strappo parte da destra, all'apertura, e dove finisce quando la creatura è libera.
const RIP_FROM: float = 720.0
const RIP_GONE: float = -1120.0
const RIP_SECONDS: float = 0.42
const RIP_WIDE: float = 8.0
## Il posto della creatura, al prezzo e dopo.
const ROOM: Rect2 = Rect2(742.0, 70.0, 600.0, 520.0)
## Quanto l'occhio sta dentro la metà corrotta, e fin dove la creatura può andare a sinistra.
const EYE_ROOM: float = 36.0
const LEFT_LEAST: float = 560.0
const ROOM_AFTER: Rect2 = Rect2(1452.0, 44.0, 420.0, 330.0)
const NAME_AT: Vector2 = Vector2(1890.0, 186.0)
const NAME: int = 112
const INFO_LEFT: float = 1404.0
const INFO_TOP: float = 250.0
const LINE: int = 28
const LINE_STEP: float = 34.0
## Dopo il prezzo: la domanda, la riga sotto e i testi, su un pezzo nero.
const TITLE_AT: Vector2 = Vector2(64.0, 104.0)
const TITLE: int = 76
const AFTER_ROOM: float = 1290.0
const AFTER_TOP: float = 196.0
const AFTER_LINE: int = 26
const AFTER_STEP: float = 30.0
## In fondo, accanto a "Stringi il patto".
const FOOT_AT: Vector2 = Vector2(68.0, 884.0)
const FOOT_ROOM: float = 1180.0

var _is_offer: bool = true
var _title: String = ""
var _hint: String = ""
var _name: String = ""
var _info: Array[Array] = []  # [testo, colore]
var _foot: PackedStringArray = PackedStringArray()
var _picture: Texture2D
var _tones: EnamelTones = Enamel.CONFIG.off
var _purple: EnamelTones = EnamelTones.of(PURPLE)
# 0 = strappata a metà, 1 = libera; quanto manca allo strappo all'apertura.
var _free: float = 0.0
var _whole: float = 0.0
var _low: EnamelSheet = EnamelSheet.new()
var _still: Control = Control.new()
var _saved: Control = Control.new()
var _rip: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	for part: Control in [self, _low, _still, _saved, _rip, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if part != self:
			add_child(part)
	for part: Control in [_still, _saved]:
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = CORRUPTED
	dark.set_shader_parameter(&"low", PURPLE[1])
	dark.set_shader_parameter(&"mid", PURPLE[2])
	dark.set_shader_parameter(&"high", PURPLE[3])
	dark.set_shader_parameter(&"edge", Color(0.72, 0.52, 0.96))
	_still.material = dark
	_still.draw.connect(func() -> void: _draw_creature(_still, true))
	_saved.draw.connect(func() -> void: _draw_creature(_saved, false))
	_ink.draw.connect(_write)


## Al prezzo. info: le righe a destra, [testo, colore]. restart: il patto si apre adesso, lo strappo arriva.
func show_offers(title: String, hint: String, picture: Texture2D, tones: EnamelTones, name_text: String, info: Array[Array], restart: bool) -> void:
	_is_offer = true
	_fill(title, hint, picture, tones, name_text, info)
	if restart:
		_whole = 1.0
		_free = 0.0
	_paint()


## Dopo il prezzo: la creatura è libera.
func show_after(title: String, hint: String, picture: Texture2D, tones: EnamelTones, name_text: String, info: Array[Array], foot: PackedStringArray = PackedStringArray()) -> void:
	_is_offer = false
	_foot = foot
	_fill(title, hint, picture, tones, name_text, info)
	_paint()


func _fill(title: String, hint: String, picture: Texture2D, tones: EnamelTones, name_text: String, info: Array[Array]) -> void:
	_title = title
	_hint = hint
	_picture = picture
	_tones = tones
	_name = name_text
	_info = info


# --- Per le prove ------------------------------------------------------------------------------

func shown_title() -> String:
	return _title


func shown_hint() -> String:
	return _hint


func shown_name() -> String:
	return _name


func shown_picture() -> Texture2D:
	return _picture


func shown_info() -> String:
	return " ".join(_info.map(func(row: Array) -> String: return row[0]))


## Tutte le scritte: [testo, grandezza, dove comincia, colore]. Le usa anche il disegno; titolo e nome a parte.
func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _is_offer:
		var y: float = HINT_AT.y
		for piece: String in _hint.split("\n"):
			for row: String in Enamel.wrapped(piece, HINT, _hint_room()):
				out.append([row, HINT, Vector2(HINT_AT.x, y), LILAC])
				y += HINT * 1.2
		y = INFO_TOP
		for row: Array in _info:
			for piece: String in Enamel.wrapped(row[0], LINE, NAME_AT.x - INFO_LEFT):
				out.append([piece, LINE, Vector2(INFO_LEFT, y), row[1]])
				y += LINE_STEP
		return out
	out.append([_hint, Enamel.fit(_hint, LINE, AFTER_ROOM), TITLE_AT + Vector2(4.0, 46.0), _tones.tones[4]])
	var down: float = AFTER_TOP
	for row: Array in _info:
		for piece: String in Enamel.wrapped(row[0], AFTER_LINE, AFTER_ROOM):
			out.append([piece, AFTER_LINE, Vector2(TITLE_AT.x + 4.0, down), row[1]])
			down += AFTER_STEP
	down = FOOT_AT.y
	for row: String in _foot:
		for piece: String in Enamel.wrapped(row, AFTER_LINE, FOOT_ROOM):
			out.append([piece, AFTER_LINE, Vector2(FOOT_AT.x, down), Enamel.CONFIG.paper])
			down += AFTER_STEP
	return out


# La domanda va a capo prima della creatura.
func _hint_room() -> float:
	if _picture == null:
		return HINT_ROOM
	var used: Rect2 = ChoiceHero.used_of(_picture)
	return minf(HINT_ROOM, _left_edge(used, minf(ROOM.size.x / used.size.x, ROOM.size.y / used.size.y)) - HINT_AT.x - 20.0)


func title_size() -> int:
	return Enamel.fit(_title, TITLE, AFTER_ROOM)


## Fin dove possono arrivare le scritte.
func text_end() -> float:
	return (LOW.x if _is_offer else LOW.y) - 6.0


# --- Disegno -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var goal: float = 0.0 if _is_offer else 1.0
	if _whole <= 0.0 and is_equal_approx(_free, goal):
		return
	_whole = maxf(_whole - delta / RIP_SECONDS, 0.0)
	_free = move_toward(_free, goal, delta / RIP_SECONDS)
	_paint()


func _paint() -> void:
	_carve()
	for part: Control in [_still, _saved, _ink]:
		part.queue_redraw()


func _bottom() -> float:
	return lerpf(LOW.x, LOW.y, smoothstep(0.0, 1.0, _free))


func _torn() -> PackedVector2Array:
	var by: float = RIP_FROM * pow(_whole, 2.0) + RIP_GONE * smoothstep(0.0, 1.0, _free)
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in RIP:
		out.append(Vector2(point.x + by, lerpf(TOP, _bottom(), point.y)))
	return out


# I due pezzi della fascia: quello ancora corrotto, e quello libero.
func _dark_part(torn: PackedVector2Array) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-30.0, 110.0)]) + torn + PackedVector2Array([Vector2(-30.0, _bottom() + 40.0)])


func _free_part(torn: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = torn.duplicate()
	out.reverse()
	if torn[4].x < 960.0:
		out = PackedVector2Array([Vector2(960.0, _bottom())]) + out
	return out + PackedVector2Array([Vector2(maxf(torn[0].x + 60.0, 1420.0), 30.0), Vector2(1960.0, 90.0), Vector2(1960.0, _bottom()), Vector2(maxf(torn[4].x + 60.0, 1400.0), _bottom() + 40.0)])


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var torn: PackedVector2Array = _torn()
	var low: float = _bottom()
	_low.begin()
	var paper: PackedVector2Array = PackedVector2Array([Vector2(-40.0, 96.0), Vector2(1010.0, TOP - 14.0), Vector2(1420.0, 16.0), Vector2(1970.0, 76.0), Vector2(1970.0, low + 14.0), Vector2(1400.0, low + 54.0), Vector2(960.0, low + 14.0), Vector2(-40.0, low + 54.0)])
	_low.flat(Enamel.shifted(paper, Vector2(0.0, 14.0)), colors.shadow)
	_low.flat(paper, colors.paper)
	var middle: Vector2 = Vector2(lerpf(955.0, ROOM_AFTER.get_center().x, _free), 340.0 - 120.0 * _free)
	if torn[1].x > -30.0:
		_low.rays(_dark_part(torn), _purple, middle, 0.1, 520.0, 0.0)
	_low.rays(_free_part(torn), _tones, middle, 0.1, 520.0, 0.0)
	_low.commit()
	_rip.begin()
	for k: int in torn.size() - 1:
		_rip.flat(PackedVector2Array([torn[k] - Vector2(RIP_WIDE, 0.0), torn[k] + Vector2(RIP_WIDE, 0.0), torn[k + 1] + Vector2(RIP_WIDE, 0.0), torn[k + 1] - Vector2(RIP_WIDE, 0.0)]), colors.paper)
	if _is_offer:
		var wide: float = EnamelLetters.width(_title, LETTERS)
		_rip.flat(PackedVector2Array([Vector2(40.0, 58.0), Vector2(150.0, 24.0), Vector2(wide + 40.0, 18.0), Vector2(wide + 88.0, 118.0), Vector2(wide + 20.0, 178.0), Vector2(70.0, 192.0)]), colors.ink)
		EnamelLetters.carve(_rip, EnamelLetters.placed(_title, LETTERS_AT, LETTERS))
		var end: float = _last_line() + 24.0
		_rip.flat(PackedVector2Array([Vector2(INFO_LEFT - 30.0, INFO_TOP - 40.0), Vector2(1960.0, INFO_TOP - 58.0), Vector2(1960.0, end - 10.0), Vector2(INFO_LEFT - 44.0, end + 8.0)]), colors.ink)
	else:
		var hole: PackedVector2Array = PackedVector2Array([Vector2(-60.0, -30.0), Vector2(1420.0, -30.0), Vector2(1382.0, 130.0), Vector2(1430.0, 250.0), Vector2(1378.0, low + 38.0), Vector2(960.0, low), Vector2(-60.0, low + 40.0)])
		_rip.flat(Enamel.shifted(hole, Vector2(13.0, 0.0)), colors.paper)
		_rip.flat(hole, colors.ink)
		if not _foot.is_empty():
			var end: float = (texts()[-1][2] as Vector2).y
			_rip.flat(PackedVector2Array([Vector2(-30.0, FOOT_AT.y - 36.0), Vector2(FOOT_ROOM + 110.0, FOOT_AT.y - 44.0), Vector2(FOOT_ROOM + 90.0, end + 16.0), Vector2(-30.0, end + 20.0)]), colors.ink)
		EnamelLetters.carve_initial(_rip, TITLE_AT, _title, title_size())
	_rip.commit()


func _last_line() -> float:
	var y: float = INFO_TOP
	for row: Array in texts():
		if row[2].x == INFO_LEFT:
			y = maxf(y, row[2].y)
	return y


# Dove sta la creatura al prezzo: spostata quanto basta perché il suo occhio più grande resti nella metà
# corrotta, dove è rosso (x del bordo sinistro del disegno).
func _left_edge(used: Rect2, zoom: float) -> float:
	var plain: float = ROOM.get_center().x - used.size.x * zoom * 0.5
	var biggest: Vector3 = Vector3.ZERO
	for eye: Vector3 in EYES.eyes_for(_picture):
		if eye.z > biggest.z:
			biggest = eye
	if biggest.z <= 0.0:
		return plain
	var high: float = ROOM.end.y - used.size.y * zoom + (biggest.y * _picture.get_height() - used.position.y) * zoom
	var rip: float = INF
	for k: int in RIP.size() - 1:
		var from: Vector2 = Vector2(RIP[k].x, lerpf(TOP, LOW.x, RIP[k].y))
		var to: Vector2 = Vector2(RIP[k + 1].x, lerpf(TOP, LOW.x, RIP[k + 1].y))
		if high >= from.y and high <= to.y:
			rip = remap(high, from.y, to.y, from.x, to.x)
	var wanted: float = rip - EYE_ROOM - biggest.z * _picture.get_width() * zoom - (biggest.x * _picture.get_width() - used.position.x) * zoom
	return clampf(minf(plain, wanted), LEFT_LEAST, plain)


func _draw_creature(canvas: Control, is_dark: bool) -> void:
	if _picture == null:
		return
	var used: Rect2 = ChoiceHero.used_of(_picture)
	var first: float = minf(ROOM.size.x / used.size.x, ROOM.size.y / used.size.y)
	var after: float = minf(ROOM_AFTER.size.x / used.size.x, ROOM_AFTER.size.y / used.size.y)
	var area: Vector2 = used.size * lerpf(first, after, _free)
	var center: Vector2 = Vector2(lerpf(_left_edge(used, first) + used.size.x * first * 0.5, ROOM_AFTER.get_center().x, _free), lerpf(ROOM.end.y, ROOM_AFTER.end.y, _free) - area.y * 0.5)
	var torn: PackedVector2Array = _torn()
	Enamel.face(canvas, _picture, used, center, area.x, _dark_part(torn) if is_dark else _free_part(torn), 0.0, Color.WHITE, not is_dark)


# Gli occhi rossi della parte ancora corrotta.
func _draw_eyes() -> void:
	if _picture == null or _free >= 1.0:
		return
	var used: Rect2 = ChoiceHero.used_of(_picture)
	var zoom: float = minf(ROOM.size.x / used.size.x, ROOM.size.y / used.size.y)
	var from: Vector2 = Vector2(_left_edge(used, zoom), ROOM.end.y - used.size.y * zoom)
	var dark: PackedVector2Array = _dark_part(_torn())
	for eye: Vector3 in EYES.eyes_for(_picture):
		var at: Vector2 = from + (Vector2(eye.x, eye.y) * _picture.get_size() - used.position) * zoom
		if _free <= 0.0 and Geometry2D.is_point_in_polygon(at, dark):
			var radius: float = maxf(eye.z * _picture.get_size().x * zoom * 0.85, 11.0)
			_ink.draw_circle(at, radius, Color(0.36, 0.0, 0.03))
			_ink.draw_circle(at, radius * 0.78, Color(0.96, 0.08, 0.06))
			_ink.draw_circle(at, radius * 0.34, Color(1.0, 0.78, 0.66))


func _write() -> void:
	if _is_offer:
		_draw_eyes()
		EnamelLetters.write(_ink, EnamelLetters.placed(_title, LETTERS_AT, LETTERS))
		Enamel.write(_ink, NAME_AT, _name, Enamel.fit(_name, NAME, 500.0), Enamel.CONFIG.paper, 1.0, -0.03)
	else:
		EnamelLetters.write_initial(_ink, TITLE_AT, _title, title_size())
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3])

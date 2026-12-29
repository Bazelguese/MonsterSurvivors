class_name ZonesLairBoard
extends EnamelBoard
## Le scritte sulla soglia della tana (scelte da Davide il 2026-12-28, "Sì, costruiscila"): sotto una banda nera
## col filo d'osso, e sul filo le due strade: quella che si guarda è una lama grande, l'altra una scheggia nera.
## Guardando "Entra adesso", in alto quello che si sa del boss e sotto i suoi numeri di adesso; guardando "Non
## ancora", in alto quello che resta là fuori e i numeri che avrà. Col Seme testardo c'è una seconda pagina:
## una gemma per ogni segno. Il mondo dietro è di ZonesThreshold; qui solo disegno: la schermata è ZonesLairScreen.

const TITLE_AT: Vector2 = Vector2(56.0, 82.0)
const TITLE: int = 64
## Il colore di "Non ancora".
const CALM: Color = Color(0.36, 0.62, 0.9)
## Le gemme di quello che resta là fuori: roccaforti nemiche e altari.
const HELD: Color = Color(0.93, 0.2, 0.14)
const ALTAR: Color = Color(0.35, 0.8, 0.95)
const SOFT: Color = Color(0.74, 0.72, 0.8)
## La banda: quanto sta in alto a sinistra e a destra, e quanto è grosso il filo.
const BAND: Vector2 = Vector2(846.0, 812.0)
const RIM: float = 6.0
const BLADE: Vector2 = Vector2(640.0, 116.0)
const SHARD_TALL: float = 72.0
const NAME: int = 82
const SMALL_NAME: int = 44
const TEXT: int = 30
const STEP: float = 37.0
const TEXT_TOP: float = 936.0
const NUMBERS_AT: Array[float] = [1010.0, 610.0]
const NUMBER: int = 92
const BEFORE: int = 52
const HINT: int = 28
const HINT_Y: float = 1046.0
const FACE_AT: Vector2 = Vector2(196.0, 268.0)
const FACE: float = 128.0
const PLATE_AT: Vector2 = Vector2(204.0, 172.0)
const PLATE_WIDE: float = 660.0
const FACT: int = 30
const FACT_STEP: float = 37.0
const LEFT_AT: Vector2 = Vector2(1390.0, 132.0)
const LEFT_STEP: float = 78.0
const GEM_Y: float = 852.0
const GEM_STEP: float = 380.0
## Quanto è alta la testa nel rombo, e quanto spunta sopra il centro (in mezzi rombi).
const HEAD_TALL: float = 1.5
const HEAD_TOP: float = 1.16


## Una strada.
class Way:
	var title: String = ""
	## [etichetta, adesso, prima ("" = non cambia)].
	var numbers: Array[PackedStringArray] = []
	## [testo, colore].
	var lines: Array[Array] = []


## Una cosa che resta là fuori: [testo, colori della sua gemma].
class Left:
	var text: String = ""
	var tones: EnamelTones


## Un segno del Seme testardo.
class Mark:
	var name: String = ""
	var tones: EnamelTones
	var lines: Array[Array] = []


## Le scritte sono entrate (o se ne sono andate).
signal came_out(on: bool)

var _ways: Array[Way] = []
var _marks: Array[Mark] = []
var _lefts: Array[Left] = []
var _title: String = ""
var _hint: String = ""
var _boss: String = ""
var _boss_lines: Array[Array] = []
var _portrait: Texture2D
# Dove sta la testa nel ritratto (in parti).
var _head: Rect2 = Rect2()
var _tones: EnamelTones = Enamel.tinted(ZonesLair.COLOR)
var _calm: EnamelTones = Enamel.tinted(CALM)
var _wait: float = 0.0


func show_ways(ways: Array[Way], title: String, hint: String, boss: String, boss_lines: Array[Array], portrait: Texture2D, head: Rect2, lefts: Array[Left]) -> void:
	_ways = ways
	_marks = []
	_lefts = lefts
	_title = title
	_hint = hint
	_boss = boss
	_boss_lines = boss_lines
	_portrait = portrait
	_head = head
	begin(ways.size(), 0, true)


func show_marks(marks: Array[Mark], title: String, hint: String) -> void:
	_marks = marks
	_ways = []
	_title = title
	_hint = hint
	begin(marks.size(), 0, true)


## Prima si guarda il posto: le scritte entrano dopo tanti secondi (0 = subito).
func wait_for(seconds: float) -> void:
	_wait = seconds
	_show(seconds <= 0.0)


func hurry() -> void:
	if not is_out():
		wait_for(0.0)


## Le scritte sono entrate, o stanno entrando.
func is_out() -> bool:
	return _ink.visible


func _show(on: bool) -> void:
	for part: Control in [_low, _faces, _high, _ink]:
		part.visible = on
	if on:
		_enter = 0.0
	came_out.emit(on)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			hurry()
	super(delta)


func shown_title() -> String:
	return _title


func _entering() -> Vector2:
	return Vector2(0.0, 420.0)


# --- I posti ---------------------------------------------------------------------------------

func rect_of(k: int, at_rest: bool = false) -> Rect2:
	if not _marks.is_empty():
		return Rect2(_gem_at(k) - Vector2(GEM_STEP * 0.46, 100.0), Vector2(GEM_STEP * 0.92, 230.0))
	var share: float = share_of(k, at_rest)
	var small: Vector2 = Vector2(Enamel.wide(_ways[k].title, SMALL_NAME) + 122.0, SHARD_TALL)
	var from: Rect2 = Rect2(Vector2(96.0, 784.0) if k == 0 else Vector2(1824.0 - small.x, 768.0), small)
	var to: Rect2 = Rect2(Vector2(96.0, 764.0) if k == 0 else Vector2(1172.0, 758.0), BLADE)
	return Rect2(from.position.lerp(to.position, share), from.size.lerp(to.size, share))


func _gem_at(k: int) -> Vector2:
	return Vector2(960.0 + (k - (_count - 1) * 0.5) * GEM_STEP, GEM_Y)


# Quanto è alto il pezzo nero di quello che si sa del boss.
func _plate_tall() -> float:
	return 96.0 + FACT_STEP * _fact_rows().size() + 12.0


func _fact_rows() -> Array[Array]:
	var out: Array[Array] = []
	EnamelBoard.lines(out, _boss_lines, Vector2(PLATE_AT.x + 134.0, PLATE_AT.y + 112.0), FACT, FACT_STEP, PLATE_WIDE - 170.0)
	return out


# --- Le scritte ------------------------------------------------------------------------------

func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([_title, TITLE, TITLE_AT, colors.paper])
	if not _marks.is_empty():
		for k: int in _count:
			var is_lit: bool = k == _cursor
			out.append(EnamelBoard.centered(_marks[k].name, 50 if is_lit else 38, _gem_at(k).x, GEM_Y + 118.0, colors.paper if is_lit else SOFT))
		EnamelBoard.lines(out, _marks[_cursor].lines, Vector2(960.0, GEM_Y + 164.0), TEXT, 36.0, 1300.0, true)
		out.append([_hint, HINT, Vector2(60.0, HINT_Y), colors.bright])
		return out
	for k: int in _count:
		var place: Rect2 = rect_of(k, true)
		var is_big: bool = k == _cursor
		out.append([_ways[k].title, NAME if is_big else SMALL_NAME, place.position + (Vector2(96.0, 84.0) if is_big else Vector2(70.0, 50.0)), colors.paper if is_big else SOFT])
	var way: Way = _ways[_cursor]
	EnamelBoard.lines(out, way.lines, Vector2(rect_of(_cursor, true).position.x + 16.0, TEXT_TOP), TEXT, STEP, 830.0 if _cursor == 0 else 640.0)
	var y: float = 940.0
	for row: PackedStringArray in way.numbers:
		var x: float = NUMBERS_AT[_cursor]
		out.append([row[0], 32, Vector2(x, y - 6.0), SOFT])
		x += 118.0
		if row[2] != "":
			out.append([row[2], BEFORE, Vector2(x, y), Color(0.62, 0.6, 0.68)])
			x += Enamel.wide(row[2], BEFORE) + 16.0
			out.append(["›", 60, Vector2(x, y), colors.bright])
			x += Enamel.wide("›", 60) + 20.0
		out.append([row[1], NUMBER, Vector2(x, y), colors.bright if _cursor == 0 else colors.paper])
		y += 88.0
	out.append([_hint, HINT, Vector2(1860.0 - Enamel.wide(_hint, HINT) if _cursor == 0 else 60.0, HINT_Y), colors.bright])
	if _cursor == 0:
		var name_size: int = Enamel.fit(_boss, 60, PLATE_WIDE - 170.0)
		out.append([_boss, name_size, PLATE_AT + Vector2(132.0, 66.0), colors.paper])
		out.append_array(_fact_rows())
	else:
		for k: int in _lefts.size():
			out.append([_lefts[k].text, 38, _left_at(k) + Vector2(58.0, 48.0), colors.paper])
	return out


func _left_at(k: int) -> Vector2:
	return LEFT_AT + Vector2(-14.0 * k, LEFT_STEP * k)


# --- I pezzi ---------------------------------------------------------------------------------

func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	_low.flat(PackedVector2Array([Vector2(-20.0, BAND.x), Vector2(1940.0, BAND.y), Vector2(1940.0, 1540.0), Vector2(-20.0, 1540.0)]), colors.ink)
	_low.flat(PackedVector2Array([Vector2(-20.0, BAND.x - RIM), Vector2(1940.0, BAND.y - RIM), Vector2(1940.0, BAND.y), Vector2(-20.0, BAND.x)]), colors.paper)
	var wide: float = Enamel.wide(_title, TITLE) + 180.0
	_high.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(wide + 60.0, -20.0), Vector2(wide + 24.0, 104.0), Vector2(-20.0, 118.0)]), colors.ink)
	if not _marks.is_empty():
		for k: int in _count:
			_high.gem(_gem_at(k), lerpf(58.0, 88.0, _shares[k]), _marks[k].tones if k == _cursor else Enamel.dimmed(_marks[k].tones), 1.0, 10.0)
			_high.gem(_gem_at(k) + Vector2(-104.0, 20.0), 30.0, colors.charge if k == _cursor else colors.off, 1.0, 6.0)
		return
	if _cursor == 0:
		var tall: float = _plate_tall()
		_low.flat(Enamel.shifted(PackedVector2Array([Vector2(0.0, 6.0), Vector2(PLATE_WIDE, 0.0), Vector2(PLATE_WIDE - 14.0, tall - 6.0), Vector2(-10.0, tall)]), PLATE_AT), colors.ink)
		_low.rays(Enamel.diamond(FACE_AT, FACE), _tones, FACE_AT, 0.1, 120.0, 8.0)
	else:
		for k: int in _lefts.size():
			var at: Vector2 = _left_at(k)
			_high.flat(PackedVector2Array([at + Vector2(0.0, 6.0), Vector2(1940.0, at.y), Vector2(1940.0, at.y + 64.0), at + Vector2(-10.0, 70.0)]), colors.ink)
			_high.gem(at + Vector2(8.0, 36.0), 32.0, _lefts[k].tones, 1.0, 6.0)
	for k: int in _count:
		_carve_way(k)


func _carve_way(k: int) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var place: Rect2 = rect_of(k)
	var area: Vector2 = place.size
	if k != _cursor:
		_high.flat(Enamel.shifted(PackedVector2Array([Vector2(12.0, 2.0), Vector2(area.x, -4.0), Vector2(area.x - 14.0, area.y - 2.0), Vector2(0.0, area.y + 2.0)]), place.position), colors.ink)
		_high.gem(place.position + Vector2(16.0, area.y * 0.5), 34.0, colors.iron, 1.0, 6.0)
		return
	var blade: PackedVector2Array = Enamel.shifted(PackedVector2Array([Vector2(22.0, 0.0), Vector2(area.x, -10.0), Vector2(area.x - 24.0, area.y - 6.0), Vector2(0.0, area.y)]), place.position)
	_high.flat(Enamel.shifted(blade, Vector2(9.0, 11.0)), colors.shadow)
	_high.flat(Enamel.shifted(PackedVector2Array([Vector2(10.0, -13.0), Vector2(area.x + 20.0, -25.0), Vector2(area.x - 10.0, area.y + 8.0), Vector2(-18.0, area.y + 14.0)]), place.position), colors.paper)
	_high.plate(blade, _tones if k == 0 else _calm, 0.0, place.position, place.position + Vector2(area.x, 0.0), area.y, 1.0)
	_high.gem(place.position + Vector2(14.0, area.y * 0.48), 52.0, colors.charge, 1.0, 8.0)


# Il muso esce dal rombo solo in alto.
func _draw_figures() -> void:
	if _cursor != 0 or not _marks.is_empty() or _portrait == null:
		return
	var reach: float = FACE - 12.0
	var area: Vector2 = _portrait.get_size() * (reach * HEAD_TALL / maxf(_portrait.get_size().y * _head.size.y, 1.0))
	var room: Rect2 = Rect2(FACE_AT - Vector2(area.x * _head.get_center().x, area.y * _head.position.y + reach * HEAD_TOP), area)
	var window: PackedVector2Array = PackedVector2Array([Vector2(FACE_AT.x - reach, room.position.y), Vector2(FACE_AT.x + reach, room.position.y), FACE_AT + Vector2(reach, 0.0), FACE_AT + Vector2(0.0, reach), FACE_AT - Vector2(reach, 0.0)])
	for shape: PackedVector2Array in Geometry2D.intersect_polygons(window, PackedVector2Array([room.position, Vector2(room.end.x, room.position.y), room.end, Vector2(room.position.x, room.end.y)])):
		var uv: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in shape:
			uv.append((corner - room.position) / room.size)
		_faces.draw_colored_polygon(shape, Color.WHITE, uv, _portrait)


func _write() -> void:
	super()
	for k: int in _count:
		var is_lit: bool = k == _cursor
		var at: Vector2 = _gem_at(k) + Vector2(-104.0, 20.0)
		var key: int = 38
		if _marks.is_empty():
			var place: Rect2 = rect_of(k)
			at = place.position + (Vector2(14.0, place.size.y * 0.48) if is_lit else Vector2(16.0, place.size.y * 0.5))
			key = 60 if is_lit else 40
		Enamel.write(_ink, at + Vector2(-1.0, key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if is_lit else Enamel.CONFIG.paper, 0.5, 0.0, not is_lit)

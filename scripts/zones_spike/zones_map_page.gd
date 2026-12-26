class_name ZonesMapPage
extends Control
## La colonna a destra della mappa: tutto quello che si legge di ciò che si guarda, e sotto cosa
## resta in giro. Riceve una ZonesMapThing e la impagina: se è lunga si stringe da sola.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const NAME_FONT: Font = preload("res://art/fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2")
const BONE: Color = Color(0.918, 0.875, 0.784)
const FAINT: Color = Color(0.72, 0.69, 0.635)
const OFF: Color = Color(0.5, 0.48, 0.46)
const OCHRE: Color = Color(0.878, 0.541, 0.133)
const OCHRE_DARK: Color = Color(0.54, 0.27, 0.063)
## Lo spazio fra una riga e la prossima cosa, e dopo il nome.
const GAP: float = 13.0
const AFTER_TITLE: float = 40.0
const SHRINK: float = 0.94
const LEFT_ROW: float = 33.0


## Una riga già spezzata: le parole coi loro colori, e quanto è alta.
class Row:
	var words: Array[Array] = []
	var size: int = 0
	var tall: float = 0.0
	var indent: float = 0.0
	var line: ZonesMapThing.Line
	var is_first: bool = false


var _thing: ZonesMapThing
var _left: Array[Array] = []
## I nomi degli elementi, col loro colore: nelle frasi si accendono.
var _tints: Dictionary[String, Color] = {}
var _titles: PackedStringArray = PackedStringArray()
var _title_size: int = 0
var _rows: Array[Row] = []
var _shares: float = 1.0
var _end: float = 0.0


func tint(elements: Array[TypeData]) -> void:
	for element: TypeData in elements:
		_tints[element.display_name] = element.color.lightened(0.28)


func show_thing(thing: ZonesMapThing, left: Array[Array]) -> void:
	_thing = thing
	_left = left
	_lay_out()
	queue_redraw()


# --- Per le prove -------------------------------------------------------------------------

## Dove finisce quello che si legge, e quanto è piccola la scritta più piccola.
func end() -> float:
	return _end


func smallest() -> int:
	var least: int = 1000
	for row: Row in _rows:
		least = mini(least, row.size)
	return least


func shows_left() -> bool:
	return not _left.is_empty() and _thing.group != ZonesMapThing.Group.RELICS and _end + 24.0 <= _left_top()


# --- Impaginare ----------------------------------------------------------------------------

func _lay_out() -> void:
	_title_size = CONFIG.title_size
	_titles = _title_lines()
	# Un nome lungo una riga sola quasi a misura si stringe, invece di spezzarsi in tre.
	while _titles.size() > 2 or _widest(_titles) > CONFIG.page_width:
		_title_size -= 4
		_titles = _title_lines()
	_shares = 1.0
	_set_rows()
	while _end > CONFIG.page_bottom and CONFIG.line_size * _shares > CONFIG.least_size:
		_shares *= SHRINK
		_set_rows()


func _title_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for word: String in _thing.title.split(" "):
		var longer: String = word if lines.is_empty() else "%s %s" % [lines[-1], word]
		if not lines.is_empty() and _wide(NAME_FONT, longer, _title_size) <= CONFIG.page_width:
			lines[-1] = longer
		else:
			lines.append(word)
	return lines


func _widest(lines: PackedStringArray) -> float:
	var most: float = 0.0
	for line: String in lines:
		most = maxf(most, _wide(NAME_FONT, line, _title_size))
	return most


func _title_end() -> float:
	return CONFIG.page_top + _titles.size() * _title_size * 0.86


func _set_rows() -> void:
	_rows.clear()
	var lead: ZonesMapThing.Line = ZonesMapThing.Line.new()
	lead.text = _thing.lead
	_break(lead, maxi(roundi(CONFIG.lead_size * _shares), CONFIG.least_size), _thing.lead_color if _thing.lead_color.a > 0.0 else BONE)
	for line: ZonesMapThing.Line in _thing.lines:
		_break(line, maxi(roundi(CONFIG.line_size * _shares), CONFIG.least_size), {ZonesMapThing.Tone.BODY: BONE, ZonesMapThing.Tone.FAINT: FAINT, ZonesMapThing.Tone.OFF: OFF}[line.tone])
	_end = _title_end() + AFTER_TITLE
	for row: Row in _rows:
		_end += row.tall
	if not _rows.is_empty():
		_end -= GAP * _shares


# Spezza una riga sulla larghezza della colonna.
func _break(line: ZonesMapThing.Line, size: int, color: Color) -> void:
	if line.text.is_empty():
		return
	var from: int = _rows.size()
	var font: Font = ElectricUi.small_font()
	var indent: float = line.tall * _shares + 16.0 if line.picture != null else size * 1.45 if line.icon.is_valid() else 0.0
	if not line.head.is_empty():
		var head: Row = _new_row(line, size, indent)
		head.words.append([line.head, OCHRE if line.tone != ZonesMapThing.Tone.OFF else color])
	var row: Row = _new_row(line, size, indent)
	var wide: float = 0.0
	for word: String in line.text.split(" ", false):
		var step: float = _wide(font, word + " ", size)
		if wide + step > CONFIG.page_width - indent and not row.words.is_empty():
			row = _new_row(line, size, indent)
			wide = 0.0
		row.words.append([word, _tints.get(word.rstrip(".,:;"), color) if line.tone != ZonesMapThing.Tone.OFF else color])
		wide += step
	_rows[from].is_first = true
	# Un'immagine alta tiene il posto anche se la frase è corta.
	_rows[-1].tall += maxf(GAP * _shares, line.tall * _shares + 10.0 - (_rows.size() - from) * size * 1.22 if line.picture != null else 0.0)


func _new_row(line: ZonesMapThing.Line, size: int, indent: float) -> Row:
	var row: Row = Row.new()
	row.line = line
	row.size = size
	row.indent = indent
	row.tall = size * 1.22
	_rows.append(row)
	return row


func _wide(font: Font, text: String, size: int) -> float:
	return ElectricUi.text_width(font, text, size)


func _left_top() -> float:
	return CONFIG.page_bottom - (_left.size() - 1) * LEFT_ROW - 24.0


# --- Disegno --------------------------------------------------------------------------------

func _draw() -> void:
	if _thing == null:
		return
	var x: float = CONFIG.page_left
	var y: float = CONFIG.page_top
	for line: String in _titles:
		y += _title_size * 0.86
		_text(NAME_FONT, Vector2(x, y - _title_size * 0.12), line, _title_size, BONE)
	_cloth(Vector2(x - 6.0, y + 13.0), minf(_widest(_titles) + 40.0, CONFIG.page_width))
	y += AFTER_TITLE
	var font: Font = ElectricUi.small_font()
	for row: Row in _rows:
		var at: Vector2 = Vector2(x + row.indent, y + row.size)
		if row.is_first and row.line.picture != null:
			draw_texture_rect(row.line.picture, Rect2(Vector2(x, y + 4.0), Vector2.ONE * row.line.tall * _shares), false, Color(0.4, 0.4, 0.42) if row.line.tone == ZonesMapThing.Tone.OFF else Color.WHITE)
		elif row.is_first and row.line.icon.is_valid():
			row.line.icon.call(self, Vector2(x + row.size * 0.55, y + row.size * 0.68), row.size * 0.95)
		for word: Array in row.words:
			_text(font, at, word[0], row.size, word[1])
			at.x += _wide(font, (word[0] as String) + " ", row.size)
		y += row.tall
	if shows_left():
		_draw_left()


# Quello che resta in giro, coi segni del plastico.
func _draw_left() -> void:
	var y: float = _left_top() + 24.0
	for row: Array in _left:
		var alpha: float = 1.0 if row[0] > 0 else 0.4
		(row[2] as ZonesErrandData).draw_symbol_in(BONE, self, Vector2(CONFIG.page_left + 13.0, y - 8.0), 21.0, alpha)
		_text(ElectricUi.small_font(), Vector2(CONFIG.page_left + 42.0, y), row[1], CONFIG.small_size, Color(BONE.darkened(0.1), alpha))
		y += LEFT_ROW


# Il tratto di stoffa sotto al nome: bordo mosso, punta strappata e cuciture.
func _cloth(at: Vector2, wide: float) -> void:
	var over: PackedVector2Array = PackedVector2Array()
	var under: PackedVector2Array = PackedVector2Array()
	var steps: int = 14
	for n: int in steps + 1:
		var t: float = n / float(steps)
		var lift: float = 2.4 * sin(t * 9.0) + 1.3 * sin(t * 23.0)
		var half: float = 7.5 * (1.0 - 0.25 * t)
		over.append(at + Vector2(t * wide, lift - half))
		under.append(at + Vector2(t * wide, lift + half))
	var shape: PackedVector2Array = over.duplicate()
	shape.append(at + Vector2(wide + 22.0, 1.0))
	shape.append(at + Vector2(wide + 6.0, 3.0))
	under.reverse()
	shape.append_array(under)
	draw_colored_polygon(shape, OCHRE)
	for n: int in steps:
		if n % 2 == 0:
			var from: Vector2 = under[steps - n] - Vector2(0.0, 3.5)
			draw_line(from, under[steps - n - 1] - Vector2(0.0, 3.5), OCHRE_DARK, 2.0, true)


func _text(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 7, Color(0.0, 0.0, 0.0, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)

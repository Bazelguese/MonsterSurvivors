class_name ZonesMapPage
extends MenuPage
## La colonna a destra della mappa: tutto quello che si legge di ciò che si guarda, e sotto cosa
## resta in giro. Riceve una ZonesMapThing e la impagina: se è lunga si stringe da sola.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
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
var _rows: Array[Row] = []
var _shares: float = 1.0
var _end: float = 0.0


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
	return not _left.is_empty() and _end + 24.0 <= _left_top()


# --- Impaginare ----------------------------------------------------------------------------

func _lay_out() -> void:
	_fit_title(_thing.title, CONFIG.title_size, CONFIG.page_width)
	_shares = 1.0
	_set_rows()
	while _end > CONFIG.page_bottom and CONFIG.line_size * _shares > CONFIG.least_size:
		_shares *= SHRINK
		_set_rows()


func _set_rows() -> void:
	_rows.clear()
	var lead: ZonesMapThing.Line = ZonesMapThing.Line.new()
	lead.text = _thing.lead
	_break(lead, maxi(roundi(CONFIG.lead_size * _shares), CONFIG.least_size), _thing.lead_color if _thing.lead_color.a > 0.0 else BONE)
	for line: ZonesMapThing.Line in _thing.lines:
		_break(line, maxi(roundi(CONFIG.line_size * _shares), CONFIG.least_size), {ZonesMapThing.Tone.BODY: BONE, ZonesMapThing.Tone.FAINT: FAINT, ZonesMapThing.Tone.OFF: OFF}[line.tone])
	_end = CONFIG.page_top + _title_tall() + AFTER_TITLE
	for row: Row in _rows:
		_end += row.tall
	if not _rows.is_empty():
		_end -= GAP * _shares


# Spezza una riga sulla larghezza della colonna.
func _break(line: ZonesMapThing.Line, size: int, color: Color) -> void:
	if line.text.is_empty():
		return
	var from: int = _rows.size()
	var indent: float = line.tall * _shares + 16.0 if line.picture != null else size * 1.45 if line.icon.is_valid() else 0.0
	if not line.head.is_empty():
		var head: Row = _new_row(line, size, indent)
		head.words.append([line.head, OCHRE if line.tone != ZonesMapThing.Tone.OFF else color])
	for words: Array in _wrap([[line.text, color]], size, CONFIG.page_width - indent):
		_new_row(line, size, indent).words.assign(words)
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


func _left_top() -> float:
	return CONFIG.page_bottom - (_left.size() - 1) * LEFT_ROW - 24.0


# --- Disegno --------------------------------------------------------------------------------

func _draw() -> void:
	if _thing == null:
		return
	var x: float = CONFIG.page_left
	_draw_title(Vector2(x, CONFIG.page_top), CONFIG.page_width)
	var y: float = CONFIG.page_top + _title_tall() + AFTER_TITLE
	for row: Row in _rows:
		if row.is_first and row.line.picture != null:
			draw_rect(Rect2(Vector2(x, y + 4.0), Vector2.ONE * row.line.tall * _shares), row.line.under)
			draw_texture_rect(row.line.picture, Rect2(Vector2(x, y + 4.0), Vector2.ONE * row.line.tall * _shares), false, Color(0.4, 0.4, 0.42) if row.line.tone == ZonesMapThing.Tone.OFF else Color.WHITE)
		elif row.is_first and row.line.icon.is_valid():
			row.line.icon.call(self, Vector2(x + row.size * 0.55, y + row.size * 0.68), row.size * 0.95)
		_draw_words(Vector2(x + row.indent, y + row.size), row.words, row.size)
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

class_name ZonesBranchPage
extends MenuPage
## La colonna a destra della pagina Cimeli: il nome, le frasi (nella partita, poi col boss), e in
## fondo le note su quello che si può ancora prendere. Se è lunga si stringe da sola.

const AFTER_TITLE: float = 44.0
const LINE: float = 1.24
const GAP: float = 20.0
const SHRINK: float = 0.95

@export var config: ZonesBranchConfig

## Le frasi e le note: [testo, colore].
var _says: Array[Array] = []
var _notes: Array[Array] = []
var _lines: Array[Array] = []
var _size: int = 0
var _end: float = 0.0


func show_page(title: String, says: Array[Array], notes: Array[Array]) -> void:
	_says = says
	_notes = notes
	_fit_title(title, config.title_size, config.page_width)
	_size = config.line_size
	_wrap_all()
	while _end > minf(config.page_bottom, notes_top() - 8.0) and _size > config.least_size:
		_size = maxi(floori(_size * SHRINK), config.least_size)
		_wrap_all()
	queue_redraw()


func end() -> float:
	return _end


func smallest() -> int:
	return _size


## Dove comincia la prima nota.
func notes_top() -> float:
	return config.notes_end - _note_lines().size() * config.note_size * LINE


## Tutto quello che c'è scritto.
func told() -> String:
	return " ".join([" ".join(_titles)] + (_says + _notes).map(func(piece: Array) -> String: return piece[0]))


func _wrap_all() -> void:
	_lines.clear()
	_end = config.page_top + _title_tall() + AFTER_TITLE
	for piece: Array in _says:
		var lines: Array[Array] = _wrap([piece], _size, config.page_width)
		_lines.append(lines)
		_end += lines.size() * _size * LINE + GAP


func _note_lines() -> Array[Array]:
	var all: Array[Array] = []
	for note: Array in _notes:
		all.append_array(_wrap([note], config.note_size, config.page_width))
	return all


func _draw() -> void:
	if _titles.is_empty():
		return
	_draw_title(Vector2(config.page_left, config.page_top), config.page_width)
	var y: float = config.page_top + _title_tall() + AFTER_TITLE
	for lines: Array in _lines:
		for words: Array in lines:
			_draw_words(Vector2(config.page_left, y + _size), words, _size)
			y += _size * LINE
		y += GAP
	y = notes_top()
	for words: Array in _note_lines():
		_draw_words(Vector2(config.page_left, y + config.note_size), words, config.note_size)
		y += config.note_size * LINE

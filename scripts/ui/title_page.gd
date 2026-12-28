class_name TitlePage
extends MenuPage
## Le scritte del titolo: il nome del gioco con le voci, o l'elenco delle modalità con la frase di quella
## guardata. Tiene anche i posti da cliccare. Cosa c'è scritto lo dice TitleScreen.

const DUSK: Color = Color(0.86, 0.76, 0.68)
const KEY: Color = Color(0.965, 0.64, 0.22)
const DIM: Color = Color(0.72, 0.68, 0.63)
const BOTTOM: float = 1046.0
const KEY_SIZE: int = 24
const TAG_SIZE: int = 26
const TRIAL_WORD: String = "in prova"

var config: TitleConfig

var _rows: Array[MenuRow] = []
var _looked: int = 0
var _modes: Array[ModeData] = []
var _boxes: Array[Rect2] = []
# Ogni scritta e dove sta, per le prove.
var _written: Array[Array] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## La prima pagina: modes vuoto. L'elenco delle modalità: una riga per modalità, più "Indietro".
func tell(rows: Array[MenuRow], modes: Array[ModeData], looked: int) -> void:
	_rows = rows
	_modes = modes
	look(looked)


func look(which: int) -> void:
	_looked = which
	queue_redraw()


func row_at(point: Vector2) -> int:
	for k: int in _boxes.size():
		if _boxes[k].has_point(point):
			return k
	return -1


func box(which: int) -> Rect2:
	return _boxes[which]


func written() -> Array[Array]:
	return _written


func _draw() -> void:
	if config == null:
		return
	_boxes.clear()
	_written.clear()
	if _modes.is_empty():
		_draw_root()
	else:
		_draw_modes()


func _draw_root() -> void:
	var wide: float = 0.0
	for k: int in config.name_lines.size():
		_say(NAME_FONT, Vector2(config.left, config.name_y + k * config.name_step), config.name_lines[k], config.name_size, BONE)
		wide = maxf(wide, _wide(NAME_FONT, config.name_lines[k], config.name_size))
	_cloth(Vector2(config.left, config.name_y + (config.name_lines.size() - 1) * config.name_step + 40.0), wide * 0.8)
	for k: int in _rows.size():
		_draw_row(k, Vector2(config.left + 2.0, config.row_y + k * config.row_step), config.row_size, config.row_step)
	_keys(["W S", "scegli", "INVIO", "conferma"])


func _draw_modes() -> void:
	_say(NAME_FONT, Vector2(config.left, config.heading_y), "Modalità", config.heading_size, BONE)
	for k: int in _rows.size():
		var at: Vector2 = Vector2(config.left + 2.0, config.mode_y + k * config.mode_step)
		var end: float = _draw_row(k, at, config.mode_size, config.mode_step)
		if k < _modes.size():
			end += 22.0
			_say(ElectricUi.small_font(), Vector2(end, at.y - 2.0), _modes[k].key, TAG_SIZE, KEY if k == _looked else Color(KEY, 0.7))
			if _modes[k].is_trial:
				end += _wide(ElectricUi.small_font(), _modes[k].key, TAG_SIZE) + 16.0
				_say(ElectricUi.small_font(), Vector2(end, at.y - 2.0), TRIAL_WORD, TAG_SIZE, DUSK if k == _looked else DIM)
	if _looked < _modes.size():
		var lines: Array[Array] = _wrap([[_modes[_looked].note, BONE]], config.note_size, config.note_wide)
		for k: int in lines.size():
			var words: String = " ".join(lines[k].map(func(word: Array) -> String: return word[0]))
			_say(ElectricUi.small_font(), Vector2(config.left + 4.0, config.note_y + k * config.note_size * 1.3), words, config.note_size, BONE)
	_keys(["W S", "scegli", "INVIO", "apri", "ESC", "indietro"])


# Una voce: quella guardata è chiara, sulla sua stoffa. Dice dove finisce.
func _draw_row(k: int, at: Vector2, size_now: int, step: float) -> float:
	var words: String = _rows[k].text
	var wide: float = _wide(NAME_FONT, words, size_now)
	_say(NAME_FONT, at, words, size_now, Color.WHITE if k == _looked else DIM)
	if k == _looked:
		_cloth(at + Vector2(-4.0, size_now * 0.28), wide)
	_boxes.append(Rect2(at.x - 20.0, at.y - step * 0.66, maxf(wide, 260.0) + 60.0, step * 0.98))
	return at.x + wide


func _keys(words: PackedStringArray) -> void:
	var at: Vector2 = Vector2(config.left, BOTTOM)
	for k: int in words.size():
		_say(ElectricUi.small_font(), at, words[k], KEY_SIZE, KEY if k % 2 == 0 else DUSK)
		at.x += _wide(ElectricUi.small_font(), words[k], KEY_SIZE) + (8.0 if k % 2 == 0 else 34.0)


func _say(font: Font, at: Vector2, text: String, size_now: int, color: Color) -> void:
	_text(font, at, text, size_now, color)
	_written.append([text, Rect2(at - Vector2(0.0, size_now * 0.74), Vector2(_wide(font, text, size_now), size_now * 0.86))])

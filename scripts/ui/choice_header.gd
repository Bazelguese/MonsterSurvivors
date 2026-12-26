class_name ChoiceHeader
extends Control
## Il titolo di una schermata di scelta nello stile "Manifesto": grande, in
## corsivo, in alto a destra ("Livello 7", "Mossa nuova", "Evoluzione"), e
## sotto una riga che dice cosa fare. Entra da destra quando la schermata si
## apre. A destra della riga può restare il posto per un comando piccolo
## (ChoiceMini, per esempio "Esc Indietro"). Solo disegno. Gira a tempo reale.

## Il bordo destro (pixel dal centro dello schermo), la riga di base del titolo
## alla grandezza normale, quanto sta sotto la riga piccola, lo spazio che hanno.
const RIGHT: float = 880.0
const TITLE_BASE: float = 150.0
const HINT_BELOW: float = 44.0
const ROOM: float = 1090.0
const NORMAL_SIZE: int = 128
const HINT_SIZE: int = 24
const ENTER_SECONDS: float = 0.3
const ENTER_FROM: float = 260.0
const COLOR: Color = Color(1.0, 0.82, 0.29)
const DARK: Color = Color(0.04, 0.04, 0.08)

var _title: String = ""
var _hint: String = ""
var _biggest: int = NORMAL_SIZE
var _reserve: float = 0.0
var _time: float = ENTER_SECONDS


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Scrive titolo e riga sotto. restart: rientra da destra. biggest: la
## grandezza del titolo (si rimpicciolisce se non ci sta). reserve: i pixel da
## lasciare liberi a destra della riga piccola, per un comando.
func announce(title: String, hint: String, restart: bool = false, biggest: int = NORMAL_SIZE, reserve: float = 0.0) -> void:
	_title = title
	_hint = hint
	_biggest = biggest
	_reserve = reserve
	if restart:
		_time = 0.0
	queue_redraw()


func shown_title() -> String:
	return _title


func shown_hint() -> String:
	return _hint


## Dove mettere un comando piccolo largo e alto così: a destra della riga piccola.
func mini_position(mini_size: Vector2) -> Vector2:
	return Vector2(size.x * 0.5 + RIGHT - mini_size.x, _hint_base() - 32.0)


func _title_base() -> float:
	return TITLE_BASE + (_biggest - NORMAL_SIZE) * 0.66


func _hint_base() -> float:
	return _title_base() + HINT_BELOW


func _process(delta: float) -> void:
	if _time < ENTER_SECONDS:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if _title == "":
		return
	var t: float = clampf(_time / ENTER_SECONDS, 0.0, 1.0)
	var right: float = size.x * 0.5 + RIGHT + ENTER_FROM * pow(1.0 - t, 3.0)
	var font: Font = ElectricUi.title_font()
	var title: Array = ChoiceCard.one_line(font, _title, _biggest, 48, ROOM, 3.0)
	ElectricUi.letters(self, font, Vector2(right + 6.0, _title_base() + 6.0), title[0], title[1], Color(DARK, 0.8 * t), 3.0, 1.0)
	ElectricUi.letters(self, font, Vector2(right, _title_base()), title[0], title[1], Color(COLOR, t), 3.0, 1.0)
	if _hint != "":
		var hint_right: float = right - 6.0 - (_reserve + 26.0 if _reserve > 0.0 else 0.0)
		var hint: Array = ChoiceCard.one_line(ElectricUi.small_font(), _hint, HINT_SIZE, 14, ROOM - (right - 6.0 - hint_right), 0.5)
		ElectricUi.write(self, Vector2(hint_right, _hint_base()), hint[0], hint[1], Color(ElectricUi.style().white, 0.88 * t), 1.0, 0.5)

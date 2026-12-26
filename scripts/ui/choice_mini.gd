class_name ChoiceMini
extends Control
## Un comando piccolo delle schermate di scelta nello stile "Manifesto": il
## tasto in un tassello bianco e accanto cosa fa ("Esc  Indietro", "4
## Rimescola"). Si accende sotto il mouse; il clic manda pressed. Spento è
## sbiadito (il clic arriva lo stesso: decide chi lo usa). Gira a tempo reale.

## Il giocatore ha fatto clic.
signal pressed

const HEIGHT: float = 46.0
const TEXT_SIZE: int = 24
const KEY_SIZE: int = 36
const LIT_COLOR: Color = Color(1.0, 0.82, 0.29)

var key_text: String = ""
var text: String = ""
var enabled: bool = true

var _hovering: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(func() -> void:
		_hovering = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hovering = false
		queue_redraw())


## Il tasto e la scritta; la grandezza si adatta.
func setup(key: String, what: String, can_pick: bool = true) -> void:
	key_text = key
	text = what
	enabled = can_pick
	custom_minimum_size = Vector2(_key_width() + 14.0 + ElectricUi.text_width(ElectricUi.small_font(), text, TEXT_SIZE, 0.5) + 6.0, HEIGHT)
	size = custom_minimum_size
	queue_redraw()


func _key_width() -> float:
	return maxf(HEIGHT, ElectricUi.text_width(ElectricUi.title_font(), key_text, KEY_SIZE) + 26.0)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var white: Color = ElectricUi.style().white
	var alpha: float = 1.0 if enabled else 0.4
	var width: float = _key_width()
	draw_colored_polygon(PackedVector2Array([Vector2(9.0, 0.0), Vector2(width, 0.0), Vector2(width - 9.0, HEIGHT), Vector2(0.0, HEIGHT)]), Color(white, alpha))
	ElectricUi.letters(self, ElectricUi.title_font(), Vector2(width * 0.5, HEIGHT * 0.5 + KEY_SIZE * 0.34), key_text, KEY_SIZE, Color(0.04, 0.04, 0.08, alpha), 0.0, 0.5)
	var lit: bool = _hovering and enabled
	ElectricUi.letters(self, ElectricUi.small_font(), Vector2(width + 14.0, HEIGHT * 0.5 + 8.0), text, TEXT_SIZE, Color(0.0, 0.0, 0.0, 0.8 * alpha), 0.5, 0.0, 4)
	ElectricUi.write(self, Vector2(width + 14.0, HEIGHT * 0.5 + 8.0), text, TEXT_SIZE, Color(LIT_COLOR if lit else white, alpha), 0.0, 0.5)

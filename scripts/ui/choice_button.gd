class_name ChoiceButton
extends Control
## Un pulsante grande delle schermate di scelta (regole decise da Davide il
## 2026-12-22): riquadro inclinato colorato col tasto, il nome in corsivo e
## una riga che dice cosa succede. Si alza e si accende sotto il mouse; se non
## si può scegliere è grigio (il clic arriva lo stesso: chi lo usa decide se
## rifiutarlo con un suono). Veste Elettrico. Gira a tempo reale.

## Il giocatore ha fatto clic.
signal pressed

const BUTTON_SIZE: Vector2 = Vector2(340.0, 96.0)
const SKEW: float = 6.0
const HOVER_SECONDS: float = 0.1
const HOVER_LIFT: float = 6.0
const OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.85)

var key_text: String = ""
var title: String = ""
var note: String = ""
var accent: Color = Color.WHITE
var enabled: bool = true

var _hovering: bool = false
var _hover: float = 0.0


func _init() -> void:
	custom_minimum_size = BUTTON_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)


func setup(key: String, name_text: String, note_text: String, color: Color, can_pick: bool = true) -> void:
	key_text = key
	title = name_text
	note = note_text
	accent = ElectricUi.vivid(color)
	enabled = can_pick
	queue_redraw()


func _process(delta: float) -> void:
	var target: float = 1.0 if _hovering and enabled else 0.0
	if not is_equal_approx(_hover, target):
		_hover = move_toward(_hover, target, delta / HOVER_SECONDS)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var tint: Color = accent if enabled else Color(0.5, 0.5, 0.55)
	var white: Color = ElectricUi.style().white
	draw_set_transform(Vector2(0.0, -HOVER_LIFT * _hover), 0.0, Vector2.ONE)
	var points: PackedVector2Array = ElectricUi.shape(Rect2(Vector2.ZERO, BUTTON_SIZE), SKEW)
	var glow: Color = tint.lerp(white, _hover * 0.6)
	ElectricUi.outline(self, points, Color(glow, 0.12 + 0.12 * _hover), 16.0)
	ElectricUi.outline(self, points, Color(glow, 0.26 + 0.2 * _hover), 7.0)
	var top: Color = Color(tint.darkened(0.28 - 0.08 * _hover), 0.97)
	var bottom: Color = Color(tint.darkened(0.44 - 0.08 * _hover), 0.97)
	draw_polygon(points, PackedColorArray([top, top, bottom, bottom]))
	ElectricUi.outline(self, points, tint.lerp(white, _hover), 3.0)
	var ink: Color = white if enabled else Color(white, 0.5)
	var left: float = 18.0
	if key_text != "":
		# Un tasto lungo ("Esc") ha il tassello più largo.
		var key_width: float = maxf(38.0, ElectricUi.text_width(ElectricUi.title_font(), key_text, 34) + 16.0)
		draw_colored_polygon(ElectricUi.shape(Rect2(14.0, 12.0, key_width, 38.0), 5.0), Color(white, 1.0 if enabled else 0.55))
		ElectricUi.letters(self, ElectricUi.title_font(), Vector2(14.0 + key_width * 0.5, 44.0), key_text, 34, tint.darkened(0.35), 0.0, 0.5)
		left = 14.0 + key_width + 14.0
	var room: float = BUTTON_SIZE.x - left - 14.0
	var name_text: Array = ChoiceCard.one_line(ElectricUi.title_font(), title.to_upper(), 46, 24, room, 1.0)
	ElectricUi.letters(self, ElectricUi.title_font(), Vector2(left, 48.0), name_text[0], name_text[1], OUTLINE, 1.0, 0.0, 5)
	ElectricUi.letters(self, ElectricUi.title_font(), Vector2(left, 48.0), name_text[0], name_text[1], ink, 1.0)
	if note != "":
		var line: Array = ChoiceCard.one_line(ElectricUi.small_font(), note, 18, 12, BUTTON_SIZE.x - 34.0, 0.5)
		ElectricUi.letters(self, ElectricUi.small_font(), Vector2(18.0, 80.0), line[0], line[1], OUTLINE, 0.5, 0.0, 4)
		ElectricUi.letters(self, ElectricUi.small_font(), Vector2(18.0, 80.0), line[0], line[1], ink, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

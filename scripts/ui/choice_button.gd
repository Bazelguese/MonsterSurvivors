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
## Di quanto lo spigolo alto va a destra, e il buio da cui parte il colore.
const SLANT: float = 26.0
const DARK: Color = Color(0.04, 0.04, 0.08)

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
	# Stile "Manifesto" (2026-12-22): fascia corta inclinata che va dal buio al
	# colore, col tasto grande, il nome e sotto cosa succede.
	var tint: Color = accent if enabled else Color(0.42, 0.43, 0.5)
	var white: Color = ElectricUi.style().white
	var full: Vector2 = BUTTON_SIZE
	draw_set_transform(Vector2(0.0, -HOVER_LIFT * _hover), 0.0, Vector2.ONE)
	var points: PackedVector2Array = PackedVector2Array([Vector2(SLANT, 0.0), Vector2(full.x, 0.0), Vector2(full.x - SLANT, full.y), Vector2(0.0, full.y)])
	var shadow: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		shadow.append(point + Vector2(0.0, 9.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.32))
	if _hover > 0.01:
		ElectricUi.outline(self, points, Color(tint, 0.3 * _hover), 14.0)
	var left_color: Color = DARK.lerp(tint, 0.38 + 0.3 * _hover)
	draw_polygon(points, PackedColorArray([left_color, tint, tint.darkened(0.12), left_color.darkened(0.1)]))
	if _hover > 0.01:
		ElectricUi.outline(self, points, Color(white, _hover), 3.0)
	var ink: Color = Color(white, 1.0 if enabled else 0.5)
	var font: Font = ElectricUi.title_font()
	var left: float = SLANT + 16.0
	if key_text != "":
		# Un tasto lungo ("Esc") si stringe per stare nel suo posto.
		var key_size: int = ElectricUi.fit(font, key_text, 112, 84.0, 0.0, 40)
		var key_at: Vector2 = Vector2(SLANT + 12.0, full.y - 10.0 - (112 - key_size) * 0.3)
		if enabled:
			ElectricUi.letters(self, font, key_at + Vector2(4.0, 4.0), key_text, key_size, Color(DARK, 0.9))
		ElectricUi.letters(self, font, key_at, key_text, key_size, Color(white, 1.0 if enabled else 0.25))
		left = key_at.x + ElectricUi.text_width(font, key_text, key_size) + 22.0
	var room: float = full.x - left - SLANT - 6.0
	var name_text: Array = ChoiceCard.one_line(font, title, 52, 24, room, 1.0)
	if enabled:
		ElectricUi.letters(self, font, Vector2(left + 3.0, 51.0), name_text[0], name_text[1], Color(DARK, 0.7), 1.0)
	ElectricUi.letters(self, font, Vector2(left, 48.0), name_text[0], name_text[1], ink, 1.0)
	if note != "":
		var line: Array = ChoiceCard.one_line(ElectricUi.small_font(), note, 18, 12, room, 0.5)
		ElectricUi.letters(self, ElectricUi.small_font(), Vector2(left + 2.0, 76.0), line[0], line[1], ink, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

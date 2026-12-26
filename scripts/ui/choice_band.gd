class_name ChoiceBand
extends Control
## La fascia col titolo delle schermate di scelta (regole decise da Davide il
## 2026-12-22), come quella del FOCUS: attraversa lo schermo un po' in
## pendenza, entra da sinistra, la scritta ci corre dentro. Il titolo lungo si
## rimpicciolisce per starci. Solo disegno. Gira a tempo reale.

## Altezza, dov'è il centro (pixel dall'alto), pendenza, secondi d'entrata.
const HEIGHT: float = 86.0
const CENTER: float = 190.0
const SLOPE: float = 0.02
const SECONDS: float = 0.22
## Grandezza della scritta, la più piccola, e quanta larghezza dello schermo può prendere.
const TEXT_SIZE: int = 92
const TEXT_SMALLEST: int = 40
const TEXT_SHARE: float = 0.86

var _text: String = ""
var _color: Color = Color.WHITE
var _time: float = SECONDS


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Mostra il titolo, in maiuscolo, su una fascia di quel colore. restart:
## la fascia rientra da capo (falso: cambia solo la scritta).
func announce(text: String, color: Color, restart: bool = true) -> void:
	_text = text.to_upper()
	_color = ElectricUi.vivid(color)
	if restart:
		_time = 0.0
	queue_redraw()


## La scritta sulla fascia. Per le prove.
func shown_text() -> String:
	return _text


func _process(delta: float) -> void:
	if _time < SECONDS and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if _text == "":
		return
	var t: float = clampf(_time / SECONDS, 0.0, 1.0)
	var enter: float = 1.0 - pow(1.0 - t, 3.0)
	var reach: float = size.x * enter
	var rise: float = size.x * SLOPE
	var top: float = CENTER - HEIGHT * 0.5
	var left_y: float = top + rise * 0.5
	var right_y: float = top + rise * 0.5 - rise * enter
	var points: PackedVector2Array = PackedVector2Array([Vector2(0.0, left_y), Vector2(reach, right_y), Vector2(reach, right_y + HEIGHT), Vector2(0.0, left_y + HEIGHT)])
	ElectricUi.outline(self, points, Color(_color, 0.14), 26.0)
	ElectricUi.outline(self, points, Color(_color, 0.3), 10.0)
	draw_colored_polygon(points, Color(_color, 0.94))
	var font: Font = ElectricUi.title_font()
	var text_size: int = ElectricUi.fit(font, _text, TEXT_SIZE, size.x * TEXT_SHARE, 6.0, TEXT_SMALLEST)
	var tracking: float = 6.0 * text_size / TEXT_SIZE
	var at: Vector2 = Vector2(size.x * 0.5 - (1.0 - enter) * 300.0, CENTER + text_size * 0.32)
	draw_set_transform(at, -SLOPE, Vector2.ONE)
	ElectricUi.letters(self, font, Vector2.ZERO, _text, text_size, Color(ElectricUi.ink_on(_color), enter), tracking, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

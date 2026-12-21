class_name DuelAnnounce
extends CanvasLayer
## L'annuncio del boss alla fine della partita (docs/PIANO_BOSS.md, passo D5):
## lo schermo si scurisce e compare la scritta, poi si apre il duello.

const TITLE: String = "IL BOSS"
const SUBTITLE: String = "Comincia il duello"
const VEIL: Color = Color(0.02, 0.02, 0.05)
const ACCENT: Color = Color(0.9, 0.35, 0.6)

var _canvas: Control
var _seconds: float = 0.0
var _age: float = -1.0


func _ready() -> void:
	layer = 110
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	_canvas.queue_redraw()


## Da collegare al segnale duel_announced del passaggio al duello.
func on_duel_announced(seconds: float) -> void:
	_seconds = maxf(seconds, 0.01)
	_age = 0.0
	_canvas.queue_redraw()


func _draw_canvas() -> void:
	if _age < 0.0:
		return
	var size: Vector2 = _canvas.size
	var share: float = clampf(_age / _seconds, 0.0, 1.0)
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(VEIL, clampf(share * 1.6, 0.0, 0.92)))
	var white: Color = ElectricUi.style().white
	ElectricUi.say(_canvas, Vector2(size.x * 0.5, size.y * 0.5), TITLE, 190, white, ACCENT, 0.5, 8.0, clampf(share * 4.0, 0.0, 1.0))
	ElectricUi.write(_canvas, Vector2(size.x * 0.5, size.y * 0.58), SUBTITLE, 36, Color(white, clampf(share * 3.0 - 0.6, 0.0, 1.0)), 0.5)

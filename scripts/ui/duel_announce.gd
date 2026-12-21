class_name DuelAnnounce
extends CanvasLayer
## L'annuncio del boss alla fine della partita (docs/PIANO_BOSS.md, passo D5):
## lo schermo si scurisce e compare la scritta, poi si apre il duello.

const TITLE: String = "IL BOSS"
const SUBTITLE: String = "Comincia il duello"
const VEIL: Color = Color(0.02, 0.02, 0.05)
const ACCENT: Color = Color(0.9, 0.35, 0.6)
## I tempi dell'annuncio, come quote della sua durata: prima lo schermo si
## scurisce, poi arriva il titolo, poi la riga sotto. Così il titolo non si
## legge sopra le scritte della partita (un "Liv. N!" appena comparso).
const VEIL_MAX: float = 0.92
const VEIL_FULL_AT: float = 0.23
const TITLE_FROM: float = 0.15
const TITLE_FULL_AT: float = 0.35
const SUBTITLE_FROM: float = 0.3
const SUBTITLE_FULL_AT: float = 0.6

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
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(VEIL, veil_alpha(share)))
	var white: Color = ElectricUi.style().white
	ElectricUi.say(_canvas, Vector2(size.x * 0.5, size.y * 0.5), TITLE, 190, white, ACCENT, 0.5, 8.0, title_alpha(share))
	ElectricUi.write(_canvas, Vector2(size.x * 0.5, size.y * 0.58), SUBTITLE, 36, Color(white, subtitle_alpha(share)), 0.5)


## Quanto è scuro lo schermo a questa quota dell'annuncio (da 0 a 1).
static func veil_alpha(share: float) -> float:
	return clampf(share / VEIL_FULL_AT, 0.0, 1.0) * VEIL_MAX


## Quanto si vede il titolo a questa quota dell'annuncio.
static func title_alpha(share: float) -> float:
	return clampf((share - TITLE_FROM) / (TITLE_FULL_AT - TITLE_FROM), 0.0, 1.0)


## Quanto si vede la riga sotto il titolo.
static func subtitle_alpha(share: float) -> float:
	return clampf((share - SUBTITLE_FROM) / (SUBTITLE_FULL_AT - SUBTITLE_FROM), 0.0, 1.0)

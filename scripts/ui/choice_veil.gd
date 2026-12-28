class_name ChoiceVeil
extends Control
## Il velo scuro dietro una scelta (smalto): prende i clic, così il gioco sotto non li riceve, e finisce con un
## taglio storto sopra la squadra, che resta accesa. whole = copre tutto.

const TONE: Color = Color(0.02, 0.018, 0.035, 0.7)
## Quanto resta scoperto, dal fondo.
const ENDS_ABOVE: float = 118.0

var whole: bool = false:
	set(value):
		whole = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	var low: float = size.y - ENDS_ABOVE
	if whole:
		draw_rect(Rect2(Vector2.ZERO, size), TONE)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(1180.0, size.y), Vector2(1120.0, low + 8.0), Vector2(0.0, low - 6.0)]), TONE)

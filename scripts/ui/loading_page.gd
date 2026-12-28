class_name LoadingPage
extends MenuPage
## Le scritte del caricamento: la strada fatta sotto a chi corre, dove si va, un consiglio.

const TRACK: Color = Color(0.3, 0.085, 0.07)
const DUSK: Color = Color(0.86, 0.76, 0.68)

var config: LoadingConfig

var _place: String = ""
var _tip: Array[Array] = []
# Fin dov'è arrivato chi corre.
var _reached: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func tell(place: String, tip: String) -> void:
	_place = place
	_tip = _wrap([[tip, DUSK]], config.tip_size, config.tip_wide) if tip != "" else [] as Array[Array]


func show_share(reached: float, seen: float) -> void:
	_reached = reached
	modulate.a = seen
	visible = seen > 0.0
	queue_redraw()


## Tutto quello che c'è scritto, e quanto è larga la riga più larga (per le prove).
func told() -> String:
	return _place + " " + " ".join(tip_lines())


func tip_lines() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: Array in _tip:
		out.append(" ".join(line.map(func(word: Array) -> String: return word[0])))
	return out


func _draw() -> void:
	# La strada: tinta fin dove è arrivato, scura fino al sole.
	draw_rect(Rect2(config.left, config.line_y, config.to_x - config.left, 5.0), TRACK)
	draw_rect(Rect2(config.left, config.line_y - 1.0, _reached - config.left, 7.0), OCHRE)
	_text(NAME_FONT, Vector2(config.left, config.place_y), _place, config.place_size, BONE)
	var lines: PackedStringArray = tip_lines()
	for k: int in lines.size():
		_text(ElectricUi.small_font(), Vector2(config.left + 2.0, config.tip_y + k * config.tip_size * 1.3), lines[k], config.tip_size, DUSK)

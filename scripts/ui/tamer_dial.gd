class_name TamerDial
extends Control
## Lo spicchio del domatore (deciso da Davide il 2026-12-24, esempio "A"): un
## quarto di cerchio nell'angolo in basso a destra. Lungo il bordo due archi:
## fuori la vita del domatore (rossa quando è poca), dentro il Focus che si può
## spendere; all'interno i due numeri. Prende il posto delle due barre che
## stavano sotto le caselle dei mostri. Solo disegno: i numeri glieli dà l'HUD.
## Se la vita non si sa (scene senza domatore) c'è solo il Focus.

const LIFE_RADIUS: float = 216.0
const FOCUS_RADIUS: float = 188.0
const THICKNESS: float = 20.0
const LIFE_COLOR: Color = Color(0.35, 0.8, 0.45)
const LIFE_TEXT_COLOR: Color = Color(0.55, 1.0, 0.6)
const LOW_COLOR: Color = Color(1.0, 0.45, 0.35)
## Sotto questa parte della vita massima arco e numero diventano rossi.
const LOW_SHARE: float = 0.3
const FOCUS_COLOR: Color = Color(0.35, 0.82, 1.0)
## Le scritte: distanza dal bordo destro, grandezze, e a quanti pixel dal fondo
## sta la linea di base di ogni riga (numero del Focus, sua etichetta, numero
## della vita, sua etichetta).
const TEXT_RIGHT: float = 18.0
const NUMBER_SIZE: int = 46
const MAX_SHARE: float = 0.52
const LABEL_SIZE: int = 16
const FOCUS_BASE: float = 14.0
const FOCUS_LABEL_BASE: float = 53.0
const LIFE_BASE: float = 69.0
const LIFE_LABEL_BASE: float = 108.0

var _life: int = -1
var _life_max: int = 1
var _focus: float = 0.0
var _focus_max: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## La vita del domatore. Ridisegna solo se cambia quello che si vede.
func set_life(life: int, maximum: int) -> void:
	if life == _life and maximum == _life_max:
		return
	_life = life
	_life_max = maxi(maximum, 1)
	queue_redraw()


## Il Focus che si può spendere.
func set_focus(amount: float, maximum: float) -> void:
	if int(amount) == int(_focus) and is_equal_approx(maximum, _focus_max) and is_equal_approx(amount / maxf(maximum, 0.001), _focus / maxf(_focus_max, 0.001)):
		return
	_focus = amount
	_focus_max = maxf(maximum, 0.001)
	queue_redraw()


## Per le prove: "life" e "focus" come si leggono ("64 / 100"; "" se la vita
## non si sa), "life_share" e "focus_share" (quanto sono pieni gli archi),
## "low" (vita in rosso) e "rect" (il riquadro dello spicchio sullo schermo).
func shown() -> Dictionary:
	return {
		"life": _life_text(), "focus": _focus_text(),
		"life_share": _life / float(_life_max) if _life >= 0 else 0.0, "focus_share": _focus / _focus_max,
		"low": _low(), "rect": Rect2(get_global_rect().end - Vector2(HudCorner.RADIUS, HudCorner.RADIUS), Vector2(HudCorner.RADIUS, HudCorner.RADIUS)),
	}


func _life_text() -> String:
	return "%d / %d" % [_life, _life_max] if _life >= 0 else ""


func _focus_text() -> String:
	return "%d / %d" % [int(_focus), int(_focus_max)]


func _low() -> bool:
	return _life >= 0 and _life < _life_max * LOW_SHARE


func _draw() -> void:
	var side: HudCorner.Hand = HudCorner.Hand.RIGHT
	HudCorner.disc(self, side, size)
	var with_life: bool = _life >= 0
	if with_life:
		HudCorner.gauge(self, side, size, LIFE_RADIUS, THICKNESS, _life / float(_life_max), LOW_COLOR if _low() else LIFE_COLOR)
		_number(LIFE_BASE, str(_life), " / %d" % _life_max, LOW_COLOR.lightened(0.15) if _low() else LIFE_TEXT_COLOR)
		_label(LIFE_LABEL_BASE, "DOMATORE", LOW_COLOR.lightened(0.15) if _low() else LIFE_TEXT_COLOR)
	HudCorner.gauge(self, side, size, FOCUS_RADIUS, THICKNESS, _focus / _focus_max, FOCUS_COLOR)
	_number(FOCUS_BASE, str(int(_focus)), " / %d" % int(_focus_max), FOCUS_COLOR.lightened(0.15))
	_label(FOCUS_LABEL_BASE, "FOCUS", FOCUS_COLOR.lightened(0.15))


# Quanto posto ha una riga la cui cima sta a top pixel dal fondo: fino
# all'arco di dentro.
func _room(top: float) -> float:
	return HudCorner.reach(FOCUS_RADIUS - THICKNESS * 0.5 - 4.0, top) - TEXT_RIGHT - 6.0


# Un numero grande col suo massimo piccolo accanto, allineati a destra; se non
# ci stanno si rimpiccioliscono insieme.
func _number(base: float, value: String, maximum: String, color: Color) -> void:
	var font: Font = ElectricUi.title_font()
	var big: int = NUMBER_SIZE
	var room: float = _room(base + NUMBER_SIZE * 0.7)
	while big > 20 and ElectricUi.text_width(font, value, big) + ElectricUi.text_width(font, maximum, int(big * MAX_SHARE)) > room:
		big -= 1
	var small: int = int(big * MAX_SHARE)
	var at: Vector2 = Vector2(size.x - TEXT_RIGHT, size.y - base)
	var taken: float = HudCorner.ink(self, font, at, maximum, small, color, 1.0)
	HudCorner.ink(self, font, at - Vector2(taken, 0.0), value, big, color, 1.0)


func _label(base: float, value: String, color: Color) -> void:
	var font: Font = ElectricUi.small_font()
	var text_size: int = ElectricUi.fit(font, value, LABEL_SIZE, _room(base + LABEL_SIZE * 0.75), 1.5, 10)
	HudCorner.ink(self, font, Vector2(size.x - TEXT_RIGHT, size.y - base), value, text_size, Color(color, 0.9), 1.0, 1.5)

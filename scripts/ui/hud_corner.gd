class_name HudCorner
extends RefCounted
## Gli attrezzi dei due spicchi dell'HUD (decisi da Davide il 2026-12-24,
## esempio "A"): un quarto di cerchio appoggiato a un angolo in basso dello
## schermo, scuro e col bordo chiaro, con archi lungo il bordo che si riempiono.
## A destra lo usa il domatore (TamerDial), a sinistra la riserva (ReserveStrip).
## Gli angoli si danno in gradi: 0 lungo il bordo basso dello schermo, 90 in
## verticale lungo il lato, per tutti e due gli angoli dello schermo.

enum Hand { LEFT, RIGHT }

## Il raggio dello spicchio (pixel) e fra quali gradi stanno gli archi.
const RADIUS: float = 238.0
## Quanto una scritta delle schermate di scelta resta staccata dallo spicchio.
const CLEAR: float = 14.0
const ARC_FROM: float = 5.0
const ARC_TO: float = 85.0
const BACK_COLOR: Color = Color(0.03, 0.04, 0.07, 0.84)
const EDGE_COLOR: Color = Color(0.74, 0.84, 0.96)
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.9)
const TRACK_COLOR: Color = Color(1.0, 1.0, 1.0, 0.13)


## L'angolo dello schermo (grande size) a cui lo spicchio è appoggiato.
static func corner(side: Hand, size: Vector2) -> Vector2:
	return Vector2(0.0 if side == Hand.LEFT else size.x, size.y)


## Il punto a distanza r dall'angolo, a tanti gradi dal bordo basso.
static func point(side: Hand, size: Vector2, r: float, degrees: float) -> Vector2:
	var a: float = deg_to_rad(degrees)
	return corner(side, size) + Vector2(cos(a) if side == Hand.LEFT else -cos(a), -sin(a)) * r


## Quanto è largo, a height pixel dal fondo dello schermo, un cerchio di raggio r
## centrato nell'angolo: fin dove ci sta una scritta.
static func reach(r: float, height: float) -> float:
	return sqrt(maxf(r * r - height * height, 0.0))


## Fin dove può arrivare a destra una scritta delle schermate di scelta, che finisce all'altezza
## bottom, senza salire sullo spicchio del domatore (che lì resta acceso).
static func clear_right(view: Vector2, right: float, bottom: float) -> float:
	return minf(right, view.x - reach(RADIUS, maxf(view.y - bottom, 0.0)) - CLEAR)


## Il fondo: il quarto di cerchio scuro col bordo chiaro e la sua luce.
static func disc(canvas: CanvasItem, side: Hand, size: Vector2, radius: float = RADIUS) -> void:
	var center: Vector2 = corner(side, size)
	canvas.draw_circle(center, radius, BACK_COLOR)
	_arc(canvas, side, center, radius, 0.0, 90.0, Color(EDGE_COLOR, 0.12), 14.0)
	_arc(canvas, side, center, radius, 0.0, 90.0, Color(EDGE_COLOR, 0.22), 7.0)
	_arc(canvas, side, center, radius, 0.0, 90.0, EDGE_COLOR, 3.0)


## Un arco che si riempie da from verso to: share è la parte piena (0-1).
static func gauge(canvas: CanvasItem, side: Hand, size: Vector2, r: float, thickness: float, share: float, color: Color,
		from: float = ARC_FROM, to: float = ARC_TO) -> void:
	var center: Vector2 = corner(side, size)
	_arc(canvas, side, center, r, from, to, OUTLINE_COLOR, thickness + 4.0)
	_arc(canvas, side, center, r, from, to, TRACK_COLOR, thickness)
	var full: float = clampf(share, 0.0, 1.0)
	if full > 0.001:
		_arc(canvas, side, center, r, from, lerpf(from, to, full), Color(color, 0.3), thickness + 6.0)
		_arc(canvas, side, center, r, from, lerpf(from, to, full), color, thickness)


## Una scritta piegata lungo il cerchio di raggio r, col centro a middle gradi:
## si legge da sinistra a destra, con le lettere in piedi verso fuori.
static func curved(canvas: CanvasItem, font: Font, side: Hand, size: Vector2, r: float, middle: float, value: String,
		text_size: int, color: Color, tracking: float = 1.5) -> void:
	var width: float = ElectricUi.text_width(font, value, text_size, tracking)
	var along: float = -width * 0.5
	for k: int in value.length():
		var letter: String = value[k]
		var letter_width: float = ElectricUi.letter_width(font, letter, text_size)
		# Da sinistra a destra: a sinistra i gradi scendono, a destra salgono.
		var turn: float = rad_to_deg((along + letter_width * 0.5) / r)
		var degrees: float = middle - turn if side == Hand.LEFT else middle + turn
		var a: float = deg_to_rad(degrees)
		canvas.draw_set_transform(point(side, size, r, degrees), PI * 0.5 - a if side == Hand.LEFT else a - PI * 0.5, Vector2.ONE)
		var at: Vector2 = Vector2(-letter_width * 0.5, 0.0)
		canvas.draw_string_outline(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, 5, OUTLINE_COLOR)
		canvas.draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)
		along += letter_width + tracking
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Una scritta dritta col bordo scuro. Torna la larghezza.
static func ink(canvas: CanvasItem, font: Font, at: Vector2, value: String, text_size: int, color: Color,
		align: float = 0.0, tracking: float = 0.0) -> float:
	ElectricUi.letters(canvas, font, at, value, text_size, OUTLINE_COLOR, tracking, align, maxi(int(text_size / 6.0), 4))
	return ElectricUi.letters(canvas, font, at, value, text_size, color, tracking, align)


# Un arco fra due gradi, attorno all'angolo.
static func _arc(canvas: CanvasItem, side: Hand, center: Vector2, r: float, from: float, to: float, color: Color, width: float) -> void:
	var start: float = -deg_to_rad(from) if side == Hand.LEFT else PI + deg_to_rad(from)
	var end: float = -deg_to_rad(to) if side == Hand.LEFT else PI + deg_to_rad(to)
	canvas.draw_arc(center, r, start, end, maxi(int(absf(to - from) * 0.7), 8), color, width, true)

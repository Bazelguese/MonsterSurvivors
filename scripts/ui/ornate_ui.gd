class_name OrnateUi
extends RefCounted
## Gli ornamenti dell'interfaccia del Focus in stile Octopath (chiesto da
## Davide il 2026-12-03): pannelli scuri semitrasparenti, fili dorati sottili,
## rombi agli angoli, luci morbide. Li usano ruota, riquadro della mira e cut-in,
## così si somigliano. Solo disegno, su un qualunque CanvasItem.

const PANEL: Color = Color(0.04, 0.05, 0.09, 0.84)
const GOLD: Color = Color(0.88, 0.75, 0.46)
const GOLD_DIM: Color = Color(0.62, 0.5, 0.3, 0.8)
const TEXT: Color = Color(0.97, 0.95, 0.9)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.7)


## Pannello scuro con doppio filo dorato e un rombo a ogni angolo.
static func panel(canvas: CanvasItem, rect: Rect2, accent: Color) -> void:
	canvas.draw_rect(rect, PANEL)
	# Un velo del colore dell'elemento in alto, che sfuma verso il basso.
	var top: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(rect.size.y * 0.45, 60.0)))
	canvas.draw_polygon(PackedVector2Array([top.position, top.position + Vector2(top.size.x, 0.0), top.end, top.position + Vector2(0.0, top.size.y)]),
			PackedColorArray([Color(accent, 0.28), Color(accent, 0.28), Color(accent, 0.0), Color(accent, 0.0)]))
	canvas.draw_rect(rect, GOLD, false, 1.5)
	canvas.draw_rect(rect.grow(-5.0), GOLD_DIM, false, 1.0)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		diamond(canvas, corner, 6.0, GOLD)


## Un rombo pieno con un punto chiaro al centro.
static func diamond(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size, 0.0), at + Vector2(0.0, size), at + Vector2(-size, 0.0)]), color)
	canvas.draw_circle(at, size * 0.3, Color(1.0, 1.0, 0.95, color.a))


## Filo dorato orizzontale che sfuma ai due capi, con un rombo al centro.
static func rule(canvas: CanvasItem, center: Vector2, half_width: float, color: Color) -> void:
	var left: Vector2 = center - Vector2(half_width, 0.0)
	var right: Vector2 = center + Vector2(half_width, 0.0)
	canvas.draw_polyline_colors(PackedVector2Array([left, center, right]), PackedColorArray([Color(color, 0.0), color, Color(color, 0.0)]), 1.5, true)
	diamond(canvas, center, 5.0, color)


## Un alone morbido: cerchi concentrici sempre più tenui.
static func halo(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	for k: int in 5:
		var share: float = 1.0 - k * 0.18
		canvas.draw_circle(at, radius * share, Color(color, color.a * 0.14 * (k + 1) / 5.0))


## La grandezza più vicina a "size" con cui il testo sta in "width" pixel
## (non sotto "smallest"): i nomi lunghi rimpiccioliscono invece di tagliarsi.
static func fit_size(font: Font, value: String, size: int, width: float, smallest: int = 12) -> int:
	while size > smallest and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


## Testo con un'ombra morbida sotto, invece del contorno nero.
static func text(canvas: CanvasItem, font: Font, at: Vector2, value: String, align: HorizontalAlignment, width: float, size: int, color: Color) -> void:
	canvas.draw_string(font, at + Vector2(2.0, 3.0), value, align, width, size, Color(SHADOW, SHADOW.a * color.a))
	canvas.draw_string(font, at, value, align, width, size, color)

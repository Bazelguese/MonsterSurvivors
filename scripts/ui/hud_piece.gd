class_name HudPiece
extends Control
## Una zona dello schermo di gioco: riceve i messaggi con put e li disegna a modo suo.
## La base comune: la lastra scura col filo e lo spigolo del colore. Tempo reale.

const CONFIG: HudZonesConfig = preload("res://data/config/hud_zones.tres")
const BACK: Color = Color(0.043, 0.051, 0.086)
const GOLD: Color = Color(1.0, 0.82, 0.29)
const EMPTY: Color = Color(0.17, 0.14, 0.2)
## Sotto questa grandezza una scritta non si legge più: i testi dei dati devono starci.
const SMALLEST: int = 16
## Una scritta sul mondo scivolata sotto un cartello: quanto ne sta staccata.
const BOARD_GAP: float = 6.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## message null = chi parla non ha più niente da dire.
func put(_source: StringName, _message: HudMessage) -> void:
	pass


## Il riquadro che la zona occupa adesso (vuoto = niente).
func frame() -> Rect2:
	return Rect2()


## Dove scrivere una cosa del mondo (il nome di un luogo) perché non finisca dietro un cartello:
## al suo posto, o appena sotto. spot = dove; wide = larghezza; up e down = quanto sale e scende.
static func below(boards: Array[Rect2], spot: Vector2, wide: float, up: float, down: float) -> Vector2:
	for pass_no: int in boards.size():
		var moved: bool = false
		for board: Rect2 in boards:
			if board.intersects(Rect2(spot.x - wide * 0.5, spot.y - up, wide, up + down)):
				spot.y = board.end.y + up + BOARD_GAP
				moved = true
		if not moved:
			break
	return spot


## La lastra: fondo scuro, filo sotto e (edge > 0) lo spigolo a sinistra del colore.
static func plate(canvas: CanvasItem, rect: Rect2, color: Color, skew: float, edge: float = 0.0, alpha: float = 1.0) -> void:
	canvas.draw_colored_polygon(ElectricUi.shape(rect, skew), Color(BACK, 0.92 * alpha))
	if edge > 0.0:
		canvas.draw_colored_polygon(ElectricUi.shape(Rect2(rect.position, Vector2(edge, rect.size.y)), skew), Color(color, alpha))
	canvas.draw_line(Vector2(rect.position.x - skew, rect.end.y), Vector2(rect.end.x - skew, rect.end.y), Color(color, alpha), 4.0, true)


static func ink(canvas: CanvasItem, font: Font, at: Vector2, text: String, size_px: int, color: Color, align: float = 0.0) -> float:
	ElectricUi.letters(canvas, font, at, text, size_px, Color(0.0, 0.0, 0.0, 0.85 * color.a), 0.6, align, 6)
	return ElectricUi.letters(canvas, font, at, text, size_px, color, 0.6, align)


static func wide(font: Font, text: String, size_px: int) -> float:
	return ElectricUi.text_width(font, text, size_px, 0.6)


## Il tasto: una lastrina bianca larga quanto la scritta. at = il centro. Torna la larghezza.
static func key_cap(canvas: CanvasItem, at: Vector2, text: String, size_px: float, alpha: float = 1.0) -> float:
	var cap: float = key_width(text, size_px)
	canvas.draw_colored_polygon(ElectricUi.shape(Rect2(at - Vector2(cap, size_px) * 0.5, Vector2(cap, size_px)), size_px * 0.12), Color(ElectricUi.style().white, alpha))
	ElectricUi.letters(canvas, ElectricUi.title_font(), at + Vector2(0.0, size_px * 0.34), text, int(size_px * 0.92), Color(BACK, alpha), 0.0, 0.5)
	return cap


static func key_width(text: String, size_px: float) -> float:
	return maxf(size_px, wide(ElectricUi.title_font(), text, int(size_px * 0.92)) + size_px * 0.4)

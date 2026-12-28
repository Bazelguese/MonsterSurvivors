class_name HudPiece
extends Control
## Una zona dello schermo di gioco: riceve i messaggi con put e li disegna a modo suo, in smalto
## (passo S2). La base comune: un foglio di pezzi scolpiti (_carve) e sopra le scritte (_write), rifatti
## solo quando cambia quello che si vede (_signature). Tempo reale.

const CONFIG: HudZonesConfig = preload("res://data/config/hud_zones.tres")
const GOLD: Color = Color(1.0, 0.82, 0.29)
## Sotto questa grandezza una scritta non si legge al volo: i testi dei dati devono starci.
const SMALLEST: int = 24
## Una scritta sul mondo scivolata sotto un cartello: quanto ne sta staccata.
const BOARD_GAP: float = 6.0
const FARTHEST: float = 6000.0
const OUTSIDE: float = 40.0

## Quanto è nuovo quello che dice: all'arrivo si legge tutto, poi si ritira.
var news: HudNews = HudNews.new()
## Falso mentre le zone sono nascoste: il tempo delle novità sta fermo.
var running: bool = true

var _sheet: EnamelSheet
var _ink: Control
var _look: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet = EnamelSheet.new()
	add_child(_sheet)
	_ink = Control.new()
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ink.draw.connect(_write)
	add_child(_ink)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var look: String = _signature()
	if look == _look:
		return
	_look = look
	_sheet.begin()
	_carve()
	_sheet.commit()
	_ink.queue_redraw()


# Quanto tempo passa per le novità in questo fotogramma.
func _news_delta(delta: float) -> float:
	return delta if running and is_visible_in_tree() else 0.0


## Vero finché si tiene premuto Tab: ogni pezzo dice tutto quello che sa.
static func details_held() -> bool:
	return InputMap.has_action(Hud.DETAILS_ACTION) and Input.is_action_pressed(Hud.DETAILS_ACTION)


## message null = chi parla non ha più niente da dire.
func put(_source: StringName, _message: HudMessage) -> void:
	pass


## Il riquadro che la zona occupa adesso (vuoto = niente).
func frame() -> Rect2:
	return Rect2()


# Tutto quello da cui dipende il disegno: se non cambia, non si riscolpisce.
func _signature() -> String:
	return ""


func _carve() -> void:
	pass


func _write() -> void:
	pass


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


## Una scritta sul mondo: su una striscia nera storta, perché si legga su qualunque fondo.
static func strip(canvas: CanvasItem, at: Vector2, text: String, size_px: int, color: Color, align: float = 0.5) -> void:
	# Lontanissimo fuori dallo schermo la striscia non si riesce a disegnare.
	if text.is_empty() or absf(at.x) > FARTHEST or absf(at.y) > FARTHEST:
		return
	var long: float = Enamel.wide(text, size_px)
	var from: Vector2 = at - Vector2(long * align, size_px * 0.8)
	var tall: float = size_px * 1.08
	canvas.draw_colored_polygon(PackedVector2Array([from + Vector2(-8.0, 2.0), from + Vector2(long + 14.0, -2.0), from + Vector2(long + 7.0, tall - 1.0), from + Vector2(-14.0, tall + 2.0)]), Color(Enamel.CONFIG.ink, 0.86 * color.a))
	Enamel.write(canvas, at, text, size_px, color, align, 0.0, false)

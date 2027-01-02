class_name EnamelBoard
extends Control
## La base di una schermata di scelta in smalto coi suoi posti disegnati a mano (passo S6: cimelio, premi,
## squadra offerta, tana): quattro strati (pezzi, figure, pezzi sopra, scritte), una scelta guardata che si
## allarga, mouse, A/D, frecce, clic e Invio. Chi la estende dice dove stanno i posti (rect_of), cosa si legge
## (texts) e cosa si scolpisce (_carve_board, _draw_figures). Il nodo resta fermo mentre i pezzi entrano, così
## i clic valgono subito. Tempo reale.

signal picked(index: int)
signal pointed(index: int)

const SECONDS: float = 0.13
const ENTER_SECONDS: float = 0.24
const DIM: Color = Color(0.74, 0.72, 0.78)
const DARK: Color = Color(0.5, 0.5, 0.56)

## Si guarda anche con W/S e le frecce su e giù (dove non servono ad altro).
var also_vertical: bool = false
## Vero: la scelta è altrove (una lista di lastre sopra): qui niente mouse né tasti.
var is_still: bool = false

var _count: int = 0
var _cursor: int = -1
var _shares: PackedFloat32Array = PackedFloat32Array()
var _enter: float = 1.0
var _low: EnamelSheet = EnamelSheet.new()
var _faces: Control = Control.new()
var _high: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part: Control in [_low, _faces, _high, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_faces.draw.connect(_draw_figures)
	_ink.draw.connect(_write)


## Quante scelte, e quale si guarda per prima; restart = la schermata si apre adesso.
func begin(count: int, start: int, restart: bool) -> void:
	_count = count
	_shares.resize(count)
	for k: int in count:
		_shares[k] = 1.0 if k == start else 0.0
	if restart:
		_enter = 0.0
	_cursor = -1
	if count > 0:
		point(start)
	else:
		_paint()


func cursor() -> int:
	return _cursor


func point(index: int) -> void:
	if index == _cursor or index < 0 or index >= _count:
		return
	_cursor = index
	_paint()
	pointed.emit(index)


## I tasti che guardano e prendono. Vero se il tasto era suo.
func press(event: InputEvent) -> bool:
	if _count == 0 or is_still:
		return false
	var pairs: Array = [[&"move_left", &"move_right"], [&"ui_left", &"ui_right"]]
	if also_vertical:
		pairs.append_array([[&"move_up", &"move_down"], [&"ui_up", &"ui_down"]])
	for pair: Array in pairs:
		for k: int in 2:
			if event.is_action_pressed(pair[k]):
				point(posmod(_cursor + k * 2 - 1, _count))
				return true
	if event.is_action_pressed(&"focus_accept"):
		picked.emit(_cursor)
		return true
	return false


func _gui_input(event: InputEvent) -> void:
	if is_still:
		return
	if event is InputEventMouseMotion:
		point(spot_at((event as InputEventMouseMotion).position))
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and spot_at(click.position) >= 0:
		accept_event()
		picked.emit(spot_at(click.position))


## La scelta sotto quel punto (-1 = nessuna).
func spot_at(at: Vector2) -> int:
	for k: int in _count:
		if rect_of(k, true).has_point(at):
			return k
	return -1


func _process(delta: float) -> void:
	var moves: bool = _enter < 1.0
	_enter = minf(_enter + delta / ENTER_SECONDS, 1.0)
	for k: int in _shares.size():
		var goal: float = 1.0 if k == _cursor else 0.0
		if _shares[k] != goal:
			_shares[k] = move_toward(_shares[k], goal, delta / SECONDS)
			moves = true
	if moves:
		_paint()


## Per le prove: tutto è già al suo posto.
func settle() -> void:
	_process(10.0)


## Quanto la scelta k è quella guardata (1), adesso o a movimento finito.
func share_of(k: int, at_rest: bool) -> float:
	return (1.0 if k == _cursor else 0.0) if at_rest else _shares[k]


## In riga, larghi uguali tranne quella guardata: dove comincia e quanto è larga la k.
func _span(k: int, at_rest: bool, middle: float, narrow: float, lit: float, gap: float) -> Vector2:
	var x: float = middle - (narrow * (_count - 1) + lit + gap * (_count - 1)) * 0.5
	for n: int in k:
		x += lerpf(narrow, lit, share_of(n, at_rest)) + gap
	return Vector2(x, lerpf(narrow, lit, share_of(k, at_rest)))


func _paint() -> void:
	for part: Control in [_low, _faces, _high, _ink]:
		part.position = _entering() * pow(1.0 - _enter, 3.0)
	_low.begin()
	_high.begin()
	_carve_board()
	_low.commit()
	_high.commit()
	_faces.queue_redraw()
	_ink.queue_redraw()


func _write() -> void:
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3])


# --- Da riempire -------------------------------------------------------------------------------

## Il posto della scelta k, com'è adesso o a movimento finito.
func rect_of(_k: int, _at_rest: bool = false) -> Rect2:
	return Rect2()


## Tutte le scritte a movimento finito: [testo, grandezza, dove comincia, colore]. Le leggono anche le prove.
func texts() -> Array[Array]:
	return []


## Da dove entrano i pezzi.
func _entering() -> Vector2:
	return Vector2(0.0, -900.0)


func _carve_board() -> void:
	pass


func _draw_figures() -> void:
	pass


# --- Attrezzi ----------------------------------------------------------------------------------

## Una scritta col centro in x.
static func centered(text: String, size_px: int, x: float, y: float, color: Color) -> Array:
	return [text, size_px, Vector2(x - Enamel.wide(text, size_px) * 0.5, y), color]


## Righe a capo da at in giù: rows = [testo, colore]. Restituisce la y della riga dopo.
static func lines(out: Array[Array], rows: Array, at: Vector2, size_px: int, step: float, room: float, is_centered: bool = false) -> float:
	var y: float = at.y
	for row: Array in rows:
		if row[0] == "":
			continue
		for piece: String in Enamel.wrapped(row[0], size_px, room):
			out.append(centered(piece, size_px, at.x, y, row[1]) if is_centered else [piece, size_px, Vector2(at.x, y), row[1]])
			y += step
	return y


## Il posto di una scritta.
static func text_rect(text: Array) -> Rect2:
	return Rect2((text[2] as Vector2).x, (text[2] as Vector2).y - text[1] * 0.72, Enamel.wide(text[0], text[1]), text[1] * 0.9)


## Il titolo con l'iniziale sulla tessera d'osso: il pezzo nero sotto e la tessera.
func _carve_title(title: String, size_px: int, at: Vector2, long: float, low: float) -> void:
	_high.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(at.x + long + 100.0, -20.0), Vector2(at.x + long + 58.0, low - 14.0), Vector2(-20.0, low)]), Enamel.CONFIG.ink)


## Una figura che sta in room coi piedi sul fondo, ritagliata.
func _stand(picture: Texture2D, room: Rect2, clip: PackedVector2Array = PackedVector2Array(), tint: Color = Color.WHITE, spill: float = 1.0) -> void:
	if picture == null:
		return
	var used: Rect2 = ChoiceHero.used_of(picture)
	# spill oltre 1: in un posto stretto la figura si vede in parte, invece di farsi piccola.
	var zoom: float = maxf(minf(room.size.x / used.size.x, room.size.y / used.size.y), minf(room.size.y * 0.8 / used.size.y, room.size.x * spill / used.size.x) if spill > 1.0 else 0.0)
	var area: Vector2 = used.size * zoom
	Enamel.face(_faces, picture, used, Vector2(room.get_center().x, room.end.y - area.y * 0.5), area.x, clip, 0.0, tint)

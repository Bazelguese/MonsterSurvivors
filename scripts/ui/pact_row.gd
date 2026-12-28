class_name PactRow
extends Control
## Chi lasciare, nel patto (smalto, passo S5): i mostri in fila, ognuno in un riquadro storto coi raggi del suo
## elemento. Quello guardato si allarga e si accende, e sotto si legge tutto quello che si perde lasciandolo; in
## fondo a destra c'è, piccola, la creatura che entra. Si guarda col mouse o con A/D, si sceglie con clic, Invio
## o il suo numero (i numeri li legge PactScreen). Tempo reale.

signal picked(index: int)
signal pointed(index: int)

const FROM: Vector2 = Vector2(48.0, 196.0)
const TALL: float = 470.0
const TITLE_AT: Vector2 = Vector2(64.0, 92.0)
const TITLE: int = 72
const TITLE_ROOM: float = 1480.0
const HINT: int = 28
const WHOLE: float = 1824.0
const GAP: float = 22.0
const LIT_WIDE: float = 520.0
const LEAN: float = 34.0
const RIM: float = 12.0
const SECONDS: float = 0.13
const ENTER_SECONDS: float = 0.24
const NAME: int = 60
const SMALL: int = 26
const DETAIL_AT: Vector2 = Vector2(68.0, 756.0)
const DETAIL_ROOM: float = 1330.0
const LINE: int = 27
const LINE_STEP: float = 33.0
const COMES_AT: Vector2 = Vector2(1650.0, 784.0)
const DARK: Color = Color(0.5, 0.5, 0.56)


## Uno della fila.
class Entry:
	var key: String = ""
	var name: String = ""
	var picture: Texture2D
	var tones: EnamelTones = Enamel.CONFIG.off
	## Sotto il nome: dove sta e il livello.
	var place: String = ""
	## Tutto quello che si perde: [testo, colore].
	var details: Array[Array] = []


var _all: Array[Entry] = []
var _comes: Texture2D
var _comes_tones: EnamelTones = Enamel.CONFIG.off
var _comes_text: String = ""
var _title: String = ""
var _hint: String = ""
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
	_faces.draw.connect(_draw_faces)
	_ink.draw.connect(_write)


func fill(title: String, hint: String, all: Array[Entry], comes: Texture2D, comes_tones: EnamelTones, comes_text: String) -> void:
	_title = title
	_hint = hint
	_all = all
	_comes = comes
	_comes_tones = comes_tones
	_comes_text = comes_text
	_shares.clear()
	for k: int in all.size():
		_shares.append(1.0 if k == 0 else 0.0)
	_enter = 0.0
	_cursor = -1
	point(0)


func shown_title() -> String:
	return _title


func shown_hint() -> String:
	return _hint


func shown_comes() -> Texture2D:
	return _comes


func entries() -> Array[Entry]:
	return _all


func cursor() -> int:
	return _cursor


func point(index: int) -> void:
	if index == _cursor or index < 0 or index >= _all.size():
		return
	_cursor = index
	_paint()
	pointed.emit(index)


func press(event: InputEvent) -> bool:
	if _all.is_empty():
		return false
	for k: int in 2:
		if event.is_action_pressed([&"move_left", &"move_right"][k]) or event.is_action_pressed([&"ui_left", &"ui_right"][k]):
			point(posmod(_cursor + k * 2 - 1, _all.size()))
			return true
	if event.is_action_pressed(&"focus_accept"):
		picked.emit(_cursor)
		return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		point(_at((event as InputEventMouseMotion).position))
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _at(click.position) >= 0:
		accept_event()
		picked.emit(_at(click.position))


func _at(spot: Vector2) -> int:
	for k: int in _all.size():
		if rect_of(k, true).grow_individual(GAP * 0.5, 30.0, GAP * 0.5, 30.0).has_point(spot):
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


# --- Misure e scritte --------------------------------------------------------------------------

## Il riquadro k, com'è adesso (o come sarà, quando si ferma).
func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var room: float = WHOLE - GAP * (_all.size() - 1)
	var narrow: float = minf((room - LIT_WIDE) / maxf(_all.size() - 1, 1.0), LIT_WIDE * 0.8)
	var x: float = FROM.x
	for n: int in k + 1:
		var share: float = (1.0 if n == _cursor else 0.0) if at_rest else _shares[n]
		var wide: float = lerpf(narrow, LIT_WIDE, share)
		if n == k:
			return Rect2(x, FROM.y - 14.0 * share, wide, TALL + 28.0 * share)
		x += wide + GAP
	return Rect2()


func title_size() -> int:
	return Enamel.fit(_title, TITLE, TITLE_ROOM)


## Le righe sotto, a capo: [testo, grandezza, dove comincia, colore].
func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var y: float = DETAIL_AT.y
	for row: Array in _all[_cursor].details:
		for piece: String in Enamel.wrapped(row[0], LINE, DETAIL_ROOM):
			out.append([piece, LINE, Vector2(DETAIL_AT.x, y), row[1]])
			y += LINE_STEP
	out.append([_hint, Enamel.fit(_hint, HINT, TITLE_ROOM), TITLE_AT + Vector2(4.0, 44.0), _comes_tones.tones[4]])
	out.append([_comes_text, Enamel.fit(_comes_text, 34, 400.0), COMES_AT + Vector2(-160.0, 194.0), _comes_tones.tones[4]])
	return out


## Nome e posto del riquadro k: [testo, grandezza, dove comincia, colore].
func labels(k: int) -> Array[Array]:
	var rect: Rect2 = rect_of(k, true)
	var one: Entry = _all[k]
	var is_lit: bool = k == _cursor
	var room: float = rect.size.x - 44.0
	var white: Color = Enamel.CONFIG.paper
	return [[one.name, Enamel.fit(one.name, NAME if is_lit else 44, room), Vector2(rect.position.x + 20.0, rect.end.y - 52.0), white if is_lit else Color(0.82, 0.8, 0.86)],
			[one.place, Enamel.fit(one.place, 32 if is_lit else SMALL, room), Vector2(rect.position.x + 22.0, rect.end.y - 16.0), one.tones.tones[4] if is_lit else ChoiceSlab.DIM]]


# --- Disegno -----------------------------------------------------------------------------------

func _paint() -> void:
	# Entra dall'alto; il nodo resta fermo, così i clic valgono subito.
	for part: Control in [_low, _faces, _high, _ink]:
		part.position.y = -720.0 * pow(1.0 - _enter, 3.0)
	_carve()
	_faces.queue_redraw()
	_ink.queue_redraw()


func _shape(k: int, by: float = 0.0) -> PackedVector2Array:
	var rect: Rect2 = rect_of(k).grow(by)
	var tilt: float = 12.0 if k % 2 == 0 else -9.0
	return PackedVector2Array([rect.position + Vector2(LEAN * 0.5, tilt), Vector2(rect.end.x + LEAN * 0.3, rect.position.y - tilt), Vector2(rect.end.x - LEAN * 0.4, rect.end.y + tilt * 0.6), Vector2(rect.position.x - LEAN * 0.2, rect.end.y - tilt * 0.6)])


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_low.begin()
	_high.begin()
	for k: int in _all.size():
		var is_lit: bool = k == _cursor
		var tones: EnamelTones = _all[k].tones if is_lit else Enamel.dimmed(_all[k].tones)
		var rect: Rect2 = rect_of(k)
		_low.flat(Enamel.shifted(_shape(k, 6.0), Vector2(8.0, 10.0)), colors.shadow)
		if is_lit:
			_low.rays(_shape(k, RIM), tones, rect.get_center(), 0.1, 300.0, RIM)
		else:
			_low.flat(_shape(k, 8.0), colors.ink)
			_low.rays(_shape(k), tones, rect.get_center(), 0.1, 300.0, 0.0)
		# La targa del nome: il fondo del riquadro, coi suoi stessi lati storti.
		var edge: PackedVector2Array = _shape(k, 1.0)
		var up: float = (118.0 if is_lit else 100.0) / rect.size.y
		_high.flat(PackedVector2Array([edge[3].lerp(edge[0], up), edge[2].lerp(edge[1], up), edge[2], edge[3]]), colors.ink)
		_high.gem(_key_at(k), 46.0 if is_lit else 34.0, colors.charge if is_lit else tones, 1.0, 7.0, true)
	var wide: float = maxf(Enamel.wide(_title, title_size()), Enamel.wide(_hint, Enamel.fit(_hint, HINT, TITLE_ROOM)))
	_high.flat(PackedVector2Array([Vector2(-20.0, -20.0), Vector2(wide + 160.0, -20.0), Vector2(wide + 118.0, 146.0), Vector2(-20.0, 162.0)]), colors.ink)
	EnamelLetters.carve_initial(_high, TITLE_AT, _title, title_size())
	var end: float = DETAIL_AT.y
	for row: Array in texts():
		if row[2].x == DETAIL_AT.x:
			end = maxf(end, row[2].y)
	_high.flat(PackedVector2Array([Vector2(-20.0, DETAIL_AT.y - 44.0), Vector2(DETAIL_ROOM + 110.0, DETAIL_AT.y - 54.0), Vector2(DETAIL_ROOM + 84.0, end + 24.0), Vector2(-20.0, end + 30.0)]), colors.ink)
	_low.rays(PackedVector2Array([COMES_AT + Vector2(-176.0, -46.0), COMES_AT + Vector2(60.0, -62.0), COMES_AT + Vector2(214.0, -40.0), COMES_AT + Vector2(196.0, 160.0), COMES_AT + Vector2(-160.0, 172.0)]), _comes_tones, COMES_AT + Vector2(20.0, 60.0), 0.1, 180.0, 9.0)
	_high.flat(PackedVector2Array([COMES_AT + Vector2(-182.0, 154.0), COMES_AT + Vector2(230.0, 144.0), COMES_AT + Vector2(216.0, 208.0), COMES_AT + Vector2(-172.0, 214.0)]), colors.ink)
	_low.commit()
	_high.commit()


func _key_at(k: int) -> Vector2:
	return rect_of(k).position + Vector2(34.0, 40.0)


func _draw_faces() -> void:
	for k: int in _all.size():
		var one: Entry = _all[k]
		if one.picture == null:
			continue
		var rect: Rect2 = rect_of(k)
		var room: Rect2 = Rect2(rect.position + Vector2(6.0, 40.0), rect.size - Vector2(12.0, 132.0))
		var used: Rect2 = ChoiceHero.used_of(one.picture)
		# Nei riquadri stretti il mostro riempie l'altezza e si vede in parte: meglio che piccolo.
		var zoom: float = maxf(minf(room.size.x / used.size.x, room.size.y / used.size.y), minf(room.size.y * 0.8 / used.size.y, room.size.x * 1.5 / used.size.x))
		var area: Vector2 = used.size * zoom
		Enamel.face(_faces, one.picture, used, Vector2(room.get_center().x, room.end.y - area.y * 0.5), area.x, _shape(k, -2.0), 0.0, Color.WHITE if k == _cursor else DARK)
	if _comes != null:
		var used: Rect2 = ChoiceHero.used_of(_comes)
		var zoom: float = minf(300.0 / used.size.x, 176.0 / used.size.y)
		Enamel.face(_faces, _comes, used, COMES_AT + Vector2(20.0, 160.0 - used.size.y * zoom * 0.5), used.size.x * zoom)


func _write() -> void:
	EnamelLetters.write_initial(_ink, TITLE_AT, _title, title_size())
	for k: int in _all.size():
		var is_lit: bool = k == _cursor
		var key: int = 62 if is_lit else 46
		Enamel.write(_ink, _key_at(k) + Vector2(-1.0, key * 0.32), _all[k].key, key, Enamel.CONFIG.dark_ink if is_lit else Enamel.CONFIG.paper, 0.5, 0.0, not is_lit)
		var by: Vector2 = Vector2(rect_of(k).position.x - rect_of(k, true).position.x, 0.0)
		for text: Array in labels(k):
			Enamel.write(_ink, text[2] + by, text[0], text[1], text[3])
	for text: Array in texts():
		Enamel.write(_ink, text[2], text[0], text[1], text[3])

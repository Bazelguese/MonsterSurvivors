class_name AllOutBadge
extends HudPiece
## L'All-Out, in basso a destra (smalto, passo S1): una lastra che si riempie di giallo con la sua scritta,
## scura sulla parte piena e bianca sul resto; piena, la cornice diventa d'oro, dietro compare la scheggia di
## carta e tutto batte, perché si veda con la coda dell'occhio. Dopo un All-Out dice quanto vale di più la
## prossima mossa. Con details (Tab) dice anche a quanto è la carica.

const INK: Shader = preload("res://shaders/enamel_ink.gdshader")
const TURN: float = -0.045
## Quanto dista dagli spigoli in basso a destra il suo angolo in alto a sinistra.
const FROM_CORNER: Vector2 = Vector2(496.0, 140.0)
const AREA: Vector2 = Vector2(520.0, 112.0)
const TALL: float = 96.0
const LEAN: float = 0.5
const FRAME: float = 16.5
const TITLE: String = "All-Out"
const TITLE_SIZE: int = 108
## Dove finisce la scritta, dal suo angolo.
const TITLE_END: Vector2 = Vector2(458.0, 90.0)
const NOTE_END: Vector2 = Vector2(458.0, -10.0)
const NOTE_SIZE: int = 44
const KEY_SIZE: int = 54
const KEY_RADIUS: float = 36.0
const BEAT: float = 0.03

var _charge: float = -1.0
var _most: float = 1.0
var _next: float = 1.0
var _details: bool = false
var _look: String = ""
var _sheet: EnamelSheet
var _shade: Control
var _title: Control
var _key: EnamelSheet
var _notes: Control


func _init() -> void:
	super()
	_sheet = _layer(EnamelSheet.new(), Callable())
	_shade = _layer(Control.new(), func() -> void: _draw_title(_shade, true))
	_title = _layer(Control.new(), func() -> void: _draw_title(_title, false))
	for paper: Control in [_shade, _title]:
		var coat: ShaderMaterial = ShaderMaterial.new()
		coat.shader = INK
		coat.set_shader_parameter(&"only_empty", paper == _shade)
		coat.set_shader_parameter(&"dark", Enamel.CONFIG.dark_ink)
		paper.material = coat
	_key = _layer(EnamelSheet.new(), Callable())
	_notes = _layer(Control.new(), _draw_notes)


func _layer(paper: Control, painter: Callable) -> Control:
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if painter.is_valid():
		paper.draw.connect(painter)
	add_child(paper)
	return paper


## charge < 0: nella scena non c'è l'All-Out.
func set_charge(charge: float, maximum: float, next: float) -> void:
	_charge = charge
	_most = maxf(maximum, 0.001)
	_next = next


## Tab tenuto premuto: anche il numero della carica.
func set_details(shown_now: bool) -> void:
	_details = shown_now


func is_ready() -> bool:
	return _charge >= _most


## Quello che si legge sopra la lastra: quanto vale di più la prossima mossa dopo l'All-Out, o, con Tab,
## la carica.
func said() -> String:
	if _next > 1.0:
		return "prossima mossa x%d" % int(_next)
	return "%d/%d" % [int(_charge), int(_most)] if _details else ""


func share() -> float:
	return clampf(_charge / _most, 0.0, 1.0)


func frame() -> Rect2:
	return Rect2(_at() + Vector2(-52.0, -64.0), size - _at() + Vector2(52.0, 64.0)) if _charge >= 0.0 else Rect2()


func _at() -> Vector2:
	return size - FROM_CORNER


func _process(_delta: float) -> void:
	visible = _charge >= 0.0
	if not is_visible_in_tree():
		return
	# Piena batte: cresce appena attorno al suo tasto.
	pivot_offset = _at()
	scale = Vector2.ONE * (1.0 + BEAT * pow(maxf(sin(Time.get_ticks_msec() * 0.006), 0.0), 3.0) if is_ready() else 1.0)
	var look: String = "%d %d %s %s" % [int(share() * AREA.x / Enamel.CONFIG.grid), int(is_ready()), said(), size]
	if look != _look:
		_look = look
		_carve()


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _at()
	var full: bool = is_ready()
	var plate_shape: PackedVector2Array = _placed([Vector2.ZERO, Vector2(AREA.x, 0.0), AREA, Vector2(-24.0, AREA.y)])
	var part: float = EnamelSheet.FULL if full else share()
	_sheet.begin()
	if full:
		_sheet.flat(_placed([Vector2(-34, -20), Vector2(90, -46), Vector2(130, -20), Vector2(AREA.x, -30), Vector2(AREA.x, 160), Vector2(-66, 152)]), colors.paper)
	else:
		_sheet.flat(_placed([Vector2(-26, -12), Vector2(AREA.x, -18), Vector2(AREA.x, 150), Vector2(-52, 142)]), colors.ink)
	_sheet.plate(plate_shape, colors.charge, FRAME, plate_shape[0], plate_shape[1], TALL, part, 0.0, colors.gold if full else colors.iron)
	_sheet.commit()
	_key.begin()
	_key.gem(at + Vector2(2.0, 2.0), KEY_RADIUS, colors.life, 1.0, 7.0, true)
	_key.commit()
	# Il confine della scritta è lo stesso, obliquo, della parte piena.
	var slope: Vector2 = (Vector2(AREA.x * part, 0.0) + Vector2(LEAN * TALL * 0.5, 0.0)).rotated(TURN)
	var across: Vector2 = Vector2(1.0, LEAN).normalized().rotated(TURN)
	for paper: Control in [_shade, _title]:
		(paper.material as ShaderMaterial).set_shader_parameter(&"edge", at + slope)
		(paper.material as ShaderMaterial).set_shader_parameter(&"across", across)
		paper.queue_redraw()
	_notes.queue_redraw()


func _placed(points: PackedVector2Array) -> PackedVector2Array:
	return Enamel.turned(Enamel.shifted(points, _at()), _at(), TURN)


func _draw_title(paper: Control, is_shadow: bool) -> void:
	var spot: Vector2 = _at() + TITLE_END.rotated(TURN)
	var drop: float = TITLE_SIZE * 0.06
	if is_shadow:
		Enamel.write(paper, spot + Vector2(drop, drop), TITLE, TITLE_SIZE, Enamel.CONFIG.shadow, 1.0, TURN, false)
	else:
		Enamel.write(paper, spot, TITLE, TITLE_SIZE, Enamel.CONFIG.paper, 1.0, TURN, false)


func _draw_notes() -> void:
	Enamel.write(_notes, _at() + Vector2(1.0, 21.0), "Q", KEY_SIZE, Enamel.CONFIG.paper, 0.5)
	Enamel.write(_notes, _at() + NOTE_END.rotated(TURN), said(), NOTE_SIZE, Enamel.CONFIG.bright, 1.0, TURN)

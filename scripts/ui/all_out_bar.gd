class_name AllOutBar
extends HudPiece
## L'All-Out, una barra gialla sotto il Focus del domatore (Davide, 2026-12-28: "come barra gialla sotto il
## focus"). Mentre si carica è un filo; pronto si ingrossa, batte, una luce lo percorre e accanto compaiono il
## suo tasto e il nome (intanto HudStrip carica di luce i musi). Dopo un All-Out dice quanto vale di più la
## prossima mossa; con Tab, a quanto è. Nel Focus non si vede: lì Q sceglie una mossa.

const TURN: float = TamerMedal.TURN
const AT: Vector2 = Vector2(140.0, 117.0)
const AREA: Vector2 = Vector2(225.0, 13.0)
## Di quanto si ingrossa quando è pronto, e il bordo di luce che batte.
const READY_MORE: float = 5.0
const RIM: float = 7.0
const RIM_BEAT: float = 3.0
const BEATS: float = 1.6
const GEM_AT: Vector2 = Vector2(398.0, 124.0)
const GEM: float = 20.0
const SETTING: float = 5.0
const KEY_SIZE: int = 32
const TITLE: String = "All-Out"
const TITLE_AT: Vector2 = Vector2(433.0, 136.0)
const TITLE_SIZE: int = 40
const NOTE_AT: Vector2 = Vector2(379.0, 134.0)
const NOTE_SIZE: int = 34
## La luce che percorre la barra: quanto è larga, quanto corre, e quanto aspetta prima di ripassare.
const SHINE: float = 27.0
const SHINE_SPEED: float = 330.0
const SHINE_REST: float = 120.0

var _charge: float = -1.0
var _most: float = 1.0
var _next: float = 1.0
var _swell: float = 0.0
var _shine: Control


func _init() -> void:
	super()
	_shine = Control.new()
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.draw.connect(_draw_shine)
	add_child(_shine)
	move_child(_shine, _ink.get_index())


## charge < 0: nella scena non c'è l'All-Out.
func set_charge(charge: float, maximum: float, next: float) -> void:
	_charge = charge
	_most = maxf(maximum, 0.001)
	_next = next


func is_ready() -> bool:
	return _charge >= _most


## Quello che si legge accanto: quanto vale di più la prossima mossa dopo l'All-Out, o, con Tab, la carica.
func said() -> String:
	if _next > 1.0:
		return "prossima mossa x%d" % int(_next)
	if details_held():
		return "%d/%d" % [int(_charge), int(_most)]
	return TITLE if is_ready() else ""


func share() -> float:
	return clampf(_charge / _most, 0.0, 1.0)


func frame() -> Rect2:
	if _charge < 0.0:
		return Rect2()
	var end: float = AT.x + AREA.x + 10.0
	if not said().is_empty():
		end = _words_at().x + Enamel.wide(said(), _words_size()) + 6.0
	return Rect2(AT.x - 12.0, AT.y - 16.0, end - AT.x + 12.0, AREA.y + 34.0)


func _has_key() -> bool:
	return is_ready() and _next <= 1.0


func _words_at() -> Vector2:
	return TITLE_AT if _has_key() else NOTE_AT


func _words_size() -> int:
	return TITLE_SIZE if said() == TITLE else NOTE_SIZE


func _process(delta: float) -> void:
	visible = _charge >= 0.0
	if not is_visible_in_tree():
		return
	_swell = move_toward(_swell, 1.0 if is_ready() else 0.0, delta / CONFIG.swell_seconds)
	if is_ready() or _shine.visible:
		_shine.visible = is_ready()
		_shine.queue_redraw()
	super(delta)


# Il battito, a due scatti: dentro e fuori.
func _beat() -> float:
	return 1.0 if is_ready() and fposmod(Time.get_ticks_msec() * 0.001 * BEATS, 1.0) < 0.35 else 0.0


func _signature() -> String:
	return "%d %.2f %d %s %s" % [int(share() * AREA.x / Enamel.CONFIG.grid), _swell, int(_beat()), said(), size]


func _bar_at() -> Vector2:
	return AT - Vector2(0.0, READY_MORE * 0.5 * _swell)


func _bar_area() -> Vector2:
	return AREA + Vector2(0.0, READY_MORE * _swell)


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var area: Vector2 = _bar_area()
	if is_ready():
		var rim: float = RIM + RIM_BEAT * _beat()
		_sheet.flat(Enamel.blade(_bar_at() - Vector2(rim, rim).rotated(TURN), area + Vector2.ONE * rim * 2.0, TURN, area.y * 0.5, -3.0), colors.bright)
	_sheet.thread(_bar_at(), area, colors.charge, share(), 0.0, TURN)
	if _has_key():
		_sheet.gem(GEM_AT, GEM, colors.life, 1.0, SETTING + 2.0 * _beat(), true, colors.gold)


func _write() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	if _has_key():
		Enamel.write(_ink, GEM_AT + Vector2(-1.0, KEY_SIZE * 0.32), "Q", KEY_SIZE, colors.paper, 0.5)
	Enamel.write(_ink, _words_at(), said(), _words_size(), colors.bright, 0.0, TURN)


# La luce che passa, tagliata sulla barra.
func _draw_shine() -> void:
	if not is_ready():
		return
	var area: Vector2 = _bar_area()
	var grid: float = Enamel.CONFIG.grid
	var x: float = snappedf(fposmod(Time.get_ticks_msec() * 0.001 * SHINE_SPEED, area.x + SHINE_REST) - SHINE, grid)
	var place: Transform2D = Transform2D(TURN, _bar_at())
	var band: PackedVector2Array = place * PackedVector2Array([Vector2(x + 9.0, 0.0), Vector2(x + 9.0 + SHINE, 0.0), Vector2(x + SHINE, area.y), Vector2(x, area.y)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(band, Enamel.blade(_bar_at(), area, TURN, area.y * 0.5)):
		_shine.draw_colored_polygon(part, Enamel.CONFIG.paper)

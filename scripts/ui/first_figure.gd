class_name FirstFigure
extends FirstPart
## Il mostro guardato, in mezzo al disegno delle sue dieci statistiche (le tre più alte in giallo), che passando
## da uno all'altro si deforma. Un clic su una statistica la cerca in tutti (FirstCabinet).

const CENTER: Vector2 = Vector2(1130.0, 372.0)
const REACH: float = 212.0
const TALL: float = 176.0
const FEET: float = 90.0
const HOP: float = 26.0
const HOP_SECONDS: float = 0.3
const BEST: int = 3
const HIDDEN: Color = Color(0.03, 0.02, 0.03)

var _since: float = INF
var _looked: int = -1
var _before: MonsterData
var _greeted: bool = false
var _body: TextureRect = TextureRect.new()


func _init() -> void:
	super()
	enters_from = Vector2(0.0, -800.0)
	_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_body.mouse_filter = MOUSE_FILTER_IGNORE
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_body)
	move_child(_body, _high.get_index())


func is_moving() -> bool:
	return _since < page.config.turn_seconds


func advance(delta: float) -> void:
	if state == null:
		return
	if _looked != state.looked:
		_before = state.monsters[_looked] if _looked >= 0 and not state.is_missing(_looked) else state.monster()
		_looked = state.looked
		_since = 0.0
		_greeted = false
	_since += delta
	_show_body(delta)


## La figura che si vede.
func body() -> TextureRect:
	return _body


func _show_body(delta: float) -> void:
	var feet: Vector2 = CENTER + Vector2(0.0, FEET - HOP * sin(PI * clampf(_since / HOP_SECONDS, 0.0, 1.0)))
	var is_missing: bool = state.is_missing(state.looked)
	_body.modulate = HIDDEN if is_missing else Color.WHITE
	var view: BonesView = page.shelf().show(_body, state.monster(), feet, TALL, delta if visible else 0.0)
	if view != null and not _greeted and not is_missing and _since >= page.config.greet_after:
		_greeted = true
		view.gesture("joy")


static func corner(k: int, count: int, reach: float) -> Vector2:
	return CENTER + Vector2.UP.rotated(TAU * k / count) * reach


static func _ring(reach: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in MonsterData.STAT_ORDER.size():
		points.append(corner(k, MonsterData.STAT_ORDER.size(), reach))
	return points


## Le statistiche più alte.
static func best_of(data: MonsterData) -> Array:
	var order: Array = Array(MonsterData.STAT_ORDER)
	order.sort_custom(func(a: int, b: int) -> bool: return data.values.value(a) > data.values.value(b))
	return order.slice(0, BEST)


func _carve() -> void:
	_low.flat(_ring(REACH * 1.06), BONE)
	_low.flat(_ring(REACH * 1.03), Enamel.CONFIG.ink)
	var tones: EnamelTones = tones_of(state.monster())
	if state.is_missing(state.looked):
		# Di chi non si ha si vede solo la sagoma, sul colore del suo elemento.
		_low.flat(_ring(REACH * 0.62), Enamel.dimmed(tones).tones[2])
		_mid_calls.clear()
		return
	var count: int = MonsterData.STAT_ORDER.size()
	var share: float = 1.0 - pow(1.0 - clampf(_since / page.config.turn_seconds, 0.0, 1.0), 3.0)
	var shape: PackedVector2Array = PackedVector2Array()
	for k: int in count:
		var stat: int = MonsterData.STAT_ORDER[k]
		var value: float = lerpf(_before.values.value(stat) if _before != null else 0.0, state.monster().values.value(stat), share)
		shape.append(corner(k, count, REACH * value / 100.0))
	_mid_calls.append(_draw_shape.bind(shape, tones))
	var best: Array = best_of(state.monster())
	# I puntini stanno col disegno, dietro al mostro (Davide, 2027-01-02).
	_mid_calls.append(func() -> void:
		for k: int in count:
			Enamel.pip(_mid, shape[k], 10.0 if best.has(MonsterData.STAT_ORDER[k]) else 6.0, tones))
	for k: int in count:
		_label(k, roundi(state.monster().values.value(MonsterData.STAT_ORDER[k])), best.has(MonsterData.STAT_ORDER[k]))


func _draw_shape(shape: PackedVector2Array, tones: EnamelTones) -> void:
	for share: float in [0.25, 0.5, 0.75]:
		var ring: PackedVector2Array = _ring(REACH * share)
		ring.append(ring[0])
		_mid.draw_polyline(ring, Color(FAINT, 0.5) if share == 0.5 else FAINT, 2.0)
	for point: Vector2 in _ring(REACH):
		_mid.draw_line(CENTER, point, Color(FAINT, 0.12), 2.0)
	for k: int in shape.size():
		_mid.draw_colored_polygon(PackedVector2Array([CENTER, shape[k], shape[(k + 1) % shape.size()]]), tones.tones[1])
	var edge: PackedVector2Array = shape.duplicate()
	edge.append(edge[0])
	_mid.draw_polyline(edge, tones.tones[2], 16.0)
	_mid.draw_polyline(edge, BONE, 5.0)


# Il cartellino di una statistica, fuori dal suo spigolo: in cima e in fondo su una riga, ai lati su due.
func _label(k: int, value: int, is_best: bool) -> void:
	var stat: int = MonsterData.STAT_ORDER[k]
	var way: Vector2 = Vector2.UP.rotated(TAU * k / MonsterData.STAT_ORDER.size())
	var is_sought: bool = state.heat == stat
	var words: String = MonsterData.STAT_SHORT[stat]
	var color: Color = _lit(GOLD if is_sought else BONE if is_best else DIM, &"stat", stat)
	var number: Color = GOLD if is_best or is_sought else BONE
	var box: Rect2
	if absf(way.x) < 0.1:
		var at: Vector2 = CENTER + way * (REACH + 30.0) + Vector2(0.0, -6.0 if way.y < 0.0 else 26.0)
		var wide: float = Enamel.wide(words, 28) + 10.0 + Enamel.wide(str(value), 28)
		box = Rect2(at.x - wide * 0.5 - 16.0, at.y - 30.0, wide + 32.0, 40.0)
		_low.flat(_tilted(box), Enamel.CONFIG.ink)
		_put(Vector2(at.x - wide * 0.5, at.y), words, 28, color)
		_put(Vector2(at.x + wide * 0.5, at.y), str(value), 28, number, 1.0)
	else:
		var at: Vector2 = CENTER + way * (REACH + (30.0 if absf(way.y) < 0.5 else 52.0)) + Vector2(0.0, 4.0 if absf(way.y) < 0.5 or way.y > 0.0 else -4.0)
		var side: float = 0.0 if way.x > 0.0 else 1.0
		var wide: float = maxf(Enamel.wide(words, 26), 50.0) + 28.0
		box = Rect2(at.x - 14.0 if side == 0.0 else at.x - wide + 14.0, at.y - 28.0, wide, 72.0)
		_low.flat(_tilted(box), Enamel.CONFIG.ink)
		_put(at, words, 26, color, side)
		_put(at + Vector2(0.0, 34.0), str(value), 38 if is_best else 32, number, side)
	_spot(box, &"stat", stat)


static func _tilted(box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([box.position + Vector2(6.0, 0.0), Vector2(box.end.x + 6.0, box.position.y), box.end - Vector2(4.0, 0.0), Vector2(box.position.x - 4.0, box.end.y)])

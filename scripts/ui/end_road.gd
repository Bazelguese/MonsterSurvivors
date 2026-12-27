class_name EndRoad
extends Control
## La strada fatta nella partita: un sentiero che va verso l'orizzonte, con le tappe al loro minuto. Si
## disegna una tappa dopo l'altra (shown va da 0 a 1); all'alba arriva fino al sole, di notte si perde nel
## buio, dove aspettano gli occhi. Le tappe a sinistra hanno la scritta a sinistra, le altre a destra.

const NIGHT_ROAD: Color = Color(0.125, 0.17, 0.19)
const DAY_ROAD: Color = Color(0.33, 0.245, 0.215)
const NIGHT_DOTS: Color = Color(0.5, 0.65, 0.66)
const DAY_DOTS: Color = Color(0.93, 0.76, 0.45)
## Quanto resta dei colori di pini e rami: abbastanza poco da farne una sagoma.
const NIGHT_PROP: Color = Color(0.05, 0.08, 0.1)
const DAY_PROP: Color = Color(0.62, 0.4, 0.95)
const EYE: Color = Color(1.0, 0.165, 0.12)
const PIECES: int = 26


## Una tappa sul foglio: il punto della strada, la figura e la scritta.
class Stop:
	var step: RunStory.Step
	var at: Vector2
	var zoom: float = 1.0
	var picture: Rect2
	var words: PackedStringArray = PackedStringArray()
	var size: int = 0
	## Dove sta la scritta tutta, e da che parte è allineata.
	var text: Rect2
	var on_left: bool = false


var config: EndScreenConfig
var _story: RunStory
var _stops: Array[Stop] = []
var _line: PackedVector2Array = PackedVector2Array()
var _rest: String = ""
var _time: float = 0.0
var _shown: float = 0.0


func tell(story: RunStory) -> void:
	_story = story
	_time = 0.0
	_shown = 0.0
	_stops.clear()
	var steps: Array[RunStory.Step] = story.shown(config.most_steps)
	var count: int = steps.size()
	var gap: float = 1.0 / maxi(count - 1, 1)
	if not _arrives():
		gap = minf(config.lost_reach / maxi(count - 1, 1), config.longest_step)
	for k: int in count:
		_stops.append(_stop(steps[k], k, k * gap, k == count - 1))
	_lay_line(gap * maxi(count - 1, 0))
	_rest = story.left_out(config.most_steps)
	queue_redraw()


## Tutto già disegnato, senza aspettare.
func finish() -> void:
	_shown = 1.0
	_time = maxf(_time, 60.0)
	queue_redraw()


func is_done() -> bool:
	return _shown >= 1.0


func move_on(delta: float) -> void:
	_time += delta
	_shown = minf(_shown + delta / maxf(config.step_seconds * maxi(_stops.size(), 1), 0.01), 1.0)
	queue_redraw()


## Per le prove.
func stops() -> Array[Stop]:
	return _stops


func rest_text() -> String:
	return _rest


func rest_box() -> Rect2:
	var font: Font = ElectricUi.small_font()
	return Rect2(config.rest_at - Vector2(0.0, config.rest_size), Vector2(ElectricUi.text_width(font, _rest, config.rest_size), config.rest_size * 1.3))


# Se la strada arriva in fondo: vinta, o persa davanti al boss.
func _arrives() -> bool:
	return _story.won or not _story.boss_name.is_empty()


# --- Dove sta ogni cosa ---------------------------------------------------------------------

func _y_at(deep: float) -> float:
	return config.far_y + (config.near_y - config.far_y) * pow(1.0 - clampf(deep, 0.0, 1.0), config.depth_power)


func _zoom_at(y: float) -> float:
	return lerpf(config.far_scale, 1.0, clampf((y - config.far_y) / (config.near_y - config.far_y), 0.0, 1.0))


func _stop(step: RunStory.Step, k: int, deep: float, is_last: bool) -> Stop:
	var stop: Stop = Stop.new()
	stop.step = step
	stop.on_left = k % 2 == 0
	var y: float = _y_at(deep)
	var x: float = config.left_x if stop.on_left else config.right_x
	x = lerpf(x, config.end_x, config.far_squeeze * deep)
	if is_last and _arrives():
		x = config.end_x
	stop.at = Vector2(x, y)
	stop.zoom = _zoom_at(y)
	stop.picture = _picture_box(stop)
	_write_beside(stop)
	return stop


func _picture_box(stop: Stop) -> Rect2:
	var step: RunStory.Step = stop.step
	if step.picture == null:
		var half: float = config.thing_tall * stop.zoom * 0.5
		return Rect2(stop.at - Vector2(half, half * 1.7), Vector2.ONE * half * 2.0)
	var own: Vector2 = step.picture.get_size()
	var tall: float = config.thing_tall if step.genre == RunStory.Genre.RELIC else config.creature_tall
	var scale_by: float = config.place_width / own.x if step.is_place else tall / own.y
	var box: Vector2 = own * scale_by * stop.zoom
	return Rect2(stop.at - box * step.foot, box)


# La scritta: il minuto, e sotto cosa è successo, su quante righe servono.
func _write_beside(stop: Stop) -> void:
	var font: Font = ElectricUi.small_font()
	stop.size = maxi(roundi(config.step_size * lerpf(0.72, 1.0, (stop.zoom - config.far_scale) / (1.0 - config.far_scale))), config.step_least)
	var edge: float = minf(stop.picture.position.x, stop.at.x - config.road_half) - config.text_gap if stop.on_left else maxf(stop.picture.end.x, stop.at.x + config.road_half) + config.text_gap
	var room: float = edge - config.texts_from if stop.on_left else config.texts_to - edge
	var wide: float = ElectricUi.text_width(font, RunStory.clock(stop.step.seconds), stop.size)
	for word: String in stop.step.text.split(" "):
		var longer: String = word if stop.words.is_empty() else "%s %s" % [stop.words[-1], word]
		if not stop.words.is_empty() and ElectricUi.text_width(font, longer, stop.size) <= room:
			stop.words[-1] = longer
		else:
			stop.words.append(word)
	for line: String in stop.words:
		wide = maxf(wide, ElectricUi.text_width(font, line, stop.size))
	var tall: float = stop.size * 1.12 * (stop.words.size() + 1)
	stop.text = Rect2(edge - wide if stop.on_left else edge, stop.at.y - tall * 0.62, wide, tall)


# La strada: dal bordo in basso, per tutte le tappe, e se è persa ancora un pezzo nel buio.
func _lay_line(deepest: float) -> void:
	_line.clear()
	if _stops.is_empty():
		return
	var knots: PackedVector2Array = PackedVector2Array([Vector2(config.end_x, 1120.0)])
	for stop: Stop in _stops:
		knots.append(stop.at)
	if not _arrives():
		var next: float = deepest + config.lost_tail
		var x: float = config.left_x if _stops.size() % 2 == 0 else config.right_x
		knots.append(Vector2(lerpf(lerpf(x, config.end_x, config.far_squeeze * next), _stops[-1].at.x, 0.35), _y_at(next)))
	for k: int in knots.size() - 1:
		var a: Vector2 = knots[k]
		var b: Vector2 = knots[k + 1]
		var bend: Vector2 = Vector2(0.0, (a.y - b.y) * 0.62)
		for n: int in PIECES:
			_line.append(a.bezier_interpolate(a - bend, b + bend, b, n / float(PIECES)))
	_line.append(knots[-1])


# --- Il disegno -----------------------------------------------------------------------------

func _draw() -> void:
	if _story == null:
		return
	_draw_props()
	if not _story.won:
		_draw_eyes()
	_draw_road()
	# Prima le lontane: quelle vicine ci stanno davanti.
	var reached: float = _reached()
	for k: int in range(_stops.size() - 1, -1, -1):
		var lit: float = clampf((reached - (k + 1) * PIECES) / (PIECES * config.pop_seconds / config.step_seconds), 0.0, 1.0)
		if lit > 0.0 or is_done():
			_draw_stop(_stops[k], 1.0 if is_done() else lit)
	if is_done() and not _rest.is_empty():
		_text(config.rest_at, _rest, config.rest_size, MenuPage.FAINT)


# Fin dove è disegnata la strada, in pezzetti.
func _reached() -> float:
	return _shown * (_line.size() - 1 + PIECES)


func _draw_props() -> void:
	var tone: Color = DAY_PROP if _story.won else NIGHT_PROP
	for k: int in config.prop_kinds.size():
		var picture: Texture2D = config.props[config.prop_kinds[k]]
		var place: Vector3 = config.prop_places[k]
		var box: Vector2 = picture.get_size() * place.z / picture.get_height()
		draw_texture_rect(picture, Rect2(Vector2(place.x - box.x * 0.5, place.y - box.y), box), false, tone)


# Gli occhi si aprono uno dopo l'altro, e ogni tanto battono le palpebre.
func _draw_eyes() -> void:
	for k: int in config.eyes.size():
		var eye: Vector3 = config.eyes[k]
		var open: float = clampf((_time - 0.5 - 0.22 * ((k * 5) % config.eyes.size())) / 0.25, 0.0, 1.0)
		if fposmod(_time + k * 1.7, 5.3) < 0.13:
			open = 0.0
		if open <= 0.0:
			continue
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = Vector2(eye.x + 8.5 * side * eye.z, eye.y)
			for ring: int in 3:
				_oval(at, Vector2(12.0 - 3.0 * ring, 9.0 - 2.0 * ring) * eye.z, Color(EYE, 0.09 * open))
			_oval(at, Vector2(5.0, 3.2 * open) * eye.z, EYE)


func _oval(at: Vector2, half: Vector2, color: Color) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for n: int in 14:
		line.append(at + Vector2.from_angle(TAU * n / 14.0) * half)
	draw_colored_polygon(line, color)


func _draw_road() -> void:
	var last: float = minf(_reached(), _line.size() - 1)
	var road: Color = DAY_ROAD if _story.won else NIGHT_ROAD
	var dots: Color = DAY_DOTS if _story.won else NIGHT_DOTS
	var over: PackedVector2Array = PackedVector2Array()
	var under: PackedVector2Array = PackedVector2Array()
	for n: int in floori(last) + 1:
		var way: Vector2 = (_line[mini(n + 1, _line.size() - 1)] - _line[maxi(n - 1, 0)]).normalized()
		# Di traverso è più stretta: il terreno è steso.
		var side: Vector2 = way.orthogonal() * Vector2(1.0, 0.62) * config.road_half * _zoom_at(_line[n].y)
		over.append(_line[n] + side)
		under.append(_line[n] - side)
	for n: int in over.size() - 1:
		var near: Color = Color(road, _fade(n))
		var far: Color = Color(road, _fade(n + 1))
		draw_primitive(PackedVector2Array([over[n], over[n + 1], under[n + 1], under[n]]), PackedColorArray([near, far, far, near]), PackedVector2Array())
	var left: float = 0.0
	for n: int in over.size() - 1:
		var zoom: float = _zoom_at(_line[n].y)
		var long: float = _line[n].distance_to(_line[n + 1])
		while left < long:
			var from: Vector2 = _line[n].move_toward(_line[n + 1], left)
			var way: Vector2 = (_line[n + 1] - _line[n]).normalized()
			draw_line(from - way * 4.0 * zoom, from + way * 4.0 * zoom, Color(dots, 0.9 * _fade(n)), 5.0 * zoom, true)
			left += 21.0 * zoom
		left -= long


# Persa: dopo l'ultima tappa la strada si perde nel buio.
func _fade(n: int) -> float:
	if _arrives():
		return 1.0
	return clampf((_line.size() - 1 - n) / float(PIECES), 0.0, 1.0)


func _draw_stop(stop: Stop, lit: float) -> void:
	var grown: float = 0.6 + 0.4 * (1.0 - pow(1.0 - lit, 3.0))
	var box: Rect2 = Rect2(stop.at + (stop.picture.position - stop.at) * grown, stop.picture.size * grown)
	var tone: Color = Color(1.0, 1.0, 1.0, lit)
	if not _story.won:
		tone = Color(0.8, 0.86, 0.92, lit)
	if not stop.step.is_place:
		_oval(stop.at, Vector2(box.size.x * 0.4, box.size.x * 0.13), Color(0.0, 0.0, 0.0, 0.45 * lit))
	if stop.step.event != null:
		stop.step.event.draw_symbol(self, box.get_center(), box.size.x, lit)
	elif stop.step.picture != null:
		draw_texture_rect(stop.step.picture, box, false, tone)
	var y: float = stop.text.position.y + stop.size
	var font: Font = ElectricUi.small_font()
	var lines: PackedStringArray = PackedStringArray([RunStory.clock(stop.step.seconds)]) + stop.words
	for k: int in lines.size():
		var x: float = stop.text.end.x - ElectricUi.text_width(font, lines[k], stop.size) if stop.on_left else stop.text.position.x
		_text(Vector2(x, y), lines[k], stop.size, Color(MenuPage.OCHRE.lightened(0.18) if k == 0 else MenuPage.BONE, lit))
		y += stop.size * 1.12


func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	var font: Font = ElectricUi.small_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.85 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)

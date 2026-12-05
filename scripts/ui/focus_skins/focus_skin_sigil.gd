extends FocusSkin
## Direzione "Sigillo" (secondo giro, 2026-12-05). Nero, bianco osso e un rosso
## solo; cerchi magici animati; scritte larghe e pulite. Un oggetto solo che si
## trasforma: il sigillo si disegna a terra sotto il mostro; dal suo bordo
## partono i raggi che diventano le righe del menu; scelta la tecnica, il
## sigillo si stacca e vola dove si mira, diventando l'area; confermata, l'area
## si chiude in un glifo che vola nel sigillo della sequenza e lo accende;
## chiuso il Focus, il sigillo della sequenza si ingrandisce e i suoi vertici
## si aprono nei cerchi della presentazione; nella raffica ogni carica ridisegna
## il sigillo sotto chi lancia.

const TITLE_FONT: String = "res://art/fonts/michroma/Michroma-Regular.ttf"
const BODY_FONT: String = "res://art/fonts/rajdhani/Rajdhani-Bold.ttf"
const LIGHT_FONT: String = "res://art/fonts/rajdhani/Rajdhani-SemiBold.ttf"

const BONE: Color = Color(0.93, 0.91, 0.86)
const VOID: Color = Color(0.035, 0.035, 0.045)
const RED: Color = Color(0.86, 0.08, 0.11)

## Raggio del sigillo a terra (unità), larghezza e altezza delle righe.
const SEAL: float = 1.5
const BAR_WIDTH: float = 430.0
const ROW: float = 60.0
const RING_TEXT: String = "TEMPVS · SISTITVR · "

var _open: float = 0.0
var _menu: float = 0.0
var _aim: float = 0.0
var _cursor: float = 0.0
var _seal_world: Vector2 = Vector2.ZERO
var _area_world: Vector2 = Vector2.ZERO
var _area_radius: float = SEAL
var _last_area_screen: Vector2 = Vector2.ZERO
var _current: int = -1
var _state: String = "idle"
var _queue_count: int = 0
# Glifi in volo verso la sequenza: da dove, a quale vertice, età.
var _flyers: Array[Dictionary] = []
# Da quanto si è acceso ogni vertice (per il lampo del timbro).
var _stamps: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0, -1.0])
var _shot: int = -1
var _shot_age: float = 0.0
var _strike_age: float = -1.0
var _was_strike: bool = false


func advance(delta: float) -> void:
	var state: String = data.state
	var focus_like: bool = state == "menu" or state == "aim"
	_open = approach(_open, 1.0 if focus_like or state == "present" else 0.0, 7.0, delta)
	if focus_like:
		_seal_world = approach_v(_seal_world, data.subject_world, 9.0, delta) if _state in ["menu", "aim"] else data.subject_world
	# Cambio di mostro: le righe si ritirano nel sigillo e ripartono.
	if data.current != _current:
		_current = data.current
		_menu = 0.0
	_menu = approach(_menu, 1.0 if state == "menu" else 0.0, 6.5 if state == "menu" else 14.0, delta)
	_cursor = approach(_cursor, float(data.cursor), 16.0, delta)
	if state == "aim":
		if _state != "aim":
			_area_world = _seal_world
			_area_radius = SEAL
		var aim: Dictionary = data.aim
		_area_world = approach_v(_area_world, aim.a, 10.0, delta)
		_area_radius = approach(_area_radius, maxf(aim.radius, 1.0), 8.0, delta)
		_last_area_screen = _screen(_area_world)
	_aim = approach(_aim, 1.0 if state == "aim" else 0.0, 9.0, delta)
	# Una tecnica in più nella coda: il glifo vola dal punto mirato al suo vertice.
	var queued: int = (data.get("queue", []) as Array).size()
	if queued > _queue_count and focus_like:
		_flyers.append({"from": _last_area_screen if _last_area_screen != Vector2.ZERO else _screen(_seal_world), "vertex": queued - 1, "age": 0.0})
	_queue_count = queued
	var k: int = 0
	while k < _flyers.size():
		_flyers[k].age += delta
		if _flyers[k].age >= 0.5:
			_stamps[_flyers[k].vertex] = 0.0
			_flyers.remove_at(k)
		else:
			k += 1
	for v: int in _stamps.size():
		if _stamps[v] >= 0.0:
			_stamps[v] += delta
	if state == "idle":
		_stamps.fill(-1.0)
	# La raffica: ogni colpo ha la sua carica e il suo colpo.
	if state == "burst" and data.has("burst"):
		var burst: Dictionary = data.burst
		if burst.shot != _shot:
			_shot = burst.shot
			_shot_age = 0.0
			_strike_age = -1.0
		_shot_age += delta
		if burst.strike and not _was_strike:
			_strike_age = 0.0
		_was_strike = burst.strike
		if _strike_age >= 0.0:
			_strike_age += delta
	else:
		_shot = -1
		_was_strike = false
	_state = state


func draw_skin() -> void:
	var view: Vector2 = size
	var state: String = data.state
	var camera: Camera3D = _camera()
	if camera == null:
		return
	if _open > 0.01 or state == "burst":
		_bands(view, maxf(_open, 0.6 if state == "burst" else 0.0))
	if state != "present" and _open > 0.01:
		var reach: float = ease_out(_open)
		_seal(camera, _seal_world, SEAL, reach, _clock * 0.35, 1.0 - _aim * 0.5, true)
		if _menu > 0.01:
			_draw_menu(camera, view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_draw_sequence(view, _open)
		_draw_focus(view, _open)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(camera, view)


# --- Il sigillo -------------------------------------------------------------------

# Il sigillo a terra: tre anelli che si disegnano (progress), tacche e glifi che
# girano, un esagramma, la scritta che corre attorno.
func _seal(camera: Camera3D, at: Vector2, radius: float, progress: float, spin: float, alpha: float, words: bool) -> void:
	if progress <= 0.01:
		return
	var rings: Array = [[1.0, BONE, 2.5], [0.86, RED, 3.5], [0.55, BONE, 1.5]]
	for k: int in rings.size():
		var ring: Array = rings[k]
		var points: PackedVector2Array = _ground_arc(camera, at, radius * ring[0], spin * (1.0 if k % 2 == 0 else -1.3), progress)
		if points.size() > 1:
			draw_polyline(points, Color(ring[1], alpha * 0.95), ring[2], true)
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 72)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius * 0.9, 72)
	var ticks: int = int(72 * progress)
	for k: int in ticks:
		var i: int = int(fposmod(k + spin * 12.0, 72.0))
		draw_line(outer[i], inner[i], Color(BONE, alpha * (0.9 if k % 6 == 0 else 0.45)), 1.5, true)
	# Esagramma: due triangoli che girano piano in versi opposti.
	if progress > 0.4:
		var tri_alpha: float = alpha * part(progress, 0.4, 0.4)
		for tri: int in 2:
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in 4:
				var angle: float = -PI * 0.5 + TAU * k / 3.0 + tri * PI + spin * (0.5 if tri == 0 else -0.5)
				points.append(_screen(at + Vector2(cos(angle), sin(angle)) * radius * 0.84))
			draw_polyline(points, Color(BONE, tri_alpha * 0.8), 1.5, true)
	# Glifi lungo l'anello di mezzo.
	var glyphs: int = int(10 * progress)
	for k: int in glyphs:
		var angle: float = TAU * k / 10.0 - spin
		var p: Vector2 = _screen(at + Vector2(cos(angle), sin(angle)) * radius * 0.7)
		SkinDraw.glyph(self, p, 11.0, Color(BONE, alpha * 0.9), k * 1.37 + 3.0, 1.5)
	if words:
		_ring_text(camera, at, radius * 1.14, spin * 0.6, Color(BONE, alpha * 0.75 * part(progress, 0.5, 0.5)))


# I punti di un arco del cerchio a terra, da start lungo una quota del giro.
func _ground_arc(camera: Camera3D, at: Vector2, radius: float, start: float, share: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(int(96 * share), 2)
	for k: int in steps + 1:
		var angle: float = start + TAU * share * k / steps
		points.append(camera.unproject_position(Vector3(at.x + cos(angle) * radius, 0.02, at.y + sin(angle) * radius)))
	return points


# La scritta che corre attorno al sigillo, lettera per lettera, girata lungo il bordo.
func _ring_text(camera: Camera3D, at: Vector2, radius: float, start: float, color: Color) -> void:
	if color.a <= 0.01:
		return
	var f: Font = SkinDraw.font(LIGHT_FONT)
	var font_size: int = 17
	var outline: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 96)
	var perimeter: float = 0.0
	for k: int in outline.size() - 1:
		perimeter += outline[k].distance_to(outline[k + 1])
	var text: String = ""
	var width: float = 0.0
	while width < perimeter - 40.0:
		text += RING_TEXT
		width = SkinDraw.text_width(f, text, font_size, 6.0)
	var angle: float = start
	for k: int in text.length():
		var letter: String = text[k]
		var advance_px: float = f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 6.0
		var p: Vector2 = _screen(at + Vector2(cos(angle), sin(angle)) * radius)
		var q: Vector2 = _screen(at + Vector2(cos(angle + 0.02), sin(angle + 0.02)) * radius)
		draw_set_transform(p, (q - p).angle(), Vector2.ONE)
		draw_string(f, Vector2(0.0, 6.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		angle += TAU * advance_px / maxf(perimeter, 1.0)
		if angle > start + TAU - 0.05:
			break
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Il menu: raggi che escono dal bordo del sigillo e diventano righe ----------------

func _draw_menu(camera: Camera3D, view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, _seal_world, SEAL * 1.14, 72)
	var anchor: Vector2 = outer[0]
	for p: Vector2 in outer:
		if p.x > anchor.x:
			anchor = p
	var x0: float = clampf(anchor.x + 150.0, 0.0, view.x - BAR_WIDTH - 60.0)
	var top: float = clampf(anchor.y - rows.size() * ROW * 0.5 - 10.0, 230.0, view.y - 380.0)
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(LIGHT_FONT)
	var title: Font = SkinDraw.font(TITLE_FONT)
	var grow: float = _menu
	# Il nome del mostro si scrive lettera per lettera, sopra le righe.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	var shown: String = name_text.substr(0, int(ceil(name_text.length() * part(grow, 0.0, 0.6))))
	SkinDraw.text(self, title, Vector2(x0, top - 54.0), shown, 30, BONE, 14.0)
	var tag: String = (current.get("element", "") as String).to_upper()
	var tag_w: float = SkinDraw.text_width(body, tag, 18, 4.0) + 18.0
	var tag_in: float = ease_out(part(grow, 0.3, 0.4))
	draw_rect(Rect2(Vector2(x0, top - 40.0), Vector2(tag_w * tag_in, 24.0)), RED)
	if tag_in > 0.9:
		SkinDraw.text(self, body, Vector2(x0 + 9.0, top - 22.0), tag, 18, BONE, 4.0)
	# I tre mostri come piccoli sigilli, accanto al nome.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = Vector2(x0 + BAR_WIDTH - (monsters.size() - 1 - m) * 46.0, top - 62.0)
		var open: bool = m == data.current
		var hex_in: float = ease_out(part(grow, 0.1 + m * 0.08, 0.3))
		_hexagon(c, (17.0 if open else 13.0) * hex_in, BONE if open else Color(BONE, 0.4), RED if open else VOID)
		SkinDraw.text(self, light, c + Vector2(0.0, 6.0), str(m + 1), 16, VOID if open else Color(BONE, 0.7), 0.0, 0.5)
		for q: int in int(monsters[m].queued):
			draw_rect(Rect2(c + Vector2(-8.0 + q * 9.0, 20.0), Vector2(6.0, 4.0)), RED)
	# I raggi e le righe.
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var y: float = top + k * ROW + ROW * 0.5
		var spoke: float = ease_out(part(grow * 1.6, k * 0.16, 0.45))
		var bar: float = ease_out(part(grow * 1.6, 0.3 + k * 0.16, 0.5))
		var selected: bool = k == data.cursor
		var elbow: Vector2 = Vector2(anchor.x + 60.0, y)
		var end: Vector2 = Vector2(x0 - 14.0, y)
		var path: PackedVector2Array = PackedVector2Array([anchor, elbow, end])
		_partial_path(path, spoke, Color(RED if selected else BONE, 0.85 if selected else 0.4), 2.5 if selected else 1.5)
		if bar <= 0.01:
			continue
		var rect: Rect2 = Rect2(Vector2(x0, y - (ROW - 14.0) * 0.5), Vector2(BAR_WIDTH * bar, ROW - 14.0))
		var cut: float = 12.0
		var shape: PackedVector2Array = PackedVector2Array([rect.position + Vector2(cut, 0.0), Vector2(rect.end.x, rect.position.y),
				Vector2(rect.end.x - cut, rect.end.y), Vector2(rect.position.x, rect.end.y)])
		draw_colored_polygon(shape, BONE if selected else Color(VOID, 0.92))
		var edge: PackedVector2Array = shape.duplicate()
		edge.append(shape[0])
		draw_polyline(edge, Color(BONE, 0.55), 1.0, true)
		if bar < 0.95:
			continue
		var ink: Color = VOID if selected else (BONE if row.available else Color(BONE, 0.35))
		var key_box: Rect2 = Rect2(rect.position + Vector2(cut + 6.0, 8.0), Vector2(28.0, rect.size.y - 16.0))
		draw_rect(key_box, RED if row.available else Color(RED, 0.35))
		SkinDraw.text(self, body, key_box.position + Vector2(14.0, 21.0), row.key, 20, BONE, 0.0, 0.5)
		draw_rect(Rect2(rect.position + Vector2(cut + 44.0, rect.size.y * 0.5 - 3.0), Vector2(6.0, 6.0)), Color(row.color, 0.95 if row.available else 0.35))
		var label: String = (row.name as String).to_upper()
		SkinDraw.text(self, body, rect.position + Vector2(cut + 60.0, rect.size.y * 0.5 + 9.0), label, SkinDraw.fit(body, label, 26, rect.size.x - 200.0, 3.0), ink, 3.0)
		var status: String = "IN CODA" if row.queued else (row.status as String).to_upper()
		SkinDraw.text(self, light, Vector2(rect.end.x - cut - 8.0, rect.position.y + rect.size.y * 0.5 + 7.0), status, 18, RED if row.queued else ink, 2.0, 1.0)
	# Il rombo rosso che scivola sulla riga scelta.
	if rows.size() > 0:
		var cy: float = top + _cursor * ROW + ROW * 0.5
		var tip: Vector2 = Vector2(x0 - 30.0, cy)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -9), tip + Vector2(9, 0), tip + Vector2(0, 9), tip + Vector2(-9, 0)]), Color(RED, grow))
	# Sotto, la tecnica evidenziata.
	if data.cursor < rows.size():
		var chosen: Dictionary = rows[data.cursor]
		var info_top: float = top + rows.size() * ROW + 16.0
		var line_in: float = ease_out(part(grow, 0.6, 0.4))
		draw_line(Vector2(x0, info_top), Vector2(x0 + BAR_WIDTH * line_in, info_top), Color(BONE, 0.4), 1.0)
		if line_in > 0.9:
			SkinDraw.text(self, light, Vector2(x0, info_top + 28.0), "%s  ·  COSTO %d" % [(chosen.element as String).to_upper(), int(chosen.cost)], 20, RED.lightened(0.35), 5.0)
			SkinDraw.text(self, light, Vector2(x0, info_top + 54.0), chosen.info, SkinDraw.fit(light, chosen.info, 20, BAR_WIDTH + 40.0, 0.0, 13), Color(BONE, 0.75))


# Una spezzata disegnata fino a una quota della sua lunghezza.
func _partial_path(path: PackedVector2Array, share: float, color: Color, width: float) -> void:
	if share <= 0.0:
		return
	var total: float = 0.0
	for k: int in path.size() - 1:
		total += path[k].distance_to(path[k + 1])
	var left: float = total * share
	var drawn: PackedVector2Array = PackedVector2Array([path[0]])
	for k: int in path.size() - 1:
		var length: float = path[k].distance_to(path[k + 1])
		if left >= length:
			drawn.append(path[k + 1])
			left -= length
		else:
			drawn.append(path[k].lerp(path[k + 1], left / maxf(length, 0.001)))
			break
	if drawn.size() > 1:
		draw_polyline(drawn, color, width, true)


func _hexagon(center: Vector2, radius: float, edge: Color, fill: Color) -> void:
	if radius < 1.0:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 6:
		points.append(center + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * radius)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, edge, 2.0, true)


# --- La mira: il sigillo vola sul punto mirato e diventa l'area ---------------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var a: float = _aim
	# La gittata: puntini attorno a chi lancia.
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 120)
	for k: int in range(0, int(reach.size() * a), 3):
		draw_circle(reach[k], 2.0, Color(BONE, 0.55))
	# Il filo rosso dal mostro all'area.
	var start: Vector2 = _screen(aim.from)
	var target: Vector2 = _screen(_area_world)
	_partial_path(PackedVector2Array([start, target]), a, Color(RED, 0.9), 3.0)
	# L'area: il sigillo in volo, che si allarga.
	var radius: float = _area_radius
	var fill: PackedVector2Array = SkinDraw.ground_circle(camera, _area_world, radius * 0.86, 64)
	draw_colored_polygon(fill, Color(RED, 0.14 * a))
	_seal(camera, _area_world, radius, a, -_clock * 0.9, a, false)
	# La scheda: nasce dalla linea e si apre di lato.
	var open: float = ease_out(part(a, 0.3, 0.7))
	var plate: Rect2 = Rect2(target + Vector2(130.0, -230.0), Vector2(500.0 * open, 150.0))
	plate.position.x = minf(plate.position.x, view.x - 540.0)
	plate.position.y = maxf(plate.position.y, 110.0)
	draw_line(target, Vector2(plate.position.x, plate.end.y), Color(BONE, 0.6 * a), 1.5, true)
	if plate.size.x > 8.0:
		draw_rect(plate, Color(VOID, 0.94))
		draw_rect(plate, Color(BONE, 0.9), false, 1.5)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 6.0)), RED)
	if open > 0.95:
		var title: Font = SkinDraw.font(TITLE_FONT)
		var light: Font = SkinDraw.font(LIGHT_FONT)
		var label: String = (aim.technique as String).to_upper()
		SkinDraw.text(self, title, plate.position + Vector2(22.0, 52.0), label, SkinDraw.fit(title, label, 26, plate.size.x - 44.0, 8.0), BONE, 8.0)
		SkinDraw.text(self, light, plate.position + Vector2(22.0, 88.0), aim.info, SkinDraw.fit(light, aim.info, 20, plate.size.x - 44.0, 0.0, 13), Color(BONE, 0.8))
		SkinDraw.text(self, light, plate.position + Vector2(22.0, 128.0), "%s  ·  COSTO %d  ·  CLIC: SIGILLA" % [(aim.element as String).to_upper(), int(aim.cost)], 19, RED.lightened(0.35), 4.0)


# --- La sequenza: un sigillo triangolare in basso a destra --------------------------

func _sequence_layout(view: Vector2) -> Dictionary:
	return {"center": Vector2(view.x - 230.0, view.y - 230.0), "radius": 74.0}


func _draw_sequence(view: Vector2, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var layout: Dictionary = _sequence_layout(view)
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	_sequence_sigil(layout.center, layout.radius, queue, places, alpha, 1.0)
	# I glifi in volo, con la scia.
	for flyer: Dictionary in _flyers:
		var t: float = ease_in_out(flyer.age / 0.5)
		var to: Vector2 = _vertex(layout.center, layout.radius, flyer.vertex, places)
		var from: Vector2 = flyer.from
		var bend: Vector2 = (from + to) * 0.5 + Vector2(0.0, -180.0)
		var at: Vector2 = from.lerp(bend, t).lerp(bend.lerp(to, t), t)
		var back: Vector2 = from.lerp(bend, maxf(t - 0.15, 0.0)).lerp(bend.lerp(to, maxf(t - 0.15, 0.0)), maxf(t - 0.15, 0.0))
		draw_line(back, at, Color(RED, 0.8), 4.0, true)
		draw_circle(at, 16.0, VOID)
		draw_arc(at, 16.0, 0.0, TAU, 24, RED, 2.5, true)
		SkinDraw.glyph(self, at, 14.0, BONE, flyer.vertex * 4.1 + 2.0, 2.0)
	# L'elenco della sequenza, a sinistra del sigillo.
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(LIGHT_FONT)
	for k: int in places:
		var y: float = layout.center.y - 50.0 + k * 38.0
		var x: float = layout.center.x - layout.radius - 330.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			SkinDraw.text(self, body, Vector2(x, y), "0%d  %s" % [k + 1, (entry.technique as String).to_upper()], 22, Color(BONE, alpha), 2.0)
			SkinDraw.text(self, light, Vector2(x + 230.0, y), "%s · %d" % [(entry.name as String).to_upper(), int(entry.cost)], 16, Color(RED.lightened(0.35), alpha), 2.0)
		else:
			SkinDraw.text(self, light, Vector2(x, y), "0%d  — —" % (k + 1), 20, Color(BONE, 0.3 * alpha), 2.0)


func _vertex(center: Vector2, radius: float, k: int, places: int) -> Vector2:
	return center + Vector2.from_angle(-PI * 0.5 + TAU * k / maxi(places, 1)) * radius


# Il sigillo della sequenza: un vertice per posto, acceso quando c'è una tecnica;
# i lati fra due vertici accesi diventano rossi; il timbro fa un lampo.
func _sequence_sigil(center: Vector2, radius: float, queue: Array, places: int, alpha: float, scale: float) -> void:
	var lit: int = queue.size()
	for k: int in places:
		var a: Vector2 = _vertex(center, radius, k, places)
		var b: Vector2 = _vertex(center, radius, (k + 1) % places, places)
		var on: bool = k + 1 < lit or (k + 1 == places and lit == places)
		draw_line(a, b, Color(RED if on else BONE, alpha * (1.0 if on else 0.3)), (3.0 if on else 1.5) * scale, true)
	SkinDraw.ring(self, center, radius * 1.2, Color(BONE, 0.35 * alpha), 1.0 * scale, 36, 4.0 * scale, _clock * 0.3)
	for k: int in places:
		var c: Vector2 = _vertex(center, radius, k, places)
		if k < lit and _stamps[k] != -1.0 or (k < lit and _flyers.is_empty()):
			var entry: Dictionary = queue[k]
			draw_circle(c, 19.0 * scale, Color(VOID, alpha))
			draw_arc(c, 19.0 * scale, 0.0, TAU, 24, Color(entry.color, alpha), 3.0 * scale, true)
			SkinDraw.glyph(self, c, 17.0 * scale, Color(BONE, alpha), k * 4.1 + 2.0, 2.0 * scale)
			if _stamps[k] >= 0.0 and _stamps[k] < 0.4:
				var s: float = _stamps[k] / 0.4
				draw_arc(c, (19.0 + 40.0 * s) * scale, 0.0, TAU, 32, Color(RED, (1.0 - s) * alpha), 3.0, true)
		else:
			draw_arc(c, 15.0 * scale, 0.0, TAU, 24, Color(BONE, 0.35 * alpha), 1.5, true)


# --- La presentazione: il sigillo della sequenza si apre nei suoi cerchi -------------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(VOID, 0.97 * ease_out(part(p, 0.0, 0.18))))
	var sequence: Array = data.get("sequence", [])
	var places: int = maxi(sequence.size(), 1)
	var layout: Dictionary = _sequence_layout(view)
	# 1) Il sigillo vola al centro e si ingrandisce.
	var travel: float = ease_in_out(part(p, 0.0, 0.3))
	var center: Vector2 = (layout.center as Vector2).lerp(view * Vector2(0.5, 0.52), travel)
	var radius: float = lerpf(layout.radius, 230.0, travel)
	var open: float = ease_out(part(p, 0.26, 0.3))
	var fade: float = 1.0 - part(p, 0.88, 0.12)
	if open < 1.0:
		_sequence_sigil(center, radius, sequence, places, 1.0 - open, 1.0 + travel)
	# 2) I vertici scivolano in fila e diventano cerchi d'evocazione.
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	for k: int in sequence.size():
		var entry: Dictionary = sequence[k]
		var from: Vector2 = _vertex(center, radius, k, places)
		var to: Vector2 = Vector2(view.x * (k + 0.5) / places, view.y * 0.48)
		var c: Vector2 = from.lerp(to, open)
		var r: float = lerpf(20.0, 165.0, open) * (1.0 + 0.3 * part(p, 0.88, 0.12))
		var alpha: float = fade
		var spin: float = _clock * (0.8 if k % 2 == 0 else -0.8)
		SkinDraw.ring(self, c, r, Color(BONE, 0.9 * alpha), 2.0, 72, 8.0, spin)
		SkinDraw.ring(self, c, r * 0.88, Color(RED, alpha), 3.5)
		SkinDraw.ring(self, c, r * 0.6, Color(BONE, 0.6 * alpha), 1.5, 24, 5.0, -spin * 1.5)
		for g: int in 8:
			SkinDraw.glyph(self, c + Vector2.from_angle(TAU * g / 8.0 - spin) * r * 0.94, r * 0.07, Color(BONE, alpha), g * 1.31 + k, 1.5)
		# Il mostro dentro, che si accende.
		var show: float = ease_out(part(p, 0.4 + k * 0.06, 0.25))
		if show > 0.0:
			draw_circle(c, r * 0.8, Color(RED.darkened(0.7), 0.5 * show * alpha))
			SkinDraw.portrait(self, entry.sprite, c + Vector2(0.0, r * 0.62), r * 1.35 * lerpf(0.8, 1.0, show), k % 2 == 0, entry.faces_right, Color(1.0, 1.0, 1.0, show * alpha), Color(BONE, 0.5 * show * alpha))
		var name_text: String = (entry.technique as String).to_upper()
		var typed: String = name_text.substr(0, int(ceil(name_text.length() * part(p, 0.45 + k * 0.06, 0.25))))
		var name_size: int = SkinDraw.fit(title, name_text, 30, view.x / places - 60.0, 8.0)
		SkinDraw.text(self, title, c + Vector2(0.0, r + 60.0), typed, name_size, Color(BONE, alpha), 8.0, 0.5)
		if show > 0.5:
			SkinDraw.text(self, body, c + Vector2(0.0, r + 96.0), "%s  ·  %s" % [(entry.name as String).to_upper(), (entry.element as String).to_upper()], 20, Color(RED.lightened(0.3), alpha), 6.0, 0.5)
		SkinDraw.text(self, title, c + Vector2(-r, -r - 20.0), "0%d" % (k + 1), 22, Color(RED, open * alpha), 6.0)
	var word: float = ease_out(part(p, 0.3, 0.3))
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 150.0), "CONVOCAZIONE", 54, Color(BONE, word * fade), 34.0, 0.5)
	draw_line(Vector2(view.x * 0.5 - 420.0 * word, 170.0), Vector2(view.x * 0.5 + 420.0 * word, 170.0), Color(RED, fade), 2.0)


# --- La raffica: il sigillo sotto chi lancia, il nome che entra di lato --------------

func _draw_burst(camera: Camera3D, view: Vector2) -> void:
	if not data.has("burst"):
		return
	var burst: Dictionary = data.burst
	var draw_in: float = ease_out(_shot_age / 0.4)
	var leave: float = part(_strike_age, 0.25, 0.35) if _strike_age >= 0.0 else 0.0
	_seal(camera, burst.from, SEAL * 0.9, draw_in, _clock * 1.2, 1.0 - leave, false)
	# Il nome della tecnica entra da sinistra, con il numero del colpo.
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	var slide: float = ease_out(part(_shot_age, 0.0, 0.25))
	var x: float = lerpf(-600.0, 70.0, slide)
	var y: float = view.y - 200.0
	draw_rect(Rect2(Vector2(0.0, y - 70.0), Vector2((x + 560.0) * slide, 96.0)), Color(VOID, 0.85 * (1.0 - leave)))
	draw_rect(Rect2(Vector2(0.0, y + 22.0), Vector2((x + 560.0) * slide, 4.0)), Color(RED, 1.0 - leave))
	SkinDraw.text(self, title, Vector2(x, y - 30.0), "0%d" % (int(burst.shot) + 1), 22, Color(RED, 1.0 - leave), 6.0)
	var label: String = (burst.technique as String).to_upper()
	SkinDraw.text(self, title, Vector2(x, y + 10.0), label, SkinDraw.fit(title, label, 36, 520.0, 10.0), Color(BONE, 1.0 - leave), 10.0)
	SkinDraw.text(self, body, Vector2(x + 70.0, y - 30.0), (_monster(burst.monster).get("name", "") as String).to_upper(), 20, Color(BONE, 0.6 * (1.0 - leave)), 6.0)
	# Il colpo: anelli che si allargano dove colpisce e un taglio rosso.
	if _strike_age >= 0.0 and _strike_age < 0.5:
		var s: float = _strike_age / 0.5
		var hit: Vector2 = _screen(burst.at)
		for ring: int in 3:
			draw_arc(hit, 40.0 + 260.0 * ease_out(s) * (1.0 - ring * 0.2), 0.0, TAU, 48, Color(RED if ring == 1 else BONE, (1.0 - s) * 0.9), 3.0 - ring * 0.6, true)
		if s < 0.3:
			var slash: float = s / 0.3
			draw_line(Vector2(0.0, view.y * (0.75 - slash * 0.1)), Vector2(view.x, view.y * (0.25 - slash * 0.1)), Color(RED, 0.8 * (1.0 - slash)), 6.0)


# --- Bande e Focus -----------------------------------------------------------------

func _bands(view: Vector2, amount: float) -> void:
	var top: float = 84.0 * ease_out(amount)
	var bottom: float = 76.0 * ease_out(amount)
	draw_rect(Rect2(0.0, 0.0, view.x, top), VOID)
	draw_rect(Rect2(0.0, view.y - bottom, view.x, bottom), VOID)
	draw_line(Vector2(0.0, top), Vector2(view.x * ease_out(amount), top), RED, 2.0)
	draw_line(Vector2(view.x * (1.0 - ease_out(amount)), view.y - bottom), Vector2(view.x, view.y - bottom), Color(BONE, 0.35), 1.0)


func _draw_focus(view: Vector2, alpha: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var count: int = 25
	var left: float = view.x * 0.5 - count * 9.0
	var y: float = view.y - 50.0
	for k: int in count:
		var on: bool = float(k) / count < share
		var tick_in: float = part(alpha, float(k) / count * 0.5, 0.5)
		draw_rect(Rect2(left + k * 18.0, y + 22.0 * (1.0 - tick_in), 10.0, 22.0 * tick_in), Color((RED if share < 0.3 else BONE) if on else Color(BONE, 0.15), alpha))
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT), Vector2(left - 24.0, y + 19.0), "FOCUS", 16, Color(BONE, alpha), 6.0, 1.0)
	SkinDraw.text(self, SkinDraw.font(BODY_FONT), Vector2(left + count * 18.0 + 14.0, y + 20.0), "%d" % int(data.focus), 24, Color(BONE, alpha), 2.0)

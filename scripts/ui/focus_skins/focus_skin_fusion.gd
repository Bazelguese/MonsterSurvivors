extends FocusSkin
## Direzione "Costellazione nel Sigillo" (2026-12-06: Davide voleva la giusta
## fusione fra la Costellazione, troppo elegante e piena di dettagli, e il
## Sigillo). L'idea è della Costellazione: le tecniche sono stelle in orbita
## attorno al mostro, la sequenza si disegna sul campo come una costellazione,
## nella raffica una cometa la percorre e nella presentazione sale in cielo.
## La veste è del Sigillo: nero, bianco osso e un rosso solo, scritte larghe e
## pulite, barre taglienti, cerchi semplici senza ornamenti.

const TITLE_FONT: String = "res://art/fonts/michroma/Michroma-Regular.ttf"
const BODY_FONT: String = "res://art/fonts/rajdhani/Rajdhani-Bold.ttf"
const LIGHT_FONT: String = "res://art/fonts/rajdhani/Rajdhani-SemiBold.ttf"

const BONE: Color = Color(0.93, 0.91, 0.86)
const VOID: Color = Color(0.03, 0.03, 0.04)
const RED: Color = Color(0.86, 0.08, 0.11)

const ORBIT: float = 190.0
const ORBIT_SQUASH: float = 0.55
const SPREAD: float = 0.62
## Il cerchio a terra sotto il mostro (unità).
const CIRCLE: float = 1.6
const BAR_WIDTH: float = 440.0
const ROW: float = 62.0
const ENTRY: float = 1.0

var _open: float = 0.0
var _menu: float = 0.0
var _aim: float = 0.0
var _turn: float = 0.0
var _subject: Vector2 = Vector2.ZERO
var _circle_world: Vector2 = Vector2.ZERO
var _area_world: Vector2 = Vector2.ZERO
var _area_radius: float = CIRCLE
var _entry_age: float = -1.0
var _current: int = -1
var _state: String = "idle"
var _fall: float = 0.0
var _fall_from: Vector2 = Vector2.ZERO
var _queue_count: int = 0
var _lit: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0, -1.0])
var _cursor: float = 0.0
var _shot: int = -1
var _shot_age: float = 0.0
var _strike_age: float = -1.0
var _was_strike: bool = false


func advance(delta: float) -> void:
	var state: String = data.state
	var focus_like: bool = state == "menu" or state == "aim"
	if focus_like and _state not in ["menu", "aim"]:
		_entry_age = 0.0
	if _entry_age >= 0.0:
		_entry_age += delta
	_open = approach(_open, 1.0 if focus_like or state == "present" else 0.0, 5.0, delta)
	if data.current != _current:
		_current = data.current
		_menu = 0.0
	_menu = approach(_menu, 1.0 if state == "menu" and _entry_age > 0.35 else 0.0, 7.0 if state == "menu" else 14.0, delta)
	_turn = approach(_turn, -float(data.cursor) * SPREAD, 10.0, delta)
	_cursor = approach(_cursor, float(data.cursor), 16.0, delta)
	var target: Vector2 = _screen(data.subject_world) + Vector2(0.0, -70.0)
	_subject = target if _subject == Vector2.ZERO else approach_v(_subject, target, 9.0, delta)
	_circle_world = data.subject_world if _circle_world == Vector2.ZERO else approach_v(_circle_world, data.subject_world, 9.0, delta)
	if state == "aim":
		if _state != "aim":
			_fall = 0.0
			_fall_from = _star_at(0.0)
			_area_world = _circle_world
			_area_radius = CIRCLE
		var aim: Dictionary = data.aim
		_area_world = approach_v(_area_world, aim.a, 10.0, delta)
		_area_radius = approach(_area_radius, maxf(aim.radius, 1.0), 8.0, delta)
		_fall = minf(_fall + delta / 0.4, 1.0)
	_aim = approach(_aim, 1.0 if state == "aim" else 0.0, 9.0, delta)
	var queued: int = (data.get("queue", []) as Array).size()
	if queued > _queue_count and focus_like:
		_lit[queued - 1] = 0.0
	_queue_count = queued
	for k: int in _lit.size():
		if _lit[k] >= 0.0:
			_lit[k] += delta
	if state == "idle":
		_lit.fill(-1.0)
		_entry_age = -1.0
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
		_night(view, maxf(_open, 0.5 if state == "burst" else 0.0))
	if state != "present" and _open > 0.01:
		var draw_in: float = ease_out(part(_entry_age, 0.15, 0.6)) if _entry_age >= 0.0 else _open
		_circle(camera, _circle_world, CIRCLE, draw_in, _clock * 0.3, 1.0 - _aim * 0.6)
		_constellation(data.get("queue", []), _open)
		if _menu > 0.01:
			_draw_menu(view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_draw_sequence(view, _open)
		_draw_focus(view, _open)
		_draw_entry_word(view)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(view)


# --- Notte: il mondo si spegne, poche stelle, luce sul mostro ------------------------

func _night(view: Vector2, amount: float) -> void:
	var a: float = ease_out(amount)
	var center: Vector2 = _subject if _subject != Vector2.ZERO else view * 0.5
	# Buio tutto attorno, una pozza di luce sul mostro (anelli concentrici).
	var radii: Array[float] = [0.0, 160.0, 360.0, 2400.0]
	var alphas: Array[float] = [0.05, 0.12, 0.72, 0.8]
	for r: int in radii.size() - 1:
		for k: int in 40:
			var a0: float = TAU * k / 40.0
			var a1: float = TAU * (k + 1) / 40.0
			var quad: PackedVector2Array = PackedVector2Array([center + Vector2(cos(a0), sin(a0) * 0.7) * radii[r], center + Vector2(cos(a1), sin(a1) * 0.7) * radii[r],
					center + Vector2(cos(a1), sin(a1) * 0.7) * radii[r + 1], center + Vector2(cos(a0), sin(a0) * 0.7) * radii[r + 1]])
			var inner: Color = Color(VOID, alphas[r] * a)
			var outer: Color = Color(VOID, alphas[r + 1] * a)
			if r == 0:
				draw_polygon(PackedVector2Array([center, quad[2], quad[3]]), PackedColorArray([inner, outer, outer]))
			else:
				draw_polygon(quad, PackedColorArray([inner, inner, outer, outer]))
	# Stelle: puntini d'osso, poche croci.
	for k: int in 140:
		var at: Vector2 = Vector2(SkinDraw.noise(k * 1.7), SkinDraw.noise(k * 3.9)) * view
		var arrive: float = part(a, SkinDraw.noise(k * 5.1) * 0.6, 0.4)
		if arrive <= 0.0:
			continue
		var twinkle: float = 0.5 + 0.5 * sin(_clock * (1.5 + SkinDraw.noise(k) * 3.0) + k)
		draw_rect(Rect2(at, Vector2(2.0, 2.0)), Color(BONE, 0.7 * twinkle * arrive))
		if k % 17 == 0:
			draw_line(at - Vector2(6, 0), at + Vector2(8, 0), Color(BONE, 0.5 * twinkle * arrive), 1.0)
			draw_line(at - Vector2(0, 6), at + Vector2(0, 8), Color(BONE, 0.5 * twinkle * arrive), 1.0)
	# Bande nette col filo rosso.
	draw_rect(Rect2(0.0, 0.0, view.x, 80.0 * a), VOID)
	draw_rect(Rect2(0.0, view.y - 72.0 * a, view.x, 72.0 * a), VOID)
	draw_line(Vector2(0.0, 80.0 * a), Vector2(view.x * a, 80.0 * a), RED, 2.0)
	draw_line(Vector2(view.x * (1.0 - a), view.y - 72.0 * a), Vector2(view.x, view.y - 72.0 * a), Color(BONE, 0.35), 1.0)


func _draw_entry_word(view: Vector2) -> void:
	if _entry_age < 0.0 or _entry_age > ENTRY + 0.3:
		return
	var a: float = ease_out(part(_entry_age, 0.1, 0.25)) * (1.0 - part(_entry_age, ENTRY - 0.2, 0.4))
	if a <= 0.0:
		return
	var title: Font = SkinDraw.font(TITLE_FONT)
	var at: Vector2 = Vector2(view.x * 0.5, view.y - 150.0)
	var shake: float = (1.0 - ease_out(part(_entry_age, 0.1, 0.3))) * 16.0
	SkinDraw.text(self, title, at + Vector2(-shake, 0.0), "FOCUS", 72, Color(RED, 0.8 * a), 60.0, 0.5)
	SkinDraw.text(self, title, at, "FOCUS", 72, Color(BONE, a), 60.0, 0.5)
	draw_line(at + Vector2(-260.0, 22.0), at + Vector2(260.0, 22.0), Color(RED, a), 2.0)


# --- Il cerchio a terra (dal Sigillo, senza ornamenti) ----------------------------

func _circle(camera: Camera3D, at: Vector2, radius: float, progress: float, spin: float, alpha: float) -> void:
	if progress <= 0.01 or alpha <= 0.01:
		return
	var rings: Array = [[1.0, BONE, 2.5], [0.86, RED, 3.0], [0.5, BONE, 1.2]]
	for k: int in rings.size():
		var ring: Array = rings[k]
		var points: PackedVector2Array = SkinDraw.ground_arc(camera, at, radius * ring[0], spin * (1.0 if k % 2 == 0 else -1.3), progress)
		if points.size() > 1:
			draw_polyline(points, Color(ring[1], alpha), ring[2], true)
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 48)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius * 0.92, 48)
	for k: int in int(48 * progress):
		if k % 4 == 0:
			var i: int = int(fposmod(k + spin * 8.0, 48.0))
			draw_line(outer[i], inner[i], Color(BONE, alpha * 0.8), 2.0, true)


# --- Stelle -----------------------------------------------------------------------

func _star_at(angle: float) -> Vector2:
	return _subject + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * ORBIT * ease_out(_open)


# Una stella secca: croce d'osso con un nucleo del colore dell'elemento.
func _star(at: Vector2, radius: float, core: Color, alpha: float, selected: bool = false) -> void:
	if alpha <= 0.01 or radius < 0.6:
		return
	var long: float = radius * 2.0
	var color: Color = RED if selected else BONE
	draw_line(at - Vector2(long, 0.0), at + Vector2(long, 0.0), Color(color, alpha), 2.0, true)
	draw_line(at - Vector2(0.0, long), at + Vector2(0.0, long), Color(color, alpha), 2.0, true)
	draw_rect(Rect2(at - Vector2(radius * 0.5, radius * 0.5), Vector2(radius, radius)), Color(core, alpha))
	if selected:
		draw_arc(at, radius * 1.8, 0.0, TAU, 24, Color(RED, alpha), 2.0, true)


# --- Il menu: stelle in orbita, barre del Sigillo -----------------------------------

func _draw_menu(view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(LIGHT_FONT)
	var grow: float = ease_out(_menu)
	SkinDraw.ring(self, _subject, ORBIT * grow, Color(BONE, 0.35 * grow), 1.0, 0, 0.0, 0.0, ORBIT_SQUASH)
	var x0: float = clampf(_subject.x + ORBIT + 120.0, 0.0, view.x - BAR_WIDTH - 60.0)
	var top: float = clampf(_subject.y - rows.size() * ROW * 0.5, 230.0, view.y - 380.0)
	# Nome del mostro, etichetta rossa, i tre mostri come piccole stelle.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	SkinDraw.text(self, title, Vector2(x0, top - 56.0), name_text.substr(0, int(ceil(name_text.length() * part(_menu, 0.0, 0.5)))), 32, BONE, 14.0)
	var tag: String = (current.get("element", "") as String).to_upper()
	var tag_w: float = SkinDraw.text_width(body, tag, 20, 4.0) + 20.0
	var tag_in: float = ease_out(part(_menu, 0.3, 0.3))
	draw_rect(Rect2(Vector2(x0, top - 42.0), Vector2(tag_w * tag_in, 26.0)), RED)
	if tag_in > 0.9:
		SkinDraw.text(self, body, Vector2(x0 + 10.0, top - 22.0), tag, 20, BONE, 4.0)
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = Vector2(x0 + BAR_WIDTH - (monsters.size() - 1 - m) * 48.0, top - 66.0)
		_star(c, 6.0 if m == data.current else 4.0, monsters[m].color, grow * (1.0 if monsters[m].can or m == data.current else 0.4), m == data.current)
		SkinDraw.text(self, light, c + Vector2(0.0, 30.0), str(m + 1), 16, Color(BONE, 0.7 * grow), 0.0, 0.5)
		for q: int in int(monsters[m].queued):
			draw_rect(Rect2(c + Vector2(-8.0 + q * 9.0, 38.0), Vector2(6.0, 4.0)), RED)
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var selected: bool = k == data.cursor
		var angle: float = k * SPREAD + _turn
		var star: Vector2 = _star_at(angle * grow)
		var alpha: float = grow * (1.0 if row.available else 0.4)
		_star(star, 7.0 if selected else 5.0, row.color, alpha, selected)
		if row.queued:
			draw_arc(star, 14.0, 0.0, TAU, 24, Color(BONE, alpha), 1.5, true)
		# Il raggio dalla stella alla sua barra.
		var y: float = top + k * ROW + ROW * 0.5
		var spoke: float = ease_out(part(_menu * 1.6, k * 0.15, 0.45))
		var bar: float = ease_out(part(_menu * 1.6, 0.3 + k * 0.15, 0.5))
		var path: PackedVector2Array = PackedVector2Array([star, Vector2(lerpf(star.x, x0 - 14.0, 0.5), y), Vector2(x0 - 14.0, y)])
		_partial_path(path, spoke, Color(RED if selected else BONE, 0.9 if selected else 0.35), 2.5 if selected else 1.2)
		if bar <= 0.01:
			continue
		var rect: Rect2 = Rect2(Vector2(x0, y - (ROW - 14.0) * 0.5), Vector2(BAR_WIDTH * bar, ROW - 14.0))
		var cut: float = 12.0
		var shape: PackedVector2Array = PackedVector2Array([rect.position + Vector2(cut, 0.0), Vector2(rect.end.x, rect.position.y),
				Vector2(rect.end.x - cut, rect.end.y), Vector2(rect.position.x, rect.end.y)])
		draw_colored_polygon(shape, BONE if selected else Color(VOID, 0.92))
		var edge: PackedVector2Array = shape.duplicate()
		edge.append(shape[0])
		draw_polyline(edge, Color(BONE, 0.5), 1.0, true)
		if bar < 0.95:
			continue
		var ink: Color = VOID if selected else (BONE if row.available else Color(BONE, 0.35))
		var key_box: Rect2 = Rect2(rect.position + Vector2(cut + 6.0, 8.0), Vector2(30.0, rect.size.y - 16.0))
		draw_rect(key_box, RED if row.available else Color(RED, 0.35))
		SkinDraw.text(self, body, key_box.position + Vector2(15.0, 23.0), row.key, 22, BONE, 0.0, 0.5)
		var label: String = (row.name as String).to_upper()
		SkinDraw.text(self, body, rect.position + Vector2(cut + 50.0, rect.size.y * 0.5 + 10.0), label, SkinDraw.fit(body, label, 30, rect.size.x - 200.0, 3.0), ink, 3.0)
		var status: String = "IN CODA" if row.queued else (row.status as String).to_upper()
		SkinDraw.text(self, light, Vector2(rect.end.x - cut - 8.0, rect.position.y + rect.size.y * 0.5 + 8.0), status, 20, RED if row.queued else ink, 2.0, 1.0)
	if data.cursor < rows.size():
		var chosen: Dictionary = rows[data.cursor]
		var info_top: float = top + rows.size() * ROW + 16.0
		var line_in: float = ease_out(part(_menu, 0.6, 0.4))
		draw_line(Vector2(x0, info_top), Vector2(x0 + BAR_WIDTH * line_in, info_top), Color(BONE, 0.4), 1.0)
		if line_in > 0.9:
			SkinDraw.text(self, light, Vector2(x0, info_top + 30.0), "%s  ·  COSTO %d" % [(chosen.element as String).to_upper(), int(chosen.cost)], 22, RED.lightened(0.35), 5.0)
			SkinDraw.text(self, light, Vector2(x0, info_top + 58.0), chosen.info, SkinDraw.fit(light, chosen.info, 22, BAR_WIDTH + 60.0, 0.0, 14), Color(BONE, 0.8))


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


# --- La mira: il cerchio vola sul punto mirato, la stella ci cade ---------------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var a: float = ease_out(_aim)
	var target: Vector2 = _screen(_area_world)
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 120)
	for k: int in range(0, reach.size(), 3):
		draw_rect(Rect2(reach[k] - Vector2.ONE, Vector2(2.0, 2.0)), Color(BONE, 0.55 * a))
	var fill: PackedVector2Array = SkinDraw.ground_circle(camera, _area_world, _area_radius * 0.86, 48)
	draw_colored_polygon(fill, Color(RED, 0.13 * a))
	_circle(camera, _area_world, _area_radius, a, -_clock * 0.8, a)
	draw_line(_screen(aim.from), target, Color(RED, 0.8 * a), 2.5, true)
	# La stella che cade nel cerchio, con una scia breve.
	var t: float = ease_in_out(_fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -200.0)
	var at: Vector2 = _fall_from.lerp(top, t).lerp(top.lerp(target, t), t)
	if _fall < 1.0:
		for k: int in 6:
			var s: float = maxf(t - k * 0.04, 0.0)
			draw_rect(Rect2(_fall_from.lerp(top, s).lerp(top.lerp(target, s), s) - Vector2(2, 2), Vector2(4, 4)), Color(RED, 0.8 - k * 0.12))
	_star(at, 8.0, aim.color, a, true)
	# La scheda del Sigillo.
	var open: float = ease_out(part(_aim, 0.3, 0.7))
	var plate: Rect2 = Rect2(Vector2(minf(target.x + 140.0, view.x - 600.0), maxf(target.y - 230.0, 120.0)), Vector2(540.0 * open, 160.0))
	draw_line(target, Vector2(plate.position.x, plate.end.y), Color(BONE, 0.6 * a), 1.5, true)
	if plate.size.x > 8.0:
		draw_rect(plate, Color(VOID, 0.94))
		draw_rect(plate, Color(BONE, 0.9), false, 1.5)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 6.0)), RED)
	if open > 0.95:
		var title: Font = SkinDraw.font(TITLE_FONT)
		var light: Font = SkinDraw.font(LIGHT_FONT)
		var label: String = (aim.technique as String).to_upper()
		SkinDraw.text(self, title, plate.position + Vector2(24.0, 56.0), label, SkinDraw.fit(title, label, 30, plate.size.x - 48.0, 8.0), BONE, 8.0)
		SkinDraw.text(self, light, plate.position + Vector2(24.0, 96.0), aim.info, SkinDraw.fit(light, aim.info, 22, plate.size.x - 48.0, 0.0, 14), Color(BONE, 0.85))
		SkinDraw.text(self, light, plate.position + Vector2(24.0, 138.0), "%s  ·  COSTO %d  ·  CLIC: FISSA LA STELLA" % [(aim.element as String).to_upper(), int(aim.cost)], 20, RED.lightened(0.35), 4.0)


# --- La sequenza: la costellazione sul campo e l'elenco -----------------------------

func _constellation(queue: Array, alpha: float) -> void:
	var points: Array[Vector2] = []
	for entry: Dictionary in queue:
		points.append(_screen(entry.at, 0.4))
	for k: int in range(1, points.size()):
		var share: float = ease_out(part(_lit[k], 0.0, 0.5)) if _lit[k] >= 0.0 else 1.0
		draw_line(points[k - 1], points[k - 1].lerp(points[k], share), Color(RED, 0.9 * alpha), 2.5, true)
	var title: Font = SkinDraw.font(TITLE_FONT)
	for k: int in points.size():
		var flash: float = 1.0 - part(_lit[k], 0.0, 0.4) if _lit[k] >= 0.0 else 0.0
		if flash > 0.0:
			draw_arc(points[k], 16.0 + 70.0 * (1.0 - flash), 0.0, TAU, 32, Color(BONE, flash * alpha), 2.0, true)
		_star(points[k], 7.0 + 6.0 * flash, (queue[k] as Dictionary).color, alpha)
		SkinDraw.text(self, title, points[k] + Vector2(16.0, -14.0), "0%d" % (k + 1), 18, Color(BONE, alpha), 4.0)


func _draw_sequence(view: Vector2, alpha: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var body: Font = SkinDraw.font(BODY_FONT)
	var light: Font = SkinDraw.font(LIGHT_FONT)
	var x: float = 70.0
	var y: float = 132.0
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT), Vector2(x, y), "COSTELLAZIONE", 18, Color(BONE, alpha), 10.0)
	draw_line(Vector2(x, y + 12.0), Vector2(x + 300.0 * alpha, y + 12.0), Color(RED, alpha), 2.0)
	for k: int in places:
		var line_y: float = y + 50.0 + k * 40.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			SkinDraw.text(self, body, Vector2(x, line_y), "0%d  %s" % [k + 1, (entry.technique as String).to_upper()], 24, Color(BONE, alpha), 2.0)
			SkinDraw.text(self, light, Vector2(x + 260.0, line_y), "%s · %d" % [(entry.name as String).to_upper(), int(entry.cost)], 18, Color(RED.lightened(0.35), alpha), 2.0)
		else:
			SkinDraw.text(self, light, Vector2(x, line_y), "0%d  — —" % (k + 1), 22, Color(BONE, 0.3 * alpha), 2.0)


func _draw_focus(view: Vector2, alpha: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var count: int = 25
	var left: float = view.x * 0.5 - count * 9.0
	var y: float = view.y - 50.0
	for k: int in count:
		var on: bool = float(k) / count < share
		draw_rect(Rect2(left + k * 18.0, y, 10.0, 22.0), Color((RED if share < 0.3 else BONE) if on else Color(BONE, 0.15), alpha))
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT), Vector2(left - 24.0, y + 19.0), "FOCUS", 16, Color(BONE, alpha), 6.0, 1.0)
	SkinDraw.text(self, SkinDraw.font(BODY_FONT), Vector2(left + count * 18.0 + 14.0, y + 20.0), "%d" % int(data.focus), 26, Color(BONE, alpha), 2.0)


# --- La presentazione: la costellazione sale e ogni stella si apre in un cerchio -------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(VOID, 0.97 * ease_out(part(p, 0.0, 0.15))))
	var sequence: Array = data.get("sequence", [])
	var count: int = sequence.size()
	if count == 0:
		return
	var rise: float = ease_in_out(part(p, 0.0, 0.32))
	var fade: float = 1.0 - part(p, 0.9, 0.1)
	var spots: Array[Vector2] = []
	for k: int in count:
		var u: float = (k + 0.5) / count
		spots.append(Vector2(view.x * (0.1 + 0.8 * u), view.y * (0.47 - 0.08 * sin(u * PI * 1.3 + 0.3))))
	var now: Array[Vector2] = []
	for k: int in count:
		now.append(_screen((sequence[k] as Dictionary).at, 0.4).lerp(spots[k], rise))
	for k: int in range(1, count):
		var line: float = ease_out(part(p, 0.22 + k * 0.08, 0.2))
		draw_line(now[k - 1], now[k - 1].lerp(now[k], line), Color(RED, fade), 3.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT)
	var body: Font = SkinDraw.font(BODY_FONT)
	for k: int in count:
		var entry: Dictionary = sequence[k]
		var c: Vector2 = now[k]
		var open: float = ease_out(part(p, 0.3 + k * 0.1, 0.3))
		var r: float = lerpf(8.0, 160.0, open)
		var spin: float = _clock * (0.6 if k % 2 == 0 else -0.6)
		SkinDraw.ring(self, c, r, Color(BONE, 0.9 * fade), 2.0, 60, 7.0, spin)
		SkinDraw.ring(self, c, r * 0.88, Color(RED, fade), 3.0)
		if open > 0.2:
			draw_circle(c, r * 0.8, Color(RED.darkened(0.75), 0.6 * fade * open))
			SkinDraw.portrait(self, entry.sprite, c + Vector2(0.0, r * 0.65), r * 1.4, k % 2 == 0, entry.faces_right, Color(1, 1, 1, fade * open))
		else:
			_star(c, 8.0, entry.color, fade, true)
		if open > 0.5:
			var name_text: String = (entry.technique as String).to_upper()
			SkinDraw.text(self, title, c + Vector2(0.0, r + 62.0), name_text, SkinDraw.fit(title, name_text, 32, view.x / count - 40.0, 8.0), Color(BONE, fade), 8.0, 0.5)
			SkinDraw.text(self, body, c + Vector2(0.0, r + 98.0), "%s  ·  %s" % [(entry.name as String).to_upper(), (entry.element as String).to_upper()], 22, Color(RED.lightened(0.3), fade), 6.0, 0.5)
		SkinDraw.text(self, title, c + Vector2(-r, -r - 16.0), "0%d" % (k + 1), 22, Color(RED, fade * open), 6.0)
	var word: float = ease_out(part(p, 0.35, 0.3))
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 150.0), "COSTELLAZIONE", 54, Color(BONE, word * fade), 34.0, 0.5)
	draw_line(Vector2(view.x * 0.5 - 440.0 * word, 172.0), Vector2(view.x * 0.5 + 440.0 * word, 172.0), Color(RED, fade), 2.0)


# --- La raffica: la cometa lungo la costellazione, la stella che si spezza ------------

func _draw_burst(view: Vector2) -> void:
	if not data.has("burst"):
		return
	var burst: Dictionary = data.burst
	var sequence: Array = data.get("sequence", [])
	var current: int = int(burst.shot)
	var points: Array[Vector2] = []
	for entry: Dictionary in sequence:
		points.append(_screen(entry.at, 0.4))
	for k: int in points.size():
		if k > 0:
			var done_line: bool = k < current or (k == current and _strike_age >= 0.0)
			draw_line(points[k - 1], points[k], Color(RED if done_line else BONE, 0.7 if done_line else 0.3), 2.0, true)
		var done: bool = k < current or (k == current and _strike_age > 0.3)
		_star(points[k], 4.0 if done else 6.0, (sequence[k] as Dictionary).color, 0.4 if done else 0.95)
	if current >= points.size():
		return
	var target: Vector2 = points[current]
	var from: Vector2 = points[current - 1] if current > 0 else _screen(burst.from, 0.6)
	var run: float = ease_in_out(_shot_age / 0.45)
	if _strike_age < 0.0:
		var head: Vector2 = from.lerp(target, run)
		draw_line(from.lerp(target, maxf(run - 0.35, 0.0)), head, Color(RED, 0.9), 4.0, true)
		_star(head, 7.0, BONE, 1.0, false)
	_star(target, 6.0 + 8.0 * run, burst.color, 1.0, true)
	if _strike_age >= 0.0 and _strike_age < 0.55:
		var s: float = _strike_age / 0.55
		var flare: float = 260.0 * ease_out(s) * (1.0 - s)
		draw_line(target - Vector2(flare, 0.0), target + Vector2(flare, 0.0), Color(BONE, 1.0 - s), 3.0, true)
		draw_line(target - Vector2(0.0, flare * 0.6), target + Vector2(0.0, flare * 0.6), Color(BONE, 1.0 - s), 3.0, true)
		for w: int in 2:
			draw_arc(target, 30.0 + (200.0 + w * 90.0) * ease_out(s), 0.0, TAU, 48, Color(RED if w == 0 else BONE, (1.0 - s) * 0.9), 3.0 - w, true)
		for r: int in 14:
			var angle: float = TAU * r / 14.0
			var d: float = (40.0 + 200.0 * SkinDraw.noise(r * 3.0)) * ease_out(s)
			draw_rect(Rect2(target + Vector2(cos(angle), sin(angle) * 0.7) * d - Vector2(2, 2), Vector2(4, 4)), Color(BONE, 1.0 - s))
	# Il nome del colpo entra da sinistra (Sigillo).
	var title: Font = SkinDraw.font(TITLE_FONT)
	var light: Font = SkinDraw.font(LIGHT_FONT)
	var slide: float = ease_out(part(_shot_age, 0.0, 0.25))
	var leave: float = part(_strike_age, 0.3, 0.35) if _strike_age >= 0.0 else 0.0
	var x: float = lerpf(-600.0, 70.0, slide)
	var y: float = view.y - 190.0
	draw_rect(Rect2(Vector2(0.0, y - 72.0), Vector2((x + 580.0) * slide, 100.0)), Color(VOID, 0.85 * (1.0 - leave)))
	draw_rect(Rect2(Vector2(0.0, y + 24.0), Vector2((x + 580.0) * slide, 4.0)), Color(RED, 1.0 - leave))
	SkinDraw.text(self, title, Vector2(x, y - 30.0), "0%d" % (current + 1), 22, Color(RED, 1.0 - leave), 6.0)
	SkinDraw.text(self, light, Vector2(x + 70.0, y - 30.0), (_monster(burst.monster).get("name", "") as String).to_upper(), 20, Color(BONE, 0.6 * (1.0 - leave)), 6.0)
	var label: String = (burst.technique as String).to_upper()
	SkinDraw.text(self, title, Vector2(x, y + 12.0), label, SkinDraw.fit(title, label, 38, 540.0, 10.0), Color(BONE, 1.0 - leave), 10.0)

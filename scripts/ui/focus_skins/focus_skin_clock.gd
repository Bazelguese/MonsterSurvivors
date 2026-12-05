extends FocusSkin
## Direzione "Orologio fermo" (secondo giro, 2026-12-05): il Focus è il tempo
## che si ferma. Ottone, avorio e una lancetta rossa; numeri romani. Entrando,
## un quadrante enorme si apre attorno al mostro e la lancetta dei secondi
## corre e si blocca di colpo. Le tecniche sono le ore del quadrante e la
## lancetta delle ore indica quella scelta. Mirando, la lancetta dei minuti si
## allunga fino al punto mirato, dove si apre un piccolo quadrante a terra.
## Confermata, suona un rintocco e la tecnica entra nell'orologio da tasca in
## basso. Chiuso il Focus, l'orologio da tasca diventa enorme, le lancette
## ripartono e a ogni ora si apre la finestra di un mostro; nella raffica ogni
## colpo è un rintocco.

const TITLE_FONT: String = "res://art/fonts/cinzel/Cinzel-Variable.ttf"
const BODY_FONT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Italic-Variable.ttf"

const BRASS: Color = Color(0.80, 0.64, 0.36)
const BRASS_DARK: Color = Color(0.42, 0.30, 0.15)
const IVORY: Color = Color(0.95, 0.91, 0.82)
const NIGHT: Color = Color(0.04, 0.07, 0.09)
const HAND_RED: Color = Color(0.82, 0.12, 0.10)
## Raggio del quadrante attorno al mostro (pixel).
const DIAL: float = 230.0
## Le ore delle tecniche: angoli sul quadrante (0 = le tre, in radianti).
const HOURS: Array[float] = [-0.55, 0.0, 0.55, 1.1]

var _open: float = 0.0
var _menu: float = 0.0
var _aim: float = 0.0
var _stop_age: float = -1.0  # da quanto si è aperto il Focus (la lancetta corre e si ferma)
var _hour_hand: float = 0.0
var _hour_speed: float = 0.0
var _center: Vector2 = Vector2.ZERO
var _current: int = -1
var _state: String = "idle"
var _reach: float = 0.0  # quanto si è allungata la lancetta dei minuti verso il punto mirato
var _queue_count: int = 0
var _chimes: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0, -1.0])
var _shot: int = -1
var _shot_age: float = 0.0
var _strike_age: float = -1.0
var _was_strike: bool = false


func advance(delta: float) -> void:
	var state: String = data.state
	var focus_like: bool = state == "menu" or state == "aim"
	if focus_like and _state not in ["menu", "aim"]:
		_stop_age = 0.0
	if _stop_age >= 0.0:
		_stop_age += delta
	_open = approach(_open, 1.0 if focus_like or state == "present" else 0.0, 6.0, delta)
	if data.current != _current:
		_current = data.current
		_menu = 0.0
	_menu = approach(_menu, 1.0 if state == "menu" else 0.0, 6.0 if state == "menu" else 12.0, delta)
	# La lancetta delle ore va sull'ora scelta come una molla (scatta e assesta).
	var goal: float = HOURS[clampi(int(data.cursor), 0, HOURS.size() - 1)]
	_hour_speed += (goal - _hour_hand) * 220.0 * delta
	_hour_speed *= exp(-16.0 * delta)
	_hour_hand += _hour_speed * delta
	var target: Vector2 = _screen(data.subject_world) + Vector2(0.0, -60.0)
	_center = target if _center == Vector2.ZERO else approach_v(_center, target, 8.0, delta)
	_aim = approach(_aim, 1.0 if state == "aim" else 0.0, 7.0, delta)
	_reach = approach(_reach, 1.0 if state == "aim" else 0.0, 6.0, delta)
	var queued: int = (data.get("queue", []) as Array).size()
	if queued > _queue_count and focus_like:
		_chimes[queued - 1] = 0.0
	_queue_count = queued
	for k: int in _chimes.size():
		if _chimes[k] >= 0.0:
			_chimes[k] += delta
	if state == "idle":
		_chimes.fill(-1.0)
		_stop_age = -1.0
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
		_grade(view, maxf(_open, 0.5 if state == "burst" else 0.0))
	if state != "present" and _open > 0.01:
		_dial(_center, DIAL * ease_out(_open), _open, true)
		if _menu > 0.01:
			_draw_hours(view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_pocket_watch(Vector2(view.x - 190.0, view.y - 200.0), 90.0, data.get("queue", []), _open, -1.0)
		_focus_gauge(view, _open)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(camera, view)


# --- Atmosfera ---------------------------------------------------------------------

# Il mondo si fa color seppia e immobile; due ingranaggi enormi agli angoli,
# quasi fermi; bande d'ottone.
func _grade(view: Vector2, amount: float) -> void:
	var a: float = ease_out(amount)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.12, 0.08, 0.03, 0.42 * a))
	_gear(Vector2(-60.0, view.y + 40.0), 260.0, 18, _clock * 0.04, Color(BRASS, 0.22 * a))
	_gear(Vector2(view.x + 80.0, -60.0), 220.0, 14, -_clock * 0.05, Color(BRASS, 0.18 * a))
	draw_rect(Rect2(0.0, 0.0, view.x, 76.0 * a), NIGHT)
	draw_rect(Rect2(0.0, view.y - 70.0 * a, view.x, 70.0 * a), NIGHT)
	draw_line(Vector2(0.0, 76.0 * a), Vector2(view.x, 76.0 * a), Color(BRASS, a), 2.0)
	draw_line(Vector2(0.0, view.y - 70.0 * a), Vector2(view.x, view.y - 70.0 * a), Color(BRASS, a), 2.0)


func _gear(center: Vector2, radius: float, teeth: int, turn: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in teeth * 4 + 1:
		var angle: float = TAU * k / (teeth * 4) + turn
		var out: bool = (k % 4) == 1 or (k % 4) == 2
		points.append(center + Vector2.from_angle(angle) * radius * (1.0 if out else 0.86))
	draw_polyline(points, color, 3.0, true)
	draw_arc(center, radius * 0.55, 0.0, TAU, 48, color, 3.0, true)
	for k: int in 6:
		var angle: float = TAU * k / 6.0 + turn
		draw_line(center + Vector2.from_angle(angle) * radius * 0.55, center + Vector2.from_angle(angle) * radius * 0.2, color, 3.0, true)
	draw_arc(center, radius * 0.2, 0.0, TAU, 24, color, 3.0, true)


# Il quadrante: corona d'ottone, minuti, numeri romani, lancetta dei secondi
# che corre e si blocca con un sussulto.
func _dial(center: Vector2, radius: float, amount: float, numerals: bool) -> void:
	if radius < 4.0:
		return
	var a: float = clampf(amount, 0.0, 1.0)
	draw_circle(center, radius, Color(NIGHT, 0.35 * a))
	draw_arc(center, radius, 0.0, TAU, 96, Color(BRASS, a), 5.0, true)
	draw_arc(center, radius * 0.96, 0.0, TAU, 96, Color(BRASS_DARK, a), 2.0, true)
	draw_arc(center, radius * 0.72, 0.0, TAU, 96, Color(BRASS, 0.35 * a), 1.5, true)
	for k: int in 60:
		var angle: float = TAU * k / 60.0
		var long: float = 0.1 if k % 5 == 0 else 0.05
		draw_line(center + Vector2.from_angle(angle) * radius * 0.94, center + Vector2.from_angle(angle) * radius * (0.94 - long), Color(IVORY, a * (0.9 if k % 5 == 0 else 0.4)), 2.0 if k % 5 == 0 else 1.0, true)
	if numerals:
		var f: Font = SkinDraw.font(TITLE_FONT, 600)
		var names: PackedStringArray = ["III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "I", "II"]
		for k: int in 12:
			var angle: float = TAU * k / 12.0
			SkinDraw.text(self, f, center + Vector2.from_angle(angle) * radius * 0.8 + Vector2(0.0, 7.0), names[k], 18, Color(IVORY, 0.55 * a), 1.0, 0.5)
	# La lancetta dei secondi: corre per mezzo secondo, poi si ferma tremando.
	var seconds: float = -PI * 0.5
	if _stop_age >= 0.0:
		var run: float = minf(_stop_age, 0.45)
		seconds += run * TAU * 2.4
		if _stop_age > 0.45:
			seconds += sin((_stop_age - 0.45) * 40.0) * 0.06 * exp(-(_stop_age - 0.45) * 8.0)
	draw_line(center - Vector2.from_angle(seconds) * radius * 0.15, center + Vector2.from_angle(seconds) * radius * 0.9, Color(HAND_RED, a), 2.5, true)
	draw_circle(center, 7.0 * a, BRASS)
	# L'onda del "tempo fermo" quando la lancetta si blocca.
	if _stop_age >= 0.45 and _stop_age < 1.1:
		var s: float = (_stop_age - 0.45) / 0.65
		draw_arc(center, radius * (1.0 + s * 1.4), 0.0, TAU, 96, Color(IVORY, 0.7 * (1.0 - s)), 3.0, true)


# --- Il menu: le tecniche sono le ore --------------------------------------------

func _draw_hours(view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var grow: float = ease_out(_menu)
	var radius: float = DIAL * ease_out(_open)
	# Il nome del mostro inciso sopra il quadrante.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	SkinDraw.text(self, title, _center + Vector2(0.0, -radius - 30.0), name_text.substr(0, int(ceil(name_text.length() * part(_menu, 0.0, 0.5)))), 34, Color(IVORY, grow), 14.0, 0.5, 6, Color(NIGHT, 0.8 * grow))
	SkinDraw.text(self, body, _center + Vector2(0.0, -radius - 2.0), "le ore di %s" % (current.get("element", "") as String).to_lower(), 22, Color(BRASS, grow), 1.0, 0.5, 4, Color(NIGHT, 0.7))
	# Gli altri mostri come piccoli quadranti accanto.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = _center + Vector2(-radius - 40.0, -radius * 0.6 + m * 46.0)
		var open: bool = m == data.current
		draw_circle(c, 15.0, Color(NIGHT, 0.8 * grow))
		draw_arc(c, 15.0, 0.0, TAU, 24, Color(BRASS if open else Color(BRASS, 0.4), grow), 2.5 if open else 1.5, true)
		SkinDraw.text(self, title, c + Vector2(0.0, 6.0), str(m + 1), 16, Color(IVORY if open else Color(IVORY, 0.5), grow), 0.0, 0.5)
		for q: int in int(monsters[m].queued):
			draw_circle(c + Vector2(22.0 + q * 8.0, 0.0), 3.0, Color(HAND_RED, grow))
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var angle: float = HOURS[mini(k, HOURS.size() - 1)]
		var mark: Vector2 = _center + Vector2.from_angle(angle) * radius
		var selected: bool = k == data.cursor
		var alpha: float = grow * (1.0 if row.available else 0.45)
		# L'ora: un rombo d'ottone sul bordo, rosso se è in coda.
		var s: float = 10.0 if selected else 7.0
		draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -s), mark + Vector2(s, 0), mark + Vector2(0, s), mark + Vector2(-s, 0)]), Color(HAND_RED if row.queued else BRASS, alpha))
		# Il nome fuori dal quadrante, su un filo che si allunga dall'ora.
		var out: Vector2 = _center + Vector2.from_angle(angle) * (radius + 40.0)
		var label_at: Vector2 = Vector2(maxf(out.x, _center.x + radius + 60.0), out.y)
		var line: float = ease_out(part(_menu, 0.15 + k * 0.1, 0.35))
		draw_line(mark, mark.lerp(label_at + Vector2(-10.0, 0.0), line), Color(BRASS, 0.7 * alpha), 1.5, true)
		if line > 0.9:
			var label: String = (row.name as String).to_upper()
			SkinDraw.text(self, title, label_at + Vector2(0.0, 10.0), label, 30 if selected else 22, Color(IVORY, alpha), 6.0 if selected else 3.0, 0.0, 5, Color(NIGHT, 0.85 * alpha))
			var status: String = "in coda" if row.queued else (row.status as String)
			SkinDraw.text(self, body, label_at + Vector2(0.0, 38.0), "%s  ·  %s" % [row.key, status], 22, Color(BRASS, alpha), 0.0, 0.0, 4, Color(NIGHT, 0.7 * alpha))
	# La lancetta delle ore, che indica la tecnica scelta.
	var hand: Vector2 = Vector2.from_angle(_hour_hand)
	var side: Vector2 = hand.orthogonal()
	var tip: Vector2 = _center + hand * radius * 0.86 * grow
	draw_colored_polygon(PackedVector2Array([_center - hand * 20.0 + side * 6.0, tip - hand * 18.0 + side * 9.0, tip, tip - hand * 18.0 - side * 9.0, _center - hand * 20.0 - side * 6.0]), Color(BRASS, grow))
	draw_circle(_center, 10.0, BRASS_DARK)
	# Sotto il quadrante: la tecnica indicata.
	if data.cursor < rows.size():
		var chosen: Dictionary = rows[data.cursor]
		var at: Vector2 = _center + Vector2(0.0, radius + 54.0)
		var reveal: float = part(_menu, 0.5, 0.5)
		SkinDraw.text(self, body, at, "%s  ·  %d Focus" % [chosen.element, int(chosen.cost)], 26, Color(BRASS, reveal), 1.0, 0.5, 4, Color(NIGHT, 0.7))
		SkinDraw.text(self, body, at + Vector2(0.0, 30.0), chosen.info, SkinDraw.fit(body, chosen.info, 23, DIAL * 2.6, 0.0, 14), Color(IVORY, 0.85 * reveal), 0.0, 0.5, 4, Color(NIGHT, 0.7))


# --- La mira: la lancetta dei minuti si allunga fino al punto mirato ------------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var target: Vector2 = _screen(aim.a)
	var a: float = ease_out(_aim)
	var reach: float = ease_out(_reach)
	var tip: Vector2 = _center.lerp(target, reach)
	var dir: Vector2 = (target - _center).normalized()
	var side: Vector2 = dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([_center + side * 5.0, tip - dir * 22.0 + side * 7.0, tip, tip - dir * 22.0 - side * 7.0, _center - side * 5.0]), Color(HAND_RED, a))
	# La gittata: un anello di minuti a terra.
	var range_ring: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 120)
	for k: int in range(0, range_ring.size(), 2):
		var next: int = mini(k + 1, range_ring.size() - 1)
		draw_line(range_ring[k], range_ring[next], Color(BRASS, 0.45 * a), 1.5, true)
	# L'area: un piccolo quadrante steso a terra, con le sue dodici tacche.
	if reach > 0.85:
		var radius: float = maxf(aim.radius, 1.0)
		var face: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 60)
		draw_colored_polygon(face, Color(aim.color, 0.15 * a))
		draw_polyline(face, Color(BRASS, a), 3.0, true)
		var inner: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius * 0.82, 60)
		for k: int in 12:
			draw_line(face[k * 5], inner[k * 5], Color(IVORY, a), 2.0, true)
		var spin: float = _clock * 2.0
		var hand_tip: Vector2 = _screen(aim.a + Vector2(cos(spin), sin(spin)) * radius * 0.7)
		draw_line(target, hand_tip, Color(HAND_RED, a), 2.0, true)
	# La targhetta d'ottone con il nome.
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var reveal: float = part(_aim, 0.4, 0.6)
	var plate: Rect2 = Rect2(Vector2(minf(target.x + 120.0, view.x - 560.0), maxf(target.y - 210.0, 110.0)), Vector2(520.0 * ease_out(reveal), 140.0))
	if plate.size.x > 10.0:
		draw_rect(Rect2(plate.position + Vector2(6, 6), plate.size), Color(0, 0, 0, 0.4))
		draw_rect(plate, Color(NIGHT, 0.92))
		draw_rect(plate, BRASS, false, 3.0)
		draw_rect(plate.grow(-6.0), Color(BRASS, 0.4), false, 1.0)
		for corner: Vector2 in [plate.position, Vector2(plate.end.x, plate.position.y), plate.end, Vector2(plate.position.x, plate.end.y)]:
			draw_circle(corner, 5.0, BRASS)
	if reveal > 0.95:
		var label: String = (aim.technique as String).to_upper()
		SkinDraw.text(self, title, plate.position + Vector2(plate.size.x * 0.5, 48.0), label, SkinDraw.fit(title, label, 32, plate.size.x - 40.0, 8.0), IVORY, 8.0, 0.5)
		SkinDraw.text(self, body, plate.position + Vector2(plate.size.x * 0.5, 84.0), aim.info, SkinDraw.fit(body, aim.info, 22, plate.size.x - 40.0, 0.0, 14), Color(IVORY, 0.85), 0.0, 0.5)
		SkinDraw.text(self, body, plate.position + Vector2(plate.size.x * 0.5, 120.0), "%s  ·  %d Focus  ·  clic: suona il rintocco" % [aim.element, int(aim.cost)], 21, BRASS, 0.0, 0.5)


# --- La coda: l'orologio da tasca ------------------------------------------------

# Un orologio da tasca con tante tacche quanti i posti della coda: quelle prese
# si accendono di rosso e suonano un rintocco (onde) quando arrivano.
func _pocket_watch(center: Vector2, radius: float, queue: Array, alpha: float, hand_turn: float) -> void:
	if alpha <= 0.01:
		return
	var places: int = data.get("queue_size", 3)
	draw_circle(center, radius, Color(NIGHT, 0.85 * alpha))
	draw_arc(center, radius, 0.0, TAU, 64, Color(BRASS, alpha), 5.0, true)
	draw_circle(center + Vector2(0.0, -radius - 12.0), 10.0, Color(BRASS, alpha))
	draw_arc(center + Vector2(0.0, -radius - 26.0), 12.0, 0.0, TAU, 24, Color(BRASS, alpha), 3.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	for k: int in places:
		var angle: float = -PI * 0.5 + TAU * k / places
		var at: Vector2 = center + Vector2.from_angle(angle) * radius * 0.68
		var lit: bool = k < queue.size()
		draw_circle(at, 16.0, Color(HAND_RED if lit else NIGHT, alpha))
		draw_arc(at, 16.0, 0.0, TAU, 24, Color(BRASS, alpha), 2.0, true)
		SkinDraw.text(self, title, at + Vector2(0.0, 6.0), ["I", "II", "III", "IV", "V", "VI"][k], 15, Color(IVORY, alpha), 0.0, 0.5)
		if _chimes[k] >= 0.0 and _chimes[k] < 0.9:
			var s: float = _chimes[k] / 0.9
			for w: int in 3:
				var ws: float = clampf(s * 1.5 - w * 0.2, 0.0, 1.0)
				draw_arc(at, 16.0 + ws * 90.0, 0.0, TAU, 32, Color(IVORY, (1.0 - ws) * 0.7 * alpha), 2.0, true)
	var hand: float = hand_turn if hand_turn >= 0.0 else -PI * 0.5 + TAU * float(queue.size()) / maxi(places, 1)
	draw_line(center, center + Vector2.from_angle(hand) * radius * 0.85, Color(BRASS, alpha), 3.0, true)
	draw_circle(center, 6.0, Color(BRASS, alpha))
	# Le righe della coda, a sinistra dell'orologio.
	for k: int in places:
		var y: float = center.y - 40.0 + k * 34.0
		var x: float = center.x - radius - 320.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			SkinDraw.text(self, title, Vector2(x, y), "%s  %s" % [["I", "II", "III", "IV", "V", "VI"][k], (entry.technique as String).to_upper()], 18, Color(IVORY, alpha), 3.0, 0.0, 4, Color(NIGHT, 0.8))
			SkinDraw.text(self, body, Vector2(x + 220.0, y), "%s · %d" % [entry.name, int(entry.cost)], 20, Color(BRASS, alpha), 0.0, 0.0, 4, Color(NIGHT, 0.8))


func _focus_gauge(view: Vector2, alpha: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var center: Vector2 = Vector2(view.x * 0.5, view.y - 34.0)
	var width: float = 360.0
	draw_line(center - Vector2(width * 0.5, 0.0), center + Vector2(width * 0.5, 0.0), Color(BRASS_DARK, alpha), 8.0)
	draw_line(center - Vector2(width * 0.5, 0.0), center - Vector2(width * 0.5, 0.0) + Vector2(width * share, 0.0), Color(BRASS, alpha), 8.0)
	for k: int in 11:
		var x: float = center.x - width * 0.5 + width * k / 10.0
		draw_line(Vector2(x, center.y - 10.0), Vector2(x, center.y - 4.0), Color(IVORY, 0.6 * alpha), 1.0)
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT, 600), center + Vector2(-width * 0.5 - 18.0, 7.0), "FOCUS", 18, Color(IVORY, alpha), 6.0, 1.0)
	SkinDraw.text(self, SkinDraw.font(TITLE_FONT, 600), center + Vector2(width * 0.5 + 18.0, 7.0), "%d" % int(data.focus), 20, Color(BRASS, alpha), 2.0)


# --- La presentazione: l'orologio da tasca diventa enorme e ogni ora si apre --------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(NIGHT, 0.96 * ease_out(part(p, 0.0, 0.15))))
	var sequence: Array = data.get("sequence", [])
	var count: int = sequence.size()
	var grow: float = ease_in_out(part(p, 0.0, 0.3))
	var fade: float = 1.0 - part(p, 0.88, 0.12)
	var center: Vector2 = Vector2(view.x - 190.0, view.y - 200.0).lerp(view * 0.5, grow)
	var radius: float = lerpf(90.0, 400.0, grow)
	# Le lancette ripartono, sempre più veloci.
	var spin: float = -PI * 0.5 + pow(part(p, 0.2, 0.8), 2.0) * TAU * 1.5
	_gear(center, radius * 1.25, 30, spin * 0.2, Color(BRASS, 0.2 * fade))
	draw_circle(center, radius, Color(NIGHT, fade))
	draw_arc(center, radius, 0.0, TAU, 128, Color(BRASS, fade), 8.0, true)
	draw_arc(center, radius * 0.95, 0.0, TAU, 128, Color(BRASS_DARK, fade), 3.0, true)
	for k: int in 60:
		var angle: float = TAU * k / 60.0
		draw_line(center + Vector2.from_angle(angle) * radius * 0.93, center + Vector2.from_angle(angle) * radius * (0.93 - (0.07 if k % 5 == 0 else 0.03)), Color(IVORY, 0.7 * fade), 2.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	for k: int in count:
		var entry: Dictionary = sequence[k]
		var angle: float = -PI * 0.5 + TAU * k / maxi(count, 1)
		var window: Vector2 = center + Vector2.from_angle(angle) * radius * 0.55
		var open: float = ease_out(part(p, 0.3 + k * 0.1, 0.25))
		var r: float = radius * 0.32 * open
		if r > 2.0:
			draw_circle(window, r, Color(entry.color.darkened(0.55), fade))
			draw_arc(window, r, 0.0, TAU, 48, Color(BRASS, fade), 4.0, true)
			SkinDraw.portrait(self, entry.sprite, window + Vector2(0.0, r * 0.75), r * 1.6, k % 2 == 0, entry.faces_right, Color(1, 1, 1, fade))
			var name_text: String = (entry.technique as String).to_upper()
			SkinDraw.text(self, title, window + Vector2(0.0, r + 34.0), name_text, SkinDraw.fit(title, name_text, 26, r * 3.0, 4.0), Color(IVORY, fade * open), 4.0, 0.5, 5, Color(NIGHT, 0.9))
			SkinDraw.text(self, body, window + Vector2(0.0, r + 60.0), entry.name, 22, Color(BRASS, fade * open), 0.0, 0.5, 4, Color(NIGHT, 0.9))
			SkinDraw.text(self, title, window + Vector2(0.0, -r - 12.0), ["I", "II", "III", "IV", "V", "VI"][k], 30, Color(HAND_RED, fade * open), 2.0, 0.5)
		# Il rintocco quando la lancetta arriva su quell'ora.
		if open > 0.0 and open < 1.0:
			draw_arc(window, r + 60.0 * open, 0.0, TAU, 48, Color(IVORY, (1.0 - open) * fade), 3.0, true)
	draw_line(center, center + Vector2.from_angle(spin) * radius * 0.85, Color(HAND_RED, fade), 4.0, true)
	draw_line(center, center + Vector2.from_angle(spin * 0.25) * radius * 0.55, Color(BRASS, fade), 8.0, true)
	draw_circle(center, 14.0, Color(BRASS, fade))
	var word: float = ease_out(part(p, 0.35, 0.3))
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 130.0), "IL TEMPO RIPARTE", 44, Color(IVORY, word * fade), 16.0, 0.5, 6, Color(NIGHT, 0.9))


# --- La raffica: ogni colpo è un rintocco ----------------------------------------

func _draw_burst(camera: Camera3D, view: Vector2) -> void:
	if not data.has("burst"):
		return
	var burst: Dictionary = data.burst
	var center: Vector2 = _screen(burst.from) + Vector2(0.0, -60.0)
	var charge: float = ease_out(_shot_age / 0.4)
	var leave: float = part(_strike_age, 0.2, 0.4) if _strike_age >= 0.0 else 0.0
	var alpha: float = charge * (1.0 - leave)
	# Un quadrante fantasma dietro chi lancia, la lancetta che va sull'ora del colpo.
	_dial(center, 170.0 * charge, alpha * 0.8, false)
	var shot: int = int(burst.shot)
	var angle: float = lerpf(-PI * 0.5, -PI * 0.5 + TAU * (shot + 1) / 12.0, charge)
	draw_line(center, center + Vector2.from_angle(angle) * 150.0 * charge, Color(BRASS, alpha), 6.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 700)
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 150.0), ["I", "II", "III", "IV", "V", "VI"][clampi(shot, 0, 5)], 70, Color(HAND_RED, alpha), 4.0, 0.5, 8, Color(NIGHT, 0.9))
	var label: String = (burst.technique as String).to_upper()
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 196.0), label, 30, Color(IVORY, alpha), 10.0, 0.5, 6, Color(NIGHT, 0.9))
	# Il rintocco: onde d'avorio dal punto colpito.
	if _strike_age >= 0.0 and _strike_age < 0.6:
		var s: float = _strike_age / 0.6
		var hit: Vector2 = _screen(burst.at)
		for w: int in 3:
			var ws: float = clampf(s * 1.4 - w * 0.18, 0.0, 1.0)
			draw_arc(hit, 30.0 + ws * 280.0, 0.0, TAU, 64, Color(IVORY if w != 1 else BRASS, (1.0 - ws) * 0.9), 3.0, true)

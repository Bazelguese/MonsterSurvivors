extends FocusSkin
## Direzione "Costellazione" (terzo giro, 2026-12-06: Davide ha scelto questa
## con qualcosa del Sigillo; testi più grandi, entrata più d'effetto,
## presentazione più spettacolare, raffica più legata alle stelle).
## Il tempo si ferma e il cielo scende sul campo come un sipario: blu notte,
## oro, luce di stelle. Sotto il mostro si disegna una carta del cielo dorata
## (il cerchio del Sigillo, nei colori del cielo) e le tecniche sono stelle in
## orbita, coi nomi in una colonna accanto. Scelta una stella, la carta del cielo
## vola sul punto mirato e diventa l'area, e la stella ci cade dentro.
## Confermata, la stella resta accesa sul campo e un filo d'oro la unisce alla
## precedente: la sequenza è una costellazione. Chiuso il Focus, la
## costellazione sale in cielo e ogni stella si apre in una nebulosa col suo
## mostro. Nella raffica una cometa corre lungo la costellazione fino alla stella
## del colpo, che esplode in una pioggia di stelle.

const TITLE_FONT: String = "res://art/fonts/cinzel/Cinzel-Variable.ttf"
const BODY_FONT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Variable.ttf"
const ITALIC_FONT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Italic-Variable.ttf"

const SKY: Color = Color(0.03, 0.05, 0.16)
const STAR: Color = Color(0.97, 0.96, 1.0)
const GOLD: Color = Color(0.95, 0.80, 0.47)
const GOLD_DIM: Color = Color(0.62, 0.50, 0.28)
## L'orbita delle stelle attorno al mostro (pixel) e quanto è schiacciata.
const ORBIT: float = 200.0
const ORBIT_SQUASH: float = 0.55
const SPREAD: float = 0.62
## La carta del cielo a terra (unità) e la scritta che le corre attorno.
const CHART: float = 1.7
const CHART_WORDS: String = "SVB · SIDERIBVS · TEMPVS · MANET · "
## La colonna dei nomi: distanza fra le righe (pixel).
const LINE: float = 84.0
## Quanto dura l'entrata (secondi veri).
const ENTRY: float = 1.3

var _open: float = 0.0
var _menu: float = 0.0
var _aim: float = 0.0
var _turn: float = 0.0
var _subject: Vector2 = Vector2.ZERO
var _chart_world: Vector2 = Vector2.ZERO
var _area_world: Vector2 = Vector2.ZERO
var _area_radius: float = CHART
var _entry_age: float = -1.0
var _current: int = -1
var _state: String = "idle"
var _fall: float = 0.0
var _fall_from: Vector2 = Vector2.ZERO
var _queue_count: int = 0
var _lit: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0, -1.0])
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
	_open = approach(_open, 1.0 if focus_like or state == "present" else 0.0, 3.2, delta)
	if data.current != _current:
		_current = data.current
		_menu = 0.0
	_menu = approach(_menu, 1.0 if state == "menu" and _entry_age > 0.5 else 0.0, 6.0 if state == "menu" else 12.0, delta)
	_turn = approach(_turn, -float(data.cursor) * SPREAD, 9.0, delta)
	var feet: Vector2 = _screen(data.subject_world)
	var target: Vector2 = feet + Vector2(0.0, -70.0)
	_subject = target if _subject == Vector2.ZERO else approach_v(_subject, target, 9.0, delta)
	_chart_world = data.subject_world if _chart_world == Vector2.ZERO else approach_v(_chart_world, data.subject_world, 9.0, delta)
	if state == "aim":
		if _state != "aim":
			_fall = 0.0
			_fall_from = _star_at(0.0)
			_area_world = _chart_world
			_area_radius = CHART
		var aim: Dictionary = data.aim
		_area_world = approach_v(_area_world, aim.a, 9.0, delta)
		_area_radius = approach(_area_radius, maxf(aim.radius, 1.0), 8.0, delta)
		_fall = minf(_fall + delta / 0.5, 1.0)
	_aim = approach(_aim, 1.0 if state == "aim" else 0.0, 8.0, delta)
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
		_sky(view, maxf(_open, 0.5 if state == "burst" else 0.0))
	if state != "present" and _open > 0.01:
		var chart: float = ease_out(part(_entry_age, 0.25, 0.8)) if _entry_age >= 0.0 else _open
		_chart(camera, _chart_world, CHART, chart, _clock * 0.12, 1.0 - _aim * 0.55, true)
		_constellation_on_field(data.get("queue", []), _open)
		if _menu > 0.01:
			_draw_menu(view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_draw_legend(view, _open)
		_draw_focus(view, _open)
		_draw_entry_title(view)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(view)


# --- Il cielo ------------------------------------------------------------------------

# Il cielo scende come un sipario: un velo blu notte il cui bordo scende dall'alto,
# le stelle che si accendono solo sopra il bordo, stelle cadenti.
func _sky(view: Vector2, amount: float) -> void:
	var drop: float = ease_out(amount)
	var edge: float = view.y * (1.15 * ease_in_out(part(_entry_age, 0.0, 0.9)) if _entry_age >= 0.0 else drop)
	var curtain: float = minf(edge, view.y)
	_veil(view, curtain, drop)
	if curtain < view.y:
		# Il bordo del sipario: una frangia di luce dorata.
		draw_line(Vector2(0.0, curtain), Vector2(view.x, curtain), Color(GOLD, 0.5 * drop), 2.0)
	for k: int in 300:
		var at: Vector2 = Vector2(SkinDraw.noise(k * 1.7), SkinDraw.noise(k * 3.9)) * view
		if at.y > edge:
			continue
		var twinkle: float = 0.55 + 0.45 * sin(_clock * (1.5 + SkinDraw.noise(k) * 3.0) + k)
		var big: float = 1.0 + 2.0 * pow(SkinDraw.noise(k * 7.3), 6.0)
		draw_circle(at, big, Color(STAR, 0.85 * twinkle * drop * (1.0 - at.y / view.y * 0.45)))
		if big > 2.2:
			draw_line(at - Vector2(big * 3.0, 0.0), at + Vector2(big * 3.0, 0.0), Color(STAR, 0.4 * twinkle * drop), 1.0)
			draw_line(at - Vector2(0.0, big * 3.0), at + Vector2(0.0, big * 3.0), Color(STAR, 0.4 * twinkle * drop), 1.0)
	# Stelle cadenti: tante durante l'entrata, poi ogni tanto.
	var count: int = 6 if _entry_age >= 0.0 and _entry_age < ENTRY else 2
	for k: int in count:
		var speed: float = 0.5 if count > 2 else 0.3
		var phase: float = fposmod(_clock * speed + k * 0.23, 1.0)
		if phase < 0.22:
			var s: float = phase / 0.22
			var seed: float = floor(_clock * speed + k * 0.23) + k * 7.0
			var from: Vector2 = Vector2((0.2 + 0.8 * SkinDraw.noise(seed)) * view.x, view.y * (0.05 + 0.3 * SkinDraw.noise(seed + 3.0)))
			var to: Vector2 = from + Vector2(-420.0, 220.0)
			draw_line(from.lerp(to, s), from.lerp(to, maxf(s - 0.35, 0.0)), Color(STAR, 0.8 * (1.0 - s) * drop), 2.5, true)
			draw_circle(from.lerp(to, s), 3.0, Color(STAR, (1.0 - s) * drop))
	# Fili d'oro al posto delle bande.
	draw_line(Vector2(view.x * 0.5 * (1.0 - drop), 70.0), Vector2(view.x * 0.5 * (1.0 + drop), 70.0), Color(GOLD, 0.6 * drop), 1.0)
	draw_line(Vector2(view.x * 0.5 * (1.0 - drop), view.y - 64.0), Vector2(view.x * 0.5 * (1.0 + drop), view.y - 64.0), Color(GOLD, 0.6 * drop), 1.0)


# Il velo del cielo fino al bordo del sipario, più fitto in alto, con un buco di
# luce attorno al mostro (resta lui il protagonista).
func _veil(view: Vector2, curtain: float, drop: float) -> void:
	var center: Vector2 = _subject if _subject != Vector2.ZERO else view * 0.5
	var radii: Array[float] = [0.0, 150.0, 340.0, 2600.0]
	var alphas: Array[float] = [0.08, 0.18, 0.8, 0.88]
	var steps: int = 48
	for r: int in radii.size() - 1:
		for k: int in steps:
			var a0: float = TAU * k / steps
			var a1: float = TAU * (k + 1) / steps
			var p: Array[Vector2] = [center + Vector2(cos(a0), sin(a0) * 0.7) * radii[r], center + Vector2(cos(a1), sin(a1) * 0.7) * radii[r],
					center + Vector2(cos(a1), sin(a1) * 0.7) * radii[r + 1], center + Vector2(cos(a0), sin(a0) * 0.7) * radii[r + 1]]
			var quad: PackedVector2Array = PackedVector2Array()
			var colors: PackedColorArray = PackedColorArray()
			for i: int in 4:
				var y: float = clampf(p[i].y, -10.0, curtain)
				quad.append(Vector2(p[i].x, y))
				var depth: float = 1.0 - clampf(y / view.y, 0.0, 1.0) * 0.35
				colors.append(Color(SKY, (alphas[r] if i < 2 else alphas[r + 1]) * drop * depth))
			# Solo i pezzi che hanno ancora un'area (sopra il bordo del sipario).
			var area: float = absf((quad[2] - quad[0]).cross(quad[3] - quad[1])) * 0.5
			if area > 2.0:
				draw_polygon(quad, colors)


# La parola dell'entrata, in basso, che arriva e se ne va.
func _draw_entry_title(view: Vector2) -> void:
	if _entry_age < 0.0 or _entry_age > ENTRY + 0.4:
		return
	var a: float = ease_out(part(_entry_age, 0.3, 0.35)) * (1.0 - part(_entry_age, ENTRY - 0.2, 0.5))
	if a <= 0.0:
		return
	var title: Font = SkinDraw.font(TITLE_FONT, 500)
	var center: Vector2 = Vector2(view.x * 0.5, view.y * 0.8)
	SkinDraw.text(self, title, center, "SOTTO LE STELLE", 58, Color(STAR, a), 26.0, 0.5, 8, Color(SKY, 0.8 * a))
	var line: float = ease_out(part(_entry_age, 0.45, 0.5))
	draw_line(center + Vector2(-360.0 * line, 26.0), center + Vector2(360.0 * line, 26.0), Color(GOLD, a), 1.5)
	SkinDraw.text(self, SkinDraw.font(ITALIC_FONT, 500), center + Vector2(0.0, 66.0), "il tempo si ferma", 32, Color(GOLD, a), 2.0, 0.5, 4, Color(SKY, 0.7 * a))


# --- La carta del cielo a terra (dal Sigillo) -------------------------------------

func _chart(camera: Camera3D, at: Vector2, radius: float, progress: float, spin: float, alpha: float, words: bool) -> void:
	if progress <= 0.01 or alpha <= 0.01:
		return
	var rings: Array = [[1.0, GOLD, 2.5], [0.9, GOLD_DIM, 1.5], [0.6, Color(STAR, 0.7), 1.2], [0.25, GOLD, 1.5]]
	for k: int in rings.size():
		var ring: Array = rings[k]
		var points: PackedVector2Array = SkinDraw.ground_arc(camera, at, radius * ring[0], spin * (1.0 if k % 2 == 0 else -1.4), progress)
		if points.size() > 1:
			draw_polyline(points, Color(ring[1], (ring[1] as Color).a * alpha), ring[2], true)
	# Tacche dei gradi e stelle segnate sulla carta.
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 72)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius * 0.94, 72)
	for k: int in int(72 * progress):
		var i: int = int(fposmod(k + spin * 11.0, 72.0))
		draw_line(outer[i], inner[i], Color(GOLD, alpha * (0.9 if k % 6 == 0 else 0.4)), 1.2, true)
	for k: int in int(8 * progress):
		var angle: float = TAU * k / 8.0 - spin * 0.7
		var p: Vector2 = camera.unproject_position(Vector3(at.x + cos(angle) * radius * 0.75, 0.02, at.y + sin(angle) * radius * 0.75))
		_star(p, 3.0 + (k % 3), GOLD, alpha * 0.9)
		var q: Vector2 = camera.unproject_position(Vector3(at.x + cos(angle + TAU / 8.0) * radius * 0.75, 0.02, at.y + sin(angle + TAU / 8.0) * radius * 0.75))
		if k % 2 == 0:
			draw_line(p, q, Color(GOLD, 0.35 * alpha), 1.0, true)
	if words:
		SkinDraw.ring_text(self, camera, at, radius * 1.12, spin * 0.5, CHART_WORDS, SkinDraw.font(TITLE_FONT, 500), 16, Color(GOLD, 0.75 * alpha * part(progress, 0.5, 0.5)))


# --- Stelle -------------------------------------------------------------------

func _star_at(angle: float) -> Vector2:
	return _subject + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * ORBIT * ease_out(_open)


func _star(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	if alpha <= 0.01 or radius < 0.6:
		return
	for k: int in 3:
		draw_circle(at, radius * (2.6 - k * 0.6), Color(color, 0.08 * alpha * (k + 1)))
	var long: float = radius * 2.2
	var thin: float = radius * 0.35
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -long), at + Vector2(thin, -thin), at + Vector2(long, 0), at + Vector2(thin, thin),
			at + Vector2(0, long), at + Vector2(-thin, thin), at + Vector2(-long, 0), at + Vector2(-thin, -thin)]), Color(STAR, alpha))
	draw_circle(at, radius * 0.45, Color(color.lerp(STAR, 0.6), alpha))


# --- Il menu: stelle in orbita, nomi in colonna -----------------------------------

func _draw_menu(view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	var italic: Font = SkinDraw.font(ITALIC_FONT, 500)
	var grow: float = ease_out(_menu)
	SkinDraw.ring(self, _subject, ORBIT * grow, Color(GOLD, 0.45 * grow), 1.2, 72, 5.0, _clock * 0.05, ORBIT_SQUASH)
	SkinDraw.ring(self, _subject, ORBIT * 1.12 * grow, Color(STAR, 0.18 * grow), 1.0, 24, 3.0, -_clock * 0.08, ORBIT_SQUASH)
	# La colonna, a destra dell'orbita.
	var column_x: float = clampf(_subject.x + ORBIT + 110.0, 0.0, view.x - 600.0)
	var top: float = clampf(_subject.y - (rows.size() - 1) * LINE * 0.5, 230.0, view.y - 420.0 - rows.size() * LINE)
	# Il nome del mostro e gli altri mostri come stelline.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	var typed: String = name_text.substr(0, int(ceil(name_text.length() * part(_menu, 0.0, 0.5))))
	SkinDraw.text(self, title, Vector2(column_x, top - 96.0), typed, 54, Color(STAR, grow), 20.0, 0.0, 8, Color(SKY, 0.8 * grow))
	SkinDraw.text(self, italic, Vector2(column_x + 4.0, top - 58.0), "costellazione di %s" % (current.get("element", "") as String).to_lower(), 30, Color(GOLD, grow), 1.0, 0.0, 4, Color(SKY, 0.7))
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = Vector2(column_x + 20.0 + m * 50.0, top - 150.0)
		var open: bool = m == data.current
		_star(c, 7.0 if open else 4.5, monsters[m].color, grow * (1.0 if monsters[m].can or open else 0.4))
		SkinDraw.text(self, body, c + Vector2(0.0, 36.0), str(m + 1), 20, Color(GOLD if open else Color(STAR, 0.5), grow), 0.0, 0.5)
		for q: int in int(monsters[m].queued):
			draw_circle(c + Vector2(-6.0 + q * 7.0, 48.0), 2.5, Color(GOLD, grow))
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var angle: float = k * SPREAD + _turn
		var at: Vector2 = _star_at(angle * grow)
		var selected: bool = k == data.cursor
		var alpha: float = grow * (1.0 if row.available else 0.45)
		_star(at, (10.0 if selected else 5.5) + (2.0 * sin(_clock * 3.0) if selected else 0.0), row.color, alpha)
		if row.queued:
			SkinDraw.ring(self, at, 18.0, Color(GOLD, alpha), 1.5)
		var label_y: float = top + k * LINE
		var dot: Vector2 = Vector2(column_x - 26.0, label_y - 12.0)
		var line: float = ease_out(part(_menu, 0.2 + k * 0.08, 0.35))
		var bend: Vector2 = Vector2(lerpf(at.x, dot.x, 0.55), dot.y)
		var path: PackedVector2Array = PackedVector2Array([at, bend, dot])
		_partial_path(path, line, Color(GOLD if selected else GOLD_DIM, (0.9 if selected else 0.5) * alpha), 2.0 if selected else 1.2)
		if line > 0.9:
			draw_circle(dot, 4.0, Color(GOLD if selected else GOLD_DIM, alpha))
			var label: String = (row.name as String).to_upper()
			var font_size: int = 40 if selected else 32
			SkinDraw.text(self, title, Vector2(column_x, label_y), label, SkinDraw.fit(title, label, font_size, 560.0, 8.0), Color(STAR, alpha), 8.0, 0.0, 6, Color(SKY, 0.85 * alpha))
			var status: String = "in coda" if row.queued else (row.status as String)
			SkinDraw.text(self, italic, Vector2(column_x + 2.0, label_y + 30.0), "%s  ·  %s" % [row.key, status], 26, Color(GOLD, alpha), 1.0, 0.0, 4, Color(SKY, 0.7 * alpha))
	# Sotto la colonna, la stella scelta descritta.
	if data.cursor < rows.size() and _menu > 0.6:
		var chosen: Dictionary = rows[data.cursor]
		var info_y: float = top + rows.size() * LINE + 10.0
		var reveal: float = part(_menu, 0.6, 0.4)
		draw_line(Vector2(column_x, info_y - 34.0), Vector2(column_x + 540.0 * reveal, info_y - 34.0), Color(GOLD, 0.6 * reveal), 1.0)
		SkinDraw.text(self, body, Vector2(column_x, info_y), "%s  ·  %d Focus" % [chosen.element, int(chosen.cost)], 30, Color(GOLD, reveal), 1.0, 0.0, 4, Color(SKY, 0.7))
		_wrapped(italic, chosen.info, Vector2(column_x, info_y + 36.0), 560.0, 28, Color(STAR, 0.9 * reveal))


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


func _wrapped(f: Font, value: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	var line: String = ""
	var y: float = at.y
	var lines: int = 0
	for word: String in value.split(" "):
		var next: String = word if line.is_empty() else line + " " + word
		if SkinDraw.text_width(f, next, font_size) > width and not line.is_empty():
			SkinDraw.text(self, f, Vector2(at.x, y), line, font_size, color, 0.0, 0.0, 4, Color(SKY, 0.7 * color.a))
			y += font_size * 1.1
			lines += 1
			line = word
			if lines >= 2:
				return
		else:
			line = next
	if not line.is_empty():
		SkinDraw.text(self, f, Vector2(at.x, y), line, font_size, color, 0.0, 0.0, 4, Color(SKY, 0.7 * color.a))


# --- La mira: la carta del cielo vola sul punto mirato, la stella ci cade ------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var a: float = ease_out(_aim)
	var target: Vector2 = _screen(_area_world)
	# La gittata: polvere di stelle a terra.
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 100)
	for k: int in range(0, reach.size(), 2):
		draw_circle(reach[k], 1.5 + SkinDraw.noise(k) * 1.5, Color(STAR, 0.5 * a))
	# L'area: la carta del cielo in volo, piena del colore dell'elemento.
	var fill: PackedVector2Array = SkinDraw.ground_circle(camera, _area_world, _area_radius, 48)
	draw_colored_polygon(fill, Color(aim.color, 0.14 * a))
	_chart(camera, _area_world, _area_radius, a, -_clock * 0.6, a, false)
	var ring: PackedVector2Array = SkinDraw.ground_circle(camera, _area_world, _area_radius * 1.02, 32)
	for k: int in ring.size() - 1:
		_star(ring[k], 2.5, aim.color, a * (0.6 + 0.4 * sin(_clock * 4.0 + k)))
	# La stella che cade ad arco.
	var t: float = ease_in_out(_fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -240.0)
	var at: Vector2 = _fall_from.lerp(top, t).lerp(top.lerp(target, t), t)
	for k: int in 10:
		var s: float = maxf(t - k * 0.025, 0.0)
		draw_circle(_fall_from.lerp(top, s).lerp(top.lerp(target, s), s), 7.0 - k * 0.6, Color(GOLD, (0.7 - k * 0.07) * a))
	_star(at, 12.0 + (3.0 * sin(_clock * 5.0) if _fall >= 1.0 else 0.0), aim.color, a)
	# Il nome, grande, su un filo d'oro.
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var italic: Font = SkinDraw.font(ITALIC_FONT, 500)
	var label_at: Vector2 = Vector2(minf(target.x + 160.0, view.x - 640.0), maxf(target.y - 200.0, 150.0))
	var reveal: float = part(_aim, 0.3, 0.7)
	draw_line(target, label_at + Vector2(-20.0, 26.0), Color(GOLD, 0.7 * reveal), 1.5, true)
	draw_line(label_at + Vector2(-20.0, 26.0), label_at + Vector2(-20.0 + 600.0 * reveal, 26.0), Color(GOLD, 0.7 * reveal), 1.5)
	var label: String = (aim.technique as String).to_upper()
	SkinDraw.text(self, title, label_at, label, SkinDraw.fit(title, label, 48, 600.0, 12.0), Color(STAR, reveal), 12.0, 0.0, 8, Color(SKY, 0.85 * reveal))
	_wrapped(italic, aim.info, label_at + Vector2(0.0, 66.0), 600.0, 30, Color(STAR, 0.9 * reveal))
	SkinDraw.text(self, SkinDraw.font(BODY_FONT, 600), label_at + Vector2(0.0, 136.0), "%s  ·  %d Focus  ·  clic per fissarla in cielo" % [aim.element, int(aim.cost)], 28, Color(GOLD, reveal), 1.0, 0.0, 4, Color(SKY, 0.7))


# --- La sequenza: la costellazione sul campo ----------------------------------------

func _constellation_on_field(queue: Array, alpha: float) -> void:
	var points: Array[Vector2] = []
	for entry: Dictionary in queue:
		points.append(_screen(entry.at, 0.4))
	for k: int in range(1, points.size()):
		var share: float = ease_out(part(_lit[k], 0.0, 0.6)) if _lit[k] >= 0.0 else 1.0
		draw_line(points[k - 1], points[k - 1].lerp(points[k], share), Color(GOLD, 0.85 * alpha), 2.5, true)
	for k: int in points.size():
		var flash: float = 1.0 - part(_lit[k], 0.0, 0.5) if _lit[k] >= 0.0 else 0.0
		if flash > 0.0:
			draw_arc(points[k], 20.0 + 80.0 * (1.0 - flash), 0.0, TAU, 40, Color(GOLD, flash * alpha), 2.0, true)
		_star(points[k], 8.0 + 12.0 * flash, (queue[k] as Dictionary).color, alpha)
		SkinDraw.text(self, SkinDraw.font(TITLE_FONT, 700), points[k] + Vector2(20.0, -18.0), _roman(k + 1), 28, Color(GOLD, alpha), 2.0, 0.0, 5, Color(SKY, 0.85))


# La legenda in alto a destra, come una carta del cielo.
func _draw_legend(view: Vector2, alpha: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var italic: Font = SkinDraw.font(ITALIC_FONT, 500)
	var x: float = 70.0
	var y: float = 130.0
	SkinDraw.text(self, title, Vector2(x, y), "COSTELLAZIONE", 26, Color(GOLD, alpha), 12.0, 0.0, 5, Color(SKY, 0.8))
	draw_line(Vector2(x, y + 14.0), Vector2(x + 440.0 * alpha, y + 14.0), Color(GOLD, 0.5 * alpha), 1.0)
	for k: int in places:
		var line_y: float = y + 56.0 + k * 44.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			_star(Vector2(x + 10.0, line_y - 9.0), 5.0, entry.color, alpha)
			SkinDraw.text(self, title, Vector2(x + 34.0, line_y), "%s  %s" % [_roman(k + 1), (entry.technique as String).to_upper()], 26, Color(STAR, alpha), 4.0, 0.0, 5, Color(SKY, 0.8))
			SkinDraw.text(self, italic, Vector2(x + 34.0, line_y + 22.0), "%s · %d Focus" % [entry.name, int(entry.cost)], 22, Color(GOLD, alpha), 0.0, 0.0, 4, Color(SKY, 0.8))
		else:
			draw_circle(Vector2(x + 10.0, line_y - 9.0), 2.5, Color(STAR, 0.3 * alpha))
			SkinDraw.text(self, title, Vector2(x + 34.0, line_y), _roman(k + 1), 24, Color(STAR, 0.3 * alpha), 3.0)


func _draw_focus(view: Vector2, alpha: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var center: Vector2 = Vector2(view.x * 0.5, view.y - 34.0)
	SkinDraw.ring(self, center, 22.0, Color(GOLD, 0.3 * alpha), 2.0)
	draw_arc(center, 22.0, -PI * 0.5, -PI * 0.5 + TAU * share, 48, Color(GOLD, alpha), 4.0, true)
	_star(center, 5.0, GOLD, alpha)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	SkinDraw.text(self, title, center + Vector2(40.0, 10.0), "%d" % int(data.focus), 28, Color(STAR, alpha), 2.0)
	SkinDraw.text(self, title, center + Vector2(-40.0, 9.0), "FOCUS", 22, Color(GOLD, alpha), 10.0, 1.0)


# --- La presentazione: la costellazione sale in cielo e si apre in nebulose ------------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(SKY, 0.96 * ease_out(part(p, 0.0, 0.15))))
	_sky(view, 1.0)
	var sequence: Array = data.get("sequence", [])
	var count: int = sequence.size()
	if count == 0:
		return
	var rise: float = ease_in_out(part(p, 0.0, 0.32))
	var fade: float = 1.0 - part(p, 0.9, 0.1)
	var spots: Array[Vector2] = []
	for k: int in count:
		var u: float = (k + 0.5) / count
		spots.append(Vector2(view.x * (0.1 + 0.8 * u), view.y * (0.46 - 0.1 * sin(u * PI * 1.3 + 0.3))))
	var now: Array[Vector2] = []
	for k: int in count:
		now.append(_screen((sequence[k] as Dictionary).at, 0.4).lerp(spots[k], rise))
	for k: int in range(1, count):
		var line: float = ease_out(part(p, 0.22 + k * 0.08, 0.2))
		draw_line(now[k - 1], now[k - 1].lerp(now[k], line), Color(GOLD, 0.9 * fade), 3.5, true)
		draw_line(now[k - 1], now[k - 1].lerp(now[k], line), Color(STAR, 0.5 * fade), 1.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var italic: Font = SkinDraw.font(ITALIC_FONT, 600)
	for k: int in count:
		var entry: Dictionary = sequence[k]
		var c: Vector2 = now[k]
		var bloom: float = ease_out(part(p, 0.3 + k * 0.1, 0.35))
		var color: Color = entry.color
		# La nebulosa: nuvole del colore dell'elemento, raggi che girano.
		for n: int in 7:
			var offset: Vector2 = Vector2.from_angle(TAU * n / 7.0 + k) * 60.0 * bloom
			draw_circle(c + offset, (120.0 + 40.0 * SkinDraw.noise(n + k * 3.0)) * bloom, Color(color.lerp(SKY, 0.3), 0.07 * fade))
		draw_circle(c, 150.0 * bloom, Color(color, 0.08 * fade))
		for r: int in 16:
			var angle: float = TAU * r / 16.0 + _clock * 0.25 * (1.0 if k % 2 == 0 else -1.0)
			var long: float = (180.0 if r % 2 == 0 else 110.0) * bloom
			draw_line(c + Vector2.from_angle(angle) * 30.0, c + Vector2.from_angle(angle) * long, Color(color.lerp(STAR, 0.6), 0.22 * fade * bloom), 2.0, true)
		# Polvere di stelle che gira attorno.
		for s: int in 18:
			var angle: float = TAU * s / 18.0 + _clock * (0.6 + SkinDraw.noise(s) * 0.6)
			var d: float = (140.0 + 40.0 * SkinDraw.noise(s * 2.0 + k)) * bloom
			draw_circle(c + Vector2(cos(angle), sin(angle) * 0.6) * d, 1.5 + SkinDraw.noise(s) * 1.5, Color(STAR, 0.8 * fade * bloom))
		SkinDraw.portrait(self, entry.sprite, c + Vector2(0.0, 150.0 * bloom), 330.0 * bloom, k % 2 == 0, entry.faces_right, Color(1, 1, 1, fade * bloom), Color(STAR, 0.55 * bloom * fade), 0.05)
		_star(c + Vector2(0.0, -170.0 * bloom), 12.0, color, fade * bloom)
		if bloom > 0.4:
			var name_text: String = (entry.technique as String).to_upper()
			SkinDraw.text(self, title, c + Vector2(0.0, 212.0), name_text, SkinDraw.fit(title, name_text, 48, view.x / count - 30.0, 10.0), Color(STAR, fade * bloom), 10.0, 0.5, 8, Color(SKY, 0.85))
			SkinDraw.text(self, italic, c + Vector2(0.0, 252.0), "%s  ·  %s" % [entry.name, entry.element], 32, Color(GOLD, fade * bloom), 1.0, 0.5, 5, Color(SKY, 0.85))
		SkinDraw.text(self, title, c + Vector2(-150.0 * bloom, -140.0 * bloom), _roman(k + 1), 40, Color(GOLD, fade * bloom), 2.0, 0.5, 6, Color(SKY, 0.85))
	var word: float = ease_out(part(p, 0.4, 0.3))
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 160.0), "LA COSTELLAZIONE SI COMPIE", 54, Color(STAR, word * fade), 20.0, 0.5, 8, Color(SKY, 0.85))
	draw_line(Vector2(view.x * 0.5 - 520.0 * word, 186.0), Vector2(view.x * 0.5 + 520.0 * word, 186.0), Color(GOLD, word * fade), 1.5)
	# Alla fine, un lampo d'oro che riporta sul campo.
	var flash: float = part(p, 0.86, 0.08) * (1.0 - part(p, 0.94, 0.06))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, view), Color(GOLD.lerp(STAR, 0.5), 0.6 * flash))


# --- La raffica: una cometa lungo la costellazione, la stella che esplode --------------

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
			draw_line(points[k - 1], points[k], Color(GOLD, 0.6 if done_line else 0.3), 2.0 if done_line else 1.2, true)
		var done: bool = k < current or (k == current and _strike_age > 0.3)
		_star(points[k], 3.0 if done else 7.0, (sequence[k] as Dictionary).color, 0.45 if done else 0.95)
	if current >= points.size():
		return
	var target: Vector2 = points[current]
	var color: Color = burst.color
	# La cometa: parte dalla stella prima (o da chi lancia, per la prima) e arriva.
	var from: Vector2 = points[current - 1] if current > 0 else _screen(burst.from, 0.6)
	var run: float = ease_in_out(_shot_age / 0.45)
	if _strike_age < 0.0:
		for k: int in 14:
			var s: float = maxf(run - k * 0.03, 0.0)
			draw_circle(from.lerp(target, s), 9.0 - k * 0.6, Color(color.lerp(STAR, 0.5), (0.9 - k * 0.06)))
		_star(from.lerp(target, run), 10.0, color, 1.0)
	_star(target, 9.0 + 16.0 * run, color, 1.0)
	# Il colpo: lampo, croce di luce, pioggia di stelle, anelli.
	if _strike_age >= 0.0 and _strike_age < 0.7:
		var s: float = _strike_age / 0.7
		if s < 0.15:
			draw_rect(Rect2(Vector2.ZERO, view), Color(STAR, 0.35 * (1.0 - s / 0.15)))
		var flare: float = 320.0 * ease_out(s) * (1.0 - s)
		draw_line(target - Vector2(flare, 0.0), target + Vector2(flare, 0.0), Color(STAR, 0.9 * (1.0 - s)), 3.0, true)
		draw_line(target - Vector2(0.0, flare * 0.6), target + Vector2(0.0, flare * 0.6), Color(STAR, 0.9 * (1.0 - s)), 3.0, true)
		for r: int in 28:
			var angle: float = TAU * r / 28.0 + SkinDraw.noise(r) * 0.3
			var d: float = (40.0 + 300.0 * SkinDraw.noise(r * 3.0 + 1.0)) * ease_out(s)
			_star(target + Vector2(cos(angle), sin(angle) * 0.7) * d + Vector2(0.0, 60.0 * s * s), 3.5 * (1.0 - s), color, 1.0 - s)
		for w: int in 2:
			draw_arc(target, 30.0 + (220.0 + w * 80.0) * ease_out(s), 0.0, TAU, 64, Color(GOLD if w == 0 else STAR, (1.0 - s) * 0.9), 2.5, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var slide: float = ease_out(part(_shot_age, 0.0, 0.3))
	var leave: float = part(_strike_age, 0.35, 0.3) if _strike_age >= 0.0 else 0.0
	var label: String = "%s  ·  %s" % [_roman(current + 1), (burst.technique as String).to_upper()]
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 150.0 - (1.0 - slide) * 40.0), label, 48, Color(STAR, slide * (1.0 - leave)), 14.0, 0.5, 8, Color(SKY, 0.85))
	draw_line(Vector2(view.x * 0.5 - 300.0 * slide, 172.0), Vector2(view.x * 0.5 + 300.0 * slide, 172.0), Color(GOLD, slide * (1.0 - leave)), 1.5)


func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V", "VI"][clampi(n, 0, 6)]

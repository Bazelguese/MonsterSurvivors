extends FocusSkin
## Direzione "Costellazione" (secondo giro, 2026-12-05). Il tempo si ferma e il
## cielo scende sul campo: blu notte, oro, luce di stelle; scritte sottili e
## larghe. Le tecniche sono stelle in orbita attorno al mostro: l'orbita gira
## per portare davanti quella scelta. Scelta la stella, cade sul punto mirato e
## l'area diventa un anello di stelle. Confermata, la stella resta accesa sul
## campo e un filo d'oro la unisce alla precedente: la sequenza si disegna come
## una costellazione. Chiuso il Focus, la costellazione sale in cielo e in ogni
## stella compare il mostro; nella raffica ogni stella si accende ed esplode.

const TITLE_FONT: String = "res://art/fonts/cinzel/Cinzel-Variable.ttf"
const BODY_FONT: String = "res://art/fonts/cormorantgaramond/CormorantGaramond-Variable.ttf"

const SKY: Color = Color(0.03, 0.05, 0.16)
const STAR: Color = Color(0.97, 0.96, 1.0)
const GOLD: Color = Color(0.93, 0.78, 0.45)
const MIST: Color = Color(0.45, 0.55, 0.95)
## Raggio dell'orbita delle stelle attorno al mostro (pixel) e quanto è schiacciata.
const ORBIT: float = 190.0
const ORBIT_SQUASH: float = 0.55
## Di quanto sono separate in angolo le stelle sull'orbita.
const SPREAD: float = 0.62

var _open: float = 0.0
var _menu: float = 0.0
var _aim: float = 0.0
var _turn: float = 0.0  # rotazione dell'orbita: porta davanti la stella scelta
var _subject: Vector2 = Vector2.ZERO  # il mostro sullo schermo (centro dell'orbita)
var _current: int = -1
var _state: String = "idle"
var _fall: float = 0.0  # la stella che cade sul punto mirato (0-1)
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
	_open = approach(_open, 1.0 if focus_like or state == "present" else 0.0, 5.0, delta)
	if data.current != _current:
		_current = data.current
		_menu = 0.0
	_menu = approach(_menu, 1.0 if state == "menu" else 0.0, 6.0 if state == "menu" else 12.0, delta)
	_turn = approach(_turn, -float(data.cursor) * SPREAD, 9.0, delta)
	var feet: Vector2 = _screen(data.subject_world)
	var target: Vector2 = feet + Vector2(0.0, -70.0)
	_subject = target if _subject == Vector2.ZERO else approach_v(_subject, target, 9.0, delta)
	if state == "aim":
		if _state != "aim":
			_fall = 0.0
			_fall_from = _star_at(0.0)
		_fall = minf(_fall + delta / 0.45, 1.0)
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
		_sky(view, maxf(_open, 0.45 if state == "burst" else 0.0))
	if state != "present" and _open > 0.01:
		_constellation_on_field(camera, data.get("queue", []), _open)
		_astrolabe(_subject, _open)
		if _menu > 0.01:
			_draw_orbit(view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_draw_list(view, _open)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(camera, view)


# --- Il cielo ----------------------------------------------------------------------

# Il cielo scende dall'alto: un velo blu notte, le stelle che si accendono a
# ondate dall'alto in basso, qualche stella cadente.
func _sky(view: Vector2, amount: float) -> void:
	var drop: float = ease_out(amount)
	var top: Color = Color(SKY, 0.82 * drop)
	var bottom: Color = Color(SKY, 0.25 * drop)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(view.x, 0.0), Vector2(view.x, view.y), Vector2(0.0, view.y)]),
			PackedColorArray([top, top, bottom, bottom]))
	for k: int in 240:
		var at: Vector2 = Vector2(SkinDraw.noise(k * 1.7), SkinDraw.noise(k * 3.9)) * view
		var arrive: float = part(drop, at.y / view.y * 0.6, 0.4)
		if arrive <= 0.0:
			continue
		var twinkle: float = 0.55 + 0.45 * sin(_clock * (1.5 + SkinDraw.noise(k) * 3.0) + k)
		var big: float = 1.0 + 1.6 * pow(SkinDraw.noise(k * 7.3), 6.0)
		draw_circle(at, big, Color(STAR, 0.8 * twinkle * arrive * (1.0 - at.y / view.y * 0.5)))
	for k: int in 3:
		var phase: float = fposmod(_clock * 0.35 + k * 0.37, 1.0)
		if phase < 0.18:
			var s: float = phase / 0.18
			var from: Vector2 = Vector2(SkinDraw.noise(k * 5.0 + floor(_clock * 0.35 + k * 0.37)) * view.x, view.y * 0.1)
			var to: Vector2 = from + Vector2(-260.0, 140.0)
			draw_line(from.lerp(to, s), from.lerp(to, maxf(s - 0.3, 0.0)), Color(STAR, 0.7 * (1.0 - s) * drop), 2.0, true)
	# Un filo d'oro sottile in alto e in basso al posto delle bande.
	draw_line(Vector2(view.x * 0.5 * (1.0 - drop), 70.0), Vector2(view.x * 0.5 * (1.0 + drop), 70.0), Color(GOLD, 0.6 * drop), 1.0)
	draw_line(Vector2(view.x * 0.5 * (1.0 - drop), view.y - 64.0), Vector2(view.x * 0.5 * (1.0 + drop), view.y - 64.0), Color(GOLD, 0.6 * drop), 1.0)


# Un astrolabio attorno al mostro: anelli sottili con le tacche dei gradi.
func _astrolabe(center: Vector2, amount: float) -> void:
	var a: float = ease_out(amount)
	SkinDraw.ring(self, center, ORBIT * a, Color(GOLD, 0.55 * a), 1.2, 72, 5.0, _clock * 0.05, ORBIT_SQUASH)
	SkinDraw.ring(self, center, ORBIT * 0.78 * a, Color(GOLD, 0.25 * a), 1.0, 0, 0.0, 0.0, ORBIT_SQUASH)
	SkinDraw.ring(self, center, ORBIT * 1.12 * a, Color(STAR, 0.2 * a), 1.0, 24, 3.0, -_clock * 0.08, ORBIT_SQUASH)


# Dove sta sull'orbita la stella k (angolo 0 = davanti, a destra del mostro).
func _star_at(angle: float) -> Vector2:
	return _subject + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * ORBIT * ease_out(_open)


# Una stella a quattro punte con l'alone del suo colore.
func _star(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	for k: int in 3:
		draw_circle(at, radius * (2.6 - k * 0.6), Color(color, 0.08 * alpha * (k + 1)))
	var long: float = radius * 2.2
	var thin: float = radius * 0.35
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -long), at + Vector2(thin, -thin), at + Vector2(long, 0), at + Vector2(thin, thin),
			at + Vector2(0, long), at + Vector2(-thin, thin), at + Vector2(-long, 0), at + Vector2(-thin, -thin)]), Color(STAR, alpha))
	draw_circle(at, radius * 0.45, Color(color.lerp(STAR, 0.6), alpha))


# --- Il menu: le stelle in orbita ------------------------------------------------

func _draw_orbit(view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var title: Font = SkinDraw.font(TITLE_FONT, 500)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var grow: float = ease_out(_menu)
	# Il nome del mostro, in alto a destra dell'orbita, che si accende lettera per lettera.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	var name_at: Vector2 = _subject + Vector2(ORBIT * 0.5, -ORBIT * ORBIT_SQUASH - 70.0)
	var typed: String = name_text.substr(0, int(ceil(name_text.length() * part(_menu, 0.0, 0.6))))
	SkinDraw.text(self, title, name_at, typed, 40, Color(STAR, grow), 18.0, 0.0, 6, Color(SKY, 0.8 * grow))
	SkinDraw.text(self, body, name_at + Vector2(4.0, 30.0), "costellazione di %s" % (current.get("element", "") as String).to_lower(), 24, Color(GOLD, grow), 2.0)
	# Gli altri mostri: piccole stelle in alto, quella aperta più grande.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = name_at + Vector2(10.0 + m * 40.0, -60.0)
		_star(c, 5.0 if m == data.current else 3.5, monsters[m].color, grow * (1.0 if monsters[m].can or m == data.current else 0.4))
		for q: int in int(monsters[m].queued):
			draw_circle(c + Vector2(-6.0 + q * 6.0, 16.0), 2.0, GOLD)
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var angle: float = k * SPREAD + _turn
		var at: Vector2 = _star_at(angle * grow)
		var front: float = clampf(1.0 - absf(angle) / 1.2, 0.0, 1.0)
		var selected: bool = k == data.cursor
		var alpha: float = grow * (1.0 if row.available else 0.4)
		_star(at, (9.0 if selected else 5.0) + 2.0 * sin(_clock * 3.0 + k) * (1.0 if selected else 0.0), row.color, alpha)
		if row.queued:
			SkinDraw.ring(self, at, 16.0, Color(GOLD, alpha), 1.5)
		# Il nome, a destra della stella, unito da un filo che si allunga.
		var label_at: Vector2 = Vector2(maxf(at.x + 60.0, _subject.x + ORBIT + 40.0), at.y)
		var line: float = ease_out(part(_menu, 0.2 + k * 0.1, 0.4))
		draw_line(at + Vector2(14.0, 0.0), at.lerp(label_at, line) + Vector2(-8.0, 0.0), Color(GOLD, 0.6 * alpha), 1.0, true)
		if line > 0.9:
			var label: String = (row.name as String).to_upper()
			var font_size: int = 30 if selected else 22
			SkinDraw.text(self, title, label_at + Vector2(0.0, 10.0), label, font_size, Color(STAR if selected else Color(STAR, 0.7), alpha * (0.6 + 0.4 * front)), 8.0 if selected else 5.0, 0.0, 5, Color(SKY, 0.8 * alpha))
			var status: String = "in coda" if row.queued else (row.status as String)
			SkinDraw.text(self, body, label_at + Vector2(2.0, 36.0), "%s  ·  %s" % [row.key, status], 20, Color(GOLD, alpha * 0.9), 1.0, 0.0, 4, Color(SKY, 0.6 * alpha))
	# Sotto l'orbita: la stella scelta descritta in corsivo.
	if data.cursor < rows.size() and _menu > 0.6:
		var chosen: Dictionary = rows[data.cursor]
		var info_at: Vector2 = _subject + Vector2(-ORBIT, ORBIT * ORBIT_SQUASH + 90.0)
		var info_alpha: float = part(_menu, 0.6, 0.4)
		draw_line(info_at + Vector2(0.0, -30.0), info_at + Vector2(ORBIT * 2.0 * info_alpha, -30.0), Color(GOLD, 0.5 * info_alpha), 1.0)
		SkinDraw.text(self, body, info_at, "%s  ·  %d Focus" % [chosen.element, int(chosen.cost)], 24, Color(GOLD, info_alpha), 1.0, 0.0, 4, Color(SKY, 0.7))
		SkinDraw.text(self, body, info_at + Vector2(0.0, 28.0), chosen.info, SkinDraw.fit(body, chosen.info, 22, ORBIT * 2.6, 0.0, 14), Color(STAR, 0.85 * info_alpha), 0.0, 0.0, 4, Color(SKY, 0.7))


# --- La mira: la stella cade sul punto mirato ---------------------------------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var a: float = ease_out(_aim)
	var target: Vector2 = _screen(aim.a)
	# La stella che cade ad arco, con la scia.
	var t: float = ease_in_out(_fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -220.0)
	var at: Vector2 = _fall_from.lerp(top, t).lerp(top.lerp(target, t), t)
	if _fall < 1.0:
		for k: int in 8:
			var s: float = maxf(t - k * 0.03, 0.0)
			var p: Vector2 = _fall_from.lerp(top, s).lerp(top.lerp(target, s), s)
			draw_circle(p, 6.0 - k * 0.6, Color(GOLD, 0.6 - k * 0.07))
	_star(at, 10.0, aim.color, a)
	# La gittata: un anello di polvere di stelle.
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 90)
	for k: int in reach.size():
		if k % 2 == 0:
			draw_circle(reach[k], 1.5 + SkinDraw.noise(k) * 1.5, Color(STAR, 0.45 * a))
	# L'area: anello di stelle che si accende quando la stella arriva.
	if _fall >= 0.95:
		var radius: float = maxf(aim.radius, 1.0)
		var ring: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 40)
		var fill: PackedVector2Array = SkinDraw.ground_circle(camera, aim.a, radius, 48)
		draw_colored_polygon(fill, Color(aim.color, 0.12 * a))
		for k: int in ring.size() - 1:
			var tw: float = 0.6 + 0.4 * sin(_clock * 4.0 + k)
			_star(ring[k], 2.5, aim.color, a * tw)
			if k % 4 == 0:
				draw_line(ring[k], ring[k + 1], Color(GOLD, 0.4 * a), 1.0, true)
		_star(target, 12.0 + 2.0 * sin(_clock * 5.0), aim.color, a)
	# Il nome, sottile, accanto: niente riquadro, solo un filo d'oro.
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var label_at: Vector2 = Vector2(minf(target.x + 140.0, view.x - 560.0), maxf(target.y - 170.0, 130.0))
	var reveal: float = part(_aim, 0.3, 0.7)
	draw_line(target, label_at + Vector2(-16.0, 20.0), Color(GOLD, 0.6 * reveal), 1.0, true)
	draw_line(label_at + Vector2(-16.0, 20.0), label_at + Vector2(-16.0 + 520.0 * reveal, 20.0), Color(GOLD, 0.6 * reveal), 1.0)
	SkinDraw.text(self, title, label_at, (aim.technique as String).to_upper(), 36, Color(STAR, reveal), 10.0, 0.0, 6, Color(SKY, 0.8 * reveal))
	SkinDraw.text(self, body, label_at + Vector2(0.0, 52.0), aim.info, SkinDraw.fit(body, aim.info, 24, 520.0, 0.0, 14), Color(STAR, 0.85 * reveal), 0.0, 0.0, 4, Color(SKY, 0.7))
	SkinDraw.text(self, body, label_at + Vector2(0.0, 82.0), "%s  ·  %d Focus  ·  clic per fissarla in cielo" % [aim.element, int(aim.cost)], 22, Color(GOLD, reveal), 1.0, 0.0, 4, Color(SKY, 0.7))


# --- La sequenza: la costellazione sul campo -----------------------------------------

# Le stelle già in coda restano accese dove sono state mirate, unite da fili
# d'oro che si disegnano quando arriva la successiva.
func _constellation_on_field(camera: Camera3D, queue: Array, alpha: float) -> void:
	var points: Array[Vector2] = []
	for entry: Dictionary in queue:
		points.append(_screen(entry.at, 0.4))
	for k: int in range(1, points.size()):
		var draw_share: float = ease_out(part(_lit[k], 0.0, 0.5)) if _lit[k] >= 0.0 else 1.0
		draw_line(points[k - 1], points[k - 1].lerp(points[k], draw_share), Color(GOLD, 0.8 * alpha), 2.0, true)
	for k: int in points.size():
		var flash: float = 1.0 - part(_lit[k], 0.0, 0.4) if _lit[k] >= 0.0 else 0.0
		_star(points[k], 7.0 + 10.0 * flash, (queue[k] as Dictionary).color, alpha)
		SkinDraw.text(self, SkinDraw.font(TITLE_FONT, 600), points[k] + Vector2(16.0, -14.0), _roman(k + 1), 22, Color(GOLD, alpha), 2.0, 0.0, 4, Color(SKY, 0.8))


# L'elenco in alto a destra, come la legenda di una carta del cielo.
func _draw_list(view: Vector2, alpha: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 500)
	var x: float = view.x - 420.0
	var y: float = 120.0
	SkinDraw.text(self, title, Vector2(x, y), "COSTELLAZIONE", 20, Color(GOLD, alpha), 10.0)
	for k: int in places:
		var line_y: float = y + 40.0 + k * 34.0
		if k < queue.size():
			var entry: Dictionary = queue[k]
			_star(Vector2(x + 8.0, line_y - 7.0), 4.0, entry.color, alpha)
			SkinDraw.text(self, title, Vector2(x + 26.0, line_y), "%s  %s" % [_roman(k + 1), (entry.technique as String).to_upper()], 18, Color(STAR, alpha), 3.0)
			SkinDraw.text(self, body, Vector2(x + 290.0, line_y), "%s · %d" % [entry.name, int(entry.cost)], 18, Color(GOLD, alpha), 0.0)
		else:
			draw_circle(Vector2(x + 8.0, line_y - 7.0), 2.0, Color(STAR, 0.3 * alpha))
			SkinDraw.text(self, title, Vector2(x + 26.0, line_y), _roman(k + 1), 18, Color(STAR, 0.3 * alpha), 3.0)
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var bar: Vector2 = Vector2(view.x * 0.5, view.y - 40.0)
	SkinDraw.ring(self, bar, 18.0, Color(GOLD, 0.3 * alpha), 2.0)
	draw_arc(bar, 18.0, -PI * 0.5, -PI * 0.5 + TAU * share, 40, Color(GOLD, alpha), 3.0, true)
	SkinDraw.text(self, title, bar + Vector2(34.0, 8.0), "%d" % int(data.focus), 22, Color(STAR, alpha), 2.0)
	SkinDraw.text(self, title, bar + Vector2(-34.0, 8.0), "FOCUS", 18, Color(GOLD, alpha), 8.0, 1.0)


# --- La presentazione: la costellazione sale in cielo -------------------------------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(SKY, 0.95 * ease_out(part(p, 0.0, 0.2))))
	_sky(view, 1.0)
	var sequence: Array = data.get("sequence", [])
	var count: int = sequence.size()
	if count == 0:
		return
	var rise: float = ease_in_out(part(p, 0.0, 0.4))
	var fade: float = 1.0 - part(p, 0.88, 0.12)
	# Dove arrivano le stelle: una curva che attraversa lo schermo.
	var spots: Array[Vector2] = []
	for k: int in count:
		var u: float = (k + 0.5) / count
		spots.append(Vector2(view.x * (0.12 + 0.76 * u), view.y * (0.5 - 0.12 * sin(u * PI * 1.3 + 0.3))))
	var from: Array[Vector2] = []
	for entry: Dictionary in sequence:
		from.append(_screen(entry.at, 0.4))
	var now: Array[Vector2] = []
	for k: int in count:
		now.append(from[k].lerp(spots[k], rise))
	# I fili che si accendono uno dopo l'altro.
	for k: int in range(1, count):
		var line: float = ease_out(part(p, 0.3 + k * 0.08, 0.2))
		draw_line(now[k - 1], now[k - 1].lerp(now[k], line), Color(GOLD, 0.9 * fade), 3.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var body: Font = SkinDraw.font(BODY_FONT, 600)
	for k: int in count:
		var entry: Dictionary = sequence[k]
		var c: Vector2 = now[k]
		var bloom: float = ease_out(part(p, 0.35 + k * 0.08, 0.3))
		# Raggi di luce e il mostro dentro la stella.
		for r: int in 12:
			var angle: float = TAU * r / 12.0 + _clock * 0.2
			draw_line(c, c + Vector2.from_angle(angle) * (90.0 + 50.0 * (r % 2)) * bloom, Color(entry.color.lerp(STAR, 0.5), 0.25 * fade * bloom), 2.0, true)
		draw_circle(c, 120.0 * bloom, Color(entry.color, 0.12 * bloom * fade))
		SkinDraw.portrait(self, entry.sprite, c + Vector2(0.0, 110.0 * bloom), 230.0 * bloom, k % 2 == 0, entry.faces_right, Color(1, 1, 1, fade * bloom), Color(STAR, 0.5 * bloom * fade))
		_star(c + Vector2(0.0, -130.0 * bloom), 10.0, entry.color, fade)
		if bloom > 0.3:
			var name_text: String = (entry.technique as String).to_upper()
			SkinDraw.text(self, title, c + Vector2(0.0, 160.0), name_text, SkinDraw.fit(title, name_text, 34, view.x / count - 40.0, 8.0), Color(STAR, fade * bloom), 8.0, 0.5, 6, Color(SKY, 0.8))
			SkinDraw.text(self, body, c + Vector2(0.0, 194.0), "%s  ·  %s" % [entry.name, entry.element], 26, Color(GOLD, fade * bloom), 1.0, 0.5, 4, Color(SKY, 0.8))
		SkinDraw.text(self, title, c + Vector2(-110.0, -110.0), _roman(k + 1), 28, Color(GOLD, fade * bloom), 2.0)
	var word: float = ease_out(part(p, 0.4, 0.35))
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 150.0), "LA COSTELLAZIONE SI COMPIE", 40, Color(STAR, word * fade), 14.0, 0.5, 6, Color(SKY, 0.8))


# --- La raffica: la stella di ogni colpo si accende ed esplode -----------------------

func _draw_burst(camera: Camera3D, view: Vector2) -> void:
	if not data.has("burst"):
		return
	var burst: Dictionary = data.burst
	var sequence: Array = data.get("sequence", [])
	# Le stelle della costellazione restano sul campo; quelle già lanciate spente.
	for k: int in sequence.size():
		var p: Vector2 = _screen((sequence[k] as Dictionary).at, 0.4)
		if k > 0:
			draw_line(_screen((sequence[k - 1] as Dictionary).at, 0.4), p, Color(GOLD, 0.35), 1.5, true)
		var done: bool = k < int(burst.shot) or (k == int(burst.shot) and _strike_age > 0.3)
		_star(p, 6.0 if not done else 3.0, (sequence[k] as Dictionary).color, 0.4 if done else 0.9)
	var current: int = int(burst.shot)
	if current < sequence.size():
		var target: Vector2 = _screen((sequence[current] as Dictionary).at, 0.4)
		var from: Vector2 = _screen(burst.from, 0.6)
		var charge: float = ease_out(_shot_age / 0.45)
		draw_line(from, from.lerp(target, charge), Color(GOLD, 0.8), 2.0, true)
		_star(target, 8.0 + 14.0 * charge, burst.color, 1.0)
		if _strike_age >= 0.0 and _strike_age < 0.6:
			var s: float = _strike_age / 0.6
			for r: int in 16:
				var angle: float = TAU * r / 16.0
				var d: float = 30.0 + 220.0 * ease_out(s)
				_star(target + Vector2.from_angle(angle) * d, 3.0 * (1.0 - s), burst.color, 1.0 - s)
			draw_arc(target, 40.0 + 200.0 * ease_out(s), 0.0, TAU, 48, Color(GOLD, 1.0 - s), 2.0, true)
	var title: Font = SkinDraw.font(TITLE_FONT, 600)
	var slide: float = ease_out(part(_shot_age, 0.0, 0.3))
	var leave: float = part(_strike_age, 0.3, 0.3) if _strike_age >= 0.0 else 0.0
	var label: String = "%s  %s" % [_roman(current + 1), (burst.technique as String).to_upper()]
	SkinDraw.text(self, title, Vector2(view.x * 0.5, 140.0 + (1.0 - slide) * -40.0), label, 40, Color(STAR, slide * (1.0 - leave)), 12.0, 0.5, 6, Color(SKY, 0.8))


func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V", "VI"][clampi(n, 0, 6)]

extends FocusSkin
## Direzione "urbana" della Costellazione nel Sigillo (2026-12-06: Davide la
## voleva coi colori più accesi, i riquadri non più scuri, il colore
## dell'elemento del mostro e uno stile più urban o comunque più
## caratteristico). La struttura resta quella della fusione: stelle in orbita
## attorno al mostro, la stella che cade sul punto mirato, la sequenza come
## costellazione sul campo, la cometa nella raffica. Cambia la veste, in tre
## modi da confrontare (look):
##   0 Strada: vernice spray che cola, adesivi, carta strappata col nastro,
##     scritte da graffito con il contorno bianco e nero.
##   1 Fumetto: contorni neri spessi, retini, ombre piene, esplosioni a stella,
##     scritte da fumetto.
##   2 Elettrico: bande diagonali, luce al neon attorno ai bordi, scritte in
##     corsivo veloce.
## La scena attorno si scurisce ancora (Davide: "solo i riquadri" non devono
## essere scuri); i riquadri sono del colore dell'elemento.

enum Look { STREET, COMIC, ELECTRIC }

@export var look: Look = Look.STREET

const RAJDHANI: String = "res://art/fonts/rajdhani/Rajdhani-Bold.ttf"
const MARKER: String = "res://art/fonts/permanentmarker/PermanentMarker-Regular.ttf"
const BANGERS: String = "res://art/fonts/bangers/Bangers-Regular.ttf"
const TEKO: String = "res://art/fonts/teko/Teko-Variable.ttf"

const WHITE: Color = Color(0.99, 0.98, 0.95)
const BLACK: Color = Color(0.05, 0.05, 0.07)
const VOID: Color = Color(0.03, 0.03, 0.05)
const PAPER: Color = Color(0.98, 0.96, 0.9)
const COMIC_PAPER: Color = Color(1.0, 0.97, 0.82)

const ORBIT: float = 190.0
const ORBIT_SQUASH: float = 0.55
const SPREAD: float = 0.62
const CIRCLE: float = 1.6
const BAR_WIDTH: float = 460.0
const ROW: float = 66.0
const ENTRY: float = 1.1

static var _italics: Dictionary = {}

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
var _shot: int = -1
var _shot_age: float = 0.0
var _strike_age: float = -1.0
var _was_strike: bool = false
var _accent: Color = Color(1.0, 0.3, 0.25)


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
	_menu = approach(_menu, 1.0 if state == "menu" and _entry_age > 0.45 else 0.0, 7.0 if state == "menu" else 14.0, delta)
	_turn = approach(_turn, -float(data.cursor) * SPREAD, 10.0, delta)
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
	# Il colore guida: il mostro scelto, la tecnica mirata, il colpo in corso.
	var goal: Color = _accent
	if state == "aim" and data.has("aim"):
		goal = _vivid(data.aim.color)
	elif state == "burst" and data.has("burst"):
		goal = _vivid(data.burst.color)
	elif not _monster(data.current).is_empty():
		goal = _vivid(_monster(data.current).color)
	_accent = _accent.lerp(goal, 1.0 - exp(-10.0 * delta))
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
		var draw_in: float = ease_out(part(_entry_age, 0.2, 0.6)) if _entry_age >= 0.0 else _open
		_circle(camera, _circle_world, CIRCLE, draw_in, _clock * 0.3, 1.0 - _aim * 0.6, _accent)
		_constellation(data.get("queue", []), _open)
		if _menu > 0.01:
			_draw_menu(view)
		if _aim > 0.01 and data.has("aim"):
			_draw_aim(camera, view)
		_draw_sequence(view, _open)
		_draw_focus(view, _open)
		_draw_entry(view)
	if state == "present":
		_draw_present(view, data.present)
	if state == "burst":
		_draw_burst(view)


# --- Colori e caratteri -------------------------------------------------------------

## Il colore dell'elemento, più acceso (il metallo, grigio, diventa acciaio chiaro).
static func _vivid(c: Color) -> Color:
	if c.s < 0.2:
		return Color(0.74, 0.84, 0.96)
	return Color.from_hsv(c.h, clampf(maxf(c.s, 0.55), 0.0, 1.0), 1.0)


## L'inchiostro che si legge sopra un fondo: nero sui colori chiari, bianco sugli altri.
static func _ink_on(fill: Color) -> Color:
	return BLACK if fill.get_luminance() > 0.62 else WHITE


func _title_font() -> Font:
	match look:
		Look.STREET:
			return SkinDraw.font(MARKER)
		Look.COMIC:
			return SkinDraw.font(BANGERS)
	return _italic(TEKO, 700)


func _body_font() -> Font:
	match look:
		Look.STREET:
			return SkinDraw.font(MARKER)
		Look.COMIC:
			return SkinDraw.font(BANGERS)
	return _italic(TEKO, 600)


func _small_font() -> Font:
	return SkinDraw.font(RAJDHANI)


## Un carattere inclinato in avanti (corsivo finto), col peso dato.
static func _italic(path: String, weight: int) -> Font:
	var key: String = "%s@%d" % [path, weight]
	if _italics.has(key):
		return _italics[key]
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(path) as Font
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	variation.variation_transform = Transform2D(Vector2(1.0, 0.22), Vector2(0.0, 1.0), Vector2.ZERO)
	_italics[key] = variation
	return variation


## Lettere una per una: solo il contorno (outline > 0) o solo il riempimento.
func _letters(f: Font, at: Vector2, value: String, font_size: int, tracking: float, align: float, color: Color, outline: int = 0) -> float:
	var width: float = SkinDraw.text_width(f, value, font_size, tracking)
	var x: float = at.x - width * align
	for k: int in value.length():
		var letter: String = value[k]
		if outline > 0:
			draw_string_outline(f, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, color)
		else:
			draw_string(f, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		x += f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + tracking
	return width


## Una scritta grande con l'effetto della veste. fill: colore delle lettere;
## accent: il colore dell'elemento (contorno del graffito, luce del neon).
func _say(at: Vector2, value: String, font_size: int, fill: Color, accent: Color, align: float = 0.0, tracking: float = 2.0, alpha: float = 1.0) -> float:
	if alpha <= 0.01 or value.is_empty():
		return 0.0
	var f: Font = _title_font()
	var width: float = 0.0
	match look:
		Look.STREET:
			var thick: int = maxi(int(font_size * 0.22), 6)
			_letters(f, at + Vector2(5.0, 6.0), value, font_size, tracking, align, Color(BLACK, alpha), thick + 6)
			_letters(f, at, value, font_size, tracking, align, Color(BLACK, alpha), thick + 6)
			_letters(f, at, value, font_size, tracking, align, Color(WHITE, alpha), thick)
			width = _letters(f, at, value, font_size, tracking, align, Color(fill, alpha))
		Look.COMIC:
			var thick: int = maxi(int(font_size * 0.16), 5)
			var drop: Vector2 = Vector2(font_size * 0.07, font_size * 0.08)
			_letters(f, at + drop, value, font_size, tracking, align, Color(BLACK, alpha), thick)
			_letters(f, at + drop, value, font_size, tracking, align, Color(BLACK, alpha))
			_letters(f, at, value, font_size, tracking, align, Color(BLACK, alpha), thick)
			width = _letters(f, at, value, font_size, tracking, align, Color(fill, alpha))
		Look.ELECTRIC:
			_letters(f, at, value, font_size, tracking, align, Color(accent, 0.14 * alpha), maxi(int(font_size * 0.3), 10))
			_letters(f, at, value, font_size, tracking, align, Color(accent, 0.35 * alpha), maxi(int(font_size * 0.14), 5))
			width = _letters(f, at, value, font_size, tracking, align, Color(fill, alpha))
	return width


## Testo semplice (scritte piccole: descrizioni, numeri).
func _write(at: Vector2, value: String, font_size: int, color: Color, align: float = 0.0, tracking: float = 1.0, f: Font = null) -> float:
	return SkinDraw.text(self, f if f != null else _small_font(), at, value, font_size, color, tracking, align)


# --- Forme della veste ---------------------------------------------------------------

## La sagoma di un riquadro: spigoli frastagliati (Strada), appena inclinato
## (Fumetto), parallelogramma deciso (Elettrico).
func _shape(rect: Rect2, seed: float) -> PackedVector2Array:
	match look:
		Look.COMIC:
			return SkinDraw.slant_rect(rect, rect.size.y * 0.12)
		Look.ELECTRIC:
			return SkinDraw.slant_rect(rect, minf(rect.size.y * 0.35, 80.0))
	var points: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var steps: int = maxi(int(a.distance_to(b) / 26.0), 1)
		var normal: Vector2 = (b - a).orthogonal().normalized()
		for k: int in steps:
			var u: float = float(k) / steps
			var wobble: float = 0.0 if k == 0 else (SkinDraw.noise(seed + side * 31.0 + k * 1.3) - 0.5) * 5.0
			points.append(a.lerp(b, u) + normal * wobble)
	return points


func _outline(shape: PackedVector2Array, color: Color, width: float) -> void:
	var edge: PackedVector2Array = shape.duplicate()
	edge.append(shape[0])
	draw_polyline(edge, color, width, true)


## Un riquadro colorato nella veste; strong = scelto (più acceso, bordo più marcato).
func _panel(rect: Rect2, fill: Color, seed: float, strong: bool = false, alpha: float = 1.0) -> PackedVector2Array:
	var shape: PackedVector2Array = _shape(rect, seed)
	if rect.size.x < 4.0 or alpha <= 0.01:
		return shape
	match look:
		Look.STREET:
			# Spruzzi attorno, la vernice, le colature sotto.
			for k: int in 26:
				var u: float = SkinDraw.noise(seed + k * 2.7)
				var edge_point: Vector2 = Vector2(rect.position.x + rect.size.x * u, rect.position.y if k % 2 == 0 else rect.end.y)
				var off: Vector2 = Vector2((SkinDraw.noise(seed + k * 5.1) - 0.5) * 12.0, (SkinDraw.noise(seed + k * 7.3) - 0.5) * 18.0)
				draw_circle(edge_point + off, 1.0 + SkinDraw.noise(seed + k) * 2.2, Color(fill, 0.45 * alpha))
			draw_colored_polygon(shape, Color(fill, alpha))
			for k: int in 3 if rect.size.y > 30.0 else 1:
				var x: float = rect.position.x + rect.size.x * (0.15 + 0.7 * SkinDraw.noise(seed + k * 9.7))
				var length: float = (8.0 + 26.0 * SkinDraw.noise(seed + k * 4.4)) * minf(rect.size.y / 50.0, 1.4)
				draw_rect(Rect2(Vector2(x - 2.5, rect.end.y - 2.0), Vector2(5.0, length)), Color(fill, alpha))
				draw_circle(Vector2(x, rect.end.y - 2.0 + length), 3.6, Color(fill, alpha))
			if strong:
				_outline(shape, Color(BLACK, alpha), 4.0)
				draw_line(rect.position + Vector2(10.0, 6.0), Vector2(rect.end.x - 14.0, rect.position.y + 6.0), Color(WHITE, 0.6 * alpha), 3.0, true)
		Look.COMIC:
			var shadow: PackedVector2Array = shape.duplicate()
			for k: int in shadow.size():
				shadow[k] += Vector2(8.0, 8.0)
			draw_colored_polygon(shadow, Color(BLACK, alpha))
			draw_colored_polygon(shape, Color(fill, alpha))
			var dots: Rect2 = Rect2(Vector2(rect.position.x + rect.size.x * 0.55, rect.position.y + 6.0), Vector2(rect.size.x * 0.4, rect.size.y - 10.0))
			SkinDraw.halftone(self, dots, 9.0, Color(fill.lightened(0.45) if fill.get_luminance() < 0.8 else fill.darkened(0.15), alpha), 1.0)
			_outline(shape, Color(BLACK, alpha), 5.0 if strong else 3.5)
		Look.ELECTRIC:
			var colors: PackedColorArray = PackedColorArray()
			for k: int in shape.size():
				colors.append(Color(fill.lightened(0.25) if k < 2 else fill.darkened(0.1), alpha))
			_outline(shape, Color(fill, 0.12 * alpha), 22.0)
			_outline(shape, Color(fill, 0.25 * alpha), 10.0)
			draw_polygon(shape, colors)
			_outline(shape, Color(WHITE if strong else fill.lightened(0.5), alpha), 3.0 if strong else 1.5)
			# Righe veloci dentro.
			for k: int in 3:
				var y: float = rect.position.y + rect.size.y * (0.25 + 0.25 * k)
				var x: float = rect.position.x + rect.size.x * (0.6 + 0.12 * k)
				draw_line(Vector2(x, y), Vector2(x + rect.size.x * 0.2, y), Color(WHITE, 0.25 * alpha), 2.0)
	return shape


## Un foglietto chiaro per le scritte piccole (descrizioni): carta col nastro
## (Strada), didascalia da fumetto, barra bianca col filo colorato (Elettrico).
func _note(rect: Rect2, accent: Color, seed: float, alpha: float = 1.0) -> void:
	if rect.size.x < 4.0 or alpha <= 0.01:
		return
	match look:
		Look.STREET:
			draw_colored_polygon(_shape(rect.grow(2.0), seed + 3.0), Color(BLACK, 0.35 * alpha))
			draw_colored_polygon(_shape(rect, seed), Color(PAPER, alpha))
			for side: int in 2:
				var at: Vector2 = Vector2(rect.position.x + 18.0 if side == 0 else rect.end.x - 18.0, rect.position.y)
				draw_set_transform(at, -0.5 if side == 0 else 0.5, Vector2.ONE)
				draw_rect(Rect2(Vector2(-28.0, -9.0), Vector2(56.0, 18.0)), Color(0.95, 0.9, 0.7, 0.75 * alpha))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Look.COMIC:
			draw_rect(Rect2(rect.position + Vector2(6.0, 6.0), rect.size), Color(BLACK, alpha))
			draw_rect(rect, Color(COMIC_PAPER, alpha))
			draw_rect(rect, Color(BLACK, alpha), false, 3.0)
		Look.ELECTRIC:
			var shape: PackedVector2Array = SkinDraw.slant_rect(rect, rect.size.y * 0.2)
			draw_colored_polygon(shape, Color(WHITE, 0.95 * alpha))
			draw_line(shape[3], shape[0], Color(accent, alpha), 6.0, true)


## Una linea della costellazione.
func _link(a: Vector2, b: Vector2, color: Color, width: float, alpha: float = 1.0) -> void:
	if alpha <= 0.01 or a.distance_to(b) < 0.5:
		return
	match look:
		Look.STREET:
			draw_line(a, b, Color(color, 0.14 * alpha), width * 4.5, true)
			draw_line(a, b, Color(color, 0.35 * alpha), width * 2.2, true)
			draw_line(a, b, Color(color, alpha), width, true)
		Look.COMIC:
			draw_line(a, b, Color(BLACK, alpha), width + 5.0, true)
			draw_line(a, b, Color(color, alpha), width, true)
		Look.ELECTRIC:
			draw_line(a, b, Color(color, 0.12 * alpha), width * 6.0, true)
			draw_line(a, b, Color(color, 0.35 * alpha), width * 2.5, true)
			draw_line(a, b, Color(color.lightened(0.6), alpha), width, true)


func _trace(points: PackedVector2Array, color: Color, width: float, alpha: float = 1.0) -> void:
	if points.size() < 2 or alpha <= 0.01:
		return
	match look:
		Look.STREET:
			draw_polyline(points, Color(color, 0.14 * alpha), width * 4.5, true)
			draw_polyline(points, Color(color, 0.35 * alpha), width * 2.2, true)
			draw_polyline(points, Color(color, alpha), width, true)
		Look.COMIC:
			draw_polyline(points, Color(BLACK, alpha), width + 5.0, true)
			draw_polyline(points, Color(color, alpha), width, true)
		Look.ELECTRIC:
			draw_polyline(points, Color(color, 0.12 * alpha), width * 6.0, true)
			draw_polyline(points, Color(color, 0.35 * alpha), width * 2.5, true)
			draw_polyline(points, Color(color.lightened(0.6), alpha), width, true)


## Una stella: una X spruzzata (Strada), una stella a cinque punte col
## contorno (Fumetto), un lampo a quattro punte che brilla (Elettrico).
func _star(at: Vector2, radius: float, color: Color, alpha: float, selected: bool = false) -> void:
	if alpha <= 0.01 or radius < 0.6:
		return
	var r: float = radius * (1.5 if selected else 1.0)
	match look:
		Look.STREET:
			for k: int in 2:
				var d: Vector2 = Vector2(r * 1.6, r * 1.6 * (1.0 if k == 0 else -1.0))
				draw_line(at - d, at + d, Color(color, 0.25 * alpha), r * 1.1, true)
				draw_line(at - d, at + d, Color(color, alpha), maxf(r * 0.45, 2.0), true)
			if selected:
				draw_arc(at, r * 2.6, 0.0, TAU, 32, Color(WHITE, 0.3 * alpha), r * 0.9, true)
				draw_arc(at, r * 2.6, 0.0, TAU, 32, Color(WHITE, alpha), 2.5, true)
		Look.COMIC:
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in 10:
				var angle: float = -PI * 0.5 + PI * k / 5.0
				points.append(at + Vector2.from_angle(angle) * (r * 1.9 if k % 2 == 0 else r * 0.85))
			draw_colored_polygon(points, Color(color, alpha))
			_outline(points, Color(BLACK, alpha), 3.0)
			if selected:
				draw_arc(at, r * 2.8, 0.0, TAU, 32, Color(BLACK, alpha), 6.0, true)
				draw_arc(at, r * 2.8, 0.0, TAU, 32, Color(WHITE, alpha), 3.0, true)
		Look.ELECTRIC:
			draw_circle(at, r * 3.0, Color(color, 0.12 * alpha))
			draw_circle(at, r * 1.7, Color(color, 0.3 * alpha))
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in 8:
				var angle: float = PI * k / 4.0
				points.append(at + Vector2.from_angle(angle) * (r * 2.4 if k % 2 == 0 else r * 0.5))
			draw_colored_polygon(points, Color(WHITE, alpha))
			if selected:
				draw_arc(at, r * 2.9, 0.0, TAU, 32, Color(color.lightened(0.4), alpha), 2.5, true)


# --- La scena: si scurisce attorno, luce sul mostro ----------------------------------

func _night(view: Vector2, amount: float) -> void:
	var a: float = ease_out(amount)
	var center: Vector2 = _subject if _subject != Vector2.ZERO else view * 0.5
	var radii: Array[float] = [0.0, 160.0, 360.0, 2400.0]
	var alphas: Array[float] = [0.04, 0.1, 0.62, 0.72]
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
	# Le bande: nere, con una striscia del colore dell'elemento.
	draw_rect(Rect2(0.0, 0.0, view.x, 80.0 * a), VOID)
	draw_rect(Rect2(0.0, view.y - 72.0 * a, view.x, 72.0 * a), VOID)
	match look:
		Look.STREET:
			_panel(Rect2(0.0, 80.0 * a - 6.0, view.x * a, 8.0), _accent, 4.0)
		Look.COMIC:
			draw_rect(Rect2(0.0, 80.0 * a - 2.0, view.x * a, 8.0), _accent)
			draw_line(Vector2(0.0, 80.0 * a + 6.0), Vector2(view.x * a, 80.0 * a + 6.0), BLACK, 3.0)
		Look.ELECTRIC:
			_link(Vector2(0.0, 80.0 * a), Vector2(view.x * a, 80.0 * a), _accent, 2.0)
			_link(Vector2(view.x * (1.0 - a), view.y - 72.0 * a), Vector2(view.x, view.y - 72.0 * a), _accent, 1.5, 0.7)


# --- L'entrata: la parola FOCUS nella veste --------------------------------------------

func _draw_entry(view: Vector2) -> void:
	if _entry_age < 0.0 or _entry_age > ENTRY + 0.3:
		return
	var t: float = _entry_age
	var leave: float = part(t, ENTRY - 0.25, 0.35)
	var a: float = 1.0 - leave
	if a <= 0.0:
		return
	var center: Vector2 = Vector2(view.x * 0.5, view.y - 190.0)
	match look:
		Look.STREET:
			# Il graffito si spruzza lettera per lettera e cola.
			var word: String = "FOCUS"
			var shown: int = int(ceil(word.length() * ease_out(part(t, 0.05, 0.45))))
			draw_set_transform(center, -0.07, Vector2.ONE)
			_panel(Rect2(Vector2(-330.0, -40.0), Vector2(660.0 * ease_out(part(t, 0.0, 0.3)), 70.0)), _accent.darkened(0.15), 11.0, false, 0.7 * a)
			_say(Vector2(0.0, 30.0), word.substr(0, shown), 120, _accent, _accent, 0.5, 6.0, a)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Look.COMIC:
			# Un'esplosione a stella che rimbalza, con FOCUS! dentro.
			var pop: float = ease_out(part(t, 0.0, 0.18))
			var settle: float = 1.0 + 0.18 * sin(part(t, 0.18, 0.3) * PI) * (1.0 - part(t, 0.18, 0.3))
			var scale_now: float = (0.2 + 0.8 * pop) * settle
			draw_set_transform(center, -0.05, Vector2(scale_now, scale_now))
			var burst: PackedVector2Array = PackedVector2Array()
			for k: int in 28:
				var angle: float = TAU * k / 28.0
				var reach: float = (330.0 if k % 2 == 0 else 220.0) * (0.92 + 0.16 * SkinDraw.noise(k * 3.3))
				burst.append(Vector2(cos(angle) * reach, sin(angle) * reach * 0.42))
			var shadow: PackedVector2Array = burst.duplicate()
			for k: int in shadow.size():
				shadow[k] += Vector2(12.0, 12.0)
			draw_colored_polygon(shadow, Color(BLACK, a))
			draw_colored_polygon(burst, Color(_accent, a))
			SkinDraw.halftone(self, Rect2(Vector2(40.0, -70.0), Vector2(240.0, 140.0)), 12.0, Color(_accent.lightened(0.4), a), 1.0)
			_outline(burst, Color(BLACK, a), 6.0)
			_say(Vector2(0.0, 40.0), "FOCUS!", 120, WHITE, _accent, 0.5, 4.0, a)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Look.ELECTRIC:
			# Una banda diagonale attraversa lo schermo; FOCUS ci corre dentro.
			var sweep: float = ease_out(part(t, 0.0, 0.3))
			var x: float = lerpf(-view.x, 0.0, sweep) + view.x * ease_in_out(leave)
			var band: Rect2 = Rect2(Vector2(x - 100.0, center.y - 80.0), Vector2(view.x + 200.0, 130.0))
			_panel(band, _accent, 2.0, true, a)
			for k: int in 8:
				var y: float = center.y - 120.0 + SkinDraw.noise(k * 4.1) * 210.0
				var x0: float = fposmod(SkinDraw.noise(k * 1.9) * view.x + t * 3200.0, view.x + 600.0) - 300.0
				draw_line(Vector2(x0, y), Vector2(x0 + 260.0, y), Color(WHITE, 0.7 * a), 2.0)
			_say(Vector2(view.x * 0.5 + x * 0.3, center.y + 36.0), "FOCUS", 150, _ink_on(_accent), _accent, 0.5, 18.0, a)


# --- Il cerchio a terra ------------------------------------------------------------------

func _circle(camera: Camera3D, at: Vector2, radius: float, progress: float, spin: float, alpha: float, color: Color) -> void:
	if progress <= 0.01 or alpha <= 0.01:
		return
	var rings: Array = [[1.0, WHITE, 2.5], [0.86, color, 4.0], [0.5, color.lightened(0.3), 1.5]]
	for k: int in rings.size():
		var ring: Array = rings[k]
		var points: PackedVector2Array = SkinDraw.ground_arc(camera, at, radius * ring[0], spin * (1.0 if k % 2 == 0 else -1.3), progress)
		_trace(points, ring[1], ring[2], alpha)
	var outer: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius, 48)
	var inner: PackedVector2Array = SkinDraw.ground_circle(camera, at, radius * 0.92, 48)
	for k: int in int(48 * progress):
		if k % 4 == 0:
			var i: int = int(fposmod(k + spin * 8.0, 48.0))
			draw_line(outer[i], inner[i], Color(WHITE, alpha * 0.8), 2.5, true)


func _star_at(angle: float) -> Vector2:
	return _subject + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * ORBIT * ease_out(_open)


# --- Il menu: stelle in orbita, riquadri colorati ----------------------------------------

func _draw_menu(view: Vector2) -> void:
	var rows: Array = data.get("rows", [])
	var grow: float = ease_out(_menu)
	SkinDraw.ring(self, _subject, ORBIT * grow, Color(_accent, 0.4 * grow), 1.5, 0, 0.0, 0.0, ORBIT_SQUASH)
	var x0: float = clampf(_subject.x + ORBIT + 120.0, 0.0, view.x - BAR_WIDTH - 60.0)
	var top: float = clampf(_subject.y - rows.size() * ROW * 0.5, 250.0, view.y - 400.0)
	# Nome del mostro (grande, nella veste) ed elemento in un'etichetta.
	var current: Dictionary = _monster(data.current)
	var name_text: String = (current.get("name", "") as String).to_upper()
	var shown: String = name_text.substr(0, int(ceil(name_text.length() * part(_menu, 0.0, 0.45))))
	_say(Vector2(x0, top - 64.0), shown, 52 if look != Look.ELECTRIC else 64, WHITE if look != Look.STREET else _accent, _accent, 0.0, 3.0)
	var tag: String = (current.get("element", "") as String).to_upper()
	var tag_in: float = ease_out(part(_menu, 0.3, 0.3))
	var tag_w: float = SkinDraw.text_width(_small_font(), tag, 20, 4.0) + 26.0
	var tag_rect: Rect2 = Rect2(Vector2(x0 + 4.0, top - 50.0), Vector2(tag_w * tag_in, 28.0))
	_panel(tag_rect, _accent, 21.0)
	if tag_in > 0.9:
		_write(tag_rect.position + Vector2(13.0, 21.0), tag, 20, _ink_on(_accent), 0.0, 4.0)
	# I tre mostri come stelline col loro colore.
	var monsters: Array = data.get("monsters", [])
	for m: int in monsters.size():
		var c: Vector2 = Vector2(x0 + BAR_WIDTH - (monsters.size() - 1 - m) * 50.0, top - 40.0)
		var mine: bool = m == data.current
		_star(c, 6.0 if mine else 4.5, _vivid(monsters[m].color), grow * (1.0 if monsters[m].can or mine else 0.4), mine)
		_write(c + Vector2(0.0, 32.0), str(m + 1), 16, Color(WHITE, 0.8 * grow), 0.5)
		for q: int in int(monsters[m].queued):
			draw_rect(Rect2(c + Vector2(-8.0 + q * 9.0, 40.0), Vector2(6.0, 4.0)), _accent)
	for k: int in rows.size():
		var row: Dictionary = rows[k]
		var selected: bool = k == data.cursor
		var tint: Color = _vivid(row.color)
		var angle: float = k * SPREAD + _turn
		var star: Vector2 = _star_at(angle * grow)
		var alpha: float = grow * (1.0 if row.available else 0.45)
		_star(star, 6.0 if selected else 4.5, tint, alpha, selected)
		var y: float = top + k * ROW + ROW * 0.5
		var spoke: float = ease_out(part(_menu * 1.6, k * 0.15, 0.45))
		var bar: float = ease_out(part(_menu * 1.6, 0.3 + k * 0.15, 0.5))
		var path: PackedVector2Array = _partial(PackedVector2Array([star, Vector2(lerpf(star.x, x0 - 14.0, 0.5), y), Vector2(x0 - 14.0, y)]), spoke)
		_trace(path, tint if selected else WHITE, 3.0 if selected else 1.5, 0.9 if selected else 0.4)
		if bar <= 0.01:
			continue
		var reach: float = BAR_WIDTH + (24.0 if selected else 0.0)
		var rect: Rect2 = Rect2(Vector2(x0 + (12.0 if selected else 0.0), y - (ROW - 14.0) * 0.5), Vector2(reach * bar, ROW - 14.0))
		var fill: Color = tint if selected else _dim(tint)
		if not row.available:
			fill = Color(0.55, 0.55, 0.58)
		_panel(rect, fill, 40.0 + k * 7.0, selected)
		if bar < 0.95:
			continue
		var ink: Color = _ink_on(fill)
		_key(Vector2(rect.position.x + 30.0, rect.position.y + rect.size.y * 0.5), row.key, fill, selected)
		var label: String = (row.name as String).to_upper()
		var body: Font = _body_font()
		var label_size: int = SkinDraw.fit(body, label, 32 if look != Look.ELECTRIC else 40, rect.size.x - 220.0, 2.0)
		var base_y: float = rect.position.y + rect.size.y * 0.5 + label_size * (0.36 if look != Look.ELECTRIC else 0.3)
		SkinDraw.text(self, body, Vector2(rect.position.x + 64.0, base_y), label, label_size, ink, 2.0)
		var status: String = "IN CODA" if row.queued else (row.status as String).to_upper()
		if look == Look.COMIC:
			SkinDraw.text(self, _small_font(), Vector2(rect.end.x - 26.0, rect.position.y + rect.size.y * 0.5 + 7.0), status, 19, WHITE, 2.0, 1.0, 6, BLACK)
		else:
			_write(Vector2(rect.end.x - 22.0, rect.position.y + rect.size.y * 0.5 + 7.0), status, 19, ink, 1.0, 2.0)
	if data.cursor < rows.size():
		var chosen: Dictionary = rows[data.cursor]
		var info_top: float = top + rows.size() * ROW + 18.0
		var note_in: float = ease_out(part(_menu, 0.55, 0.4))
		var note: Rect2 = Rect2(Vector2(x0, info_top), Vector2((BAR_WIDTH + 40.0) * note_in, 78.0))
		_note(note, _vivid(chosen.color), 77.0)
		if note_in > 0.9:
			var ink_note: Color = BLACK
			_write(note.position + Vector2(20.0, 30.0), "%s  ·  COSTO %d" % [(chosen.element as String).to_upper(), int(chosen.cost)], 21, _vivid(chosen.color).darkened(0.35), 0.0, 4.0)
			_write(note.position + Vector2(20.0, 60.0), chosen.info, SkinDraw.fit(_small_font(), chosen.info, 21, note.size.x - 40.0, 0.0, 14), ink_note, 0.0, 0.0)


## Un colore spento per i riquadri non scelti, ma sempre colorato (non scuro).
static func _dim(c: Color) -> Color:
	return Color.from_hsv(c.h, c.s * 0.75, 0.72) if c.s >= 0.2 else c.darkened(0.25)


## Il tasto della tecnica: adesivo (Strada), bollino nero (Fumetto), tassello (Elettrico).
func _key(center: Vector2, key: String, fill: Color, selected: bool) -> void:
	match look:
		Look.STREET:
			draw_set_transform(center, -0.12, Vector2.ONE)
			draw_rect(Rect2(Vector2(-17.0, -17.0), Vector2(34.0, 34.0)), WHITE)
			draw_rect(Rect2(Vector2(-17.0, -17.0), Vector2(34.0, 34.0)), BLACK, false, 2.5)
			SkinDraw.text(self, SkinDraw.font(MARKER), Vector2(0.0, 11.0), key, 24, BLACK, 0.0, 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Look.COMIC:
			draw_circle(center, 19.0, BLACK)
			draw_circle(center, 15.0, WHITE if selected else COMIC_PAPER)
			SkinDraw.text(self, SkinDraw.font(BANGERS), center + Vector2(0.0, 9.0), key, 26, BLACK, 0.0, 0.5)
		Look.ELECTRIC:
			var box: PackedVector2Array = SkinDraw.slant_rect(Rect2(center - Vector2(16.0, 16.0), Vector2(32.0, 32.0)), 6.0)
			draw_colored_polygon(box, WHITE)
			SkinDraw.text(self, _italic(TEKO, 700), center + Vector2(0.0, 12.0), key, 30, fill.darkened(0.3), 0.0, 0.5)


func _partial(path: PackedVector2Array, share: float) -> PackedVector2Array:
	if share <= 0.0:
		return PackedVector2Array()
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
	return drawn


# --- La mira: il cerchio vola sul punto mirato, la stella ci cade --------------------------

func _draw_aim(camera: Camera3D, view: Vector2) -> void:
	var aim: Dictionary = data.aim
	var tint: Color = _vivid(aim.color)
	var a: float = ease_out(_aim)
	var target: Vector2 = _screen(_area_world)
	var reach: PackedVector2Array = SkinDraw.ground_circle(camera, aim.from, aim.range, 120)
	for k: int in range(0, reach.size(), 3):
		draw_rect(Rect2(reach[k] - Vector2.ONE * 1.5, Vector2(3.0, 3.0)), Color(tint, 0.7 * a))
	var fill: PackedVector2Array = SkinDraw.ground_circle(camera, _area_world, _area_radius * 0.86, 48)
	draw_colored_polygon(fill, Color(tint, 0.2 * a))
	_circle(camera, _area_world, _area_radius, a, -_clock * 0.8, a, tint)
	_link(_screen(aim.from), target, tint, 3.0, 0.9 * a)
	var t: float = ease_in_out(_fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -200.0)
	var at: Vector2 = _fall_from.lerp(top, t).lerp(top.lerp(target, t), t)
	if _fall < 1.0:
		for k: int in 6:
			var s: float = maxf(t - k * 0.04, 0.0)
			draw_circle(_fall_from.lerp(top, s).lerp(top.lerp(target, s), s), 4.0 - k * 0.5, Color(tint, 0.9 - k * 0.14))
	_star(at, 7.0, tint, a, true)
	# La targa: il nome grande in un riquadro del colore della tecnica, sotto il foglietto.
	var open: float = ease_out(part(_aim, 0.3, 0.7))
	var plate: Rect2 = Rect2(Vector2(minf(target.x + 150.0, view.x - 640.0), maxf(target.y - 250.0, 130.0)), Vector2(560.0 * open, 84.0))
	_link(target, Vector2(plate.position.x, plate.end.y), WHITE, 1.5, 0.7 * a)
	_panel(plate, tint, 91.0, true, a)
	var note: Rect2 = Rect2(plate.position + Vector2(30.0, 96.0), Vector2(560.0 * open, 84.0))
	_note(note, tint, 93.0, a)
	if open > 0.95:
		var label: String = (aim.technique as String).to_upper()
		var size_title: int = SkinDraw.fit(_title_font(), label, 50 if look != Look.ELECTRIC else 64, plate.size.x - 60.0, 3.0)
		_say(plate.position + Vector2(28.0, plate.size.y * 0.5 + size_title * 0.33), label, size_title, WHITE if look != Look.ELECTRIC else _ink_on(tint), tint)
		_write(note.position + Vector2(22.0, 32.0), aim.info, SkinDraw.fit(_small_font(), aim.info, 22, note.size.x - 44.0, 0.0, 14), BLACK)
		_write(note.position + Vector2(22.0, 64.0), "%s  ·  COSTO %d  ·  CLIC: FISSA LA STELLA" % [(aim.element as String).to_upper(), int(aim.cost)], 19, tint.darkened(0.4), 0.0, 3.0)


# --- La sequenza: costellazione sul campo, elenco in alto a sinistra ----------------------

func _constellation(queue: Array, alpha: float) -> void:
	var points: Array[Vector2] = []
	for entry: Dictionary in queue:
		points.append(_screen(entry.at, 0.4))
	for k: int in range(1, points.size()):
		var share: float = ease_out(part(_lit[k], 0.0, 0.5)) if _lit[k] >= 0.0 else 1.0
		_link(points[k - 1], points[k - 1].lerp(points[k], share), _vivid((queue[k] as Dictionary).color), 3.0, 0.95 * alpha)
	for k: int in points.size():
		var tint: Color = _vivid((queue[k] as Dictionary).color)
		var flash: float = 1.0 - part(_lit[k], 0.0, 0.4) if _lit[k] >= 0.0 else 0.0
		if flash > 0.0:
			draw_arc(points[k], 16.0 + 80.0 * (1.0 - flash), 0.0, TAU, 32, Color(tint, flash * alpha), 4.0, true)
		_star(points[k], 6.0 + 5.0 * flash, tint, alpha)
		_say(points[k] + Vector2(18.0, -14.0), "0%d" % (k + 1), 26, WHITE, tint, 0.0, 1.0, alpha)


func _draw_sequence(_view: Vector2, alpha: float) -> void:
	var queue: Array = data.get("queue", [])
	var places: int = data.get("queue_size", 3)
	var x: float = 60.0
	var y: float = 140.0
	_say(Vector2(x, y), "COSTELLAZIONE", 30 if look != Look.ELECTRIC else 40, WHITE, _accent, 0.0, 2.0, alpha)
	for k: int in places:
		var rect: Rect2 = Rect2(Vector2(x, y + 22.0 + k * 50.0), Vector2(380.0, 40.0))
		if k < queue.size():
			var entry: Dictionary = queue[k]
			var tint: Color = _vivid(entry.color)
			_panel(rect, tint, 130.0 + k * 3.0, false, alpha)
			var ink: Color = _ink_on(tint)
			_write(rect.position + Vector2(16.0, 29.0), "0%d  %s" % [k + 1, (entry.technique as String).to_upper()], 23, Color(ink, alpha), 0.0, 2.0)
			_write(Vector2(rect.end.x - 18.0, rect.position.y + 27.0), "%s · %d" % [(entry.name as String).to_upper(), int(entry.cost)], 16, Color(ink, 0.85 * alpha), 1.0, 1.0)
		else:
			_outline(_shape(rect, 150.0 + k), Color(WHITE, 0.35 * alpha), 2.0)
			_write(rect.position + Vector2(16.0, 28.0), "0%d  — —" % (k + 1), 21, Color(WHITE, 0.45 * alpha), 0.0, 2.0)


func _draw_focus(view: Vector2, alpha: float) -> void:
	var share: float = clampf(float(data.focus) / maxf(float(data.focus_max), 1.0), 0.0, 1.0)
	var count: int = 25
	var left: float = view.x * 0.5 - count * 9.0
	var y: float = view.y - 52.0
	var low: bool = share < 0.3
	for k: int in count:
		var on: bool = float(k) / count < share
		var cell: Rect2 = Rect2(left + k * 18.0, y, 11.0, 24.0)
		var color: Color = (Color(1.0, 0.25, 0.2) if low else _accent) if on else Color(WHITE, 0.15)
		match look:
			Look.COMIC:
				if on:
					draw_rect(cell, Color(color, alpha))
				draw_rect(cell, Color(BLACK if on else Color(WHITE, 0.3), alpha), false, 2.0)
			Look.ELECTRIC:
				var cut: PackedVector2Array = SkinDraw.slant_rect(cell, 4.0)
				if on:
					draw_colored_polygon(cut, Color(color, 0.25 * alpha))
					draw_colored_polygon(SkinDraw.slant_rect(cell.grow(-2.0), 3.0), Color(color.lightened(0.3), alpha))
				else:
					draw_colored_polygon(cut, Color(color, alpha))
			_:
				draw_rect(cell, Color(color, alpha))
				if on:
					draw_rect(Rect2(cell.position + Vector2(3.0, cell.size.y), Vector2(4.0, 4.0 + 8.0 * SkinDraw.noise(k * 1.3))), Color(color, alpha))
	_say(Vector2(left - 26.0, y + 22.0), "FOCUS", 26 if look != Look.ELECTRIC else 34, WHITE, _accent, 1.0, 3.0, alpha)
	_say(Vector2(left + count * 18.0 + 16.0, y + 24.0), "%d" % int(data.focus), 30 if look != Look.ELECTRIC else 38, WHITE, _accent, 0.0, 1.0, alpha)


# --- La presentazione: la costellazione sale e ogni stella diventa una scheda --------------

func _draw_present(view: Vector2, p: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(VOID, 0.9 * ease_out(part(p, 0.0, 0.15))))
	var sequence: Array = data.get("sequence", [])
	var count: int = sequence.size()
	if count == 0:
		return
	var rise: float = ease_in_out(part(p, 0.0, 0.3))
	var fade: float = 1.0 - part(p, 0.9, 0.1)
	var spots: Array[Vector2] = []
	for k: int in count:
		var u: float = (k + 0.5) / count
		spots.append(Vector2(view.x * (0.12 + 0.76 * u), view.y * (0.52 - 0.05 * sin(u * PI * 1.3 + 0.3))))
	var now: Array[Vector2] = []
	for k: int in count:
		now.append(_screen((sequence[k] as Dictionary).at, 0.4).lerp(spots[k], rise))
	# Il titolo in alto.
	var word: float = ease_out(part(p, 0.3, 0.25))
	if word > 0.0:
		var title_center: Vector2 = Vector2(view.x * 0.5, 170.0)
		var bump: float = 1.0 + 0.25 * (1.0 - word)
		draw_set_transform(title_center, -0.03 if look == Look.STREET else 0.0, Vector2(bump, bump))
		_say(Vector2.ZERO, "COSTELLAZIONE", 84 if look != Look.ELECTRIC else 104, _accent if look == Look.STREET else WHITE, _accent, 0.5, 6.0, word * fade)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k: int in range(1, count):
		var line: float = ease_out(part(p, 0.22 + k * 0.08, 0.2))
		_link(now[k - 1], now[k - 1].lerp(now[k], line), _vivid((sequence[k] as Dictionary).color), 5.0, fade)
	for k: int in count:
		var entry: Dictionary = sequence[k]
		var open: float = ease_out(part(p, 0.28 + k * 0.1, 0.22))
		if open < 0.05:
			_star(now[k], 7.0, _vivid(entry.color), fade, true)
			continue
		_card(now[k], k, entry, open, fade, view.x / count)


## Una scheda della presentazione: un manifesto incollato al muro (Strada), una
## vignetta (Fumetto), una banda diagonale (Elettrico).
func _card(center: Vector2, k: int, entry: Dictionary, open: float, fade: float, room: float) -> void:
	var tint: Color = _vivid(entry.color)
	var label: String = (entry.technique as String).to_upper()
	var who: String = "%s  ·  %s" % [(entry.name as String).to_upper(), (entry.element as String).to_upper()]
	var wide: float = minf(room - 70.0, 400.0)
	var tall: float = 440.0
	match look:
		Look.STREET:
			var tilt: float = [-0.07, 0.05, -0.03, 0.06][k % 4]
			var slap: float = 1.0 + 0.35 * (1.0 - open)
			draw_set_transform(center, tilt, Vector2(slap, slap))
			var paper: Rect2 = Rect2(Vector2(-wide * 0.5, -tall * 0.55), Vector2(wide, tall))
			draw_colored_polygon(_shape(paper.grow(3.0), 300.0 + k), Color(BLACK, 0.4 * fade))
			draw_colored_polygon(_shape(paper, 310.0 + k), Color(PAPER, fade))
			_panel(Rect2(paper.position + Vector2(18.0, 18.0), Vector2(wide - 36.0, tall * 0.62)), tint, 320.0 + k * 5.0, false, fade)
			for side: int in 2:
				var at: Vector2 = Vector2(paper.position.x + (20.0 if side == 0 else wide - 20.0), paper.position.y)
				draw_set_transform(center + at.rotated(tilt) * slap, tilt + (-0.6 if side == 0 else 0.6), Vector2(slap, slap))
				draw_rect(Rect2(Vector2(-34.0, -11.0), Vector2(68.0, 22.0)), Color(0.95, 0.9, 0.7, 0.8 * fade))
			_portrait_here(entry, Vector2(0.0, paper.position.y + 18.0 + tall * 0.6), tall * 0.55, k, fade, center, tilt, slap)
			draw_set_transform(center, tilt, Vector2(slap, slap))
			var name_size: int = SkinDraw.fit(_title_font(), label, 46, wide - 30.0, 2.0)
			_say(Vector2(0.0, paper.end.y - 72.0), label, name_size, tint, tint, 0.5, 2.0, fade)
			SkinDraw.text(self, SkinDraw.font(MARKER), Vector2(0.0, paper.end.y - 24.0), who, 20, Color(BLACK, fade), 1.0, 0.5)
			SkinDraw.text(self, SkinDraw.font(MARKER), paper.position + Vector2(26.0, 58.0), "0%d" % (k + 1), 40, Color(WHITE, fade), 0.0, 0.0, 6, BLACK)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Look.COMIC:
			var drop: float = (1.0 - open) * (-600.0 if k % 2 == 0 else 600.0)
			var rect: Rect2 = Rect2(center + Vector2(-wide * 0.5, -tall * 0.55 + drop), Vector2(wide, tall))
			var shape: PackedVector2Array = SkinDraw.slant_rect(rect, 26.0)
			var shadow: PackedVector2Array = shape.duplicate()
			for s: int in shadow.size():
				shadow[s] += Vector2(12.0, 12.0)
			draw_colored_polygon(shadow, Color(BLACK, fade))
			draw_colored_polygon(shape, Color(tint, fade))
			var focus_point: Vector2 = rect.position + Vector2(wide * 0.5, tall * 0.42)
			for r: int in 22:
				var angle: float = TAU * r / 22.0 + 0.1
				var from: Vector2 = focus_point + Vector2.from_angle(angle) * 110.0
				var to: Vector2 = focus_point + Vector2.from_angle(angle) * 360.0
				draw_line(from, to, Color(tint.lightened(0.5), 0.8 * fade), 3.0 + 3.0 * SkinDraw.noise(r * 2.0))
			SkinDraw.halftone(self, Rect2(rect.position + Vector2(10.0, tall * 0.5), Vector2(wide - 20.0, tall * 0.25)), 11.0, Color(tint.darkened(0.25), fade), 1.0 if k % 2 == 0 else 0.0)
			_portrait_here(entry, rect.position + Vector2(wide * 0.5, tall * 0.7), tall * 0.55, k, fade, Vector2.ZERO, 0.0, 1.0)
			_outline(shape, Color(BLACK, fade), 6.0)
			var caption: Rect2 = Rect2(rect.position + Vector2(-10.0, tall - 112.0), Vector2(wide + 6.0, 96.0))
			_note(caption, tint, 400.0 + k, fade)
			var name_size: int = SkinDraw.fit(_title_font(), label, 48, wide - 30.0, 2.0)
			_say(caption.position + Vector2(caption.size.x * 0.5, 50.0), label, name_size, tint, tint, 0.5, 2.0, fade)
			SkinDraw.text(self, SkinDraw.font(BANGERS), caption.position + Vector2(caption.size.x * 0.5, 82.0), who, 20, Color(BLACK, fade), 2.0, 0.5)
			_say(rect.position + Vector2(30.0, 54.0), "0%d" % (k + 1), 46, WHITE, tint, 0.0, 1.0, fade)
		Look.ELECTRIC:
			var slide: float = (1.0 - open) * 900.0
			var rect: Rect2 = Rect2(center + Vector2(-wide * 0.5 + slide, -tall * 0.55), Vector2(wide, tall))
			_panel(rect, tint, 500.0 + k, true, fade)
			for r: int in 6:
				var y: float = rect.position.y + 40.0 + SkinDraw.noise(k * 7.0 + r) * (tall - 80.0)
				var x: float = rect.end.x + 30.0 + SkinDraw.noise(r * 3.3 + k) * 80.0
				draw_line(Vector2(x, y), Vector2(x + 140.0 + slide * 0.5, y), Color(tint.lightened(0.5), 0.6 * fade), 2.0)
			_portrait_here(entry, rect.position + Vector2(wide * 0.5, tall * 0.68), tall * 0.58, k, fade, Vector2.ZERO, 0.0, 1.0)
			var name_size: int = SkinDraw.fit(_title_font(), label, 62, wide + 10.0, 1.0)
			_say(Vector2(rect.position.x + wide * 0.5 - 30.0, rect.end.y - 46.0), label, name_size, WHITE, tint, 0.5, 1.0, fade)
			SkinDraw.text(self, _small_font(), Vector2(rect.position.x + wide * 0.5 - 40.0, rect.end.y - 14.0), who, 19, Color(_ink_on(tint), fade), 3.0, 0.5)
			_say(rect.position + Vector2(40.0, 76.0), "0%d" % (k + 1), 72, _ink_on(tint), tint, 0.0, 1.0, fade)


## Il ritratto dentro una scheda. Se la scheda è girata (Strada), lo disegna con
## la stessa trasformazione: SkinDraw.portrait usa la sua, quindi qui si
## disegna a mano.
func _portrait_here(entry: Dictionary, feet: Vector2, tall: float, k: int, fade: float, origin: Vector2, tilt: float, slap: float) -> void:
	var texture: Texture2D = entry.sprite
	if texture == null:
		return
	var wide: float = tall * texture.get_width() / texture.get_height()
	var flip: float = 1.0 if (k % 2 == 0) == bool(entry.faces_right) else -1.0
	if origin == Vector2.ZERO and tilt == 0.0:
		SkinDraw.portrait(self, texture, feet, tall, k % 2 == 0, entry.faces_right, Color(1, 1, 1, fade))
		return
	var place: Transform2D = Transform2D(tilt, Vector2(slap, slap), 0.0, origin) * Transform2D(0.0, Vector2(flip, 1.0), 0.0, feet)
	draw_set_transform_matrix(place)
	draw_texture_rect(texture, Rect2(-wide * 0.5, -tall, wide, tall), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- La raffica: la cometa lungo la costellazione, il colpo, il nome ----------------------

func _draw_burst(view: Vector2) -> void:
	if not data.has("burst"):
		return
	var burst: Dictionary = data.burst
	var sequence: Array = data.get("sequence", [])
	var current: int = int(burst.shot)
	var tint: Color = _vivid(burst.color)
	var points: Array[Vector2] = []
	for entry: Dictionary in sequence:
		points.append(_screen(entry.at, 0.4))
	for k: int in points.size():
		var own: Color = _vivid((sequence[k] as Dictionary).color)
		if k > 0:
			var done_line: bool = k < current or (k == current and _strike_age >= 0.0)
			_link(points[k - 1], points[k], own if done_line else WHITE, 2.5, 0.8 if done_line else 0.3)
		var done: bool = k < current or (k == current and _strike_age > 0.3)
		_star(points[k], 4.0 if done else 5.5, own, 0.45 if done else 0.95)
	if current >= points.size():
		return
	var target: Vector2 = points[current]
	var from: Vector2 = points[current - 1] if current > 0 else _screen(burst.from, 0.6)
	var run: float = ease_in_out(_shot_age / 0.45)
	if _strike_age < 0.0:
		var head: Vector2 = from.lerp(target, run)
		_link(from.lerp(target, maxf(run - 0.35, 0.0)), head, tint, 6.0)
		_star(head, 6.0, WHITE, 1.0)
	_star(target, 5.0 + 6.0 * run, tint, 1.0, true)
	if _strike_age >= 0.0 and _strike_age < 0.6:
		_impact(target, _strike_age / 0.6, tint)
	# Il nome del colpo entra da sinistra nel riquadro della veste.
	var slide: float = ease_out(part(_shot_age, 0.0, 0.25))
	var leave: float = part(_strike_age, 0.35, 0.35) if _strike_age >= 0.0 else 0.0
	var a: float = 1.0 - leave
	var x: float = lerpf(-700.0, 60.0, slide)
	var y: float = view.y - 200.0
	var plate: Rect2 = Rect2(Vector2(x - 30.0, y - 40.0), Vector2(640.0, 92.0))
	_panel(plate, tint, 600.0 + current, true, a)
	var label: String = (burst.technique as String).to_upper()
	var size_title: int = SkinDraw.fit(_title_font(), label, 58 if look != Look.ELECTRIC else 72, 560.0, 3.0)
	_say(Vector2(x, y + 6.0 + size_title * 0.3), label, size_title, WHITE if look != Look.ELECTRIC else _ink_on(tint), tint, 0.0, 3.0, a)
	var tag: Rect2 = Rect2(Vector2(x - 10.0, y - 82.0), Vector2(300.0, 36.0))
	_note(tag, tint, 610.0 + current, a)
	_write(tag.position + Vector2(16.0, 26.0), "0%d  ·  %s" % [current + 1, (_monster(burst.monster).get("name", "") as String).to_upper()], 21, Color(BLACK, a), 0.0, 3.0)


## Il colpo che va a segno: una macchia di vernice (Strada), un'esplosione a
## stella da fumetto, anelli e lampo di luce (Elettrico).
func _impact(at: Vector2, s: float, tint: Color) -> void:
	var fade: float = 1.0 - s
	match look:
		Look.STREET:
			var grow: float = ease_out(part(s, 0.0, 0.25))
			SkinDraw.blot(self, at, 90.0 * grow, Color(tint, 0.85 * fade), 77.0 + _shot, 12)
			for k: int in 18:
				var angle: float = TAU * SkinDraw.noise(k * 2.1 + _shot)
				var d: float = (60.0 + 200.0 * SkinDraw.noise(k * 3.7)) * ease_out(s)
				draw_circle(at + Vector2.from_angle(angle) * d, 3.0 + 4.0 * SkinDraw.noise(k), Color(tint, fade))
		Look.COMIC:
			var scale_now: float = 0.4 + 0.8 * ease_out(part(s, 0.0, 0.2))
			var burst: PackedVector2Array = PackedVector2Array()
			for k: int in 20:
				var angle: float = TAU * k / 20.0 + 0.2
				burst.append(at + Vector2(cos(angle), sin(angle) * 0.7) * (200.0 if k % 2 == 0 else 110.0) * scale_now)
			draw_colored_polygon(burst, Color(WHITE, fade))
			_outline(burst, Color(BLACK, fade), 5.0)
			var inner: PackedVector2Array = PackedVector2Array()
			for k: int in burst.size():
				inner.append(at + (burst[k] - at) * 0.62)
			draw_colored_polygon(inner, Color(tint, fade))
		Look.ELECTRIC:
			var flare: float = 300.0 * ease_out(s) * fade
			_link(at - Vector2(flare, 0.0), at + Vector2(flare, 0.0), tint, 3.0, fade)
			_link(at - Vector2(0.0, flare * 0.6), at + Vector2(0.0, flare * 0.6), tint, 3.0, fade)
			for w: int in 3:
				draw_arc(at, 30.0 + (160.0 + w * 80.0) * ease_out(s), 0.0, TAU, 48, Color(tint.lightened(0.3 * w), fade * 0.9), 4.0 - w, true)

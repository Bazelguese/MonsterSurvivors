class_name SkinDraw
extends RefCounted
## Strumenti di disegno per le prove della nuova veste del Focus (2026-12-05):
## caratteri, testo con spaziatura, pennellate d'inchiostro, macchie, sigilli
## di ceralacca, cerchi magici con tacche, glifi, retini, forme a terra viste
## dalla camera. Solo disegno, tutto deterministico (stesso seme, stessa forma).

const INK: Color = Color(0.06, 0.045, 0.04)
const PARCHMENT: Color = Color(0.91, 0.85, 0.72)
const NIGHT: Color = Color(0.05, 0.07, 0.14)
const GOLD: Color = Color(0.86, 0.70, 0.38)
const GOLD_LIGHT: Color = Color(1.0, 0.88, 0.58)
const BLOOD: Color = Color(0.72, 0.08, 0.10)
const WAX: Color = Color(0.58, 0.07, 0.09)

static var _fonts: Dictionary = {}


## Un carattere da art/fonts/ (con il peso, per quelli variabili; 0 = com'è).
static func font(path: String, weight: int = 0) -> Font:
	var key: String = "%s@%d" % [path, weight]
	if _fonts.has(key):
		return _fonts[key]
	var base: Font = load(path) as Font
	var result: Font = base
	if weight > 0:
		var variation: FontVariation = FontVariation.new()
		variation.base_font = base
		variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		result = variation
	_fonts[key] = result
	return result


## Larghezza di un testo con tanta spaziatura in più tra le lettere.
static func text_width(f: Font, value: String, size: int, tracking: float = 0.0) -> float:
	var width: float = 0.0
	for k: int in value.length():
		width += f.get_string_size(value[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + tracking
	return maxf(width - tracking, 0.0)


## Un testo con spaziatura tra le lettere e contorno; at è l'inizio della linea
## di base. align: 0 sinistra, 0.5 centro, 1 destra. Torna la larghezza.
static func text(ci: CanvasItem, f: Font, at: Vector2, value: String, size: int, color: Color,
		tracking: float = 0.0, align: float = 0.0, outline: int = 0, outline_color: Color = Color.BLACK) -> float:
	var width: float = text_width(f, value, size, tracking)
	var x: float = at.x - width * align
	for k: int in value.length():
		var letter: String = value[k]
		if outline > 0:
			ci.draw_string_outline(f, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
		ci.draw_string(f, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		x += f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + tracking
	return width


## Il carattere più grande (fino a size) con cui value sta in width.
static func fit(f: Font, value: String, size: int, width: float, tracking: float = 0.0, smallest: int = 10) -> int:
	var s: int = size
	while s > smallest and text_width(f, value, s, tracking) > width:
		s -= 1
	return s


## Un numero tra 0 e 1 sempre uguale per lo stesso seme.
static func noise(seed: float) -> float:
	return fposmod(sin(seed * 12.9898 + 78.233) * 43758.5453, 1.0)


## Una pennellata d'inchiostro da a a b, larga width, coi bordi sfrangiati e
## le punte assottigliate; show (0-1) dice quanto è già stata tirata.
static func stroke(ci: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color, seed: float, show: float = 1.0, rough: float = 0.22) -> void:
	if show <= 0.0:
		return
	var steps: int = 28
	var direction: Vector2 = (b - a)
	var side: Vector2 = direction.orthogonal().normalized()
	var top: PackedVector2Array = PackedVector2Array()
	var bottom: PackedVector2Array = PackedVector2Array()
	var last: int = int(ceil(steps * clampf(show, 0.0, 1.0)))
	for k: int in last + 1:
		var u: float = float(k) / steps
		var at: Vector2 = a + direction * u
		# Più spessa all'inizio (dove il pennello preme), sottile alla fine.
		var press: float = sin(PI * clampf(u * 0.9 + 0.05, 0.0, 1.0)) * (1.15 - u * 0.4)
		var half: float = maxf(width * 0.5 * press, 1.0)
		# La linea di mezzo ondeggia appena; i due bordi si sfrangiano ognuno per
		# conto suo, ma non si incrociano mai.
		var middle: Vector2 = at + side * (noise(seed + u * 7.0) - 0.5) * width * 0.12
		top.append(middle + side * maxf(half * (1.0 - rough * noise(seed * 3.1 + k)), 0.5))
		bottom.append(middle - side * maxf(half * (1.0 - rough * noise(seed * 5.7 + k * 1.3)), 0.5))
	bottom.reverse()
	var polygon: PackedVector2Array = top + bottom
	if polygon.size() >= 3:
		ci.draw_colored_polygon(polygon, color)
	# Setole asciutte: righe sottili che escono dalla coda.
	for k: int in 7:
		var lane: float = (noise(seed + k * 11.0) - 0.5) * width * 0.8
		var from: float = 0.55 + noise(seed + k * 3.0) * 0.3
		var to: float = minf(from + 0.25 + noise(seed + k) * 0.2, clampf(show, 0.0, 1.0) * 1.04)
		if to > from:
			ci.draw_line(a + direction * from + side * lane, a + direction * to + side * lane * 0.7, Color(color, color.a * 0.6), maxf(width * 0.03, 1.0), true)


## Una macchia d'inchiostro irregolare con qualche schizzo attorno.
static func blot(ci: CanvasItem, center: Vector2, radius: float, color: Color, seed: float, splatter: int = 6) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 24:
		var angle: float = TAU * k / 24.0
		var r: float = radius * (0.78 + 0.35 * noise(seed + k * 1.7))
		points.append(center + Vector2.from_angle(angle) * r)
	ci.draw_colored_polygon(points, color)
	for k: int in splatter:
		var angle: float = TAU * noise(seed + k * 9.1)
		var dist: float = radius * (1.2 + noise(seed + k * 4.3) * 0.9)
		ci.draw_circle(center + Vector2.from_angle(angle) * dist, radius * (0.05 + noise(seed + k) * 0.1), color)


## Un sigillo di ceralacca: bordo colato, anello impresso, ombra.
static func seal(ci: CanvasItem, center: Vector2, radius: float, color: Color, seed: float) -> void:
	blot(ci, center + Vector2(3, 4), radius * 1.02, Color(0, 0, 0, 0.35), seed, 0)
	blot(ci, center, radius, color, seed, 0)
	ci.draw_circle(center, radius * 0.72, color.darkened(0.25))
	ci.draw_arc(center, radius * 0.72, 0.0, TAU, 40, color.lightened(0.25), 2.0, true)
	ci.draw_arc(center + Vector2(-radius * 0.15, -radius * 0.2), radius * 0.45, PI * 1.05, PI * 1.6, 12, Color(1, 1, 1, 0.25), 2.0, true)


## Un anello con tacche (cerchio magico), schiacciato da squash (1 = cerchio).
static func ring(ci: CanvasItem, center: Vector2, radius: float, color: Color, width: float,
		ticks: int = 0, tick_length: float = 0.0, turn: float = 0.0, squash: float = 1.0) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 73:
		var angle: float = TAU * k / 72.0
		points.append(center + Vector2(cos(angle), sin(angle) * squash) * radius)
	ci.draw_polyline(points, color, width, true)
	for k: int in ticks:
		var angle: float = TAU * k / ticks + turn
		var outward: Vector2 = Vector2(cos(angle), sin(angle) * squash)
		var long: float = tick_length * (1.8 if k % 4 == 0 else 1.0)
		ci.draw_line(center + outward * radius, center + outward * (radius + long), color, maxf(width * 0.8, 1.0), true)


## Un glifo occulto: tratti dritti dentro un quadrato, sempre uguale per il seme.
static func glyph(ci: CanvasItem, center: Vector2, size: float, color: Color, seed: float, width: float = 2.0) -> void:
	var grid: Array[Vector2] = []
	for y: int in 3:
		for x: int in 3:
			grid.append(center + (Vector2(x, y) - Vector2.ONE) * size * 0.5)
	var at: int = int(noise(seed) * 9.0)
	for k: int in 4:
		var next: int = int(noise(seed + k * 2.3 + 1.0) * 9.0)
		if next != at:
			ci.draw_line(grid[at], grid[next], color, width, true)
		at = next
	ci.draw_circle(grid[int(noise(seed + 7.0) * 9.0)], width * 1.2, color)


## Un retino a puntini dentro rect, più fitti verso il lato toward (0-1 in x).
static func halftone(ci: CanvasItem, rect: Rect2, spacing: float, color: Color, toward: float = 1.0) -> void:
	var cols: int = int(rect.size.x / spacing)
	var rows: int = int(rect.size.y / spacing)
	for y: int in rows:
		for x: int in cols:
			var u: float = float(x) / maxf(cols - 1, 1)
			var weight: float = u if toward > 0.5 else 1.0 - u
			var r: float = spacing * 0.48 * weight
			if r > 0.4:
				var offset: float = spacing * 0.5 if y % 2 == 1 else 0.0
				ci.draw_circle(rect.position + Vector2(x * spacing + offset, y * spacing), r, color)


## Un cerchio sul terreno visto dalla camera (punti dello schermo).
static func ground_circle(camera: Camera3D, center: Vector2, radius: float, steps: int = 64) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in steps + 1:
		var angle: float = TAU * k / steps
		points.append(camera.unproject_position(Vector3(center.x + cos(angle) * radius, 0.02, center.y + sin(angle) * radius)))
	return points


## Un parallelogramma inclinato (skew in pixel: lo spigolo alto va a destra).
static func slant_rect(rect: Rect2, skew: float) -> PackedVector2Array:
	return PackedVector2Array([rect.position + Vector2(skew, 0.0), Vector2(rect.end.x + skew, rect.position.y),
			Vector2(rect.end.x - skew, rect.end.y), Vector2(rect.position.x - skew, rect.end.y)])


## Uno sprite alto tall con i piedi in feet, girato a destra o sinistra, con
## una sagoma colorata dietro (alone) e un tinta (modulate).
static func portrait(ci: CanvasItem, texture: Texture2D, feet: Vector2, tall: float, look_right: bool, faces_right: bool,
		modulate: Color = Color.WHITE, halo: Color = Color(0, 0, 0, 0), halo_grow: float = 0.06) -> void:
	if texture == null:
		return
	var wide: float = tall * texture.get_width() / texture.get_height()
	# Specchiato con la trasformazione; alla fine la rimette normale (chi
	# disegna un ritratto non deve contare su una sua trasformazione).
	var flip: float = 1.0 if look_right == faces_right else -1.0
	ci.draw_set_transform(feet, 0.0, Vector2(flip, 1.0))
	if halo.a > 0.0:
		for k: int in 3:
			var grow: float = 1.0 + halo_grow * (k + 1) / 3.0
			ci.draw_texture_rect(texture, Rect2(-wide * 0.5 * grow, -tall * grow, wide * grow, tall * grow), false, Color(halo, halo.a / (k + 1)))
	ci.draw_texture_rect(texture, Rect2(-wide * 0.5, -tall, wide, tall), false, modulate)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## I punti di un arco del cerchio a terra (raggio in unità), da start lungo una
## quota del giro (share 1 = giro intero), visti dalla camera.
static func ground_arc(camera: Camera3D, at: Vector2, radius: float, start: float, share: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(int(96 * share), 2)
	for k: int in steps + 1:
		var angle: float = start + TAU * share * k / steps
		points.append(camera.unproject_position(Vector3(at.x + cos(angle) * radius, 0.02, at.y + sin(angle) * radius)))
	return points


## Una scritta che corre lungo un cerchio a terra, lettera per lettera, girata
## lungo il bordo; il testo si ripete fino a fare il giro.
static func ring_text(ci: CanvasItem, camera: Camera3D, at: Vector2, radius: float, start: float, words: String, f: Font, font_size: int, color: Color, tracking: float = 6.0) -> void:
	if color.a <= 0.01:
		return
	var outline: PackedVector2Array = ground_circle(camera, at, radius, 96)
	var perimeter: float = 0.0
	for k: int in outline.size() - 1:
		perimeter += outline[k].distance_to(outline[k + 1])
	var value: String = ""
	while text_width(f, value, font_size, tracking) < perimeter - 40.0:
		value += words
	var angle: float = start
	for k: int in value.length():
		var letter: String = value[k]
		var step: float = f.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + tracking
		var p: Vector2 = camera.unproject_position(Vector3(at.x + cos(angle) * radius, 0.02, at.y + sin(angle) * radius))
		var q: Vector2 = camera.unproject_position(Vector3(at.x + cos(angle + 0.02) * radius, 0.02, at.y + sin(angle + 0.02) * radius))
		ci.draw_set_transform(p, (q - p).angle(), Vector2.ONE)
		ci.draw_string(f, Vector2(0.0, font_size * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		angle += TAU * step / maxf(perimeter, 1.0)
		if angle > start + TAU - 0.05:
			break
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

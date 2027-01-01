class_name Enamel
extends RefCounted
## Gli attrezzi comuni dello smalto: tavolozze, forme (lama), scritte e musi ritagliati. I pezzi scolpiti li
## disegna EnamelSheet. Vetrina: scenes/tests/test_enamel.tscn.

const CONFIG: EnamelConfig = preload("res://data/config/enamel.tres")
const TONES: int = 5
## Il giallo dei numeri che contano, quando stanno da soli sul mondo.
const GOLD: Color = Color(1.0, 0.82, 0.0)
const MOST_PALETTES: int = 256
const MOST_WIDES: int = 400
## L'ombra di un muso: quanto è spostata.
const FACE_SHADOW: Vector2 = Vector2(7.0, 8.0)
## I toni delle quattro facce di una gemma piccola, dalla punta in alto in senso orario.
const PIP_FACES: PackedInt32Array = [2, 1, 2, 4]
## Oltre tanti pixel fuori dallo schermo una gemmetta non si disegna.
const FARTHEST: float = 8000.0

static var _rows: Dictionary[EnamelTones, int] = {}
static var _dimmed: Dictionary[EnamelTones, EnamelTones] = {}
static var _tinted: Dictionary[int, EnamelTones] = {}
static var _wides: Dictionary = {}  # grandezza -> { testo: larghezza }
static var _image: Image
static var _texture: ImageTexture


## La tavolozza di un elemento (senza elemento: quella dei pezzi spenti).
static func element(type: TypeData) -> EnamelTones:
	for tones: EnamelTones in CONFIG.elements:
		if tones.element == type:
			return tones
	return CONFIG.off


static func dimmed(tones: EnamelTones) -> EnamelTones:
	if not _dimmed.has(tones):
		var colors: PackedColorArray = PackedColorArray()
		for color: Color in tones.tones:
			colors.append(Color(color.r * CONFIG.dim, color.g * CONFIG.dim, color.b * CONFIG.dim))
		_dimmed[tones] = EnamelTones.of(colors)
	return _dimmed[tones]


## La tavolozza di un colore qualunque: quella dell'elemento se è il suo, se no cinque toni accesi fatti da lì.
static func tinted(color: Color) -> EnamelTones:
	var key: int = color.to_rgba32() | 0xff
	if not _tinted.has(key):
		_tinted[key] = _tones_from(color)
	return _tinted[key]


static func _tones_from(color: Color) -> EnamelTones:
	for tones: EnamelTones in CONFIG.elements:
		if tones.element.color.is_equal_approx(color):
			return tones
	var is_grey: bool = color.s < 0.14
	var rich: float = color.s if is_grey else clampf(color.s * 1.35, 0.6, 1.0)
	var colors: PackedColorArray = PackedColorArray([Color.from_hsv(color.h, rich, 0.3), Color.from_hsv(color.h, rich, 0.62)])
	var full: Color = Color.from_hsv(color.h, rich, 0.96 if not is_grey else 0.8)
	colors.append_array(PackedColorArray([full, full.lerp(Color.WHITE, 0.28), full.lerp(Color.WHITE, 0.66)]))
	return EnamelTones.of(colors)


## La stoffa di una sciarpa: il suo colore più presente, schiarito fino a leggersi sullo schermo.
static func cloth_of(scarf: Texture2D) -> EnamelTones:
	var picture: Image = scarf.get_image()
	if picture.is_compressed():
		picture.decompress()
	var seen: Dictionary[Color, int] = {}
	for y: int in range(0, picture.get_height(), 4):
		for x: int in range(0, picture.get_width(), 4):
			var one: Color = picture.get_pixel(x, y)
			if one.v > 0.02:
				seen[one] = seen.get(one, 0) + 1
	var most: Color = CONFIG.bright
	for one: Color in seen:
		if seen[one] > seen.get(most, 0):
			most = one
	var top: float = clampf(most.v * 4.2, 0.42, 0.95)
	var colors: PackedColorArray = PackedColorArray()
	for share: float in [0.3, 0.52, 0.8, 1.0, 1.05]:
		colors.append(Color.from_hsv(most.h, most.s, minf(top * share, 1.0)))
	return EnamelTones.of(colors)


## La riga di una tavolozza nella tabella che legge lo shader.
static func row_of(tones: EnamelTones) -> int:
	if _rows.has(tones):
		return _rows[tones]
	if _image == null:
		_image = Image.create_empty(TONES, MOST_PALETTES, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
	if _rows.size() >= MOST_PALETTES:
		return 0
	var row: int = _rows.size()
	_rows[tones] = row
	for k: int in TONES:
		_image.set_pixel(k, row, tones.tones[k])
	_texture.update(_image)
	return row


static func palettes() -> Texture2D:
	row_of(CONFIG.off)
	return _texture


# --- Forme -------------------------------------------------------------------------------------

static func turned(points: PackedVector2Array, around: Vector2, turn: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		out.append(around + (point - around).rotated(turn))
	return out


## Una lama: da at, lunga e alta, con la punta tagliata di tip pixel, storta di turn. heel = quanto rientra
## sotto l'attacco.
static func blade(at: Vector2, area: Vector2, turn: float, tip: float, heel: float = 0.0) -> PackedVector2Array:
	return turned(PackedVector2Array([at, at + Vector2(area.x - tip, 0.0), at + area, at + Vector2(heel, area.y)]), at, turn)


static func shifted(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * points


# --- Scritte -----------------------------------------------------------------------------------

## Quanto è larga una scritta. Le zone lo chiedono a ogni fotogramma e i testi sono quasi sempre quelli:
## si misura una volta sola.
static func wide(text: String, size: int) -> float:
	var known: Dictionary = _wides.get_or_add(size, {})
	if not known.has(text):
		if known.size() >= MOST_WIDES:
			known.clear()
		known[text] = CONFIG.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return known[text]


## La grandezza con cui una scritta sta in una larghezza, mai sotto il minimo.
static func fit(text: String, size: int, room: float) -> int:
	var long: float = wide(text, size)
	return size if long <= room else maxi(int(size * room / long), CONFIG.smallest)


## Un nome che non ci sta nemmeno nella misura più piccola perde le ultime parole e finisce coi puntini. Solo dove lo stesso
## nome si legge intero altrove (lista e coda del Focus).
static func shortened(text: String, room: float) -> String:
	if wide(text, CONFIG.smallest) <= room:
		return text
	var words: PackedStringArray = text.split(" ")
	while words.size() > 1 and wide(" ".join(words) + "…", CONFIG.smallest) > room:
		words.remove_at(words.size() - 1)
	return " ".join(words) + "…"


## Una scritta mandata a capo in una larghezza.
static func wrapped(text: String, size: int, room: float) -> PackedStringArray:
	var rows: PackedStringArray = PackedStringArray()
	var row: String = ""
	for word: String in text.split(" "):
		var longer: String = word if row.is_empty() else row + " " + word
		# I secondi ("7 s") non vanno a capo da soli: qualche punto in più ci sta.
		if not row.is_empty() and word != "s" and wide(longer, size) > room:
			rows.append(row)
			longer = word
		row = longer
	rows.append(row)
	return rows


## Una scritta con l'ombra netta. align: 0 = comincia in at, 0,5 = al centro, 1 = finisce in at.
static func write(canvas: CanvasItem, at: Vector2, text: String, size: int, color: Color, align: float = 0.0,
		turn: float = 0.0, with_shadow: bool = true) -> void:
	if text.is_empty():
		return
	canvas.draw_set_transform(at, turn)
	var from: Vector2 = Vector2(-wide(text, size) * align, 0.0) if align > 0.0 else Vector2.ZERO
	if with_shadow:
		var drop: float = maxf(size * 0.06, 2.0)
		var dark: Color = Color(CONFIG.shadow, color.a)
		canvas.draw_string(CONFIG.font, from + Vector2(drop, drop), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark)
		canvas.draw_string(CONFIG.font, from + Vector2(drop * 0.5, drop * 1.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark)
	canvas.draw_string(CONFIG.font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	canvas.draw_set_transform(Vector2.ZERO)


# --- Segni disegnati a ogni fotogramma ---------------------------------------------------------
# Per quello che si muove col mondo (la mira, i fili, le stelle): niente foglio da scolpire, solo colori netti.

## Una linea netta: bordo scuro, colore pieno, e un filo chiaro nel mezzo.
static func trail(canvas: CanvasItem, points: PackedVector2Array, tones: EnamelTones, width: float, alpha: float = 1.0) -> void:
	if points.size() < 2 or alpha <= 0.01:
		return
	canvas.draw_polyline(points, Color(CONFIG.shadow, alpha), width + 5.0)
	canvas.draw_polyline(points, Color(tones.tones[2], alpha), width)
	if width >= 5.0:
		canvas.draw_polyline(points, Color(tones.tones[4], alpha), width * 0.34)


## Una gemma piccola a quattro facce, col bordo scuro.
static func pip(canvas: CanvasItem, at: Vector2, radius: float, tones: EnamelTones, alpha: float = 1.0) -> void:
	# Un punto del mondo dietro o accanto alla camera può finire lontanissimo: lì non si riesce a disegnare.
	if radius < 1.0 or alpha <= 0.01 or absf(at.x) > FARTHEST or absf(at.y) > FARTHEST:
		return
	var rim: float = radius + 4.0
	canvas.draw_colored_polygon(diamond(at, rim), Color(CONFIG.shadow, alpha))
	var tips: PackedVector2Array = diamond(at, radius)
	for k: int in 4:
		canvas.draw_colored_polygon(PackedVector2Array([at, tips[k], tips[(k + 1) % 4]]), Color(tones.tones[PIP_FACES[k]], alpha))


## Un rombo: punta in alto, destra, basso, sinistra.
static func diamond(at: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(0.0, -radius), at + Vector2(radius, 0.0), at + Vector2(0.0, radius), at + Vector2(-radius, 0.0)])


# --- Musi --------------------------------------------------------------------------------------

## Un muso: il pezzo region di un disegno, largo width attorno a center, ritagliato dentro clip (vuoto =
## intero), con la sua ombra netta.
static func face(canvas: CanvasItem, picture: Texture2D, region: Rect2, center: Vector2, width: float,
		clip: PackedVector2Array = PackedVector2Array(), turn: float = 0.0, tint: Color = Color.WHITE, with_shadow: bool = true) -> void:
	if picture == null:
		return
	var from: Rect2 = region if region.has_area() else Rect2(Vector2.ZERO, picture.get_size())
	var area: Vector2 = Vector2(width, width * from.size.y / from.size.x)
	var place: Transform2D = Transform2D(turn, center)
	var corners: PackedVector2Array = place * PackedVector2Array([area * -0.5, Vector2(area.x, -area.y) * 0.5, area * 0.5, Vector2(-area.x, area.y) * 0.5])
	for shade: bool in [true, false]:
		if shade and not with_shadow:
			continue
		var by: Vector2 = FACE_SHADOW if shade else Vector2.ZERO
		var pieces: Array[PackedVector2Array] = [shifted(corners, by)]
		if not clip.is_empty():
			pieces = Geometry2D.intersect_polygons(pieces[0], clip)
		for piece: PackedVector2Array in pieces:
			var spots: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in piece:
				var inside: Vector2 = place.affine_inverse() * (point - by) / area + Vector2(0.5, 0.5)
				spots.append((from.position + inside * from.size) / picture.get_size())
			canvas.draw_colored_polygon(piece, Color(CONFIG.shadow, tint.a) if shade else tint, spots, picture)

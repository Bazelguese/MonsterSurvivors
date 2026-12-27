class_name Enamel
extends RefCounted
## Gli attrezzi comuni dello smalto: tavolozze, forme (lama), scritte e musi ritagliati. I pezzi scolpiti li
## disegna EnamelSheet. Vetrina: scenes/tests/test_enamel.tscn.

const CONFIG: EnamelConfig = preload("res://data/config/enamel.tres")
const TONES: int = 5
const MOST_PALETTES: int = 256
## L'ombra di un muso: quanto è spostata.
const FACE_SHADOW: Vector2 = Vector2(7.0, 8.0)

static var _rows: Dictionary[EnamelTones, int] = {}
static var _dimmed: Dictionary[EnamelTones, EnamelTones] = {}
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

static func wide(text: String, size: int) -> float:
	return CONFIG.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## La grandezza con cui una scritta sta in una larghezza, mai sotto il minimo.
static func fit(text: String, size: int, room: float) -> int:
	var long: float = wide(text, size)
	return size if long <= room else maxi(int(size * room / long), CONFIG.smallest)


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


# --- Musi --------------------------------------------------------------------------------------

## Un muso: il pezzo region di un disegno, largo width attorno a center, ritagliato dentro clip (vuoto =
## intero), con la sua ombra netta.
static func face(canvas: CanvasItem, picture: Texture2D, region: Rect2, center: Vector2, width: float,
		clip: PackedVector2Array = PackedVector2Array(), turn: float = 0.0, tint: Color = Color.WHITE) -> void:
	if picture == null:
		return
	var from: Rect2 = region if region.has_area() else Rect2(Vector2.ZERO, picture.get_size())
	var area: Vector2 = Vector2(width, width * from.size.y / from.size.x)
	var place: Transform2D = Transform2D(turn, center)
	var corners: PackedVector2Array = place * PackedVector2Array([area * -0.5, Vector2(area.x, -area.y) * 0.5, area * 0.5, Vector2(-area.x, area.y) * 0.5])
	for shade: bool in [true, false]:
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

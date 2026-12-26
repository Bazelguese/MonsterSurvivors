class_name ElectricUi
extends RefCounted
## La veste "Elettrico" dell'interfaccia (scelta da Davide il 2026-12-19 fra le
## tre versioni urban; piano a passi in docs/DIARIO.md, "Piano: la veste
## Elettrico"). Riquadri inclinati del colore dell'elemento con la luce attorno,
## foglietti bianchi col filo colorato, linee che brillano, stelle a quattro
## punte, scritte in corsivo veloce con l'alone, il cerchio a terra a tre anelli.
## Ha preso il posto degli ornamenti dorati di prima. Solo disegno, su un qualunque
## CanvasItem. Numeri in data/config/electric_ui.tres (ElectricUiStyle).

const STYLE_PATH: String = "res://data/config/electric_ui.tres"
## Più lontano di così dallo schermo (in pixel) non si disegna.
const FAR_AWAY: float = 20000.0

static var _style: ElectricUiStyle = null
static var _fonts: Dictionary = {}


static func style() -> ElectricUiStyle:
	if _style == null:
		_style = load(STYLE_PATH) as ElectricUiStyle
	return _style


# --- Colori -------------------------------------------------------------------------

## Il colore dell'elemento, più acceso; un elemento grigio (il metallo) diventa acciaio.
static func vivid(color: Color) -> Color:
	var s: ElectricUiStyle = style()
	if color.s < 0.2:
		return s.steel
	return Color.from_hsv(color.h, maxf(color.s, s.min_saturation), 1.0, color.a)


## Lo stesso colore più spento, per i riquadri non scelti (sempre colorato, mai scuro).
static func dim(color: Color) -> Color:
	var s: ElectricUiStyle = style()
	if color.s < 0.2:
		return color.darkened(0.25)
	return Color.from_hsv(color.h, color.s * s.dim_saturation, s.dim_value, color.a)


## L'inchiostro che si legge sopra un fondo: nero sui colori chiari, bianco sugli altri.
static func ink_on(fill: Color) -> Color:
	var s: ElectricUiStyle = style()
	return s.black if fill.get_luminance() > s.dark_ink_above else s.white


# --- Caratteri e scritte --------------------------------------------------------------

## Il carattere dei titoli (corsivo, pesante).
static func title_font() -> Font:
	return _italic(style().title_font, style().title_weight)


## Il carattere dei nomi nei riquadri (corsivo, meno pesante).
static func body_font() -> Font:
	return _italic(style().title_font, style().body_weight)


## Il carattere delle scritte piccole (dritto).
static func small_font() -> Font:
	var path: String = style().small_font
	if not _fonts.has(path):
		_fonts[path] = load(path) as Font
	return _fonts[path]


static func _italic(path: String, weight: int) -> Font:
	var key: String = "%s@%d" % [path, weight]
	if _fonts.has(key):
		return _fonts[key]
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(path) as Font
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	variation.variation_transform = Transform2D(Vector2(1.0, style().italic_slant), Vector2(0.0, 1.0), Vector2.ZERO)
	_fonts[key] = variation
	return variation


# Quanto è larga ogni lettera già misurata: carattere e grandezza -> lettera -> larghezza.
# Misurarle a ogni fotogramma costava quanto l'orda (visto col profilatore il 2026-12-24).
static var _widths: Dictionary[int, Dictionary] = {}


static func _letter_widths(font: Font, size: int) -> Dictionary:
	var id: int = font.get_instance_id()
	if not _widths.has(id):
		_widths[id] = {}
	var sizes: Dictionary = _widths[id]
	if not sizes.has(size):
		sizes[size] = {}
	return sizes[size]


## Quanto è larga una lettera (la misura si fa una volta sola).
static func letter_width(font: Font, letter: String, size: int) -> float:
	return _measure(font, _letter_widths(font, size), letter, size)


static func _measure(font: Font, known: Dictionary, letter: String, size: int) -> float:
	if not known.has(letter):
		known[letter] = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return known[letter]


## Larghezza di un testo con spaziatura in più tra le lettere.
static func text_width(font: Font, value: String, size: int, tracking: float = 0.0) -> float:
	var known: Dictionary = _letter_widths(font, size)
	var width: float = 0.0
	for letter: String in value:
		width += (known[letter] if known.has(letter) else _measure(font, known, letter, size)) + tracking
	return maxf(width - tracking, 0.0)


## La grandezza più vicina a size con cui il testo sta in width (non sotto smallest).
static func fit(font: Font, value: String, size: int, width: float, tracking: float = 0.0, smallest: int = 12) -> int:
	var s: int = size
	while s > smallest and text_width(font, value, s, tracking) > width:
		s -= 1
	return s


## Lettere una per una: solo il contorno (outline > 0) o solo il riempimento.
## at è l'inizio della linea di base; align 0 sinistra, 0.5 centro, 1 destra.
static func letters(canvas: CanvasItem, font: Font, at: Vector2, value: String, size: int, color: Color,
		tracking: float = 0.0, align: float = 0.0, outline: int = 0) -> float:
	var width: float = text_width(font, value, size, tracking)
	var x: float = at.x - width * align
	var known: Dictionary = _letter_widths(font, size)
	for letter: String in value:
		if outline > 0:
			canvas.draw_string_outline(font, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, color)
		else:
			canvas.draw_string(font, Vector2(x, at.y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		x += known[letter] + tracking
	return width


## Una scritta grande in corsivo con l'alone del colore accent. Torna la larghezza.
static func say(canvas: CanvasItem, at: Vector2, value: String, size: int, fill: Color, accent: Color,
		align: float = 0.0, tracking: float = 2.0, alpha: float = 1.0, font: Font = null) -> float:
	if alpha <= 0.01 or value.is_empty():
		return 0.0
	var s: ElectricUiStyle = style()
	var f: Font = font if font != null else title_font()
	letters(canvas, f, at, value, size, Color(accent, 0.14 * alpha), tracking, align, maxi(int(size * s.text_glow_wide), 6))
	letters(canvas, f, at, value, size, Color(accent, 0.35 * alpha), tracking, align, maxi(int(size * s.text_glow_near), 3))
	return letters(canvas, f, at, value, size, Color(fill, fill.a * alpha), tracking, align)


## Una scritta piccola, dritta. Torna la larghezza.
static func write(canvas: CanvasItem, at: Vector2, value: String, size: int, color: Color,
		align: float = 0.0, tracking: float = 1.0) -> float:
	return letters(canvas, small_font(), at, value, size, color, tracking, align)


# --- Forme --------------------------------------------------------------------------

## Il parallelogramma di un riquadro: lo spigolo alto va a destra.
static func shape(rect: Rect2, skew: float = -1.0) -> PackedVector2Array:
	var s: ElectricUiStyle = style()
	var k: float = skew if skew >= 0.0 else minf(rect.size.y * s.skew_share, s.skew_max)
	return PackedVector2Array([rect.position + Vector2(k, 0.0), Vector2(rect.end.x + k, rect.position.y),
			Vector2(rect.end.x - k, rect.end.y), Vector2(rect.position.x - k, rect.end.y)])


static func outline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2:
		return
	var edge: PackedVector2Array = points.duplicate()
	edge.append(points[0])
	canvas.draw_polyline(edge, color, width, true)


## Un riquadro inclinato del colore fill, con la luce attorno ai bordi e due
## righe veloci dentro; strong = scelto (bordo bianco). Torna la sagoma.
static func panel(canvas: CanvasItem, rect: Rect2, fill: Color, strong: bool = false, alpha: float = 1.0, skew: float = -1.0) -> PackedVector2Array:
	var points: PackedVector2Array = shape(rect, skew)
	if rect.size.x < 4.0 or rect.size.y < 2.0 or alpha <= 0.01:
		return points
	var s: ElectricUiStyle = style()
	outline(canvas, points, Color(fill, s.glow_wide_alpha * alpha), s.glow_wide)
	outline(canvas, points, Color(fill, s.glow_near_alpha * alpha), s.glow_near)
	var light: Color = Color(fill.lightened(s.top_light), alpha)
	var shade: Color = Color(fill.darkened(s.bottom_shade), alpha)
	canvas.draw_polygon(points, PackedColorArray([light, light, shade, shade]))
	outline(canvas, points, Color(s.white if strong else fill.lightened(0.5), alpha), 3.0 if strong else 1.5)
	for k: int in 3:
		var y: float = rect.position.y + rect.size.y * (0.25 + 0.25 * k)
		var x: float = rect.position.x + rect.size.x * (0.6 + 0.12 * k)
		canvas.draw_line(Vector2(x, y), Vector2(x + rect.size.x * 0.2, y), Color(s.white, 0.25 * alpha), 2.0)
	return points


## Un foglietto bianco inclinato col filo colorato a sinistra, per le scritte piccole.
static func note(canvas: CanvasItem, rect: Rect2, accent: Color, alpha: float = 1.0) -> PackedVector2Array:
	var points: PackedVector2Array = shape(rect, rect.size.y * 0.2)
	if rect.size.x < 4.0 or alpha <= 0.01:
		return points
	var s: ElectricUiStyle = style()
	canvas.draw_colored_polygon(points, Color(s.white, 0.95 * alpha))
	canvas.draw_line(points[3], points[0], Color(accent, alpha), s.note_edge, true)
	return points


## Una linea che brilla da a a b.
static func link(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float, alpha: float = 1.0) -> void:
	if alpha <= 0.01 or a.distance_to(b) < 0.5:
		return
	var s: ElectricUiStyle = style()
	canvas.draw_line(a, b, Color(color, 0.12 * alpha), width * s.line_glow_wide, true)
	canvas.draw_line(a, b, Color(color, 0.35 * alpha), width * s.line_glow_near, true)
	canvas.draw_line(a, b, Color(color.lightened(s.line_core_light), alpha), width, true)


## Una spezzata che brilla.
static func trace(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float, alpha: float = 1.0) -> void:
	if points.size() < 2 or alpha <= 0.01:
		return
	var s: ElectricUiStyle = style()
	canvas.draw_polyline(points, Color(color, 0.12 * alpha), width * s.line_glow_wide, true)
	canvas.draw_polyline(points, Color(color, 0.35 * alpha), width * s.line_glow_near, true)
	canvas.draw_polyline(points, Color(color.lightened(s.line_core_light), alpha), width, true)


## I primi share (0-1) di una spezzata, misurati lungo la sua lunghezza.
static func partial(path: PackedVector2Array, share: float) -> PackedVector2Array:
	if share <= 0.0 or path.size() < 2:
		return PackedVector2Array()
	var total: float = 0.0
	for k: int in path.size() - 1:
		total += path[k].distance_to(path[k + 1])
	var left: float = total * clampf(share, 0.0, 1.0)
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


## Una stella a quattro punte bianca che brilla del colore color; selected =
## più grande, con un anello attorno.
static func star(canvas: CanvasItem, at: Vector2, radius: float, color: Color, alpha: float = 1.0, selected: bool = false) -> void:
	# Un punto lontanissimo dallo schermo dà triangoli che Godot non sa disegnare.
	if alpha <= 0.01 or radius < 0.6 or not at.is_finite() or maxf(absf(at.x), absf(at.y)) > FAR_AWAY:
		return
	var s: ElectricUiStyle = style()
	var r: float = radius * (1.5 if selected else 1.0)
	canvas.draw_circle(at, r * 3.0, Color(color, 0.12 * alpha))
	canvas.draw_circle(at, r * 1.7, Color(color, 0.3 * alpha))
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 8:
		points.append(at + Vector2.from_angle(PI * k / 4.0) * (r * s.star_point if k % 2 == 0 else r * s.star_waist))
	canvas.draw_colored_polygon(points, Color(s.white, alpha))
	if selected:
		canvas.draw_arc(at, r * 2.9, 0.0, TAU, 32, Color(color.lightened(0.4), alpha), 2.5, true)


## Il tasto di un comando: un tassello bianco inclinato con la lettera.
static func key(canvas: CanvasItem, center: Vector2, label: String, fill: Color, size: float = 32.0, alpha: float = 1.0) -> void:
	var half: Vector2 = Vector2(size, size) * 0.5
	canvas.draw_colored_polygon(shape(Rect2(center - half, half * 2.0), size * 0.19), Color(style().white, alpha))
	letters(canvas, title_font(), center + Vector2(0.0, size * 0.36), label, int(size * 0.94), Color(fill.darkened(0.3), alpha), 0.0, 0.5)


# --- A terra ----------------------------------------------------------------------------

## Un cerchio sul terreno visto dalla camera (raggio in unità del mondo).
static func ground_circle(camera: Camera3D, center: Vector2, radius: float, steps: int = 64, terrain: TerrainData = null) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in steps + 1:
		var angle: float = TAU * k / steps
		points.append(camera.unproject_position(TerrainData.ground(terrain, center + Vector2.from_angle(angle) * radius, 0.02)))
	return points


## Un arco del cerchio a terra, da start per una quota del giro (share 1 = intero).
static func ground_arc(camera: Camera3D, center: Vector2, radius: float, start: float, share: float, terrain: TerrainData = null) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(int(96 * share), 2)
	for k: int in steps + 1:
		var angle: float = start + TAU * share * k / steps
		points.append(camera.unproject_position(TerrainData.ground(terrain, center + Vector2.from_angle(angle) * radius, 0.02)))
	return points


## Il cerchio Elettrico a terra: tre anelli che girano (bianco, colore, colore
## chiaro) e le tacche; progress (0-1) quanto è già stato tracciato.
static func ground_rings(canvas: CanvasItem, camera: Camera3D, center: Vector2, radius: float, color: Color,
		progress: float = 1.0, spin: float = 0.0, alpha: float = 1.0, terrain: TerrainData = null) -> void:
	if progress <= 0.01 or alpha <= 0.01:
		return
	var s: ElectricUiStyle = style()
	var rings: Array = [[1.0, s.white, 2.5], [0.86, color, 4.0], [0.5, color.lightened(0.3), 1.5]]
	for k: int in rings.size():
		var ring: Array = rings[k]
		trace(canvas, ground_arc(camera, center, radius * ring[0], spin * (1.0 if k % 2 == 0 else -1.3), progress, terrain), ring[1], ring[2], alpha)
	var outer: PackedVector2Array = ground_circle(camera, center, radius, 48, terrain)
	var inner: PackedVector2Array = ground_circle(camera, center, radius * 0.92, 48, terrain)
	for k: int in int(48 * progress):
		if k % 4 == 0:
			var i: int = int(fposmod(k + spin * 8.0, 48.0))
			canvas.draw_line(outer[i], inner[i], Color(s.white, alpha * 0.8), 2.5, true)


# --- Per i nodi dell'interfaccia (Label, barre, caselle) ---------------------------------

static var _theme: Theme = null


## Una casella inclinata per i nodi (PanelContainer, barre): fondo, bordo e, se
## glow ha colore, la luce attorno (ombra colorata). skew: inclinazione rispetto
## all'altezza (0 = dritta).
static func box(fill: Color, border: Color = Color(0, 0, 0, 0), glow: Color = Color(0, 0, 0, 0),
		skew: float = 0.2, border_width: int = 2, margin: float = 10.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.skew = Vector2(skew, 0.0)
	style.anti_aliasing = true
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(border_width)
	if glow.a > 0.0:
		style.shadow_color = glow
		style.shadow_size = 10
	style.set_content_margin_all(margin)
	# Con l'inclinazione i lati sporgono: un po' di spazio in più ai lati.
	style.content_margin_left = margin + 8.0
	style.content_margin_right = margin + 8.0
	return style


## Le due caselle di una barra (sfondo, riempimento) del colore color.
static func bar_styles(color: Color, skew: float = 0.6) -> Array[StyleBoxFlat]:
	var s: ElectricUiStyle = style()
	var back: StyleBoxFlat = box(Color(0.0, 0.0, 0.0, 0.55), Color(s.white, 0.55), Color(color, 0.25), skew, 2, 0.0)
	var fill: StyleBoxFlat = box(color, Color(color.lightened(0.5), 1.0), Color(0, 0, 0, 0), skew, 1, 0.0)
	return [back, fill]


## Mette la veste a una barra: sfondo scuro col bordo bianco, riempimento colorato.
static func dress_bar(bar: ProgressBar, color: Color, skew: float = 0.6) -> void:
	var styles: Array[StyleBoxFlat] = bar_styles(color, skew)
	bar.add_theme_stylebox_override(&"background", styles[0])
	bar.add_theme_stylebox_override(&"fill", styles[1])


## Mette la veste a una scritta: carattere (titolo in corsivo o piccolo),
## grandezza, colore e bordo scuro per leggerla sopra il gioco.
static func dress_label(label: Label, size: int, color: Color, title: bool = false, outline: int = -1) -> void:
	label.add_theme_font_override(&"font", title_font() if title else small_font())
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override(&"outline_size", outline if outline >= 0 else maxi(int(size / 5.0), 4))


## Il tema comune: caratteri della veste per tutte le scritte che non ne hanno
## uno loro, col bordo scuro.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = small_font()
	_theme.set_color(&"font_outline_color", &"Label", Color(0.0, 0.0, 0.0, 0.9))
	_theme.set_constant(&"outline_size", &"Label", 5)
	_theme.set_color(&"font_outline_color", &"Button", Color(0.0, 0.0, 0.0, 0.9))
	_theme.set_constant(&"outline_size", &"Button", 4)
	return _theme


## Mette la veste a un bottone (carte, scelte): casella inclinata del colore
## accent con la luce attorno; il mouse sopra la accende col bordo bianco;
## dim = spento (non si può scegliere).
static func dress_button(button: Button, accent: Color, dim_it: bool = false, skew: float = 0.06) -> void:
	var s: ElectricUiStyle = style()
	var tint: Color = vivid(accent)
	var base: Color = Color(dim(tint).darkened(0.12), 0.95)
	if dim_it:
		base = Color(0.3, 0.3, 0.33, 0.9)
		tint = Color(0.55, 0.55, 0.58)
	var normal: StyleBoxFlat = box(base, tint, Color(tint, 0.25), skew, 3, 16.0)
	var hover: StyleBoxFlat = box(Color(tint.darkened(0.12), 0.97) if not dim_it else base, s.white, Color(tint, 0.5), skew, 4, 16.0)
	hover.shadow_size = 18
	var pressed: StyleBoxFlat = box(Color(tint.darkened(0.15), 0.97), s.white, Color(tint, 0.6), skew, 4, 16.0)
	for state: StringName in [&"normal", &"focus"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", box(Color(0.25, 0.25, 0.28, 0.85), Color(0.5, 0.5, 0.55), Color(0, 0, 0, 0), skew, 2, 16.0))
	button.add_theme_font_override(&"font", title_font())
	for key: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(key, s.white)
	button.add_theme_color_override(&"font_disabled_color", Color(s.white, 0.4))
	button.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	button.add_theme_constant_override(&"outline_size", 5)

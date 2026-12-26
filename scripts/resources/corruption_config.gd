class_name CorruptionConfig
extends Resource
## La corruzione dei nemici: gli sprite dei mostri carini passati in uno shader
## (shaders/corruption.gdshaderinc) che li fa diventare una sagoma viola con un
## velo che si muove piano e gli occhi rossi. Decisione di Davide del
## 2026-12-03: sui nemici solo viola e occhi rossi, nessun altro colore
## (l'elemento si riconosce dall'icona sopra il nemico e dall'ondata).
## I valori veri sono in data/config/corruption.tres.

## I tre viola dell'orda (scuro, medio, chiaro: art/palette.hex).
## Dove si guarda un disegno senza occhi segnati.
const NO_EYES: Vector2 = Vector2(0.5, 0.35)

@export var horde_tones: PackedColorArray = PackedColorArray()
## Il contorno, quasi nero.
@export var outline_color: Color = Color.BLACK

@export_group("Occhi")
## Gli occhi dei nemici sono SEMPRE rossi, in tutti gli stadi, anche élite e
## boss (deciso da Davide il 2026-12-03): qui ci sono solo il rosso e il suo
## bagliore, non c'è un modo per spegnerli. Dove sono gli occhi di ogni
## sprite: eyes (data/config/eyes.tres).
@export var eyes: EyeMap
## Il rosso degli occhi e il colore del loro centro, più acceso.
@export var eye_color: Color = Color(1.0, 0.1, 0.08)
@export var eye_hot_color: Color = Color(1.0, 0.65, 0.5)
## Forza del bagliore attorno agli occhi (il rosso dell'occhio c'è sempre).
@export_range(0.0, 3.0, 0.05) var eye_glow: float = 1.0
## Fin dove arriva il bagliore, in raggi dell'occhio.
@export_range(1.0, 4.0, 0.1) var eye_glow_reach: float = 2.0
## Raggio minimo di un occhio (quota del lato dello sprite): gli occhi piccoli
## si allargano fin qui, perché si vedano anche in mezzo all'orda.
@export_range(0.0, 0.1, 0.005) var eye_min_radius: float = 0.025
## Lato della maschera degli occhi in pixel.
@export var eye_mask_size: int = 128

@export_group("Varianti")
@export var styles: Array[CorruptionStyle] = []
## La variante usata nel gioco (posizione in styles).
@export var chosen_style: int = 0

@export_group("Purificazione (patto)")
## Patto di reclutamento fatto: l'élite sconfitto "torna carino" in tanti
## secondi di gioco, poi sparisce in una luce. È l'unico caso in cui gli occhi
## rossi si spengono: la creatura non è più corrotta.
@export var purify_seconds: float = 0.0
## In quale parte di quel tempo svanisce la corruzione (0-1); nel resto lo
## sprite vero si schiarisce fino alla luce.
@export_range(0.05, 1.0, 0.05) var purify_fade_share: float = 0.6
## Quanto si schiarisce alla fine (0 = niente, 1 = bianco).
@export_range(0.0, 1.0, 0.05) var purify_glow: float = 0.8


## La maschera degli occhi di uno sprite: 1 al centro di un occhio, 0,5 sul
## bordo, poi scende a 0 fino a eye_glow_reach raggi (il bagliore). Le
## coordinate sono quelle del disegno nel file: lo specchio lo fa lo shader.
func eye_mask(texture: Texture2D) -> Image:
	var eye_points: PackedVector3Array = eyes.eyes_for(texture) if eyes != null else PackedVector3Array()
	var n: int = eye_mask_size
	var values: PackedByteArray = PackedByteArray()
	values.resize(n * n)
	values.fill(0)
	for eye: Vector3 in eye_points:
		var radius: float = maxf(eye.z, eye_min_radius)
		var reach: float = radius * eye_glow_reach
		# Si guardano solo i pixel attorno all'occhio, fin dove arriva il bagliore.
		var x0: int = clampi(floori((eye.x - reach) * n), 0, n - 1)
		var x1: int = clampi(ceili((eye.x + reach) * n), 0, n - 1)
		var y0: int = clampi(floori((eye.y - reach) * n), 0, n - 1)
		var y1: int = clampi(ceili((eye.y + reach) * n), 0, n - 1)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var point: Vector2 = Vector2((x + 0.5) / n, (y + 0.5) / n)
				var d: float = point.distance_to(Vector2(eye.x, eye.y)) / radius
				var v: float = 0.5 + 0.5 * (1.0 - d) if d < 1.0 \
						else 0.5 * maxf(0.0, 1.0 - (d - 1.0) / maxf(eye_glow_reach - 1.0, 0.01))
				var byte: int = int(v * 255.0 + 0.5)
				if byte > values[y * n + x]:
					values[y * n + x] = byte
	var mask: Image = Image.create_from_data(n, n, false, Image.FORMAT_L8, values)
	mask.generate_mipmaps()
	return mask


## A metà fra gli occhi di un disegno, da 0 a 1 (se non sono segnati: in alto).
func eyes_middle(texture: Texture2D, mirrored: bool) -> Vector2:
	var points: PackedVector3Array = eyes.eyes_for(texture) if eyes != null else PackedVector3Array()
	var at: Vector2 = Vector2.ZERO
	for eye: Vector3 in points:
		at += Vector2(eye.x, eye.y) / points.size()
	if points.is_empty():
		at = NO_EYES
	return Vector2(1.0 - at.x, at.y) if mirrored else at


## Il disegno di una creatura com'è nell'orda, per le schermate: sagoma nei tre viola e
## occhi rossi. side = il lato al massimo, in pixel.
func picture(sprite: Texture2D, side: int) -> Texture2D:
	var from: Image = sprite.get_image()
	if from.is_compressed():
		from.decompress()
	from.convert(Image.FORMAT_RGBA8)
	if from.get_width() > side:
		from.resize(side, side, Image.INTERPOLATE_LANCZOS)
	var soft: Image = from.duplicate()
	soft.resize(24, 24, Image.INTERPOLATE_LANCZOS)
	soft.resize(from.get_width(), from.get_height(), Image.INTERPOLATE_CUBIC)
	var mask: Image = eye_mask(sprite)
	mask.resize(from.get_width(), from.get_height(), Image.INTERPOLATE_BILINEAR)
	for y: int in from.get_height():
		for x: int in from.get_width():
			var alpha: float = from.get_pixel(x, y).a
			if alpha > 0.0:
				var light: float = clampf(soft.get_pixel(x, y).get_luminance() * 1.6, 0.0, 1.0) * (horde_tones.size() - 1)
				var low: int = mini(int(light), horde_tones.size() - 2)
				var color: Color = horde_tones[low].lerp(horde_tones[low + 1], light - low)
				var eye: float = mask.get_pixel(x, y).r
				color = color.lerp(eye_color.lerp(eye_hot_color, eye * eye * 0.5), clampf(eye * 1.6, 0.0, 1.0))
				from.set_pixel(x, y, Color(color, alpha))
	return ImageTexture.create_from_image(from)


## Accende la corruzione su un materiale dei nemici, con la variante index
## (-1 = quella scelta per il gioco). Gli occhi rossi non dipendono dalla variante.
func apply(material: ShaderMaterial, index: int = -1) -> void:
	var style: CorruptionStyle = styles[chosen_style if index < 0 else index]
	material.set_shader_parameter(&"corruption_on", true)
	material.set_shader_parameter(&"horde_tones", horde_tones)
	material.set_shader_parameter(&"corruption_outline", outline_color)
	material.set_shader_parameter(&"eye_color", eye_color)
	material.set_shader_parameter(&"eye_hot_color", eye_hot_color)
	material.set_shader_parameter(&"eye_glow", eye_glow)
	material.set_shader_parameter(&"feature_blur", style.feature_blur)
	material.set_shader_parameter(&"light_slope", style.light_slope)
	material.set_shader_parameter(&"tone_contrast", style.tone_contrast)
	material.set_shader_parameter(&"tone_lift", style.tone_lift)
	material.set_shader_parameter(&"tone_low", style.tone_low)
	material.set_shader_parameter(&"tone_high", style.tone_high)
	material.set_shader_parameter(&"tone_softness", style.tone_softness)
	material.set_shader_parameter(&"body_brightness", style.body_brightness)
	material.set_shader_parameter(&"blot_amount", style.blot_amount)
	material.set_shader_parameter(&"blot_color", style.blot_color)
	material.set_shader_parameter(&"blot_scale", style.blot_scale)
	material.set_shader_parameter(&"blot_speed", style.blot_speed)
	material.set_shader_parameter(&"blot_threshold", style.blot_threshold)
	material.set_shader_parameter(&"blot_softness", style.blot_softness)
	material.set_shader_parameter(&"blot_edge_color", style.blot_edge_color)
	material.set_shader_parameter(&"blot_edge", style.blot_edge)
	material.set_shader_parameter(&"vein_amount", style.vein_amount)
	material.set_shader_parameter(&"vein_color", style.vein_color)
	material.set_shader_parameter(&"vein_scale", style.vein_scale)
	material.set_shader_parameter(&"vein_width", style.vein_width)
	material.set_shader_parameter(&"vein_speed", style.vein_speed)
	material.set_shader_parameter(&"vein_pulse_speed", style.vein_pulse_speed)
	material.set_shader_parameter(&"pattern_anchor_scale", style.pattern_anchor_scale)
	material.set_shader_parameter(&"outline_width", style.outline_width)
	material.set_shader_parameter(&"outline_strength", style.outline_strength)
	material.set_shader_parameter(&"rim_width", style.rim_width)
	material.set_shader_parameter(&"rim_strength", style.rim_strength)
	material.set_shader_parameter(&"rim_color", style.rim_color)
	material.set_shader_parameter(&"rim_light_side", style.rim_light_side)

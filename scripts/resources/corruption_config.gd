class_name CorruptionConfig
extends Resource
## La corruzione dei nemici: gli sprite dei mostri carini passati in uno shader
## (shaders/corruption.gdshaderinc) che li fa viola, ne copre le fattezze e
## lascia acceso solo un dettaglio del colore del loro elemento (l'"accento").
## I valori veri sono in data/config/corruption.tres.
##
## L'accento: per ogni sprite si sceglie, una volta all'avvio, quali punti
## somigliano di più al colore del suo elemento (stessa tinta, colore pieno e
## acceso). Si tiene la quota accent_share della sagoma con il punteggio più
## alto, così ogni nemico ha un accento grande più o meno uguale, anche quando
## tutto il corpo è del colore dell'elemento (resta la parte più accesa) o
## quasi niente lo è (resta la parte più viva). Il risultato è una piccola
## immagine in scala di grigi (la "maschera"), che lo shader legge accanto allo
## sprite: 0,5 = al limite, 1 = accento pieno.

## I tre viola dell'orda (scuro, medio, chiaro: art/palette.hex).
@export var horde_tones: PackedColorArray = PackedColorArray()
## Il contorno, quasi nero.
@export var outline_color: Color = Color.BLACK
## Le scale di colore degli elementi (le stesse degli effetti) e quali gradini
## usa l'accento: scuro, medio, chiaro (da 0 a 7).
@export var ramps: VfxRamps
@export_range(0, 7) var accent_dark_step: int = 2
@export_range(0, 7) var accent_mid_step: int = 4
@export_range(0, 7) var accent_light_step: int = 6

@export_group("Maschera dell'accento")
## Lato della maschera in pixel (lo sprite è da 256: la maschera è più piccola
## e lo shader la ingrandisce sfumata, così l'accento è fatto a macchie e non a puntini).
@export var mask_size: int = 64
## Quota della sagoma che diventa accento.
@export_range(0.0, 0.5, 0.01) var accent_share: float = 0.1
## Quanto può essere diversa la tinta da quella dell'elemento (0,5 = qualunque).
@export_range(0.0, 0.5, 0.01) var hue_tolerance: float = 0.1
## Da che saturazione e luminosità un punto comincia a contare, e in quanto
## sale al massimo.
@export_range(0.0, 1.0, 0.01) var saturation_floor: float = 0.25
@export_range(0.01, 1.0, 0.01) var saturation_range: float = 0.4
@export_range(0.0, 1.0, 0.01) var value_floor: float = 0.25
@export_range(0.01, 1.0, 0.01) var value_range: float = 0.5
## Sotto questa saturazione l'elemento è "grigio" (Metallo): contano i punti
## grigi e chiari, da grey_value_floor in su.
@export_range(0.0, 1.0, 0.01) var grey_element_saturation: float = 0.25
@export_range(0.0, 1.0, 0.01) var grey_value_floor: float = 0.45
## Quanto conta un colore vivo qualunque, anche se non è dell'elemento: così
## anche chi non ha niente del suo colore ha un accento.
@export_range(0.0, 1.0, 0.01) var vivid_weight: float = 0.25
## Punteggio minimo per essere accento, anche se rientra nella quota.
@export_range(0.0, 1.0, 0.01) var min_score: float = 0.08
## Quanto si sfuma la maschera con i vicini (0 = niente).
@export_range(0.0, 1.0, 0.05) var mask_blur: float = 0.5

@export_group("Varianti")
@export var styles: Array[CorruptionStyle] = []
## La variante usata nel gioco (posizione in styles).
@export var chosen_style: int = 0


## La maschera dell'accento di uno sprite il cui elemento ha il colore element.
func accent_mask(texture: Texture2D, element: Color) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	# Rimpicciolita: i punti trasparenti sono neri, quindi diviso l'alfa torna
	# il colore medio dei punti pieni.
	image.resize(mask_size, mask_size, Image.INTERPOLATE_BILINEAR)
	var n: int = mask_size
	var raw: PackedFloat32Array = PackedFloat32Array()
	raw.resize(n * n)
	var alpha: PackedFloat32Array = PackedFloat32Array()
	alpha.resize(n * n)
	var grey_element: bool = element.s < grey_element_saturation
	for y: int in n:
		for x: int in n:
			var c: Color = image.get_pixel(x, y)
			alpha[y * n + x] = c.a
			if c.a < 0.05:
				continue
			var pure: Color = Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0))
			raw[y * n + x] = _score(pure, element, grey_element) * minf(c.a * 2.0, 1.0)
	# Sfumata coi vicini, così l'accento fa macchie intere.
	var score: PackedFloat32Array = PackedFloat32Array()
	score.resize(n * n)
	var opaque: PackedFloat32Array = PackedFloat32Array()
	for y: int in n:
		for x: int in n:
			var sum: float = 0.0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					sum += raw[clampi(y + dy, 0, n - 1) * n + clampi(x + dx, 0, n - 1)]
			var value: float = lerpf(raw[y * n + x], sum / 9.0, mask_blur)
			score[y * n + x] = value
			if alpha[y * n + x] > 0.5:
				opaque.append(value)
	var threshold: float = min_score
	if not opaque.is_empty():
		opaque.sort()
		var at: int = clampi(int(opaque.size() * (1.0 - accent_share)), 0, opaque.size() - 1)
		threshold = maxf(opaque[at], min_score)
	var mask: Image = Image.create(n, n, false, Image.FORMAT_L8)
	for y: int in n:
		for x: int in n:
			var v: float = clampf(score[y * n + x] / threshold * 0.5, 0.0, 1.0)
			mask.set_pixel(x, y, Color(v, v, v))
	mask.generate_mipmaps()
	return mask


# Quanto un colore somiglia all'elemento (0 = per niente).
func _score(c: Color, element: Color, grey_element: bool) -> float:
	var same: float = 0.0
	if grey_element:
		same = clampf(1.0 - c.s / grey_element_saturation, 0.0, 1.0) \
				* clampf((c.v - grey_value_floor) / maxf(1.0 - grey_value_floor, 0.01), 0.0, 1.0)
	else:
		var hue_gap: float = absf(c.h - element.h)
		hue_gap = minf(hue_gap, 1.0 - hue_gap)
		same = clampf(1.0 - hue_gap / maxf(hue_tolerance, 0.001), 0.0, 1.0) \
				* clampf((c.s - saturation_floor) / saturation_range, 0.0, 1.0) \
				* clampf((c.v - value_floor) / value_range, 0.0, 1.0)
	return same + vivid_weight * c.s * c.v * c.v


## Dà allo shader i colori dell'accento di ogni elemento, nell'ordine della
## tabella degli elementi (il primo posto è "nessuno").
func apply_elements(material: ShaderMaterial, elements: Array[TypeData]) -> void:
	var dark: PackedColorArray = PackedColorArray([Color.BLACK])
	var mid: PackedColorArray = PackedColorArray([Color.BLACK])
	var light: PackedColorArray = PackedColorArray([Color.BLACK])
	for element: TypeData in elements:
		var row: int = ramps.types.find(element)
		if row < 0:
			row = ramps.row_of(element.color)
		var ramp: PackedColorArray = ramps.ramps[row]
		dark.append(ramp[accent_dark_step])
		mid.append(ramp[accent_mid_step])
		light.append(ramp[accent_light_step])
	material.set_shader_parameter(&"accent_dark", dark)
	material.set_shader_parameter(&"accent_mid", mid)
	material.set_shader_parameter(&"accent_light", light)


## Accende la corruzione su un materiale dei nemici, con la variante index
## (-1 = quella scelta per il gioco).
func apply(material: ShaderMaterial, index: int = -1) -> void:
	var style: CorruptionStyle = styles[chosen_style if index < 0 else index]
	material.set_shader_parameter(&"corruption_on", true)
	material.set_shader_parameter(&"horde_tones", horde_tones)
	material.set_shader_parameter(&"corruption_outline", outline_color)
	material.set_shader_parameter(&"feature_cover", style.feature_cover)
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
	material.set_shader_parameter(&"pattern_anchor_scale", style.pattern_anchor_scale)
	material.set_shader_parameter(&"outline_width", style.outline_width)
	material.set_shader_parameter(&"outline_strength", style.outline_strength)
	material.set_shader_parameter(&"rim_width", style.rim_width)
	material.set_shader_parameter(&"rim_strength", style.rim_strength)
	material.set_shader_parameter(&"rim_color", style.rim_color)
	material.set_shader_parameter(&"rim_light_side", style.rim_light_side)
	material.set_shader_parameter(&"accent_threshold", style.accent_threshold)
	material.set_shader_parameter(&"accent_softness", style.accent_softness)
	material.set_shader_parameter(&"accent_glow", style.accent_glow)
	material.set_shader_parameter(&"accent_detail", style.accent_detail)
	material.set_shader_parameter(&"accent_pulse", style.accent_pulse)
	material.set_shader_parameter(&"accent_pulse_speed", style.accent_pulse_speed)
	material.set_shader_parameter(&"accent_halo", style.accent_halo)
	material.set_shader_parameter(&"accent_halo_blur", style.accent_halo_blur)

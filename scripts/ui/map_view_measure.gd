class_name MapViewMeasure
extends RefCounted
## Le immagini della vetrina della mappa: come si catturano e come si misurano. Le
## usano i controlli di map_view_test.gd (che decide i limiti), MapViewArena e
## MapChecksWater. Le immagini sono FORMAT_RGB8.

## Sotto questa luminosità un pixel conta come nero.
const BLACK_LUMA: float = 0.02
## Per count_soft: un pixel sta in una sfumatura morbida se, lungo la riga o lungo
## la colonna, il colore (la somma dei tre canali) continua a salire, o a
## scendere, da SOFT_GAP * 2 pixel prima a SOFT_GAP * 2 pixel dopo, di almeno
## SOFT_LEAST in tutto, senza che fra lui e i quattro vicini ci sia un salto più
## grande di un terzo di quel totale. Il bordo di una forma netta è largo un
## pixel o due, quindi o non sale così a lungo o fa un salto: non conta.
const SOFT_GAP: int = 4
const SOFT_LEAST: int = 4


## L'immagine di uno schermo, dopo che le ultime modifiche sono state disegnate.
static func grab(screen: Viewport) -> Image:
	# Due fotogrammi: nel primo le modifiche arrivano al disegno, il secondo è finito.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = screen.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


## La differenza media fra due immagini, per canale di colore, su 255.
static func mean_difference(image: Image, other: Image) -> float:
	# compute_image_metrics fa la media su quattro canali, contando anche la
	# trasparenza, che qui è sempre uguale: si riporta ai tre del colore.
	return image.compute_image_metrics(other, false)["mean"] * 4.0 / 3.0


## Quanti pixel sono del colore del vuoto (magenta pieno).
static func count_void(image: Image) -> int:
	return void_pixels(image).size()


## Quali pixel sono del colore del vuoto: il loro numero d'ordine, riga dopo riga.
static func void_pixels(image: Image) -> PackedInt32Array:
	var bytes: PackedByteArray = image.get_data()
	var found := PackedInt32Array()
	# Un rosso pieno è raro: si salta dall'uno all'altro, e solo lì si guardano verde e blu.
	var at: int = bytes.find(255)
	while at >= 0:
		if at % 3 == 0 and bytes[at + 1] == 0 and bytes[at + 2] == 255:
			found.append(at / 3)
			at = bytes.find(255, at + 3)
		else:
			at = bytes.find(255, at + 1)
	return found


## Quanti pixel di un'immagine stanno dentro una sfumatura morbida (vedi SOFT_GAP).
static func count_soft(image: Image) -> int:
	var width: int = image.get_width()
	var height: int = image.get_height()
	var bytes: PackedByteArray = image.get_data()
	var value := PackedInt32Array()
	value.resize(width * height)
	for i: int in value.size():
		value[i] = bytes[i * 3] + bytes[i * 3 + 1] + bytes[i * 3 + 2]
	var count: int = 0
	var margin: int = SOFT_GAP * 2
	var down: int = SOFT_GAP * width
	for y: int in range(margin, height - margin):
		for x: int in range(margin, width - margin):
			var at: int = y * width + x
			var here: int = value[at]
			# Quasi tutti i pixel si scartano qui: stanno su una tinta piatta.
			var along_row: bool = (value[at - SOFT_GAP] - here) * (here - value[at + SOFT_GAP]) > 0
			var along_column: bool = (value[at - down] - here) * (here - value[at + down]) > 0
			if ((along_row and _is_soft(value, at, 1, width))
					or (along_column and _is_soft(value, at, width, width))):
				count += 1
	return count


## Vero se il pixel `at` sta in una rampa morbida lungo `stride` (1 = la riga,
## `width` = la colonna).
static func _is_soft(value: PackedInt32Array, at: int, stride: int, width: int) -> bool:
	var gap: int = SOFT_GAP * stride
	var here: int = value[at]
	var rising: int = signi(value[at + gap] - here)
	if (signi(here - value[at - gap]) != rising or signi(value[at - gap] - value[at - 2 * gap]) != rising
			or signi(value[at + 2 * gap] - value[at + gap]) != rising):
		return false
	var total: int = absi(value[at + 2 * gap] - value[at - 2 * gap])
	var jump: int = maxi(maxi(absi(value[at + 1] - here), absi(value[at - 1] - here)),
			maxi(absi(value[at + width] - here), absi(value[at - width] - here)))
	return total >= SOFT_LEAST and jump * 3 <= total


## Di un'immagine: luminosità media, saturazione media (quella di Color.s),
## quota dei pixel quasi neri.
static func image_stats(image: Image) -> Vector3:
	var bytes: PackedByteArray = image.get_data()
	var luma_sum: float = 0.0
	var saturation_sum: float = 0.0
	var black: int = 0
	var black_below: float = BLACK_LUMA * 255.0
	for at: int in range(0, bytes.size(), 3):
		var red: int = bytes[at]
		var green: int = bytes[at + 1]
		var blue: int = bytes[at + 2]
		var luma: float = 0.2126 * red + 0.7152 * green + 0.0722 * blue
		luma_sum += luma
		if luma < black_below:
			black += 1
		var top: int = maxi(red, maxi(green, blue))
		if top > 0:
			saturation_sum += float(top - mini(red, mini(green, blue))) / top
	var pixels: float = bytes.size() / 3.0
	return Vector3(luma_sum / 255.0 / pixels, saturation_sum / pixels, black / pixels)

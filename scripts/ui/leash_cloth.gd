class_name LeashCloth
extends MeshInstance3D
## La stoffa di "Al guinzaglio": una striscia di sciarpa dal collo di chi è preso fino a chi la tira, rifatta a ogni
## fotogramma perché i due capi si muovono. Tesa è dritta e stretta in mezzo; molle fa la pancia. Attorno al collo di un
## mostro, che la sciarpa non ce l'ha, fa anche un giro: la metà davanti si vede, quella dietro la copre lui.
## La comanda DuelLeash.

const CLOTH_SHADER: Shader = preload("res://shaders/leash_cloth.gdshader")
## In quanti pezzi è divisa per il lungo, e il giro attorno al collo.
const PIECES: int = 12
const TURNS: int = 14
const ACROSS: int = 4
## Quanto è larga ai capi e in mezzo quando è tesa.
const WIDE: Vector2 = Vector2(0.15, 0.085)
const LIGHT: Vector3 = Vector3(0.35, 0.85, 0.4)
## La trama: quanta stoffa ci sta in un'unità di larghezza.
const WEAVE_WIDE: float = 0.12

## La sciarpa del boss, ocra; e quanto la luce del duello accende una sciarpa rispetto al suo foglio.
const OWN_DARK: Color = Color(0.44, 0.31, 0.12)
const OWN_BRIGHT: Color = Color(0.80, 0.60, 0.22)
const GAIN: Vector2 = Vector2(0.92, 1.2)

## I due toni della stoffa.
var dark: Color = OWN_DARK
var bright: Color = OWN_BRIGHT
## Da dove a dove (nel mondo): due punti, o tre se in mezzo qualcuno la tiene.
var points: PackedVector3Array = PackedVector3Array()
## Quanto è molle: di quante unità pende in mezzo.
var sag: float = 0.0
## Quanto vibra, e a che punto è.
var hum: float = 0.0
var hum_time: float = 0.0
## Il giro attorno al collo: dove, com'è girato (x = di lato, y = lungo il collo, z = verso chi guarda) e quanto è largo
## (niente = non c'è).
var ring: Transform3D = Transform3D.IDENTITY
var ring_wide: float = 0.0

var _drawing: ImmediateMesh = ImmediateMesh.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _rough: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	top_level = true
	mesh = _drawing
	_paint.shader = CLOTH_SHADER
	extra_cull_margin = 4.0
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	for k: int in 128:
		_rough.append(dice.randf())


## Prende il colore di una sciarpa vera (null = quella del boss). other è un'altra sciarpa: dove i due fogli sono diversi c'è la
## stoffa, il resto è pelle e colletto.
func dye(scarf: Texture2D, other: Texture2D = null) -> void:
	dark = OWN_DARK
	bright = OWN_BRIGHT
	if scarf == null or other == null:
		return
	var tones: PackedColorArray = tones_of(scarf, other)
	dark = tones[0]
	bright = tones[1]


## Il tono in ombra e quello in luce di una sciarpa.
static func tones_of(scarf: Texture2D, other: Texture2D) -> PackedColorArray:
	var image: Image = scarf.get_image()
	var against: Image = other.get_image()
	if image == null or against == null:
		return PackedColorArray([OWN_DARK, OWN_BRIGHT])
	for one: Image in [image, against]:
		if one.is_compressed():
			one.decompress()
	var cloth: Array[Color] = []
	for y: int in range(0, image.get_height(), 3):
		for x: int in range(0, image.get_width(), 3):
			if not image.get_pixel(x, y).is_equal_approx(against.get_pixel(x, y)):
				cloth.append(image.get_pixel(x, y))
	if cloth.is_empty():
		return PackedColorArray([OWN_DARK, OWN_BRIGHT])
	cloth.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return PackedColorArray([_mean(cloth.slice(0, cloth.size() / 2 + 1)).linear_to_srgb() * GAIN.x, _mean(cloth.slice(cloth.size() * 2 / 3)).linear_to_srgb() * GAIN.y])


static func _mean(some: Array[Color]) -> Color:
	var sum: Color = Color(0.0, 0.0, 0.0)
	for one: Color in some:
		sum += one / some.size()
	return sum


func fade(gone: float) -> void:
	_paint.set_shader_parameter(&"gone", gone)
	visible = gone < 1.0


func draw() -> void:
	_drawing.clear_surfaces()
	if points.size() < 2 and ring_wide <= 0.0:
		return
	_drawing.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _paint)
	var run: float = 0.0
	for part: int in points.size() - 1:
		_strip(points[part], points[part + 1], run, part == 0, part == points.size() - 2)
		run += points[part].distance_to(points[part + 1])
	if ring_wide > 0.0:
		_loop()
	_drawing.surface_end()


# Un pezzo teso fra due mani.
func _strip(from: Vector3, to: Vector3, run: float, starts: bool, ends: bool) -> void:
	var long: float = maxf(from.distance_to(to), 0.01)
	var way: Vector3 = (to - from) / long
	var side: Vector3 = way.cross(Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT).normalized()
	var up: Vector3 = side.cross(way).normalized()
	var rows: Array[PackedVector3Array] = []
	for k: int in PIECES + 1:
		var x: float = float(k) / PIECES
		var arch: float = 4.0 * x * (1.0 - x)
		var at: Vector3 = from.lerp(to, x) + Vector3.DOWN * sag * arch + up * hum * sin(x * PI * 3.0) * sin(hum_time * 46.0)
		# Un nodo in fondo, dove la stringono; molle si apre.
		var wide: float = lerpf(WIDE.x, WIDE.y, arch) * lerpf(0.9, 1.12, _rough[k]) * (1.0 + minf(sag, 0.6) * 0.7)
		if (k == 0 and starts and ring_wide > 0.0) or (k == PIECES and ends):
			wide *= 0.6
		rows.append(_row(at, way, up, side, wide, 0.55 * sin((run + x * long) * 0.9), k))
	_weave(rows, run, long)


# Il giro attorno al collo.
func _loop() -> void:
	var rows: Array[PackedVector3Array] = []
	var round: float = ring_wide * 0.5
	for k: int in TURNS + 1:
		var angle: float = TAU * k / TURNS
		var out: Vector3 = (ring.basis.x * cos(angle) + ring.basis.z * sin(angle)).normalized()
		var at: Vector3 = ring.origin + ring.basis.x * cos(angle) * round + ring.basis.z * sin(angle) * round * 0.8 - ring.basis.y * 0.06 * sin(angle)
		var along: Vector3 = (ring.basis.z * cos(angle) - ring.basis.x * sin(angle)).normalized()
		rows.append(_row(at, along, ring.basis.y.normalized(), out, WIDE.x * clampf(ring_wide, 0.55, 1.3), 0.0, k % TURNS + 40))
	_weave(rows, 0.0, TAU * round)


# Una fila di punti di traverso: le pieghe vanno avanti e indietro.
func _row(at: Vector3, way: Vector3, up: Vector3, side: Vector3, wide: float, twist: float, seed_of: int) -> PackedVector3Array:
	var row: PackedVector3Array = PackedVector3Array()
	for c: int in ACROSS + 1:
		var high: float = (c * 2.0 / ACROSS - 1.0) * wide
		var deep: float = (0.055 if c % 2 == 0 else -0.045) * lerpf(0.7, 1.2, _rough[(seed_of * 5 + c) % _rough.size()])
		row.append(at + up.rotated(way, twist) * high + side.rotated(way, twist) * deep)
	return row


func _weave(rows: Array[PackedVector3Array], run: float, long: float) -> void:
	var last: int = rows.size() - 1
	for k: int in last:
		for c: int in ACROSS:
			var quad: Array[Vector3] = [rows[k][c], rows[k + 1][c], rows[k + 1][c + 1], rows[k][c + 1]]
			var face: Vector3 = (quad[1] - quad[0]).cross(quad[3] - quad[0]).normalized()
			var lit: float = absf(face.dot(LIGHT.normalized()))
			var tone: Color = dark.lerp(bright, clampf(0.25 + lit * 0.7 + (0.12 if c < ACROSS / 2 else -0.12), 0.0, 1.0))
			for v: int in [0, 1, 2, 0, 2, 3]:
				_drawing.surface_set_color(tone)
				_drawing.surface_set_uv(Vector2(run + long * (k + (1 if v == 1 or v == 2 else 0)) / last, (c + (1 if v >= 2 else 0)) * WEAVE_WIDE))
				_drawing.surface_add_vertex(quad[v])

class_name EnamelSheet
extends Control
## Un foglio di pezzi di smalto: si chiama begin, si aggiungono i pezzi dal fondo in su (flat, plate, gem,
## rays, cloth) e si chiude con commit. Li scolpisce lo shader enamel, tutti con un materiale solo.
## Si ridisegna solo quando si chiama commit. Le scritte vanno su un nodo sopra.

const SHADER: Shader = preload("res://shaders/enamel.gdshader")
enum Kind { FLAT, PLATE, GEM, RAYS, CLOTH }
## Quanti quadretti di dati ha un pezzo (quattro numeri l'uno) e quanti vertici al massimo.
const PARTS: int = 10
const MOST_POINTS: int = 12
const SHADOW_BY: Vector2 = Vector2(6.0, 9.0)
const THREAD_RIM: float = 4.0
## Un riempimento oltre l'uno: pieno fino alla punta.
const FULL: float = 1.5

var _data: PackedFloat32Array = PackedFloat32Array()
var _boxes: Array[Rect2] = []
var _capacity: int = 0
var _texture: ImageTexture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var coat: ShaderMaterial = ShaderMaterial.new()
	coat.shader = SHADER
	coat.set_shader_parameter(&"grid", Enamel.CONFIG.grid)
	material = coat


func begin() -> void:
	_data.clear()
	_boxes.clear()


func count() -> int:
	return _boxes.size()


## Un ritaglio di un colore solo.
func flat(points: PackedVector2Array, color: Color) -> void:
	_add(points, [Kind.FLAT, points.size(), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, color.r, color.g, color.b, 1.0, 0.0, 0.0, 0.0, 0.0])


## Una lastra o una lama: cornice larga frame_width pixel, smalto pieno fino a fill (0-1) lungo la linea da
## from a to, alto tall. trail = fin dove resta chiara la parte appena persa.
func plate(points: PackedVector2Array, tones: EnamelTones, frame_width: float, from: Vector2, to: Vector2, tall: float,
		fill: float = FULL, trail: float = 0.0, frame: EnamelTones = null, back: EnamelTones = null, drop: bool = true) -> void:
	if drop:
		flat(Enamel.shifted(points, SHADOW_BY), Enamel.CONFIG.shadow)
	_add(points, [Kind.PLATE, points.size(), Enamel.row_of(tones), Enamel.row_of(frame if frame != null else Enamel.CONFIG.iron),
			Enamel.row_of(back if back != null else Enamel.CONFIG.empty), fill if fill > 0.0 else -1.0, trail, 0.5,
			from.x, from.y, to.x, to.y, frame_width / Enamel.CONFIG.grid, tall, float(_boxes.size()), 0.0])


## Un filo: una barra sottile senza cornice, lunga e alta area, piena fino a fill (0-1). trail = fin dove resta
## chiara la parte appena persa.
func thread(at: Vector2, area: Vector2, tones: EnamelTones, fill: float, trail: float = 0.0, turn: float = 0.0) -> void:
	var cut: float = area.y * 0.5
	var rim: Vector2 = Vector2.ONE * THREAD_RIM
	flat(Enamel.blade(at - rim.rotated(turn), area + rim * 2.0, turn, cut, -3.0), Enamel.CONFIG.shadow)
	flat(Enamel.blade(at, area, turn, cut), Enamel.CONFIG.empty.tones[3])
	if trail > fill:
		flat(Enamel.blade(at, Vector2(area.x * minf(trail, 1.0), area.y), turn, cut), tones.tones[4])
	var long: float = area.x * clampf(fill, 0.0, 1.0)
	if long >= Enamel.CONFIG.grid:
		flat(Enamel.blade(at, Vector2(long, area.y), turn, minf(cut, long)), tones.tones[2])
		flat(Enamel.blade(at, Vector2(long, Enamel.CONFIG.grid), turn, minf(cut, long)), tones.tones[4])


## Una gemma nella sua montatura, piena dal basso fino a fill.
func gem(center: Vector2, radius: float, tones: EnamelTones, fill: float = 1.0, setting: float = 7.0, drop: bool = false,
		frame: EnamelTones = null) -> void:
	var reach: float = radius + setting
	if drop:
		flat(_diamond(center, reach + 5.0), Enamel.CONFIG.shadow)
	_add(_diamond(center, reach), [Kind.GEM, 4, Enamel.row_of(tones), Enamel.row_of(frame if frame != null else Enamel.CONFIG.iron),
			Enamel.row_of(Enamel.CONFIG.empty), fill, 0.0, 0.0, center.x, center.y, radius, 0.0,
			setting / Enamel.CONFIG.grid * 0.72, 0.0, 0.0, 0.0])


## Una scheggia di carta con dentro i raggi di un colore, che partono da center.
func rays(points: PackedVector2Array, tones: EnamelTones, center: Vector2, turn: float = 0.0, reach: float = 118.0, rim: float = 11.0) -> void:
	_add(points, [Kind.RAYS, points.size(), Enamel.row_of(tones), Enamel.row_of(_paper()), 0.0, 0.0, 0.0, 0.0,
			center.x, center.y, 0.0, 0.0, rim / Enamel.CONFIG.grid, reach, turn, 0.0])


## Un lembo di stoffa che pende, con la frangia in fondo.
func cloth(at: Vector2, area: Vector2, tones: EnamelTones, seed_number: float = 0.0) -> void:
	var points: PackedVector2Array = PackedVector2Array([at, at + Vector2(area.x, 4.0), at + Vector2(area.x - 14.0, area.y), at + Vector2(-12.0, area.y - 8.0)])
	flat(Enamel.shifted(points, Vector2(5.0, 6.0)), Enamel.CONFIG.shadow)
	_add(points, [Kind.CLOTH, 4, Enamel.row_of(tones), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, seed_number, 0.0])
	for k: int in int(area.x / 8.0):
		var top: Vector2 = points[3] + Vector2(k * 8.0 + 4.0, k * 64.0 / area.x - 2.0)
		var long: float = 12.0 + fposmod(sin(k * 12.9 + seed_number * 7.1) * 43.7, 1.0) * 12.0
		flat(PackedVector2Array([top, top + Vector2(4.0, 0.0), top + Vector2(3.0, long), top + Vector2(0.0, long)]), tones.tones[1])


func commit() -> void:
	if _boxes.is_empty():
		queue_redraw()
		return
	while _capacity < _boxes.size():
		_capacity = maxi(_capacity * 2, 32)
		_texture = null
	var full: PackedFloat32Array = _data.duplicate()
	full.resize(_capacity * PARTS * 4)
	var picture: Image = Image.create_from_data(PARTS, _capacity, false, Image.FORMAT_RGBAF, full.to_byte_array())
	if _texture == null:
		_texture = ImageTexture.create_from_image(picture)
		(material as ShaderMaterial).set_shader_parameter(&"shapes", _texture)
	else:
		_texture.update(picture)
	(material as ShaderMaterial).set_shader_parameter(&"palettes", Enamel.palettes())
	queue_redraw()


func _draw() -> void:
	for k: int in _boxes.size():
		var box: Rect2 = _boxes[k]
		var row: Vector2 = Vector2(k, 0.0)
		draw_primitive(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]),
				PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), PackedVector2Array([row, row, row, row]))


func _add(points: PackedVector2Array, numbers: Array) -> void:
	assert(points.size() <= MOST_POINTS)
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	var area: float = 0.0
	for k: int in points.size():
		box = box.expand(points[k])
		area += points[k].cross(points[(k + 1) % points.size()])
	_boxes.append(box.grow(Enamel.CONFIG.grid))
	_data.append_array(PackedFloat32Array(numbers))
	# Sempre nello stesso verso, perché lo shader sappia qual è la parte di fuori.
	for k: int in MOST_POINTS:
		var point: Vector2 = Vector2.ZERO
		if k < points.size():
			point = points[k] if area > 0.0 else points[points.size() - 1 - k]
		_data.append(point.x)
		_data.append(point.y)


static var _paper_tones: EnamelTones


static func _paper() -> EnamelTones:
	if _paper_tones == null:
		var colors: PackedColorArray = PackedColorArray()
		colors.resize(Enamel.TONES)
		colors.fill(Enamel.CONFIG.paper)
		_paper_tones = EnamelTones.of(colors)
	return _paper_tones


static func _diamond(center: Vector2, reach: float) -> PackedVector2Array:
	return PackedVector2Array([center - Vector2(0.0, reach), center + Vector2(reach * 0.94, 0.0), center + Vector2(0.0, reach), center - Vector2(reach * 0.94, 0.0)])

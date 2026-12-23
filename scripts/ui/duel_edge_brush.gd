class_name DuelEdgeBrush
extends RefCounted
## Disegna i bordi degli elementi (DuelEdge) attorno ai riquadri del duello. I
## triangoli di un profilo si calcolano una volta sola, sul disegno fermo: poi si
## spostano solo i punti, così un bordo che si muove non può rompersi.

const CURVE_STEPS: int = 4
## Di quanti pixel il bordo entra nel riquadro, perché non resti una fessura.
const OVERLAP: float = 3.0
## La coda che corre bassa: dove piega (parte della strada) e quanto scende (pixel).
const LOW_BEND: float = 0.72
const LOW_DIP: float = 50.0
## Quanto sporge il lato destro della carta rispetto al sinistro.
const FAR_SIDE: float = 0.24
## Quanto è sottile il filo sui lati lunghi, rispetto ai corti.
const RIM_LINE: float = 0.7

static var _shapes: Dictionary = {}


## I punti di un profilo (con le curve, se ne ha) e i suoi triangoli:
## [PackedVector2Array, PackedInt32Array]. Gli ultimi due punti sono il fondo.
static func shape_of(profile: PackedVector2Array, smooth: bool) -> Array:
	var key: Array = [profile, smooth]
	if _shapes.has(key):
		return _shapes[key]
	var points: PackedVector2Array = _curved(profile) if smooth else profile.duplicate()
	points.append(Vector2(1.0, -0.05))
	points.append(Vector2(0.0, -0.05))
	var out: Array = [points, Geometry2D.triangulate_polygon(points)]
	_shapes[key] = out
	return out


static func _curved(profile: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var last: int = profile.size() - 1
	for k: int in last:
		for step: int in CURVE_STEPS:
			out.append(profile[k].cubic_interpolate(profile[k + 1], profile[maxi(k - 1, 0)], profile[mini(k + 2, last)], float(step) / CURVE_STEPS))
	out.append(profile[last])
	return out


## Il bordo attorno a un riquadro inclinato come _slab: i due lati corti e, a
## pezzi, quelli lunghi. ink = il filo attorno, largo width.
static func around(canvas: CanvasItem, edge: DuelEdge, rect: Rect2, skew: float, color: Color, ink: Color, width: float, clock: float, force: float) -> void:
	var corners: PackedVector2Array = ElectricUi.shape(rect, skew * 0.5)
	# Prima tutti i fili, poi tutti i pieni: un filo non passa mai sopra al colore.
	for paint: Color in ([ink, color] as Array[Color]):
		var line: float = width if paint == ink else 0.0
		fringe(canvas, edge, edge.side, corners[3], corners[0], edge.side_depth, paint, line, clock, force)
		fringe(canvas, edge, edge.side, corners[2], corners[1], -edge.side_depth * FAR_SIDE, paint, line, clock + 3.7, force)
		if edge.rim.is_empty():
			continue
		var pieces: int = maxi(roundi(rect.size.x / edge.rim_step), 1)
		for k: int in pieces:
			var from: float = float(k) / pieces
			var to: float = float(k + 1) / pieces
			fringe(canvas, edge, edge.rim, corners[2].lerp(corners[3], from), corners[2].lerp(corners[3], to), edge.rim_depth, paint, line * RIM_LINE, clock + k * 1.3, force)
			if edge.rim_above:
				fringe(canvas, edge, edge.rim, corners[0].lerp(corners[1], from), corners[0].lerp(corners[1], to), edge.rim_depth, paint, line * RIM_LINE, clock + 5.0 + k * 1.7, force)


## Un profilo lungo il lato from-to; sporge alla sua sinistra, o a destra con
## depth negativo (così le fiamme salgono e le gocce scendono da tutt'e due le
## parti). line > 0 = solo il
## filo attorno, largo così.
static func fringe(canvas: CanvasItem, edge: DuelEdge, profile: PackedVector2Array, from: Vector2, to: Vector2, depth: float, color: Color, line: float, clock: float, force: float) -> void:
	if profile.size() < 3:
		return
	var shape: Array = shape_of(profile, edge.smooth)
	var along: Vector2 = to - from
	var out: Vector2 = along.orthogonal().normalized()
	var points: PackedVector2Array = (shape[0] as PackedVector2Array).duplicate()
	var last: int = points.size() - 2
	# Un dente si accorcia e torna: mai più lungo di com'è disegnato.
	for k: int in points.size():
		var point: Vector2 = points[k]
		var far: float = point.y * depth * (1.0 - edge.sway * force * (0.5 - 0.5 * _wave(edge, clock, point.x, k))) if k < last else -OVERLAP * signf(depth)
		points[k] = from + along * point.x + out * far
	if line > 0.0:
		canvas.draw_polyline(points.slice(0, last), color, line * 2.0)
		return
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), shape[1], points, colors)


# Quanto un dente è lungo adesso (-1, 1).
static func _wave(edge: DuelEdge, clock: float, at: float, k: int) -> float:
	if edge.jumpy:
		return fposmod(sin((floorf(clock * edge.pace) + 1.0) * 12.9898 + k * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
	return sin(TAU * (clock * edge.pace + at * edge.ripple))


## La coda: una pennellata da root (sottile) alla carta (larga), che cresce con
## share (0-1).
static func tail(canvas: CanvasItem, root: Vector2, end: Vector2, wide: float, color: Color, ink: Color, share: float, bend: float) -> void:
	if share <= 0.02 or root.distance_to(end) < 8.0:
		return
	# Da lontano (il domatore) corre bassa sul terreno e sale solo alla fine, così
	# non passa sopra a chi sta in mezzo.
	var low: float = 1.0 - smoothstep(0.3, 0.8, (root.y - end.y) / maxf(end.x - root.x, 1.0))
	var knee: Vector2 = Vector2(lerpf(root.x, end.x, lerpf(bend, LOW_BEND, low)), lerpf(end.y, root.y + LOW_DIP, low))
	var above: PackedVector2Array = PackedVector2Array()
	var below: PackedVector2Array = PackedVector2Array()
	var steps: int = 14
	var way: Vector2 = Vector2.ZERO
	for k: int in steps + 1:
		var t: float = share * k / steps
		var at: Vector2 = root.lerp(knee, t).lerp(knee.lerp(end, t), t)
		way = (knee - root).lerp(end - knee, t).orthogonal().normalized()
		var half: float = wide * 0.5 * pow(t, 0.8) + 1.0
		above.append(at + way * half)
		below.append(at - way * half)
	for paint: Color in ([ink, color] as Array[Color]):
		var grow: float = 6.0 if paint == ink else 0.0
		var points: PackedVector2Array = PackedVector2Array()
		var indices: PackedInt32Array = PackedInt32Array()
		for k: int in steps + 1:
			var side: Vector2 = (above[k] - below[k]).normalized() * grow
			points.append(above[k] + side)
			points.append(below[k] - side)
			if k > 0:
				indices.append_array([k * 2 - 2, k * 2 - 1, k * 2, k * 2 - 1, k * 2, k * 2 + 1])
		var colors: PackedColorArray = PackedColorArray()
		colors.resize(points.size())
		colors.fill(paint)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)

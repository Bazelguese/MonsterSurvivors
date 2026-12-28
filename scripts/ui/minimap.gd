class_name Minimap
extends CanvasLayer
## La minimappa a radar (decisa da Davide il 2026-12-21): un cerchio in alto a
## sinistra col domatore sempre al centro e il nord sempre in alto (non gira
## con la camera del Focus). Mostra l'orda a puntini, gli élite vivi (rombo;
## freccia sul bordo se sono più lontani del raggio), gli élite a terra a cui
## si può proporre il patto (cerchio dorato col tasto del patto), il riquadro
## di campo che la camera inquadra e il bordo dell'arena, o quello della mappa
## se ce n'è una, coi suoi ostacoli sotto i puntini: torrente (i guadi sono i
## varchi), pareti e massi. Sotto, il conteggio.
## Tutto arriva dai segnali: radar_changed, elites_changed,
## defeated_elites_changed ed enemy_count_changed dell'orda, position_changed
## del domatore. Nessuna domanda all'orda. Numeri in data/config/minimap.tres.
## Gira a tempo reale. I puntini si ridisegnano solo quando l'orda li manda;
## fra un invio e l'altro il loro foglio scorre col domatore.

@export var config: MinimapConfig:
	set(value):
		config = value
		_dashes = PackedVector2Array()
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
@export var arena: ArenaConfig
## La forma della mappa: il bordo è la linea su cui ci si ferma (vuoto, o senza
## quella linea = il quadrato dell'arena).
@export var map_shape: MapShape:
	set(value):
		var had_obstacles: bool = _has_obstacles()
		map_shape = value
		_dashes = PackedVector2Array()
		_water.clear()
		_rocks.clear()
		_obstacles_read = false
		if had_obstacles or _has_obstacles():
			_redraw_back()

## Il bordo sul radar: spessore, trattino (lungo quanto il vuoto dopo) e quanto
## resta dentro il cerchio, in pixel.
const BORDER_WIDTH: float = 2.5
const FOG_COLOR: Color = Color(0.5, 0.58, 0.62, 0.72)
const BORDER_DASH: float = 7.0
const BORDER_INSET: float = 2.0
## Quanti lati ha il cerchio con cui si tagliano gli ostacoli.
const ROUND_SIDES: int = 64
## Quanto deve scendere almeno uno sguardo (parte del suo passo) perché il radar ne segua il punto a terra.
const VIEW_FALL: float = 0.1

var _dots: DotCanvas
var _back: BackCanvas
var _tamer: Vector2 = Vector2.ZERO
var _dot_center: Vector2 = Vector2.ZERO  # dov'era il domatore quando l'orda ha mandato i puntini
var _enemy_count: int = -1
var _elites: PackedVector2Array = PackedVector2Array()
var _fog: bool = false
var _corpses: PackedVector2Array = PackedVector2Array()
# I luoghi della mappa (solo la prova della brughiera): dove, di che colore, quanto grandi.
var _landmarks: PackedVector2Array = PackedVector2Array()
var _landmark_colors: PackedColorArray = PackedColorArray()
var _landmark_sizes: PackedFloat32Array = PackedFloat32Array()
# Il segno messo sulla mappa della brughiera (INF = nessuno).
var _mark: Vector2 = Vector2.INF
var _view: PackedVector2Array = PackedVector2Array()  # il campo inquadrato, in pixel dal centro
# I trattini di tutto il bordo della mappa, a coppie di punti del mondo: si tagliano
# una volta sola, così camminando restano fermi sul terreno; da rifare (vuoti) se
# cambiano la mappa o i numeri del radar.
var _dashes: PackedVector2Array = PackedVector2Array()
# Quanto era lontano il trattino più vicino, e da dove lo si è misurato.
var _border_away: float = 0.0
var _border_from: Vector2 = Vector2.INF
# Gli ostacoli della mappa come contorni pieni, in punti del mondo: si preparano una volta
# per mappa, poi si tagliano solo sul cerchio.
var _water: Array[PackedVector2Array] = []
var _rocks: Array[PackedVector2Array] = []
var _obstacles_read: bool = false


## I puntini dell'orda: un foglio a parte, ridisegnato solo all'arrivo dei dati.
class DotCanvas extends Control:
	var points: PackedVector2Array = PackedVector2Array()  # in pixel dal centro
	var color: Color = Color.WHITE
	var dot: float = 2.0

	func _draw() -> void:
		var side: Vector2 = Vector2(dot, dot)
		for point: Vector2 in points:
			draw_rect(Rect2(point - side * 0.5, side), color)


## Sotto i puntini: fondo, ostacoli della mappa e griglia. Senza ostacoli si disegna una
## volta sola; se ci sono, ogni volta che il domatore si muove.
class BackCanvas extends Control:
	var owner_map: Minimap

	func _draw() -> void:
		owner_map._draw_back(self)


## Sopra i puntini: riquadro della camera, bordo dell'arena, bordo del cerchio,
## élite, corpi, domatore e conteggio.
class TopCanvas extends Control:
	var owner_map: Minimap

	func _draw() -> void:
		owner_map._draw_top(self)


var _top: TopCanvas


func _ready() -> void:
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_back = BackCanvas.new()
	_back.owner_map = self
	_dots = DotCanvas.new()
	_top = TopCanvas.new()
	_top.owner_map = self
	for canvas: Control in [_back, _dots, _top]:
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(canvas)
	if config == null:
		return
	_dots.color = config.horde_color
	_dots.dot = config.dot_size
	var holder: Vector2 = _center()
	_back.position = holder
	_top.position = holder
	_dots.position = holder


func _process(_delta: float) -> void:
	if config == null:
		return
	# I puntini scorrono col domatore fra un invio e l'altro.
	_dots.position = _center() + (_dot_center - _tamer) * _scale()
	var view: PackedVector2Array = _camera_view()
	if view != _view:
		_view = view
		_top.queue_redraw()


## Da collegare al segnale radar_changed dell'orda.
func on_radar_changed(center: Vector2, positions: PackedVector2Array) -> void:
	if config == null:
		return
	_dot_center = center
	var zoom: float = _scale()
	# Un po' dentro il bordo, così i puntini non lo coprono.
	var reach: float = config.radius - config.dot_size / maxf(zoom, 0.001)
	var points: PackedVector2Array = PackedVector2Array()
	for position: Vector2 in positions:
		var away: Vector2 = position - center
		if away.length_squared() <= reach * reach:
			points.append(away * zoom)
	_dots.points = points
	_dots.queue_redraw()


## Da collegare al segnale elites_changed dell'orda: gli élite vivi.
func on_elites_changed(_ids: PackedInt32Array, positions: PackedVector2Array, _hps: PackedFloat32Array, _max_hps: PackedFloat32Array,
		_staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, _downed: PackedByteArray, _heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	_elites = positions
	_redraw_top()


## Da collegare al segnale defeated_elites_changed dell'orda: gli élite a
## terra, a cui si può proporre il patto finché non spariscono.
func on_defeated_elites_changed(_ids: PackedInt32Array, positions: PackedVector2Array, _heights: PackedFloat32Array,
		_seconds_left: PackedFloat32Array, _seconds_total: PackedFloat32Array) -> void:
	_corpses = positions
	_redraw_top()


## Da collegare al segnale landmarks_changed di ZonesHud (prova della brughiera): i
## luoghi, sempre visibili; da lontano stanno sul bordo, nella loro direzione.
func on_landmarks_changed(positions: PackedVector2Array, colors: PackedColorArray, sizes: PackedFloat32Array) -> void:
	_landmarks = positions
	_landmark_colors = colors
	_landmark_sizes = sizes
	_redraw_top()


## Da collegare al segnale mark_moved di ZonesMark: la bandierina, dentro il cerchio al suo posto,
## se no sul bordo nella sua direzione.
func on_mark_moved(at: Vector2) -> void:
	_mark = at
	_redraw_top()


## Per le prove: dov'è la bandierina, in pixel dal centro (INF = non c'è).
func shown_mark() -> Vector2:
	return Vector2.INF if _mark == Vector2.INF else mark_at(_mark)


## Da collegare al segnale fog_changed di ZonesEvents (prova della brughiera): nella nebbia il
## radar non vede né orda né élite.
func on_fog_changed(active: bool) -> void:
	_fog = active
	_dots.visible = not active
	_redraw_top()


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	if count != _enemy_count:
		_enemy_count = count
		_redraw_top()


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer = Vector2(tamer_position.x, tamer_position.z)
	if _has_obstacles():
		_redraw_back()
	if not _elites.is_empty() or not _corpses.is_empty() or _mark != Vector2.INF or _arena_near():
		_redraw_top()


## La scritta sotto il cerchio ("NEMICI 214 · ÉLITE 2"; vuota se non si sa). Per le prove.
func count_text() -> String:
	if _fog:
		return "NEBBIA"
	if _enemy_count < 0:
		return ""
	var text: String = "NEMICI  %d" % _enemy_count
	if not _elites.is_empty():
		text += "  ·  ÉLITE  %d" % _elites.size()
	return text


## Quanti puntini dell'orda mostra adesso. Per le prove.
func dot_count() -> int:
	return _dots.points.size()


## Dove cade sul radar un punto del campo, in pixel dal centro: dentro il
## cerchio al suo posto, altrimenti sul bordo nella sua direzione.
func mark_at(world: Vector2) -> Vector2:
	var away: Vector2 = (world - _tamer) * _scale()
	var rim: float = config.diameter * 0.5
	return away if away.length() <= rim else away.normalized() * rim


## Vero se quel punto del campo è più lontano del raggio (sul radar è una freccia).
func is_outside(world: Vector2) -> bool:
	return world.distance_to(_tamer) > config.radius


## Quanti élite vivi e quanti corpi mostra. Per le prove.
func elite_count() -> int:
	return _elites.size()


func corpse_count() -> int:
	return _corpses.size()


## I trattini del bordo della mappa che il radar disegna adesso: coppie di punti del
## mondo, già tagliati sul cerchio. Vuoto se il bordo è lontano, o se è il quadrato.
func shown_border() -> PackedVector2Array:
	var shown: PackedVector2Array = PackedVector2Array()
	if config == null or not _has_outline():
		return shown
	_read_dashes()
	var reach: float = _reach()
	for k: int in range(0, _dashes.size(), 2):
		var from: Vector2 = _dashes[k] - _tamer
		var to: Vector2 = _dashes[k + 1] - _tamer
		if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to).length_squared() >= reach * reach:
			continue
		# Un capo fuori dal cerchio torna sul bordo del cerchio.
		var enter: float = Geometry2D.segment_intersects_circle(from, to, Vector2.ZERO, reach)
		var leave: float = Geometry2D.segment_intersects_circle(to, from, Vector2.ZERO, reach)
		shown.append(_tamer + (from.lerp(to, enter) if enter >= 0.0 and from.length() > reach else from))
		shown.append(_tamer + (to.lerp(from, leave) if leave >= 0.0 and to.length() > reach else to))
	return shown


## Il contorno del torrente che il radar disegna adesso, un lato alla volta: coppie di punti
## del mondo, già tagliate al cerchio, alla linea su cui ci si ferma e ai guadi.
func shown_water() -> PackedVector2Array:
	_read_obstacles()
	return _sides(_in_circle(_water))


## Il contorno di pareti e massi che il radar disegna adesso, come shown_water.
func shown_rocks() -> PackedVector2Array:
	_read_obstacles()
	return _sides(_in_circle(_rocks))


func _redraw_back() -> void:
	if _back != null:
		_back.queue_redraw()


func _redraw_top() -> void:
	if _top != null:
		_top.queue_redraw()


# Pixel per unità di campo.
func _scale() -> float:
	return config.diameter * 0.5 / maxf(config.radius, 0.001)


# Fin dove si disegnano bordo e ostacoli, in unità di campo: un filo dentro il cerchio.
func _reach() -> float:
	return config.radius - BORDER_INSET / _scale()


# Il centro del cerchio sullo schermo.
func _center() -> Vector2:
	return config.margin + Vector2(config.diameter, config.diameter) * 0.5


# Se la mappa ha una linea su cui ci si ferma: allora il bordo è quella.
func _has_outline() -> bool:
	return map_shape != null and not map_shape.stop_line().is_empty()


func _read_dashes() -> void:
	if _dashes.is_empty():
		_dashes = _dashed(map_shape.stop_line(), BORDER_DASH / _scale())
		_border_from = Vector2.INF


func _has_obstacles() -> bool:
	_read_obstacles()
	return not _water.is_empty() or not _rocks.is_empty()


# Le rocce per intero; l'acqua solo dov'è acqua per chi cammina: dentro la linea su cui ci si
# ferma e fuori dal cerchio di ogni guado.
func _read_obstacles() -> void:
	if _obstacles_read or map_shape == null:
		return
	_obstacles_read = true
	for obstacle: MapObstacle in map_shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK:
			_rocks.append_array(_thick(obstacle))
		elif obstacle.kind == MapObstacle.Kind.WATER:
			var pieces: Array[PackedVector2Array] = _thick(obstacle)
			if _has_outline():
				pieces = _cut(pieces, Geometry2D.intersect_polygons, map_shape.stop_line())
			for ford: Vector2 in map_shape.fords:
				pieces = _cut(pieces, Geometry2D.clip_polygons, _circle(ford, map_shape.ford_width * 0.5))
			_water.append_array(pieces)


# Il contorno pieno di un ostacolo: la sua spezzata, larga il suo raggio.
static func _thick(obstacle: MapObstacle) -> Array[PackedVector2Array]:
	var end: Geometry2D.PolyEndType = Geometry2D.END_JOINED if obstacle.closed else Geometry2D.END_ROUND
	return _filled(Geometry2D.offset_polyline(obstacle.points, obstacle.radius, Geometry2D.JOIN_ROUND, end))


# Ogni contorno passato per un taglio di Geometry2D (intersect_polygons o clip_polygons).
static func _cut(pieces: Array[PackedVector2Array], how: Callable, shape: PackedVector2Array) -> Array[PackedVector2Array]:
	var left: Array[PackedVector2Array] = []
	for piece: PackedVector2Array in pieces:
		left.append_array(_filled(how.call(piece, shape)))
	return left


# Senza i buchi: Geometry2D li dà in senso orario.
static func _filled(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	return pieces.filter(func(piece: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(piece))


static func _circle(center: Vector2, reach: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in ROUND_SIDES:
		points.append(center + Vector2.from_angle(TAU * k / ROUND_SIDES) * reach)
	return points


func _in_circle(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if config == null or pieces.is_empty():
		return []
	return _cut(pieces, Geometry2D.intersect_polygons, _circle(_tamer, _reach()))


# I lati di più contorni chiusi, a coppie di punti.
static func _sides(pieces: Array[PackedVector2Array]) -> PackedVector2Array:
	var pairs: PackedVector2Array = PackedVector2Array()
	for piece: PackedVector2Array in pieces:
		for k: int in piece.size():
			pairs.append(piece[k])
			pairs.append(piece[(k + 1) % piece.size()])
	return pairs


# Una linea divisa in trattini lunghi quanto i vuoti: coppie di punti. Un trattino che
# gira un angolo sono due coppie.
static func _dashed(line: PackedVector2Array, dash: float) -> PackedVector2Array:
	var pairs: PackedVector2Array = PackedVector2Array()
	var full: bool = true
	var left: float = dash
	for k: int in line.size() - 1:
		var at: Vector2 = line[k]
		while at != line[k + 1]:
			var next: Vector2 = at.move_toward(line[k + 1], left)
			if full:
				pairs.append(at)
				pairs.append(next)
			left -= at.distance_to(next)
			at = next
			if left <= 0.0001:
				left = dash
				full = not full
	return pairs


# Se il bordo può essere dentro il cerchio. Con una mappa i trattini si rimisurano solo quando
# il domatore si è spostato abbastanza da poter cambiare la risposta.
func _arena_near() -> bool:
	if config == null:
		return false
	if _has_outline():
		_read_dashes()
		if _tamer.distance_to(_border_from) >= absf(_border_away - config.radius):
			_border_from = _tamer
			var nearest: float = INF
			for point: Vector2 in _dashes:
				nearest = minf(nearest, point.distance_squared_to(_tamer))
			_border_away = sqrt(nearest)
		return _border_away < config.radius
	if arena == null:
		return false
	var half: float = arena.size * 0.5
	return half - absf(_tamer.x) < config.radius or half - absf(_tamer.y) < config.radius


# Il pezzo di campo che la camera inquadra: i quattro angoli dello schermo
# portati a terra, in pixel dal centro del radar (vuoto se non c'è la camera).
# Uno sguardo che arriva quasi all'orizzonte, o sopra, conta come VIEW_FALL: a terra
# finirebbe lontanissimo, e il riquadro è comunque tagliato sul cerchio.
func _camera_view() -> PackedVector2Array:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return PackedVector2Array()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var corners: PackedVector2Array = PackedVector2Array()
	var zoom: float = _scale()
	for corner: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0.0), screen, Vector2(0.0, screen.y)]:
		var origin: Vector3 = camera.project_ray_origin(corner)
		var normal: Vector3 = camera.project_ray_normal(corner)
		normal.y = minf(normal.y, -VIEW_FALL)
		var ground: Vector2 = TerrainData.seen(terrain, origin, normal)
		# Al mezzo pixel: la camera trema appena, e il radar non va ridisegnato per quello.
		corners.append(((ground - _tamer) * zoom).snapped(Vector2(0.5, 0.5)))
	return corners


# Sotto i puntini: il fondo, gli ostacoli della mappa e la griglia.
func _draw_back(canvas: Control) -> void:
	if config == null:
		return
	var rim: float = config.diameter * 0.5
	canvas.draw_circle(Vector2.ZERO, rim, config.back_color)
	_read_obstacles()
	_draw_pieces(canvas, _in_circle(_water), config.water_color)
	_draw_pieces(canvas, _in_circle(_rocks), config.rock_color)
	var faint: Color = Color(config.rim_color, 0.16)
	canvas.draw_arc(Vector2.ZERO, rim * 0.5, 0.0, TAU, 48, Color(config.rim_color, 0.22), 1.0, true)
	canvas.draw_line(Vector2(-rim, 0.0), Vector2(rim, 0.0), faint, 1.0)
	canvas.draw_line(Vector2(0.0, -rim), Vector2(0.0, rim), faint, 1.0)


# Contorni pieni, dai punti del mondo ai pixel dal centro.
func _draw_pieces(canvas: Control, pieces: Array[PackedVector2Array], color: Color) -> void:
	var place: Transform2D = Transform2D(0.0, Vector2.ONE * _scale(), 0.0, -_tamer * _scale())
	for piece: PackedVector2Array in pieces:
		var points: PackedVector2Array = place * piece
		# Un ritaglio sottile come un filo non ha triangoli, e il motore scriverebbe un errore.
		var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
		if not triangles.is_empty():
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, PackedColorArray([color]))


# Sopra i puntini: quello che esce dal cerchio viene coperto, poi il bordo,
# il riquadro della camera, l'arena, i segni, il domatore e il conteggio.
func _draw_top(canvas: Control) -> void:
	if config == null:
		return
	var rim: float = config.diameter * 0.5
	var white: Color = ElectricUi.style().white
	# Il riquadro inquadrato dalla camera, tagliato sul cerchio.
	if _view.size() == 4:
		var clipped: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in _view:
			clipped.append(corner.limit_length(rim - 2.0))
		# Se la camera guarda fuori dal radar (nel Focus, un mostro lontano) il
		# riquadro tagliato si intreccia: allora non si disegna.
		if not Geometry2D.triangulate_polygon(clipped).is_empty():
			canvas.draw_colored_polygon(clipped, Color(white, 0.07))
			ElectricUi.outline(canvas, clipped, Color(white, 0.7), 1.5)
	if _fog:
		canvas.draw_circle(Vector2.ZERO, rim, FOG_COLOR)
	_draw_arena(canvas, rim)
	# Il bordo, con la luce attorno.
	canvas.draw_arc(Vector2.ZERO, rim, 0.0, TAU, 96, Color(config.rim_color, 0.14), 9.0, true)
	canvas.draw_arc(Vector2.ZERO, rim, 0.0, TAU, 96, config.rim_color, 2.5, true)
	var size: float = config.mark_size
	for k: int in _landmarks.size():
		canvas.draw_circle(mark_at(_landmarks[k]), size * _landmark_sizes[k] + 2.0, Color(0.0, 0.0, 0.0, 0.85))
		canvas.draw_circle(mark_at(_landmarks[k]), size * _landmark_sizes[k], _landmark_colors[k])
	for corpse: Vector2 in _corpses:
		_draw_corpse(canvas, mark_at(corpse), is_outside(corpse), size)
	for elite: Vector2 in _elites if not _fog else PackedVector2Array():
		_draw_elite(canvas, mark_at(elite), is_outside(elite), size)
	if _mark != Vector2.INF:
		_draw_mark(canvas, mark_at(_mark))
	canvas.draw_circle(Vector2.ZERO, 5.5, Color(0.0, 0.0, 0.0, 0.9))
	canvas.draw_circle(Vector2.ZERO, 4.0, config.tamer_color)
	var text: String = count_text()
	if text != "":
		var at: Vector2 = Vector2(0.0, rim + 12.0 + config.count_text_size)
		ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, config.count_text_size, Color(0.0, 0.0, 0.0, 0.9), 0.6, 0.5, 4)
		ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, config.count_text_size, white, 0.6, 0.5)


# Il bordo della mappa o dell'arena, per la parte che cade dentro il cerchio: una
# linea tratteggiata.
func _draw_arena(canvas: Control, rim: float) -> void:
	var zoom: float = _scale()
	var color: Color = Color(ElectricUi.style().white, 0.6)
	if _has_outline():
		var border: PackedVector2Array = shown_border()
		for k: int in border.size():
			border[k] = (border[k] - _tamer) * zoom
		if not border.is_empty():
			canvas.draw_multiline(border, color, BORDER_WIDTH)
		return
	if arena == null:
		return
	var half: float = arena.size * 0.5
	# Ogni lato: la sua distanza dal domatore lungo un asse (in pixel) e l'asse.
	for side: Array in [[(half - _tamer.x) * zoom, Vector2.RIGHT], [(-half - _tamer.x) * zoom, Vector2.RIGHT],
			[(half - _tamer.y) * zoom, Vector2.DOWN], [(-half - _tamer.y) * zoom, Vector2.DOWN]]:
		var distance: float = side[0]
		if absf(distance) >= rim - BORDER_INSET:
			continue
		var axis: Vector2 = side[1]
		var along: Vector2 = Vector2(axis.y, axis.x)
		var reach: float = sqrt(rim * rim - distance * distance) - BORDER_INSET
		canvas.draw_dashed_line(axis * distance - along * reach, axis * distance + along * reach, color, BORDER_WIDTH, BORDER_DASH)


# Un élite vivo: un rombo; fuori raggio, una freccia sul bordo che punta verso di lui.
func _draw_elite(canvas: Control, at: Vector2, outside: bool, size: float) -> void:
	var white: Color = ElectricUi.style().white
	var points: PackedVector2Array
	if outside:
		var out: Vector2 = at.normalized()
		var side: Vector2 = Vector2(-out.y, out.x)
		points = PackedVector2Array([at + out * size * 0.7, at - out * size * 0.7 + side * size * 0.75, at - out * size * 0.7 - side * size * 0.75])
	else:
		points = PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size * 0.9, 0.0), at + Vector2(0.0, size), at + Vector2(-size * 0.9, 0.0)])
	canvas.draw_colored_polygon(points, config.elite_color)
	ElectricUi.outline(canvas, points, white, 2.0)


# Un élite a terra: un cerchio dorato col tasto del patto; fuori raggio un cerchietto sul bordo.
func _draw_corpse(canvas: Control, at: Vector2, outside: bool, size: float) -> void:
	var radius: float = size * (0.55 if outside else 0.9)
	canvas.draw_circle(at, radius + 1.5, Color(0.0, 0.0, 0.0, 0.85))
	canvas.draw_arc(at, radius, 0.0, TAU, 24, config.pact_color, 2.5, true)
	if not outside:
		ElectricUi.letters(canvas, ElectricUi.small_font(), at + Vector2(0.0, size * 0.48), _pact_key_name(), int(size * 1.25), config.pact_color, 0.0, 0.5)


# La bandierina del segno: il piede sul suo punto, il drappo tagliato a coda di rondine.
func _draw_mark(canvas: Control, at: Vector2) -> void:
	var tall: float = config.flag_size
	var top: Vector2 = at + Vector2(0.0, -tall)
	var cloth: PackedVector2Array = PackedVector2Array([top, top + Vector2(tall * 0.8, tall * 0.06), top + Vector2(tall * 0.55, tall * 0.3), top + Vector2(tall * 0.8, tall * 0.54), top + Vector2(0.0, tall * 0.56)])
	var rim: PackedVector2Array = cloth.duplicate()
	rim.append(top)
	canvas.draw_polyline(rim, Color(0.0, 0.0, 0.0, 0.9), 6.0, true)
	canvas.draw_line(at + Vector2(0.0, 2.0), top, Color(0.0, 0.0, 0.0, 0.9), 6.5, true)
	canvas.draw_colored_polygon(cloth, config.flag_color)
	canvas.draw_line(at, top, ElectricUi.style().white, 2.5, true)
	canvas.draw_circle(at, 3.5, config.flag_color)


# Il tasto del patto come lo legge il giocatore (quello della mappa dei tasti).
func _pact_key_name() -> String:
	if InputMap.has_action(&"pact"):
		for event: InputEvent in InputMap.action_get_events(&"pact"):
			if event is InputEventKey:
				var key: InputEventKey = event as InputEventKey
				return key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
	return "?"

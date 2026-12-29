class_name Minimap
extends CanvasLayer
## La minimappa a radar (decisa da Davide il 2026-12-21; di pietra dal passo S2 dello
## smalto, 2026-12-27): un disco scolpito in alto a destra col domatore sempre al centro e il nord sempre in alto (non gira
## con la camera del Focus). Mostra l'orda a puntini, gli élite vivi (rombo;
## freccia sul bordo se sono più lontani del raggio), gli élite a terra a cui
## si può proporre il patto (cerchio dorato col tasto del patto), il riquadro
## di campo che la camera inquadra e il bordo dell'arena, o quello della mappa
## se ce n'è una, coi suoi ostacoli sotto i puntini: torrente (i guadi sono i
## varchi), pareti e massi. I luoghi sono gemme: lontani, incastonate nella pietra dalla
## loro parte. Con Tab, sotto, quanti nemici ci sono. Senza fondo nero: solo il disco (passo S2b).
## Tutto arriva dai segnali: radar_changed, elites_changed,
## defeated_elites_changed ed enemy_count_changed dell'orda, position_changed
## del domatore. Nessuna domanda all'orda. Numeri in data/config/minimap.tres.
## Gira a tempo reale. I puntini si ridisegnano solo quando l'orda li manda;
## fra un invio e l'altro il loro foglio scorre col domatore.

@export var config: MinimapConfig:
	set(value):
		config = value
		_dashes = PackedVector2Array()
		_field = PackedVector2Array()
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
@export var arena: ArenaConfig
## La forma della mappa: il bordo è la linea su cui ci si ferma (vuoto, o senza
## quella linea = il quadrato dell'arena).
@export var map_shape: MapShape:
	set(value):
		map_shape = value
		_dashes = PackedVector2Array()
		_water.clear()
		_rocks.clear()
		_obstacles_read = false
		_lay_ground()

## Il bordo sul radar: spessore, trattino (lungo quanto il vuoto dopo) e quanto
## resta dentro il cerchio, in pixel.
const BORDER_WIDTH: float = 2.5
const FOG_COLOR: Color = Color(0.5, 0.58, 0.62)
## La pietra: quanti lati ha, quanto è larga, e quanto i suoi angoli escono e rientrano.
const SIDES: int = 10
const STONE: float = 19.0
const ROUGH: float = 4.0
const STONE_TONES: PackedColorArray = [Color(0.039, 0.031, 0.055), Color(0.11, 0.098, 0.149), Color(0.11, 0.098, 0.149), Color(0.165, 0.149, 0.22), Color(0.227, 0.204, 0.314)]
const CONE_COLOR: Color = Color(0.227, 0.204, 0.337)
const TAMER_SHAPE: PackedVector2Array = [Vector2(0, -15), Vector2(12, 12), Vector2(0, 6), Vector2(-12, 12)]
## Il conteggio: quanto sotto il disco.
const COUNT_DOWN: float = 27.0
## Una gemma a grandezza piena, la sua montatura, e quella col tasto del patto.
const GEM: float = 17.0
const GEM_SETTING: float = 5.0
const PACT_GEM: float = 18.0
const BORDER_DASH: float = 7.0
const BORDER_INSET: float = 2.0
## Quanti lati ha il cerchio di un guado.
const ROUND_SIDES: int = 64
## Quanto deve scendere almeno uno sguardo (parte del suo passo) perché il radar ne segua il punto a terra.
const VIEW_FALL: float = 0.1

var _dots: DotCanvas
var _back: Control
var _cone: EnamelSheet
var _ground: GroundCanvas  # gli ostacoli della mappa (null se non ce ne sono)
var _gems: EnamelSheet
var _gem_look: PackedInt32Array = PackedInt32Array()
var _tamer: Vector2 = Vector2.ZERO
var _heading: Vector2 = Vector2.UP  # verso dove cammina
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
# per mappa, poi si tagliano solo sul disco.
var _water: Array[PackedVector2Array] = []
var _rocks: Array[PackedVector2Array] = []
var _obstacles_read: bool = false
# Dove si possono disegnare: il disco senza la cornice di pietra, in pixel dal centro.
var _field: PackedVector2Array = PackedVector2Array()
var _details: bool = false


## I puntini dell'orda: un foglio a parte, ridisegnato solo all'arrivo dei dati.
class DotCanvas extends Control:
	var points: PackedVector2Array = PackedVector2Array()  # in pixel dal centro
	var color: Color = Color.WHITE
	var dot: float = 2.0

	func _draw() -> void:
		var side: Vector2 = Vector2(dot, dot)
		for point: Vector2 in points:
			draw_rect(Rect2(point - side * 0.5, side), color)


## Sopra il campo inquadrato e sotto i puntini: gli ostacoli della mappa. C'è solo se la mappa ne ha, e
## si ridisegna solo quando il domatore si è mosso.
class GroundCanvas extends Control:
	var owner_map: Minimap

	func _draw() -> void:
		owner_map._draw_ground(self)


## Sopra i puntini: bordo dell'arena, élite, corpi, domatore e conteggio.
class TopCanvas extends Control:
	var owner_map: Minimap

	func _draw() -> void:
		owner_map._draw_top(self)


var _top: TopCanvas


func _ready() -> void:
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_back = Control.new()
	_dots = DotCanvas.new()
	_gems = EnamelSheet.new()
	_top = TopCanvas.new()
	_top.owner_map = self
	for canvas: Control in [_back, _dots, _gems, _top]:
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(canvas)
	_cone = EnamelSheet.new()
	if config == null:
		return
	_dots.color = config.horde_color
	_dots.dot = config.dot_size
	var holder: Vector2 = _center()
	for canvas: Control in [_back, _dots, _gems, _top]:
		canvas.position = holder
	_carve_stone()
	_lay_ground()


func _process(_delta: float) -> void:
	if config == null:
		return
	if HudPiece.details_held() != _details:
		_details = not _details
		_redraw_top()
	# I puntini scorrono col domatore fra un invio e l'altro.
	_dots.position = _center() + (_dot_center - _tamer) * zoom()
	var view: PackedVector2Array = _camera_view()
	if view != _view:
		_view = view
		_carve_cone()
	_carve_gems()


## Da collegare al segnale radar_changed dell'orda.
func on_radar_changed(center: Vector2, positions: PackedVector2Array) -> void:
	if config == null:
		return
	_dot_center = center
	var factor: float = zoom()
	# Un po' dentro il bordo, così i puntini non lo coprono.
	var reach: float = config.radius - config.dot_size * 0.5 / maxf(factor, 0.001)
	var points: PackedVector2Array = PackedVector2Array()
	for position: Vector2 in positions:
		var away: Vector2 = position - center
		if away.length_squared() <= reach * reach:
			points.append(away * factor)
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
	if _ground != null:
		_ground.visible = not active
	_carve_cone()
	_redraw_top()


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	if count != _enemy_count:
		_enemy_count = count
		_redraw_top()


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	var now: Vector2 = Vector2(tamer_position.x, tamer_position.z)
	if now.distance_squared_to(_tamer) > 0.0004:
		var way: Vector2 = _tamer.direction_to(now)
		if absf(way.angle_to(_heading)) > 0.05:
			_redraw_top()
		_heading = way
	if _ground != null and now != _tamer:
		_ground.queue_redraw()
	_tamer = now
	if not _elites.is_empty() or not _corpses.is_empty() or _mark != Vector2.INF or _arena_near():
		_redraw_top()


## La scritta di Tab sotto il cerchio ("214 nemici · 2 élite"; vuota se non si sa). Per le prove.
func count_text() -> String:
	if _fog:
		return "nebbia"
	if _enemy_count < 0:
		return ""
	var text: String = "%d nemici" % _enemy_count if _enemy_count != 1 else "1 nemico"
	if not _elites.is_empty():
		text += " · %d élite" % _elites.size()
	return text


## Quanti puntini dell'orda mostra adesso. Per le prove.
func dot_count() -> int:
	return _dots.points.size()


## Dove cade sul radar un punto del campo, in pixel dal centro: dentro il
## cerchio al suo posto, altrimenti sul bordo nella sua direzione.
func mark_at(world: Vector2) -> Vector2:
	var away: Vector2 = (world - _tamer) * zoom()
	return away.normalized() * config.diameter * 0.5 if is_outside(world) else away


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
## del mondo, già tagliate al disco, alla linea su cui ci si ferma e ai guadi.
func shown_water() -> PackedVector2Array:
	_read_obstacles()
	return _sides(_in_field(_water))


## Il contorno di pareti e massi che il radar disegna adesso, come shown_water.
func shown_rocks() -> PackedVector2Array:
	_read_obstacles()
	return _sides(_in_field(_rocks))


func _redraw_top() -> void:
	if _top != null:
		_top.queue_redraw()


## Pixel per unità di campo: tutto il raggio sta dentro la pietra.
func zoom() -> float:
	return (config.diameter * 0.5 - STONE * 0.8) / maxf(config.radius, 0.001)


# Fin dove si disegna il bordo, in unità di campo: un filo dentro il cerchio.
func _reach() -> float:
	return config.radius - BORDER_INSET / zoom()


# Il centro del cerchio sullo schermo.
func _center() -> Vector2:
	return Vector2(get_viewport().get_visible_rect().size.x - config.margin.x - config.diameter * 0.5, config.margin.y + config.diameter * 0.5)


# Se la mappa ha una linea su cui ci si ferma: allora il bordo è quella.
func _has_outline() -> bool:
	return map_shape != null and not map_shape.stop_line().is_empty()


func _read_dashes() -> void:
	if _dashes.is_empty():
		_dashes = _dashed(map_shape.stop_line(), BORDER_DASH / zoom())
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


# La parte di quei contorni che adesso cade nel disco, senza salire sulla cornice.
func _in_field(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if config == null or pieces.is_empty():
		return []
	if _field.is_empty():
		_field = Geometry2D.offset_polygon(_disc(), -STONE, Geometry2D.JOIN_MITER)[0]
	return _cut(pieces, Geometry2D.intersect_polygons, Transform2D(0.0, Vector2.ONE / zoom(), 0.0, _tamer) * _field)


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
	var factor: float = zoom()
	for corner: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0.0), screen, Vector2(0.0, screen.y)]:
		var origin: Vector3 = camera.project_ray_origin(corner)
		var normal: Vector3 = camera.project_ray_normal(corner)
		normal.y = minf(normal.y, -VIEW_FALL)
		var ground: Vector2 = TerrainData.seen(terrain, origin, normal)
		# Al mezzo pixel: la camera trema appena, e il radar non va ridisegnato per quello.
		corners.append(((ground - _tamer) * factor).snapped(Vector2(0.5, 0.5)))
	return corners


# Il contorno del disco di pietra, in pixel dal centro.
func _disc() -> PackedVector2Array:
	var disc: PackedVector2Array = PackedVector2Array()
	for k: int in SIDES:
		disc.append(Vector2.from_angle(TAU * k / SIDES + 0.16) * (config.diameter * 0.5 + (ROUGH if k % 2 == 1 else -ROUGH)))
	return disc


# Il disco di pietra, con la sua ombra: non cambia mai.
func _carve_stone() -> void:
	var stone: EnamelSheet = EnamelSheet.new()
	_back.add_child(stone)
	_back.add_child(_cone)
	var rim: float = config.diameter * 0.5
	var disc: PackedVector2Array = _disc()
	stone.begin()
	stone.flat(Enamel.shifted(disc, EnamelSheet.SHADOW_BY), Enamel.CONFIG.shadow)
	stone.plate(disc, Enamel.CONFIG.off, STONE, Vector2(-rim, 0.0), Vector2(rim, 0.0), config.diameter + 4.0, 0.0, 0.0, null, EnamelTones.of(STONE_TONES), false)
	stone.commit()


# Il pezzo di campo che la camera inquadra, tagliato sul cerchio; nella nebbia il disco è tutto velato.
func _carve_cone() -> void:
	var inner: float = config.diameter * 0.5 - STONE * 0.8
	_cone.begin()
	if _fog:
		var veil: PackedVector2Array = PackedVector2Array()
		for k: int in SIDES:
			veil.append(Vector2.from_angle(TAU * k / SIDES + 0.16) * inner)
		_cone.flat(veil, FOG_COLOR)
	elif _view.size() == 4:
		var clipped: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in _view:
			clipped.append(corner.limit_length(inner))
		# Se la camera guarda fuori dal radar (nel Focus, un mostro lontano) il
		# riquadro tagliato si intreccia: allora non si disegna.
		if not Geometry2D.triangulate_polygon(clipped).is_empty():
			_cone.flat(clipped, CONE_COLOR)
	_cone.commit()


# Il foglio degli ostacoli, fra il campo inquadrato e i puntini: nasce con una mappa che ne ha, e
# se ne va con lei.
func _lay_ground() -> void:
	if _back == null or config == null:
		return
	if _ground != null:
		_ground.queue_free()
		_ground = null
	if _has_obstacles():
		_ground = GroundCanvas.new()
		_ground.owner_map = self
		_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ground.visible = not _fog
		_back.add_child(_ground)


func _draw_ground(canvas: Control) -> void:
	_draw_pieces(canvas, _in_field(_water), config.water_color)
	_draw_pieces(canvas, _in_field(_rocks), config.rock_color)


# Contorni pieni, dai punti del mondo ai pixel dal centro.
func _draw_pieces(canvas: Control, pieces: Array[PackedVector2Array], color: Color) -> void:
	var place: Transform2D = Transform2D(0.0, Vector2.ONE * zoom(), 0.0, -_tamer * zoom())
	for piece: PackedVector2Array in pieces:
		var points: PackedVector2Array = place * piece
		# Un ritaglio sottile come un filo non ha triangoli, e il motore scriverebbe un errore.
		var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
		if not triangles.is_empty():
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, PackedColorArray([color]))


# Le gemme: i luoghi, del loro colore, e gli élite a terra, d'oro. Si riscolpiscono solo se una si è
# spostata di un pixel dello smalto.
func _carve_gems() -> void:
	var look: PackedInt32Array = PackedInt32Array()
	var step: Vector2 = Vector2.ONE * Enamel.CONFIG.grid
	for k: int in _landmarks.size():
		var at: Vector2i = Vector2i(mark_at(_landmarks[k]).snapped(step))
		look.append_array(PackedInt32Array([at.x, at.y, _landmark_colors[k].to_rgba32(), roundi(_landmark_sizes[k] * 100.0)]))
	for corpse: Vector2 in _corpses:
		var at: Vector2i = Vector2i(mark_at(corpse).snapped(step))
		look.append_array(PackedInt32Array([at.x, at.y, 0, 0 if is_outside(corpse) else 1]))
	if look == _gem_look:
		return
	_gem_look = look
	_gems.begin()
	for k: int in range(0, look.size(), 4):
		var at: Vector2 = Vector2(look[k], look[k + 1])
		if look[k + 2] == 0:
			_gems.gem(at, PACT_GEM if look[k + 3] == 1 else PACT_GEM * 0.6, Enamel.CONFIG.charge, 1.0, GEM_SETTING, false, Enamel.CONFIG.gold)
		else:
			_gems.gem(at, GEM * look[k + 3] * 0.01, Enamel.tinted(Color.hex(look[k + 2] & 0xffffffff)), 1.0, GEM_SETTING)
	_gems.commit()


# Sopra i puntini: il bordo dell'arena, gli élite, il domatore e il conteggio.
func _draw_top(canvas: Control) -> void:
	if config == null:
		return
	_draw_arena(canvas, config.diameter * 0.5 - STONE * 0.8)
	var size: float = config.mark_size
	for corpse: Vector2 in _corpses:
		if not is_outside(corpse):
			Enamel.write(canvas, mark_at(corpse) + Vector2(-1.0, 9.0), _pact_key_name(), 30, Enamel.CONFIG.dark_ink, 0.5, 0.0, false)
	for elite: Vector2 in _elites if not _fog else PackedVector2Array():
		_draw_elite(canvas, mark_at(elite), is_outside(elite), size)
	if _mark != Vector2.INF:
		_draw_mark(canvas, mark_at(_mark))
	# Il domatore: una punta che dice dove va.
	var turn: float = _heading.angle() + PI * 0.5
	for ink: Array in [[1.35, Enamel.CONFIG.ink], [1.0, config.tamer_color]]:
		canvas.draw_colored_polygon(Transform2D(turn, Vector2.ONE * float(ink[0]), 0.0, Vector2.ZERO) * TAMER_SHAPE, ink[1])
	if _details:
		var rim: float = config.diameter * 0.5
		HudPiece.strip(canvas, Vector2(rim, rim + COUNT_DOWN), count_text(), config.count_text_size, Enamel.CONFIG.paper, 1.0)


# Il bordo della mappa o dell'arena, per la parte che cade dentro il cerchio: una
# linea tratteggiata.
func _draw_arena(canvas: Control, rim: float) -> void:
	var factor: float = zoom()
	var color: Color = Color(Enamel.CONFIG.paper, 0.75)
	if _has_outline():
		var border: PackedVector2Array = shown_border()
		for k: int in border.size():
			border[k] = (border[k] - _tamer) * factor
		if not border.is_empty():
			canvas.draw_multiline(border, color, BORDER_WIDTH)
		return
	if arena == null:
		return
	var half: float = arena.size * 0.5
	# Ogni lato: la sua distanza dal domatore lungo un asse (in pixel) e l'asse.
	for side: Array in [[(half - _tamer.x) * factor, Vector2.RIGHT], [(-half - _tamer.x) * factor, Vector2.RIGHT],
			[(half - _tamer.y) * factor, Vector2.DOWN], [(-half - _tamer.y) * factor, Vector2.DOWN]]:
		var distance: float = side[0]
		if absf(distance) >= rim - BORDER_INSET:
			continue
		var axis: Vector2 = side[1]
		var along: Vector2 = Vector2(axis.y, axis.x)
		var reach: float = sqrt(rim * rim - distance * distance) - BORDER_INSET
		canvas.draw_dashed_line(axis * distance - along * reach, axis * distance + along * reach, color, BORDER_WIDTH, BORDER_DASH)


# Un élite vivo: un rombo; fuori raggio, una freccia sul bordo che punta verso di lui.
func _draw_elite(canvas: Control, at: Vector2, outside: bool, size: float) -> void:
	var points: PackedVector2Array
	if outside:
		var out: Vector2 = at.normalized()
		var side: Vector2 = Vector2(-out.y, out.x)
		points = PackedVector2Array([at + out * size * 0.7, at - out * size * 0.7 + side * size * 0.75, at - out * size * 0.7 - side * size * 0.75])
	else:
		points = PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size * 0.9, 0.0), at + Vector2(0.0, size), at + Vector2(-size * 0.9, 0.0)])
	# Un orlo bianco netto: fra i puntini viola si deve trovare subito.
	for rim: PackedVector2Array in Geometry2D.offset_polygon(points, 4.0, Geometry2D.JOIN_MITER):
		canvas.draw_colored_polygon(rim, Enamel.CONFIG.paper)
	canvas.draw_colored_polygon(points, config.elite_color)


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
	canvas.draw_line(at, top, Enamel.CONFIG.paper, 2.5, true)
	canvas.draw_circle(at, 3.5, config.flag_color)


# Il tasto del patto come lo legge il giocatore (quello della mappa dei tasti).
func _pact_key_name() -> String:
	if InputMap.has_action(&"pact"):
		for event: InputEvent in InputMap.action_get_events(&"pact"):
			if event is InputEventKey:
				var key: InputEventKey = event as InputEventKey
				return key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
	return "?"

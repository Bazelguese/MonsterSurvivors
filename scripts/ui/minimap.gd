class_name Minimap
extends CanvasLayer
## La minimappa a radar (decisa da Davide il 2026-12-21): un cerchio in alto a
## sinistra col domatore sempre al centro e il nord sempre in alto (non gira
## con la camera del Focus). Mostra l'orda a puntini, gli élite vivi (rombo;
## freccia sul bordo se sono più lontani del raggio), gli élite a terra a cui
## si può proporre il patto (cerchio dorato col tasto del patto), il riquadro
## di campo che la camera inquadra e il bordo dell'arena. Sotto, il conteggio.
## Tutto arriva dai segnali: radar_changed, elites_changed,
## defeated_elites_changed ed enemy_count_changed dell'orda, position_changed
## del domatore. Nessuna domanda all'orda. Numeri in data/config/minimap.tres.
## Gira a tempo reale. I puntini si ridisegnano solo quando l'orda li manda;
## fra un invio e l'altro il loro foglio scorre col domatore.

@export var config: MinimapConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
@export var arena: ArenaConfig

var _dots: DotCanvas
var _back: BackCanvas
var _tamer: Vector2 = Vector2.ZERO
var _dot_center: Vector2 = Vector2.ZERO  # dov'era il domatore quando l'orda ha mandato i puntini
var _enemy_count: int = -1
var _elites: PackedVector2Array = PackedVector2Array()
var _corpses: PackedVector2Array = PackedVector2Array()
var _view: PackedVector2Array = PackedVector2Array()  # il campo inquadrato, in pixel dal centro


## I puntini dell'orda: un foglio a parte, ridisegnato solo all'arrivo dei dati.
class DotCanvas extends Control:
	var points: PackedVector2Array = PackedVector2Array()  # in pixel dal centro
	var color: Color = Color.WHITE
	var dot: float = 2.0

	func _draw() -> void:
		var side: Vector2 = Vector2(dot, dot)
		for point: Vector2 in points:
			draw_rect(Rect2(point - side * 0.5, side), color)


## Sotto i puntini: fondo e griglia.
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


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	if count != _enemy_count:
		_enemy_count = count
		_redraw_top()


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer = Vector2(tamer_position.x, tamer_position.z)
	if not _elites.is_empty() or not _corpses.is_empty() or _arena_near():
		_redraw_top()


## La scritta sotto il cerchio ("NEMICI 214 · ÉLITE 2"; vuota se non si sa). Per le prove.
func count_text() -> String:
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


func _redraw_top() -> void:
	if _top != null:
		_top.queue_redraw()


# Pixel per unità di campo.
func _scale() -> float:
	return config.diameter * 0.5 / maxf(config.radius, 0.001)


# Il centro del cerchio sullo schermo.
func _center() -> Vector2:
	return config.margin + Vector2(config.diameter, config.diameter) * 0.5


func _arena_near() -> bool:
	if arena == null or config == null:
		return false
	var half: float = arena.size * 0.5
	return half - absf(_tamer.x) < config.radius or half - absf(_tamer.y) < config.radius


# Il pezzo di campo che la camera inquadra: i quattro angoli dello schermo
# portati a terra, in pixel dal centro del radar (vuoto se non c'è la camera
# o se guarda sopra l'orizzonte).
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
		if normal.y >= -0.001:
			return PackedVector2Array()
		var ground: Vector2 = TerrainData.seen(terrain, origin, normal)
		# Al mezzo pixel: la camera trema appena, e il radar non va ridisegnato per quello.
		corners.append(((ground - _tamer) * zoom).snapped(Vector2(0.5, 0.5)))
	return corners


# Sotto i puntini: il fondo e la griglia.
func _draw_back(canvas: Control) -> void:
	if config == null:
		return
	var rim: float = config.diameter * 0.5
	canvas.draw_circle(Vector2.ZERO, rim, config.back_color)
	var faint: Color = Color(config.rim_color, 0.16)
	canvas.draw_arc(Vector2.ZERO, rim * 0.5, 0.0, TAU, 48, Color(config.rim_color, 0.22), 1.0, true)
	canvas.draw_line(Vector2(-rim, 0.0), Vector2(rim, 0.0), faint, 1.0)
	canvas.draw_line(Vector2(0.0, -rim), Vector2(0.0, rim), faint, 1.0)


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
	_draw_arena(canvas, rim)
	# Il bordo, con la luce attorno.
	canvas.draw_arc(Vector2.ZERO, rim, 0.0, TAU, 96, Color(config.rim_color, 0.14), 9.0, true)
	canvas.draw_arc(Vector2.ZERO, rim, 0.0, TAU, 96, config.rim_color, 2.5, true)
	var size: float = config.mark_size
	for corpse: Vector2 in _corpses:
		_draw_corpse(canvas, mark_at(corpse), is_outside(corpse), size)
	for elite: Vector2 in _elites:
		_draw_elite(canvas, mark_at(elite), is_outside(elite), size)
	canvas.draw_circle(Vector2.ZERO, 5.5, Color(0.0, 0.0, 0.0, 0.9))
	canvas.draw_circle(Vector2.ZERO, 4.0, config.tamer_color)
	var text: String = count_text()
	if text != "":
		var at: Vector2 = Vector2(0.0, rim + 12.0 + config.count_text_size)
		ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, config.count_text_size, Color(0.0, 0.0, 0.0, 0.9), 0.6, 0.5, 4)
		ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, config.count_text_size, white, 0.6, 0.5)


# Il bordo dell'arena, per i lati che cadono dentro il cerchio: una linea tratteggiata.
func _draw_arena(canvas: Control, rim: float) -> void:
	if arena == null:
		return
	var half: float = arena.size * 0.5
	var zoom: float = _scale()
	var color: Color = Color(ElectricUi.style().white, 0.6)
	# Ogni lato: la sua distanza dal domatore lungo un asse (in pixel) e l'asse.
	for side: Array in [[(half - _tamer.x) * zoom, Vector2.RIGHT], [(-half - _tamer.x) * zoom, Vector2.RIGHT],
			[(half - _tamer.y) * zoom, Vector2.DOWN], [(-half - _tamer.y) * zoom, Vector2.DOWN]]:
		var distance: float = side[0]
		if absf(distance) >= rim - 2.0:
			continue
		var axis: Vector2 = side[1]
		var along: Vector2 = Vector2(axis.y, axis.x)
		var reach: float = sqrt(rim * rim - distance * distance) - 2.0
		canvas.draw_dashed_line(axis * distance - along * reach, axis * distance + along * reach, color, 2.5, 7.0)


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


# Il tasto del patto come lo legge il giocatore (quello della mappa dei tasti).
func _pact_key_name() -> String:
	if InputMap.has_action(&"pact"):
		for event: InputEvent in InputMap.action_get_events(&"pact"):
			if event is InputEventKey:
				var key: InputEventKey = event as InputEventKey
				return key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
	return "?"

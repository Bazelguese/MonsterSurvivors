class_name ZonesMapBoard
extends Control
## Il plastico della brughiera: la lastra di terra, le miniature dei luoghi, gli occhi di chi ci
## sta, strade, segni e nomi. Disegna lo stato che riceve e dice cosa c'è sotto un punto dello
## schermo; non decide cosa si guarda. Va col tempo vero.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const ART: ZonesMapArt = preload("res://data/zones_spike/map_art.tres")
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
## La terra resta un po' indietro, perché si vedano le miniature.
const TABLE: Color = Color(0.8, 0.81, 0.84)
const BONE: Color = Color(0.937, 0.89, 0.776)
const INK: Color = Color(0.07, 0.055, 0.047)
const OCHRE: Color = Color(0.878, 0.541, 0.133)
const OCHRE_DARK: Color = Color(0.25, 0.125, 0.04)
const OCHRE_STITCH: Color = Color(0.54, 0.27, 0.063)
const QUIET: Color = Color(0.68, 0.68, 0.64)
const EYE: Color = Color(1.0, 0.165, 0.227)
const SOCKET: Color = Color(0.137, 0.063, 0.173)
const LAIR_GLOW: Color = Color(0.95, 0.235, 0.667)
const STORM: Color = Color(0.62, 0.74, 1.0)
## Le cose finite, le colonne lontane: quanto si vedono.
const DONE: float = 0.3
const SIGN_SIZE: float = 27.0
const EVENT_SIZE: float = 38.0
const TAMER_TALL: float = 128.0
const LOOK_LONG: float = 130.0
## Di quanto è schiacciato un cerchio steso sul plastico.
const FLAT: float = 0.6
const PUFFS: int = 11
## Mezzo lato della brughiera, e fin dove arrivano i segni.
const HALF: float = 240.0
const EDGE: float = 236.0
## Dove sta il foglio dei nomi (la colonna a destra comincia dopo).
const SHEET: Rect2 = Rect2(24.0, 60.0, 1290.0, 950.0)

## Il domatore, già disegnato da qualcun altro (ZonesMap).
var tamer_picture: Texture2D

var _s: ZonesMapState
var _things: Array[ZonesMapThing] = []
var _looked: ZonesMapThing
## Quanto è alzato ogni luogo (0-1), per nome.
var _raised: Dictionary[String, float] = {}
var _tags: Array[ZonesMapNames.Tag] = []
var _clock: float = 0.0
var _glow: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = GradientTexture2D.new()
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.gradient = Gradient.new()
	_glow.gradient.set_color(0, Color.WHITE)
	_glow.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))


func open(state: ZonesMapState, things: Array[ZonesMapThing]) -> void:
	_s = state
	_things = things
	_raised.clear()
	_place_names()


func look(thing: ZonesMapThing) -> void:
	_looked = thing


func advance(delta: float) -> void:
	_clock += delta
	for thing: ZonesMapThing in _things:
		if _is_mini(thing):
			var now: float = _raised.get(thing.title, 0.0)
			_raised[thing.title] = lerpf(now, 1.0 if thing == _looked else 0.0, 1.0 - exp(-CONFIG.follow * delta))
	queue_redraw()


# --- Dove sta ogni cosa ------------------------------------------------------------------------

func spot(at: Vector2) -> Vector2:
	return CONFIG.spot_of(at, FRAME)


## Dove si vede una cosa: i segni non escono dalla lastra.
func spot_of(thing: ZonesMapThing) -> Vector2:
	return spot(thing.at.clamp(Vector2.ONE * -EDGE, Vector2.ONE * EDGE))


## Cosa c'è sotto quel punto dello schermo (null = niente): i segni passano davanti ai luoghi.
func thing_at(point: Vector2) -> ZonesMapThing:
	var best: ZonesMapThing
	var nearest: float = 1.0
	for thing: ZonesMapThing in _things:
		var away: float = INF
		var seen: Vector2 = spot_of(thing)
		match thing.look:
			ZonesMapThing.Look.PLACE, ZonesMapThing.Look.QUIET, ZonesMapThing.Look.LAIR:
				away = ((point - seen) / Vector2(0.5, 0.42) / _width(thing)).length() * 0.98
				var tag: ZonesMapNames.Tag = _tag_of(thing.title)
				if tag != null and thing != _looked and tag.rect.has_point(point):
					away = 0.5
			ZonesMapThing.Look.QUARTER, ZonesMapThing.Look.STORM:
				var tag: ZonesMapNames.Tag = _tag_of(thing.title)
				away = 0.5 if tag != null and tag.rect.has_point(point) else INF
			ZonesMapThing.Look.RELICS:
				continue
			_:
				away = point.distance_to(seen) / CONFIG.mouse_reach * 0.6
		if away < nearest:
			nearest = away
			best = thing
	return best


func tags() -> Array[ZonesMapNames.Tag]:
	return _tags


## Il rettangolo di una miniatura, o di un segno, senza essere guardata.
func body_of(thing: ZonesMapThing) -> Rect2:
	var seen: Vector2 = spot_of(thing)
	if not _is_mini(thing):
		return Rect2(seen - Vector2.ONE * SIGN_SIZE * 0.5, Vector2.ONE * SIGN_SIZE)
	var middle: Vector3 = _middle(thing)
	var zoom: float = _width(thing) / middle.z
	return Rect2(seen - Vector2(middle.x, middle.y) * zoom, _picture(thing).get_size() * zoom)


func _is_mini(thing: ZonesMapThing) -> bool:
	return thing.look in [ZonesMapThing.Look.PLACE, ZonesMapThing.Look.QUIET, ZonesMapThing.Look.LAIR]


func _width(thing: ZonesMapThing) -> float:
	match thing.look:
		ZonesMapThing.Look.LAIR:
			return CONFIG.lair_width
		ZonesMapThing.Look.QUIET:
			return CONFIG.quiet_width
	return CONFIG.place_width


func _landmark(thing: ZonesMapThing) -> int:
	return thing.index if thing.look == ZonesMapThing.Look.QUIET else _s.config.strongholds[thing.index].landmark


func _picture(thing: ZonesMapThing) -> Texture2D:
	if thing.look == ZonesMapThing.Look.LAIR:
		return ART.lair
	var is_free: bool = thing.look == ZonesMapThing.Look.PLACE and _s.freed[thing.index] == 1
	return (ART.free if is_free else ART.held)[_landmark(thing)]


func _middle(thing: ZonesMapThing) -> Vector3:
	return ART.lair_middle if thing.look == ZonesMapThing.Look.LAIR else ART.middles[_landmark(thing)]


# --- I nomi ------------------------------------------------------------------------------------

func _place_names() -> void:
	_tags.clear()
	var solid: Array[Rect2] = []
	var me: Vector2 = spot(_s.tamer)
	solid.append(Rect2(me - Vector2(TAMER_TALL * 0.28, TAMER_TALL * 0.95), Vector2(TAMER_TALL * 0.56, TAMER_TALL)))
	for thing: ZonesMapThing in _things:
		var size: int = CONFIG.name_size
		match thing.look:
			ZonesMapThing.Look.PLACE, ZonesMapThing.Look.LAIR, ZonesMapThing.Look.EVENT:
				pass
			ZonesMapThing.Look.QUIET, ZonesMapThing.Look.STORM, ZonesMapThing.Look.QUARTER:
				size = roundi(CONFIG.name_size * 0.78)
			ZonesMapThing.Look.RELICS:
				continue
			_:
				solid.append(body_of(thing))
				continue
		var tag: ZonesMapNames.Tag = ZonesMapNames.Tag.new()
		tag.text = thing.title
		tag.size = Vector2(ElectricUi.text_width(ZonesMapPage.NAME_FONT, thing.title, size) + 6.0, size * 1.05)
		tag.body = body_of(thing)
		if thing.look == ZonesMapThing.Look.EVENT:
			tag.body = Rect2(spot_of(thing) - Vector2.ONE * EVENT_SIZE * 0.62, Vector2.ONE * EVENT_SIZE * 1.24)
			solid.append(tag.body)
		elif thing.look == ZonesMapThing.Look.QUARTER:
			tag.body = Rect2(_corner_of(_s.config.quarter), Vector2.ZERO)
		_tags.append(tag)
	ZonesMapNames.place(_tags, solid, SHEET, CONFIG.name_gap)


# Lungo il bordo di fuori del quarto, dalla parte dove non c'è la tana: lì sta il suo nome.
func _corner_of(quarter: ZonesQuarterData) -> Vector2:
	var side: Vector2 = quarter.area.get_center().sign()
	var out: Vector2 = side * Vector2(185.0, 222.0)
	var inner: Vector2 = side * Vector2(60.0, 222.0)
	return spot(out if out.distance_to(_s.config.lair) >= inner.distance_to(_s.config.lair) else inner)


func _tag_of(title: String) -> ZonesMapNames.Tag:
	for tag: ZonesMapNames.Tag in _tags:
		if tag.text == title:
			return tag
	return null


# --- Disegno -----------------------------------------------------------------------------------

func _draw() -> void:
	if _s == null:
		return
	draw_texture(ART.table, Vector2.ZERO, TABLE)
	_light(Vector2(640.0, 520.0), Vector2(1250.0, 900.0), Color(1.0, 0.68, 0.33, 0.11))
	if _s.config.quarter != null:
		_draw_quarter()
	_draw_roads()
	if _s.has_storm():
		_draw_storm()
	if _s.event != null and _s.event.from != _s.event.to:
		_draw_way()
	var minis: Array[ZonesMapThing] = _things.filter(_is_mini)
	minis.sort_custom(func(a: ZonesMapThing, b: ZonesMapThing) -> bool: return a.at.y < b.at.y if (a == _looked) == (b == _looked) else b == _looked)
	for thing: ZonesMapThing in minis:
		_draw_mini(thing)
	_draw_signs()
	_draw_marchers()
	_draw_tamer()
	for tag: ZonesMapNames.Tag in _tags:
		_draw_tag(tag)


func _draw_mini(thing: ZonesMapThing) -> void:
	var up: float = _raised.get(thing.title, 0.0)
	var middle: Vector3 = _middle(thing)
	var zoom: float = _width(thing) / middle.z * lerpf(1.0, CONFIG.looked_size, up)
	var picture: Texture2D = _picture(thing)
	var base: Vector2 = spot_of(thing)
	var half: float = middle.z * zoom * 0.5
	_light(base + Vector2(0.0, 13.0 + 8.0 * up), Vector2(half * 2.7, half * 1.75), Color(0.0, 0.0, 0.0, 0.75))
	if up > 0.02:
		_draw_ring(base + Vector2(0.0, 10.0), half * 1.26, up)
	var at: Vector2 = base - Vector2(middle.x, middle.y) * zoom - Vector2(0.0, CONFIG.looked_rise * up)
	var tone: Color = Color(0.7, 0.72, 0.74) if thing.look == ZonesMapThing.Look.QUIET else Color.WHITE
	draw_texture_rect(picture, Rect2(at, picture.get_size() * zoom), false, tone)
	var heart: Vector2 = base - Vector2(0.0, CONFIG.looked_rise * up)
	if thing.look == ZonesMapThing.Look.LAIR:
		var beat: float = 0.5 + 0.12 * sin(_clock * 1.7) if _s.lair_open else 0.2
		_light(heart, Vector2(half * 1.7, half * 1.0), Color(LAIR_GLOW, beat))
	elif thing.look == ZonesMapThing.Look.PLACE and _s.freed[thing.index] == 0 and not _s.away.has(thing.index):
		var count: int = clampi(ceili(_s.armies[thing.index] / CONFIG.eyes_each), 1, CONFIG.eyes_most)
		_draw_eyes(heart, Vector2(half * 0.72, half * 0.4), count, thing.index * 31 + 7, zoom / (_width(thing) / middle.z))


# Le paia d'occhi rossi: sempre agli stessi posti, e ogni tanto uno batte le palpebre.
func _draw_eyes(middle: Vector2, half: Vector2, count: int, from: int, zoom: float = 1.0) -> void:
	for n: int in count:
		var turn: float = (from + n) * 2.39996
		var out: float = sqrt((n + 0.6) / count)
		var at: Vector2 = middle + Vector2.from_angle(turn) * out * half
		draw_circle(at, 7.6 * zoom, SOCKET, true, -1.0, true)
		if fposmod(_clock + n * 1.7 + from * 0.37, 5.3) < 0.13:
			continue
		for side: float in [-1.0, 1.0]:
			draw_circle(at + Vector2(3.3 * side, -1.0) * zoom, 2.3 * zoom, EYE, true, -1.0, true)


# L'anello di stoffa attorno a ciò che si guarda.
func _draw_ring(at: Vector2, half: float, alpha: float) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for n: int in 65:
		line.append(at + Vector2(cos(TAU * n / 64.0), sin(TAU * n / 64.0) * FLAT) * half)
	draw_polyline(line, Color(OCHRE_DARK, alpha), 14.0, true)
	draw_polyline(line, Color(OCHRE, alpha), 8.5, true)
	for n: int in 32:
		draw_line(line[n * 2] + (at - line[n * 2]).normalized() * 4.0, line[n * 2] - (at - line[n * 2]).normalized() * 4.0, Color(OCHRE_STITCH, alpha), 3.0, true)


# Le strade: puntini; quelle libere, un filo cucito.
func _draw_roads() -> void:
	for road: Vector4 in _s.config.paths:
		var a: Vector2 = Vector2(road.x, road.y)
		var b: Vector2 = Vector2(road.z, road.w)
		if _is_dead_end(b) or _is_dead_end(a):
			continue
		var line: PackedVector2Array = _bent(spot(a), spot(b))
		if not _s.free_roads.has(road):
			_dots(line, Color(0.79, 0.75, 0.68, 0.55), 15.0, 2.0)
			continue
		draw_polyline(line, OCHRE_DARK, 10.0, true)
		draw_polyline(line, OCHRE, 5.5, true)
		_stitch(line)


# Una tana che in questa partita non c'è: il suo sentiero finisce nel nulla.
func _is_dead_end(at: Vector2) -> bool:
	for lair: Vector2 in _s.config.lairs:
		if at.distance_to(lair) < 12.0:
			return lair.distance_to(_s.config.lair) > 1.0
	return false


func _bent(a: Vector2, b: Vector2) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	var pull: Vector2 = (a + b) * 0.5 + (b - a).orthogonal().normalized() * minf(a.distance_to(b) * 0.07, 16.0)
	var steps: int = maxi(ceili(a.distance_to(b) / 6.0), 2)
	for n: int in steps + 1:
		var t: float = n / float(steps)
		line.append(a.lerp(pull, t).lerp(pull.lerp(b, t), t))
	return line


func _dots(line: PackedVector2Array, color: Color, gap: float, half: float) -> void:
	var far: float = 0.0
	for n: int in range(1, line.size()):
		far += line[n - 1].distance_to(line[n])
		if far >= gap:
			far = 0.0
			draw_circle(line[n], half, color, true, -1.0, true)


func _stitch(line: PackedVector2Array) -> void:
	for n: int in range(1, line.size() - 1, 2):
		var side: Vector2 = line[n - 1].direction_to(line[n + 1]).orthogonal() * 2.8
		draw_line(line[n] - side, line[n] + side, OCHRE_STITCH, 2.5, true)


# La strada di chi cammina (creatura rara, Colosso): tratteggiata, con la punta dove arriva.
func _draw_way() -> void:
	var color: Color = _s.event.event.color
	var a: Vector2 = spot(_s.event.from)
	var b: Vector2 = spot(_s.event.to)
	var way: Vector2 = a.direction_to(b)
	draw_dashed_line(a, b - way * 14.0, INK, 7.0, 14.0, true, true)
	draw_dashed_line(a, b - way * 14.0, color, 3.5, 14.0, true, true)
	draw_colored_polygon(PackedVector2Array([b + way * 6.0, b - way * 17.0 + way.orthogonal() * 10.0, b - way * 17.0 - way.orthogonal() * 10.0]), color)


func _draw_storm() -> void:
	var road: Vector4 = _s.config.storm_path
	draw_dashed_line(spot(Vector2(road.x, road.y)), spot(Vector2(road.z, road.w)), Color(STORM, 0.5), 3.0, 12.0, true, true)
	var cloud: PackedVector2Array = PackedVector2Array()
	for n: int in PUFFS * 6:
		var turn: float = TAU * n / (PUFFS * 6.0)
		cloud.append(spot(_s.storm_at + Vector2.from_angle(turn) * _s.storm_radius * (0.9 + 0.1 * absf(sin(turn * PUFFS * 0.5)))))
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(cloud, _slab(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0))):
		var is_looked: bool = _looked != null and _looked.look == ZonesMapThing.Look.STORM
		draw_colored_polygon(piece, Color(0.16, 0.21, 0.36, 0.62))
		piece.append(piece[0])
		draw_polyline(piece, Color(STORM, 1.0 if is_looked else 0.6), 4.0 if is_looked else 2.0, true)


func _draw_quarter() -> void:
	var quarter: ZonesQuarterData = _s.config.quarter
	var area: Rect2 = quarter.area.intersection(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0))
	var is_looked: bool = _looked != null and _looked.look == ZonesMapThing.Look.QUARTER
	var shape: PackedVector2Array = _slab(area)
	draw_colored_polygon(shape, Color(quarter.color, 0.24 if is_looked else 0.1))
	shape.append(shape[0])
	for n: int in 4:
		draw_dashed_line(shape[n], shape[n + 1], Color(quarter.color, 0.95 if is_looked else 0.5), 4.0 if is_looked else 2.0, 9.0, true, true)


func _slab(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([spot(area.position), spot(Vector2(area.end.x, area.position.y)), spot(area.end), spot(Vector2(area.position.x, area.end.y))])


func _draw_signs() -> void:
	for k: int in mini(_s.errand_spots.size(), _s.errands_done.size()):
		if _s.errands_done[k] == 1:
			_s.config.errands[k].draw_symbol_in(BONE, self, spot(_s.errand_spots[k]), SIGN_SIZE * 0.7, DONE)
	for thing: ZonesMapThing in _things:
		var at: Vector2 = spot_of(thing)
		var size: float = SIGN_SIZE * (1.45 if thing == _looked else 1.0)
		if thing == _looked and thing.look in [ZonesMapThing.Look.ERRAND, ZonesMapThing.Look.ALTAR, ZonesMapThing.Look.MARCH, ZonesMapThing.Look.EVENT]:
			_draw_ring(at + Vector2(0.0, 6.0), 40.0, 1.0)
		match thing.look:
			ZonesMapThing.Look.ERRAND:
				var errand: ZonesErrandData = _s.config.errands[thing.index]
				if thing.index == _s.call and thing != _looked:
					draw_arc(at, SIGN_SIZE * (0.85 + 0.08 * sin(_clock * 5.0)), 0.0, TAU, 32, OCHRE, 3.0, true)
				errand.draw_symbol_in(BONE, self, at, size)
				if errand.is_double:
					_write(at + Vector2(size * 0.55, -size * 0.25), "x2", 21, _s.config.quarter.color.lightened(0.4))
			ZonesMapThing.Look.ALTAR:
				_draw_altar_mark(at, size)
			ZonesMapThing.Look.EVENT:
				var color: Color = _s.event.event.color
				draw_circle(at, EVENT_SIZE * 0.62, Color(INK, 0.8), true, -1.0, true)
				draw_arc(at, EVENT_SIZE * (0.62 + 0.04 * sin(_clock * 4.0)), 0.0, TAU, 40, color, 3.5, true)
				_s.event.event.draw_symbol(self, at, EVENT_SIZE * 0.8)


# Il segno di un altare: la pietra spaccata, e la luce sopra.
func _draw_altar_mark(at: Vector2, size: float) -> void:
	for ink: Array in [[Color(0.0, 0.0, 0.0, 0.85), size * 0.08], [ZonesAltars.COLOR, 0.0]]:
		for part: PackedVector2Array in [
				PackedVector2Array([Vector2(-0.8, 0.8), Vector2(-0.66, -0.05), Vector2(0.02, -0.05), Vector2(0.24, 0.8)]),
				PackedVector2Array([Vector2(0.46, 0.8), Vector2(0.24, 0.05), Vector2(0.7, 0.05), Vector2(0.86, 0.8)]),
				PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.3, -0.62), Vector2(0.0, -0.24), Vector2(-0.3, -0.62)])]:
			var shape: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in part:
				shape.append(at + corner * size * 0.5)
			draw_colored_polygon(shape, ink[0])
			if ink[1] > 0.0:
				shape.append(shape[0])
				draw_polyline(shape, ink[0], ink[1] * 2.0)


# Chi marcia: pochi occhi che si muovono insieme, e quanti sono.
func _draw_marchers() -> void:
	for k: int in _s.marcher_centers.size():
		var at: Vector2 = spot(_s.marcher_centers[k])
		if _s.marcher_kinds[k] == ZonesWar.Kind.PATROL:
			_draw_eyes(at, Vector2.ZERO, 1, k * 13, 0.75)
			continue
		_draw_eyes(at, Vector2(17.0, 9.0), clampi(ceili(_s.marcher_sizes[k] / 25.0), 2, 6), k * 13, 0.9)
		_write(at + Vector2(24.0, 8.0), str(_s.marcher_sizes[k]), 24, ZonesMapFacts.marcher_color(_s.marcher_kinds[k]))


# Dove sei, e da che parte guardi.
func _draw_tamer() -> void:
	var at: Vector2 = spot(_s.tamer)
	_light(at, Vector2(74.0, 42.0), Color(0.0, 0.0, 0.0, 0.8))
	# Lo sguardo: un ventaglio di luce, più largo di lui, così si vede anche quando guarda lontano.
	var fan: PackedVector2Array = PackedVector2Array([at])
	var colors: PackedColorArray = PackedColorArray([Color(OCHRE, 0.9)])
	for n: int in 13:
		var ray: Vector2 = _s.way.rotated(deg_to_rad(-36.0 + 6.0 * n)) * LOOK_LONG
		fan.append(at + Vector2(ray.x, ray.y * FLAT))
		colors.append(Color(OCHRE, 0.0))
	draw_polygon(fan, colors)
	if tamer_picture != null:
		var size: Vector2 = tamer_picture.get_size() * TAMER_TALL / tamer_picture.get_height()
		draw_texture_rect(tamer_picture, Rect2(at - Vector2(size.x * 0.5, size.y * 0.93), size), false, Color(1.5, 1.45, 1.4))


func _draw_tag(tag: ZonesMapNames.Tag) -> void:
	# Di quello che si guarda il nome è già grande, a destra.
	if _looked != null and tag.text == _looked.title:
		return
	var color: Color = BONE
	for thing: ZonesMapThing in _things:
		if thing.title == tag.text:
			match thing.look:
				ZonesMapThing.Look.QUIET:
					color = QUIET
				ZonesMapThing.Look.STORM:
					color = STORM
				ZonesMapThing.Look.QUARTER:
					color = _s.config.quarter.color.lightened(0.35)
				ZonesMapThing.Look.EVENT:
					color = _s.event.event.color.lightened(0.35)
	var size: int = roundi(tag.size.y / 1.05)
	var at: Vector2 = tag.rect.position + Vector2(3.0, tag.size.y * 0.8)
	draw_string_outline(ZonesMapPage.NAME_FONT, at, tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 10, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(ZonesMapPage.NAME_FONT, at, tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _write(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string_outline(ElectricUi.small_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(ElectricUi.small_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


# Una macchia di luce, o d'ombra, morbida.
func _light(at: Vector2, size: Vector2, color: Color) -> void:
	draw_texture_rect(_glow, Rect2(at - size * 0.5, size), false, color)

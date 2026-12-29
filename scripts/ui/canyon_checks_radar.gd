class_name CanyonChecksRadar
## Controlli del radar nel canyon (K4b, compito 7): torrente, guadi, parete e massi al loro
## posto sotto i puntini, e niente in più dove la mappa non c'è.
## shown_water e shown_rocks danno contorni chiusi, un lato alla volta: se un punto ci cade
## dentro lo dice quante volte li attraversa una linea che parte da lì.

const CHECKS: int = 14
## Di quanti pixel può sbagliare un contorno.
const PIXELS: float = 2.0
## Ogni quanto si guarda un punto del campo, e quanto fitto lungo il torrente e attorno alle rocce.
const GRID: float = 1.5
const FINE: float = 0.1
## Il varco di un guado, in parti di ford_width.
const FORD_SHARE: float = 0.8
## Quanto un colore sullo schermo può scostarsi da quello dei dati (ci passa sopra il riquadro della camera).
const COLOR_NEAR: float = 0.12
## Di fianco al guado, quanto basta perché il segno del domatore non copra il varco, in unità.
const BESIDE: float = 10.0
const STEPS: int = 20
## Le foto: quanti nemici fa la folla, quanto la si aspetta, e quanto si ingrandisce il radar.
const CROWD: int = 250
const CROWD_SECONDS: float = 8.0
const ENLARGED: int = 4


static func run(test: CanyonGameTest) -> void:
	var radar: Minimap = test.get_node(^"Main/Minimap")
	var shape: MapShape = test._terrain.shape
	_place_checks(test, radar, shape)
	_ford_check(test, radar, shape)
	_rock_checks(test, radar, shape)
	await _turn_check(test, radar, shape)
	_change_check(test, radar, shape)
	_border_checks(test, radar, shape)
	await _redraw_checks(test, radar, shape)
	await _picture_checks(test, radar, shape)
	test._put_tamer(shape.start)


# Da tanti posti: dove la mappa ha acqua o roccia il radar la disegna, altrove no.
static func _place_checks(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var wrong := PackedStringArray()
	var beyond: int = 0
	var points: int = 0
	var wet: int = 0
	var stony: int = 0
	var near: float = PIXELS / radar.zoom()
	for spot: Vector2 in _spots(shape):
		test._put_tamer(spot)
		var water: PackedVector2Array = radar.shown_water()
		var rocks: PackedVector2Array = radar.shown_rocks()
		for p: Vector2 in water + rocks:
			points += 1
			beyond += int(radar.is_outside(p) or _within(radar, p) < -near)
		for p: Vector2 in water:
			beyond += int(shape.nearest_inside(p).distance_to(p) > CanyonChecksAim.ON_LINE)
		var reach: float = radar.config.radius
		var y: float = -reach
		while y <= reach:
			var x: float = -reach
			while x <= reach:
				var p: Vector2 = spot + Vector2(x, y)
				x += GRID
				if _within(radar, p) < near:
					continue
				var deep: float = _water_depth(p, shape, near)
				if absf(deep) > near:
					wet += int(deep > 0.0)
					if _holds(water, p) != (deep > 0.0):
						wrong.append("acqua in %s da %s" % [p, spot])
				deep = _rock_depth(p, shape)
				if absf(deep) > near:
					stony += int(deep > 0.0)
					if _holds(rocks, p) != (deep > 0.0):
						wrong.append("roccia in %s da %s" % [p, spot])
			y += GRID
	test._check("radar: l'acqua sta dentro la linea su cui ci si ferma, e tutto dentro la cornice", points > 0 and beyond == 0,
			"%d punti, %d fuori" % [points, beyond])
	test._check("radar: acqua e rocce dove le ha la mappa, e solo lì", wet > 100 and stony > 10 and wrong.is_empty(),
			"%d punti d'acqua e %d di roccia; sbagliati %d %s" % [wet, stony, wrong.size(), "; ".join(wrong.slice(0, 3))])


# A ogni guado il torrente si interrompe. La larghezza è quella lungo il corso; il punto più stretto,
# su una riva, lo è di meno anche nella mappa vera (un guado è un cerchio): si scrive e basta.
static func _ford_check(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var good: int = 0
	var told := PackedStringArray()
	var line: PackedVector2Array = _stream(shape).points
	for ford: Vector2 in shape.fords:
		test._put_tamer(ford)
		var water: PackedVector2Array = radar.shown_water()
		var middle: Vector2 = MapShape.nearest_on(ford, line)
		var way: Vector2 = _way(middle, line)
		# Lungo il corso, dal guado in su e in giù, fino alla prima acqua.
		var gap: float = 0.0
		var ends: int = 0
		for side: float in [-1.0, 1.0]:
			var far: float = 0.0
			while far < shape.ford_width * 2.0:
				far += FINE
				var p: Vector2 = MapShape.nearest_on(middle + way * side * far, line)
				if _holds(water, p):
					ends += 1
					break
			gap += far
		# Nel punto più stretto: fra un'acqua e l'altra, dalle due parti.
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for p: Vector2 in water:
			if p.distance_to(ford) < shape.ford_width:
				if (p - ford).dot(way) < 0.0:
					up.append(p)
				else:
					down.append(p)
		var narrow: float = INF
		for a: Vector2 in up:
			for b: Vector2 in down:
				narrow = minf(narrow, a.distance_to(b))
		good += int(ends == 2 and gap >= shape.ford_width * FORD_SHARE and is_finite(narrow))
		told.append("%.1f pixel lungo il corso, %.1f nel punto più stretto" % [gap * radar.zoom(), narrow * radar.zoom()])
	test._check("radar: a ogni guado c'è un varco", good == shape.fords.size() and good > 0,
			"%s; ne servono %.1f" % ["; ".join(told), shape.ford_width * FORD_SHARE * radar.zoom()])


# La parete e i massi, uno per uno, da lì vicino.
static func _rock_checks(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var rocks: int = 0
	var seen: int = 0
	var worst: float = 0.0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		rocks += 1
		test._put_tamer(obstacle.points[0] + Vector2(0.0, obstacle.radius * 4.0))
		var drawn: PackedVector2Array = radar.shown_rocks()
		var middle: bool = not drawn.is_empty()
		for k: int in obstacle.points.size() - 1:
			middle = middle and _holds(drawn, (obstacle.points[k] + obstacle.points[k + 1]) * 0.5)
		seen += int(middle)
		# Quanto il suo contorno si scosta dallo spessore vero, nei due sensi.
		for k: int in range(0, drawn.size(), 2):
			var p: Vector2 = (drawn[k] + drawn[k + 1]) * 0.5
			var off: float = p.distance_to(MapShape.nearest_on(p, obstacle.points))
			if off < obstacle.radius * 2.0 and _within(radar, p) > obstacle.radius:
				worst = maxf(worst, absf(off - obstacle.radius))
	test._check("radar: la parete e i massi ci sono tutti", rocks == 6 and seen == rocks, "%d su %d" % [seen, rocks])
	test._check("radar: parete e massi al loro posto", seen > 0 and worst * radar.zoom() < PIXELS, "%.2f pixel al peggio" % (worst * radar.zoom()))


static func _turn_check(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	test._put_tamer(shape.fords[0])
	await test._frames(2)
	var water: PackedVector2Array = radar.shown_water()
	var rocks: PackedVector2Array = radar.shown_rocks()
	var turned: float = test._rig._turn
	test._look_turned(CanyonGameTest.QUARTER)
	await test._seconds(0.5)
	turned = absf(test._rig._turn - turned)
	test._check("radar: girando la telecamera acqua e rocce restano lì", turned > 1.0 and not water.is_empty() and not rocks.is_empty()
			and water == radar.shown_water() and rocks == radar.shown_rocks(), "girata di %.0f" % turned)
	test._look_turned(-CanyonGameTest.QUARTER)
	await test._seconds(0.5)


# Un'altra mappa a partita cominciata: un masso solo, al centro, e niente acqua.
static func _change_check(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var rock := MapObstacle.new()
	rock.points = PackedVector2Array([Vector2(3.0, 0.0), Vector2(6.0, 0.0)])
	rock.radius = 1.0
	var other := MapShape.new()
	other.cell = shape.cell
	other.obstacles = [rock]
	test._put_tamer(shape.fords[0])
	var before: bool = not radar.shown_water().is_empty()
	radar.map_shape = other
	test._put_tamer(Vector2.ZERO)
	var right: bool = radar.shown_water().is_empty() and _holds(radar.shown_rocks(), Vector2(4.5, 0.0)) and not _holds(radar.shown_rocks(), Vector2(4.5, 2.0))
	radar.map_shape = null
	right = right and radar.shown_water().is_empty() and radar.shown_rocks().is_empty()
	radar.map_shape = shape
	test._put_tamer(shape.fords[0])
	test._check("radar: cambiando mappa cambiano acqua e rocce", before and right and not radar.shown_water().is_empty())


# Il bordo è quello di prima, con o senza ostacoli; e «il bordo è vicino» è vero ogni volta che se ne vede un pezzo.
static func _border_checks(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var bare := MapShape.new()
	bare.cell = shape.cell
	bare.obstacles = shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == MapObstacle.Kind.BORDER)
	var same: bool = true
	var shown: int = 0
	var wrong := PackedStringArray()
	for spot: Vector2 in _spots(shape):
		test._put_tamer(spot)
		var border: PackedVector2Array = radar.shown_border()
		shown += int(not border.is_empty())
		# Fra un trattino e l'altro c'è un vuoto: a cavallo del raggio le due risposte possono scostarsi di quello.
		var away: float = MapShape.nearest_on(spot, shape.stop_line()).distance_to(spot) - radar.config.radius
		if (not border.is_empty() and not radar._arena_near()) or (absf(away) > Minimap.BORDER_DASH / radar.zoom() and radar._arena_near() != (away < 0.0)):
			wrong.append("%s" % spot)
		radar.map_shape = bare
		same = same and border == radar.shown_border()
		radar.map_shape = shape
	test._check("radar: gli ostacoli non entrano nel bordo", same and shown > 0, "visto da %d posti" % shown)
	test._check("radar: sa quando il bordo è vicino", shown > 0 and wrong.is_empty(), "; ".join(wrong))


# Il foglio degli ostacoli si ridisegna solo camminando; dove la mappa non ne ha non c'è, e pietra e
# fondo restano quelli disegnati all'inizio.
static func _redraw_checks(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var drawn: Array[int] = [0]
	var count := func() -> void: drawn[0] += 1
	var ground: Control = radar._ground
	var stood: bool = ground != null and ground.get_index() > radar._cone.get_index() and radar._back.get_index() < radar._dots.get_index()
	var walked: int = 0
	var still: int = 0
	if ground != null:
		ground.draw.connect(count)
		walked = await _walk(test, shape, drawn)
		drawn[0] = 0
		await test._frames(STEPS)
		still = drawn[0]
	test._check("radar: gli ostacoli stanno sopra il campo inquadrato e sotto i puntini, e si ridisegnano solo camminando",
			stood and walked >= STEPS - 1 and walked <= STEPS + 1 and still == 0, "%d volte su %d passi, %d da fermo" % [walked, STEPS, still])
	var fixed: Array[Node] = [radar._back, radar._back.get_child(0)]
	for sheet: Control in fixed:
		sheet.draw.connect(count)
	var told := PackedStringArray()
	var clean: bool = true
	for map: MapShape in [null, MapShape.new()]:
		radar.map_shape = map
		await test._frames(3)
		var again: int = await _walk(test, shape, drawn)
		clean = clean and again == 0 and radar._ground == null and radar._back.get_child_count() == 2
		told.append("%d ridisegni, %d fogli" % [again, radar._back.get_child_count()])
	for sheet: Control in fixed:
		sheet.draw.disconnect(count)
	radar.map_shape = shape
	test._check("radar: senza mappa, o senza ostacoli, nessun foglio in più e il fondo non si ridisegna mai", clean, "; ".join(told))


# Una camminata accanto al guado: quante volte si è ridisegnato ciò che si conta.
static func _walk(test: CanyonGameTest, shape: MapShape, drawn: Array[int]) -> int:
	test._put_tamer(shape.fords[0])
	await test._frames(3)
	drawn[0] = 0
	for step: int in STEPS:
		test._put_tamer(shape.fords[0] + Vector2((step + 1) * 0.1, 0.0))
		await test._frames(1)
	return drawn[0]


# Quello che si vede davvero (i colori si leggono col domatore di fianco al guado): acqua, varco, roccia, e un nemico sopra l'acqua.
static func _picture_checks(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var stream: PackedVector2Array = _stream(shape).points
	var ford: Vector2 = shape.fords[0]
	var middle: Vector2 = MapShape.nearest_on(ford, stream)
	var way: Vector2 = _way(middle, stream)
	var wet: Vector2 = MapShape.nearest_on(middle + way * shape.ford_width, stream)
	var beside: Vector2 = shape.nearest_free(middle + way.orthogonal() * BESIDE, false)
	var stone: MapObstacle = null
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK and obstacle.points[0].distance_to(ford) < radar.config.radius * 0.8:
			stone = obstacle
	var rock: Vector2 = (stone.points[0] + stone.points[1]) * 0.5 if stone != null else Vector2.INF
	test._empty_horde()
	test._put_tamer(beside)
	# Intanto l'orda non manda i suoi puntini: cancellerebbe quello di prova.
	var sent: MinimapConfig = test._horde.radar
	test._horde.radar = null
	radar.on_radar_changed(beside, PackedVector2Array())
	await test._frames(3)
	var plain: Image = await _picture(test)
	radar.on_radar_changed(beside, PackedVector2Array([wet]))
	var dotted: Image = await _picture(test)
	radar.on_radar_changed(beside, PackedVector2Array())
	radar.on_fog_changed(true)
	var foggy: Image = await _picture(test)
	radar.on_fog_changed(false)
	test._horde.radar = sent
	var water: float = _far(_seen(plain, radar, wet), radar.config.water_color)
	var gap: float = _far(_seen(plain, radar, middle), radar.config.water_color)
	var gray: float = _far(_seen(plain, radar, rock), radar.config.rock_color) if stone != null else INF
	var dot: float = _far(_seen(dotted, radar, wet), radar.config.horde_color)
	test._check("radar: sullo schermo si vedono acqua, varco e roccia", water < COLOR_NEAR and gap > COLOR_NEAR * 2.0 and gray < COLOR_NEAR,
			"scarto acqua %.2f, varco %.2f, roccia %.2f" % [water, gap, gray])
	test._check("radar: i puntini stanno sopra l'acqua", dot < COLOR_NEAR and water < COLOR_NEAR, "scarto %.2f" % dot)
	var veil: float = maxf(_far(_seen(foggy, radar, wet), Minimap.FOG_COLOR), _far(_seen(foggy, radar, rock), Minimap.FOG_COLOR) if stone != null else INF)
	test._check("radar: nella nebbia non si vedono nemmeno acqua e rocce", veil < COLOR_NEAR and water < COLOR_NEAR, "scarto %.2f" % veil)
	if not test._shots_folder.is_empty():
		await _take_shots(test, radar, shape)


# Le foto per chi guarda, ognuna anche col solo radar ingrandito: partenza, i guadi di fianco, la
# parete, i massi, contro il bordo dove entra il torrente, e la folla attorno al torrente.
static func _take_shots(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var stream: PackedVector2Array = _stream(shape).points
	var spots: Dictionary[String, Vector2] = {"partenza": shape.start}
	for k: int in shape.fords.size():
		var middle: Vector2 = MapShape.nearest_on(shape.fords[k], stream)
		spots["guado_%d" % k] = shape.nearest_free(middle + _way(middle, stream).orthogonal() * BESIDE, false)
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK:
			var title: String = "parete" if obstacle.points.size() > 2 else "masso"
			if not spots.has(title):
				spots[title] = shape.nearest_free(obstacle.points[0] + Vector2(0.0, obstacle.radius * 4.0), false)
	spots["bordo"] = shape.nearest_free(_mouth(shape), false)
	spots["folla"] = spots["guado_0"]
	for title: String in spots:
		var crowd: bool = title == "folla"
		test._put_tamer(spots[title])
		test._horde.spawn(CROWD if crowd else CanyonGameTest.FEW * 3)
		await test._seconds(CROWD_SECONDS if crowd else 1.5)
		var whole: Image = await _picture(test)
		whole.save_png(test._shots_folder.path_join("radar_%s.png" % title))
		var side: int = int(radar.config.diameter + radar.config.margin.y * 2.0)
		var near: Image = whole.get_region(Rect2i(Vector2i(radar._center()) - Vector2i.ONE * (side / 2), Vector2i.ONE * side).intersection(Rect2i(Vector2i.ZERO, whole.get_size())))
		near.resize(near.get_width() * ENLARGED, near.get_height() * ENLARGED, Image.INTERPOLATE_NEAREST)
		near.save_png(test._shots_folder.path_join("radar_%s_x%d.png" % [title, ENLARGED]))
		test._empty_horde()


static func _picture(test: CanyonGameTest) -> Image:
	await test._frames(1)
	await RenderingServer.frame_post_draw
	return test.get_viewport().get_texture().get_image()


# Il colore sullo schermo dove il radar mette quel punto del campo.
static func _seen(image: Image, radar: Minimap, p: Vector2) -> Color:
	var at: Vector2 = radar.get_viewport().get_final_transform() * (radar._center() + radar.mark_at(p))
	return image.get_pixelv(Vector2i(at))


static func _far(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


# Da dove si guarda: partenza, guadi, dove il torrente entra nel campo, le rocce, contro il bordo.
static func _spots(shape: MapShape) -> PackedVector2Array:
	var spots: PackedVector2Array = [shape.start, _mouth(shape)]
	spots.append_array(shape.fords)
	spots.append_array(CanyonChecksAim.places(shape))
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK:
			spots.append(obstacle.points[0])
	return spots


# Il primo punto del torrente dentro il campo.
static func _mouth(shape: MapShape) -> Vector2:
	for p: Vector2 in _stream(shape).points:
		if shape.nearest_inside(p) == p:
			return p
	return shape.start


static func _stream(shape: MapShape) -> MapObstacle:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			return obstacle
	return MapObstacle.new()


# Il verso di una spezzata nel suo punto `p`.
static func _way(p: Vector2, line: PackedVector2Array) -> Vector2:
	for k: int in line.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p) < CanyonChecksAim.ON_LINE:
			return line[k].direction_to(line[k + 1])
	return Vector2.RIGHT


# Quanto un punto sta dentro l'acqua che si può vedere (negativo = quanto ne è fuori): nel letto,
# fuori dai guadi, dentro la linea su cui ci si ferma. Chi è fuori dal letto di più di `near` unità
# è fuori e basta: il resto non si guarda.
static func _water_depth(p: Vector2, shape: MapShape, near: float) -> float:
	var stream: MapObstacle = _stream(shape)
	var depth: float = stream.radius - p.distance_to(MapShape.nearest_on(p, stream.points))
	if depth < -near:
		return depth
	for ford: Vector2 in shape.fords:
		depth = minf(depth, p.distance_to(ford) - shape.ford_width * 0.5)
	var away: float = p.distance_to(MapShape.nearest_on(p, shape.stop_line()))
	return minf(depth, away if shape.nearest_inside(p) == p else -away)


static func _rock_depth(p: Vector2, shape: MapShape) -> float:
	var depth: float = -INF
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.ROCK:
			depth = maxf(depth, obstacle.radius - p.distance_to(MapShape.nearest_on(p, obstacle.points)))
	return depth


# Quanto un punto del campo sta dentro la cornice di pietra del disco, in unità (negativo = quanto ci sale sopra).
static func _within(radar: Minimap, p: Vector2) -> float:
	var at: Vector2 = (p - radar._tamer) * radar.zoom()
	var disc: PackedVector2Array = radar._disc()
	var away: float = INF
	for k: int in disc.size():
		away = minf(away, (at - disc[k]).dot(disc[k].direction_to(disc[(k + 1) % disc.size()]).orthogonal()) * -1.0)
	return (away - Minimap.STONE) / radar.zoom()


# Se un punto sta dentro dei contorni dati un lato alla volta.
static func _holds(sides: PackedVector2Array, p: Vector2) -> bool:
	var inside: bool = false
	for k: int in range(0, sides.size(), 2):
		var a: Vector2 = sides[k]
		var b: Vector2 = sides[k + 1]
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y):
			inside = not inside
	return inside

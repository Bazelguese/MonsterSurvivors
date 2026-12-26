class_name MapChecksRocks
extends RefCounted
## I controlli delle rocce per la vetrina della mappa (map_view_test.gd, che li
## conta e li stampa). Guardano i dati e le forme vere, vertice per vertice:
## funzionano anche senza schermo.

const MIN_ROCKS: int = 20
## Tutte le rocce insieme, in triangoli.
const MAX_TRIANGLES: int = 60000
## Lungo un ostacolo di roccia si guarda ogni tanto così (unità).
const COVER_STEP: float = 1.5
## Il contorno della base si guarda ogni tanto così (unità).
const FOOT_STEP: float = 0.25
## I vertici entro questa distanza dal più basso sono la base della forma.
const BASE_TOLERANCE: float = 0.01
## Quanti posti sbagliati si scrivono, al massimo.
const MAX_LISTED: int = 6
## Il bordo: si guarda verso fuori partendo da questo tanto dentro il campo (se una
## roccia sporge si vede dal davanti), fino a questo tanto oltre dove ci si ferma.
const LOOK_BACK: float = 1.5
const LOOK_AHEAD: float = 6.0
## Il tetto (MapShape.roof_at): quante sonde scrive il forno, e di quanto può sbagliare.
const ROOF_PROBES: int = 64
const ROOF_TOLERANCE: float = 0.05
## Le domande del bordo (MapShape): quanti punti si guardano lungo la linea su cui ci si
## ferma, di quanto un punto "sulla linea" può scostarsene, quanto lontano si prova ad
## andare, e quanto è lungo un passo.
const LINE_SPOTS: int = 200
const LINE_TOLERANCE: float = 0.001
const FAR_WALK: float = 200.0
const LONG_STEP: float = 3.0
## Chi parte proprio dalla linea e va verso la partenza coi passi della griglia (slid): da
## quanti punti, con che passi, per quanta strada, e quanto lontano deve arrivare almeno (in
## una rientranza la griglia fa scivolare di lato, e un po' di strada si perde).
const LINE_WALKERS: int = 400
const SMALL_STEPS: Array[float] = [0.02, 0.05, 0.1]
const LINE_WALK: float = 3.0
const LINE_WALK_LEAST: float = 2.4


## L'esito di un controllo.
class Result extends RefCounted:
	var what: String
	var ok: bool
	var detail: String

	func _init(new_what: String, new_ok: bool, new_detail: String) -> void:
		what = new_what
		ok = new_ok
		detail = new_detail


static func run(map: MapData) -> Array[Result]:
	var results: Array[Result] = [_check_list(map.look)]
	# Se l'elenco è rotto le forme non si possono guardare: gli altri non passano.
	if results[0].ok:
		var tops: PackedFloat32Array = _tops(map)
		results.append_array([_check_inside(map, tops), _check_low(map), _check_seated(map),
				_check_covered(map, tops), _check_border(map), _check_roof(map)])
	else:
		for what: String in ["dentro le forme", "basse nel campo", "appoggiate", "ostacoli coperti",
				"bordo chiuso", "tetto"]:
			results.append(Result.new(what, false, "senza rocce non c'è niente da guardare"))
	return results


static func _check_list(look: MapLook) -> Result:
	var whole: bool = look.rocks.size() % MapLook.ROCK_STRIDE == 0
	var triangles: int = 0
	var wrong: int = 0
	if whole:
		for i: int in look.rock_count():
			var shape: int = look.rock_shape(i)
			if shape < 0 or shape >= look.rock_meshes.size() or look.rock_meshes[shape] == null:
				wrong += 1
			else:
				triangles += look.rock_meshes[shape].get_faces().size() / 3
	return Result.new("rocce", whole and look.rock_count() >= MIN_ROCKS and wrong == 0
			and triangles <= MAX_TRIANGLES,
			"%d rocce (almeno %d) di %d forme, %d numeri, %d senza forma, %d triangoli in tutto (al massimo %d)" % [
			look.rock_count(), MIN_ROCKS, look.rock_meshes.size(), look.rocks.size(), wrong, triangles,
			MAX_TRIANGLES])


## Chi è alto abbastanza da coprire una creatura sta dove non si cammina.
static func _check_inside(map: MapData, tops: PackedFloat32Array) -> Result:
	var tall: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.look.rock_count():
		if tops[i] <= map.limits.max_decor_height:
			continue
		tall += 1
		var spot: Vector2 = _spot(map, i)
		var inside: bool = false
		for obstacle: MapObstacle in map.shape.obstacles:
			if obstacle.kind != MapObstacle.Kind.WATER:
				inside = inside or distance(spot, obstacle) <= obstacle.radius
		if not inside:
			wrong.append(_place(spot))
	return Result.new("dentro le forme", tall > 0 and wrong.is_empty(),
			"%d rocce più alte di %.1f, %d col centro fuori da roccia e bordo%s" % [tall,
			map.limits.max_decor_height, wrong.size(), _list(wrong)])


## Dentro il campo niente copre troppo: si guarda ogni vertice che sta dalla parte
## dove si cammina, anche quelli di una roccia del bordo che sporge.
static func _check_low(map: MapData) -> Result:
	var stop_line: PackedVector2Array = stop_line_of(map.shape)
	var inside: int = 0
	var highest: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.look.rock_count():
		var place: Transform3D = map.look.rock_transform(i, map.shape)
		var top: float = -INF
		for vertex: Vector3 in map.look.rock_meshes[map.look.rock_shape(i)].get_faces():
			var point: Vector3 = place * vertex
			var spot := Vector2(point.x, point.z)
			var height: float = point.y - map.shape.height_at(spot)
			if height > maxf(top, 0.0) and Geometry2D.is_point_in_polygon(spot, stop_line):
				top = height
		if top <= 0.0:
			continue
		inside += 1
		highest = maxf(highest, top)
		if top > map.limits.max_field_obstacle_height:
			wrong.append("%s alta %.2f" % [_place(_spot(map, i)), top])
	return Result.new("basse nel campo", inside > 0 and wrong.is_empty(),
			"%d rocce hanno vertici dove si cammina, il più alto a %.2f dal terreno (al massimo %.1f)%s" % [
			inside, highest, map.limits.max_field_obstacle_height, _list(wrong)])


## La base di ogni roccia è interrata tutt'attorno: niente fessure da cui si
## vede sotto. Si segue il giro più largo della base (l'inviluppo dei vertici più
## bassi, che contiene tutti i suoi blocchi), lato per lato.
static func _check_seated(map: MapData) -> Result:
	var outlines: Array[PackedVector3Array] = []
	for mesh: Mesh in map.look.rock_meshes:
		outlines.append(_base_outline(mesh))
	var points: int = 0
	var shallowest: float = INF
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.look.rock_count():
		var place: Transform3D = map.look.rock_transform(i, map.shape)
		var outline: PackedVector3Array = outlines[map.look.rock_shape(i)]
		var least: float = -INF if outline.size() < 3 else INF
		for corner: int in outline.size():
			var from: Vector3 = place * outline[corner]
			var to: Vector3 = place * outline[(corner + 1) % outline.size()]
			var pieces: int = maxi(1, ceili(from.distance_to(to) / FOOT_STEP))
			for piece: int in pieces:
				var foot: Vector3 = from.lerp(to, float(piece) / pieces)
				least = minf(least, map.shape.height_at(Vector2(foot.x, foot.z)) - foot.y)
				points += 1
		shallowest = minf(shallowest, least)
		if least <= 0.0:
			wrong.append("%s scoperta di %.2f" % [_place(_spot(map, i)), -least])
	return Result.new("appoggiate", points > 0 and wrong.is_empty(),
			"%d punti sul contorno delle basi, il meno interrato %.2f sotto il terreno%s" % [points,
			shallowest, _list(wrong)])


## Niente muri invisibili: dove un ostacolo di roccia ferma chi cammina c'è una
## roccia che si vede (non un sassolino da decorazione).
static func _check_covered(map: MapData, tops: PackedFloat32Array) -> Result:
	var points: int = 0
	var worst: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for point: Vector2 in along(obstacle.points, COVER_STEP):
			var nearest: float = INF
			for i: int in map.look.rock_count():
				if tops[i] > map.limits.max_decor_height:
					nearest = minf(nearest, point.distance_to(_spot(map, i)))
			points += 1
			worst = maxf(worst, nearest)
			if nearest > obstacle.radius:
				wrong.append(_place(point))
	return Result.new("ostacoli coperti", points > 0 and wrong.is_empty(),
			"%d punti lungo parete e massi, la roccia più vicina al massimo a %.2f, %d scoperti%s" % [
			points, worst, wrong.size(), _list(wrong)])


## Niente muri invisibili nemmeno al bordo: davanti a chi si ferma c'è roccia, più
## alta di una decorazione. Da ogni punto della linea dove ci si ferma si guarda
## dritto verso fuori, contro i triangoli veri delle rocce. Fuori dal conto solo le due
## bocche del torrente: quanto sono larghe e dove cominciano e finiscono è scritto nel
## risultato.
static func _check_border(map: MapData) -> Result:
	var shape: MapShape = map.shape
	var limits: MapLimits = map.limits
	var border: MapObstacle = null
	var water: MapObstacle = null
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			border = obstacle
		elif obstacle.kind == MapObstacle.Kind.WATER:
			water = obstacle
	var stop_line: PackedVector2Array = stop_line_of(shape)
	if border == null or stop_line.is_empty() or limits.border_check_step <= 0.0:
		return Result.new("bordo chiuso", false, "manca il bordo, o il passo con cui guardarlo")
	var faces: Array[PackedVector3Array] = _placed_faces(map)
	var length: float = _length(stop_line)
	var walled: int = 0
	var worst: float = 0.0
	var total: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	var mouths: Array[PackedVector2Array] = []  # i punti di ogni bocca del torrente
	var last_mouth: bool = false
	for i: int in ceili(length / limits.border_check_step):
		var stop: Vector2 = _point_at(stop_line, i * limits.border_check_step)
		var on_border: Vector2 = _nearest(stop, border)
		var out: Vector2 = (on_border - stop).normalized()
		var wet: bool = water != null and distance(stop, water) <= water.radius + limits.border_water_margin
		if wet and not last_mouth:
			mouths.append(PackedVector2Array())
		last_mouth = wet
		if wet:
			mouths[-1].append(stop)
			continue
		walled += 1
		var gap: float = _gap_to_rock(map, faces, stop, out)
		worst = maxf(worst, gap)
		total += gap
		if gap > limits.max_border_gap:
			wrong.append("%s %s" % [_place(stop), "%.1f" % gap if gap < LOOK_AHEAD else "niente"])
	# La linea è chiusa: una bocca a cavallo del suo inizio è una sola.
	if mouths.size() > 1 and last_mouth and mouths[0][0].is_equal_approx(stop_line[0]):
		mouths[0].append_array(mouths.pop_back())
	var mouths_ok: bool = mouths.size() == 2
	var excluded := PackedStringArray()
	for mouth: PackedVector2Array in mouths:
		var width: float = mouth.size() * limits.border_check_step
		mouths_ok = mouths_ok and width <= limits.max_mouth_width
		excluded.append("una bocca del torrente, %.1f unità%s" % [width, _ends(mouth)])
	return Result.new("bordo chiuso", walled > 0 and wrong.is_empty() and mouths_ok,
			"%d punti su %.0f unità di bordo, roccia in media a %.2f, al massimo a %.2f (limite %.1f), %d scoperti%s; esclusi %s (bocche: 2, larghe al massimo %.0f)" % [
			walled, length, total / maxi(walled, 1), worst, limits.max_border_gap, wrong.size(),
			_list(wrong), "; ".join(excluded), limits.max_mouth_width])


## Il tetto sta sopra tutto: in ogni vertice di ogni roccia vera non è più basso di lei
## né del terreno; dove rocce non ce n'è è il terreno; e le sonde del forno tornano.
static func _check_roof(map: MapData) -> Result:
	var shape: MapShape = map.shape
	var size: Vector2i = shape.grid_size()
	var roofs: PackedFloat32Array = shape.roofs()
	var heights: PackedFloat32Array = shape.heights()
	var near := PackedByteArray()  # i punti della griglia a meno di una cella da una roccia
	near.resize(roofs.size())
	var vertices: int = 0
	var lowest: float = INF  # di quanto il tetto sta sopra la roccia o il terreno, al minimo
	var highest: float = 0.0
	for faces: PackedVector3Array in _placed_faces(map):
		var box := Rect2(faces[0].x, faces[0].z, 0.0, 0.0)
		for vertex: Vector3 in faces:
			var spot := Vector2(vertex.x, vertex.z)
			var ground: float = shape.height_at(spot)
			var top: float = shape.roof_at(spot)
			lowest = minf(lowest, top - maxf(vertex.y, ground))
			highest = maxf(highest, top - ground)
			box = box.expand(spot)
			vertices += 1
		var from: Vector2i = Vector2i(((box.position - shape.rect.position) / shape.cell).floor()) - Vector2i.ONE
		var to: Vector2i = Vector2i(((box.end - shape.rect.position) / shape.cell).ceil()) + Vector2i.ONE
		for row: int in range(maxi(from.y, 0), mini(to.y, size.y - 1) + 1):
			for column: int in range(maxi(from.x, 0), mini(to.x, size.x - 1) + 1):
				near[row * size.x + column] = 1
	var bare: int = 0
	var bare_error: float = 0.0
	for i: int in roofs.size():
		lowest = minf(lowest, roofs[i] - heights[i])
		if near[i] == 0:
			bare += 1
			bare_error = maxf(bare_error, absf(roofs[i] - heights[i]))
	var probes: int = shape.roof_probe_points.size()
	var on_rock: int = 0
	var probe_error: float = INF
	if probes == shape.roof_probe_heights.size():
		probe_error = 0.0
		for i: int in probes:
			var spot: Vector2 = shape.roof_probe_points[i]
			probe_error = maxf(probe_error, absf(shape.roof_at(spot) - shape.roof_probe_heights[i]))
			on_rock += 1 if shape.roof_probe_heights[i] > shape.height_at(spot) + ROOF_TOLERANCE else 0
	return Result.new("tetto", vertices > 0 and bare > 0 and lowest >= -ROOF_TOLERANCE
			and highest > map.limits.max_decor_height and bare_error <= ROOF_TOLERANCE
			and probes == ROOF_PROBES and on_rock > 0 and probe_error <= ROOF_TOLERANCE,
			"%d vertici di roccia, il tetto sta al minimo %.3f sopra roccia e terreno e al massimo %.2f sopra il terreno; %d punti lontani dalle rocce, lì differisce dal terreno al massimo di %.4f; %d sonde del forno (%d sulle rocce), errore massimo %.4f (limite %.2f)" % [
			vertices, lowest, highest, bare, bare_error, probes, on_rock, probe_error, ROOF_TOLERANCE])


## Le domande che il gioco fa alla mappa su dove si può stare (MapShape): la griglia
## (is_outside, slid) e la linea esatta (nearest_inside, walked, clipped) dicono la stessa
## cosa del bordo, misurato qui da capo: dentro la sua spezzata, a più di un raggio da lei.
## `tour` sono i punti del giro della vetrina.
static func check_walk(map: MapData, tour: Array[Dictionary]) -> Result:
	var shape: MapShape = map.shape
	var line: PackedVector2Array = shape.stop_line()
	var border: MapObstacle = null
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			border = obstacle
	if border == null or line.is_empty() or shape.walk_image == null:
		return Result.new("bordo del gioco", false, "manca il bordo, o la griglia di dove si può stare")
	var wrong := PackedStringArray()
	var spots := PackedVector2Array()
	for point: Dictionary in tour:
		spots.append(point["at"])
	for i: int in LINE_SPOTS:
		var stop: Vector2 = _point_at(line, _length(line) * i / LINE_SPOTS)
		var out: Vector2 = (_nearest(stop, border) - stop).normalized()
		spots.append_array([stop - out * shape.cell, stop + out * shape.cell])
	var inside: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in spots:
		var free: bool = _stands(spot, border)
		if free:
			inside.append(spot)
		if shape.is_outside(spot) == free:
			wrong.append("griglia %s" % _place(spot))
		var near: Vector2 = shape.nearest_inside(spot)
		if near != spot if free else not _is_on(near, line):
			wrong.append("punto più vicino a %s: %s" % [_place(spot), _place(near)])
	var outside: int = spots.size() - inside.size()
	# Nel riquadro sta tutta la linea, e niente di più.
	var box := Rect2(line[0], Vector2.ZERO)
	for point: Vector2 in line:
		box = box.expand(point)
	if not shape.bounds().is_equal_approx(box):
		wrong.append("riquadro %s" % shape.bounds())
	_check_steps(shape, line, border, inside, wrong)
	var walkers: String = _check_from_line(shape, line, wrong)
	_check_far(shape, wrong)
	_check_borderless(shape, border, wrong)
	_check_gridless(shape, line, inside[0], wrong)
	return Result.new("bordo del gioco", inside.size() >= LINE_SPOTS and outside >= LINE_SPOTS
			and wrong.is_empty(),
			"%d punti (%d dentro, %d fuori) fra giro e linea, e da quelli dentro passi e mire negli otto versi; %s: %d risposte sbagliate%s" % [
			spots.size(), inside.size(), outside, walkers, wrong.size(), _list(wrong)])


# I passi (walked, slid) e i tratti tagliati (clipped), negli otto versi.
static func _check_steps(shape: MapShape, line: PackedVector2Array, border: MapObstacle,
		inside: PackedVector2Array, wrong: PackedStringArray) -> void:
	for way: int in 8:
		var toward := Vector2.from_angle(TAU * way / 8.0)
		var goal: Vector2 = shape.start + toward * FAR_WALK
		var end: Vector2 = shape.walked(shape.start, goal)
		if not _is_on(end, line):
			wrong.append("cammino verso %s finito in %s" % [_place(goal), _place(end)])
		# Il taglio: sulla linea, lungo il tratto, e fin lì non si è mai usciti.
		var cut: Vector2 = shape.clipped(shape.start, goal)
		var strays: bool = Geometry2D.get_closest_point_to_segment(cut, shape.start, goal).distance_to(cut) > LINE_TOLERANCE
		for step: int in 100:
			strays = strays or not _stands(shape.start.lerp(cut, step / 100.0), border)
		if strays or not _is_on(cut, line):
			wrong.append("mira verso %s tagliata in %s" % [_place(goal), _place(cut)])
		# Contro la linea la mira verso dentro resta intera, quella verso fuori non parte.
		if shape.clipped(cut, shape.start) != shape.start:
			wrong.append("mira dalla linea %s verso dentro tagliata" % _place(cut))
		if shape.clipped(cut, goal).distance_to(cut) > LINE_TOLERANCE:
			wrong.append("mira dalla linea %s verso fuori non fermata" % _place(cut))
		for spot: Vector2 in inside:
			var to: Vector2 = spot + toward * LONG_STEP
			# Dritto, se no solo lungo x, se no solo lungo z, se no fermo.
			var wanted: Vector2 = spot
			for side: Vector2 in [Vector2(spot.x, to.y), Vector2(to.x, spot.y), to]:
				wanted = wanted if shape.is_outside(side) else side
			var stepped: Vector2 = shape.slid(spot, to)
			if shape.is_outside(stepped) or stepped != wanted:
				wrong.append("scivolata da %s a %s" % [_place(spot), _place(stepped)])
			var walked: Vector2 = shape.walked(spot, to)
			if not _stands(walked, border) and not _is_on(walked, line):
				wrong.append("passo da %s a %s" % [_place(spot), _place(walked)])
	var near: Vector2 = shape.start + Vector2(LONG_STEP, -LONG_STEP)
	if (shape.walked(shape.start, near).distance_to(near) > LINE_TOLERANCE
			or shape.clipped(shape.start, near) != near or shape.slid(shape.start, near) != near):
		wrong.append("in mezzo al campo un passo non arriva dove deve")


# Chi sta proprio sulla linea (lì nearest_inside mette chi nasce o è spinto oltre il bordo)
# e va verso la partenza a passi piccoli con slid non resta piantato, e non è mai oltre la
# linea di più di mezza diagonale di una cella. Restituisce cosa si è misurato.
static func _check_from_line(shape: MapShape, line: PackedVector2Array, wrong: PackedStringArray) -> String:
	var length: float = _length(line)
	var most_beyond: float = shape.cell * sqrt(2.0) * 0.5
	var beyond: float = 0.0
	var least: float = INF
	var stuck: int = 0
	for step: float in SMALL_STEPS:
		for i: int in LINE_WALKERS:
			var stop: Vector2 = _point_at(line, length * i / LINE_WALKERS)
			var at: Vector2 = stop
			var out: float = 0.0
			for count: int in roundi(LINE_WALK / step):
				at = shape.slid(at, at.move_toward(shape.start, step))
				out = maxf(out, at.distance_to(shape.nearest_inside(at)))
			beyond = maxf(beyond, out)
			least = minf(least, at.distance_to(stop))
			if at.distance_to(stop) < LINE_WALK_LEAST:
				stuck += 1
				wrong.append("dalla linea %s a passi di %.2f solo %.2f di strada" % [_place(stop), step, at.distance_to(stop)])
			if out > most_beyond:
				wrong.append("dalla linea %s a passi di %.2f oltre di %.2f" % [_place(stop), step, out])
	# Un passo lungo zero riporta dentro chi è oltre la linea, come ogni altro passo.
	var away: Vector2 = shape.rect.position
	if shape.walked(away, away) != shape.nearest_inside(away) or shape.walked(shape.start, shape.start) != shape.start:
		wrong.append("un passo lungo zero non riporta sulla linea")
	return "%d camminate di %.0f unità dalla linea verso la partenza, %d piantate, la più corta fa %.2f (almeno %.1f), oltre la linea al più di %.3f (al massimo %.3f)" % [
			LINE_WALKERS * SMALL_STEPS.size(), LINE_WALK, stuck, least, LINE_WALK_LEAST, beyond, most_beyond]


# Oltre il rettangolo della mappa, o con un numero che non è un numero, si è fuori.
static func _check_far(shape: MapShape, wrong: PackedStringArray) -> void:
	var middle: Vector2 = shape.rect.get_center()
	for spot: Vector2 in [shape.rect.position - Vector2.ONE, shape.rect.end + Vector2.ONE,
			Vector2(shape.rect.end.x + 1.0, middle.y), Vector2(middle.x, shape.rect.position.y - 1.0),
			Vector2(INF, 0.0), Vector2(0.0, -INF), Vector2(NAN, 0.0), Vector2(0.0, NAN)]:
		if not shape.is_outside(spot):
			wrong.append("oltre la mappa %s" % _place(spot))


# Una mappa senza bordo, o col bordo che si strozza e lascia due campi staccati, non ha
# linea: ogni domanda restituisce quello che le si dà.
static func _check_borderless(shape: MapShape, border: MapObstacle, wrong: PackedStringArray) -> void:
	var pinched := MapObstacle.new()
	pinched.kind = MapObstacle.Kind.BORDER
	pinched.closed = true
	pinched.radius = border.radius
	var wide: float = border.radius * 10.0
	var thin: float = border.radius * 0.5
	pinched.points = PackedVector2Array([Vector2(-wide, -wide), Vector2(0.0, -thin), Vector2(wide, -wide),
			Vector2(wide, wide), Vector2(0.0, thin), Vector2(-wide, wide)])
	var none: Array[MapObstacle] = []
	var split: Array[MapObstacle] = [pinched]
	for obstacles: Array[MapObstacle] in [none, split]:
		var open := MapShape.new()
		open.rect = shape.rect
		open.cell = shape.cell
		open.field = shape.field
		open.walk_image = shape.walk_image
		open.obstacles = obstacles
		var away: Vector2 = shape.rect.position
		if (not open.stop_line().is_empty() or open.bounds() != shape.field or open.is_outside(away)
				or open.nearest_inside(away) != away or open.walked(shape.start, away) != away
				or open.slid(shape.start, away) != away or open.clipped(shape.start, away) != away):
			wrong.append("con %d bordi, e nessuna linea, la mappa non lascia passare tutto" % obstacles.size())


# Una mappa col bordo ma senza la griglia: nessuno è "fuori" e slid lascia passare, ma le
# domande sulla linea esatta rispondono come sempre.
static func _check_gridless(shape: MapShape, line: PackedVector2Array, inside: Vector2,
		wrong: PackedStringArray) -> void:
	var bare := MapShape.new()
	bare.rect = shape.rect
	bare.cell = shape.cell
	bare.field = shape.field
	bare.obstacles = shape.obstacles
	var away: Vector2 = shape.rect.position
	if bare.is_outside(away) or bare.is_outside(away - Vector2.ONE) or bare.slid(inside, away) != away:
		wrong.append("senza griglia qualcuno risulta fuori")
	if (bare.stop_line() != line or bare.bounds() != shape.bounds()
			or bare.nearest_inside(away) != shape.nearest_inside(away)
			or bare.walked(inside, away) != shape.walked(inside, away)
			or bare.clipped(inside, away) != shape.clipped(inside, away)):
		wrong.append("senza griglia la linea esatta risponde in un altro modo")


# ---------------------------------------------------------------------------


# Vero se un punto sta dentro il bordo, a più di un raggio da lui.
static func _stands(spot: Vector2, border: MapObstacle) -> bool:
	return Geometry2D.is_point_in_polygon(spot, border.points) and distance(spot, border) > border.radius


static func _is_on(spot: Vector2, line: PackedVector2Array) -> bool:
	return spot.distance_to(nearest_on(spot, line)) <= LINE_TOLERANCE


## La linea dove si ferma chi cammina: la stessa del gioco.
static func stop_line_of(shape: MapShape) -> PackedVector2Array:
	return shape.stop_line()


## Le facce di ogni roccia, nel mondo.
static func _placed_faces(map: MapData) -> Array[PackedVector3Array]:
	var placed: Array[PackedVector3Array] = []
	for i: int in map.look.rock_count():
		placed.append(map.look.rock_transform(i, map.shape)
				* map.look.rock_meshes[map.look.rock_shape(i)].get_faces())
	return placed


## Quanto terreno vuoto c'è da `stop`, andando verso `out`, prima di una roccia alta
## più di una decorazione. Se una roccia sporge oltre la linea, zero.
static func _gap_to_rock(map: MapData, faces: Array[PackedVector3Array], stop: Vector2,
		out: Vector2) -> float:
	var height: float = map.shape.height_at(stop) + map.limits.max_decor_height
	var from := Vector3(stop.x - out.x * LOOK_BACK, height, stop.y - out.y * LOOK_BACK)
	var to := Vector3(stop.x + out.x * LOOK_AHEAD, height, stop.y + out.y * LOOK_AHEAD)
	var gap: float = LOOK_AHEAD
	for i: int in faces.size():
		if _spot(map, i).distance_to(stop) > LOOK_AHEAD:
			continue
		var rock: PackedVector3Array = faces[i]
		for at: int in range(0, rock.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, rock[at], rock[at + 1],
					rock[at + 2])
			if hit != null:
				gap = minf(gap, maxf(from.distance_to(hit) - LOOK_BACK, 0.0))
	return gap


## Il punto di una spezzata più vicino a `spot` (serve anche a MapChecksView).
static func nearest_on(spot: Vector2, line: PackedVector2Array) -> Vector2:
	return MapShape.nearest_on(spot, line)


static func _length(line: PackedVector2Array) -> float:
	var length: float = 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	return length


## Il punto a `far` unità dall'inizio della linea.
static func _point_at(line: PackedVector2Array, far: float) -> Vector2:
	for i: int in line.size() - 1:
		var length: float = line[i].distance_to(line[i + 1])
		if far <= length and length > 0.0:
			return line[i].lerp(line[i + 1], far / length)
		far -= length
	return line[line.size() - 1]


static func _nearest(spot: Vector2, obstacle: MapObstacle) -> Vector2:
	var nearest := Vector2.INF
	var count: int = obstacle.points.size()
	for i: int in count if obstacle.closed else count - 1:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(spot, obstacle.points[i],
				obstacle.points[(i + 1) % count])
		if spot.distance_to(near) < spot.distance_to(nearest):
			nearest = near
	return nearest


## Da dove a dove va un tratto: i suoi due punti più a ovest e più a est.
static func _ends(points: PackedVector2Array) -> String:
	if points.is_empty():
		return ""
	var west: Vector2 = points[0]
	var east: Vector2 = points[0]
	for point: Vector2 in points:
		west = point if point.x < west.x else west
		east = point if point.x > east.x else east
	return " da %s a %s" % [_place(west), _place(east)]


static func _spot(map: MapData, index: int) -> Vector2:
	var origin: Vector3 = map.look.rock_transform(index, map.shape).origin
	return Vector2(origin.x, origin.z)


## Di quanto la cima di ogni roccia sta sopra il terreno che ha sotto.
static func _tops(map: MapData) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	for i: int in map.look.rock_count():
		var place: Transform3D = map.look.rock_transform(i, map.shape)
		var top: float = -INF
		for vertex: Vector3 in map.look.rock_meshes[map.look.rock_shape(i)].get_faces():
			var point: Vector3 = place * vertex
			top = maxf(top, point.y - map.shape.height_at(Vector2(point.x, point.z)))
		tops.append(top)
	return tops


## Il giro più largo della base di una forma: l'inviluppo convesso dei suoi vertici
## più bassi.
static func _base_outline(mesh: Mesh) -> PackedVector3Array:
	var base: float = mesh.get_aabb().position.y
	var low := PackedVector2Array()
	for vertex: Vector3 in mesh.get_faces():
		if vertex.y <= base + BASE_TOLERANCE:
			low.append(Vector2(vertex.x, vertex.z))
	var outline := PackedVector3Array()
	for point: Vector2 in Geometry2D.convex_hull(low):
		outline.append(Vector3(point.x, base, point.y))
	return outline


## Un punto ogni `step` lungo la spezzata, estremi compresi (serve anche a MapChecksView).
static func along(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var found := PackedVector2Array([points[0]])
	var left: float = step
	for i: int in points.size() - 1:
		var length: float = points[i].distance_to(points[i + 1])
		while left <= length:
			found.append(points[i].lerp(points[i + 1], left / length))
			left += step
		left -= length
	found.append(points[points.size() - 1])
	return found


## Quanto dista un punto dalla linea di un ostacolo (serve anche a MapChecksWater).
static func distance(spot: Vector2, obstacle: MapObstacle) -> float:
	return spot.distance_to(_nearest(spot, obstacle))


static func _place(spot: Vector2) -> String:
	return "(%.1f, %.1f)" % [spot.x, spot.y]


static func _list(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return ": " + ", ".join(wrong.slice(0, MAX_LISTED)) + (", ..." if wrong.size() > MAX_LISTED else "")

class_name CanyonChecksAim
## Controlli del passo K2 di docs/PIANO_CANYON.md, compito 5: nel Focus la mira si ferma
## alla linea su cui ci si ferma, e il radar disegna quella linea al posto del quadrato.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## "Dentro" si giudica sulla linea esatta, mai sulla griglia (MapShape.is_outside).

## Quanti sono: li somma EXPECTED_CHECKS di canyon_game_test.gd.
const CHECKS: int = 11
## Quanto un punto può scostarsi dalla linea ed esserci ancora sopra.
const ON_LINE: float = 0.001
## Quanto sta dentro la linea il domatore, contro il bordo.
const TAMER_INSET: float = 3.0
## Quanto sta un mostro dall'altro, mentre si mira.
const MONSTER_GAP: float = 1.0
## Di quanto il cursore va oltre il bordo; se lì la camera non arriva, meno.
const BEYOND: Array[float] = [30.0, 20.0, 12.0, 8.0, 5.0, 3.0]
const LEANS: Array[float] = [0.0, 40.0, -40.0]
## Il cursore dentro il campo: a tanto dalla linea.
const WITHIN: float = 5.0
const VIEWS: int = 8
## La parte delle mire che deve arrivare davvero oltre il bordo.
const MOST: float = 0.75
## Quanto si aspetta al massimo la fine di una raffica (secondi).
const BURST_LIMIT: float = 20.0
const SHAPES: Array[TechniqueData.Shape] = [TechniqueData.Shape.CIRCLE, TechniqueData.Shape.LINE, TechniqueData.Shape.CONE]
## Ogni quanto si guarda se una linea mirata esce dal campo.
const SAMPLE: float = 0.1
## I nemici in più quando si mira da un mostro proprio sul bordo.
const CROWD: int = 40
## Mezzo lato della mappa finta con cui si cambia bordo al radar.
const OTHER_HALF: float = 20.0


## Quello che si è visto mirando, da tutti i posti e in tutti i versi.
class Seen:
	var shots: int = 0
	var beyond: int = 0  # cursori davvero oltre la linea
	var places: Dictionary[int, bool] = {}  # da quali posti
	var views: Dictionary[int, bool] = {}  # e in quali versi
	var stopped: int = 0  # mire che oggi uscirebbero
	var lines: int = 0  # di quelle, linee e coni
	var worst_out: float = 0.0
	var worst_gap: float = 0.0
	var worst_end: float = 0.0
	var worst_path: float = 0.0
	var worst_bend: float = 0.0  # quanto la fine si scosta dal tiro dritto
	var worst_free: float = 0.0  # scarto dove il bordo non c'entra
	var inner: int = 0
	var worst_inner: float = 0.0
	var worst_bare: float = 0.0
	var borderless: int = 0


static func run(test: CanyonGameTest) -> void:
	var aim: AimPreview = test.get_node(^"Main/AimPreview")
	var radar: Minimap = test.get_node(^"Main/Minimap")
	var shape: MapShape = test._terrain.shape
	test._put_tamer(shape.start)
	await test._frames(2)
	var far: float = _off(shape.start, shape)
	test._check("radar: alla partenza il bordo è lontano e non si disegna", radar.map_shape == shape
			and far > radar.config.radius and radar.shown_border().is_empty(), "%.1f unità" % far)
	# Da qui si guardano solo i numeri: senza disegnare la prova dura molto meno.
	RenderingServer.render_loop_enabled = false
	var seen: Seen = Seen.new()
	var near: PackedStringArray = PackedStringArray()
	var steady: bool = true
	var spots: PackedVector2Array = places(shape)
	for k: int in spots.size():
		test._put_tamer(spots[k])
		await test._frames(2)
		var wrong: String = _border_wrong(radar, shape)
		if not wrong.is_empty():
			near.append("%s: %s" % [spots[k], wrong])
		var before: PackedVector2Array = radar.shown_border()
		test._look_turned(CanyonGameTest.QUARTER)
		await test._frames(2)
		steady = steady and before.size() > 2 and before == radar.shown_border()
		test._look_turned(-CanyonGameTest.QUARTER)
		await _aim_from(test, aim, shape, k, seen)
	test._check("radar: contro il bordo disegna la linea su cui ci si ferma", near.is_empty(), "; ".join(near))
	test._check("radar: girando la telecamera il bordo resta quello", steady)
	var wanted: int = 0
	for form: TechniqueData.Shape in SHAPES:
		wanted += spots.size() * VIEWS * int(_longest(aim, form) != -1)
	# Se la telecamera è a ridosso del bordo e guarda dentro, oltre non si può puntare:
	# può mancare qualche mira, mai un posto o un verso intero.
	test._check("mira oltre il bordo: il punto confermato resta dentro", seen.shots == wanted and seen.places.size() == spots.size() and seen.views.size() == VIEWS
			and seen.beyond > wanted * MOST and seen.stopped > wanted * MOST and seen.worst_out <= ON_LINE and seen.worst_gap < shape.cell,
			"%d mire su %d, %d col cursore fuori, %d fermate; fuori %.4f, dalla linea %.4f" % [seen.shots, wanted, seen.beyond, seen.stopped, seen.worst_out, seen.worst_gap])
	test._check("linee e coni finiscono sul bordo, dritti e senza uscirne prima", seen.lines > 0
			and seen.worst_end <= ON_LINE and seen.worst_path <= ON_LINE and seen.worst_bend <= ON_LINE,
			"%d; fine %.4f, tratto %.4f, piega %.4f" % [seen.lines, seen.worst_end, seen.worst_path, seen.worst_bend])
	test._check("mira dentro il campo: il punto di sempre", seen.inner > 0
			and seen.worst_inner == 0.0 and seen.worst_free == 0.0, "%d mire" % seen.inner)
	test._check("con una mappa senza bordo la mira è quella di sempre", seen.borderless > 0 and seen.worst_bare == 0.0,
			"%d mire" % seen.borderless)
	_reach_check(test, aim, shape)
	await _empty_check(test, aim, shape)
	_square_check(test, radar, shape)
	_change_check(test, radar, shape)
	RenderingServer.render_loop_enabled = true


## Quattro posti contro il bordo: a metà di ogni lato del riquadro, tirati dentro.
static func places(shape: MapShape) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var middle: Vector2 = shape.bounds().get_center()
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var at: Vector2 = shape.nearest_inside(middle + way * shape.bounds().size)
		while _off(at, shape) < TAMER_INSET:
			at = at.move_toward(shape.start, 0.1)
		out.append(at)
	return out


# Apre il Focus e, girando la telecamera in otto versi, mira oltre il bordo e poi dentro
# con la mossa più lunga di ogni forma; ogni mira si conferma e si guarda cosa parte.
static func _aim_from(test: CanyonGameTest, aim: AimPreview, shape: MapShape, place: int, seen: Seen) -> void:
	_gather(test, shape)
	# Il Focus pieno: le mosse confermate prima l'hanno consumato.
	test._time.on_focus_granted(test._time.config.focus_max)
	await test._key(KEY_SPACE)
	await test._seconds(0.5)
	var sent: Array[Vector2] = []
	var keep: Callable = func(_slot: int, a: Vector2, b: Vector2) -> void:
		sent.assign([a, b])
	aim.technique_confirmed.connect(keep)
	for view: int in VIEWS:
		test._rig._look_turn += 360.0 / VIEWS
		for form: TechniqueData.Shape in SHAPES:
			var slot: int = _longest(aim, form)
			if slot == -1 or not test._time.focus_active:
				continue
			# L'inquadratura di chi mira quella mossa, di colpo.
			test._rig.on_spotlight_changed(aim._owner_slots[slot], aim._techniques[slot].attack_range)
			test._rig._snap = true
			await test._frames(3)
			var monster: Vector2 = aim._monster_positions[aim._owner_slots[slot]]
			var edge: Vector2 = MapShape.nearest_on(monster, shape.stop_line())
			var inward: Vector2 = _inward(edge, monster, shape)
			aim.on_technique_chosen(slot)
			var beyond: bool = _point_beyond(test, aim, shape, edge, inward)
			var today: Array = _target_with(aim, null, slot)
			_note_bare(aim, slot, today, seen)
			sent.clear()
			_confirm(aim)
			if not sent.is_empty():
				seen.shots += 1
				if beyond:
					seen.beyond += 1
					seen.places[place] = true
					seen.views[view] = true
				_note_beyond(shape, monster, today, sent, seen)
			# Dentro il campo, dalla parte del mostro.
			aim.on_technique_chosen(slot)
			var inside: Vector2 = edge + inward * (WITHIN + _off(monster, shape))
			if _point_at(test, aim, inside):
				today = _target_with(aim, null, slot)
				sent.clear()
				_confirm(aim)
				if not sent.is_empty() and _path_out(monster, today[1], shape) <= ON_LINE:
					seen.inner += 1
					seen.worst_inner = maxf(seen.worst_inner, sent[0].distance_to(today[0]) + sent[1].distance_to(today[1]))
			aim.on_choice_cancelled()
	aim.technique_confirmed.disconnect(keep)
	await _close_focus(test)


# Chiudere il Focus fa partire la raffica: finché dura non si riapre. Le mosse confermate a
# mano mentre si ricaricano la squadra le rifiuta, ma la telecamera le aspetta lo stesso e
# resta nella raffica, a guardare chi le ha lanciate e non chi mira: la si riporta indietro.
static func _close_focus(test: CanyonGameTest) -> void:
	await test._key(KEY_SPACE)
	var limit: float = test._clock + BURST_LIMIT
	while test._time._burst_lock and test._clock < limit:
		await test._frames(1)
	test._rig._queued.clear()
	test._rig._set_mode(CameraRig.Mode.CLASSIC)


# I mostri accanto al domatore, in fila verso il centro del campo: tutti dentro la linea e
# abbastanza vicini perché ogni mossa la passerebbe. Chi sta ancora saltando verso il campo
# (i controlli del bordo portano il domatore lontano, fuori) smette, se no non si sposta.
static func _gather(test: CanyonGameTest, shape: MapShape) -> void:
	var tamer: Vector2 = test._flat(test._tamer.global_position)
	for i: int in test._squad._offsets.size():
		test._squad._cancel_obstacle_leap(i)
		test._squad._offsets[i] = tamer.direction_to(shape.start) * MONSTER_GAP * i
		test._squad._world_positions[i] = tamer + test._squad._offsets[i]


static func _note_beyond(shape: MapShape, monster: Vector2, today: Array, sent: Array[Vector2], seen: Seen) -> void:
	var goal: Vector2 = today[1]
	var end: Vector2 = sent[1]
	seen.worst_out = maxf(seen.worst_out, shape.nearest_inside(end).distance_to(end))
	var is_line: bool = sent[0] == monster
	var out: float = _path_out(monster, goal, shape) if is_line else shape.nearest_inside(goal).distance_to(goal)
	if out <= ON_LINE:
		# Il punto di sempre, se il bordo non c'entra per niente. Una mira che lo sfiora
		# (fuori di un niente) viene riportata sulla linea: giusto, e non è né "di sempre"
		# né "fermata".
		if out == 0.0:
			seen.worst_free = maxf(seen.worst_free, end.distance_to(goal))
		return
	seen.stopped += 1
	seen.worst_gap = maxf(seen.worst_gap, _off(end, shape))
	if is_line:
		seen.lines += 1
		seen.worst_end = maxf(seen.worst_end, _off(end, shape))
		# Verso il cursore: la fine sta sul tiro che oggi non si fermerebbe.
		var straight: Vector2 = Geometry2D.get_closest_point_to_segment(end, shape.nearest_inside(monster), goal)
		seen.worst_bend = maxf(seen.worst_bend, straight.distance_to(end))
		# Un mostro oltre la linea (i mostri non sono ancora tenuti dentro) parte da fuori.
		if shape.nearest_inside(monster).distance_to(monster) <= ON_LINE:
			seen.worst_path = maxf(seen.worst_path, _path_out(monster, end, shape))


# La stessa mira con una mappa che non ha un bordo.
static func _note_bare(aim: AimPreview, slot: int, today: Array, seen: Seen) -> void:
	var bare: Array = _target_with(aim, MapShape.new(), slot)
	seen.borderless += 1
	seen.worst_bare = maxf(seen.worst_bare, (bare[0] as Vector2).distance_to(today[0]) + (bare[1] as Vector2).distance_to(today[1]))


# Da tutto il giro del bordo, un cerchio mirato fuori: resta dentro e nella gittata, anche
# dove il bordo rientra.
static func _reach_check(test: CanyonGameTest, aim: AimPreview, shape: MapShape) -> void:
	var reach: float = aim._techniques[_longest(aim, TechniqueData.Shape.CIRCLE)].attack_range
	var line: PackedVector2Array = shape.stop_line()
	var stopped: int = 0
	var bent: int = 0  # dove il punto più vicino della linea sarebbe troppo lontano
	var worst: float = 0.0
	for k: int in line.size() - 1:
		var monster: Vector2 = shape.nearest_inside(line[k].move_toward(shape.start, MONSTER_GAP))
		for way: int in VIEWS * 2:
			var goal: Vector2 = monster + Vector2.from_angle(TAU * way / (VIEWS * 2)) * reach
			var near: Vector2 = shape.nearest_inside(goal)
			if near == goal:
				continue
			stopped += 1
			bent += int(near.distance_to(monster) > reach)
			var center: Vector2 = aim._within_map(monster, goal, reach)
			worst = maxf(worst, maxf(center.distance_to(monster) - reach, shape.nearest_inside(center).distance_to(center)))
	test._check("un cerchio fermato dal bordo resta nella gittata", stopped > 0 and bent > 0 and worst <= ON_LINE,
			"%d mire, %d nelle rientranze, scarto %.4f" % [stopped, bent, worst])


# Un mostro proprio sulla linea che mira dritto in fuori: linea e cono sono lunghi zero e
# non prendono nessuno. Lo devono dire il riquadro, i segni e il conteggio mandato.
static func _empty_check(test: CanyonGameTest, aim: AimPreview, shape: MapShape) -> void:
	var told: Array[Vector2i] = []
	var keep: Callable = func(_slot: int, count: int, weak_count: int) -> void:
		told.append(Vector2i(count, weak_count))
	aim.aim_counted.connect(keep)
	# Mirando la lista del Focus non si vede; qui, saltandola, resterebbe disegnata.
	var list: TechniqueWheel = test.get_node(^"Main/TechniqueWheel")
	list.hide()
	var tried: Dictionary[TechniqueData.Shape, int] = {}
	var most: int = 0
	var marked: int = 0
	var unready: int = 0
	var alive: int = 0
	var spots: PackedVector2Array = places(shape)
	# Da ogni posto si devono poter mirare tutte e due: quelle che mancano, e perché.
	var missed: PackedStringArray = PackedStringArray()
	for place: Vector2 in spots:
		test._put_tamer(place)
		test._time.on_focus_granted(test._time.config.focus_max)
		await test._key(KEY_SPACE)
		test._horde.spawn(CROWD)
		# La squadra ferma: un passo basterebbe a togliere il mostro dalla linea.
		test._squad.set_process(false)
		var side: PackedVector2Array = _nearest_side(place, shape.stop_line())
		var monster: Vector2 = shape.nearest_inside((side[0] + side[1]) * 0.5)
		var out: Vector2 = side[0].direction_to(side[1]).orthogonal()
		if shape.nearest_inside(monster + out) == monster + out:
			out = -out
		for form: TechniqueData.Shape in [TechniqueData.Shape.LINE, TechniqueData.Shape.CONE] as Array[TechniqueData.Shape]:
			var slot: int = _longest(aim, form)
			var owner: int = aim._owner_slots[slot]
			var positions: PackedVector2Array = test._squad._world_positions.duplicate()
			positions[owner] = monster
			test._squad.monster_positions_changed.emit(positions)
			test._rig.on_spotlight_changed(owner, aim._techniques[slot].attack_range)
			test._rig._snap = true
			await test._frames(3)
			aim.on_technique_chosen(slot)
			var what: String = "%s da %s" % [aim._techniques[slot].display_name, monster]
			if test._rig.mode() != CameraRig.Mode.FOCUS or not _point_beyond(test, aim, shape, monster, -out):
				missed.append("%s: il cursore non va oltre il bordo (inquadratura %d)" % [what, test._rig.mode()])
				aim.on_choice_cancelled()
				continue
			# La mira parla all'orda, l'orda risponde il fotogramma dopo.
			await test._frames(3)
			if aim._aim_a.distance_to(aim._aim_b) > AimPreview.NO_LENGTH:
				missed.append("%s: lunga %.3f" % [what, aim._aim_a.distance_to(aim._aim_b)])
				aim.on_choice_cancelled()
				continue
			tried[form] = tried.get(form, 0) + 1
			alive = test._horde._count
			unready += int(not aim._area_active)  # il riquadro deve dire "0 colpiti"
			most = maxi(most, aim._enemy_count + aim._weak_count + aim._resist_count + aim._reaction_count)
			marked = maxi(marked, test._horde._aim_count + aim._weak_marks.size() + aim._resist_marks.size() + aim._elite_positions.size())
			_confirm(aim)
		test._squad.set_process(true)
		await _close_focus(test)
	aim.aim_counted.disconnect(keep)
	list.show()
	var lines: int = tried.get(TechniqueData.Shape.LINE, 0)
	var cones: int = tried.get(TechniqueData.Shape.CONE, 0)
	test._check("dal bordo dritto in fuori: linea e cono non prendono nessuno, e la mira lo dice", lines == spots.size() and cones == spots.size()
			and alive > 0 and unready == 0 and most == 0 and marked == 0 and told.size() == lines + cones
			and told.all(func(counts: Vector2i) -> bool: return counts == Vector2i.ZERO),
			"%s mire, %d nemici vivi; mostrati %d, segnati %d, mandati %s; mancate: %d %s" % [[lines, cones], alive, most, marked, told, missed.size(), "; ".join(missed)])


# Il lato di una linea più vicino a un punto.
static func _nearest_side(p: Vector2, line: PackedVector2Array) -> PackedVector2Array:
	var side: PackedVector2Array = PackedVector2Array()
	var nearest: float = INF
	for k: int in line.size() - 1:
		var far: float = Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p)
		if far < nearest:
			nearest = far
			side = PackedVector2Array([line[k], line[k + 1]])
	return side


# Dando al radar un'altra mappa a partita cominciata, il bordo tagliato prima si butta.
static func _change_check(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var border: MapObstacle = MapObstacle.new()
	border.kind = MapObstacle.Kind.BORDER
	border.points = PackedVector2Array([Vector2(-OTHER_HALF, -OTHER_HALF), Vector2(OTHER_HALF, -OTHER_HALF),
			Vector2(OTHER_HALF, OTHER_HALF), Vector2(-OTHER_HALF, OTHER_HALF)])
	var other: MapShape = MapShape.new()
	other.cell = shape.cell
	other.obstacles = [border]
	test._put_tamer(places(shape)[0])
	var before: int = radar.shown_border().size()
	radar.map_shape = other
	test._put_tamer(Vector2.ZERO)
	var wrong: String = _border_wrong(radar, other)
	radar.map_shape = shape
	test._put_tamer(shape.start)
	test._check("radar: cambiando mappa cambia il bordo", before > 0 and wrong.is_empty(), wrong)


# Con una mappa senza bordo il radar torna al quadrato dell'arena.
static func _square_check(test: CanyonGameTest, radar: Minimap, shape: MapShape) -> void:
	var same: bool = true
	var close: int = 0
	var half: float = radar.arena.size * 0.5
	for at: Vector2 in [Vector2.ZERO, Vector2(half - 1.0, 0.0), Vector2(0.0, 1.0 - half)]:
		test._put_tamer(at)
		radar.map_shape = null
		var today: bool = radar._arena_near()
		radar.map_shape = MapShape.new()
		same = same and radar._arena_near() == today and radar.shown_border().is_empty()
		close += int(today)
	radar.map_shape = shape
	test._put_tamer(shape.start)
	test._check("radar: con una mappa senza bordo resta il quadrato", same and close == 2)


# Cosa non va nel bordo disegnato adesso; vuoto se va tutto bene.
static func _border_wrong(radar: Minimap, shape: MapShape) -> String:
	var shown: PackedVector2Array = radar.shown_border()
	if shown.size() <= 2:
		return "%d punti" % shown.size()
	for p: Vector2 in shown:
		if radar.is_outside(p):
			return "%s è oltre il raggio" % p
		if _off(p, shape) > ON_LINE:
			return "%s non sta sulla linea" % p
	# Nessun pezzo dimenticato: ogni tratto di linea nel cerchio ha un trattino vicino.
	var gap: float = Minimap.BORDER_DASH / radar._scale()
	var line: PackedVector2Array = shape.stop_line()
	for k: int in line.size() - 1:
		var along: float = 0.0
		while along < line[k].distance_to(line[k + 1]):
			var p: Vector2 = line[k].move_toward(line[k + 1], along)
			along += gap * 0.5
			if p.distance_to(radar._tamer) > radar.config.radius - gap * 2.0:
				continue
			var nearest: float = INF
			for n: int in range(0, shown.size(), 2):
				nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, shown[n], shown[n + 1]).distance_to(p))
			if nearest > gap:
				return "manca il bordo in %s" % p
	return ""


# La tecnica della squadra con quella forma che arriva più lontano (-1 = nessuna).
static func _longest(aim: AimPreview, form: TechniqueData.Shape) -> int:
	var best: int = -1
	for slot: int in aim._techniques.size():
		if aim._techniques[slot].shape == form and (best == -1 or aim._techniques[slot].attack_range > aim._techniques[best].attack_range):
			best = slot
	return best


# Dove colpirebbe la mira adesso, con un'altra forma della mappa (null = com'era prima).
static func _target_with(aim: AimPreview, other: MapShape, slot: int) -> Array:
	var own: MapShape = aim.map_shape
	aim.map_shape = other
	var target: Array = aim._target_for(slot)
	aim.map_shape = own
	return target


# Il mouse sopra un punto del terreno. Falso se la camera non può puntarlo.
static func _point_at(test: CanyonGameTest, aim: AimPreview, at: Vector2) -> bool:
	var camera: Camera3D = test.get_viewport().get_camera_3d()
	var spot: Vector3 = TerrainData.ground(test._terrain, at)
	if camera.is_position_behind(spot):
		return false
	var pixel: Vector2 = camera.unproject_position(spot)
	if camera.project_ray_normal(pixel).y > -0.05:
		return false
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = pixel
	aim._input(motion)
	return true


# Il mouse oltre il bordo, il più lontano che la camera lascia puntare: dritto in fuori, o
# di sbieco se da quella parte il bordo è alle sue spalle.
static func _point_beyond(test: CanyonGameTest, aim: AimPreview, shape: MapShape, edge: Vector2, inward: Vector2) -> bool:
	for reach: float in BEYOND:
		for lean: float in LEANS:
			if _point_at(test, aim, edge - inward.rotated(deg_to_rad(lean)) * reach):
				var cursor: Vector2 = aim._cursor_on_ground()
				if shape.nearest_inside(cursor).distance_to(cursor) > 1.0:
					return true
	return false


# Un fotogramma della mira, poi il clic. Diretto alla mira: passando dalla lista del Focus
# ogni mossa si potrebbe confermare una volta sola.
static func _confirm(aim: AimPreview) -> void:
	aim._process(0.0)
	var click: InputEventAction = InputEventAction.new()
	click.action = &"focus_confirm"
	click.pressed = true
	aim._unhandled_input(click)


# Verso l'interno del campo, dal punto della linea più vicino al mostro. Un mostro che la
# squadra tiene sulla linea sta proprio in quel punto, e da lì a lui non c'è una direzione:
# vale la perpendicolare al lato.
static func _inward(edge: Vector2, monster: Vector2, shape: MapShape) -> Vector2:
	if edge.distance_to(monster) <= ON_LINE:
		var side: PackedVector2Array = _nearest_side(edge, shape.stop_line())
		var across: Vector2 = side[0].direction_to(side[1]).orthogonal()
		return across if shape.nearest_inside(edge + across) == edge + across else -across
	var way: Vector2 = edge.direction_to(monster)
	return way if shape.nearest_inside(monster) == monster else -way


static func _off(p: Vector2, shape: MapShape) -> float:
	return MapShape.nearest_on(p, shape.stop_line()).distance_to(p)


# Quanto esce dal campo, al massimo, chi va dritto da from a to.
static func _path_out(from: Vector2, to: Vector2, shape: MapShape) -> float:
	var worst: float = 0.0
	for k: int in ceili(from.distance_to(to) / SAMPLE) + 1:
		var p: Vector2 = from.move_toward(to, k * SAMPLE)
		worst = maxf(worst, shape.nearest_inside(p).distance_to(p))
	return worst

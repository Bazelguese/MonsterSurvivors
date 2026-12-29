class_name CanyonChecksBirths
extends RefCounted
## Controlli del passo K4a di docs/PIANO_CANYON.md: dove nascono i nemici. Appena fuori dallo
## schermo, dove possono stare, e da dove si arriva dal domatore senza un giro troppo lungo.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Tutto il resto è fermo: ogni
## volta il domatore sta in un posto diverso, con la telecamera girata e inclinata in un altro
## modo, e i nemici nascono e basta.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 12
## I posti del domatore, e quanti nemici di ogni genere nascono in ognuno.
const PLACES: int = 20
const BORN: int = 100
## Dei posti: quanti contro il torrente e quanti dietro una roccia; gli altri contro il bordo,
## a parte la partenza.
const BANKS: int = 8
const BEHIND_ROCKS: int = 5
## La telecamera: di quanto è girata da un posto all'altro.
const TURN: float = 67.0
## Quanti, su cento, possono avere un giro più lungo del voluto.
const MOST_AROUND: float = 5.0
## Da un lato dello schermo "si arriva" se ne nasce lì almeno questa parte.
const SIDE_SHARE: float = 0.05
## Un lato è "permesso" se ci cade almeno questa parte dei punti buoni per la regola: il doppio.
const SIDE_ALLOWED: float = 0.1
## Quanti ne nascono per ogni caso: con così tanti, da un lato permesso il caso ne porta meno di
## SIDE_SHARE circa una volta su diecimila.
const SIDES_BORN: int = 400
const LEAST_SIDES: int = 3
## I punti da provare: uno ogni tante unità lungo il contorno, a tante profondità della fascia.
const OUTLINE_STEP: float = 0.5
const OUTLINE_DEPTHS: int = 4
const TURNS: int = 12
const SEED: int = 31
## Il domatore che corre: da quando si guarda (secondi: la strada cercata è già rimasta indietro),
## ogni quanti fotogrammi, quante volte, con la telecamera girata in quanti versi, e quanti punti e
## quanti nemici per volta.
const FRAME: float = 1.0 / 60.0
const RUN_BEFORE: float = 1.5
const RUN_EVERY: int = 23
const RUN_LOOKS: int = 12
const RUN_TURNS: int = 4
const RUN_BORN: int = 60
const RUN_WAYS: int = 16
## "Davanti" e "dietro": entro 45 gradi dalla corsa. Un punto è buono di sicuro se la strada vera
## sta sotto il limite di almeno un decimo (le caselle sbagliano fin quasi a tanto).
const RUN_AHEAD: float = 0.7071
const RUN_SURE: float = 0.9
## E cattivo di sicuro se sta oltre il limite di almeno un decimo: di quelli, da ogni parte, quanti
## su cento si possono accettare.
const RUN_BAD: float = 1.1
const MOST_ACCEPTED: float = 5.0
## Dei punti buoni di sicuro davanti a lui, quanti su cento si possono scartare; e quanti gliene
## nascono davanti almeno, in quota di quanti ne nascerebbero se la strada fosse sempre pronta.
const MOST_REFUSED: float = 5.0
const AHEAD_LEAST: float = 0.85


## Com'è andata: per ogni genere quanti nati, quanti dove non possono, dentro lo schermo, e col
## giro troppo lungo; e il caso peggiore.
class Tally:
	var born: int = 0
	var shut: int = 0
	var seen: int = 0
	var around: int = 0
	var longest: float = 0.0
	var worst := ""

	func share() -> float:
		return 100.0 * around / maxi(born, 1)


## Le quattro cime del terreno inquadrato, attorno al domatore: le dice la telecamera.
class View:
	var corners := PackedVector2Array()

	func on_changed(now: PackedVector2Array) -> void:
		corners = now.duplicate()

	func holds(offset: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(offset, corners)

	## Da che lato dello schermo arriva: 0 sopra, 1 destra, 2 sotto, 3 sinistra.
	func side(offset: Vector2) -> int:
		for k: int in corners.size():
			if Geometry2D.segment_intersects_segment(Vector2.ZERO, offset, corners[k], corners[(k + 1) % corners.size()]) != null:
				return k
		return -1


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: Horde = test._horde
	var shape: MapShape = horde.map_shape
	var tamer: Vector2 = horde._tamer_pos
	var look := Vector2(test._rig._look_turn, test._rig._look_tilt)
	var view := View.new()
	test._rig.ground_view_changed.connect(view.on_changed)
	test._empty_horde()
	await _births_checks(test, shape, view)
	_sides_check(test, shape, view)
	await test._frames(1)
	await _running_checks(test, shape)
	_elite_check(test, shape, view)
	_sequence_check(test, shape)
	test._empty_horde()
	_turn_view(test, look.x, look.y)
	test._rig.ground_view_changed.disconnect(view.on_changed)
	horde._field = null
	horde._tamer_pos = tamer
	for node: Node in modes:
		node.process_mode = modes[node]
	RenderingServer.render_loop_enabled = true
	await test._frames(2)


# In ogni posto, con la strada pronta e (a parte) appena arrivati, quando non lo è ancora.
static func _births_checks(test: CanyonGameTest, shape: MapShape, view: View) -> void:
	var horde: Horde = test._horde
	var places: PackedVector2Array = _places(shape)
	var ready: Array[Tally] = [Tally.new(), Tally.new()]
	var early: Array[Tally] = [Tally.new(), Tally.new()]
	var roads: Array[CanyonChecksHorde.Roads] = [CanyonChecksHorde.Roads.new(shape, false), CanyonChecksHorde.Roads.new(shape, true)]
	seed(SEED)
	for k: int in places.size():
		_stand(test, places[k], k)
		for floats: bool in [false, true]:
			var kind: int = CanyonChecksHorde._kind(horde, floats)
			roads[int(floats)].to(places[k])
			horde._field = null
			_bear(horde, BORN, kind)
			_judge(horde, shape, view, roads[int(floats)], floats, early[int(floats)])
			_find_road(horde)
			_bear(horde, BORN, kind)
			_judge(horde, shape, view, roads[int(floats)], floats, ready[int(floats)])
		await test._frames(1)
	test._check("i posti del domatore ci sono tutti", places.size() == PLACES, "%d" % places.size())
	var born: int = ready[0].born + ready[1].born
	test._check("ne nascono sempre quanti chiesti, ognuno dove può stare", born == PLACES * BORN * 2
			and ready[0].shut + ready[1].shut == 0, "%d nati, dove non possono %d che camminano e %d che fluttuano" % [
			born, ready[0].shut, ready[1].shut])
	test._check("nessuno nasce dentro lo schermo", born > 0 and ready[0].seen + ready[1].seen == 0,
			"%d che camminano e %d che fluttuano" % [ready[0].seen, ready[1].seen])
	for floats: bool in [false, true]:
		var tally: Tally = ready[int(floats)]
		test._check("chi %s non nasce dietro un giro troppo lungo" % ("fluttua" if floats else "cammina"),
				tally.born > 0 and tally.share() <= MOST_AROUND, "%.1f su cento oltre %.2f volte la linea retta; il peggiore %.2f, %s" % [
				tally.share(), horde.config.birth_detour, tally.longest, tally.worst])
	born = early[0].born + early[1].born
	test._check("e così finché la strada non è pronta", born == PLACES * BORN * 2 and early[0].shut + early[1].shut == 0
			and early[0].seen + early[1].seen == 0 and early[0].share() <= MOST_AROUND and early[1].share() <= MOST_AROUND,
			"%d nati, %d dove non possono, %d nello schermo; giro lungo per %.1f e %.1f su cento, il peggiore %.2f, %s" % [
			born, early[0].shut + early[1].shut, early[0].seen + early[1].seen, early[0].share(), early[1].share(),
			early[0].longest, early[0].worst])


# Il domatore fermo contro il torrente, con la telecamera girata in ogni verso, per chi cammina e
# chi fluttua: si arriva da almeno tre lati ovunque la regola del giro ne permetta tre, e da tutti
# quelli permessi dove sono meno (l'acqua può tagliare lo schermo in diagonale).
static func _sides_check(test: CanyonGameTest, shape: MapShape, view: View) -> void:
	var horde: Horde = test._horde
	var cases: int = 0
	var full: int = 0
	var few := PackedStringArray()
	# Quanti casi, per lati permessi e lati da cui si arriva: "3>4" = permessi tre, arrivano da quattro.
	var found: Dictionary[String, int] = {}
	seed(SEED)
	for floats: bool in [false, true]:
		var kind: int = CanyonChecksHorde._kind(horde, floats)
		var roads := CanyonChecksHorde.Roads.new(shape, floats)
		for place: Vector2 in _places(shape).slice(1, BANKS + 1):
			horde._tamer_pos = place
			roads.to(place)
			_find_road(horde)
			for turn: int in TURNS:
				_turn_view(test, 360.0 * turn / TURNS, test._rig.free_config.tilt_start)
				var allowed: int = _allowed_sides(horde, shape, view, roads, floats)
				_bear(horde, SIDES_BORN, kind)
				var sides: int = _sides(horde, view)
				cases += 1
				full += int(allowed >= LEAST_SIDES)
				var key: String = "%s %d>%d" % ["fluttua" if floats else "cammina", allowed, sides]
				found[key] = found.get(key, 0) + 1
				if allowed == 0 or sides < mini(allowed, LEAST_SIDES):
					few.append("%s %s giro %d" % [key, place.round(), 360 * turn / TURNS])
	test._check("contro il torrente arrivano da almeno tre lati, se la regola del giro ne permette tre", cases == BANKS * TURNS * 2
			and full > 0 and few.is_empty(), "%d casi, %d con tre lati permessi o più; lati permessi (%d%% dei punti buoni) > lati da cui si arriva (%d%% dei nati): %s; da troppo pochi %d: %s" % [
			cases, full, roundi(SIDE_ALLOWED * 100.0), roundi(SIDE_SHARE * 100.0), found, few.size(), ", ".join(few.slice(0, 5))])


# Il domatore che corre, in campo aperto e lungo il torrente, coi suoi secondi veri di ricerca: la
# strada che si legge è sempre quella verso dov'era un attimo fa.
static func _running_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var kind: int = CanyonChecksHorde._kind(horde, false)
	var roads := CanyonChecksHorde.Roads.new(shape, false)
	var pace: float = test._tamer.data.move_speed * FRAME
	# Cattivi di sicuro, e accettati lo stesso.
	var bad: int = 0
	var accepted: int = 0
	var found := PackedStringArray()
	for along: bool in [false, true]:
		var run: PackedVector2Array = _run_way(shape, pace, along)
		var way: Vector2 = run[1]
		horde._tamer_pos = run[0]
		_find_road(horde)
		var still := HordeField.new()
		still.setup(shape, horde.config.field_reach, horde.config.field_cells_per_frame)
		# Per parte (0 davanti, 1 di fianco, 2 dietro): punti buoni di sicuro, e scartati; nati, e nati
		# con la strada pronta.
		var good := PackedInt32Array([0, 0, 0])
		var refused := PackedInt32Array([0, 0, 0])
		var born := PackedInt32Array([0, 0, 0])
		var steady := PackedInt32Array([0, 0, 0])
		var bad_here: int = 0
		var accepted_here: int = 0
		var behind: float = 0.0
		seed(SEED)
		var frame: int = -roundi(RUN_BEFORE / FRAME)
		while frame < RUN_EVERY * RUN_LOOKS:
			frame += 1
			horde._tamer_pos = shape.stepped(horde._tamer_pos, horde._tamer_pos + way * pace, false)
			horde._advance_field()
			if frame <= 0 or frame % RUN_EVERY != 0:
				continue
			var tamer: Vector2 = horde._tamer_pos
			roads.to(tamer)
			CanyonChecksHorde._wait_road(still, tamer)
			var old: HordeField = horde._field
			for turn: int in RUN_TURNS:
				_turn_view(test, rad_to_deg(way.angle()) + 360.0 * turn / RUN_TURNS, test._rig.free_config.tilt_start)
				for k: int in RUN_BORN:
					var p: Vector2 = tamer + horde._random_spawn_offset()
					if not shape.is_free(p, false):
						continue
					var around: float = roads.from(p) / p.distance_to(tamer)
					if around > horde.config.birth_detour * RUN_BAD:
						bad_here += 1
						accepted_here += int(horde._birth_detour(p, false) <= horde.config.birth_detour)
					if around > horde.config.birth_detour * RUN_SURE:
						continue
					var side: int = _run_side(p - tamer, way)
					good[side] += 1
					refused[side] += int(horde._birth_detour(p, false) > horde.config.birth_detour)
				for ready: bool in [false, true]:
					horde._field = still if ready else old
					_bear(horde, RUN_BORN, kind)
					for i: int in horde._count:
						(steady if ready else born)[_run_side(horde._pos[i] - tamer, way)] += 1
				horde._field = old
			behind = maxf(behind, horde._field._done.goal.distance_to(tamer) if horde._field._done != null else 0.0)
			await test._frames(1)
		test._check("chi corre %s non si vede scartare le nascite davanti" % ("lungo il torrente" if along else "in campo aperto"),
				good[0] > RUN_BORN and born[0] > 0 and 100.0 * refused[0] / good[0] <= MOST_REFUSED and born[0] >= steady[0] * AHEAD_LEAST,
				"da %s verso %s; la strada letta arriva fino a %.1f indietro; punti buoni davanti, di fianco, dietro %s, scartati %s; nati %s, con la strada pronta %s" % [
				run[0].round(), way.snapped(Vector2(0.01, 0.01)), behind, good, refused, born, steady])
		bad += bad_here
		accepted += accepted_here
		found.append("%s %d, accettati %d" % ["lungo il torrente" if along else "in campo aperto", bad_here, accepted_here])
	# In campo aperto di punti cattivi ce ne sono pochi: si contano insieme a quelli lungo il torrente.
	test._check("e a chi corre non si accettano nascite dietro un giro troppo lungo", bad > RUN_BORN and 100.0 * accepted / bad <= MOST_ACCEPTED,
			"punti cattivi di sicuro %s: %.1f su cento" % [", ".join(found), 100.0 * accepted / maxi(bad, 1)])


# Da dove e verso dove si corre: in campo aperto dalla partenza, dalla parte più lunga; lungo il
# torrente da una riva, dove scivolandoci si va più lontano.
static func _run_way(shape: MapShape, pace: float, along: bool) -> PackedVector2Array:
	var steps: int = roundi(RUN_BEFORE / FRAME) + RUN_EVERY * RUN_LOOKS
	var ways: Array[PackedVector2Array] = []
	if along:
		for place: Vector2 in _places(shape).slice(1, BANKS + 1):
			for k: int in RUN_WAYS:
				ways.append(PackedVector2Array([place, Vector2.from_angle(TAU * k / RUN_WAYS)]))
	else:
		for k: int in RUN_WAYS:
			ways.append(PackedVector2Array([shape.start, Vector2.from_angle(TAU * k / RUN_WAYS)]))
	var best: PackedVector2Array = ways[0]
	var farthest: float = -INF
	for way: PackedVector2Array in ways:
		var p: Vector2 = way[0]
		var beside: int = 0
		for k: int in steps:
			p = shape.stepped(p, p + way[1] * pace, false)
			beside += int(not shape.is_free(p + way[1].orthogonal() * 2.0, false) or not shape.is_free(p - way[1].orthogonal() * 2.0, false))
		# Lungo il torrente conta anche quanta corsa si fa con l'acqua accanto.
		var length: float = p.distance_to(way[0]) + (beside * pace if along else 0.0)
		if length > farthest:
			farthest = length
			best = way
	return best


static func _run_side(offset: Vector2, way: Vector2) -> int:
	var ahead: float = offset.normalized().dot(way)
	return 0 if ahead >= RUN_AHEAD else (2 if ahead <= -RUN_AHEAD else 1)


# Gli élite nascono come gli altri: uno per specie, in ogni posto.
static func _elite_check(test: CanyonGameTest, shape: MapShape, view: View) -> void:
	var horde: Horde = test._horde
	var kinds: Array[EnemyData] = horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.elite)
	var tallies: Array[Tally] = [Tally.new(), Tally.new()]
	var roads: Array[CanyonChecksHorde.Roads] = [CanyonChecksHorde.Roads.new(shape, false), CanyonChecksHorde.Roads.new(shape, true)]
	var places: PackedVector2Array = _places(shape)
	seed(SEED)
	for k: int in places.size():
		_stand(test, places[k], k)
		_find_road(horde)
		for floats: int in 2:
			roads[floats].to(places[k])
		for data: EnemyData in kinds:
			var floats: bool = data.is_floating()
			test._empty_horde()
			horde.on_elite_requested(data)
			_judge(horde, shape, view, roads[int(floats)], floats, tallies[int(floats)])
	var born: int = tallies[0].born + tallies[1].born
	test._check("gli élite nascono con la stessa regola", tallies[0].born > 0 and tallies[1].born > 0 and born == places.size() * kinds.size()
			and tallies[0].shut + tallies[1].shut + tallies[0].seen + tallies[1].seen == 0
			and 100.0 * (tallies[0].around + tallies[1].around) / born <= MOST_AROUND,
			"%d nati (%d fluttuano), %d dove non possono, %d nello schermo, %d col giro lungo" % [born, tallies[1].born,
			tallies[0].shut + tallies[1].shut, tallies[0].seen + tallies[1].seen, tallies[0].around + tallies[1].around])


# Senza mappa, e con una mappa di prima dei segni, i numeri a caso sono quelli di sempre: un
# punto solo per nemico, e quello resta.
static func _sequence_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var kind: int = CanyonChecksHorde._kind(horde, false)
	var old: MapShape = shape.duplicate()
	old.walk_image = null
	_stand(test, _places(shape)[1], 1)
	var different: int = 0
	var redrawn: bool = false
	for map: MapShape in [null, old, shape]:
		horde.map_shape = map
		horde._field = null
		seed(SEED)
		horde._count = 0
		horde._spawn_many(BORN, kind, null, 0.0, 1.0, 0.0)
		var next: int = randi()
		seed(SEED)
		var off: int = 0
		for i: int in BORN:
			off += int(horde._pos[i] != horde._kept_inside(horde._tamer_pos + horde._random_spawn_offset(), horde._radius[i]))
		var more: bool = randi() != next
		if map == shape:
			redrawn = more
		else:
			different += off + int(more)
	horde.map_shape = shape
	horde._field = null
	test._check("senza i segni della mappa si nasce come sempre, con gli stessi numeri a caso", not old.has_marks() and different == 0
			and redrawn, "%d diversi" % different)


# --- Aiuti ----------------------------------------------------------------------------

# La partenza, le due rive del torrente, dietro le rocce, contro il bordo.
static func _places(shape: MapShape) -> PackedVector2Array:
	var places := PackedVector2Array([shape.start])
	var crossings: Array[CanyonChecksHorde.Push] = CanyonChecksHorde._crossings(shape)
	for k: int in BANKS if not crossings.is_empty() else 0:
		var push: CanyonChecksHorde.Push = crossings[(k / 2) * crossings.size() / ((BANKS + 1) / 2)]
		places.append(shape.reached(push.from, push.target, false) if k % 2 == 0 else shape.reached(push.target, push.from, false))
	var walls: Array[CanyonChecksHorde.Push] = CanyonChecksHorde._walls(shape)
	for k: int in mini(BEHIND_ROCKS, walls.size() * 2):
		var push: CanyonChecksHorde.Push = walls[(k / 2) % walls.size()]
		places.append(shape.reached(push.from, push.target, false) if k % 2 == 0 else shape.reached(push.target, push.from, false))
	var middle: Vector2 = shape.bounds().get_center()
	var borders: int = PLACES - places.size()
	for k: int in borders:
		var far: Vector2 = middle + Vector2.from_angle(TAU * k / borders) * shape.bounds().size.length()
		places.append(shape.nearest_free(shape.nearest_inside(far), false))
	return places


# Il domatore in un posto, con la telecamera girata e inclinata in un modo suo.
static func _stand(test: CanyonGameTest, at: Vector2, which: int) -> void:
	var config: FreeCameraConfig = test._rig.free_config
	test._horde._tamer_pos = at
	_turn_view(test, TURN * which, [config.tilt_start, config.tilt_min, config.tilt_max][which % 3])


static func _turn_view(test: CanyonGameTest, turn: float, tilt: float) -> void:
	test._rig._look_turn = turn
	test._rig._look_tilt = tilt
	test._rig._emit_ground_view()


# Cerca tutta la strada verso il domatore, se l'orda ne cerca una.
static func _find_road(horde: Horde) -> void:
	horde._advance_field()
	if horde._field != null:
		CanyonChecksHorde._wait_road(horde._field, horde._tamer_pos)


static func _bear(horde: Horde, wanted: int, kind: int) -> void:
	horde._count = 0
	horde.spawn(wanted, kind)


static func _judge(horde: Horde, shape: MapShape, view: View, roads: CanyonChecksHorde.Roads, floats: bool, tally: Tally) -> void:
	tally.born += horde._count
	for i: int in horde._count:
		var p: Vector2 = horde._pos[i]
		tally.shut += int(not shape.is_free(p, floats))
		tally.seen += int(view.holds(p - horde._tamer_pos))
		var around: float = roads.from(p) / p.distance_to(horde._tamer_pos)
		tally.around += int(around > horde.config.birth_detour)
		if around > tally.longest:
			tally.longest = around
			tally.worst = "da %s a %s" % [p.round(), horde._tamer_pos.round()]


# Quanti lati permette la regola: prova tutto il contorno in cui si nasce, a passi uguali, e giudica
# ogni punto con la forma esatta e con la strada cercata dal controllo.
static func _allowed_sides(horde: Horde, shape: MapShape, view: View, roads: CanyonChecksHorde.Roads, floats: bool) -> int:
	var outline: PackedVector2Array = horde._spawn_outline
	var counts := PackedInt32Array([0, 0, 0, 0])
	var good: int = 0
	for k: int in outline.size():
		var from: Vector2 = outline[k]
		var to: Vector2 = outline[(k + 1) % outline.size()]
		var steps: int = ceili(from.distance_to(to) / OUTLINE_STEP)
		for n: int in steps * OUTLINE_DEPTHS:
			var offset: Vector2 = from.lerp(to, (n / OUTLINE_DEPTHS + 0.5) / steps)
			offset += horde._spawn_center.direction_to(offset) * horde.config.spawn_depth * (n % OUTLINE_DEPTHS + 0.5) / OUTLINE_DEPTHS
			var p: Vector2 = horde._tamer_pos + offset
			if not shape.is_free(p, floats) or roads.from(p) > horde.config.birth_detour * offset.length():
				continue
			good += 1
			var side: int = view.side(offset)
			if side >= 0:
				counts[side] += 1
	var sides: int = 0
	for count: int in counts:
		sides += int(good > 0 and count >= good * SIDE_ALLOWED)
	return sides


# Da quanti lati dello schermo arrivano quelli in campo.
static func _sides(horde: Horde, view: View) -> int:
	var counts := PackedInt32Array([0, 0, 0, 0])
	for i: int in horde._count:
		var side: int = view.side(horde._pos[i] - horde._tamer_pos)
		if side >= 0:
			counts[side] += 1
	var sides: int = 0
	for count: int in counts:
		sides += int(count >= horde._count * SIDE_SHARE)
	return sides

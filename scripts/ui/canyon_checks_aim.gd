class_name CanyonChecksAim
## Controlli del passo K2 di docs/PIANO_CANYON.md, compito 5: nel Focus la mira si ferma
## alla linea su cui ci si ferma, e il radar disegna quella linea al posto del quadrato.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## "Dentro" si giudica sulla linea esatta, mai sulla griglia (MapShape.is_outside).
## Dal passo K3a, compito 5: la mira mostra dove si arriva davvero, e una mira che non può
## colpire nessuno non si conferma.

## Quanti sono: li somma EXPECTED_CHECKS di canyon_game_test.gd.
const CHECKS: int = 24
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
## Quanto si aspetta che la mira sappia dalla squadra da dove partirà la mossa (fotogrammi).
const FORECAST_FRAMES: int = 10
## Quanto due punti possono scostarsi ed essere lo stesso.
const NEAR: float = 0.01
const EMPTY_WORDS: String = "Niente da colpire qui"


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
	var strays := PackedStringArray()  # mire rifiutate che qualcuno lo prendevano


## Quello che la mira ha mandato e la squadra ha lanciato, in ordine.
class Heard:
	var confirmed: Array[Array] = []  # [slot, a, b]
	var launched: Array[Array] = []  # [slot, a, b, origine]
	var drawn := PackedVector2Array()  # l'ultima area mostrata
	var blocked := PackedInt32Array()
	var counted: int = 0
	var _links: Array[Array] = []

	func _init(aim: AimPreview, squad: Squad) -> void:
		_listen(aim.technique_confirmed, func(slot: int, a: Vector2, b: Vector2) -> void: confirmed.append([slot, a, b]))
		_listen(squad.technique_launched, func(slot: int, _move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
			launched.append([slot, a, b, origin]))
		_listen(aim.aim_area_changed, func(active: bool, _shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, _type: TypeData) -> void:
			if active:
				drawn = PackedVector2Array([a, b]))
		_listen(aim.aim_blocked, func(slot: int) -> void: blocked.append(slot))
		_listen(aim.aim_counted, func(_slot: int, _count: int, _weak: int) -> void: counted += 1)

	func clear() -> void:
		confirmed.clear()
		launched.clear()
		blocked.clear()
		counted = 0

	func stop() -> void:
		for link: Array in _links:
			(link[0] as Signal).disconnect(link[1])
		_links.clear()

	func _listen(told: Signal, what: Callable) -> void:
		told.connect(what)
		_links.append([told, what])


## Una fila di prove: quante, quante giuste, e cosa non va.
class Tally:
	var tried: int = 0
	var good: int = 0
	var wrong := PackedStringArray()

	func add(right: bool, what: String) -> void:
		tried += 1
		good += int(right)
		if not right:
			wrong.append(what)

	func all(least: int) -> bool:
		return tried >= maxi(least, 1) and good == tried

	func told() -> String:
		return "%d su %d %s" % [good, tried, "; ".join(wrong)]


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
	test._check("mira oltre il bordo: il punto confermato resta dentro", seen.strays.is_empty() and seen.shots == wanted and seen.places.size() == spots.size() and seen.views.size() == VIEWS
			and seen.beyond > wanted * MOST and seen.stopped > wanted * MOST and seen.worst_out <= ON_LINE and seen.worst_gap < shape.cell,
			"%d mire su %d, %d col cursore fuori, %d fermate; fuori %.4f, dalla linea %.4f; rifiutate a torto %d %s" % [
			seen.shots, wanted, seen.beyond, seen.stopped, seen.worst_out, seen.worst_gap, seen.strays.size(), "; ".join(seen.strays.slice(0, 3))])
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
	await _obstacle_checks(test, aim, shape)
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
	# Un mostro finito proprio sulla linea che mira in fuori: la mira rifiuta, e si guarda
	# il punto in cui si è fermata. Solo una linea o un cono lunghi zero: ogni altro rifiuto è
	# uno sbaglio.
	var refused: Callable = func(slot: int) -> void:
		var move: TechniqueData = aim._techniques[slot]
		var is_long: bool = move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE
		if is_long and aim._aim_a.distance_to(aim._aim_b) <= AimPreview.NO_LENGTH:
			sent.assign([aim._aim_a, aim._aim_b])
		else:
			seen.strays.append("%s da %s a %s" % [move.display_name, aim._aim_a, aim._aim_b])
	aim.aim_blocked.connect(refused)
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
				if not sent.is_empty() and _is_free(monster, today[1], form, shape):
					seen.inner += 1
					seen.worst_inner = maxf(seen.worst_inner, sent[0].distance_to(today[0]) + sent[1].distance_to(today[1]))
			aim.on_choice_cancelled()
	aim.technique_confirmed.disconnect(keep)
	aim.aim_blocked.disconnect(refused)
	await _close_focus(test)


# Chiudere il Focus fa partire la raffica; la telecamera torna da sola alla vista classica
# un attimo dopo che è finita, e la si aspetta prima di riaprire il Focus.
static func _close_focus(test: CanyonGameTest) -> void:
	await test._key(KEY_SPACE)
	var limit: float = test._clock + BURST_LIMIT
	while (test._time._burst_lock or test._rig.mode() != CameraRig.Mode.CLASSIC) and test._clock < limit:
		await test._frames(1)
	if test._time._burst_lock or test._rig.mode() != CameraRig.Mode.CLASSIC:
		test._check("chiuso il Focus la telecamera torna alla vista classica", false, "dopo %.0f secondi: vista %d, raffica %s, in coda %s"
				% [BURST_LIMIT, test._rig.mode(), test._time._burst_lock, test._squad._queue_slots])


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
	var heard := Heard.new(aim, test._squad)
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
			unready += int(not _says_empty(aim))  # il riquadro deve dire "Niente da colpire qui"
			most = maxi(most, aim._enemy_count + aim._weak_count + aim._resist_count + aim._reaction_count)
			marked = maxi(marked, test._horde._aim_count + aim._weak_marks.size() + aim._resist_marks.size() + aim._elite_positions.size())
			_confirm(aim)
			aim.on_choice_cancelled()
		test._squad.set_process(true)
		await _close_focus(test)
	heard.stop()
	list.show()
	var lines: int = tried.get(TechniqueData.Shape.LINE, 0)
	var cones: int = tried.get(TechniqueData.Shape.CONE, 0)
	test._check("dal bordo dritto in fuori: linea e cono non prendono nessuno, e la mira lo dice", lines == spots.size() and cones == spots.size()
			and alive > 0 and unready == 0 and most == 0 and marked == 0 and heard.blocked.size() == lines + cones and heard.counted == 0 and heard.confirmed.is_empty(),
			"%s mire, %d nemici vivi; riquadri senza la scritta %d, mostrati %d, segnati %d, rifiutate %d, confermate %d; mancate: %d %s" % [[lines, cones], alive, unready, most, marked, heard.blocked.size(), heard.confirmed.size(), missed.size(), "; ".join(missed)])


# --- Gli ostacoli (K3a) --------------------------------------------------------------

# Una squadra apposta, coi mostri messi accanto agli ostacoli; la mira passa dal mouse e dal
# clic, le mosse dalla coda vera. Alla fine squadra, telecamera e coda tornano com'erano.
static func _obstacle_checks(test: CanyonGameTest, aim: AimPreview, shape: MapShape) -> void:
	var squad: Squad = test._squad
	var before: Array[MonsterData] = squad.monsters.slice(0, 3)
	var list: TechniqueWheel = test.get_node(^"Main/TechniqueWheel")
	list.hide()
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [CanyonChecksMoves.FLASH_STEP, CanyonChecksMoves.BLAZE_TRAIL, CanyonChecksMoves.RAILSHOT])
	CanyonChecksMoves._give(squad, 1, "lemure", [CanyonChecksMoves.GROUND_POUND])
	CanyonChecksMoves._give(squad, 2, "colibri_vortice", [CanyonChecksMoves.FLASH_STEP, CanyonChecksMoves.HONEYPOT])
	var heard := Heard.new(aim, squad)
	await _arrival_checks(test, aim, shape, heard)
	await _over_checks(test, aim, shape)
	await _refusal_checks(test, aim, shape, heard)
	await _second_move_check(test, aim, shape, heard)
	await _mid_leap_check(test, aim, shape, heard)
	await _riposte_checks(test, aim, shape, heard)
	heard.stop()
	list.show()
	for i: int in before.size():
		CanyonChecksSquad._put_line(squad, i, before[i], 0)
	test._put_tamer(shape.start)
	test._rig._snap = true
	await test._frames(2)


# In otto versi, tre mosse nella stessa raffica: uno scatto mirato oltre una roccia, un salto
# mirato nell'acqua, e lo scatto di chi fluttua mirato oltre l'acqua.
static func _arrival_checks(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard) -> void:
	var squad: Squad = test._squad
	var rocks: PackedVector2Array = CanyonChecksSquad._rocks(shape)
	var waters: PackedVector2Array = CanyonChecksSquad._water(shape)
	var dashes := Tally.new()
	var leaps := Tally.new()
	var flights := Tally.new()
	for view: int in VIEWS:
		var rock: Vector2 = rocks[view % rocks.size()]
		var water: Vector2 = waters[view % waters.size()]
		var by_rock: Vector2 = CanyonChecksMoves._run_up(shape, rock, CanyonChecksMoves.RUN_UP, false)
		var by_water: Vector2 = CanyonChecksMoves._run_up(shape, water, CanyonChecksMoves.RUN_UP, false)
		await _open_with(test, PackedVector2Array([by_rock, by_water, by_water]))
		test._rig._look_turn += 360.0 / VIEWS
		heard.clear()
		var aims: Array[Array] = [[0, CanyonChecksMoves.FLASH_STEP, rock], [1, CanyonChecksMoves.GROUND_POUND, water], [2, CanyonChecksMoves.FLASH_STEP, water]]
		var shown: Array[PackedVector2Array] = []
		var plain: Array[Array] = []
		for item: Array in aims:
			var slot: int = CanyonChecksMoves._slot(squad, item[0], item[1])
			if await _aim_at(test, aim, slot, item[2]):
				plain.append(_target_with(aim, null, slot))
				_confirm(aim)
				shown.append(heard.drawn)
		await _launch_queue(test)
		if heard.confirmed.size() != aims.size() or heard.launched.size() != aims.size():
			var what: String = "verso %d: confermate %d, partite %d" % [view, heard.confirmed.size(), heard.launched.size()]
			for tally: Tally in [dashes, leaps, flights] as Array[Tally]:
				tally.add(false, what)
			continue
		var told: String = "verso %d: mirato %s, disegnato %s, confermato %s, partito %s"
		var end: Vector2 = heard.confirmed[0][2]
		dashes.add(CanyonChecksMoves._stops_at_first(shape, by_rock, plain[0][1], end, false) and shape.is_free(end, false)
				and heard.launched[0][2].is_equal_approx(end) and shown[0][1].is_equal_approx(end), told % [view, plain[0][1], shown[0][1], end, heard.launched[0][2]])
		var spot: Vector2 = heard.confirmed[1][1]
		leaps.add(not shape.is_free(plain[1][0], false) and spot.distance_to(shape.nearest_free(plain[1][0], false)) < NEAR and shape.is_free(spot, false)
				and heard.launched[1][1] == spot and shown[1][0] == spot, told % [view, plain[1][0], shown[1][0], spot, heard.launched[1][1]])
		var over: Vector2 = heard.confirmed[2][2]
		flights.add(CanyonChecksMoves._blocked_on(shape, by_water, over, false) and over == plain[2][1]
				and heard.launched[2][2].distance_to(shown[2][1]) < NEAR, told % [view, plain[2][1], shown[2][1], over, heard.launched[2][2]])
	test._check("mira oltre una roccia, in otto versi: lo scatto disegnato, confermato e partito è lo stesso, ed è libero", dashes.all(VIEWS), dashes.told())
	test._check("mira nell'acqua: il salto si vede, si conferma e parte dove si può stare", leaps.all(VIEWS), leaps.told())
	test._check("per chi fluttua lo scatto disegnato passa l'acqua", flights.all(VIEWS), flights.told())


# Una linea che non è uno scatto passa sopra la roccia, un'esca va dove si arriva a piedi
# anche se la lancia chi fluttua, e basta una roccia sola, senza bordo.
static func _over_checks(test: CanyonGameTest, aim: AimPreview, shape: MapShape) -> void:
	var squad: Squad = test._squad
	var lines := Tally.new()
	var lures := Tally.new()
	var lone := Tally.new()
	var rocks: PackedVector2Array = CanyonChecksSquad._rocks(shape)
	var waters: PackedVector2Array = CanyonChecksSquad._water(shape)
	for k: int in mini(rocks.size(), waters.size()):
		var by_rock: Vector2 = CanyonChecksMoves._run_up(shape, rocks[k], CanyonChecksMoves.RUN_UP, false)
		var by_water: Vector2 = CanyonChecksMoves._run_up(shape, waters[k], CanyonChecksMoves.RUN_UP, false)
		await _open_with(test, PackedVector2Array([by_rock, by_water, by_water]))
		var slot: int = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.RAILSHOT)
		var there: bool = await _aim_at(test, aim, slot, rocks[k])
		var goal: Vector2 = shape.clipped(by_rock, _target_with(aim, null, slot)[1]) if there else by_rock
		lines.add(there and aim._aim_b.distance_to(goal) < NEAR and CanyonChecksMoves._blocked_on(shape, by_rock, goal, true), "%s invece di %s" % [aim._aim_b, goal])
		aim.on_choice_cancelled()
		slot = CanyonChecksMoves._slot(squad, 2, CanyonChecksMoves.HONEYPOT)
		there = await _aim_at(test, aim, slot, waters[k])
		var wet: Vector2 = _target_with(aim, null, slot)[0] if there else by_water
		lures.add(there and shape.is_free(wet, true) and not shape.is_free(wet, false) and aim._aim_a == shape.nearest_free(wet, false) and aim._aim_b == aim._aim_a,
				"%s, mirata in %s" % [aim._aim_a, wet])
		aim.on_choice_cancelled()
		slot = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.FLASH_STEP)
		there = await _aim_at(test, aim, slot, rocks[k])
		var plain: Vector2 = _target_with(aim, null, slot)[1] if there else by_rock
		var stone := MapObstacle.new()
		stone.kind = MapObstacle.Kind.ROCK
		stone.radius = 1.0
		stone.points = PackedVector2Array([by_rock.lerp(plain, 0.5)])
		var single := MapShape.new()
		single.obstacles = [stone]
		var cut: Vector2 = _target_with(aim, single, slot)[1]
		lone.add(there and CanyonChecksMoves._stops_at_first(single, by_rock, plain, cut, false), "%s" % cut)
		aim.on_choice_cancelled()
		await _launch_queue(test)
	test._check("una linea che non è uno scatto si mira sopra la roccia, come sempre", lines.all(1), lines.told())
	test._check("un'esca mirata nell'acqua si vede dove si arriva a piedi, anche da chi fluttua", lures.all(1), lures.told())
	test._check("con una roccia sola, senza bordo, la mira di uno scatto si ferma lì", lone.all(1), lone.told())


# Contro una roccia con uno scatto, e sul bordo con una linea, mirando dritto dentro.
static func _refusal_checks(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard) -> void:
	var calm := Tally.new()
	var stone := Tally.new()
	for rock: Vector2 in CanyonChecksSquad._rocks(shape):
		var at: Vector2 = shape.nearest_free(rock, false)
		await _refuse(test, aim, heard, CanyonChecksMoves.FLASH_STEP, at, rock, at + rock.direction_to(at) * WITHIN, stone, calm)
	var edge := Tally.new()
	for place: Vector2 in places(shape):
		var side: PackedVector2Array = _nearest_side(place, shape.stop_line())
		var at: Vector2 = shape.nearest_inside((side[0] + side[1]) * 0.5)
		var inward: Vector2 = _inward(at, at, shape)
		await _refuse(test, aim, heard, CanyonChecksMoves.RAILSHOT, at, at - inward * WITHIN, at + inward * WITHIN, edge, calm)
	test._check("contro la roccia uno scatto mirato dentro non si conferma; girando la mira sì", stone.all(1), stone.told())
	test._check("sul bordo una linea mirata fuori non si conferma; girando la mira sì", edge.all(places(shape).size()), edge.told())
	test._check("chiuso il Focus dopo un rifiuto: vista classica, coda vuota, Focus non speso", calm.all(1), calm.told())


# Se il riquadro della mira dice che lì non si prende nessuno.
static func _says_empty(aim: AimPreview) -> bool:
	return aim.card_lines().any(func(line: Array) -> bool: return line[0] == EMPTY_WORDS)


static func _refuse(test: CanyonGameTest, aim: AimPreview, heard: Heard, move: TechniqueData, at: Vector2, into: Vector2, away: Vector2,
		refused: Tally, calm: Tally) -> void:
	var squad: Squad = test._squad
	var slot: int = CanyonChecksMoves._slot(squad, 0, move)
	for turned: bool in [false, true]:
		await _open_with(test, PackedVector2Array([at, at, at]))
		heard.clear()
		var there: bool = await _aim_at(test, aim, slot, into)
		var full: float = test._time.focus
		_confirm(aim)
		var said: bool = aim._chosen == slot and _says_empty(aim)
		var right: bool = there and heard.blocked == PackedInt32Array([slot]) and heard.confirmed.is_empty() and heard.counted == 0 and said \
				and test._time.focus == full and squad._queue_slots.is_empty()
		var told: String = "%s da %s verso %s: rifiutate %s, confermate %s, scritto %s, coda %s" % [move.display_name, at, into, heard.blocked, heard.confirmed, said, squad._queue_slots]
		if not turned:
			refused.add(right, told)
			aim.on_choice_cancelled()
			squad.set_process(true)
			await test._key(KEY_SPACE)
			await test._seconds(0.5)
			calm.add(test._rig.mode() == CameraRig.Mode.CLASSIC and test._rig._queued.is_empty() and squad._queue_slots.is_empty()
					and test._time.focus == full and not test._time._burst_lock and not test._time.focus_active,
					"%s da %s: vista %d, coda %s, Focus %.1f" % [move.display_name, at, test._rig.mode(), squad._queue_slots, test._time.focus])
			continue
		# La stessa mira, ancora aperta, girata dall'altra parte.
		there = _point_at(test, aim, away)
		await test._frames(FORECAST_FRAMES)
		_confirm(aim)
		right = right and there and heard.blocked.size() == 1 and heard.confirmed.size() == 1 and squad._queue_slots == PackedInt32Array([slot]) \
				and test._time.focus < full
		await _launch_queue(test)
		refused.add(right and heard.launched.size() == 1, told + ", girata: partite %d" % heard.launched.size())


# Due mosse in coda dello stesso mostro: la seconda, uno scatto, correrà da dove lo lascia la
# prima, e lì un ostacolo c'è mentre da dove si mira no.
static func _second_move_check(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard) -> void:
	var squad: Squad = test._squad
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [CanyonChecksMoves.FLASH_STEP, CanyonChecksMoves.BLAZE_TRAIL, CanyonChecksMoves.FLECHE])
	# Le gittate del mostro, non quelle dei file.
	var first_reach: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.FLASH_STEP)].attack_range
	var reach: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL)].attack_range
	var ran := Tally.new()
	var leapt := Tally.new()
	var unaimed: int = 0
	for spot: Vector2 in CanyonChecksMoves._spots(shape):
		# Prima uno scatto fermato lì contro.
		var from: Vector2 = CanyonChecksMoves._run_up(shape, spot, CanyonChecksMoves.LONG_RUN_UP, false)
		var stop: Vector2 = shape.reached(from, from + from.direction_to(spot) * first_reach, false)
		for k: int in CanyonChecksMoves.WAYS:
			var goal: Vector2 = from + Vector2.from_angle(TAU * k / CanyonChecksMoves.WAYS) * reach
			if not CanyonChecksMoves._blocked_on(shape, from, goal, false) and shape.reached(stop, goal, false).distance_to(goal) > MONSTER_GAP:
				unaimed += int(not await _pair(test, aim, shape, heard, from, CanyonChecksMoves.FLASH_STEP, spot, goal, ran))
				break
		# Poi un balzo di là, e lo scatto lungo la riva di qua.
		from = CanyonChecksMoves._run_up(shape, spot, CanyonChecksMoves.RUN_UP, false)
		var way: Vector2 = from.direction_to(spot)
		var landing: Vector2 = shape.nearest_free(spot + way * CanyonChecksSquad.ENEMY_AWAY, false)
		for side: float in [-1.0, 1.0]:
			var goal: Vector2 = from + way.orthogonal() * side * reach
			if not CanyonChecksMoves._blocked_on(shape, from, goal, false) and CanyonChecksMoves._blocked_on(shape, landing, goal, false):
				unaimed += int(not await _pair(test, aim, shape, heard, from, CanyonChecksMoves.FLECHE, landing, goal, leapt))
				break
	test._check("la seconda mossa dello stesso mostro si mira dove finirà davvero, partendo da dove lo lascia la prima",
			ran.all(1) and leapt.all(1), "dopo uno scatto %s, dopo un balzo %s, non puntate %d" % [ran.told(), leapt.told(), unaimed])


# Falso se la telecamera non può puntare lì. Il domatore sta col mostro, o in tamer.
static func _pair(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard, from: Vector2, first: TechniqueData, first_goal: Vector2,
		goal: Vector2, seen: Tally, tamer: Vector2 = Vector2.INF) -> bool:
	var squad: Squad = test._squad
	await _open_with(test, PackedVector2Array([from, tamer if tamer.is_finite() else from, tamer if tamer.is_finite() else from]))
	heard.clear()
	var there: bool = await _aim_at(test, aim, CanyonChecksMoves._slot(squad, 0, first), first_goal)
	if there:
		_confirm(aim)
	var second: int = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL)
	there = there and await _aim_at(test, aim, second, goal)
	var plain: Array = _target_with(aim, null, second) if there else [from, goal]
	if there:
		_confirm(aim)
	else:
		aim.on_choice_cancelled()
	var shown: PackedVector2Array = heard.drawn
	await _launch_queue(test)
	if not there:
		return false
	if heard.confirmed.size() != 2 or heard.launched.size() != 2:
		seen.add(false, "%s da %s: confermate %d, partite %d" % [first.display_name, from, heard.confirmed.size(), heard.launched.size()])
		return true
	var end: Vector2 = heard.confirmed[1][2]
	# L'origine del disegno resta dov'è il mostro mentre si mira.
	seen.add(heard.launched[1][3].distance_to(from) > NEAR and end.distance_to(plain[1]) > NEAR and heard.launched[1][2].distance_to(end) < NEAR
			and shown[1].distance_to(end) < NEAR and shown[0] == from and heard.confirmed[1][1] == from and shape.is_free(end, false),
			"%s da %s, poi verso %s: disegnato %s, confermato %s, partito %s da %s" % [first.display_name, from, plain[1], shown, end, heard.launched[1][2], heard.launched[1][3]])
	return true


# Uno scatto mirato a metà del salto oltre un ostacolo: correrà da dove il salto atterra.
static func _mid_leap_check(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard) -> void:
	var squad: Squad = test._squad
	var reach: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL)].attack_range
	var seen := Tally.new()
	for spot: Vector2 in CanyonChecksMoves._spots(shape):
		var here: Vector2 = shape.nearest_free(spot, false)
		var landing: Vector2 = shape.nearest_free(spot + here.direction_to(spot) * CanyonChecksSquad.ENEMY_AWAY, false)
		var middle: Vector2 = (here + landing) * 0.5
		var goal: Vector2 = middle + landing.direction_to(here) * reach
		if not CanyonChecksMoves._blocked_on(shape, landing, goal, false):
			continue
		await _open_with(test, PackedVector2Array([middle, here, here]))
		squad._start_obstacle_leap(0, here, landing)
		heard.clear()
		if not await _aim_at(test, aim, CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL), goal):
			aim.on_choice_cancelled()
			seen.add(false, "%s: non si punta" % middle)
			await _launch_queue(test)
			continue
		_confirm(aim)
		await _launch_queue(test)
		if heard.confirmed.size() != 1 or heard.launched.size() != 1:
			seen.add(false, "%s: confermate %d, partite %d" % [middle, heard.confirmed.size(), heard.launched.size()])
			continue
		var end: Vector2 = heard.confirmed[0][2]
		seen.add(heard.launched[0][2] == end and heard.drawn[1] == end and heard.launched[0][3].distance_to(landing) < NEAR
				and heard.confirmed[0][1] == middle and shape.is_free(end, false),
				"%s, atterra in %s: confermato %s, partito %s" % [middle, landing, end, heard.launched[0][2]])
	test._check("a metà di un salto oltre un ostacolo lo scatto si mira dove finirà davvero", seen.all(1), seen.told())


# Riposte e poi uno scatto, col domatore fermo e la telecamera girata in otto versi: lo scatto
# correrà da accanto al domatore, e lì un ostacolo c'è mentre da dove si mira no. Riposte fa
# crescere la mossa dopo coi colpi legati: allora si conferma il punto non allargato, e si
# confronta il disegno col lancio; senza colpi legati i tre punti sono lo stesso.
static func _riposte_checks(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard) -> void:
	var squad: Squad = test._squad
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [CanyonChecksMoves.RIPOSTE, CanyonChecksMoves.BLAZE_TRAIL])
	var links: LinksConfig = squad.links_config
	var same := Tally.new()
	var grown := Tally.new()
	var gap: float = 0.0
	var last: Array[Vector2] = []
	for linked: bool in [false, true]:
		squad.links_config = links if linked else null
		aim.links_config = squad.links_config
		for view: int in VIEWS:
			test._rig._look_turn += 360.0 / VIEWS
			var tried := Tally.new()
			last = await _riposte_pair(test, aim, shape, heard, view, tried)
			var there: bool = heard.confirmed.size() == 2 and heard.launched.size() == 2 and tried.tried == 1
			if there and linked:
				var end: Vector2 = heard.launched[1][2]
				gap = maxf(gap, heard.drawn[1].distance_to(end))
				grown.add(heard.drawn[1] == end and shape.is_free(end, false) and heard.launched[1][3].distance_to(last[2]) <= Squad.ARRIVE_DISTANCE + NEAR,
						"verso %d: disegnato %s, partito %s da %s" % [view, heard.drawn[1], end, heard.launched[1][3]])
			elif there:
				gap = maxf(gap, maxf(heard.drawn[1].distance_to(heard.launched[1][2]), (heard.confirmed[1][2] as Vector2).distance_to(heard.launched[1][2])))
				same.add(tried.good == 1 and gap == 0.0, "verso %d: %s" % [view, tried.told()])
			else:
				(grown if linked else same).add(false, "verso %d: %s" % [view, tried.told()])
	squad.links_config = links
	aim.links_config = links
	test._check("dopo Riposte lo scatto si mira dove finirà davvero, in otto versi", same.all(VIEWS) and grown.all(VIEWS),
			"scarto %.4f; %s; coi colpi legati %s" % [gap, same.told(), grown.told()])
	var before: Array[Vector2] = last
	if before.is_empty():
		return
	# Una mira che non ha mai sentito dov'è il domatore resta a dove si vede il mostro.
	var lone := AimPreview.new()
	lone.map_shape = shape
	lone._techniques = squad._techniques
	lone._owner_slots = aim._owner_slots
	lone._monster_positions = PackedVector2Array([before[0]])
	var first: int = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.RIPOSTE)
	var second: int = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL)
	lone._queue = PackedInt32Array([first])
	lone._queued = {lone._techniques[first]: [before[0], before[0]]}
	var unknown: Vector2 = lone._launch_place(second)
	lone.call(&"on_tamer_position_changed", TerrainData.ground(test._terrain, before[1]))
	var known: Vector2 = lone._launch_place(second)
	test._check("senza sapere dov'è il domatore la mira fa come prima, e quando lo sa no", unknown == before[0] and known.distance_to(before[2]) < NEAR,
			"mostro in %s, senza %s, sapendolo %s, atterra in %s" % [before[0], unknown, known, before[2]])
	lone.free()


# La prima coppia che, con la telecamera girata così, si può puntare: [mostro, domatore, dove
# atterra Riposte].
static func _riposte_pair(test: CanyonGameTest, aim: AimPreview, shape: MapShape, heard: Heard, view: int, seen: Tally) -> Array[Vector2]:
	var squad: Squad = test._squad
	var reach: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.BLAZE_TRAIL)].attack_range
	var spots: PackedVector2Array = CanyonChecksMoves._spots(shape)
	for k: int in spots.size():
		var spot: Vector2 = spots[(view + k) % spots.size()]
		var tamer: Vector2 = shape.nearest_free(spot, false)
		var from: Vector2 = CanyonChecksMoves._run_up(shape, spot, CanyonChecksMoves.LONG_RUN_UP, false)
		from = shape.nearest_free(from + tamer.direction_to(spot).orthogonal() * CanyonChecksSquad.ENEMY_AWAY, false)
		var landing: Vector2 = _beside(shape, from, tamer)
		for way: int in CanyonChecksMoves.WAYS:
			var goal: Vector2 = from + Vector2.from_angle(TAU * way / CanyonChecksMoves.WAYS) * reach
			if CanyonChecksMoves._blocked_on(shape, from, goal, false) or shape.reached(landing, goal, false).distance_to(goal) <= MONSTER_GAP:
				continue
			if await _pair(test, aim, shape, heard, from, CanyonChecksMoves.RIPOSTE, tamer, goal, seen, tamer):
				return [from, tamer, landing]
			break
	return []


# Dove atterra Riposte partendo da from, contato a parte: accanto al domatore, dalla sua parte.
static func _beside(shape: MapShape, from: Vector2, tamer: Vector2) -> Vector2:
	return shape.nearest_free(tamer + tamer.direction_to(from) * CanyonChecksMoves.RIPOSTE.dash_land_distance, false)


# Apre il Focus, pieno, coi tre mostri fermi ognuno in un suo punto.
static func _open_with(test: CanyonGameTest, at: PackedVector2Array) -> void:
	var squad: Squad = test._squad
	test._put_tamer(at[1])
	await test._frames(2)
	test._time.on_focus_granted(test._time.config.focus_max)
	await test._key(KEY_SPACE)
	# Nessun nemico: i legati di prima farebbero crescere le mosse.
	test._horde._count = 0
	squad.set_process(false)
	squad._cooldown_left.fill(0.0)
	for i: int in at.size():
		squad._cancel_obstacle_leap(i)
		squad._cancel_sit_leap(i)
		squad._surface_left[i] = 0.0
		squad._dashing[i] = 0
		squad._held[i] = 0
		squad._world_positions[i] = at[i]
		squad._offsets[i] = at[i] - squad._tamer_pos
	squad.monster_positions_changed.emit(squad._world_positions)


# Mira la mossa col mouse sopra un punto. Falso se la telecamera non può puntarlo.
static func _aim_at(test: CanyonGameTest, aim: AimPreview, slot: int, at: Vector2) -> bool:
	test._rig.on_spotlight_changed(aim._owner_slots[slot], aim._techniques[slot].attack_range)
	test._rig._snap = true
	await test._frames(3)
	aim.on_technique_chosen(slot)
	if test._rig.mode() != CameraRig.Mode.FOCUS or not _point_at(test, aim, at):
		return false
	await test._frames(FORECAST_FRAMES)
	return true


# Chiude il Focus: parte quello che è in coda, e la squadra torna a muoversi.
static func _launch_queue(test: CanyonGameTest) -> void:
	test._squad.set_process(true)
	await _close_focus(test)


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


# Il verso che dal punto della linea più vicino al mostro va dentro il campo. Un mostro
# proprio sulla linea (la squadra ce lo tiene, se il suo posto sarebbe fuori) non lo dice:
# fra lui e quel punto non c'è distanza, o solo un errore di arrotondamento. Allora vale
# la perpendicolare al lato della linea su cui sta.
static func _inward(edge: Vector2, monster: Vector2, shape: MapShape) -> Vector2:
	if edge.distance_to(monster) > ON_LINE:
		var way: Vector2 = edge.direction_to(monster)
		return way if shape.nearest_inside(monster) == monster else -way
	var side: PackedVector2Array = _nearest_side(edge, shape.stop_line())
	var across: Vector2 = side[0].direction_to(side[1]).orthogonal()
	var step: Vector2 = edge + across * SAMPLE
	return across if shape.nearest_inside(step) == step else -across


static func _off(p: Vector2, shape: MapShape) -> float:
	return MapShape.nearest_on(p, shape.stop_line()).distance_to(p)


# Vero se col bordo una mira non ha niente a che fare: andando dritti dal mostro non si esce,
# e il centro di un cerchio sta dentro. Un centro fuori anche solo di un niente la mira lo
# riporta sulla linea, ed è giusto: non è una mira "dentro il campo".
static func _is_free(monster: Vector2, goal: Vector2, form: TechniqueData.Shape, shape: MapShape) -> bool:
	if form == TechniqueData.Shape.CIRCLE and shape.nearest_inside(goal) != goal:
		return false
	return _path_out(monster, goal, shape) <= ON_LINE


# Quanto esce dal campo, al massimo, chi va dritto da from a to.
static func _path_out(from: Vector2, to: Vector2, shape: MapShape) -> float:
	var worst: float = 0.0
	for k: int in ceili(from.distance_to(to) / SAMPLE) + 1:
		var p: Vector2 = from.move_toward(to, k * SAMPLE)
		worst = maxf(worst, shape.nearest_inside(p).distance_to(p))
	return worst

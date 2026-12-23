class_name MapChecksView
extends RefCounted
## I controlli della vetrina stessa (map_view_test.gd, che li conta e li stampa): le
## figure di prova, i tasti, dove ci si ferma, la camera che non finisce sotto terra e
## quanto le creature risaltano sul terreno. Usano l'esito di MapChecksRocks. Quelli
## delle sagome stanno in MapChecksSilhouette.

## I piedi di una figura stanno sul terreno entro tanto (unità).
const FEET_TOLERANCE: float = 0.02
const MONSTERS: int = 3
const TAMERS: int = 1
const HORDE: int = 12
## "Attorno": il riquadro di una creatura, allargato di questa quota da ogni parte.
const AROUND: float = 0.5
## Un pixel della maschera delle creature.
const MASK_COLOR: Color = MapViewFigures.MASK_COLOR
## Per quanto si tiene premuto, al più, un tasto di cammino (secondi: basta per
## attraversare il campo), e quanto dura un passo nelle prove di chi cammina davvero.
const HOLD_SECONDS: float = 10.0
const STEP_SECONDS: float = 1.0 / 60.0
## Di quanto il punto guardato può stare oltre la linea su cui ci si ferma (l'arrotondamento).
const BORDER_SLACK: float = 0.001
## Arrivato sulla linea lo si spinge ancora per tanti secondi, e poi di sbieco per
## altrettanti: di sbieco scivola di almeno tante unità.
const SLIDE_SECONDS: float = 0.5
const SLIDE_LEAST: float = 1.0
## Gli otto versi in cui si spinge, come si vedono sullo schermo: dall'alto, in senso orario.
const SCREEN_WAYS: Array[String] = ["su", "su a destra", "a destra", "giù a destra", "giù",
		"giù a sinistra", "a sinistra", "su a sinistra"]
## Per quanti fotogrammi si guarda scorrere l'acqua col tasto T, e di quanto può sbagliare.
const FRAMES: int = 30
const TIME_TOLERANCE: float = 0.05
## Per quanto si tengono premuti Q (deve fare più di un giro) e Z o X (deve arrivare in fondo).
const ORBIT_SECONDS: float = 5.0
## Chi sta quasi sulla stessa verticale del domatore può guardare di qua o di là (pixel).
const SIDE_SLACK: float = 2.0
## La camera: ogni quanto si mette il punto guardato (unità), dentro il campo e lungo la
## linea su cui ci si ferma; e per quanto si cammina dalla partenza (secondi: basta per
## arrivare al bordo più lontano).
const SWEEP_STEP: float = 4.0
const WALK_SECONDS: float = 6.0
## La retta fra l'occhio e il punto guardato non passa sotto terra: si guarda in tanti
## punti, fino a questa quota della strada (gli ultimi passi sono il terreno stesso).
const LINE_SAMPLES: int = 24
const LINE_END: float = 0.75
## Camminando, in un passo l'occhio non sale né scende più di così (unità).
const MAX_EYE_STEP: float = 1.0
const MAX_LISTED: int = 6


## I controlli che non guardano l'immagine.
static func run(view: MapViewTest) -> Array[MapChecksRocks.Result]:
	var results: Array[MapChecksRocks.Result] = [_check_figures(view), _check_turned(view)]
	results.append(await _check_keys(view))
	results.append_array([_check_border(view), _check_eye(view)])
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	return results


## Ci sono tutte, coi piedi per terra, e dovunque si guardi nessuna sta nell'acqua
## (fuori dai guadi), nella roccia o oltre il bordo.
static func _check_figures(view: MapViewTest) -> MapChecksRocks.Result:
	var map: MapData = view.map
	var figures: MapViewFigures = view.figures()
	var counts: String = "%d mostri, %d domatore, %d dell'orda" % [figures.monsters().size(),
			figures.tamers().size(), figures.horde().size()]
	var enough: bool = (figures.monsters().size() == MONSTERS and figures.tamers().size() == TAMERS
			and figures.horde().size() == HORDE)
	var walkable: PackedVector2Array = MapChecksRocks.stop_line_of(map.shape)
	var worst: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	var points: Array[Dictionary] = view.tour_points()
	for point: Dictionary in points:
		view.look(point["at"], MapViewTest.View.CLASSIC, 0.0)
		for figure: Node3D in _all(figures):
			var feet: Vector3 = figure.global_position
			var spot := Vector2(feet.x, feet.z)
			worst = maxf(worst, absf(feet.y - map.shape.height_at(spot)))
			if not Geometry2D.is_point_in_polygon(spot, walkable) or _is_blocked(map.shape, spot):
				wrong.append("%s (%.1f, %.1f)" % [point["name"], spot.x, spot.y])
	return MapChecksRocks.Result.new("figure", enough and worst <= FEET_TOLERANCE and wrong.is_empty(),
			"%s; guardate in %d punti del giro: piedi al massimo a %.3f dal terreno (limite %.2f), %d dentro acqua, roccia o bordo%s" % [
			counts, points.size(), worst, FEET_TOLERANCE, wrong.size(), _list(wrong)])


static func _is_blocked(shape: MapShape, spot: Vector2) -> bool:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			continue
		if MapChecksRocks.distance(spot, obstacle) > obstacle.radius:
			continue
		var on_ford: bool = false
		for ford: Vector2 in shape.fords:
			on_ford = on_ford or spot.distance_to(ford) <= shape.ford_width * 0.5
		if obstacle.kind == MapObstacle.Kind.ROCK or not on_ford:
			return true
	return false


## Mai billboard: girando la camera tenendo premuto Q, ogni figura prende la sua base da
## CameraConfig.sprite_basis (e prima di girare non ce l'aveva già). E da ogni parte si
## guardi, sullo schermo i mostri danno le spalle al domatore e l'orda lo guarda.
static func _check_turned(view: MapViewTest) -> MapChecksRocks.Result:
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	var wanted: Basis = CameraConfig.sprite_basis(view.camera_config.tilt_degrees,
			-view.turn_degrees())
	var figures: Array[Node3D] = _all(view.figures())
	var already: int = _with_basis(figures, wanted)
	var seconds: float = view.turn_degrees() / MapViewTest.TURN_SPEED
	_hold(view, KEY_Q, seconds)
	var turned: int = _with_basis(figures, wanted)
	_hold(view, KEY_E, seconds)
	var back: int = _with_basis(figures, CameraConfig.sprite_basis(view.camera_config.tilt_degrees, 0.0))
	var astray: int = 0
	for turn: float in MapViewTest.ORBIT_TURNS:
		view.look(view.map.shape.start, MapViewTest.View.CLASSIC, turn)
		astray += _facing_wrong(view)
	return MapChecksRocks.Result.new("figure girate", not figures.is_empty() and already == 0
			and turned == figures.size() and back == figures.size() and astray == 0,
			"dopo Q %d figure su %d hanno la base di sprite_basis(%.0f, %.0f) (prima %d); dopo E tornano dritte in %d; guardando in %d versi, %d girate dalla parte sbagliata dello schermo" % [
			turned, figures.size(), view.camera_config.tilt_degrees, -view.turn_degrees(), already, back,
			MapViewTest.ORBIT_TURNS.size(), astray])


## Quante figure guardano dalla parte sbagliata, vedendo dove cadono sullo schermo.
static func _facing_wrong(view: MapViewTest) -> int:
	var figures: MapViewFigures = view.figures()
	var middle: float = view.camera().unproject_position(figures.tamers()[0].global_position).x
	var wrong: int = 0
	for figure: Node3D in figures.monsters() + figures.horde():
		var side: float = view.camera().unproject_position(figure.global_position).x - middle
		var wants_right: bool = side > 0.0 if figure in figures.monsters() else side < 0.0
		if absf(side) > SIDE_SLACK and figures.looks_right(figure) != wants_right:
			wrong += 1
	return wrong


static func _with_basis(figures: Array[Node3D], wanted: Basis) -> int:
	var count: int = 0
	for figure: Node3D in figures:
		if figure.global_basis.is_equal_approx(wanted):
			count += 1
	return count


## I tasti della vetrina, premuti davvero (come eventi della tastiera).
static func _check_keys(view: MapViewTest) -> MapChecksRocks.Result:
	var terrain: MapTerrain = view.terrain()
	var wrong: PackedStringArray = PackedStringArray()
	# Si parte dall'ultima: così ognuno dei tre tasti cambia qualcosa.
	terrain.apply_mood(view.map.look.moods.size() - 1)
	var moods: Array[int] = []
	var note: Callable = func(index: int) -> void: moods.append(index)
	terrain.mood_changed.connect(note)
	for key: Key in [KEY_1, KEY_2, KEY_3]:
		_press(view, key)
	terrain.mood_changed.disconnect(note)
	terrain.apply_mood(view.map.look.default_mood)
	if moods != [0, 1, 2]:
		wrong.append("1/2/3 danno le atmosfere %s" % [moods])
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	var views: Array[int] = []
	var tilts: PackedFloat32Array = PackedFloat32Array()
	for i: int in 3:
		_press(view, KEY_F)
		view.settle()
		views.append(view.current_view())
		tilts.append(view.shown_tilt())
	if views != [MapViewTest.View.FOCUS, MapViewTest.View.WINDUP, MapViewTest.View.CLASSIC]:
		wrong.append("F dà le viste %s" % [views])
	var config: CameraConfig = view.camera_config
	for i: int in 3:
		if not is_equal_approx(tilts[i], [config.focus_tilt_degrees, config.windup_tilt_degrees,
				config.tilt_degrees][i]):
			wrong.append("con F la camera si inclina di %s" % [tilts])
	# [tasto, nome, come si legge se è acceso]
	for toggle: Array in [[KEY_G, "G", view.figures().is_visible], [KEY_H, "H", view.filter().is_visible],
			[KEY_B, "B", view.figures().silhouettes_shown]]:
		var shown: Callable = toggle[2]
		var before: bool = shown.call()
		_press(view, toggle[0])
		var after: bool = shown.call()
		_press(view, toggle[0])
		if after == before or shown.call() != before:
			wrong.append("%s non accende e spegne" % toggle[1])
	var free: FreeCameraConfig = view.free_camera
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	var around: float = -MapViewTest.TURN_SPEED * ORBIT_SECONDS
	_hold(view, KEY_Q, ORBIT_SECONDS)
	if not view.camera().global_basis.is_equal_approx(CameraConfig.sprite_basis(config.tilt_degrees, around)):
		wrong.append("Q per %.0f secondi non gira di %.0f°" % [ORBIT_SECONDS, around])
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	for case: Array in [[KEY_Z, "Z", free.tilt_min], [KEY_X, "X", free.tilt_max]]:
		_hold(view, case[0], ORBIT_SECONDS)
		if not is_equal_approx(view.shown_tilt(), case[2]):
			wrong.append("%s inclina a %.1f° e non a %.1f°" % [case[1], view.shown_tilt(), case[2]])
	view.look_orbit({"at": view.map.shape.start, "turn": 0.0, "tilt": config.tilt_degrees})
	var time: TimeConfig = view.time_config
	terrain.on_sim_speed_changed(time.normal_speed)
	var normal: float = await _water_pace(terrain)
	_press(view, KEY_T)
	var slow: float = await _water_pace(terrain)
	_press(view, KEY_T)
	var again: float = await _water_pace(terrain)
	if (absf(normal - time.normal_speed) > TIME_TOLERANCE or absf(again - time.normal_speed) > TIME_TOLERANCE
			or absf(slow - time.focus_speed) > time.focus_speed * TIME_TOLERANCE):
		wrong.append("T porta l'acqua da %.3f a %.3f e poi a %.3f" % [normal, slow, again])
	return MapChecksRocks.Result.new("tasti", wrong.is_empty(),
			"1/2/3 atmosfere, F viste, Q gira oltre il giro intero, Z e X inclinano da %.0f° a %.0f° e lì si fermano, G figure, B sagome, H filtro, T acqua a %.3f della velocità e ritorno a %.3f%s" % [
			free.tilt_min, free.tilt_max, slow, again, _list(wrong)])


## Quanti secondi d'acqua passano in un secondo vero.
static func _water_pace(terrain: MapTerrain) -> float:
	var tree: SceneTree = terrain.get_tree()
	await tree.process_frame
	terrain.set_water_time(0.0)
	var from: float = terrain.water_time()
	var elapsed: float = 0.0
	for i: int in FRAMES:
		elapsed += terrain.get_process_delta_time()
		await tree.process_frame
	return (terrain.water_time() - from) / elapsed if elapsed > 0.0 else 0.0


## Camminando coi tasti il punto guardato non va oltre dove il domatore può stare. Da più
## posti lo si spinge negli otto versi dello schermo, a passi veri, con la camera girata
## ogni volta in un altro verso: arriva alla linea su cui ci si ferma e non la passa mai,
## nemmeno continuando a spingere; lì ha il domatore accanto. Lì, spinto di sbieco, scivola lungo la linea invece
## di restare piantato (salvo in fondo a una rientranza).
static func _check_border(view: MapViewTest) -> MapChecksRocks.Result:
	var shape: MapShape = view.map.shape
	var line: PackedVector2Array = MapChecksRocks.stop_line_of(shape)
	if line.is_empty():
		return MapChecksRocks.Result.new("confine", false, "manca il bordo: non si sa dove ci si ferma")
	var figures: MapViewFigures = view.figures()
	var starts := PackedVector2Array()
	for point: Dictionary in view.tour_points():
		if Geometry2D.is_point_in_polygon(point["at"], line):
			starts.append(point["at"])
	# Il domatore si tiene a rock_room dalla roccia, e il suo posto si cerca ad anelli.
	var tamer_room: float = figures.rock_room + MapViewFigures.RING_STEP
	var wrong: PackedStringArray = PackedStringArray()
	var beyond: float = 0.0  # di quanto, al massimo, il punto è uscito dalla linea
	var off_line: float = 0.0  # a fine corsa, quanto dista dalla linea
	var apart: float = 0.0  # a fine corsa, quanto il domatore dista dal punto guardato
	var walks: int = 0
	var reached: int = 0
	var slid: int = 0
	for at: Vector2 in starts:
		for way: int in SCREEN_WAYS.size():
			var push: Vector2 = Vector2.UP.rotated(TAU * way / SCREEN_WAYS.size())
			var turn: float = MapViewTest.ORBIT_TURNS[walks % MapViewTest.ORBIT_TURNS.size()]
			view.look(at, MapViewTest.View.CLASSIC, turn)
			walks += 1
			var out: float = 0.0
			# Fino alla linea, e poi ancora per SLIDE_SECONDS, sempre dalla stessa parte.
			var more: int = -1  # i passi che restano dopo l'arrivo sulla linea (-1: non c'è ancora)
			for i: int in ceili(HOLD_SECONDS / STEP_SECONDS):
				view.advance(push, STEP_SECONDS)
				out = maxf(out, _beyond(view.spot(), line))
				if more < 0 and _is_on(view.spot(), line):
					reached += 1
					more = ceili(SLIDE_SECONDS / STEP_SECONDS)
				elif more > 0:
					more -= 1
				if more == 0:
					break
			view.settle()
			var end: Vector2 = view.spot()
			var from_line: float = end.distance_to(MapChecksRocks.nearest_on(end, line))
			var feet: Vector3 = figures.tamers()[0].global_position
			# Dove la linea attraversa il torrente o tocca una roccia il domatore si scosta di più.
			var gap: float = 0.0 if _is_blocked(shape, end) else Vector2(feet.x, feet.z).distance_to(end)
			# Di sbieco: un ottavo di giro più in là, per altri SLIDE_SECONDS.
			for i: int in ceili(SLIDE_SECONDS / STEP_SECONDS):
				view.advance(push.rotated(TAU / SCREEN_WAYS.size()), STEP_SECONDS)
				out = maxf(out, _beyond(view.spot(), line))
			slid += 1 if view.spot().distance_to(end) >= SLIDE_LEAST else 0
			beyond = maxf(beyond, out)
			off_line = maxf(off_line, from_line)
			apart = maxf(apart, gap)
			if out > BORDER_SLACK or from_line > BORDER_SLACK or gap > tamer_room:
				wrong.append("da (%.0f, %.0f) spinto %s, camera verso %s: fuori di %.2f, a %.2f dalla linea, domatore a %.2f" % [
						at.x, at.y, SCREEN_WAYS[way], MapViewTest.heading(turn), out, from_line, gap])
	view.look(shape.start, MapViewTest.View.CLASSIC, 0.0)
	return MapChecksRocks.Result.new("confine", not starts.is_empty() and wrong.is_empty()
			and reached == walks and slid * 2 >= walks,
			"%d camminate a passi veri (da %d punti del giro, negli otto versi dello schermo): il punto guardato arriva alla linea su cui ci si ferma in %d (entro %.0f secondi); spinto ancora per %.1f secondi, e poi di sbieco per altrettanti, esce dalla linea al più di %.4f; lì sta a %.4f dalla linea (limite %.3f) e il domatore gli sta al più a %.2f (al massimo %.1f); di sbieco scivola di almeno %.0f unità in %d camminate (almeno la metà)%s" % [
			walks, starts.size(), reached, HOLD_SECONDS, SLIDE_SECONDS, beyond, off_line, BORDER_SLACK, apart,
			tamer_room, SLIDE_LEAST, slid, _list(wrong)])


## Vero se un punto sta sulla linea (entro BORDER_SLACK).
static func _is_on(spot: Vector2, line: PackedVector2Array) -> bool:
	return spot.distance_to(MapChecksRocks.nearest_on(spot, line)) <= BORDER_SLACK


## Di quanto un punto sta oltre una linea chiusa (0: è dentro).
static func _beyond(spot: Vector2, line: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(spot, line):
		return 0.0
	return spot.distance_to(MapChecksRocks.nearest_on(spot, line))


## La camera sta sempre sopra il terreno e le rocce (il tetto, MapShape.roof_at), vede il
## punto che guarda, e camminando non fa salti. Si guarda da dove il domatore può stare:
## dentro la linea su cui ci si ferma e lungo la linea, in ogni vista e negli otto versi.
static func _check_eye(view: MapViewTest) -> MapChecksRocks.Result:
	var shape: MapShape = view.map.shape
	var clearance: float = view.map.limits.view_clearance
	var walkable: PackedVector2Array = MapChecksRocks.stop_line_of(shape)
	if walkable.is_empty():
		return MapChecksRocks.Result.new("camera fuori terra", false, "manca il bordo: non si sa dove si può stare")
	var spots := PackedVector2Array()
	var x: float = shape.field.position.x
	while x <= shape.field.end.x:
		var z: float = shape.field.position.y
		while z <= shape.field.end.y:
			if Geometry2D.is_point_in_polygon(Vector2(x, z), walkable):
				spots.append(Vector2(x, z))
			z += SWEEP_STEP
		x += SWEEP_STEP
	var inside: int = spots.size()
	spots.append_array(MapChecksRocks.along(walkable, SWEEP_STEP))
	var views: Array[Array] = view.game_views()
	var wrong: PackedStringArray = PackedStringArray()
	var lowest: float = INF
	var shots: int = 0
	var lifted: int = 0
	for at: Vector2 in spots:
		var target := Vector3(at.x, shape.height_at(at), at.y)
		for shot: Array in views:
			for turn: float in MapViewTest.ORBIT_TURNS:
				view.aim_from(at, shot, turn)
				var eye: Vector3 = view.eye()
				var above: float = eye.y - shape.roof_at(Vector2(eye.x, eye.z))
				shots += 1
				lifted += 1 if view.shown_lift() > 0.0 else 0
				lowest = minf(lowest, above)
				var hidden: bool = false
				for i: int in LINE_SAMPLES:
					var point: Vector3 = eye.lerp(target, LINE_END * i / (LINE_SAMPLES - 1))
					hidden = hidden or point.y < shape.height_at(Vector2(point.x, point.z))
				if above < clearance or hidden:
					wrong.append("(%.0f, %.0f) %s verso %s: a %.2f%s" % [at.x, at.y, shot[0],
							MapViewTest.heading(turn), above, ", coperto" if hidden else ""])
	# Camminando davvero dalla partenza, passo per passo: in avanti e all'indietro sullo
	# schermo (all'indietro l'occhio arriva al bordo per primo), fin dove ci si ferma.
	var jump: float = 0.0
	var walked: float = INF
	var walks: int = 0
	for shot: Array in views:
		for turn: float in MapViewTest.ORBIT_TURNS:
			for ahead: Vector2 in [Vector2.UP, Vector2.DOWN]:
				view.look_from(shape.start, shot, turn)
				walks += 1
				var last: float = view.eye().y
				for i: int in ceili(WALK_SECONDS / STEP_SECONDS):
					view.advance(ahead, STEP_SECONDS)
					var eye: Vector3 = view.eye()
					jump = maxf(jump, absf(eye.y - last))
					walked = minf(walked, eye.y - shape.roof_at(Vector2(eye.x, eye.z)))
					last = eye.y
					if _is_on(view.spot(), walkable):  # arrivato dove ci si ferma
						break
	view.look_orbit({"at": shape.start, "turn": 0.0, "tilt": view.camera_config.tilt_degrees})
	return MapChecksRocks.Result.new("camera fuori terra", clearance > 0.0 and inside > 0 and wrong.is_empty()
			and walked >= clearance and jump <= MAX_EYE_STEP,
			"%d viste (%d punti dove si può stare, uno ogni %.0f unità, e %d lungo la linea su cui ci si ferma; %d viste, %d versi): occhio almeno a %.2f dal tetto di terreno e rocce (serve %.1f), alzato in %d; in %d camminate dalla partenza fin dove ci si ferma almeno a %.2f, e al massimo %.2f in su o in giù per fotogramma (limite %.1f); %d sbagliate%s" % [
			shots, inside, SWEEP_STEP, spots.size() - inside, views.size(), MapViewTest.ORBIT_TURNS.size(),
			lowest, clearance, lifted, walks, walked, jump, MAX_EYE_STEP, wrong.size(), _list(wrong)])


## Le creature risaltano sul terreno almeno quanto sul pavimento su cui si gioca oggi
## (scenes/arena.tscn), meno map.limits.contrast_slack. Alla partenza, vista classica e filtro
## acceso, la luminosità media dei loro pixel meno quella del terreno che hanno attorno:
## prima sul pavimento di oggi, misurato qui ogni volta, poi in ogni atmosfera. I pixel di
## ogni creatura vengono da una maschera (le stesse figure di un colore solo), e il
## terreno da un'immagine senza figure. `grab` dà l'immagine di adesso. Vuole uno schermo.
static func check_contrast(view: MapViewTest, grab: Callable) -> MapChecksRocks.Result:
	var today: Contrast = await contrast_today(view)
	var least: float = today.gap() - view.map.limits.contrast_slack
	var terrain: MapTerrain = view.terrain()
	view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
	var masks: Array[Image] = await creature_masks(view.figures(), view.filter(), grab)
	var summary: PackedStringArray = PackedStringArray()
	var weak: PackedStringArray = PackedStringArray()
	for index: int in view.map.look.moods.size():
		terrain.apply_mood(index)
		var mood: Contrast = await contrast_of(view.figures(), masks, grab)
		summary.append("%s %s" % [view.map.look.moods[index].label, mood.told()])
		if not (mood.is_measured() and mood.gap() >= least):
			weak.append(view.map.look.moods[index].label)
	view.figures().show_monsters_only(false)
	terrain.apply_mood(view.map.look.default_mood)
	return MapChecksRocks.Result.new("risalto", today.is_measured() and not summary.is_empty()
			and weak.is_empty(), "pavimento di oggi %s; serve almeno %+.3f (%.2f di meno); %s%s" % [
			today.told(), least, view.map.limits.contrast_slack, "; ".join(summary),
			"" if weak.is_empty() else ": non basta in " + ", ".join(weak)])


## Quanto le creature risaltano sul pavimento su cui si gioca oggi, misurato adesso.
static func contrast_today(view: MapViewTest) -> Contrast:
	var arena := MapViewArena.new(Vector2i(view.get_viewport().get_texture().get_size()),
			view.figures(), view.camera_config)
	view.add_child(arena)
	arena.stand(view.camera_config.tilt_degrees)
	var masks: Array[Image] = await creature_masks(arena.figures, arena.filter, arena.grab)
	var today: Contrast = await contrast_of(arena.figures, masks, arena.grab)
	arena.queue_free()
	return today


## Quanto risaltano le creature: per ognuna, somma delle luminosità e numero dei suoi
## pixel (x, y) e del terreno attorno (z, w).
class Contrast extends RefCounted:
	var sums: Array[Vector4] = []

	func is_measured() -> bool:
		return not sums.is_empty() and sums.all(func(one: Vector4) -> bool: return one.y > 0.0 and one.w > 0.0)

	func _all() -> Vector4:
		return sums.reduce(func(total: Vector4, one: Vector4) -> Vector4: return total + one, Vector4.ZERO)

	func gap() -> float:
		var all: Vector4 = _all()
		return all.x / maxf(all.y, 1.0) - all.z / maxf(all.w, 1.0)

	## Una creatura sola.
	func gap_of(index: int) -> float:
		return sums[index].x / maxf(sums[index].y, 1.0) - sums[index].z / maxf(sums[index].w, 1.0)

	func told() -> String:
		var each: PackedStringArray = PackedStringArray()
		for one: Vector4 in sums:
			each.append("%.3f su %.3f" % [one.x / maxf(one.y, 1.0), one.z / maxf(one.w, 1.0)])
		var all: Vector4 = _all()
		return "%+.3f (creature %.3f, terreno %.3f; una per una %s)" % [gap(), all.x / maxf(all.y, 1.0),
				all.z / maxf(all.w, 1.0), ", ".join(each)]


## Una maschera per creatura: solo lei, di un colore solo, senza filtro.
static func creature_masks(figures: MapViewFigures, filter: CanvasLayer, grab: Callable) -> Array[Image]:
	var masks: Array[Image] = []
	filter.visible = false
	figures.visible = true
	figures.show_monsters_only(true)
	figures.show_as_mask(true)
	for monster: Node3D in figures.monsters():
		for other: Node3D in figures.monsters():
			other.visible = other == monster
		masks.append(await grab.call())
	for monster: Node3D in figures.monsters():
		monster.visible = true
	figures.show_as_mask(false)
	filter.visible = true
	return masks


static func contrast_of(figures: MapViewFigures, masks: Array[Image], grab: Callable) -> Contrast:
	figures.visible = true
	var shown: Image = await grab.call()
	figures.visible = false
	var bare: Image = await grab.call()
	var contrast := Contrast.new()
	for mask: Image in masks:
		contrast.sums.append(_luma_sums(shown, bare, mask, masks))
	return contrast


## Somma delle luminosità e numero dei pixel di una creatura (x, y) e del terreno
## attorno (z, w), dove non c'è nessuna delle altre.
static func _luma_sums(shown: Image, bare: Image, mask: Image, masks: Array[Image]) -> Vector4:
	var bounds: Rect2i = _mask_bounds(mask)
	if bounds.size.x <= 0:
		return Vector4.ZERO
	var wide: Rect2i = bounds.grow_individual(int(bounds.size.x * AROUND), int(bounds.size.y * AROUND),
			int(bounds.size.x * AROUND), int(bounds.size.y * AROUND)).intersection(
			Rect2i(Vector2i.ZERO, mask.get_size()))
	var sums := Vector4.ZERO
	for y: int in range(wide.position.y, wide.end.y):
		for x: int in range(wide.position.x, wide.end.x):
			if mask.get_pixel(x, y) == MASK_COLOR:
				sums += Vector4(_luma(shown.get_pixel(x, y)), 1.0, 0.0, 0.0)
			elif masks.all(func(other: Image) -> bool: return other.get_pixel(x, y) != MASK_COLOR):
				sums += Vector4(0.0, 0.0, _luma(bare.get_pixel(x, y)), 1.0)
	return sums


static func _mask_bounds(mask: Image) -> Rect2i:
	var width: int = mask.get_width()
	var low: Vector2i = mask.get_size()
	var high := Vector2i(-1, -1)
	# Il colore della maschera è quello del vuoto: il magenta pieno.
	for pixel: int in MapViewMeasure.void_pixels(mask):
		var at := Vector2i(pixel % width, pixel / width)
		low = low.min(at)
		high = high.max(at)
	return Rect2i(low, high - low + Vector2i.ONE)


static func _luma(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b


static func _all(figures: MapViewFigures) -> Array[Node3D]:
	return figures.monsters() + figures.tamers() + figures.horde()


## Tiene premuto un tasto per tanti secondi, e aspetta che la camera sia arrivata.
static func _hold(view: MapViewTest, key: Key, seconds: float) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			view.orbit(view.held_orbit(), seconds)
	view.settle()


static func _press(view: MapViewTest, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	view.get_viewport().push_input(event)


static func _list(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return ": " + ", ".join(wrong.slice(0, MAX_LISTED)) + (", ..." if wrong.size() > MAX_LISTED else "")

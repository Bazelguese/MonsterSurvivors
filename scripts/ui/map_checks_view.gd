class_name MapChecksView
extends RefCounted
## I controlli della vetrina stessa (map_view_test.gd, che li conta e li stampa): le
## figure di prova, i tasti, dove ci si ferma, la camera che non finisce sotto terra e
## quanto le creature risaltano sul terreno. Usano l'esito di MapChecksRocks.

## I piedi di una figura stanno sul terreno entro tanto (unità).
const FEET_TOLERANCE: float = 0.02
const MONSTERS: int = 3
const TAMERS: int = 1
const HORDE: int = 12
## "Attorno": il riquadro di una creatura, allargato di questa quota da ogni parte.
const AROUND: float = 0.5
## Un pixel della maschera delle creature.
const MASK_COLOR: Color = MapViewFigures.MASK_COLOR
## Per quanto si tiene premuto W (secondi), e quanto dura un passo nelle prove di
## chi cammina davvero.
const HOLD_SECONDS: float = 30.0
const STEP_SECONDS: float = 1.0 / 60.0
const BORDER_SLACK: float = 0.001
## Per quanti fotogrammi si guarda scorrere l'acqua col tasto T, e di quanto può sbagliare.
const FRAMES: int = 30
const TIME_TOLERANCE: float = 0.05
## Per quanto si tengono premuti Q (deve fare più di un giro) e Z o X (deve arrivare in fondo).
const ORBIT_SECONDS: float = 5.0
## Chi sta quasi sulla stessa verticale del domatore può guardare di qua o di là (pixel).
const SIDE_SLACK: float = 2.0
## La camera: ogni quanto si mette il punto guardato (unità), e i due punti dove
## finiva sotto terra (x, z, girata), dalla vista del Focus.
const SWEEP_STEP: float = 4.0
const BURIED_SPOTS: Array[Vector3] = [Vector3(-63.0, -42.0, -20.0), Vector3(72.0, 12.0, 20.0)]
## La retta fra l'occhio e il punto guardato non passa sotto terra: si guarda in tanti
## punti, fino a questa quota della strada (gli ultimi passi sono il terreno stesso).
const LINE_SAMPLES: int = 24
const LINE_END: float = 0.75
## Camminando, in un passo l'occhio non sale né scende più di così (unità).
const MAX_EYE_STEP: float = 1.0
const MAX_LISTED: int = 6
## Le sagome. Il domatore dietro la parete bassa: di quanto sta oltre il suo spessore
## quando è coperto, e quando lo è a metà (unità). "A metà": se ne vede almeno questa
## quota, e almeno altrettanta è coperta.
const COVERED_BEHIND: float = 0.0
const HALF_BEHIND: float = 0.4
const HALF_SHARE: float = 0.25
## Quanti pixel deve avere una sagoma per contare, e quanti due figure una sull'altra.
const SILHOUETTE_LEAST: int = 200
## Di quanto può scostarsi un pixel di sagoma dal suo colore (su 255: l'arrotondamento).
const SILHOUETTE_TOLERANCE: int = 2
## Fra la figura che si vede e la sua sagoma, quanti pixel di roccia in colonna al massimo.
const MAX_SILHOUETTE_GAP: int = 1
## Due mostri uno davanti all'altro: dove sta quello dietro rispetto a quello davanti,
## come si vede sullo schermo (x = a destra, y = verso la camera), in unità.
const BEHIND_OTHER: Vector2 = Vector2(0.4, -1.5)
## Un posto in pendenza senza rocce attorno (x, z, girata), guardato dalla rincorsa: lì il
## piede del domatore affonda un poco nel terreno, e non deve uscirne una riga di sagoma.
const OPEN_SLOPE: Vector3 = Vector3(-36.0, -36.0, 135.0)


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
	var counts: String = "%d mostri, %d domatore, %d sagome" % [figures.monsters().size(),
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
			"dopo Q %d figure su %d hanno la base di sprite_basis(%.0f, %.0f) (prima %d); dopo E tornano dritte in %d; guardando nei 4 versi, %d girate dalla parte sbagliata dello schermo" % [
			turned, figures.size(), view.camera_config.tilt_degrees, -view.turn_degrees(), already, back, astray])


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


## Tenendo premuto un tasto il punto guardato arriva al bordo del campo e lì si ferma.
static func _check_border(view: MapViewTest) -> MapChecksRocks.Result:
	var field: Rect2 = view.map.shape.field
	var wrong: PackedStringArray = PackedStringArray()
	# [tasto, da che parte si va, quale lato del campo si deve toccare]
	for case: Array in [["W", Vector2.UP, field.position.y], ["S", Vector2.DOWN, field.end.y],
			["A", Vector2.LEFT, field.position.x], ["D", Vector2.RIGHT, field.end.x]]:
		view.look(view.map.shape.start, MapViewTest.View.CLASSIC, 0.0)
		view.advance(case[1], HOLD_SECONDS)
		var spot: Vector2 = view.spot()
		var reached: float = spot.y if (case[1] as Vector2).x == 0.0 else spot.x
		if not field.grow(BORDER_SLACK).has_point(spot) or absf(reached - case[2]) > BORDER_SLACK:
			wrong.append("%s finisce in (%.1f, %.1f)" % [case[0], spot.x, spot.y])
	return MapChecksRocks.Result.new("confine", wrong.is_empty(),
			"W, S, A, D premuti per %.0f secondi: il punto guardato si ferma sul bordo di %s%s" % [
			HOLD_SECONDS, field, _list(wrong)])


## La camera sta sempre sopra il terreno e le rocce, vede il punto che guarda, e
## camminando non fa salti.
static func _check_eye(view: MapViewTest) -> MapChecksRocks.Result:
	var map: MapData = view.map
	var clearance: float = map.limits.view_clearance
	var turn: float = view.turn_degrees()
	var tops: Dictionary[Vector2i, float] = rock_tops(map)
	var wrong: PackedStringArray = PackedStringArray()
	var lowest: float = INF
	var over_rock: float = INF
	var shots: int = 0
	var lifted: int = 0
	var cases: Array[Array] = []  # [punto, vista, girata]
	for buried: Vector3 in BURIED_SPOTS:
		cases.append([Vector2(buried.x, buried.y), MapViewTest.View.FOCUS, buried.z])
	var x: float = map.shape.field.position.x
	while x <= map.shape.field.end.x:
		var z: float = map.shape.field.position.y
		while z <= map.shape.field.end.y:
			for kind: int in [MapViewTest.View.CLASSIC, MapViewTest.View.FOCUS, MapViewTest.View.WINDUP]:
				for side: float in [-turn, 0.0, turn]:
					cases.append([Vector2(x, z), kind, side])
			z += SWEEP_STEP
		x += SWEEP_STEP
	for case: Array in cases:
		var at: Vector2 = case[0]
		view.aim(at, case[1], case[2])
		var eye: Vector3 = view.eye()
		var above: float = eye.y - map.shape.height_at(Vector2(eye.x, eye.z))
		var cell := Vector2i(floori(eye.x), floori(eye.z))
		var above_rock: float = eye.y - tops.get(cell, -INF)
		shots += 1
		lifted += 1 if view.shown_lift() > 0.0 else 0
		lowest = minf(lowest, above)
		over_rock = minf(over_rock, above_rock)
		var target := Vector3(at.x, map.shape.height_at(at), at.y)
		var hidden: bool = false
		for i: int in LINE_SAMPLES:
			var point: Vector3 = eye.lerp(target, LINE_END * i / (LINE_SAMPLES - 1))
			hidden = hidden or point.y < map.shape.height_at(Vector2(point.x, point.z))
		if above < clearance or above_rock < clearance or hidden:
			wrong.append("(%.0f, %.0f) %s %+.0f°: a %.2f%s" % [at.x, at.y,
					MapViewTest.VIEW_NAMES[case[1]], case[2], minf(above, above_rock),
					", coperto" if hidden else ""])
	# Camminando davvero: passo per passo attraverso i due punti, fino al bordo del campo.
	var jump: float = 0.0
	var walked: float = INF
	for buried: Vector3 in BURIED_SPOTS:
		for kind: int in [MapViewTest.View.CLASSIC, MapViewTest.View.FOCUS, MapViewTest.View.WINDUP]:
			for side: float in [-turn, 0.0, turn]:
				view.look(Vector2(0.0, buried.y), kind, side)
				var ahead: Vector2 = CameraConfig.turn_ground(Vector2(signf(buried.x), 0.0), -side)
				var last: float = view.eye().y
				for i: int in ceili(4.0 / STEP_SECONDS):
					view.advance(ahead, STEP_SECONDS)
					var eye: Vector3 = view.eye()
					jump = maxf(jump, absf(eye.y - last))
					walked = minf(walked, eye.y - map.shape.height_at(Vector2(eye.x, eye.z)))
					last = eye.y
	return MapChecksRocks.Result.new("camera fuori terra", clearance > 0.0 and wrong.is_empty()
			and walked >= clearance and jump <= MAX_EYE_STEP,
			"%d viste (ogni %.0f unità di campo, più i 2 punti dove finiva sotto): occhio almeno a %.2f dal terreno e %.2f dalle rocce (serve %.1f), alzato in %d; camminando almeno a %.2f, e al massimo %.2f in su o in giù per fotogramma (limite %.1f); %d sbagliate%s" % [
			shots, SWEEP_STEP, lowest, over_rock, clearance, lifted, walked, jump, MAX_EYE_STEP,
			wrong.size(), _list(wrong)])


## La quota più alta delle rocce in ogni quadrato di lato 1 (angolo -> quota).
static func rock_tops(map: MapData) -> Dictionary[Vector2i, float]:
	var tops: Dictionary[Vector2i, float] = {}
	for i: int in map.look.rock_count():
		var faces: PackedVector3Array = map.look.rock_meshes[map.look.rock_shape(i)].get_faces()
		for point: Vector3 in map.look.rock_transform(i, map.shape) * faces:
			var cell := Vector2i(floori(point.x), floori(point.z))
			tops[cell] = maxf(tops.get(cell, -INF), point.y)
	return tops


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
	var low: Vector2i = mask.get_size()
	var high := Vector2i(-1, -1)
	for y: int in mask.get_height():
		for x: int in mask.get_width():
			if mask.get_pixel(x, y) == MASK_COLOR:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	return Rect2i(low, high - low + Vector2i.ONE)


static func _luma(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b


## Le sagome di chi è coperto da terreno, rocce o oggetti della mappa: quattro controlli.
## Si guarda senza filtro: il colore di un pixel di sagoma è quello che c'era, coperto
## dal colore della sagoma per silhouette_alpha. `grab` dà l'immagine di adesso. Vuole
## uno schermo.
static func check_silhouettes(view: MapViewTest, grab: Callable) -> Array[MapChecksRocks.Result]:
	var figures: MapViewFigures = view.figures()
	var look: MapLook = view.map.look
	var tamer: Array[Node3D] = figures.tamers()
	view.filter().visible = false
	figures.visible = true
	figures.show_silhouettes(true)
	# Dietro la parete bassa, guardando di traverso alla parete dall'inclinazione più bassa.
	var wall: MapObstacle = view.rock_obstacle(true)
	var middle: int = wall.points.size() / 2
	var across: Vector2 = (wall.points[middle + 1] - wall.points[middle - 1]).orthogonal().normalized()
	var beyond: Vector2 = across if across.y < 0.0 else -across  # la parte a nord
	var low: Dictionary = {"turn": rad_to_deg(atan2(-beyond.x, -beyond.y)), "tilt": view.free_camera.tilt_min}
	var shots: Dictionary[String, Covered] = {}
	for case: Array in [["coperta", COVERED_BEHIND], ["a metà", HALF_BEHIND]]:
		low["at"] = wall.points[middle] + beyond * (wall.radius + (case[1] as float))
		view.look_orbit(low)
		figures.stand_at(tamer[0], low["at"])
		shots[case[0]] = await _covered(view, tamer, look.silhouette_ally, grab)
	# In campo aperto: lo stesso domatore, e due mostri uno davanti all'altro.
	low["at"] = view.map.shape.start
	view.look_orbit(low)
	shots["scoperta"] = await _covered(view, tamer, look.silhouette_ally, grab)
	view.look(Vector2(OPEN_SLOPE.x, OPEN_SLOPE.y), MapViewTest.View.WINDUP, OPEN_SLOPE.z)
	shots["in pendenza"] = await _covered(view, _all(figures), look.silhouette_ally, grab)
	view.look_orbit(low)
	var pair: Array[Node3D] = figures.monsters().slice(1)
	var behind: Vector2 = view.map.shape.start + CameraConfig.turn_ground(BEHIND_OTHER, low["turn"])
	figures.stand_at(pair[0], view.map.shape.start)
	figures.stand_at(pair[1], behind)
	var overlap: int = 0
	var alone: Array[PackedByteArray] = []
	for monster: Node3D in pair:
		alone.append(await _mask_of(view, [monster], false, grab))
	for at: int in alone[0].size():
		overlap += alone[0][at] & alone[1][at]
	shots["fra figure"] = await _covered(view, pair, look.silhouette_ally, grab)
	figures.show_all()
	view.filter().visible = true
	view.look_orbit({"at": view.map.shape.start, "turn": 0.0, "tilt": view.camera_config.tilt_degrees})
	var hidden: Covered = shots["coperta"]
	var half: Covered = shots["a metà"]
	var open: Covered = shots["scoperta"]
	var slope: Covered = shots["in pendenza"]
	var between: Covered = shots["fra figure"]
	# Senza una sagoma dietro la parete, "nessuna sagoma" altrove non direbbe niente.
	var works: bool = hidden.right >= SILHOUETTE_LEAST
	var proof: String = "" if works else "; la prova non vale: dietro la parete non compare nessuna sagoma"
	return [
		MapChecksRocks.Result.new("sagoma coperta", works and hidden.is_clean(),
				"il domatore contro la parete bassa, dietro, visto da %.0f°: %s (servono almeno %d pixel di sagoma, e al massimo %d di roccia in colonna fra lui e la sagoma)" % [
				low["tilt"], hidden.told(), SILHOUETTE_LEAST, MAX_SILHOUETTE_GAP]),
		MapChecksRocks.Result.new("sagoma scoperta", works and open.whole >= SILHOUETTE_LEAST
				and open.changed == 0 and slope.whole > slope.seen and slope.changed == 0,
				"lo stesso domatore alla partenza: %s; tutte le figure in pendenza, in (%.0f, %.0f) dalla rincorsa: %s%s" % [
				open.told(), OPEN_SLOPE.x, OPEN_SLOPE.y, slope.told(), proof]),
		MapChecksRocks.Result.new("sagoma a metà", half.seen >= half.whole * HALF_SHARE
				and half.right >= half.whole * HALF_SHARE and half.is_clean(),
				"il domatore a %.1f dalla parete: %s (al massimo %d di roccia in colonna; deve vedersi e restare coperto per almeno il %.0f%%)" % [
				HALF_BEHIND, half.told(), MAX_SILHOUETTE_GAP, HALF_SHARE * 100.0]),
		MapChecksRocks.Result.new("sagoma fra figure", works and overlap >= SILHOUETTE_LEAST
				and between.changed == 0,
				"due mostri alla partenza, uno copre l'altro per %d pixel (almeno %d): %s%s" % [
				overlap, SILHOUETTE_LEAST, between.told(), proof]),
	]


## Cosa si vede di una o più figure guardate da sole: quanti pixel avrebbero senza
## niente davanti (whole) e quanti se ne vedono (seen); quanti pixel cambiano accendendo
## le sagome (changed), quanti di questi stanno dove la figura è coperta e hanno il
## colore giusto (right), quanti stanno altrove (astray) e quanti hanno un altro colore
## (off); quanti pixel coperti restano senza sagoma (bare), e la fila più alta di questi
## che in colonna sta fra la figura che si vede e la sua sagoma (gap).
class Covered extends RefCounted:
	var whole: int = 0
	var seen: int = 0
	var changed: int = 0
	var right: int = 0
	var astray: int = 0
	var off: int = 0
	var bare: int = 0
	var gap: int = 0

	## Le sagome stanno solo dove la figura è coperta, sono del loro colore, e fra la
	## figura che si vede e la sua sagoma non resta una riga di ciò che la copre.
	func is_clean() -> bool:
		return astray == 0 and off == 0 and gap <= MAX_SILHOUETTE_GAP

	func told() -> String:
		return "%d pixel di figura, %d si vedono; con le sagome ne cambiano %d: %d di sagoma dove era coperta, %d altrove, %d di un altro colore; %d coperti restano senza sagoma, fra figura e sagoma al massimo %d in colonna" % [
				whole, seen, changed, right, astray, off, bare, gap]


## Guarda le figure `shown` da sole, da dove sta la camera adesso: vedi Covered.
static func _covered(view: MapViewTest, shown: Array[Node3D], color: Color, grab: Callable) -> Covered:
	var figures: MapViewFigures = view.figures()
	var whole: PackedByteArray = await _mask_of(view, shown, false, grab)
	var seen: PackedByteArray = await _mask_of(view, shown, true, grab)
	figures.show_silhouettes(false)
	var plain_image: Image = await grab.call()
	figures.show_silhouettes(true)
	var with_image: Image = await grab.call()
	var plain: PackedByteArray = plain_image.get_data()
	var with: PackedByteArray = with_image.get_data()
	var alpha: float = view.map.look.silhouette_alpha
	var tint: Vector3 = Vector3(color.r8, color.g8, color.b8)
	var width: int = plain_image.get_width()
	# Per ogni pixel: 0 niente, 1 la figura si vede, 2 sagoma, 3 coperto e senza sagoma.
	var kinds := PackedByteArray()
	kinds.resize(whole.size())
	var result := Covered.new()
	for pixel: int in whole.size():
		var at: int = pixel * 3
		var differs: bool = (plain[at] != with[at] or plain[at + 1] != with[at + 1]
				or plain[at + 2] != with[at + 2])
		if whole[pixel] == 0 and not differs:
			continue
		result.whole += whole[pixel]
		result.seen += seen[pixel]
		var is_covered: bool = whole[pixel] == 1 and seen[pixel] == 0
		kinds[pixel] = 1 if seen[pixel] == 1 else (3 if is_covered else 0)
		if not differs:
			continue
		result.changed += 1
		if not is_covered:
			result.astray += 1
			continue
		kinds[pixel] = 2
		var wanted: Vector3 = Vector3(plain[at], plain[at + 1], plain[at + 2]).lerp(tint, alpha)
		if (absf(with[at] - wanted.x) <= SILHOUETTE_TOLERANCE and absf(with[at + 1] - wanted.y) <= SILHOUETTE_TOLERANCE
				and absf(with[at + 2] - wanted.z) <= SILHOUETTE_TOLERANCE):
			result.right += 1
		else:
			result.off += 1
	result.bare = kinds.count(3)
	result.gap = _tallest_gap(kinds, width)
	return result


## La fila più alta di pixel "coperto e senza sagoma" (3) che in colonna sta fra un
## pixel di figura (1) e uno di sagoma (2).
static func _tallest_gap(kinds: PackedByteArray, width: int) -> int:
	var tallest: int = 0
	for column: int in width:
		var before: int = 0  # l'ultimo pixel di figura o di sagoma incontrato scendendo
		var run: int = 0
		for at: int in range(column, kinds.size(), width):
			var kind: int = kinds[at]
			if kind == 3:
				run += 1
			else:
				if (kind == 1 or kind == 2) and before != 0 and before != kind:
					tallest = maxi(tallest, run)
				before = kind
				run = 0
	return tallest


## Dove stanno le figure `shown`, di un colore solo: 1 per pixel. Con `covered` falso si
## toglie la mappa: è tutta la figura, anche la parte che terreno e rocce coprirebbero.
static func _mask_of(view: MapViewTest, shown: Array[Node3D], covered: bool, grab: Callable) -> PackedByteArray:
	var figures: MapViewFigures = view.figures()
	figures.show_only(shown)
	figures.show_as_mask(true)
	figures.show_silhouettes(false)
	view.terrain().visible = covered
	var image: Image = await grab.call()
	view.terrain().visible = true
	figures.show_as_mask(false)
	figures.show_silhouettes(true)
	var bytes: PackedByteArray = image.get_data()
	var mask := PackedByteArray()
	mask.resize(bytes.size() / 3)
	# Come MapViewMeasure.count_void: il colore della maschera è il magenta pieno.
	for at: int in range(1, bytes.size(), 3):
		if bytes[at] == 0 and bytes[at - 1] == 255 and bytes[at + 1] == 255:
			mask[at / 3] = 1
	return mask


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

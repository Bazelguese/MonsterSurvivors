extends Node
## Prova della notte nel Bosco vecchio (passi N1-N3, docs/superpowers/plans/2026-12-28-notte-nel-bosco.md).
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_wood.tscn -- --quit-at-end
## Con xvfb-run: --shots=<cartella> [--only=fire,father,...] [--clock=S] [--tilt=20,45,70] [--turn=gradi] [--freed]
## [--storm] [--focus] [--break=0|1] (rompe gli ostacoli con quell'elemento) [--quarter=bloom|fire|flood|infested]
## [--moon] (la Luna rossa) [--at=x,z] (un punto in più, "at") fotografa. Con --reel=S filma S secondi per posto (--fixed-fps 30), girando piano (con --walk cammina).

const SHAPE: MapShape = preload("res://data/wilds/wood_shape.tres")
const LAND: WildsLandData = preload("res://data/wilds/land.tres")
const NUMBERS: WildsConfig = preload("res://data/config/wilds.tres")
const ZONES: ZonesConfig = preload("res://data/config/zones_wood.tres")
const GAME: PackedScene = preload("res://scenes/wood.tscn")
const SAMPLES: int = 20000

var _errors: ScriptErrors = ScriptErrors.new()
var _checks: int = 0
var _wrong: int = 0
var _options: Dictionary[String, String] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_options[arg.trim_prefix("--").get_slice("=", 0)] = arg.get_slice("=", 1) if arg.contains("=") else ""
	OS.add_logger(_errors)
	if _options.has("shots"):
		await _shoot()
	else:
		_check_shape()
		_check_things()
		_check_places()
		_check_quarters()
		await _check_game()
		OS.remove_logger(_errors)
		_check(_errors.count == 0, "nessun errore di script in tutta la prova", _errors.told())
		print("BOSCO DI NOTTE: %d controlli, %d sbagliati" % [_checks, _wrong])
	if _options.has("quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


func _check(good: bool, name_: String, told: String = "") -> void:
	_checks += 1
	_wrong += int(not good)
	print("[%s] %s%s" % ["si" if good else "NO", name_, "" if told.is_empty() else ": " + told])


# Le cose a terra: fuori da radure, falò e strade larghe, e chi le tocca si ferma.
func _check_things() -> void:
	var kinds: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	var wrong: int = 0
	for k: int in LAND.thing_count():
		var at: int = k * WildsLandData.THING
		var here: Vector2 = Vector2(LAND.things[at], LAND.things[at + 2])
		kinds[roundi(LAND.things[at + 5])] += 1
		for place: StrongholdData in ZONES.places:
			wrong += int(place.depth(here) < 3.0)
		for spot: Vector2 in ZONES.starts + ZONES.lairs:
			wrong += int(here.distance_to(spot) < 10.0)
		if roundi(LAND.things[at + 5]) < 3:
			wrong += int(SHAPE.is_free(here, false) or not SHAPE.blocks(here, false))
	_check(wrong == 0 and Array(kinds).min() > 80, "tronchi caduti, ceppi, sassi e funghi stanno fra gli alberi, e i primi tre fermano chi cammina", "%s, %d sbagliati" % [kinds, wrong])


# I segni non devono mai dire "libero" dove non lo è: è la promessa su cui corre l'orda.
func _check_shape() -> void:
	LAND.plant_in(SHAPE, NUMBERS.trunk_radius, true)
	_check(SHAPE.has_marks() and SHAPE.has_routes(), "la forma ha segni e strade per l'orda")
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 3
	var liars: int = 0
	var free: int = 0
	for n: int in SAMPLES:
		var p: Vector2 = SHAPE.field.position + Vector2(dice.randf(), dice.randf()) * SHAPE.field.size
		if not SHAPE.blocks(p, false):
			free += 1
			liars += int(not SHAPE.is_free(p, false))
	_check(liars == 0 and free > SAMPLES / 3, "dove i segni dicono libero lo è davvero", "%d punti, %d bugie" % [free, liars])
	var cells: PackedByteArray = SHAPE.routes()
	var wrong: int = 0
	var asked: int = 0
	for n: int in SAMPLES:
		var at: int = SHAPE.route_index(SHAPE.field.position + Vector2(dice.randf(), dice.randf()) * SHAPE.field.size)
		asked += 1
		wrong += int((cells[at] == 0) != SHAPE.is_free(SHAPE.route_point(at), false))
	_check(wrong <= asked / 2000, "le strade dicono il vero al centro di ogni casella", "%d su %d" % [wrong, asked])


func _check_places() -> void:
	var bad: PackedStringArray = PackedStringArray()
	for place: StrongholdData in ZONES.places:
		for spot: Vector2 in [place.center, place.center + place.prize_spot]:
			if not SHAPE.is_free(spot, false):
				bad.append(place.display_name)
	_check(ZONES.places.size() == 7 and bad.is_empty(), "sette luoghi, col centro e il premio dove si arriva", ", ".join(bad))
	var close: PackedStringArray = PackedStringArray()
	for k: int in ZONES.places.size():
		for q: int in range(k + 1, ZONES.places.size()):
			var gap: float = ZONES.places[k].center.distance_to(ZONES.places[q].center) - ZONES.places[k].radius - ZONES.places[q].radius
			if gap < 40.0:
				close.append("%s e %s" % [ZONES.places[k].display_name, ZONES.places[q].display_name])
	_check(close.is_empty(), "i luoghi non si toccano", ", ".join(close))
	var father: StrongholdData = ZONES.places[-1]
	_check(father.after("") == "l'Albero padre" and father.after("a") == "all'Albero padre" and father.after("di") == "dell'Albero padre", "l'Albero padre si dice bene", "%s, %s, %s" % [father.after(""), father.after("a"), father.after("di")])
	_check(ZONES.places[0].after("a") == "alla Quercia folgorata" and ZONES.places[-2].after("a") == "al Cerchio di massi", "e gli altri come prima")


# Ostacoli e quarto che cambia: posti dove si arriva, e pezzi che coprono tutta la notte senza tagliare un luogo.
func _check_quarters() -> void:
	var bad: PackedStringArray = PackedStringArray()
	var near: float = INF
	for place: StrongholdData in ZONES.places:
		for spot: Vector2 in place.obstacle_spots:
			var at: Vector2 = place.center + spot
			if place.depth(at) > -1.0 or not SHAPE.is_free(at, false):
				bad.append(place.display_name)
			near = minf(near, spot.distance_to(place.prize_spot))
			for part: Vector2 in place.trick.spots:
				near = minf(near, spot.distance_to(part))
	_check(bad.is_empty() and near > 3.0 and ZONES.places.all(func(place: StrongholdData) -> bool: return place.obstacle_spots.size() == 2), "due posti per l'ostacolo in ogni luogo, dentro e dove si arriva", "%s, il più vicino a premio e cosa speciale %.1f" % [", ".join(bad), near])
	var parts: Array[ZonesQuarterData] = []
	for area: Rect2 in ZONES.quarter_areas:
		var one: ZonesQuarterData = ZONES.quarter_kinds[0].duplicate()
		one.area = area
		one.edge = ZONES.quarter_edge
		parts.append(one)
	var cut: PackedStringArray = PackedStringArray()
	for place: StrongholdData in ZONES.places:
		for one: ZonesQuarterData in parts:
			var inside: int = range(24).filter(func(n: int) -> bool: return one.has(place.center + place.rim(n * TAU / 24.0))).size()
			if inside > 0 and inside < 24:
				cut.append(place.display_name)
	_check(parts.size() == 4 and cut.is_empty(), "quattro pezzi, nessun luogo a cavallo di due", ", ".join(cut))
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 9
	var wrong: int = 0
	var asked: int = 0
	var beyond: int = 0
	for n: int in SAMPLES:
		var at: Vector2 = ZONES.quarter_edge.grow(30.0).position + Vector2(dice.randf(), dice.randf()) * ZONES.quarter_edge.grow(30.0).size
		if SHAPE.is_free(at, false):
			asked += 1
			wrong += int(parts.filter(func(one: ZonesQuarterData) -> bool: return one.has(at)).size() != 1)
			beyond += int(not ZONES.quarter_edge.has_point(at))
	_check(wrong <= 2 and asked > 3000, "ogni posto dove si cammina sta in un pezzo solo", "%d su %d, oltre il bordo %d" % [wrong, asked, beyond])
	_check(parts.map(func(one: ZonesQuarterData) -> String: return one.side()) == ["a nord-ovest", "a sud-ovest", "a nord-est", "a sud-est"], "e si dice bene da che parte sta", str(parts.map(func(one: ZonesQuarterData) -> String: return one.side())))


func _check_game() -> void:
	var game: Node = await _start(GAME)
	var draw: ZonesDraw = game.get_node("ZonesDraw")
	var horde: Horde = game.get_node("Horde")
	var tamer: Tamer = game.get_node("Tamer")
	_check(horde.map_shape == SHAPE and tamer.map_shape == SHAPE and game.get_node("Squad").map_shape == SHAPE, "orda, domatore e squadra sentono i tronchi")
	var left: PackedStringArray = PackedStringArray()
	for node: Node in game.get_children():
		for field: String in ["terrain", "config", "zones", "arena"]:
			if field in node and node.get(field) is Resource and (node.get(field) as Resource).resource_path in ["res://data/terrain/moor.tres", "res://data/config/zones_spike.tres", "res://data/config/moor_arena.tres"]:
				left.append("%s.%s" % [node.name, field])
	_check(left.is_empty(), "nessun nodo ha ancora i dati della brughiera", ", ".join(left))
	_check(draw.config.middle != Vector2.ZERO and game.get_node("ZonesEntrance").middle == draw.config.middle, "il centro della mappa è quello del Bosco")
	var warm: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	_check(warm.distance_to(ZONES.starts[0]) < 1.0, "si parte dal falò", str(warm))
	_check(game.get_node("DuelGate").back_scene == "res://scenes/wood.tscn", "dal duello si torna qui")
	var wood: ZonesWood = game.get_node("Moor")
	var told: Array = wood.land.sick_materials()[0].get_shader_parameter(&"pools")
	_check(told.size() == wood._pools.size() and told[0] == wood._pools[0] and told[0].z > 0.0, "la terra conosce le pozze da subito")
	var story: ZonesStory = game.get_node("ZonesStory")
	var missing: PackedStringArray = PackedStringArray()
	for place: StrongholdData in ZONES.places:
		if place.landmark >= story.art.free.size() or not story.art.free[place.landmark].resource_path.contains("wood"):
			missing.append(place.display_name)
	_check(missing.is_empty() and story.art.middles.size() == story.art.free.size(), "ogni luogo ha la sua miniatura per la fine della partita", ", ".join(missing))
	_check(ZONES.errand_spots.size() == 30 and Array(ZONES.errand_spots).all(func(at: Vector2) -> bool: return SHAPE.is_free(at, false)), "trenta posti per le attività, tutti dove si arriva")
	var errands: ZonesErrands = game.get_node("ZonesErrands")
	_check(errands.config.errands.size() == 14, "quattordici attività in partita", str(errands.config.errands.size()))
	# Il sorteggio: ostacoli e quarto ci sono sempre, e le regole escono tutte.
	var kinds: Dictionary[int, bool] = {}
	var areas: Dictionary[Rect2, bool] = {}
	var without: int = 0
	var squad: Array[MonsterData] = (game.get_node("SquadSelect") as SquadSelect).roster.monsters
	for n: int in 80:
		var drawn: ZonesConfig = draw.draw("BOS%03d" % n, squad)
		without += int(drawn.quarter == null or not drawn.strongholds.any(func(place: StrongholdData) -> bool: return drawn.quarter.has(place.center)) or drawn.strongholds.any(func(place: StrongholdData) -> bool: return place.obstacle == null))
		if drawn.quarter != null:
			kinds[drawn.quarter.kind] = true
			areas[drawn.quarter.area] = true
	_check(without == 0 and kinds.size() == 4 and areas.size() == 4, "in ogni partita ostacoli e quarto che cambia, con tutte le regole e in tutti i pezzi", "%d senza, %d regole, %d pezzi" % [without, kinds.size(), areas.size()])
	var quarter: ZonesQuarterData = game.get_node("ZonesQuarter").config.quarter
	var materials: Array[ShaderMaterial] = wood._changing()
	_check(quarter != null and materials.size() > 4 and materials.all(func(one: ShaderMaterial) -> bool: return int(one.get_shader_parameter(&"quarter_kind")) == quarter.kind and one.get_shader_parameter(&"quarter_area") == quarter.sides(wood.arena.size)), "terra, piante e alberi sanno qual è il quarto che cambia", str(materials.size()))
	_check(not materials.has(wood.land.tree_material), "l'Albero padre non brucia")
	# La scena dell'evoluzione sa dei tronchi: accanto al primo che ne ha almeno altri tre vicini.
	var scene: EvolutionScene = game.get_node("EvolutionScene")
	var trunks: Array[MapObstacle] = SHAPE.obstacles.filter(func(one: MapObstacle) -> bool: return one.points.size() == 1)
	var known: int = 0
	var near: int = 0
	for trunk: MapObstacle in trunks:
		var beside: Vector2 = trunk.points[0]
		near = trunks.filter(func(one: MapObstacle) -> bool: return one.points[0].distance_to(beside) < 20.0).size()
		known = SightLine.around(beside, 20.0, scene._solids, scene.terrain, scene.map_shape).size()
		if near > 3:
			break
	_check(near > 3 and known >= near and (game.get_node("ZonesEntrance") as ZonesEntrance).map_shape == SHAPE, "chi evolve o sbuca fra gli alberi si guarda da dove nessun tronco lo copre", "%d tronchi lì attorno, ne conosce %d" % [near, known])
	# Chi si tuffa nella bestia da sella, o ne balza fuori, per aria gira attorno ai tronchi: qui il più vicino gli sta sulla strada.
	var squad_node: Squad = game.get_node("Squad")
	trunks.sort_custom(func(a: MapObstacle, b: MapObstacle) -> bool: return a.points[0].distance_to(warm) < b.points[0].distance_to(warm))
	squad_node._offsets[0] = trunks[0].points[0] - squad_node._tamer_pos
	squad_node._fly(0, squad_node.monsters[0], 1.0, 1.0 / 60.0)
	_check(not SHAPE.is_free(trunks[0].points[0], true) and SHAPE.is_free(squad_node._world_positions[0], true), "chi si tuffa nella bestia non passa dentro i tronchi", str(squad_node._world_positions[0]))
	squad_node._leap_lift[0] = 0.0
	# Un ostacolo rotto cambia la terra sua, e quando il posto è libero guarisce.
	game.get_node("ZonesObstacles").debug_break(0, 0)
	for n: int in 90:
		await get_tree().process_frame
	var first: StrongholdData = draw.config.strongholds[0] if not draw.config.strongholds.is_empty() else (game.get_node("ZonesObstacles") as ZonesObstacles).config.strongholds[0]
	var ground: ShaderMaterial = wood.land.grounds()[0]
	var wave: Vector3 = ground.get_shader_parameter(&"arena_wave")
	_check(Vector2(wave.x, wave.y).distance_to(first.obstacle_at()) < 0.1 and wave.z > 10.0 and int(ground.get_shader_parameter(&"arena_pattern")) == first.obstacle.grounds[0].pattern, "rotto un ostacolo, l'onda corre sulla terra del Bosco", str(wave))
	var view: ZonesObstacleView = game.get_node("ZonesObstacleView")
	_check(view.fog_span == wood.fog_span and (game.get_node("ZonesErrandView") as ZonesErrandView).fog_span == wood.fog_span and view.look_of(0).x == 1.0, "ostacoli e attività si vedono da lontano come il resto, e quello rotto è a terra", str(view.look_of(0)))
	game.queue_free()


# La partita coi tre di sempre, già cominciata.
func _start(scene: PackedScene) -> Node:
	var game: Node = scene.instantiate()
	game.get_node("SquadSelect").offers = false
	add_child(game)
	for n: int in 5:
		await get_tree().process_frame
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_Z, KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		for down: bool in [true, false]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = code
			event.keycode = code
			event.pressed = down
			Input.parse_input_event(event)
			await get_tree().process_frame
			await get_tree().process_frame
	return game


# Le foto: il domatore va in ogni posto, l'esercito gli va addosso, la telecamera da più altezze.
func _shoot() -> void:
	RenderingServer.render_loop_enabled = false
	var game: Node = await _start(GAME)
	var tamer: Tamer = game.get_node("Tamer")
	var camera: CameraRig = game.get_node("CameraRig")
	var spots: Dictionary[String, Vector2] = {"fire": ZONES.starts[0], "road": Vector2(-352, -80), "woods": Vector2(-300, 60), "shut": Vector2(-472, 322)}
	for place: StrongholdData in ZONES.places:
		spots[place.resource_path.get_file().get_basename()] = place.center + Vector2(3, 9)
	for k: int in ZONES.lairs.size():
		spots["lair%d" % k] = ZONES.lairs[k] + ZONES.lairs[k].direction_to(ZONES.middle) * 14.0
	# Davanti agli ostacoli di stanotte.
	for place: StrongholdData in game.get_node("ZonesObstacles").config.strongholds:
		if place.obstacle != null:
			spots["ostacolo%d" % place.obstacle.kind] = place.obstacle_at() + Vector2(0.0, 6.5)
	# In mezzo al quarto che cambia, dove c'è spazio.
	var quarter: ZonesQuarterData = game.get_node("ZonesQuarter").config.quarter
	if quarter != null:
		var inside: Array = Array(ZONES.errand_spots).filter(quarter.has)
		inside.sort_custom(func(a: Vector2, b: Vector2) -> bool: return quarter.depth(a) > quarter.depth(b))
		spots["quarter"] = inside[int(_options.get("nth", "0"))]
	if _options.has("at"):
		spots["at"] = Vector2(float(_options["at"].get_slice(",", 0)), float(_options["at"].get_slice(",", 1)))
	if _options.has("clock"):
		game.get_node("RunSystem")._elapsed = float(_options["clock"])
	var war: ZonesWar = game.get_node("ZonesWar")
	var wood: ZonesWood = game.get_node("Moor")
	var only: PackedStringArray = _options["only"].split(",") if _options.has("only") else PackedStringArray(spots.keys())
	for name_: String in only:
		tamer.on_start_drawn(spots[name_])
		if _options.has("freed"):
			for k: int in war.config.strongholds.size():
				wood._reach[k] = float(_options["freed"]) if not _options["freed"].is_empty() else ZonesMoor.WAVE_END
			wood._tell_places()
		if _options.has("moon"):
			game.get_node("ZonesDay").on_moon_changed(true)
		if _options.has("storm"):
			wood.on_storm_moved(spots[name_], 60.0, 1.0)
		if _options.has("turn"):
			camera.on_looked(Vector2(float(_options["turn"]) / camera.free_config.turn_per_pixel, 0))
		if _options.has("reel"):
			await _reel(game, name_)
			continue
		if _options.has("break"):
			for k: int in war.config.strongholds.size():
				if war.config.strongholds[k].depth(spots[name_]) < 0.0:
					game.get_node("ZonesObstacles").debug_break(k, int(_options["break"]))
		for n: int in 60 * 5:
			tamer.on_heal_requested(999.0)
			await get_tree().process_frame
		for tilt: String in _options.get("tilt", "45").split(","):
			camera.on_looked(Vector2(0, -9999))
			camera.on_looked(Vector2(0, (float(tilt) - camera.free_config.tilt_min) / camera.free_config.tilt_per_pixel))
			for n: int in 45:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for n: int in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_options["shots"], name_, tilt])
			RenderingServer.render_loop_enabled = false
			print("%s %s: %d chiamate, %d triangoli" % [name_, tilt, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


# Un filmato: niente livelli in mezzo, nell'incendio si aspetta che il fuoco arrivi, e un ostacolo cade dopo un attimo.
func _reel(game: Node, name_: String) -> void:
	var camera: CameraRig = game.get_node("CameraRig")
	var tamer: Tamer = game.get_node("Tamer")
	var quarter: ZonesQuarter = game.get_node("ZonesQuarter")
	var here: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	(game.get_node("ProgressionSystem") as ProgressionSystem).on_xp_scaled(0.0)
	camera.on_looked(Vector2(0, -9999))
	camera.on_looked(Vector2(float(_options.get("turn", "0")) / camera.free_config.turn_per_pixel, (float(_options.get("tilt", "30")) - camera.free_config.tilt_min) / camera.free_config.tilt_per_pixel))
	for n: int in 30 * 90:
		await get_tree().process_frame
		tamer.on_heal_requested(999.0)
		here = Vector2(tamer.global_position.x, tamer.global_position.z)
		if n > 90 and (quarter.fire() == null or name_ != "quarter" or (quarter.fire().distance_to(here) > 9.0 and quarter.fire().distance_to(here) < 14.0)):
			break
	if _options.has("walk"):
		Input.action_press(&"move_up")
	RenderingServer.render_loop_enabled = true
	for n: int in roundi(float(_options["reel"]) * 30.0):
		if n == 45 and _options.has("break"):
			var places: Array[StrongholdData] = (game.get_node("ZonesObstacles") as ZonesObstacles).config.strongholds
			for k: int in places.size():
				if places[k].depth(here) < 0.0:
					game.get_node("ZonesObstacles").debug_break(k, int(_options["break"]))
		camera.on_looked(Vector2(0.22 / camera.free_config.turn_per_pixel, 0.0))
		tamer.on_heal_requested(999.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [_options["shots"], name_, n], 0.93)
	Input.action_release(&"move_up")
	RenderingServer.render_loop_enabled = false

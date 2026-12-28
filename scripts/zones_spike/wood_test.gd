extends Node
## Prova della notte nel Bosco vecchio (passi N1-N3, docs/superpowers/plans/2026-12-28-notte-nel-bosco.md).
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_wood.tscn -- --quit-at-end
## Con xvfb-run: --shots=<cartella> [--only=fire,father,...] [--clock=S] [--tilt=20,45,70] [--turn=gradi] [--freed]
## [--storm] [--focus] fotografa.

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
		_check_places()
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


# I segni non devono mai dire "libero" dove non lo è: è la promessa su cui corre l'orda.
func _check_shape() -> void:
	LAND.plant_in(SHAPE, NUMBERS.trunk_radius)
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
		if _options.has("storm"):
			wood.on_storm_moved(spots[name_], 60.0, 1.0)
		if _options.has("turn"):
			camera.on_looked(Vector2(float(_options["turn"]) / camera.free_config.turn_per_pixel, 0))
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

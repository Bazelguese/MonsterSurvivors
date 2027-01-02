extends Node
## I frutti dell'attacco base da guardare, nella partita vera e con l'orda che arriva davvero: foto e
## filmato (scenes/tests/test_fruit_tour.tscn). Dopo --: --in=arena|moor, --hour=2 (la notte, nella
## brughiera), --squad=talpa_geode,lumaca_felce,lemure altri tre mostri al posto di furetto, medusa e
## colibrì, e poi
##   --shots=<cartella> --takes=<frutti>,...   una ripresa per gruppo di frutti ("doppianana+uvalanga*",
##                       * = maturo): tre foto ciascuna, subito dopo il colpo. --who=0|1|2 un mostro solo (furetto, medusa,
##                       colibrì; senza = tutti e tre), --tilt=20|45|70 quanto guarda in giù la telecamera
##   --tour              il giro da filmare (--write-movie <file>.avi --fixed-fps 30), col nome scritto.
##                       --half=1|2 metà per volta, --takes= altre riprese ("" = senza frutti). Le righe TAGLIO dicono i fotogrammi buoni
## Vuole lo schermo finto e --fixed-fps.

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/main.tscn", "moor": "res://scenes/moor.tscn"}
const KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_5, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const TOUR: PackedStringArray = ["", "melagranata", "lamponembo", "coccolpo", "trapera", "semelone", "succhiamora", "dominespola", "tamarapido", "corazzucca",
	"languria", "scivolanana", "fiacco_india", "cacaos", "albiscossa", "limalimone", "melamarcia", "ribrezzo", "nocciolo_duro", "inchiodurian",
	"melagranata*+pomodorosso", "semelone*+albiscossa", "lamponembo+coccolpo*", "uvalanga+melamarcia+succhiamora", "ventananas*+trapera+corazzucca"]
## Quanti nemici attorno, a che distanza nascono e quanta vita hanno.
const CROWD: int = 70
const RING: Vector2 = Vector2(9.0, 15.0)
const LIFE: float = 34.0
const TAKE_SECONDS: float = 4.6
## Ogni quanto il domatore cambia verso.
const WALK_SECONDS: float = 1.6
## Le foto: a quanti fotogrammi dal colpo, e quanto è grande il ritaglio attorno a chi attacca.
const MOMENTS: PackedInt32Array = [10, 26, 48]
const CLOSE: Vector2 = Vector2(900.0, 700.0)

var _main: Node
var _squad: Squad
var _horde: Horde
var _tamer: Tamer
var _options: Dictionary[String, String] = {}
var _caption: Label
var _others: Label
## Chi non attacca (con --who).
var _still: PackedInt32Array = PackedInt32Array()
var _held: Dictionary[Key, bool] = {}
var _lots: Dictionary[int, String] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_options[arg.get_slice("=", 0)] = arg.trim_prefix(arg.get_slice("=", 0) + "=")
	_run.call_deferred()


func _run() -> void:
	await _open()
	if _options.has("--tour"):
		await _film()
	elif _options.has("--shots"):
		for take: String in _options.get("--takes", "doppianana").split(","):
			await _shoot(take)
	get_tree().quit()


func _open() -> void:
	seed(7)
	var where: String = _options.get("--in", "arena")
	_main = (load(SCENES[where]) as PackedScene).instantiate()
	if where == "moor":
		(_main.get_node(^"SquadSelect") as ZonesSquadSelect).offers = false
		var draw: ZonesDraw = _main.get_node(^"ZonesDraw") as ZonesDraw
		draw.code = "PROVA2"
		for part: String in ["with_events", "with_storm", "with_quarter", "with_errands"]:
			draw.set(part, false)
	add_child(_main)
	_squad = _main.get_node(^"Squad") as Squad
	_horde = _main.get_node(^"Horde") as Horde
	_tamer = _main.get_node(^"Tamer") as Tamer
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	await SquadKeys.play(self, KEYS)
	await _frames(20)
	var others: PackedStringArray = _options.get("--squad", "").split(",", false)
	for monster: int in others.size():
		_squad.replace_monster(monster, load("res://data/monsters/%s.tres" % others[monster]), 1, null)
	(_main.get_node(^"RunSystem") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if where == "moor":
		(_main.get_node(^"ZonesWar") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	# Niente esperienza: un livello salito aprirebbe le carte a metà di una ripresa.
	for told: String in ["enemies_defeated", "enemies_defeated_by"]:
		for link: Dictionary in _horde.get_signal_connection_list(told):
			_horde.disconnect(told, link["callable"])
	# E nemmeno un'impresa compiuta deve far evolvere qualcuno.
	var growth: Node = _main.get_node(^"EvolutionSystem")
	for teller: Node in [_squad, _horde]:
		for link: Dictionary in teller.get_signal_connection_list("deed_done"):
			if (link["callable"] as Callable).get_object() == growth:
				teller.disconnect("deed_done", link["callable"])
	_horde._count = 0
	if _options.has("--hour"):
		var day: ZonesDay = _main.get_node(^"ZonesDay") as ZonesDay
		day._ahead = day.config.hours[_options["--hour"].to_int()].from + day.config.hour_seconds
	if _options.has("--who"):
		for monster: int in 3:
			if monster != _options["--who"].to_int():
				_still.append(monster)
	var rig: CameraRig = _main.get_node(^"CameraRig") as CameraRig
	rig.on_looked(Vector2(0.0, (_options.get("--tilt", "45").to_float() - rig._look_tilt) / rig.free_config.tilt_per_pixel))
	if not _options.has("--who"):
		_write_captions()
	else:
		_caption = Label.new()
		_others = Label.new()
	await _frames(150)


func _process(_delta: float) -> void:
	if _squad == null or _caption == null:
		return
	_tamer.on_heal_requested(1.0)
	for monster: int in _still:
		_squad._attack_timer[monster] = 1.0
	if _options.has("--tour"):
		_come_in()
	else:
		_stand_still()


# Nel filmato l'orda arriva da ogni parte e si rimpiazza da sola, e il domatore cammina come chi gioca.
func _come_in() -> void:
	_walk()
	if _horde._count < CROWD:
		_horde.spawn(1, 0)
		var i: int = _horde._count - 1
		_horde._pos[i] = _here() + Vector2.from_angle(randf() * TAU) * randf_range(RING.x, RING.y)
		_horde._hp[i] = LIFE


func _walk() -> void:
	var now: float = Engine.get_process_frames() * get_process_delta_time()
	var side: int = int(now / WALK_SECONDS) % 4
	for k: int in 4:
		_hold([KEY_D, KEY_W, KEY_A, KEY_S][k], k == side)


# Nelle foto stanno fermi e distanziati: si vede la forma del colpo.
func _stand_still() -> void:
	# Chi lascia una scia deve camminare.
	if _options.has("--who") and _squad.monsters[_options["--who"].to_int()].base_attack_kind == MonsterData.BaseAttack.TRAIL:
		_walk()
	while _horde._count < CROWD:
		var n: int = _horde._count
		_horde.spawn(1, 0)
		_horde._pos[n] = _center() + Vector2.from_angle(n * 2.4) * (1.6 + 0.95 * sqrt(n))
		_horde._speed[n] = 0.0
		_horde._pin_left[n] = INF
		_horde._hp[n] = LIFE * 100.0


func _hold(code: Key, down: bool) -> void:
	if _held.get(code, false) == down:
		return
	_held[code] = down
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)


# Il centro della folla ferma: chi si fotografa.
func _center() -> Vector2:
	return _squad._world_positions[_options["--who"].to_int()] if _options.has("--who") else _here()


func _here() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# Tutti (o quello di --who) mangiano questi frutti ("" = a digiuno).
func _serve(take: String) -> void:
	var names: PackedStringArray = PackedStringArray()
	var says: String = "Senza frutti"
	for monster: int in 3:
		_squad.set_stage(monster, 0 if take.count("+") < 2 else 1)
		_squad.empty_fruits(monster)
	# Restano solo i colpi di questa ripresa.
	(_main.get_node(^"FruitShots") as FruitShots).clear()
	for one: String in take.split("+", false):
		var fruit: FruitData = load("res://data/fruits/%s.tres" % one.trim_suffix("*"))
		names.append(fruit.display_name + (" maturo" if one.ends_with("*") else ""))
		says = fruit.horde_text
		for monster: int in 3:
			if _still.has(monster):
				continue
			for time: int in 2 if one.ends_with("*") else 1:
				_squad.eat(monster, fruit)
	_caption.text = " + ".join(names) if not names.is_empty() else "Senza frutti"
	if not take.contains("macedonia"):
		_others.text = "i colpi " + says if names.size() == 1 else ("l'attacco base di sempre" if names.is_empty() else "")


func _shoot(take: String) -> void:
	_serve(take)
	var who: int = _options.get("--who", "-1").to_int()
	await _frames(40)
	if who >= 0:
		_squad._attack_timer[who] = 0.0
	for k: int in MOMENTS.size():
		await _frames(MOMENTS[k] - (MOMENTS[k - 1] if k > 0 else 0) - 2)
		RenderingServer.render_loop_enabled = true
		await _frames(2)
		await RenderingServer.frame_post_draw
		var picture: Image = get_viewport().get_texture().get_image()
		if who >= 0:
			# Da vicino, attorno a chi attacca.
			var at: Vector2 = _squad._world_positions[who]
			var seen: Vector2 = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_horde.terrain, at, 0.5))
			var from: Vector2 = (seen - CLOSE * 0.5).clamp(Vector2.ZERO, Vector2(picture.get_size()) - CLOSE)
			picture = picture.get_region(Rect2i(Vector2i(from), Vector2i(CLOSE)))
		picture.save_jpg("%s/%s_%s_%s_%d.jpg" % [_options["--shots"], take.replace("*", "M"), _options.get("--who", "t"), _options.get("--tilt", "45"), k], 0.85)
		RenderingServer.render_loop_enabled = false


func _film() -> void:
	var half: int = _options.get("--half", "0").to_int()
	var takes: PackedStringArray = _options["--takes"].split(",") if _options.has("--takes") else TOUR
	var middle: int = (takes.size() + 1) / 2
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	for k: int in takes.size():
		if half == 0 or (half == 1) == (k < middle):
			_serve(takes[k])
			for n: int in roundi(TAKE_SECONDS * (1.7 if takes[k].contains("macedonia") else 1.0) / get_process_delta_time()):
				await get_tree().process_frame
	print("TAGLIO %d %d" % [from, Engine.get_process_frames()])


# Con la Macedonia: che cosa è uscito a ognuno.
func _on_drawn(monster: int, fruits: Array[FruitData]) -> void:
	_lots[monster] = " e ".join(fruits.map(func(fruit: FruitData) -> String: return fruit.display_name))
	if _lots.values().any(func(lot: String) -> bool: return lot != ""):
		_others.text = "   ·   ".join(range(3).map(func(k: int) -> String: return "%s: %s" % [_squad.monsters[k].name_at(_squad._stage[k]), _lots.get(k, "")]))


func _write_captions() -> void:
	_squad.fruits_drawn.connect(_on_drawn)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_caption = Label.new()
	_others = Label.new()
	for label: Label in [_caption, _others] as Array[Label]:
		layer.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		label.add_theme_constant_override(&"outline_size", 14)
	_caption.add_theme_font_size_override(&"font_size", 52)
	_others.add_theme_font_size_override(&"font_size", 34)
	_caption.offset_top = 120.0
	_others.offset_top = 186.0


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame

extends Node
## La prova dell'hub (scenes/hub.tscn), coi tasti veri: si cammina dalla conca alla cabina, si entra, si
## arriva dappertutto, niente si attraversa, la telecamera non finisce mai dentro qualcosa, si esce.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_hub.tscn -- --quit-at-end
## Con xvfb-run: --shots=<cartella> [--only=nome,nome] fotografa (niente controlli); --tour=1|2|3 un
## pezzo del giro da filmare (--write-movie, --fixed-fps 30).

const DOOR_WAIT: int = 900
const STEP: float = 0.15
## Dove si deve poter arrivare a piedi, dentro: davanti ai banchi, in fondo alla via, attorno alla vasca.
const PLACES: Dictionary[String, Vector2] = {"la portineria": Vector2(-3.0, -3.4), "la sartoria": Vector2(-15.8, -1.6), "la roba vecchia": Vector2(-11.8, -1.6), "la zuppa": Vector2(-10.1, -1.6),
	"lo schedario": Vector2(-6.3, -1.6), "il fondo della via": Vector2(-15.0, 1.0), "le docce": Vector2(6.8, -1.6), "gli armadietti": Vector2(13.7, -1.6), "il ventilatore": Vector2(15.5, 1.0), "il bordo della vasca": Vector2(7.9, 1.0)}
## Le foto: dentro o no, notte, casa di bambole, dove sta, girata, inclinata.
const SHOTS: Dictionary[String, Array] = {
	"conca": [false, false, false, Vector2(0.15, 13.4), 0.0, 12.0], "conca_notte": [false, true, false, Vector2(0.15, 13.4), 0.0, 8.0],
	"passerella": [false, false, false, Vector2(0.0, 5.5), 25.0, 6.0], "conca_sud": [false, false, false, Vector2(0.15, 12.0), 180.0, 10.0],
	"conca_uscita": [false, false, false, Vector2(0.4, 16.5), 180.0, 4.0], "conca_est": [false, false, false, Vector2(10.0, 0.0), -90.0, 8.0],
	"conca_ovest": [false, false, false, Vector2(-9.5, 6.0), -120.0, 14.0], "porta": [false, true, false, Vector2(-0.1, 1.75), 12.0, 4.0],
	"pozzo": [true, false, true, Vector2(0.6, 0.9), 0.0, 23.0], "via": [true, false, true, Vector2(-10.0, 0.4), 0.0, 23.0], "bagni": [true, false, true, Vector2(7.6, 1.4), 0.0, 23.0],
	"passaggio": [true, false, true, Vector2(-4.4, 3.0), 0.0, 23.0], "pozzo_girato": [true, false, true, Vector2(2.0, 2.4), 30.0, 40.0],
	"vicino_su": [true, false, false, Vector2(0.4, 1.6), 0.0, -38.0], "vicino_via": [true, false, false, Vector2(-8.0, 0.3), 90.0, 5.0], "vicino_bagni": [true, false, false, Vector2(7.2, 1.6), -90.0, 8.0],
	"vicino_banco": [true, false, false, Vector2(-11.0, -0.9), 10.0, 5.0], "vicino_muro": [true, false, false, Vector2(-3.0, -3.2), 200.0, 5.0]}

@onready var _hub: HubVisit = $Hub

var _errors: ScriptErrors
var _checks: int = 0
var _wrong: int = 0


func _ready() -> void:
	_errors = ScriptErrors.new()
	OS.add_logger(_errors)
	var folder: String = ""
	var only: PackedStringArray = PackedStringArray()
	var tour: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			folder = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--tour="):
			tour = int(arg.trim_prefix("--tour="))
	if tour > 0:
		await _tour(tour)
	elif folder != "":
		await _photograph(folder, only)
	else:
		await _run()
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _wrong == 0 else 1)


func _run() -> void:
	await _frames(40)
	_check("si arriva nella conca, davanti alla cabina", not _hub.is_inside() and _hub.place().distance_to(_hub.config.basin_start) < 0.01)
	var from: Vector2 = _hub.place()
	await _key(KEY_S, 40)
	_check("S va indietro", _hub.place().y > from.y + 1.0, str(_hub.place()))
	await _key(KEY_W, 500)
	_check("dritto con W si passa la passerella e si arriva alla porta", _hub.is_near_door(), str(_hub.place()))
	_check("e lì si legge cosa fa E", _hub.told().has("entra nella cabina"))
	_check_basin()
	_check_basin_camera()
	await _key(KEY_N, 2)
	_check("N fa notte", _hub._night)
	await _key(KEY_E, 2)
	await _until_through()
	_check("E porta dentro", _hub.is_inside() and _hub._yard != null and _hub._yard.is_free(_hub.place()), str(_hub.place()))
	_check("si parte dalla parte del muro tolto", _hub._camera.doll and not _hub._yard._pieces["2"].visible and not _hub._yard._pieces["aria"].visible)
	_check_reach()
	_check_yard()
	await _check_walk()
	await _key(KEY_V, 2)
	_check("V guarda da vicino, coi muri e i tetti", not _hub._camera.doll and _hub._yard._pieces["2"].visible and _hub._yard._pieces["aria"].visible)
	_check_yard_camera()
	await _key(KEY_V, 2)
	_check("e di nuovo V torna indietro", _hub._camera.doll)
	_hub.put(_hub.config.yard_start, 0.0)
	await _key(KEY_W, 40)
	_check("davanti alla porta arancione si legge come uscire", _hub.told().has("esci nella conca"), str(_hub.place()))
	await _key(KEY_E, 2)
	await _until_through()
	_check("E riporta fuori, davanti alla cabina, ancora di notte", not _hub.is_inside() and _hub._night and _hub._basin._is_free(_hub.place()))
	await _key(KEY_E, 2)
	await _until_through()
	_check("e si può rientrare", _hub.is_inside())
	_check("nessun errore di script in tutta la prova", _errors.count == 0, _errors.told())
	print("HUB: %d controlli, %d sbagliati" % [_checks, _wrong])


# Dalla porta si allarga dappertutto coi passi veri: chi non si raggiunge è chiuso da qualcosa.
func _check_reach() -> void:
	var yard: HubYard = _hub._yard
	var seen: Dictionary[Vector2i, bool] = {}
	var start: Vector2 = _hub.config.yard_start
	var open: Array[Vector2i] = [Vector2i.ZERO]
	seen[Vector2i.ZERO] = true
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + way
			if not seen.has(next) and yard.is_free(start + Vector2(next) * STEP):
				seen[next] = true
				open.append(next)
	for named: String in PLACES:
		var near: bool = seen.keys().any(func(cell: Vector2i) -> bool: return (start + Vector2(cell) * STEP).distance_to(PLACES[named]) < 0.45)
		_check("si arriva a piedi: %s" % named, near)


func _check_yard() -> void:
	var yard: HubYard = _hub._yard
	var stuck: int = 0
	var lost: int = 0
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 3
	var p: Vector2 = _hub.config.yard_start
	for k: int in 20000:
		var way: Vector2 = Vector2.from_angle(floorf(k / 60.0) * 2.4 + dice.randf() * 0.3) * 0.06
		var next: Vector2 = yard.kept(p, p + way)
		lost += 0 if yard.is_free(next) else 1
		stuck += 1 if next.distance_to(p) > 0.5 else 0
		p = next
	_check("ventimila passi a caso dentro: mai in un muro o in una cosa, mai uno scatto", lost == 0 and stuck == 0, "%d fuori, %d scatti" % [lost, stuck])


func _check_basin() -> void:
	var basin: HubBasin = _hub._basin
	var lost: int = 0
	var wet: int = 0
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 5
	var p: Vector2 = _hub.config.basin_start
	for k: int in 20000:
		p = basin.kept(p, p + Vector2.from_angle(floorf(k / 90.0) * 2.4 + dice.randf() * 0.3) * 0.06)
		lost += 0 if basin._is_free(p) else 1
		wet += 1 if HubGround.floor_at(p.x, p.y) < 0.03 else 0
	_check("ventimila passi a caso nella conca: mai nell'acqua né nella roccia", lost == 0 and wet == 0, "%d fuori, %d a bagno" % [lost, wet])


func _check_basin_camera() -> void:
	var bad: int = 0
	var old: Vector2 = _hub.place()
	for at: Vector2 in [Vector2(0.15, 13.4), Vector2(0.0, 5.0), Vector2(-0.1, 1.75), Vector2(-9.5, 5.0), Vector2(9.5, 3.0), Vector2(-10.0, -4.0), Vector2(0.0, 17.0)]:
		for turn: int in range(0, 360, 20):
			for tilt: float in [-25.0, 10.0, 50.0]:
				_hub.put(at, turn)
				bad += 0 if _aimed_open(turn, tilt) else 1
	_hub.put(old, 0.0)
	_check("nella conca la telecamera non entra mai in terreno, roccia o cabina", bad == 0, str(bad))


func _check_yard_camera() -> void:
	var bad: int = 0
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 9
	var tried: int = 0
	while tried < 150:
		var at: Vector2 = Vector2(dice.randf_range(-16.4, 16.4), dice.randf_range(-3.6, 3.6))
		if not _hub._yard.is_free(at):
			continue
		tried += 1
		for turn: int in range(0, 360, 45):
			for tilt: float in [-50.0, 5.0, 50.0]:
				_hub.put(at, turn)
				if not _aimed_open(turn, tilt):
					bad += 1
					print("  telecamera dentro qualcosa: domatore %s, girata %d, inclinata %d, lei %s" % [at, turn, tilt, _hub._camera.global_position])
	_check("dentro, da vicino, la telecamera non entra mai in un muro o in un ballatoio", bad == 0, "%d su %d" % [bad, tried * 24])


func _aimed_open(turn: float, tilt: float) -> bool:
	var camera: HubCamera = _hub._camera
	camera._tilt = tilt
	camera._wanted_tilt = tilt
	camera._turn = turn
	camera._wanted_turn = turn
	camera.follow(_hub._tamer.global_position, 0.0, true)
	return camera.is_open.call(camera.global_position)


# Coi tasti dal pozzo alla via e fino ai bagni, passando dai due varchi.
func _check_walk() -> void:
	_hub.put(Vector2(0.0, 3.0), 0.0)
	await _key(KEY_A, 200)
	_check("con A dal pozzo si entra nella via", _hub.place().x < -6.0, str(_hub.place()))
	_hub.put(Vector2(0.0, 2.9), 0.0)
	await _key(KEY_D, 200)
	_check("con D nei bagni", _hub.place().x > 6.0, str(_hub.place()))


func _until_through() -> void:
	for k: int in DOOR_WAIT:
		await get_tree().process_frame
		if not _hub.is_crossing() and _hub._dark <= 0.0:
			return


func _photograph(folder: String, only: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# Mentre si aspetta non si disegna (serve --fixed-fps; da togliere se arrivano particelle).
	RenderingServer.render_loop_enabled = false
	await _frames(40)
	for named: String in SHOTS:
		if not only.is_empty() and not only.has(named):
			continue
		var how: Array = SHOTS[named]
		if how[0] != _hub.is_inside():
			_hub._pass_door()
			await _until_through()
		_hub._night = how[1]
		if how[0]:
			_hub._doll = how[2]
		else:
			_hub._show_hour()
		_hub._hint_left = 0.0
		_hub.put(how[3], how[4])
		var camera: HubCamera = _hub._camera
		camera._tilt = how[5]
		camera._wanted_tilt = how[5]
		camera._turn = how[4]
		camera._wanted_turn = how[4]
		camera.follow(_hub._tamer.global_position, 0.0, true)
		await _frames(30)
		RenderingServer.render_loop_enabled = true
		await _frames(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(named + ".png"))
		RenderingServer.render_loop_enabled = false
		print("fatto ", named)


# Un giro da filmare, a pezzi che si registrano insieme: 1 la conca fino alla porta, 2 il pozzo e la via,
# 3 da vicino. I tempi sono in secondi.
func _tour(part: int) -> void:
	_hub._hint_left = 0.0
	if part == 1:
		await _wait(1.6)
		await _hold(KEY_W, 3.6)
		await _drag(Vector2(170.0, -20.0), 1.6)
		await _press(KEY_E)
		await _wait(0.5)
		return
	# Il viaggio fin dentro non si guarda: lo schermo è nero, e si taglia.
	_hub._pass_door()
	while _hub.is_crossing() or not _hub.is_inside():
		await get_tree().process_frame
	print("TAGLIO: da qui, secondo %.2f" % (Engine.get_process_frames() / 30.0))
	if part == 2:
		await _wait(1.2)
		await _hold(KEY_S, 1.45)
		await _hold(KEY_A, 2.9)
		await _wait(0.8)
		return
	_hub._doll = false
	_hub.put(Vector2(-7.0, 0.4), 90.0)
	await _hold(KEY_W, 1.5)
	await _drag(Vector2(330.0, 0.0), 1.6)
	_hub.put(Vector2(0.6, 2.4), 0.0)
	await _wait(0.4)
	await _drag(Vector2(120.0, -270.0), 2.6)
	_hub.put(Vector2(6.0, 2.6), -90.0)
	await _hold(KEY_W, 0.5)
	await _drag(Vector2(-150.0, 0.0), 1.4)


func _wait(seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()


func _hold(code: Key, seconds: float) -> void:
	_send(code, true)
	await _wait(seconds)
	_send(code, false)


func _press(code: Key) -> void:
	await _hold(code, 0.05)


func _drag(pixels: Vector2, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_hub._camera.look(pixels * minf(get_process_delta_time(), left) / seconds)
		await get_tree().process_frame
		left -= get_process_delta_time()


func _send(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _key(code: Key, held: int) -> void:
	for down: bool in [true, false]:
		_send(code, down)
		await _frames(held if down else 2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_wrong += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() or right else " (%s)" % detail])

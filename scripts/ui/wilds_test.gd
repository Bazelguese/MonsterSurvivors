extends Node
## La prova della Terra intatta da attraversare (scenes/wilds.tscn, passo T1), coi tasti veri: si parte dal
## falò della Costa, si sale in sella, si passa il varco, si arriva al falò del Bosco e all'affaccio; ci si butta
## contro i bordi da ogni parte; la telecamera non finisce mai sotto terra.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_wilds.tscn -- --quit-at-end
## In due parti da lanciare insieme: --part=1 (il viaggio) e --part=2 (i bordi). Con xvfb-run:
## --shots=<cartella> [--only=nome,nome] fotografa; --tour=1|2|3 un pezzo del giro da filmare
## (--write-movie, --fixed-fps 30).

const COAST_FIRE: Vector2 = Vector2(-540, 660)
const WOODS_FIRE: Vector2 = Vector2(-400, -120)
const GATE: Vector2 = Vector2(-470, 385)
## La strada dal falò della Costa all'affaccio, a pezzi dritti.
const TRIP: PackedVector2Array = [Vector2(-548, 610), Vector2(-528, 536), Vector2(-518, 452), Vector2(-474, 376), Vector2(-484, 320), Vector2(-446, 262), Vector2(-408, 178), Vector2(-404, 40), Vector2(-422, -10), Vector2(-422, -74), Vector2(-404, -112)]
const TO_LOOKOUT: PackedVector2Array = [Vector2(-340, -170), Vector2(-260, -230), Vector2(-188, -282)]
## Le foto: dove si sta, dove guarda la telecamera (gradi, 0 = nord), inclinazione, posto in sella (-1 = a piedi).
const SHOTS: Dictionary[String, Array] = {
	"partenza": [Vector2(-537, 668), 0.0, 24.0, -1], "partenza_bassa": [Vector2(-537, 668), 10.0, 9.0, -1],
	"costa_mare": [Vector2(-560, 790), 160.0, 14.0, 0], "costa_ovest": [Vector2(-700, 640), 40.0, 16.0, 1],
	"costa_alto": [Vector2(-420, 620), 0.0, 45.0, -1], "verso_varco": [Vector2(-482, 455), -5.0, 14.0, 0],
	"varco": [Vector2(-470, 395), 0.0, 20.0, 0], "bosco_primo": [Vector2(-440, 290), -20.0, 16.0, 0],
	"bosco": [Vector2(-398, 120), 0.0, 20.0, 0], "bosco_alto": [Vector2(-398, 100), 30.0, 45.0, -1],
	"bosco_dentro": [Vector2(-330, 180), 60.0, 12.0, 1], "falo_bosco": [Vector2(-396, -112), 20.0, 18.0, -1],
	"padre": [Vector2(-330, 150), -55.0, 7.0, 0], "padre_sotto": [Vector2(-245, 75), -60.0, 16.0, -1],
	"orlo": [Vector2(-130, 60), -80.0, 14.0, -1], "frana": [Vector2(-745, 470), 0.0, 14.0, 0], "canyon": [Vector2(-300, -240), 0.0, 9.0, 0]}

@onready var _wilds: WildsVisit = $Wilds
@onready var _tamer: Tamer = $Wilds/Tamer
@onready var _camera: CameraRig = $Wilds/CameraRig
@onready var _ride: ZonesRide = $Wilds/Ride
@onready var _lookout: WildsLookout = $Wilds/Lookout

var _errors: ScriptErrors
var _checks: int = 0
var _wrong: int = 0
# Il sorvegliante, a ogni fotogramma: fuori posto, occhio sotto terra.
var _outside: int = 0
var _buried: int = 0
var _lowest: float = INF
var _hidden: int = 0
var _behind: float = 0.0
var _watched: int = 0
var _gated: float = INF
# Quante volte si è finiti dritti contro qualcosa.
var _bumps: int = 0


func _ready() -> void:
	_errors = ScriptErrors.new()
	OS.add_logger(_errors)
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if options.has("--shots"):
		await _photograph(options["--shots"], options.get("--only", "").split(",", false))
	elif options.has("--tour"):
		await _tour(int(options["--tour"]))
	else:
		await _frames(30)
		if options.get("--part", "1") == "1":
			await _travel()
		if options.get("--part", "2") == "2":
			await _borders()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
		print("Terra intatta: %d controlli, %d sbagliati." % [_checks, _wrong])
	if options.has("--quit-at-end"):
		get_tree().quit(0 if _wrong == 0 else 1)


# --- I controlli -----------------------------------------------------------------------------

func _travel() -> void:
	_check("si parte dal falò della Costa", _place().distance_to(COAST_FIRE) < 1.0, str(_place()))
	_check("si legge il nome della regione", _wilds.told().has("Costa dei fiori"), str(_wilds.told()))
	_check("e come si sale in sella", str(_wilds.told()).contains("sali in sella"))
	_check("la telecamera guarda più lontano che nella partita", _camera.eye_tilt() < 30.0, "%.0f gradi" % _camera.eye_tilt())
	await _press(&"pick_1")
	await _frames(60)
	_check("con 1 si sale in sella", _ride.mounted() == 0 and not str(_wilds.told()).contains("sali in sella"))
	var started: int = Engine.get_process_frames()
	_behind = 0.0
	for spot: Vector2 in TRIP:
		await _go(spot)
		if spot == TRIP[3]:
			_gated = _place().distance_to(GATE)
	var seconds: float = (Engine.get_process_frames() - started) / 60.0
	_check("si passa dal varco", _gated < 12.0, "a %.0f" % _gated)
	_check("si arriva al falò del Bosco", _place().distance_to(WOODS_FIRE) < 16.0, "a %.0f, in %.0f secondi di sella" % [_place().distance_to(WOODS_FIRE), seconds])
	_check("il viaggio dura il giusto", seconds > 45.0 and seconds < 150.0, "%.0f secondi" % seconds)
	_check("si è nel Bosco, e l'aria è cambiata", _wilds.region() == WildsVisit.Region.WOODS and _wilds.woods() > 0.99, "%.2f" % _wilds.woods())
	for spot: Vector2 in TO_LOOKOUT:
		await _go(spot)
	_stop()
	_check("sull'affaccio, appena arrivati, la telecamera è ancora in mano", not _lookout.is_open())
	await _frames(60)
	_check("fermi lì si apre da sola", _lookout.is_open(), "a %.1f" % _place().distance_to(_wilds.config.lookout_at))
	await _frames(300)
	_check("si abbassa fino a vedere l'orizzonte", _camera.eye_tilt() < 8.0, "%.0f gradi" % _camera.eye_tilt())
	_check("e le scritte dei comandi se ne vanno", _wilds.told().is_empty(), str(_wilds.told()))
	await _frames(1000)
	var turned: float = wrapf(_camera.rotation_degrees.y, -180.0, 180.0)
	_check("gira fino al Dente nero", absf(turned - _bearing(_wilds.config.tooth_at)) < 12.0, "guarda a %.0f, lui è a %.0f" % [turned, _bearing(_wilds.config.tooth_at)])
	var mouse: InputEventMouseMotion = InputEventMouseMotion.new()
	# In pixel della finestra, che senza schermo è piccolissima.
	mouse.relative = Vector2(40, 0) * float(get_window().size.x) / get_viewport().get_visible_rect().size.x
	Input.parse_input_event(mouse)
	await _frames(3)
	_check("toccando il mouse torna alla mano", not _lookout.is_open())
	await _frames(150)
	_check("e resta girata da quella parte, all'altezza di prima", _camera.eye_tilt() > 12.0 and absf(angle_difference(deg_to_rad(_camera.rotation_degrees.y), deg_to_rad(turned))) < 0.4, "%.0f gradi, girata a %.0f" % [_camera.eye_tilt(), _camera.rotation_degrees.y])
	_check("ferma dov'è non si riapre da sola", not _lookout.is_open())
	await _go(Vector2(-205, -270))
	await _go(Vector2(-188, -282))
	_stop()
	await _frames(90)
	var again: bool = _lookout.is_open()
	Input.action_press(&"move_down")
	await _frames(12)
	_stop()
	_check("tornandoci si riapre, e camminando si chiude", again and not _lookout.is_open())
	_tell_watch("in tutto il viaggio")
	_check("poche volte dritti contro un tronco", _bumps <= 6, "%d" % _bumps)
	_check_followers()


func _borders() -> void:
	var shape: MapShape = _wilds.shape
	_check("le due regioni hanno il loro bordo e i tronchi", shape.stop_line().size() > 100 and shape.obstacles.size() > 800, "%d ostacoli" % shape.obstacles.size())
	_check("la scena a cui si torna esiste", ResourceLoader.exists(_wilds.exit_scene))
	await _press(&"pick_1")
	await _frames(60)
	for from: Vector2 in [Vector2(-560, 760), Vector2(-700, 640), Vector2(-250, 640), Vector2(-420, -100), Vector2(-160, 100), Vector2(-250, -200)]:
		for k: int in 5:
			_tamer.on_start_drawn(from)
			_camera.on_released(72.0 * k + 11.0, true)
			Input.action_press(&"move_up")
			await _frames(700)
			_stop()
	_tell_watch("correndo contro ogni bordo")


func _check_followers() -> void:
	_check("in tutto il viaggio nessun mostro resta indietro", _behind < 14.0, "il più lontano a %.0f" % _behind)


func _tell_watch(when: String) -> void:
	_check("il domatore non è mai dove non può, " + when, _outside == 0, "%d volte" % _outside)
	_check("l'occhio non è mai sotto terra, " + when, _buried == 0, "%d volte; al minimo %.2f sopra" % [_buried, _lowest])
	_check("la terra non copre quasi mai il domatore, " + when, _hidden < _watched * 0.02, "%.1f%% del tempo" % (100.0 * _hidden / _watched))
	_outside = 0
	_buried = 0
	_hidden = 0
	_watched = 0
	_lowest = INF


func _process(_delta: float) -> void:
	if not _wilds.shape.is_free(_place(), false):
		_outside += 1
	var eye: Vector3 = _camera.global_position
	var above: float = eye.y - _wilds.shape.height_at(Vector2(eye.x, eye.z))
	_lowest = minf(_lowest, above)
	if above < 0.3:
		_buried += 1
	_watched += 1
	for at: Vector2 in ($Wilds/Squad as Squad)._world_positions:
		_behind = maxf(_behind, at.distance_to(_place()))
	# La terra in mezzo fra l'occhio e il petto di chi si guarda.
	var chest: Vector3 = _tamer.global_position + Vector3(0.0, 1.3, 0.0)
	for k: int in range(1, 12):
		var on: Vector3 = eye.lerp(chest, k / 12.0)
		if _wilds.shape.height_at(Vector2(on.x, on.z)) > on.y:
			_hidden += 1
			break


# --- Guidare ---------------------------------------------------------------------------------

func _place() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _bearing(to: Vector2) -> float:
	var way: Vector2 = to - _place()
	return rad_to_deg(atan2(-way.x, -way.y))


# Va verso un punto tenendo W, girando la telecamera come farebbe la mano.
func _go(to: Vector2, near: float = 5.0) -> void:
	Input.action_press(&"move_up")
	var spent: int = 0
	var before: Vector2 = _place()
	var still: int = 0
	var aside: int = 0
	while _place().distance_to(to) > near and spent < 1500:
		spent += 1
		# Davanti a un tronco ci si gira attorno, come farebbe chiunque.
		still = still + 1 if _place().distance_to(before) < 0.05 else 0
		before = _place()
		if still > 12:
			aside = 45
			still = 0
			_bumps += 1
		aside = maxi(aside - 1, 0)
		var wanted: float = _bearing(to) + (70.0 if aside > 0 else 0.0)
		var off: float = rad_to_deg(angle_difference(deg_to_rad(_camera.rotation_degrees.y), deg_to_rad(wanted)))
		var mouse: Vector2 = Vector2(-clampf(off * 0.06, -3.0, 3.0) / _camera.free_config.turn_per_pixel, 0.0)
		_camera.on_looked(mouse)
		await get_tree().process_frame
	if _place().distance_to(to) > near:
		print("  fermo a ", _place(), " andando a ", to)


func _stop() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(action)


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, good: bool, told: String = "") -> void:
	_checks += 1
	_wrong += 0 if good else 1
	print("[%s] %s%s" % ["si" if good else "NO", what, "" if told == "" else " (%s)" % told])


# --- Foto e filmati --------------------------------------------------------------------------

func _photograph(folder: String, only: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	await _frames(20)
	for name_: String in SHOTS:
		if not only.is_empty() and not only.has(name_):
			continue
		var shot: Array = SHOTS[name_]
		_tamer.on_start_drawn(shot[0])
		_ride.dismount()
		if shot[3] >= 0:
			await _press(StringName("pick_%d" % (shot[3] + 1)))
		_camera.on_released(shot[1], true)
		_camera.on_looked(Vector2(0.0, (shot[2] - 45.0 - 200.0) / _camera.free_config.tilt_per_pixel))
		_camera.on_looked(Vector2(0.0, (shot[2] - _camera.free_config.tilt_min) / _camera.free_config.tilt_per_pixel))
		await _frames(200)
		await _shoot(folder, name_)
	if only.is_empty() or only.has("affaccio"):
		_tamer.on_start_drawn(_wilds.config.lookout_at)
		_camera.on_released(-60.0, true)
		await _frames(2)
		for k: int in 4:
			await _frames(330)
			await _shoot(folder, "affaccio_%d" % k)


func _shoot(folder: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
	RenderingServer.render_loop_enabled = false
	print("foto: ", name_)


# I quattro pezzi del giro: la Costa al galoppo, il varco, il bosco, l'affaccio.
func _tour(which: int) -> void:
	var from: Vector2 = [Vector2(-560, 690), Vector2(-516, 446), Vector2(-416, 206), Vector2(-300, -200)][which - 1]
	var toward: PackedVector2Array = [TRIP.slice(0, 3), TRIP.slice(3, 6), TRIP.slice(7), PackedVector2Array([Vector2(-250, -238), Vector2(-188, -282)])][which - 1]
	_tamer.on_start_drawn(from)
	_camera.on_released(_bearing(toward[0]), true)
	await _frames(20)
	await _press(StringName("pick_%d" % [1, 1, 3, 2][which - 1]))
	await _frames(40)
	for spot: Vector2 in toward:
		await _go(spot)
	_stop()
	await _frames(30 if which < 4 else 720)

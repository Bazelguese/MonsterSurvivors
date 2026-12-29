extends Node
## Prova del domatore in 3D dentro la partita (scenes/tests/test_tamer_game.tscn, passo T2 di
## docs/superpowers/specs/2026-12-26-domatore-3d-design.md): la brughiera vera, coi tasti veri.
## Dopo --: --class=0|1|2 la classe (Specialista, Stratega, Cacciatore), --quit-at-end;
## con lo schermo finto --shots=<cartella> lo fotografa da lontano, nel Focus e in sella, e
## --hour=0|1|2 cambia la luce (Ferro, Ruggine, Notte), --light=0|1|2 quella ai suoi piedi
## (niente, disco come i mostri, lanterna). --tour lo fa correre e cavalcare, da filmare.
## --look=N lo veste nel guardaroba col set N (1-3), --look=mix coi pezzi mescolati. Si lancia con --fixed-fps 60.

const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const HEADS: Array[StringName] = [&"bare", &"hood", &"hat"]
const STEP_FRAMES: int = 40
const LIGHTS: Array[Color] = [Color.WHITE, Color(1.0, 0.78, 0.45, 0.35), Color(1.0, 0.72, 0.34, 0.5)]

@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _squad: Squad = $Main/Squad
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _day: ZonesDay = $Main/ZonesDay
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _time: TimeSystem = $Main/TimeSystem

var _class: int = 0
var _hour: int = 0
var _shots: String = ""
var _light: int = -1
var _look: String = "0"
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
		elif arg.begins_with("--hour="):
			_hour = int(arg.trim_prefix("--hour="))
		elif arg.begins_with("--light="):
			_light = int(arg.trim_prefix("--light="))
		elif arg.begins_with("--look="):
			_look = arg.trim_prefix("--look=")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	# Con lo schermo finto disegnare è lento: si disegna solo quando si fotografa (_shot). Va
	# lanciata con --fixed-fps, e questo si toglie se nel gioco arrivano particelle della scheda.
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	if _look == "mix":
		SquadSelect._look = _wanted()
	elif int(_look) > 0:
		await _key(KEY_G)
		for n: int in int(_look):
			await _key(KEY_D)
		await _key(KEY_ENTER)
	var monsters: int = [3, 4, 2][_class]
	for code: Key in ([CLASS_KEYS[_class], KEY_1, KEY_2, KEY_3, KEY_4] as Array[Key]).slice(0, monsters + 1) + ([KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]):
		await _key(code)
	await _frames(20)
	if _hour > 0:
		_day._ahead = _day.config.hours[_hour].from + _day.config.hour_seconds
	if _light >= 0:
		_tamer._model.set_feet_light(LIGHTS[_light], [0.0, 1.0, 2.4][_light], [0.0, 0.0, 1.0][_light])
	if "--tour" in OS.get_cmdline_user_args():
		await _tour()
		get_tree().quit()
		return
	await _look_checks()
	await _move_checks()
	await _ride_checks()
	await _hurt_checks()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("DOMATORE IN PARTITA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# --tour, da filmare con --write-movie e --fixed-fps 30: corre, dà un ordine, sale in sella e galoppa.
func _tour() -> void:
	RenderingServer.render_loop_enabled = true
	print("TAGLIO %d" % Engine.get_process_frames())
	await _frames(40)
	for step: Array in [[[&"move_down"], 40], [[&"move_right"], 45], [[&"move_up"], 40], [[&"move_left"], 40]]:
		for way: StringName in step[0]:
			Input.action_press(way)
		await _frames(step[1])
		for way: StringName in step[0]:
			Input.action_release(way)
	await _frames(20)
	_tamer.on_technique_launched(0, _squad._techniques[0], _at(), _at(), _at() + Vector2(4.0, 4.0))
	await _frames(45)
	_ride._mount(0)
	Input.action_press(&"move_right")
	await _frames(90)
	Input.action_release(&"move_right")
	await _frames(25)


func _look_checks() -> void:
	var model: TamerModel = _tamer._model
	_check("al posto della capsula c'è il modello", model != null and _tamer.get_node_or_null(^"Body") == null)
	var tamer_class: ClassData = ($Main/SquadSelect as SquadSelect).roster.classes[_class]
	_check("indossa quello che si è scelto, sopra gli abiti della classe", _tamer._look.families == _wanted().families and LookSamples.is_worn(model, _wanted(), tamer_class) and tamer_class.tamer_gear.id == HEADS[_class], "%s, %d triangoli" % [_tamer._look.families, model.triangles()])
	_check("e lo sa anche la fotografia per il duello", ($Main/DuelGate as DuelGate).snapshot().tamer_look == _tamer._look)
	_check("il corpo è quello nuovo, e si disegna", _tamer._body == model.body() and _tamer._body.is_visible_in_tree())
	_check("i piedi sono sul terreno", absf(model.global_position.y - _tamer.terrain.height_at(_at())) < 0.01)
	_check("l'ombra conosce le colline", float(model._shadow.get_shader_parameter(&"terrain_size")) > 0.0)
	await _shot("1_fermo")


func _move_checks() -> void:
	var model: TamerModel = _tamer._model
	for way: StringName in [&"move_up", &"move_right"]:
		var from: Vector2 = _at()
		Input.action_press(way)
		await _frames(STEP_FRAMES)
		var walked: Vector2 = _at() - from
		_check("%s: corre" % way, model.current_movement() == TamerModel.RUN)
		var front: Vector2 = Vector2(sin(model.rotation.y), cos(model.rotation.y))
		_check("%s: guarda dove va" % way, front.dot(walked.normalized()) > 0.98, "%.2f" % front.dot(walked.normalized()))
		if way == &"move_right":
			await _shot("2_corsa")
		Input.action_release(way)
	await _frames(4)
	_check("lasciati i tasti frena", model.current_movement() == TamerModel.STOP)
	await _frames(50)
	_check("e poi sta fermo", model.current_movement() == TamerModel.IDLE)
	_check("la Squadra gli dice quando parte una mossa", _squad.technique_launched.is_connected(_tamer.on_technique_launched))
	_check("e l'All-Out quando parte", ($Main/AllOutSystem as AllOutSystem).gather_requested.is_connected(_tamer.on_all_out_gather_requested))
	_tamer.on_technique_launched(0, _squad._techniques[0], _at(), _at(), _at() + Vector2(6.0, 0.0))
	await _frames(1)
	_check("quando parte una mossa dà l'ordine", model.current_movement() == TamerModel.ORDER)
	await _frames(24)
	_check("e si gira verso il bersaglio", absf(angle_difference(model.rotation.y, PI * 0.5)) < 0.1)
	await _shot("3_ordine")
	# Se riparte, lascia il gesto a metà invece di scivolare.
	Input.action_press(&"move_up")
	await _frames(6)
	_check("se cammina corre, e il gesto lo finisce la parte alta", model.current_movement() == TamerModel.RUN)
	Input.action_release(&"move_up")
	await _frames(20)
	# Nel Focus il suo tempo rallenta con tutto il resto.
	await _key(KEY_SPACE)
	await _frames(60)
	_check("nel Focus rallenta con gli altri", model._sim_speed < 0.5, "%.2f" % model._sim_speed)
	await _shot("4_focus")
	await _key(KEY_SPACE)
	await _frames(90)


func _ride_checks() -> void:
	var model: TamerModel = _tamer._model
	_ride._mount(0)
	Input.action_press(&"move_right")
	await _frames(70)
	_check("in sella sta seduto", model.current_movement() == TamerModel.RIDE and model.is_seated())
	var seat: Vector3 = ($Main/ZonesBard as ZonesBard).bard().seat().origin
	var up: Vector3 = model._model.global_basis.y.normalized()
	var bottom: Vector3 = model.position + up * model.config.seated_hips * model.seated_size()
	_check("poggia sul dorso della bestia", bottom.distance_to(seat) < 0.15, "a %.2f" % bottom.distance_to(seat))
	await _shot("5_sella")
	Input.action_release(&"move_right")
	await _frames(40)
	_check("fermo in sella si raddrizza", model.current_movement() == TamerModel.SADDLED)
	_ride.dismount()
	await _frames(28)
	_check("sceso, torna in piedi e grande com'era", model.current_movement() == TamerModel.IDLE and model.scale.x == 1.0 and model.position == Vector3.ZERO)


func _hurt_checks() -> void:
	var model: TamerModel = _tamer._model
	await _frames(90)
	var bends: int = 0
	var was: StringName = &""
	for k: int in 60:
		if k % 10 == 0:
			_tamer.take_damage(1.0)
		var now: StringName = model.current_movement()
		bends += int(now == TamerModel.HIT and was != now)
		was = now
		await _frames(1)
	_check("colpito di continuo si piega una volta, non sei", bends == 1, "%d" % bends)
	await _frames(60)
	_tamer.on_shoved(Vector2(3.0, 0.0))
	var facing: float = model._facing
	await _frames(8)
	_check("spinto non corre e resta girato com'era", model.current_movement() != TamerModel.RUN and model._facing == facing)
	await _frames(30)
	# Un colpo che lo stende: la partita finisce, lui resta a terra.
	_tamer.on_rescue_changed(-1, 0.0)
	_tamer.take_damage(_tamer.data.max_hp * 5.0)
	await _frames(3)
	_check("senza vita va a terra", _tamer.hp == 0 and model.current_movement() == TamerModel.DOWN, "%d, %s" % [_tamer.hp, model.current_movement()])
	var tall: float = _head_height()
	await _frames(50)
	_check("cede su un ginocchio", _head_height() < tall - 0.3 and _head_height() > 0.6, "%.2f" % _head_height())
	var report: EndScreen = _game.get_node(^"EndScreen") as EndScreen
	_check("la fine della partita lascia vedere la caduta", not report.visible)
	await _shot("6_ginocchio")
	await _frames(70)
	_check("poi è steso, anche se la partita è finita e il tempo è fermo", _head_height() < 0.45 and _time.sim_speed == 0.0, "%.2f" % _head_height())
	await _shot("7_a_terra")
	await _frames(30)
	_check("poi la fine della partita arriva", report.visible)


# --- Attrezzi ------------------------------------------------------------------------------

func _wanted() -> TamerLook:
	return LookSamples.named(_look, ($Main/SquadSelect as SquadSelect).wardrobe)


func _head_height() -> float:
	var bones: Skeleton3D = _tamer._model._skeleton
	return bones.to_global(bones.get_bone_global_pose(bones.find_bone("head")).origin).y - _tamer._model.global_position.y


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _shot(called: String) -> void:
	if _shots.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	RenderingServer.render_loop_enabled = true
	for n: int in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%d%d%s%s_%s.png" % [_shots, _class, _hour, "" if _look == "0" else "_set%s" % _look, "" if _light < 0 else "_%d" % _light, called])
	RenderingServer.render_loop_enabled = false


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])

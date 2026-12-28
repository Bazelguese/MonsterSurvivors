extends Node
## Vetrina della Bardatura, la bestia da sella (passi BD1 e BD2, docs/superpowers/specs/2026-12-28-bardatura-design.md),
## nella brughiera vera, col domatore in groppa. Nella partita non c'è ancora.
## FRECCE corre (dritta prende slancio, come nel gioco); MAIUSC piano, al trotto; C colpita; G gratta; V scuote la
## testa; R il giro automatico. B cosa c'è: insieme, solo lo spirito, solo i finimenti; M lo spirito esce (le frecce
## allora guidano lui) e rientra.
## 1-8 l'elemento che la riempie, 0 quella neutra; Tab lo stadio; P la posa; T il domatore sì o no; O l'ora del giorno;
## Q/E le si gira attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run e --fixed-fps 60, per gli shader);
## -- --shots=<cartella> (--only=giro,pezzi,stadi,gioco,ore, --signs=0,1); -- --tour=1 … 3 un tipo alla volta, e --run=1 … 4
## i movimenti (--sign=N), da registrare con --write-movie; -- --strip=<cartella> --run=N li fotografa.

const BARD: PackedScene = preload("res://scenes/bard_model.tscn")
const TAMER: PackedScene = preload("res://scenes/tamer_model.tscn")
const SIGNS: Array[BardSignData] = [
	preload("res://data/bard/neutral.tres"), preload("res://data/bard/fire.tres"), preload("res://data/bard/water.tres"), preload("res://data/bard/earth.tres"), preload("res://data/bard/nature.tres"),
	preload("res://data/bard/air.tres"), preload("res://data/bard/lightning.tres"), preload("res://data/bard/metal.tres"), preload("res://data/bard/corruption.tres")]
## Movimento e a che punto: in piedi, distesa, raccolta.
const POSES: Array[Array] = [[&"stand", 0.0], [&"gallop", 0.36], [&"gallop", 0.88]]
const RIDE: float = 8.0
const GALLOP: float = 12.0
const TROT: float = 5.5
const MOMENTUM: float = 3.0
## I pezzi del filmato: [secondi, verso in gradi (0 = nord, 90 = est; NAN = ferma), velocità (0 = prende slancio), cosa succede,
## vista: distanza, inclinazione, giro contato da dietro di lei (NAN = resta la vista di prima)].
const RUNS: Array[Array] = [
	[[2.0, NAN, 0.0, "Ferma", [6.6, 10.0, 118.0]], [2.6, NAN, 0.0, "paw", [5.6, 9.0, 128.0]], [2.0, NAN, 0.0, "shake", [5.0, 10.0, 150.0]],
		[2.2, 250.0, 5.5, "Trotto", [6.6, 9.0, 90.0]], [2.4, 250.0, 8.0, "Galoppo", [6.8, 9.0, 90.0]], [2.8, 250.0, 12.0, "Slancio pieno", [7.2, 9.0, 90.0]], [1.8, NAN, 0.0, "Frena", [6.6, 9.0, 90.0]]],
	[[1.0, 0.0, 8.0, "Da dietro, come giocando", [11.0, 38.0, 0.0]], [2.2, 0.0, 0.0, "", [11.0, 38.0, 0.0]], [1.0, 45.0, 12.0, "Curve", []], [0.9, 0.0, 12.0, "", []], [0.9, -45.0, 12.0, "", []], [0.9, 0.0, 12.0, "", []],
		[1.1, 90.0, 12.0, "", []], [1.1, 0.0, 12.0, "", []], [1.3, 180.0, 12.0, "Dietrofront", []], [1.2, 0.0, 12.0, "", []], [1.4, NAN, 0.0, "Frena", []]],
	[[2.2, 0.0, 12.0, "Di fronte", [7.0, 12.0, 160.0]], [1.2, 0.0, 12.0, "Colpita in corsa", [7.0, 12.0, 150.0]], [1.2, NAN, 0.0, "Frena", [6.6, 12.0, 145.0]], [1.8, NAN, 0.0, "hit", [6.2, 12.0, 135.0]],
		[2.6, 200.0, 12.0, "In salita e in discesa", [8.0, 12.0, 70.0]], [2.6, 290.0, 12.0, "", [8.0, 12.0, 70.0]], [1.4, NAN, 0.0, "Frena", [7.0, 12.0, 100.0]]]]
const MOST: int = 7500
const TURN_SPEED: float = 80.0
const FOV: float = 36.0
## Le viste: distanza, inclinazione, giro (0 = da dietro), a che altezza guarda.
const FIRST: Vector4 = Vector4(6.4, 14.0, 128.0, 1.15)
const PLAY: Vector4 = Vector4(15.0, 45.0, 0.0, 0.9)

@onready var _game: Node = $Main
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _day: ZonesDay = $Main/ZonesDay

var _bard: BardModel
var _tamer: TamerModel
var _camera: Camera3D
var _help: Label
var _on: int = 0
var _stage: int = 2
var _pose: int = 1
var _hour: int = 0
var _view: Vector4 = FIRST
var _automatic: bool = false
var _spot: Vector3
var _terrain: TerrainData
var _holder: Node3D
var _drives: bool = false
var _slant: float = 0.0
var _way: Vector2 = Vector2.UP
## 0 insieme, 1 solo lo spirito, 2 solo i finimenti.
var _parts: int = 0
## Lo spirito uscito dai finimenti, dove sta, e se sta tornando.
var _out: BardModel
var _out_spot: Vector3
var _returns: bool = false
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: int in [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code as Key)
	await _frames(12)
	_empty_stage()
	_build()
	await _frames(3)
	RenderingServer.render_loop_enabled = true
	for option: String in OS.get_cmdline_user_args():
		if option == "--check":
			_check_all()
		elif option.begins_with("--shots="):
			_take_shots(option.get_slice("=", 1))
		elif option.begins_with("--tour="):
			_tour(int(option.get_slice("=", 1)))
		elif option.begins_with("--run="):
			_film(int(option.get_slice("=", 1)))


# Della partita resta il luogo: niente squadra, orda, schermata e telecamera sua.
func _empty_stage() -> void:
	_spot = ($Main/Tamer as Node3D).global_position
	for node: Node in _game.get_children():
		if node is CanvasLayer:
			(node as CanvasLayer).visible = "2d" in String(node.name).to_lower()
		if node != _day and not node.name in [&"Moor", &"ZonesMoor", &"Arena"]:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	for path: NodePath in [^"Tamer", ^"Squad", ^"Horde", ^"MonsterBars"] as Array[NodePath]:
		if _game.has_node(path) and _game.get_node(path) is Node3D:
			(_game.get_node(path) as Node3D).visible = false
	# Anche la pioggia del temporale, che sta più sotto.
	for layer: Node in _game.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = "2d" in String(layer.name).to_lower()
	# Nei filmati di fianco ne serve di più; in quello da dietro resta il campo com'è nel gioco.
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var clear: float = 90.0 if "--run=1" in options or "--run=3" in options or "--run=4" in options else 4.0
	for plants: Node in _game.find_children("*", "MultiMeshInstance3D", true, false):
		var many: MultiMesh = (plants as MultiMeshInstance3D).multimesh
		if many == null or many.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		# I ciuffi attorno coprirebbero le zampe.
		for i: int in many.instance_count:
			var place: Transform3D = many.get_instance_transform(i)
			if Vector2(place.origin.x - _spot.x, place.origin.z - _spot.z).length() < clear:
				many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place.origin + Vector3.DOWN * 5.0))


func _build() -> void:
	_terrain = ($Main/Tamer as Tamer).terrain
	_bard = BARD.instantiate() as BardModel
	add_child(_bard)
	_bard.global_position = _spot
	# Guarda a nord, come chi va avanti con W.
	_bard.face_now(Vector2.UP)
	_bard.set_terrain(_terrain)
	_tamer = TAMER.instantiate() as TamerModel
	var config: TamerModelConfig = (_bard.config.light as TamerModelConfig).duplicate() as TamerModelConfig
	config.seated_size = _bard.config.rider_size
	_tamer.config = config
	# La sella si conta da dove sta chi la porta.
	_holder = Node3D.new()
	add_child(_holder)
	_holder.global_position = _spot
	_holder.add_child(_tamer)
	_tamer.set_terrain(_terrain)
	_camera = Camera3D.new()
	_camera.fov = FOV
	add_child(_camera)
	_camera.make_current()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_help = Label.new()
	_help.position = Vector2(28.0, 20.0)
	_help.add_theme_font_size_override(&"font_size", 24)
	_help.add_theme_constant_override(&"outline_size", 8)
	_help.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_help)
	_show()
	_look()


func _show() -> void:
	_bard.wear(SIGNS[_on], _stage)
	_bard.pose(POSES[_pose][0] if _pose > 0 else _bard.motion().still, POSES[_pose][1])
	_drives = false
	_bard.on_momentum_changed(0.0 if _pose == 0 else 1.0)
	# Il domatore galoppa se lei galoppa.
	var ahead: Vector3 = _bard.global_basis.z.normalized()
	_tamer.on_moved(Vector2(ahead.x, ahead.z) * (0.0 if _pose == 0 else 12.0))
	_seat()
	_say()


func _say() -> void:
	_help.text = "%s   stadio %d   posa: %s\n1-8 elemento   0 neutra   Tab stadio   P posa   T domatore   O ora   Q/E gira   W/S vicino   Z/X alto   H scritte\nFRECCE corri   MAIUSC piano   C colpita   G gratta   V scuote la testa   R giro automatico\nB insieme, spirito, finimenti   M lo spirito esce e rientra" % [
		SIGNS[_on].title, _stage + 1, "in moto" if _drives else ["ferma", "distesa", "raccolta"][_pose]]


func _seat() -> void:
	_tamer.on_seat_changed(_bard.seat(), 1.0)
	_tamer.ride_along(_bard.rider_beat())


func _process(delta: float) -> void:
	if _bard == null:
		return
	if not _automatic:
		_view.z += (_held(KEY_E) - _held(KEY_Q)) * TURN_SPEED * delta
		_view.x = clampf(_view.x * (1.0 + (_held(KEY_S) - _held(KEY_W)) * delta), 2.0, 30.0)
		_view.y = clampf(_view.y + (_held(KEY_Z) - _held(KEY_X)) * 40.0 * delta, -4.0, 75.0)
		_drive(delta)
	_seat()
	_look()


## Lo spirito esce: da qui le frecce guidano lui.
func _let_out() -> void:
	_bard.move_again()
	_out = _bard.let_out()
	_out_spot = _spot
	_returns = false


func _send_out(velocity: Vector2, delta: float) -> void:
	_out_spot = TerrainData.ground(_terrain, Vector2(_out_spot.x, _out_spot.z) + velocity * delta)
	_out.global_position = _out_spot
	_out.on_moved(velocity)


## Torna di corsa ai finimenti, e quando è lì ci rientra. Vero = è dentro.
func _come_back(delta: float) -> bool:
	var gap: Vector2 = Vector2(_spot.x - _out_spot.x, _spot.z - _out_spot.z)
	if gap.length() > RIDE * delta:
		_send_out(gap.normalized() * minf(RIDE, gap.length() * 3.0 + 1.0), delta)
		return false
	_bard.take_in(_out)
	_out = null
	_returns = false
	return true


# Le frecce, come WASD nel gioco: il verso è quello dello schermo, e correndo dritti cresce lo slancio.
func _drive(delta: float) -> void:
	var keys: Vector2 = Vector2(_held(KEY_RIGHT) - _held(KEY_LEFT), _held(KEY_DOWN) - _held(KEY_UP))
	if _returns:
		_come_back(delta)
		return
	if keys == Vector2.ZERO:
		if _out != null:
			_send_out(Vector2.ZERO, delta)
		elif _drives:
			_slant = 0.0
			_move(Vector2.ZERO, delta)
		return
	if not _drives:
		_drives = true
		_say()
	var way: Vector2 = keys.normalized().rotated(-deg_to_rad(_view.z))
	_slant = 0.0 if _way.dot(way) < -0.2 else minf(_slant + delta / MOMENTUM, 1.0)
	_way = way
	var velocity: Vector2 = way * (TROT if Input.is_physical_key_pressed(KEY_SHIFT) else lerpf(RIDE, GALLOP, _slant))
	if _out != null:
		_send_out(velocity, delta)
	else:
		_move(velocity, delta)


func _move(velocity: Vector2, delta: float) -> void:
	var at: Vector2 = Vector2(_spot.x, _spot.z) + velocity * delta
	_spot = TerrainData.ground(_terrain, at)
	_bard.global_position = _spot
	_holder.global_position = _spot
	_bard.on_moved(velocity)
	_bard.on_momentum_changed(_slant)
	_tamer.on_moved(velocity)


func _look() -> void:
	var tilt: float = deg_to_rad(_view.y)
	var turn: float = deg_to_rad(_view.z)
	var at: Vector3 = (_out_spot if _out != null and not _automatic else _spot) + Vector3.UP * _view.w
	_camera.global_position = at + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * _view.x
	_camera.look_at(at)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if _bard == null or _automatic or key == null or not key.pressed or key.echo:
		return
	var code: Key = key.physical_keycode
	if code >= KEY_0 and code <= KEY_8:
		_on = code - KEY_0
	elif code == KEY_TAB:
		_stage = (_stage + 1) % 3
	elif code == KEY_P:
		_pose = (_pose + 1) % POSES.size()
	elif code == KEY_T:
		_tamer.visible = not _tamer.visible
	elif code == KEY_O:
		_set_hour((_hour + 1) % 3)
	elif code in [KEY_C, KEY_G, KEY_V]:
		_bard.move_again()
		_drives = true
		if code == KEY_C:
			_bard.on_hit()
		elif _bard.motion().state() != BardMotion.RUN:
			_bard.motion().play(BardMotion.PAW if code == KEY_G else BardMotion.SHAKE, 0.2)
		_say()
		return
	elif code == KEY_B and _out == null:
		_parts = (_parts + 1) % 3
		_bard.carry(_parts != 2, _parts != 1)
		_bard.move_again()
		_drives = true
		return
	elif code == KEY_M:
		if _out != null:
			_returns = true
		elif _parts == 0:
			_let_out()
		return
	elif code == KEY_R:
		_film(1)
		return
	elif code == KEY_H:
		_help.visible = not _help.visible
	else:
		return
	_show()


func _set_hour(hour: int) -> void:
	_hour = hour
	var config: ZonesConfig = _day.config
	_day._ahead = 0.0 if hour == 0 else config.hours[hour].from + config.hour_seconds


# --- Le prove ------------------------------------------------------------------------------------

func _check_all() -> void:
	_automatic = true
	# Qui si guardano numeri: si disegna solo quando servono i colori.
	RenderingServer.render_loop_enabled = false
	for k: int in SIGNS.size():
		_on = k
		var tails: PackedFloat32Array = PackedFloat32Array()
		for stage: int in 3:
			_stage = stage
			_show()
			await _frames(1)
			tails.append(_bard.tail_length())
		var title: String = SIGNS[k].title
		_check("%s: un segno solo addosso, e il conto dei triangoli" % title, _bard.signs_worn() == 1 and _bard.triangles() <= MOST, "%d" % _bard.triangles())
		_check("%s: cresce con lo stadio" % title, tails[0] < tails[1] - 0.05 and tails[1] < tails[2] - 0.05, "%.2f %.2f %.2f" % [tails[0], tails[1], tails[2]])
		_check("%s: è l'elemento giusto" % title, SIGNS[k].light.size() == 5 and (SIGNS[k].element == null if k == 0 else SIGNS[k].element != null and SIGNS[k].element.display_name == title))
	# Il domatore sta sulla sella e guarda dove guarda lei, da ogni parte e in ogni posa.
	var off: float = 0.0
	var turned: float = 0.0
	for pose: int in POSES.size():
		_pose = pose
		for way: int in 8:
			_bard.face_now(Vector2.DOWN.rotated(-TAU * way / 8.0))
			_show()
			await _frames(22)
			var seat: Transform3D = _bard.seat()
			var bottom: Vector3 = _tamer.position + _tamer._model.global_basis.y.normalized() * _tamer.config.seated_hips * _tamer.config.seated_size
			off = maxf(off, bottom.distance_to(seat.origin))
			turned = maxf(turned, absf(rad_to_deg(angle_difference(_tamer.rotation.y, _bard.rotation.y))))
	# Ogni elemento del gioco ha il suo segno, e uno solo.
	var elements: int = 0
	for file: String in DirAccess.get_files_at("res://data/types"):
		var kind: TypeData = load("res://data/types/" + file.trim_suffix(".remap")) as TypeData
		if kind != null:
			elements += 1
			_check("un segno solo per %s" % kind.display_name, SIGNS.filter(func(one: BardSignData) -> bool: return one.element == kind).size() == 1)
	_check("e non ce n'è di troppo", elements == SIGNS.size() - 1, "%d elementi" % elements)
	_check("il domatore sta sulla sella", off < 0.08, "al più a %.3f" % off)
	_check("e guarda dove guarda lei", turned < 1.0, "%.1f gradi" % turned)
	_bard.face_now(Vector2.UP)
	await _check_moves()
	await _check_keys()
	_check_parts()
	RenderingServer.render_loop_enabled = true
	# La luce si muove col tempo del gioco, e in Focus si ferma con lui.
	_bard.on_sim_speed_changed(0.0)
	await _frames(2)
	var stopped: float = _bard._seconds
	await _frames(10)
	_check("a gioco fermo la luce sta ferma", _bard._seconds == stopped)
	_bard.on_sim_speed_changed(1.0)
	await _check_light()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("BARDATURA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# I movimenti, un passo alla volta e senza aspettare i fotogrammi: qui conta solo dove stanno le ossa.
func _check_moves() -> void:
	const STEP: float = 1.0 / 60.0
	var start: Vector3 = _spot
	_bard.set_process(false)
	_tamer.set_process(false)
	var flat: TerrainData = _terrain
	_terrain = null
	_spot = Vector3(_spot.x, 0.0, _spot.z)
	_bard.set_terrain(null)
	for speed: float in [5.5, 8.0, 10.0, 12.0, 14.0]:
		_bard.face_now(Vector2.UP)
		_bard.pose(BardMotion.STAND)
		var slip: float = 0.0
		var under: float = 0.0
		var on: int = 0
		# Quattro fotogrammi di fila a terra: si misura quello in mezzo, non quando tocca o si stacca.
		var past: Array[Array] = []
		for f: int in 150:
			_step_all(Vector2.UP * speed, STEP)
			var now: Array[Vector3] = _toes()
			if f > 40:
				for k: int in 4:
					under = minf(under, minf(now[k].y, now[k + 4].y))
					if now[k].y < 0.012 and past.all(func(old: Array) -> bool: return old[k].y < 0.012):
						on += 1
						slip = maxf(slip, Vector2(past[2][k].x - past[1][k].x, past[2][k].z - past[1][k].z).length() / (speed * STEP))
			past.append(now)
			if past.size() > 3:
				past.pop_front()
		_check("a %.1f gli zoccoli a terra non pattinano" % speed, slip < 0.22 and on > 40, "al più il %d%% della strada, %d appoggi" % [roundi(slip * 100.0), on])
		_check("a %.1f e non vanno sotto terra" % speed, under > -0.03, "%.3f" % under)
	# Un giro con curve, dietrofront, colpi e frenate: il domatore resta in sella, lei guarda dove va.
	_terrain = flat
	_spot = start
	_bard.set_terrain(flat)
	_bard.face_now(Vector2.UP)
	var off: float = 0.0
	var late: float = 0.0
	var low: float = INF
	var tilt: float = 0.0
	for part: Array in [[Vector2.UP, 40], [Vector2(1, -1), 40], [Vector2.DOWN, 50], [Vector2.LEFT, 40], [Vector2.ZERO, 70], [Vector2.RIGHT, 50], [Vector2.UP, 40]]:
		var velocity: Vector2 = (part[0] as Vector2).normalized() * GALLOP
		for f: int in int(part[1]):
			if f == 20:
				_bard.on_hit()
			_step_all(velocity, STEP)
			var seat: Transform3D = _bard.seat()
			off = maxf(off, (_tamer.position + _tamer._model.global_basis.y.normalized() * _tamer.config.seated_hips * _tamer.config.seated_size).distance_to(seat.origin))
			tilt = maxf(tilt, rad_to_deg(seat.basis.y.angle_to(Vector3.UP)))
			for toe: Vector3 in _toes():
				low = minf(low, toe.y - TerrainData.height(_terrain, Vector2(toe.x, toe.z)))
			if f > 32 and velocity != Vector2.ZERO:
				late = maxf(late, absf(rad_to_deg(angle_difference(_bard.rotation.y, atan2(velocity.x, velocity.y)))))
	_check("in corsa, in curva e frenando il domatore resta in sella", off < 0.09, "al più a %.3f" % off)
	_check("in mezzo secondo guarda dove va, anche facendo dietrofront", late < 2.0, "%.1f gradi" % late)
	_check("sulle colline e in curva gli zoccoli non affondano", low > -0.16, "%.3f" % low)
	_check("la sella non si ribalta mai", tilt < 34.0, "%.0f gradi" % tilt)
	# Che cosa fa, e quando.
	for f: int in 40:
		_step_all(Vector2.UP * RIDE, STEP)
	_check("correndo è al passo giusto", _bard.motion().state() == BardMotion.RUN)
	_bard.on_hit()
	_step_all(Vector2.UP * RIDE, STEP)
	_check("colpita in corsa non si ferma", _bard.motion().state() == BardMotion.RUN)
	_step_all(Vector2.ZERO, STEP)
	_check("fermandosi punta le zampe", _bard.motion().state() == BardMotion.BRAKE)
	for f: int in 70:
		_step_all(Vector2.ZERO, STEP)
	_check("poi sta ferma", _bard.motion().state() == BardMotion.STAND)
	_bard.on_hit()
	_step_all(Vector2.ZERO, STEP)
	_check("colpita da ferma fa lo scarto", _bard.motion().state() == BardMotion.SHY)
	for f: int in 60:
		_step_all(Vector2.ZERO, STEP)
	_check("e torna ferma", _bard.motion().state() == BardMotion.STAND)
	var gestures: Dictionary[StringName, bool] = {}
	for f: int in 60 * 60:
		_step_all(Vector2.ZERO, STEP)
		gestures[_bard.motion().state()] = true
	_check("da ferma ogni tanto gratta e scuote la testa", gestures.has(BardMotion.PAW) or gestures.has(BardMotion.SHAKE), str(gestures.keys()))
	_spot = start
	_bard.global_position = _spot
	_holder.global_position = _spot
	_bard.face_now(Vector2.UP)
	_bard.set_process(true)
	_tamer.set_process(true)


# I tasti veri: freccia tenuta premuta, lasciata, e un gesto.
func _check_keys() -> void:
	_automatic = false
	var from: Vector3 = _spot
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_UP
	event.keycode = KEY_UP
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(60)
	_check("con la freccia corre in avanti", _bard.motion().state() == BardMotion.RUN and _spot.distance_to(from) > 5.0, "%.1f unità in un secondo" % _spot.distance_to(from))
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(3)
	_check("lasciandola frena", _bard.motion().state() == BardMotion.BRAKE)
	await _frames(80)
	await _key(KEY_G)
	_check("con G gratta il terreno", _bard.motion().state() == BardMotion.PAW)
	_automatic = true
	_spot = from
	_bard.global_position = _spot
	_holder.global_position = _spot


# Lo spirito e i finimenti: ognuno sta da solo, insieme sono una cosa sola, e si separano senza scatti.
func _check_parts() -> void:
	const STEP: float = 1.0 / 60.0
	for scene: PackedScene in [_bard.armor_scene, _bard.spirit_scene] as Array[PackedScene]:
		var alone: Node = scene.instantiate()
		var player: AnimationPlayer = alone.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		_check("%s: è un modello a sé, con scheletro e movimenti" % scene.resource_path.get_file(), alone.find_children("*", "Skeleton3D", true, false).size() == 1 and player.get_animation_list().size() == 9, "%d movimenti" % player.get_animation_list().size())
		alone.free()
	_bard.set_process(false)
	_tamer.set_process(false)
	var whole: int = _bard.triangles()
	_bard.carry(true, false, true)
	var spirit: int = _bard.triangles()
	_bard.carry(false, true, true)
	var armor: int = _bard.triangles()
	_check("insieme sono la somma dei due", spirit > 1500 and armor > 3000 and spirit + armor == whole, "%d + %d = %d" % [spirit, armor, whole])
	_check("i finimenti vuoti sono spenti, e a testa bassa", _bard._kindled == 0.0 and _bard.motion().still == BardMotion.HOLLOW)
	_bard.carry(true, true, true)
	for f: int in 45:
		_step_all(Vector2.UP * GALLOP, STEP)
	# Esce in corsa: nello stesso istante i due sono nella stessa posa.
	_let_out()
	_out.set_process(false)
	var apart: float = 0.0
	for bone: int in _bard._skeleton.get_bone_count():
		apart = maxf(apart, (_bard._skeleton.global_transform * _bard._skeleton.get_bone_global_pose(bone)).origin.distance_to((_out._skeleton.global_transform * _out._skeleton.get_bone_global_pose(bone)).origin))
	_check("quando lo spirito esce parte dalla stessa posa", apart < 0.002, "%.4f" % apart)
	_check("lui è solo luce, e lì resta solo ferro", not _out.has_armor and _out.has_spirit and _bard.has_armor and not _bard.has_spirit)
	var from: Vector3 = _spot
	for f: int in 120:
		_step_all(Vector2.ZERO, STEP)
		_send_out(Vector2.RIGHT * RIDE, STEP)
		_out._process(STEP)
	_check("lui corre via e i finimenti restano lì, spenti", _spot == from and _out_spot.distance_to(from) > 12.0 and _bard._kindled == 0.0 and _bard.motion().state() == BardMotion.HOLLOW and _out.motion().state() == BardMotion.RUN)
	var steps: int = 0
	var inside: bool = false
	while not inside and steps < 600:
		_step_all(Vector2.ZERO, STEP)
		inside = _come_back(STEP)
		if not inside:
			_out._process(STEP)
		steps += 1
	for f: int in 60:
		_step_all(Vector2.ZERO, STEP)
	_check("torna, rientra e si riaccendono", inside and _bard.has_spirit and _bard._kindled == 1.0 and _bard.motion().state() == BardMotion.STAND and _bard.triangles() == whole, "%.1f secondi" % (steps * STEP))
	_bard.set_process(true)
	_tamer.set_process(true)


func _step_all(velocity: Vector2, step: float) -> void:
	_move(velocity, step)
	_bard._process(step)
	_seat()
	_tamer._process(step)


# Le quattro punte degli zoccoli e poi i quattro tacchi, nel mondo.
func _toes() -> Array[Vector3]:
	var toes: Array[Vector3] = []
	var heels: Array[Vector3] = []
	var bones: Skeleton3D = _bard._skeleton
	for id: String in ["FLh", "FRh", "BLh", "BRh"]:
		var bone: int = bones.find_bone(id)
		var rest: Vector3 = bones.get_bone_global_rest(bone).origin
		var at: Transform3D = bones.global_transform * bones.get_bone_global_pose(bone)
		toes.append(at * Vector3(0.0, -rest.y, 0.215 if id[0] == "F" else 0.188))
		heels.append(at * Vector3(0.0, -rest.y, -0.045 if id[0] == "F" else -0.028))
	return toes + heels


# Con lo schermo: ogni elemento ha davvero il suo colore, visto da dietro e dall'alto come giocando.
func _check_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_view = Vector4(7.0, 40.0, 0.0, 1.0)
	_tamer.visible = false
	_pose = 0
	_stage = 2
	var hues: Array[Color] = []
	for k: int in SIGNS.size():
		_on = k
		_show()
		await _frames(2)
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		var sum: Vector3 = Vector3.ZERO
		var count: int = 0
		var size: Vector2i = image.get_size()
		for y: int in range(size.y / 4, size.y * 3 / 4, 3):
			for x: int in range(size.x * 2 / 5, size.x * 3 / 5, 3):
				var c: Color = image.get_pixel(x, y)
				if c.v > 0.5:
					sum += Vector3(c.r, c.g, c.b)
					count += 1
		var mean: Color = Color(sum.x, sum.y, sum.z) / maxf(count, 1.0)
		hues.append(mean)
		_check("%s: da dietro si vede acceso" % SIGNS[k].title, count > 250, "%d punti" % count)
	var closest: float = INF
	var pair: String = ""
	for a: int in hues.size():
		for b: int in range(a + 1, hues.size()):
			var gap: float = Vector3(hues[a].r - hues[b].r, hues[a].g - hues[b].g, hues[a].b - hues[b].b).length()
			if gap < closest:
				closest = gap
				pair = "%s e %s" % [SIGNS[a].title, SIGNS[b].title]
	_check("nessuna coppia ha lo stesso colore", closest > 0.12, "%.2f fra %s" % [closest, pair])


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])


# --- Foto e giro -----------------------------------------------------------------------------------

func _take_shots(folder: String) -> void:
	_automatic = true
	_help.visible = false
	var only: PackedStringArray = PackedStringArray()
	var signs: PackedInt32Array = PackedInt32Array(range(SIGNS.size()))
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			only = option.get_slice("=", 1).split(",")
		elif option.begins_with("--signs="):
			signs = PackedInt32Array(Array(option.get_slice("=", 1).split(",")).map(func(q: String) -> int: return int(q)))
	DirAccess.make_dir_recursive_absolute(folder)
	for k: int in signs:
		_on = k
		var id: String = SIGNS[k].resource_path.get_file().get_basename()
		if only.is_empty() or "giro" in only:
			_pose = 1
			_stage = 2
			for turn: int in [128, 90, 0, 40, 180]:
				await _photo("%s/giro_%s_%d.png" % [folder, id, turn], Vector4(6.4, 14.0 if turn > 45 else 32.0, turn, 1.15))
			_pose = 0
			await _photo("%s/giro_%s_ferma.png" % [folder, id], FIRST)
		if "pezzi" in only:
			_stage = 2
			_tamer.visible = false
			for part: int in 3:
				_bard.carry(part != 2, part != 1, true)
				for pose: int in 2:
					_pose = pose
					await _photo("%s/pezzi_%s_%d_%d.png" % [folder, id, part, pose], Vector4(6.0, 12.0, 128.0 if pose == 0 else 90.0, 1.15))
			_bard.carry(true, true, true)
			_tamer.visible = true
		if "stadi" in only:
			_pose = 1
			for stage: int in 3:
				_stage = stage
				await _photo("%s/stadio_%s_%d.png" % [folder, id, stage], Vector4(6.4, 24.0, 52.0, 1.15))
			_stage = 2
		if "gioco" in only:
			_pose = 1
			for tilt: int in [20, 45, 70]:
				await _photo("%s/gioco_%s_%d.png" % [folder, id, tilt], Vector4(PLAY.x, tilt, PLAY.z, PLAY.w))
		if "ore" in only:
			_pose = 1
			for hour: int in 3:
				_set_hour(hour)
				await _frames(3)
				await _photo("%s/ora_%s_%d.png" % [folder, id, hour], Vector4(8.0, 30.0, 35.0, 1.1))
			_set_hour(0)
	get_tree().quit()


func _photo(path: String, view: Vector4) -> void:
	_view = view
	_show()
	RenderingServer.render_loop_enabled = false
	await _frames(20)
	RenderingServer.render_loop_enabled = true
	for n: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


# Tre per pezzo: per ognuno un giro intero, crescendo.
func _tour(part: int) -> void:
	_automatic = true
	_help.position = Vector2(60.0, 50.0)
	_help.add_theme_font_size_override(&"font_size", 46)
	for k: int in range((part - 1) * 3, part * 3):
		_on = k
		for f: int in 180:
			var s: float = f / 180.0
			_stage = mini(int(s * 6.0), 2)
			_pose = 0 if s < 0.12 else 1
			_view = Vector4(6.6, 16.0 + 16.0 * sin(s * PI), 150.0 - 300.0 * smoothstep(0.0, 1.0, s), 1.2)
			if f % 6 == 0:
				_show()
			_help.text = SIGNS[k].title
			await get_tree().process_frame
	get_tree().quit()


# Il filmato dei movimenti: un pezzo di RUNS.
func _film(part: int) -> void:
	_automatic = true
	_pose = 0
	_show()
	_bard.move_again()
	_drives = true
	var strip: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--sign="):
			_on = int(option.get_slice("=", 1))
			_bard.wear(SIGNS[_on], _stage)
		elif option.begins_with("--strip="):
			strip = option.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(strip)
	_help.position = Vector2(60.0, 50.0)
	_help.add_theme_font_size_override(&"font_size", 46)
	_help.text = ""
	var told: Dictionary[String, String] = {"paw": "Gratta il terreno", "shake": "Scuote la testa", "hit": "Colpita da ferma"}
	var speed: float = 0.0
	var wanted: Vector3 = Vector3(_view.x, _view.y, _view.z)
	var first: bool = true
	var shot: int = 0
	if part == 4:
		await _film_apart(strip)
	for piece: Array in RUNS[part - 1] if part < 4 else []:
		var what: String = piece[3]
		if what != "":
			_help.text = told.get(what, what)
		var way: float = piece[1]
		if what == "paw" or what == "shake":
			_bard.motion().play(StringName(what), 0.2)
		elif what in ["hit", "Colpita in corsa"]:
			_bard.on_hit()
		var view: Array = piece[4]
		if not view.is_empty():
			# Il giro si conta da dietro di lei.
			var behind: float = 0.0 if is_nan(way) else -way
			var turn: float = float(view[2]) + (rad_to_deg(_bard.rotation.y) - 180.0 if is_nan(way) else behind)
			wanted = Vector3(view[0], view[1], wanted.z + rad_to_deg(angle_difference(deg_to_rad(wanted.z), deg_to_rad(turn))))
		if first:
			_view = Vector4(wanted.x, wanted.y, wanted.z, 1.2)
			first = false
		var most: float = piece[2]
		var gone: float = 0.0
		var f: int = -1
		while gone < float(piece[0]):
			await get_tree().process_frame
			var delta: float = get_process_delta_time()
			gone += delta
			f += 1
			var velocity: Vector2 = Vector2.ZERO
			if not is_nan(way):
				speed = most if most > 0.0 and most <= RIDE else (maxf(speed, RIDE) if most == GALLOP else speed)
				speed = minf(speed + (GALLOP - RIDE) / MOMENTUM * 1.6 * delta, GALLOP) if most == GALLOP or most == 0.0 else speed
				velocity = Vector2.UP.rotated(deg_to_rad(way)) * speed
			else:
				speed = 0.0
			_slant = clampf((speed - RIDE) / (GALLOP - RIDE), 0.0, 1.0)
			_move(velocity, delta)
			var k: float = 1.0 - exp(-2.6 * delta)
			_view = Vector4(lerpf(_view.x, wanted.x, k), lerpf(_view.y, wanted.y, k), lerpf(_view.z, wanted.z, k), 1.2)
			if not strip.is_empty() and f % 5 == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/run%d_%03d.jpg" % [strip, part, shot])
				shot += 1
	if strip.is_empty() and not OS.has_feature("movie"):
		_automatic = false
		_help.position = Vector2(28.0, 20.0)
		_help.add_theme_font_size_override(&"font_size", 24)
		_say()
		return
	get_tree().quit()


# Il filmato dei due modelli: insieme, lo spirito esce e fa un giro attorno ai finimenti vuoti, rientra, via al galoppo.
func _film_apart(strip: String) -> void:
	_tamer.visible = false
	_view = Vector4(7.4, 12.0, 62.0, 1.1)
	var middle: Vector2 = Vector2(_spot.x, _spot.z)
	var clock: float = 0.0
	var turned: float = 0.0
	var speed: float = 0.0
	var shot: int = 0
	var f: int = 0
	while clock < 16.5:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		clock += delta
		if clock > 1.6 and _out == null and turned == 0.0:
			_help.text = "Lo spirito esce"
			_let_out()
		if _out != null and turned < TAU * 1.1:
			# Prima dritto fuori dai finimenti, poi in tondo attorno a loro.
			speed = minf(speed + 7.0 * delta, 7.0)
			var here: Vector2 = Vector2(_out_spot.x, _out_spot.z) - middle
			var way: Vector2 = Vector2.UP
			if here.length() > 2.6 or turned > 0.0:
				_help.text = "I finimenti restano, vuoti"
				way = (here.orthogonal() * -1.0).normalized() - here.normalized() * clampf((here.length() - 3.4) * 0.8, -0.8, 0.8)
				turned += speed * delta / maxf(here.length(), 1.0)
			_send_out(way.normalized() * speed, delta)
			_move(Vector2.ZERO, delta)
		elif _out != null:
			_help.text = "E rientra"
			_move(Vector2.ZERO, delta)
			if _come_back(delta):
				_bard.face_now(Vector2.UP)
				speed = clock
		elif turned > 0.0:
			_help.text = "Insieme"
			_move(Vector2.ZERO if clock < speed + 1.6 else Vector2.UP * minf(RIDE + (clock - speed - 1.6) * 2.0, GALLOP), delta)
		else:
			_help.text = "Insieme"
			_move(Vector2.ZERO, delta)
		if not strip.is_empty() and f % 8 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/run4_%03d.jpg" % [strip, shot])
			shot += 1
		f += 1


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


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

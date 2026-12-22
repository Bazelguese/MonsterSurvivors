extends Node
## Controlli della telecamera libera (passo C1 di docs/PIANO_RILIEVO.md) sulla
## partita vera: scenes/tests/test_free_camera.tscn. A vari angoli: W va in fondo allo
## schermo, i nemici nascono fuori vista, sprite e nemici seguono, il Focus
## tiene l'angolo e mira dov'è il cursore, il cursore torna quando serve.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le
## schermate (serve uno schermo, anche finto: xvfb-run).
## Le attese di ciò che dura (camera che torna, mostri che si muovono) sono in
## secondi, non in fotogrammi: senza schermo Godot ne fa più di 60 al secondo.

const ANGLES: Array[float] = [0.0, 60.0, 90.0, 180.0, 250.0]
## Quanto si aspetta al massimo che i mostri si muovano: stanno fermi finché non attaccano.
const FACING_SECONDS: float = 10.0
## Quanto può durare al massimo la raffica.
const BURST_SECONDS: float = 15.0
## In quanto tempo la camera deve essere tornata alla vista di prima.
const RETURN_SECONDS: float = 1.5

@onready var _look: CameraLook = $Main/CameraLook
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _hint: CameraHint = $Main/CameraHint
@onready var _aim: AimPreview = $Main/AimPreview

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	# Niente esperienza: una schermata di livello aperta a caso fermerebbe la prova.
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	await _frames(5)
	_check("scelta della squadra: il cursore c'è", not _look.is_looking())
	for code: Key in [KEY_X, KEY_1, KEY_2, KEY_3, KEY_ENTER]:
		await _key(code)
	await _frames(10)
	_check("in partita il mouse gira la camera", _look.is_looking())
	_check_mouse_mode("cursore nascosto", Input.MOUSE_MODE_CAPTURED)
	_check("si parte come nel gioco", is_equal_approx(_rig._tilt, 45.0) and is_zero_approx(_rig._turn))
	_check("la scritta dei comandi c'è", _hint._label.visible)
	await _mouse_checks()
	for angle: float in ANGLES:
		await _angle_checks(angle)
	_measure_turn()
	await _style_checks()
	await _focus_checks()
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _mouse_checks() -> void:
	await _move(Vector2(200.0, 0.0))
	_check("mouse a destra: si guarda a destra", is_equal_approx(_rig._turn, -200.0 * _rig.free_config.turn_per_pixel), str(_rig._turn))
	await _move(Vector2(0.0, -3000.0))
	_check("in su si ferma a 35°", is_equal_approx(_rig._tilt, 35.0), str(_rig._tilt))
	await _move(Vector2(0.0, 3000.0))
	_check("in giù si ferma a 50°", is_equal_approx(_rig._tilt, 50.0), str(_rig._tilt))
	_check("la distanza non cambia", is_equal_approx(_rig._distance, _rig.config.distance))


func _angle_checks(angle: float) -> void:
	await _turn_to(angle, 45.0)
	var name_at: String = "a %d°: " % roundi(angle)
	# W: il domatore si allontana lungo lo sguardo, cioè sale sullo schermo.
	for step: Array in [[KEY_W, Vector2(0.0, -1.0)], [KEY_D, Vector2(1.0, 0.0)]]:
		var from: Vector3 = _tamer.global_position
		_send_key(step[0], true)
		await _seconds(0.2)
		_send_key(step[0], false)
		await _frames(2)
		var moved: Vector3 = _tamer.global_position - from
		var seen: Vector2 = _seen_way(moved)
		_check(name_at + OS.get_keycode_string(step[0]) + " va dove deve sullo schermo", moved.length() > 0.2 and seen.dot(step[1]) > 0.99, str(seen))
	# I nemici nati adesso non si vedono.
	var before: int = _horde._count
	_horde.spawn(60)
	var visible_now: int = 0
	var outline_far: float = 0.0
	for i: int in range(before, _horde._count):
		outline_far = maxf(outline_far, (_horde._pos[i] as Vector2).distance_to(_horde._tamer_pos))
		if _on_screen(_horde._pos[i]):
			visible_now += 1
	_check(name_at + "i nemici nascono fuori vista", _horde._count > before and visible_now == 0, "%d in vista su %d, fino a %.1f" % [visible_now, _horde._count - before, outline_far])
	# L'orda conta a schermo quelli che si vedono davvero, né più né meno.
	await _seconds(0.35)
	var wrong_view: int = 0
	for i: int in _horde._count:
		var p: Vector2 = _horde._pos[i] - _horde._tamer_pos
		var x: float = absf(p.dot(_horde._view_right)) - _horde._view_top_half - (p.dot(_horde._view_down) - _horde._view_top_z) * _horde._view_widening
		var y: float = maxf(_horde._view_top_z - p.dot(_horde._view_down), p.dot(_horde._view_down) - _horde._view_bottom_z)
		# Chi sta proprio sul bordo non conta: fra un avviso e l'altro la camera gira di poco.
		if absf(maxf(x, y)) > 0.8 and (maxf(x, y) < 0.0) != _on_screen(_horde._pos[i]):
			wrong_view += 1
	_check(name_at + "l'orda conta chi è a schermo", wrong_view == 0 and _horde._count > 0, str(wrong_view))
	var turned_away: int = 0
	var walking: int = 0
	for i: int in _horde._count:
		var side: float = _horde._vel[i].dot(_squad._screen_right)
		if absf(side) > 0.5 and _horde._hp[i] > 0.0:
			walking += 1
			if (_horde._facing_right[i] == 1) != (side > 0.0):
				turned_away += 1
	_check(name_at + "i nemici guardano dove vanno", walking > 10 and turned_away == 0, "%d sbagliati su %d" % [turned_away, walking])
	var facing: Basis = CameraConfig.sprite_basis(_rig._tilt, _rig._turn)
	_check(name_at + "i nemici sono rivolti alla camera", _horde._quad_basis.is_equal_approx(facing))
	_check(name_at + "i mostri anche", absf(angle_difference(_squad._view_sprites[0].rotation.y, deg_to_rad(_rig._turn))) < 0.01)
	await _facing_check(name_at)
	await _shot("angolo_%d" % roundi(angle))


# Chi si muove verso la destra dello schermo guarda a destra.
func _facing_check(name_at: String) -> void:
	var wrong: int = 0
	var seen: int = 0
	var passed: float = 0.0
	while seen < 20 and passed < FACING_SECONDS:
		var was: PackedVector2Array = _squad._world_positions.duplicate()
		await get_tree().process_frame
		await _late()
		passed += get_process_delta_time()
		for i: int in was.size():
			var way: Vector2 = _squad._world_positions[i] - was[i]
			if _squad._pop_left[i] > 0.0:
				continue
			var side: float = way.dot(_squad._screen_right)
			if absf(side) < 0.01:
				continue
			seen += 1
			if _squad._view_sprites[i].flip_h == ((side > 0.0) == _squad._faces_right(i)):
				wrong += 1
	_check(name_at + "i mostri guardano dove vanno", seen > 0 and wrong == 0, "%d sbagliati su %d" % [wrong, seen])


# Quanto costa un movimento del mouse (tutti gli sprite si rivolgono di nuovo
# alla camera), con l'orda che c'è adesso.
func _measure_turn() -> void:
	var start: int = Time.get_ticks_usec()
	for n: int in 60:
		_rig.on_looked(Vector2(8.0 if n % 2 == 0 else -8.0, 4.0 if n % 2 == 0 else -4.0))
	print("  girare la camera con %d nemici: %.2f ms a fotogramma" % [_horde._count, (Time.get_ticks_usec() - start) / 60000.0])


func _style_checks() -> void:
	await _key(KEY_T)
	_check("T: ora serve il tasto destro", not _look.is_looking())
	_check_mouse_mode("cursore visibile", Input.MOUSE_MODE_VISIBLE)
	var turn: float = _rig._look_turn
	await _move(Vector2(100.0, 0.0))
	_check("senza tasto destro non gira", is_equal_approx(_rig._look_turn, turn))
	await _button(MOUSE_BUTTON_RIGHT, true)
	await _move(Vector2(100.0, 0.0))
	_check("col tasto destro gira", not is_equal_approx(_rig._look_turn, turn))
	await _button(MOUSE_BUTTON_RIGHT, false)
	await _key(KEY_T)
	_check("T ancora: torna il mouse e basta", _look.is_looking())
	await _key(KEY_ESCAPE)
	_check("Esc libera il cursore", not _look.is_looking())
	await _button(MOUSE_BUTTON_LEFT, true)
	await _button(MOUSE_BUTTON_LEFT, false)
	_check("un clic lo riprende", _look.is_looking())


func _focus_checks() -> void:
	await _turn_to(130.0, 40.0)
	_time.on_focus_granted(1000.0)
	await _key(KEY_SPACE)
	await _seconds(0.7)
	_check("nel Focus il cursore c'è", _time.focus_active and not _look.is_looking())
	_check_mouse_mode("e si vede", Input.MOUSE_MODE_VISIBLE)
	_check("il Focus tiene l'angolo", is_equal_approx(_rig._turn, 130.0), str(_rig._turn))
	var turn: float = _rig._look_turn
	await _move(Vector2(150.0, 0.0))
	_check("nel Focus il mouse non gira la camera", is_equal_approx(_rig._look_turn, turn))
	await _key(KEY_1)
	await _seconds(0.7)
	var at: Vector2 = _screen_at(_squad._world_positions[0])
	_check("il mostro scelto sta a sinistra, dove lo mette il gioco", absf(at.x / _view().x - _rig.config.focus_subject_screen_x) < 0.12, str(at / _view()))
	await _shot("focus")
	await _key(KEY_E)
	await _seconds(1.0)
	_check("si sta mirando", _wheel.shown()["level"] == "aiming", str(_wheel.shown()["level"]))
	var aim_at: Vector2 = _screen_at(_squad._world_positions[0]) + Vector2(140.0, -90.0)
	await _pointer(aim_at)
	var ground: Vector2 = _aim._cursor_on_ground()
	_check("la mira sta sotto il cursore", _screen_at(ground).distance_to(aim_at) < 2.0, str(_screen_at(ground) - aim_at))
	await _shot("mira")
	await _button(MOUSE_BUTTON_LEFT, true, aim_at)
	await _button(MOUSE_BUTTON_LEFT, false, aim_at)
	await _key(KEY_SPACE)
	var burst: bool = false
	var kept: bool = true
	var shot: bool = false
	var passed: float = 0.0
	while passed < BURST_SECONDS:
		await get_tree().process_frame
		passed += get_process_delta_time()
		if _rig.mode() == CameraRig.Mode.BURST:
			burst = true
			kept = kept and absf(_rig._turn - 130.0) < 0.1
			if not shot and _rig._phase_time > 0.3:
				shot = true
				var body: Vector2 = _screen_at(_rig._shot_monster_now()) / _view()
				_check("nella raffica il mostro è al centro", absf(body.x - 0.5) < 0.2 and absf(body.y - 0.5) < 0.3, str(body))
				await _shot("raffica")
		elif burst:
			break
	_check("la raffica parte e tiene l'angolo", burst and kept)
	await _seconds(RETURN_SECONDS)
	_check("poi si torna alla vista di prima", _rig.mode() == CameraRig.Mode.CLASSIC and absf(_rig._tilt - _rig._look_tilt) < 0.1 and absf(_rig._distance - _rig.config.distance) < 0.1, "%.1f %.1f" % [_rig._tilt, _rig._distance])
	_check("il mouse gira di nuovo", _look.is_looking())
	_time.on_level_up_changed(true)
	await _frames(2)
	_check("con una schermata aperta il cursore torna", not _look.is_looking())
	_time.on_level_up_changed(false)
	await _frames(2)
	_check("e chiusa la schermata il mouse gira ancora", _look.is_looking())


# --- Aiuti ----------------------------------------------------------------------

func _turn_to(turn: float, tilt: float) -> void:
	await _move(Vector2((_rig._look_turn - turn) / _rig.free_config.turn_per_pixel, (tilt - _rig._look_tilt) / _rig.free_config.tilt_per_pixel))
	await _frames(3)


# Da che parte va sullo schermo uno spostamento sul terreno (y in giù).
func _seen_way(moved: Vector3) -> Vector2:
	var basis_now: Basis = _rig.global_basis
	return Vector2(moved.dot(basis_now.x), moved.dot(Vector3(basis_now.z.x, 0.0, basis_now.z.z).normalized())).normalized()


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size


func _screen_at(p: Vector2) -> Vector2:
	return _rig.unproject_position(Vector3(p.x, 0.0, p.y))


func _on_screen(p: Vector2) -> bool:
	var at: Vector3 = Vector3(p.x, 0.0, p.y)
	return not _rig.is_position_behind(at) and Rect2(Vector2.ZERO, _view()).has_point(_rig.unproject_position(at))


# In questa prova Godot senza schermo non cambia il cursore: lo si guarda solo con uno schermo.
func _check_mouse_mode(what: String, mode: Input.MouseMode) -> void:
	if DisplayServer.get_name() != "headless":
		_check(what, Input.mouse_mode == mode, str(Input.mouse_mode))


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s %s" % ["ok" if ok else "NO", what, detail])


func _shot(title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(title + ".png"))


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Secondi veri, contati come li conta la camera: vale a qualunque numero di fps.
func _seconds(amount: float) -> void:
	var passed: float = 0.0
	while passed < amount:
		await get_tree().process_frame
		passed += get_process_delta_time()


# Dopo tutti i _process di questo fotogramma.
func _late() -> void:
	await get_tree().create_timer(0.0).timeout


func _move(pixels: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.relative = pixels
	event.position = _view() * 0.5
	get_viewport().push_input(event, true)
	await _frames(2)


func _pointer(at: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await _frames(1)


func _button(index: MouseButton, pressed: bool, at: Vector2 = Vector2(960.0, 540.0)) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await _frames(2)


func _send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_send_key(code, pressed)
		await _frames(2)

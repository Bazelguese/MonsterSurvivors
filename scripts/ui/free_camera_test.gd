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
## I colpi di mouse durante un ritorno (pixel, uno a fotogramma), in su o in giù: prima uno
## piccolo, poi uno che porta lo sguardo fino in fondo (tilt_min o tilt_max).
const SWIPES: Array[float] = [75.0, 3000.0]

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
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(10)
	_check("in partita il mouse gira la camera", _look.is_looking())
	_check_mouse_mode("cursore nascosto", Input.MOUSE_MODE_CAPTURED)
	_check("si parte come nel gioco", is_equal_approx(_rig._tilt, 45.0) and is_zero_approx(_rig._turn))
	_check("la scritta dei comandi c'è", _hint._label.visible)
	await _mouse_checks()
	for angle: float in ANGLES:
		await _angle_checks(angle)
	await _rules_checks()
	_measure_turn()
	await _style_checks()
	await _focus_checks()
	await _still_checks()
	await _swipe_checks(-1.0)
	await _swipe_checks(1.0)
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _mouse_checks() -> void:
	await _move(Vector2(200.0, 0.0))
	_check("mouse a destra: si guarda a destra", is_equal_approx(_rig._turn, -200.0 * _rig.free_config.turn_per_pixel), str(_rig._turn))
	await _move(Vector2(0.0, -3000.0))
	_check("in su si ferma a 20°", is_equal_approx(_rig._tilt, 20.0), str(_rig._tilt))
	await _move(Vector2(0.0, 3000.0))
	_check("in giù si ferma a 70°", is_equal_approx(_rig._tilt, 70.0), str(_rig._tilt))
	_check("la distanza non cambia", is_equal_approx(_rig._distance, _rig.config.distance))


# Guardare molto in basso o molto dall'alto non cambia le regole: per l'orda (dove si nasce,
# chi prende l'All-Out) lo schermo resta quello di 35° e di 50° (Davide, 2026-12-26).
func _rules_checks() -> void:
	var told: Dictionary[float, PackedVector2Array] = {}
	var hear: Callable = func(corners: PackedVector2Array) -> void: told[_rig._look_tilt] = corners
	_rig.ground_view_changed.connect(hear)
	for tilt: float in [20.0, 35.0, 50.0, 70.0]:
		await _turn_to(0.0, tilt)
		_rig._emit_ground_view()
	_rig.ground_view_changed.disconnect(hear)
	var views: Array = told.values()
	_check("per l'orda guardare a 20° è come a 35°", views.size() == 4 and _same_view(told[20.0], told[35.0]), str(told.get(20.0)))
	_check("e a 70° come a 50°", views.size() == 4 and _same_view(told[70.0], told[50.0]), str(told.get(70.0)))
	_check("fra 35° e 50° segue lo sguardo", views.size() == 4 and not _same_view(told[35.0], told[50.0]))
	# Dall'alto nessuno nasce in vista; il radar mostra il riquadro anche verso l'orizzonte.
	var before: int = _horde._count
	_horde.spawn(60)
	var in_sight: int = 0
	for i: int in range(before, _horde._count):
		in_sight += 1 if _on_screen(_horde._pos[i]) else 0
	_check("a 70° i nemici nascono fuori vista", _horde._count > before and in_sight == 0, str(in_sight))
	await _turn_to(0.0, 20.0)
	await _frames(3)
	_check("a 20° il radar ha il riquadro della camera", ($Main/Minimap as Node).get(&"_view").size() == 4)
	await _turn_to(0.0, 45.0)


func _same_view(one: PackedVector2Array, other: PackedVector2Array) -> bool:
	for k: int in one.size():
		if one[k].distance_to(other[k]) > 0.01:
			return false
	return one.size() == other.size()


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
	_check("Esc apre la pausa e libera il cursore", not _look.is_looking() and _time.sim_speed == 0.0)
	await _key(KEY_ESCAPE)
	_check("Esc ancora: si torna a girare", _look.is_looking() and _time.sim_speed == 1.0)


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


# Tornando da Focus, mira e raffica un colpo di mouse verso l'alto non porta la camera
# sotto la vista a cui sta tornando, e uno verso il basso non la porta sopra (Davide,
# 2026-12-24). `way`: -1 = mouse in su, si guarda più lontano; 1 = mouse in giù.
func _swipe_checks(way: float) -> void:
	# Da dove torna, e l'inclinazione che la camera ha lì.
	var tilts: Dictionary[String, float] = {"Focus": _rig.config.focus_tilt_degrees, "mira": _rig.config.aim_tilt_degrees, "raffica": _rig.config.burst_tilt_degrees}
	for from: String in tilts:
		# Si parte dallo sguardo opposto, così il mouse ha davanti tutta la sua corsa.
		await _turn_to(130.0, _rig.free_config.tilt_max if way < 0.0 else _rig.free_config.tilt_min)
		_time.on_focus_granted(1000.0)
		# Le mosse del giro prima non devono mancare: si ricaricano tutte.
		_squad._cooldown_left.fill(0.0)
		_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)
		await _key(KEY_SPACE)
		await _key(KEY_2)
		await _seconds(0.7)
		var there: bool = _rig.mode() == CameraRig.Mode.FOCUS
		if from != "Focus":
			await _key(_aimed_key(1))
			await _seconds(1.0)
			there = there and _wheel.shown()["level"] == "aiming"
		if from == "raffica":
			var aim_at: Vector2 = _screen_at(_squad._world_positions[1]) + Vector2(140.0, -90.0)
			await _pointer(aim_at)
			await _button(MOUSE_BUTTON_LEFT, true, aim_at)
			await _button(MOUSE_BUTTON_LEFT, false, aim_at)
		_send_key(KEY_SPACE, true)
		var burst: bool = false
		var passed: float = 0.0
		while passed < BURST_SECONDS and (_rig.mode() != CameraRig.Mode.CLASSIC or not _look.is_looking()):
			await get_tree().process_frame
			passed += get_process_delta_time()
			burst = burst or _rig.mode() == CameraRig.Mode.BURST
		_send_key(KEY_SPACE, false)
		there = there and burst == (from == "raffica") and _rig.mode() == CameraRig.Mode.CLASSIC
		# Quando ce ne si accorge il ritorno può aver già fatto un fotogramma di strada.
		var walked: float = absf(_rig._look_tilt - tilts[from]) * (1.0 - exp(-_rig.config.return_speed * get_process_delta_time()))
		await _swipe_check(from, way, there and absf(_rig._tilt - tilts[from]) < 1.0 + walked)


# Il tasto della prima mossa pronta di quel mostro che si mira lontano (con una mossa
# attorno a sé la camera resta quella del Focus).
func _aimed_key(monster: int) -> Key:
	var keys: Array[Key] = [KEY_Q, KEY_E, KEY_R, KEY_F]
	var row: int = 0
	for slot: int in _wheel._monster_techniques[monster]:
		if _wheel._techniques[slot].attack_range > 0.0 and _wheel._is_available(slot):
			break
		row += 1
	return keys[mini(row, keys.size() - 1)]


func _swipe_check(from: String, way: float, there: bool) -> void:
	var name_from: String = "tornando da " + from + (", mouse in su: " if way < 0.0 else ", mouse in giù: ")
	var last: float = _rig.free_config.tilt_min if way < 0.0 else _rig.free_config.tilt_max
	var start: float = _rig._tilt
	_check(name_from + "il ritorno comincia da lì", there, "%.1f verso %.1f" % [start, _rig._look_tilt])
	var extreme: float = start
	var over: float = 0.0  # di quanto ha passato il limite, al peggio
	var pushed_back: bool = false
	var limit: float = INF
	var passed: float = 0.0
	var step: int = 0
	while passed < RETURN_SECONDS:
		if step < SWIPES.size():
			var before: float = _rig._tilt
			_push_mouse(Vector2(0.0, SWIPES[step] * way))
			limit = _farther(before, _rig._look_tilt, way)
			pushed_back = pushed_back or (_rig._tilt - before) * way < 0.0
			step += 1
		else:
			# Fra un fotogramma e l'altro va solo verso la vista a cui torna.
			limit = _farther(limit, _rig._look_tilt, way)
		extreme = _farther(extreme, _rig._tilt, way)
		over = maxf(over, (_rig._tilt - limit) * way)
		await get_tree().process_frame
		passed += get_process_delta_time()
	_check(name_from + ("non scende sotto" if way < 0.0 else "non sale sopra") + " la vista a cui torna", over < 0.001, "%s %.1f gradi, %.1f oltre il limite" % ["minimo" if way < 0.0 else "massimo", extreme, absf(over)])
	_check(name_from + ("non la alza" if way < 0.0 else "non la abbassa"), not pushed_back)
	_check(name_from + "poi si ferma dove si è guardato", is_equal_approx(_rig._look_tilt, last) and is_equal_approx(_rig._tilt, last), str(_rig._tilt))


# Delle due inclinazioni, quella più in là nel verso del mouse.
func _farther(one: float, other: float, way: float) -> float:
	return minf(one, other) if way < 0.0 else maxf(one, other)


# Ferma nella vista classica: il mouse risponde nello stesso istante, tutto intero.
func _still_checks() -> void:
	await _turn_to(130.0, 45.0)
	var wrong: float = 0.0
	var still: bool = _rig._tilt == _rig._look_tilt
	for pixels: float in [-40.0, 60.0, -5.0, 3000.0, -3000.0]:
		var wanted: float = clampf(_rig._look_tilt + pixels * _rig.free_config.tilt_per_pixel, _rig.free_config.tilt_min, _rig.free_config.tilt_max)
		_push_mouse(Vector2(0.0, pixels))
		wrong = maxf(wrong, maxf(absf(_rig._tilt - wanted), absf(-_rig.rotation_degrees.x - wanted)))
		await _frames(1)
		wrong = maxf(wrong, absf(_rig._tilt - wanted))
	_check("ferma nella vista classica il mouse risponde subito", still and wrong < 0.001, "%.4f gradi" % wrong)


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
	_push_mouse(pixels)
	await _frames(2)


# Il mouse si muove adesso, senza aspettare il fotogramma dopo.
func _push_mouse(pixels: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.relative = pixels
	event.position = _view() * 0.5
	get_viewport().push_input(event, true)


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

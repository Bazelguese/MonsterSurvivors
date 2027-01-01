extends Node
## Vetrina del Cercatore (passo R1, docs/superpowers/specs/2026-12-29-boss-cercatore-design.md): il corpo vero con le
## ossa, prima e dopo metà vita, nella radura del duello con la squadra davanti per la misura.
## Si guarda e basta: il gioco non lo usa ancora.
## C prima o dopo metà vita; Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso;
## F da vicino (la pancia, o la testa); T tempo lento; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader); -- --shots=<cartella> (--only=prima,dopo);
## -- --tour il giro automatico (--tour=1/2 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/seeker_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MOST: int = 8000
const NEAR: float = 2.5
const FAR: float = 32.0
const FOV: float = 38.0
## I pini e le pietre più alti di così spariscono da qui a tanto da lui.
const TALL: float = 1.2
const CLEAR: float = 26.0
const TURN_SPEED: float = 80.0
const SLOW: float = 0.1
## Le viste di partenza, prima e dopo: distanza, inclinazione, giro (0 = davanti al corpo), a che altezza guarda.
const WIDE: Array[Vector4] = [Vector4(20.0, 1.0, -14.0, 4.6), Vector4(23.0, 1.0, -14.0, 5.8)]
const CLOSE: Array[Vector4] = [Vector4(9.0, 0.0, -18.0, 5.3), Vector4(7.5, 0.0, -14.0, 9.2)]
## Sopra quale osso si guarda da vicino.
const CLOSE_ON: Array[String] = ["gut", "jaw"]
const NAMES: Array[String] = ["prima di metà vita", "dopo metà vita"]
## Foto: nome, prima o dopo, vista, secondo del respiro e, se non è il centro del corpo, l'osso sopra cui guarda.
const SHOTS: Array[Array] = [
	["prima_davanti", 0, Vector4(20.0, 1.0, -14.0, 4.6), 0.4], ["prima_lato", 0, Vector4(20.0, 1.0, -84.0, 4.6), 0.4], ["prima_altro", 0, Vector4(20.0, 1.0, 50.0, 4.6), 0.4], ["prima_dietro", 0, Vector4(20.0, 6.0, 160.0, 4.6), 0.4],
	["prima_pancia", 0, Vector4(7.0, 0.0, -18.0, 5.2), 0.4, "gut"], ["prima_collo", 0, Vector4(8.0, -4.0, 6.0, 7.8), 0.4, "neck3"], ["prima_mani", 0, Vector4(7.0, 2.0, 40.0, 5.4), 0.4, "handL"], ["prima_alto", 0, Vector4(22.0, 45.0, -20.0, 3.4), 0.4],
	["dopo_davanti", 1, Vector4(23.0, 1.0, -14.0, 5.8), 0.4], ["dopo_lato", 1, Vector4(23.0, 1.0, -84.0, 5.8), 0.4], ["dopo_altro", 1, Vector4(23.0, 1.0, 50.0, 5.8), 0.4], ["dopo_dietro", 1, Vector4(23.0, 6.0, 160.0, 5.8), 0.4],
	["dopo_testa", 1, Vector4(6.0, 0.0, -12.0, 9.0), 0.4, "jaw"], ["dopo_profilo", 1, Vector4(8.0, 0.0, -80.0, 9.4), 0.4, "jaw"], ["dopo_pancia", 1, Vector4(7.5, 0.0, -10.0, 4.8), 0.4, "gut"], ["dopo_mano", 1, Vector4(6.5, 8.0, 20.0, 1.0), 0.4, "handL"],
]

var _stage: DuelStage
var _boss: SeekerModel
var _view: Vector4 = WIDE[0]
var _close: bool = false
## Dove si guarda, dal centro del corpo.
var _aside: Vector3 = Vector3.ZERO
## Il giro della telecamera per cui lo si vede in faccia.
var _front: float = 0.0
var _automatic: bool = false
var _slow: bool = false
var _help: Label
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var scene: Node3D = DUEL.instantiate() as Node3D
	add_child(scene)
	_stage = scene.get_node(^"DuelStage") as DuelStage
	(scene.get_node(^"DuelSystem") as DuelSystem).start(SQUAD.for_class(CLASS))
	# Del duello serve solo il luogo: niente schermata, tasti e boss di prima.
	var screen: CanvasLayer = scene.get_node(^"Ui") as CanvasLayer
	screen.visible = false
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	_stage.boss_figure().visible = false
	_boss = BODY.instantiate() as SeekerModel
	add_child(_boss)
	_boss.position = _stage.config.boss_at
	# Il davanti del corpo guarda la squadra.
	var way: Vector3 = -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z)
	_front = rad_to_deg(_boss.rotation.y)
	_boss.paint(&"moon_direction", _stage.config.moon_direction)
	_boss.shade(&"shadow_reach", _stage.config.shadow_reach)
	_boss.shade(&"shadow_color", _stage.config.shadow_color)
	_clear_ring()
	# Sopra il filtro dell'atmosfera, se no le scritte escono sfocate.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_help = Label.new()
	_help.position = Vector2(28.0, 20.0)
	_help.add_theme_font_size_override(&"font_size", 24)
	_help.add_theme_constant_override(&"outline_size", 8)
	_help.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_help)
	_look()
	for option: String in OS.get_cmdline_user_args():
		if option == "--check":
			_check_all.call_deferred()
		elif option.begins_with("--shots="):
			_take_shots.call_deferred(option.get_slice("=", 1))
		elif option == "--tour" or option.begins_with("--tour="):
			_tour.call_deferred(option.get_slice("=", 1) if "=" in option else "")


# Il duello si guarda sempre da davanti; qui gli si gira attorno, e i pini vicini coprirebbero tutto.
func _clear_ring() -> void:
	for node: Node in _stage._scenery.get_children():
		var many: MultiMeshInstance3D = node as MultiMeshInstance3D
		if many == null:
			continue
		for i: int in many.multimesh.instance_count:
			var place: Transform3D = many.multimesh.get_instance_transform(i)
			if place.basis.y.length() > TALL and place.origin.distance_to(_stage.config.boss_at) < CLEAR:
				many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place.origin + Vector3.DOWN * 5.0))


func _process(delta: float) -> void:
	if not _automatic:
		_view.z += (_held(KEY_E) - _held(KEY_Q)) * TURN_SPEED * delta
		_view.x = clampf(_view.x * (1.0 + (_held(KEY_S) - _held(KEY_W)) * delta), NEAR, FAR)
		_view.y = clampf(_view.y + (_held(KEY_Z) - _held(KEY_X)) * 40.0 * delta, -8.0, 70.0)
		_tell()
	_look()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _look() -> void:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = _stage.config.boss_at + _aside + Vector3.UP * _view.w
	shot.distance = _view.x
	shot.tilt = _view.y
	shot.turn = _view.z + _front
	shot.fov = FOV
	_stage._camera.go(shot, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	match key.physical_keycode:
		KEY_C:
			_boss.set_form(SeekerModel.Form.SEARCHING if _boss.form == SeekerModel.Form.FOUND else SeekerModel.Form.FOUND)
			_reframe()
		KEY_F:
			_close = not _close
			_reframe()
		KEY_T:
			_slow = not _slow
			_boss.on_sim_speed_changed(SLOW if _slow else 1.0)
		KEY_H:
			_help.visible = not _help.visible


# Cambia distanza e altezza, ma resta dalla parte da cui si guardava.
func _reframe() -> void:
	var goal: Vector4 = (CLOSE if _close else WIDE)[_boss.form]
	_view = Vector4(goal.x, goal.y, _view.z, goal.w)
	_aside = _over(CLOSE_ON[_boss.form]) if _close else Vector3.ZERO


# Quanto sta di lato un osso.
func _over(bone: String) -> Vector3:
	return Vector3.ZERO if bone == "" else (_boss.bone_place(bone) - _boss.global_position) * Vector3(1.0, 0.0, 1.0)


func _tell() -> void:
	_help.text = "IL CERCATORE, %s   %d fps   %d triangoli\nC prima / dopo metà vita    F da vicino\nQ / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    T tempo lento    H scritte" % [NAMES[_boss.form], Engine.get_frames_per_second(), _triangles()]


func _triangles() -> int:
	return _boss.body_mesh().surface_get_array_index_len(0) / 3


# --- Foto e giro --------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	_automatic = true
	_boss.set_process(false)
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var only: PackedStringArray = _option("--only=").split(",", false)
	await get_tree().create_timer(0.5).timeout  # poi si disegna solo quando serve una foto: vuole --fixed-fps
	RenderingServer.render_loop_enabled = false
	for shot: Array in SHOTS:
		if not only.is_empty() and not Array(only).any(func(part: String) -> bool: return (shot[0] as String).begins_with(part)):
			continue
		_boss.set_form(shot[1] as SeekerModel.Form)
		_boss.play(_boss.current_movement(), shot[3])
		_view = shot[2]
		_aside = _over(shot[4] if shot.size() > 4 else "")
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		await _draw_once()
		get_viewport().get_texture().get_image().save_png(folder.path_join(shot[0] + ".png"))
	get_tree().quit()


func _draw_once() -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false


func _option(start: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with(start):
			return option.trim_prefix(start)
	return ""


# Il giro da filmare: prima di metà vita, e dopo.
func _tour(part: String) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 38)
	if part in ["", "1/2"]:
		_begin(SeekerModel.Form.SEARCHING, Vector4(22.0, 1.0, -60.0, 4.6), "PRIMA DI METÀ VITA")
		await _fly(Vector4(20.0, 1.0, -14.0, 4.6), 4.0)
		await _fly(Vector4(8.0, 0.0, -18.0, 5.3), 3.0, "gut")
		await _fly(Vector4(7.0, 0.0, 18.0, 5.3), 3.0, "gut")
		await _fly(Vector4(9.0, -3.0, 26.0, 7.6), 3.0, "neck5")
		await _fly(Vector4(20.0, 4.0, 170.0, 4.8), 4.5)
	if part in ["", "2/2"]:
		_begin(SeekerModel.Form.FOUND, Vector4(24.0, 1.0, 52.0, 5.8), "DOPO METÀ VITA")
		await _fly(Vector4(22.0, 1.0, -14.0, 5.8), 4.0)
		await _fly(Vector4(7.0, 0.0, -16.0, 9.0), 3.0, "jaw")
		await _fly(Vector4(6.5, 0.0, -44.0, 9.0), 3.0, "jaw")
		await _fly(Vector4(8.0, 0.0, -10.0, 5.0), 3.0, "gut")
		await _fly(Vector4(23.0, 4.0, 176.0, 5.8), 4.5)
	get_tree().quit()


func _begin(form: SeekerModel.Form, view: Vector4, what: String) -> void:
	_boss.set_form(form)
	_aside = Vector3.ZERO
	_view = view
	_help.text = what
	_look()


func _fly(goal: Vector4, seconds: float, over: String = "") -> void:
	var from: Vector4 = _view
	var side: Vector3 = _aside
	var to: Vector3 = _over(over)
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()
		var share: float = smoothstep(0.0, 1.0, gone / seconds)
		_view = from.lerp(goal, share)
		_aside = side.lerp(to, share)


# --- Controlli ----------------------------------------------------------------------------------
func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])


func _check_all() -> void:
	_automatic = true
	_boss.set_process(false)
	_expect(_triangles() <= MOST, "%d triangoli (al massimo %d)" % [_triangles(), MOST])
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		_boss.set_form(form)
		_check_idle(NAMES[form])
	_check_dark()
	if DisplayServer.get_name() != "headless":
		await _check_eyes()
	OS.remove_logger(_errors)
	_expect(_errors.count + _errors.engine == 0, "nessun errore in tutta la prova, di script o del motore %s %s" % [_errors.first, _errors.first_engine])
	print("Il Cercatore: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Fermo respira: i piedi restano dove sono, il collo si muove, e il giro si chiude senza scatti.
func _check_idle(who: String) -> void:
	var steady: PackedStringArray = ["footL", "footR", "toeTipsL", "toeTipsR"]
	if _boss.form == SeekerModel.Form.FOUND:
		steady.append("handL")
	var began: Dictionary[String, Vector3] = {}
	for bone: String in steady:
		began[bone] = _boss.bone_place(bone)
	var start: Vector3 = _boss.bone_place("neck9")
	var last: Vector3 = start
	var slides: float = 0.0
	var moves: float = 0.0
	var jump: float = 0.0
	for k: int in roundi(_boss.length_of(_boss.current_movement()) * 60.0) + 5:
		_boss.advance(1.0 / 60.0)
		for bone: String in steady:
			slides = maxf(slides, _boss.bone_place(bone).distance_to(began[bone]))
		var now: Vector3 = _boss.bone_place("neck9")
		moves = maxf(moves, now.distance_to(start))
		jump = maxf(jump, now.distance_to(last))
		last = now
	_expect(slides < 0.02, "%s: chi poggia a terra non scivola (%.3f)" % [who, slides])
	_expect(moves > 0.05, "%s: il collo si muove (%.2f)" % [who, moves])
	_expect(jump < 0.1, "%s: nessuno scatto, nemmeno quando ricomincia (%.3f a fotogramma)" % [who, jump])
	_boss.on_sim_speed_changed(0.0)
	_boss._process(0.5)
	_expect(_boss.bone_place("neck9").is_equal_approx(last), "%s: col tempo fermo sta fermo" % who)
	_boss.on_sim_speed_changed(1.0)


# La testa c'è sempre, ma prima di metà vita sta tutta oltre il punto in cui non si vede più niente.
func _check_dark() -> void:
	var to_gut: Transform3D
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		_boss.set_form(form)
		to_gut = Transform3D(_boss._paint.get_shader_parameter(&"gut") as Projection)
		var deepest: float = -INF
		var nearest: float = INF
		for bone: String in ["head", "jaw", "eyeL", "eyeR", "hers"]:
			var depth: float = (to_gut * (_boss.bones().get_bone_global_pose(_boss.bones().find_bone(bone)).origin)).z
			deepest = maxf(deepest, depth)
			nearest = minf(nearest, depth)
		if form == SeekerModel.Form.SEARCHING:
			_expect(deepest < _boss.config.gut_dark.y, "prima di metà vita la testa è tutta nel buio (%.2f)" % deepest)
		else:
			_expect(nearest > _boss.config.gut_dark.x, "dopo, la testa è tutta fuori (%.2f)" % nearest)


# Nel motore: gli occhi nella pancia si vedono davvero, prima e dopo, e dopo si accendono anche i suoi.
func _check_eyes() -> void:
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	for shot: Array in SHOTS:
		if shot[0] not in ["prima_davanti", "dopo_davanti", "dopo_testa"]:
			continue
		_boss.set_form(shot[1] as SeekerModel.Form)
		_view = shot[2]
		_aside = _over(shot[4] if shot.size() > 4 else "")
		_look()
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		await _draw_once()
		var image: Image = get_viewport().get_texture().get_image()
		var red: int = 0
		for y: int in range(0, image.get_height(), 2):
			for x: int in range(0, image.get_width(), 2):
				var c: Color = image.get_pixel(x, y)
				red += int(c.r > 0.75 and c.g < 0.35 and c.b < 0.4)
		_expect(red > 60, "%s: gli occhi rossi si vedono (%d punti)" % [shot[0], red])
	RenderingServer.render_loop_enabled = true

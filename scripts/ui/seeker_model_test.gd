extends Node
## Vetrina del Cercatore (passi R1 e R2, docs/superpowers/specs/2026-12-29-boss-cercatore-design.md): il corpo vero e tutti i
## suoi movimenti, prima e dopo metà vita, nella radura del duello con la squadra davanti. Il gioco non lo usa ancora.
## 1 Tastoni, 2 Acqua nera, 3 Rovista, 4 Dentro, 5 Sei tu? (con Maiusc: l'agguato, prima del colpo); 6 colpito; 7 cade e si
## rialza; 8 cammina; 9 metà vita; 0 la fine; V (dopo metà vita) torna a cercare e riesce; G chi guarda; R da capo.
## C prima o dopo metà vita; Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso;
## F da vicino (la pancia, o la testa); T tempo lento; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader); -- --shots=<cartella> (--only=prima,dopo); -- --strip=<cartella>
## --only=split,die (--view=distanza,inclinazione,giro,altezza --span=da,a --count=N) un movimento a fotogrammi;
## -- --tour il giro automatico (--tour=1/8 un pezzo), da registrare con --write-movie.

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

## I colpi, nell'ordine dei tasti, e come si chiamano.
const BLOWS: Array[StringName] = [&"grope", &"spew", &"rummage", &"swallow", &"clasp"]
const BLOW_NAMES: Array[String] = ["Tastoni", "Acqua nera", "Rovista", "Dentro", "Sei tu?"]
## Dove sta chi prende il colpo, in unità del modello (TARGET e UNDER di tools/seeker_moves.py), e chi è: un mostro o il domatore.
const TARGETS: Array[Vector3] = [Vector3(0.45, 0.0, 2.9), Vector3(0.0, 0.0, 3.6), Vector3(0.3, 0.0, 2.9), Vector3(0.45, 0.0, 2.9), Vector3(0.0, 0.0, 2.4)]
const WHO: Array[int] = [0, 1, 1, 0, -1]
const STRIP: int = 12

var _stage: DuelStage
var _boss: SeekerModel
var _view: Vector4 = WIDE[0]
var _close: bool = false
## Dove si guarda, dal centro del corpo.
var _aside: Vector3 = Vector3.ZERO
## Il giro della telecamera per cui lo si vede in faccia.
var _front: float = 0.0
## Chi guarda: -1 nessuno, poi i mostri e il domatore.
var _looking: int = -1
## Chi sta davanti a lui per prendersi un colpo.
var _victim: DuelFigure
var _blow: int = -1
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
	_boss.landed.connect(_on_landed)
	_boss.started.connect(_on_started)
	_boss.turned_out.connect(func(_outside: bool) -> void: _reframe() if not _automatic else null)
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
		elif option.begins_with("--strip="):
			_take_strips.call_deferred(option.get_slice("=", 1))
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
	_carry()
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
	var number: int = key.physical_keycode - KEY_1
	if number >= 0 and number < BLOWS.size():
		_attack(number, key.shift_pressed)
		return
	match key.physical_keycode:
		KEY_6:
			_boss.hit()
		KEY_7:
			if _boss.is_down():
				_boss.rise()
			else:
				_boss.fall()
		KEY_8:
			_boss.walk(0.0 if _boss.current_movement().ends_with("walk") else _boss.walk_speed())
		KEY_9:
			if _boss.form == SeekerModel.Form.FOUND:
				_boss.reset()
			_boss.split()
			_reframe()
		KEY_0:
			_boss.die()
			_reframe()
		KEY_V:
			if _boss.is_inside():
				_boss.emerge()
			else:
				_boss.seek()
		KEY_G:
			_looking = wrapi(_looking + 1, -1, _stage.fighter_count() + 1)
			_watch(_looking)
		KEY_R:
			_boss.reset()
			_reframe()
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
	_help.text = "IL CERCATORE, %s   %s   %d fps   %d triangoli\n1 Tastoni   2 Acqua nera   3 Rovista   4 Dentro   5 Sei tu?   (con Maiusc: l'agguato)\n6 colpito   7 cade / si rialza   8 cammina   9 metà vita   0 la fine   V torna a cercare / riesce   G chi guarda%s   R da capo\nC prima / dopo metà vita    F da vicino    Q / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    T tempo lento    H scritte" % [NAMES[_boss.form], _boss.current_movement(), Engine.get_frames_per_second(), _triangles(), "" if _looking < 0 else ": " + str(_looking + 1)]


# --- Chi prende i colpi -------------------------------------------------------------------------
# Comincia un colpo: chi lo prende va a mettersi lì davanti.
func _attack(which: int, waits: bool = false) -> void:
	_free_victim()
	_blow = which
	_victim = _stage.figure_of(WHO[which])
	_victim.rush = _boss.to_global(TARGETS[which]) - _victim.home
	_boss.watch(_victim.home + _victim.rush + Vector3.UP * 1.2, _stage.figure_of(2).home)
	if waits:
		_boss.poise(BLOWS[which])
	else:
		_boss.strike(BLOWS[which])


func _free_victim() -> void:
	if _victim == null:
		return
	_victim.rush = Vector3.ZERO
	_victim.held_share = 0.0
	_victim.squeezed = Vector2.ONE
	_victim.shown = 1.0
	_victim = null
	_blow = -1


func _on_started(movement: StringName) -> void:
	if _victim != null and not movement.contains(BLOWS[_blow]):
		_free_victim()
		_watch(_looking)


func _on_landed(_movement: StringName, _which: int) -> void:
	if _victim != null and BLOWS[_blow] != &"swallow":
		_victim.recoil((_victim.home + _victim.rush - _boss.global_position).normalized() * 0.5)


func _watch(who: int) -> void:
	if who < 0:
		_boss.watch(Vector3.INF)
		return
	var figure: DuelFigure = _stage.figure_of(who if who < _stage.fighter_count() else -1)
	_boss.watch(figure.middle(), _stage.figure_of((who + 1) % _stage.fighter_count()).middle())


# Mentre fa Dentro, chi ha preso va dove va la mano, e nella pancia sparisce nel buio.
func _carry() -> void:
	if _victim == null or BLOWS[_blow] != &"swallow":
		return
	var at: Transform3D = _boss.prey()
	var high: float = (at.origin.y - _boss.global_position.y) / _boss.config.size
	var gone: float = _boss.swallowed(at.origin)
	_victim.held_share = clampf(high / 0.25, 0.0, 1.0)
	_victim.held = Transform3D(Basis(Vector3.BACK, sin(high * 2.0) * 0.5), at.origin + Vector3.UP * 0.9 * (1.0 - clampf(high / 0.5, 0.0, 1.0)))
	_victim.squeezed = Vector2.ONE.lerp(Vector2(0.72, 0.72), clampf(high, 0.0, 1.0)) * (1.0 - 0.35 * gone)
	_victim.shown = 1.0 - gone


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


# Un movimento a fotogrammi: una fila da davanti e una di fianco.
func _take_strips(folder: String) -> void:
	_automatic = true
	_boss.set_process(false)
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var view: PackedFloat64Array = _option("--view=").split_floats(",", false)
	var span: PackedFloat64Array = _option("--span=").split_floats(",", false)
	var count: int = int(_option("--count=")) if _option("--count=") != "" else STRIP
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	for movement: String in _option("--only=").split(",", false):
		var after: bool = movement.contains("out") or movement in ["die", "back"]
		_boss.set_form(SeekerModel.Form.FOUND if after else SeekerModel.Form.SEARCHING)
		_free_victim()
		for k: int in BLOWS.size():
			if movement.ends_with(BLOWS[k]):
				_attack(k)
		var base: Vector4 = Vector4(view[0], view[1], view[2], view[3]) if view.size() == 4 else WIDE[int(after)]
		var rows: int = 1 if view.size() == 4 else 2
		var sheet: Image = Image.create_empty(ceili(count / (2.0 / rows)) * 480, 540, false, Image.FORMAT_RGB8)
		var from: float = span[0] if span.size() == 2 else 0.0
		var to: float = span[1] if span.size() == 2 else _boss.length_of(movement)
		for k: int in count:
			_boss.play(movement, lerpf(from, to, k / maxf(count - 1.0, 1.0)))
			if movement.ends_with("spew"):
				_boss._water.clear()
				_boss.play(movement, 0.0)
				for step: int in roundi(lerpf(from, to, k / maxf(count - 1.0, 1.0)) * 60.0):
					_boss.advance(1.0 / 60.0)
			_carry()
			for row: int in rows:
				_view = base + Vector4(1.0 if view.is_empty() else 0.0, 0.0, 74.0 * row, 0.0)
				_look()
				await get_tree().process_frame
				_look()
				await _draw_once()
				var shot: Image = get_viewport().get_texture().get_image()
				shot.resize(480, 270, Image.INTERPOLATE_LANCZOS)
				shot.convert(Image.FORMAT_RGB8)
				var cell: Vector2i = Vector2i(k, row) if rows == 2 else Vector2i(k % ceili(count / 2.0), k / ceili(count / 2.0))
				sheet.blit_rect(shot, Rect2i(0, 0, 480, 270), Vector2i(cell.x * 480, cell.y * 270))
		sheet.save_jpg(folder.path_join(movement + ".jpg"), 0.9)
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

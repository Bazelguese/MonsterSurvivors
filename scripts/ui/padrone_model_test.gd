extends Node
## Vetrina del Padrone (passi P1 e P2, docs/superpowers/specs/2026-12-27-boss-padrone-design.md): il corpo intero
## nella radura del duello, con la squadra davanti per la misura, in piedi e a quattro zampe.
## Si guarda e basta: il gioco non lo usa ancora.
## 1 l'ordine; 2 si liscia la faccia; 3 cammina o si ferma; 4 corre o si ferma (a quattro zampe); 5 colpito;
## 6 cade o si rialza; 7 metà vita; 8 la fine; 0 da capo.
## Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso; F da vicino;
## C in piedi o a quattro zampe; T tempo lento; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader); -- --shots=<cartella> (--only=su,giu);
## -- --strip=<cartella> i movimenti a fotogrammi (--only=su_walk,...); -- --tour il giro automatico
## (--tour=1/8 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/padrone_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MOST: int = 6000
const NEAR: float = 2.5
const FAR: float = 32.0
const FOV: float = 38.0
## I pini e le pietre più alti di così spariscono da qui a tanto da lui.
const TALL: float = 1.2
const CLEAR: float = 26.0
const TURN_SPEED: float = 80.0
const SLOW: float = 0.1
## Le viste di partenza, in piedi e a quattro zampe: distanza, inclinazione, giro, a che altezza guarda.
const WIDE: Array[Vector4] = [Vector4(19.0, 2.0, -44.0, 4.7), Vector4(17.0, 4.0, -8.0, 3.0)]
const CLOSE: Array[Vector4] = [Vector4(7.5, -2.0, -40.0, 6.9), Vector4(8.0, 0.0, -14.0, 4.6)]
## Sopra quale osso si guarda da vicino.
const CLOSE_ON: Array[String] = ["head", "jawL"]
const NAMES: Array[String] = ["in piedi", "a quattro zampe"]
## Foto: nome, corpo, vista, secondo del movimento e, se non è il centro del corpo, l'osso sopra cui guarda.
const SHOTS: Array[Array] = [
	["su_davanti", 0, Vector4(23.0, 1.0, -44.0, 5.6), 0.5], ["su_lato", 0, Vector4(23.0, 1.0, 30.0, 5.6), 0.5], ["su_dietro", 0, Vector4(23.0, 3.0, 136.0, 5.4), 0.5],
	["su_volto", 0, Vector4(8.0, -2.0, -40.0, 8.3), 0.5, "head"], ["su_testa", 0, Vector4(8.0, -2.0, -40.0, 8.3), 3.4, "head"], ["su_mani", 0, Vector4(9.0, 3.0, 146.0, 4.6), 0.5], ["su_alto", 0, Vector4(24.0, 40.0, -44.0, 4.0), 0.5],
	["giu_davanti", 1, Vector4(17.0, 4.0, -36.0, 3.0), 0.5], ["giu_lato", 1, Vector4(17.0, 4.0, 32.0, 3.0), 0.5], ["giu_dietro", 1, Vector4(17.0, 6.0, 128.0, 3.0), 0.5],
	["giu_volto", 1, Vector4(5.0, 0.0, -36.0, 3.3), 1.5, "face"], ["giu_testa", 1, Vector4(6.4, 0.0, 0.0, 5.1), 3.6, "jawL"], ["giu_schiena", 1, Vector4(12.0, 34.0, 70.0, 3.4), 0.5], ["giu_alto", 1, Vector4(22.0, 45.0, -44.0, 2.0), 0.5],
]

var _stage: DuelStage
var _boss: PadroneModel
var _view: Vector4 = WIDE[0]
var _close: bool = false
## Dove si guarda, dal centro del corpo.
var _aside: Vector3 = Vector3.ZERO
var _automatic: bool = false
## Nel giro automatico: verso dove va e a che velocità.
var _ahead: Vector3 = Vector3.ZERO
var _pace: float = 0.0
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
	_boss = BODY.instantiate() as PadroneModel
	add_child(_boss)
	_boss.position = _stage.config.boss_at
	# Il davanti del corpo guarda la squadra.
	var way: Vector3 = -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z)
	_boss.paint(&"moon_direction", _stage.config.moon_direction)
	_boss.shade(&"shadow_reach", _stage.config.shadow_reach)
	_boss.shade(&"shadow_color", _stage.config.shadow_color)
	_boss.swapped.connect(_reframe)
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
	_look()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _look() -> void:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = _stage.config.boss_at + _aside + Vector3.UP * _view.w
	shot.distance = _view.x
	shot.tilt = _view.y
	shot.turn = _view.z
	shot.fov = FOV
	_stage._camera.go(shot, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	match key.physical_keycode:
		KEY_C:
			_boss.set_form(PadroneModel.Form.UPRIGHT if _boss.form == PadroneModel.Form.CRAWLING else PadroneModel.Form.CRAWLING)
			_reframe()
		KEY_1:
			_boss.order()
		KEY_2:
			_boss.smooth()
		KEY_3:
			_boss.walk(0.0 if _boss.current_movement() == PadroneModel.WALK else _boss.walk_speed())
		KEY_4:
			_boss.run(0.0 if _boss.current_movement() == PadroneModel.RUN else _boss.run_speed())
		KEY_5:
			_boss.hit()
		KEY_6:
			if _boss.is_down():
				_boss.rise()
			else:
				_boss.fall()
		KEY_7:
			_boss.split()
		KEY_8:
			_boss.die()
		KEY_0:
			_boss.reset()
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


# Quanto sta di lato un osso, da dov'è quando non si muove (se no la telecamera ballerebbe con lui).
func _over(bone: String) -> Vector3:
	if bone == "":
		return Vector3.ZERO
	var bones: Skeleton3D = _boss.bones()
	var place: Vector3 = bones.global_transform * bones.get_bone_global_rest(bones.find_bone(bone)).origin
	return (place - _boss.global_position) * Vector3(1.0, 0.0, 1.0)


func _tell() -> void:
	_help.text = "IL PADRONE, %s   %d fps   %d triangoli\nQ / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    F da vicino\n1 ordine    2 si liscia la faccia    3 cammina    4 corre    5 colpito    6 cade / si rialza    7 METÀ VITA    8 la fine    0 da capo\nC in piedi o a quattro zampe    T tempo lento    H scritte" % [NAMES[_boss.form], Engine.get_frames_per_second(), _triangles()]


func _triangles() -> int:
	return _boss.body_mesh().surface_get_array_index_len(0) / 3


# --- I movimenti a fotogrammi -------------------------------------------------------------------
const STRIP: int = 10

# Un foglio per movimento, da davanti di tre quarti e di lato: nome corpo_movimento.png.
func _take_strips(folder: String) -> void:
	_automatic = true
	_boss.set_process(false)
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var only: PackedStringArray = _option("--only=").split(",", false)
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	for form: PadroneModel.Form in [PadroneModel.Form.UPRIGHT, PadroneModel.Form.CRAWLING]:
		_boss.set_form(form)
		for movement: String in _boss.movements():
			var title: String = ["su_", "giu_"][form] + movement
			if movement == "RESET" or (not only.is_empty() and title not in only):
				continue
			var sheet: Image = Image.create_empty(STRIP * 320, 720, false, Image.FORMAT_RGB8)
			for k: int in STRIP:
				_boss.play(movement, _boss.length_of(movement) * k / (STRIP - 1.0))
				for row: int in 2:
					_view = WIDE[form] + Vector4(-1.0, 0.0, 74.0 * row, 0.0)
					_look()
					await get_tree().process_frame
					_look()
					RenderingServer.render_loop_enabled = true
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					RenderingServer.render_loop_enabled = false
					var shot: Image = get_viewport().get_texture().get_image()
					shot.resize(640, 360, Image.INTERPOLATE_LANCZOS)
					shot.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(shot, Rect2i(160, 0, 320, 360), Vector2i(k * 320, row * 360))
			sheet.save_png(folder.path_join(title + ".png"))
	get_tree().quit()


# --- Foto e giro --------------------------------------------------------------------------------
func _set_shot(shot: Array) -> void:
	_boss.set_form(shot[1] as PadroneModel.Form)
	_boss.play(PadroneModel.IDLE, shot[3])
	_view = shot[2]
	_aside = _over(shot[4] if shot.size() > 4 else "")
	_look()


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
		_set_shot(shot)
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(folder.path_join(shot[0] + ".png"))
	get_tree().quit()


func _option(start: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with(start):
			return option.trim_prefix(start)
	return ""


# Il giro da filmare: ogni pezzo è un momento, con la telecamera che gli va dietro.
func _tour(part: String) -> void:
	_automatic = true
	_boss.swapped.disconnect(_reframe)
	_help.add_theme_font_size_override(&"font_size", 38)
	_help.text = ""
	if part in ["", "1/8"]:
		_begin(PadroneModel.Form.UPRIGHT, Vector4(23.0, 0.5, -50.0, 5.8))
		_help.text = "Aspetta. Ogni tanto si liscia la faccia di lui"
		await _fly(Vector4(21.0, 0.0, -46.0, 6.0), 1.5)
		_boss.smooth()
		await _fly(Vector4(12.5, -2.0, -40.0, 7.6), 5.4)
		_help.text = "Chiama, come lui chiamava il suo cane. Nessuno viene"
		_boss.order()
		await _fly(Vector4(24.0, 0.5, -34.0, 5.6), 1.2)
		await _fly(Vector4(23.0, 0.5, -28.0, 5.4), 5.4)
	if part in ["", "2/8"]:
		_begin(PadroneModel.Form.UPRIGHT, Vector4(24.0, 1.0, 10.0, 5.6))
		_help.text = "A passeggio, col guinzaglio che non c'è"
		_travel(-5.0, 0.0, _boss.walk_speed())
		_boss.walk(_boss.walk_speed())
		await _fly(Vector4(22.0, 0.5, -42.0, 5.6), 8.0)
	if part in ["", "3/8"]:
		_begin(PadroneModel.Form.UPRIGHT, Vector4(24.0, 1.0, -42.0, 5.4))
		_help.text = "Colpito, a terra, e si rialza"
		await _fly(_view, 0.6)
		_boss.hit()
		await _fly(_view, 1.4)
		_boss.fall()
		await _fly(Vector4(20.0, 1.5, -36.0, 4.0), 4.6)
		_boss.rise()
		await _fly(Vector4(23.0, 1.0, -36.0, 5.6), 2.4)
	if part in ["", "4/8"]:
		_begin(PadroneModel.Form.UPRIGHT, Vector4(21.0, 0.0, -48.0, 5.8))
		_help.text = "Metà vita: si strappa la faccia e smette di fingere"
		await _fly(_view, 0.8)
		_boss.split()
		await _fly(Vector4(12.0, -2.0, -40.0, 7.8), 1.5)
		await _fly(Vector4(13.0, -1.0, -36.0, 7.2), 0.5)
		await _fly(Vector4(15.0, 2.0, -30.0, 3.4), 0.6)
		await _fly(Vector4(14.0, 2.0, -26.0, 3.6), 3.8)
		_help.text = "La faccia gli resta appesa al collo"
		await _fly(Vector4(7.0, 0.0, -30.0, 3.8), 3.6)
	if part in ["", "5/8"]:
		_begin(PadroneModel.Form.CRAWLING, Vector4(15.0, 3.0, 0.0, 2.8))
		_help.text = "Così ci sa camminare. E correre"
		_travel(-3.5, 0.0, _boss.walk_speed())
		_boss.walk(_boss.walk_speed())
		await _fly(Vector4(14.0, 2.0, -44.0, 2.8), 4.6)
		_travel(-19.0, 0.0, _boss.run_speed() * 0.9)
		_boss.play(PadroneModel.RUN)
		_boss.run(_boss.run_speed() * 0.9)
		_view = Vector4(17.0, 3.0, 12.0, 2.8)
		await _fly(Vector4(15.0, 2.0, -6.0, 2.8), 2.5)
		_travel(0.0, 0.0, 0.0)
		_boss.set_form(PadroneModel.Form.CRAWLING)
		_help.text = "A terra, dà le spalle alla faccia"
		_view = Vector4(15.0, 6.0, -36.0, 2.6)
		await _fly(_view, 0.6)
		_boss.fall()
		await _fly(Vector4(13.0, 9.0, -48.0, 1.9), 4.4)
		_boss.rise()
		await _fly(Vector4(15.0, 4.0, -40.0, 2.8), 2.2)
	if part in ["", "6/8"]:
		_begin(PadroneModel.Form.CRAWLING, Vector4(14.0, 2.0, -48.0, 3.2))
		_help.text = "La fine: prova a rimettersela, e non ci riesce"
		await _fly(_view, 0.5)
		_boss.die()
		await _fly(Vector4(10.5, 1.0, -42.0, 3.4), 5.6)
		_help.text = "La posa davanti a te, e aspetta un ordine"
		await _fly(Vector4(14.0, 8.0, -40.0, 1.2), 1.6)
		await _fly(Vector4(11.0, 9.0, -36.0, 0.9), 4.6)
	# In agguato, e poi il colpo: come nel duello.
	for one: Array in [["7/8", &"slamL", "«Giù!»", 0.0], ["7/8", &"sweepL", "Il manrovescio", 20.0], ["8/8", &"snapL", "«Vieni qui»", -8.0], ["8/8", &"cast", "Un colpo di tosse", 10.0]]:
		if part not in ["", one[0]]:
			continue
		_begin(PadroneModel.Form.UPRIGHT, Vector4(25.0, 0.5, -48.0 + (one[3] as float), 5.6))
		_help.text = one[2]
		_boss.play(StringName("ready_%s" % one[1]))
		await _fly(Vector4(23.0, 0.5, -44.0 + (one[3] as float), 5.6), 1.6)
		_boss.play(one[1])
		await _fly(Vector4(23.0, 0.5, -40.0 + (one[3] as float), 5.0), 3.0)
	get_tree().quit()


# Va avanti da solo: da quanto prima del suo posto comincia, quanto è girato di lato, a che velocità.
func _travel(from: float, turn: float, speed: float) -> void:
	var way: Vector3 = -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z) + deg_to_rad(turn)
	_ahead = _boss.global_basis.z.normalized()
	_pace = speed
	_boss.position = _stage.config.boss_at + _ahead * from
	_aside = _ahead * from


func _begin(form: PadroneModel.Form, view: Vector4, over: String = "") -> void:
	_travel(0.0, 0.0, 0.0)
	_boss.set_form(form)
	_aside = _over(over)
	_view = view
	_look()


func _fly(goal: Vector4, seconds: float) -> void:
	var from: Vector4 = _view
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()
		_boss.position += _ahead * _pace * get_process_delta_time()
		if _pace > 0.0:
			_aside = _boss.position - _stage.config.boss_at
		_view = from.lerp(goal, smoothstep(0.0, 1.0, gone / seconds))


# --- Controlli ----------------------------------------------------------------------------------
func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])


func _check_all() -> void:
	_automatic = true
	_boss.set_process(false)
	var names: Array[PackedStringArray] = []
	_boss.swapped.disconnect(_reframe)
	for form: PadroneModel.Form in [PadroneModel.Form.UPRIGHT, PadroneModel.Form.CRAWLING]:
		_boss.set_form(form)
		_check_body(NAMES[form])
		_check_idle(NAMES[form])
		var found: PackedStringArray = []
		for k: int in _boss.bones().get_bone_count():
			found.append(_boss.bones().get_bone_name(k))
		found.sort()
		names.append(found)
	_expect(names[0] == names[1], "le due posizioni hanno le stesse %d ossa" % names[0].size())
	_check_stride(PadroneModel.Form.UPRIGHT, PadroneModel.WALK)
	_check_stride(PadroneModel.Form.CRAWLING, PadroneModel.WALK)
	_check_stride(PadroneModel.Form.CRAWLING, PadroneModel.RUN)
	_check_returns()
	_check_falls()
	_check_split()
	_check_end()
	if DisplayServer.get_name() != "headless":
		await _check_eyes()
	OS.remove_logger(_errors)
	_expect(_errors.count + _errors.engine == 0, "nessun errore in tutta la prova, di script o del motore %s %s" % [_errors.first, _errors.first_engine])
	print("Il Padrone: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_body(who: String) -> void:
	_expect(_triangles() <= MOST, "%s: %d triangoli (al massimo %d)" % [who, _triangles(), MOST])
	var arrays: Array = _boss.body_mesh().surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var low: float = INF
	var high: float = -INF
	for p: Vector3 in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	_expect(absf(low) < 0.06, "%s: poggia a terra (%.3f)" % [who, low])
	print("     alto %.1f nel gioco" % ((high - low) * _boss.config.size))
	var shown: int = 0
	for body: Node3D in _boss._bodies:
		shown += int(body.visible)
	_expect(shown == 1, "%s: se ne vede uno solo" % who)


# Fermo respira: piedi e mani a terra restano dove sono, la testa si muove, e il giro si chiude senza scatti.
func _check_idle(who: String) -> void:
	var steady: PackedStringArray = ["footL", "footR"]
	if _boss.form == PadroneModel.Form.CRAWLING:
		steady.append_array(["handL", "handR"])
	_boss.play(PadroneModel.IDLE)
	var began: Dictionary[String, Vector3] = {}
	for bone: String in steady:
		began[bone] = _boss.bone_place(bone)
	var head: Vector3 = _boss.bone_place("jawL")
	var last: Vector3 = head
	var slides: float = 0.0
	var moves: float = 0.0
	var jump: float = 0.0
	var frames: int = roundi(_boss._players[_boss.form].get_animation(PadroneModel.IDLE).length * 60.0)
	for k: int in frames + 5:
		_boss.advance(1.0 / 60.0)
		for bone: String in steady:
			slides = maxf(slides, _boss.bone_place(bone).distance_to(began[bone]))
		var now: Vector3 = _boss.bone_place("jawL")
		moves = maxf(moves, now.distance_to(head))
		jump = maxf(jump, now.distance_to(last))
		last = now
	_expect(slides < 0.02, "%s, fermo: chi poggia a terra non scivola (%.3f)" % [who, slides])
	_expect(moves > 0.1, "%s, fermo: la testa si muove (%.2f)" % [who, moves])
	_expect(jump < 0.25, "%s, fermo: nessuno scatto, nemmeno quando ricomincia (%.2f a fotogramma)" % [who, jump])
	_boss.on_sim_speed_changed(0.0)
	var before: Vector3 = _boss.bone_place("jawL")
	_boss._process(0.5)
	_expect(_boss.bone_place("jawL") == before, "%s: col gioco fermo sta fermo anche lui" % who)
	_boss.on_sim_speed_changed(1.0)


# Camminando ogni piede a terra resta fermo sul terreno: il corpo va avanti alla velocità che gli si dice.
func _check_stride(form: PadroneModel.Form, movement: StringName) -> void:
	_boss.set_form(form)
	var running: bool = movement == PadroneModel.RUN
	var speed: float = (_boss.run_speed() if running else _boss.walk_speed()) * 1.25
	if running:
		_boss.run(speed)
	else:
		_boss.walk(speed)
	for k: int in 60:
		_boss.advance(1.0 / 60.0)
	var feet: PackedStringArray = ["footL", "footR"]
	var ahead: Vector3 = _boss.global_basis.z.normalized()
	var ground: Dictionary[String, float] = {}
	var frames: int = ceili(_boss.length_of(movement) / 1.25 * 60.0)
	for pass_: int in 2:      # prima si impara quanto sta in basso quando poggia, poi si guarda
		var last: Dictionary[String, Vector3] = {}
		var slides: float = 0.0
		var held: int = 0
		for k: int in frames:
			_boss.advance(1.0 / 60.0)
			for bone: String in feet:
				var now: Vector3 = _boss.bone_place(bone)
				if pass_ == 0:
					ground[bone] = minf(ground.get(bone, INF), now.y)
				elif last.has(bone) and now.y < ground[bone] + 0.03 and last[bone].y < ground[bone] + 0.03:
					slides += (now - last[bone]).dot(ahead) + speed / 60.0
					held += 1
				last[bone] = now
		if pass_ == 1:
			var share: float = absf(slides) / maxf(held * speed / 60.0, 0.001)
			_expect(held > 5 and share < 0.12, "%s, %s: i piedi a terra non pattinano (%.0f%% della strada, %d fotogrammi)" % [NAMES[form], movement, share * 100.0, held])
	if running:
		_boss.run(0.0)
	else:
		_boss.walk(0.0)
	_expect(_boss.current_movement() == PadroneModel.IDLE, "%s, %s: a velocità zero si ferma" % [NAMES[form], movement])


# Ogni gesto finisce e torna fermo da solo, senza scatti nel passaggio.
func _check_returns() -> void:
	for one: Array in [[0, PadroneModel.ORDER], [0, PadroneModel.SMOOTH], [0, PadroneModel.HIT], [1, PadroneModel.HIT]]:
		_boss.set_form(one[0] as PadroneModel.Form)
		_run_for(1.0)
		_boss.call(one[1])
		var began: bool = _boss.current_movement() == one[1]
		var jump: float = _run_for(_boss.length_of(one[1]) + 0.6)
		_expect(began and _boss.current_movement() == PadroneModel.IDLE, "%s, %s: finisce e torna fermo" % [NAMES[one[0]], one[1]])
		# in piedi, quando gli scappa la bestia, crolla in un lampo: è voluto
		var most: float = 1.8 if one[0] == 0 else 1.2
		_expect(jump < most, "%s, %s: nessuno scatto (%.2f a fotogramma)" % [NAMES[one[0]], one[1], jump])
	_boss.set_form(PadroneModel.Form.CRAWLING)
	_boss.order()
	_expect(_boss.current_movement() == PadroneModel.IDLE, "a quattro zampe non dà ordini")


# Avanti di tanti secondi: il pezzo di strada più lungo fatto in un fotogramma da testa e mani.
func _run_for(seconds: float) -> float:
	var watched: PackedStringArray = ["head", "handL", "handR", "chest"]
	var last: Dictionary[String, Vector3] = {}
	var most: float = 0.0
	for k: int in roundi(seconds * 60.0):
		for bone: String in watched:
			last[bone] = _boss.bone_place(bone)
		_boss.advance(1.0 / 60.0)
		for bone: String in watched:
			most = maxf(most, last[bone].distance_to(_boss.bone_place(bone)))
	return most


func _check_falls() -> void:
	for form: PadroneModel.Form in [PadroneModel.Form.UPRIGHT, PadroneModel.Form.CRAWLING]:
		_boss.set_form(form)
		_run_for(0.5)
		var landed: Array[float] = []
		var note: Callable = func() -> void: landed.append(_boss._since)
		_boss.touched_down.connect(note)
		var tall: float = _boss.bone_place("chest").y
		_boss.fall()
		_run_for(4.0)
		_boss.touched_down.disconnect(note)
		var low: float = _boss.bone_place("chest").y
		_expect(landed.size() == 1 and _boss.is_down(), "%s: cade, lo dice una volta e resta a terra" % NAMES[form])
		_expect(low < tall * 0.75, "%s: a terra è più basso (%.1f, era %.1f)" % [NAMES[form], low, tall])
		_boss.hit()
		_expect(_boss.is_down(), "%s: colpito a terra resta a terra" % NAMES[form])
		_boss.rise()
		_run_for(_boss.length_of(PadroneModel.RISE) + 0.5)
		_expect(absf(_boss.bone_place("chest").y - tall) < 0.3, "%s: si rialza alto com'era" % NAMES[form])


# Metà vita: il corpo cambia una volta sola, dove il primo finisce comincia il secondo, e i brandelli lo coprono.
func _check_split() -> void:
	_boss.reset()
	_run_for(0.5)
	var seen: Array[int] = []
	var note: Callable = func() -> void: seen.append(_boss._shreds.flying())
	_boss.swapped.connect(note)
	_boss.split()
	_expect(_boss.current_movement() == PadroneModel.TEAR, "metà vita: comincia strappandosi la faccia")
	var before: Dictionary[String, Vector3] = {}
	while seen.is_empty():
		for bone: String in ["chest", "hips", "handL", "handR"]:
			before[bone] = _boss.bone_place(bone)
		_boss.advance(1.0 / 60.0)
	var most: float = 0.0
	for bone: String in before:
		var step: float = before[bone].distance_to(_boss.bone_place(bone))
		print("     %s si sposta di %.2f nel cambio" % [bone, step])
		most = maxf(most, step)
	_expect(_boss.form == PadroneModel.Form.CRAWLING and seen[0] > _boss.config.shreds / 2, "metà vita: è a quattro zampe, con %d brandelli in volo" % seen[0])
	_expect(most < 1.6, "metà vita: il secondo corpo comincia dove finiva il primo (%.2f)" % most)
	_run_for(_boss.length_of(PadroneModel.LAND) + 0.5)
	_expect(_boss.current_movement() == PadroneModel.IDLE and _boss._shreds.flying() == 0 and seen.size() == 1, "metà vita: poi sta fermo, i brandelli sono spariti e il cambio è stato uno")
	_boss.split()
	_expect(_boss.current_movement() == PadroneModel.IDLE, "metà vita: una volta sola")
	_boss.swapped.disconnect(note)


# La fine: resta accucciato, la faccia posata davanti, gli occhi spenti; da capo torna intero.
func _check_end() -> void:
	_boss.set_form(PadroneModel.Form.CRAWLING)
	_boss.die()
	_run_for(_boss.length_of(PadroneModel.DIE) + 2.0)
	var glow: Vector3 = _boss._paints[_boss.form].get_shader_parameter(&"eye_boost")
	_expect(_boss.current_movement() == PadroneModel.DIE and glow.length() < 0.01, "la fine: resta lì, con gli occhi spenti")
	_expect(_boss.bone_place("face").y < 1.4, "la fine: la faccia è posata a terra (%.2f)" % _boss.bone_place("face").y)
	_boss.reset()
	glow = _boss._paints[_boss.form].get_shader_parameter(&"eye_boost")
	_expect(_boss.form == PadroneModel.Form.UPRIGHT and glow == _boss.config.eye_boost, "da capo: in piedi, con gli occhi accesi")


# Gli occhi rossi si vedono da davanti in tutte e due le posizioni: in piedi attraverso i buchi della faccia.
func _check_eyes() -> void:
	_help.visible = false
	for shot: Array in SHOTS:
		if shot[0] not in ["su_volto", "giu_testa"]:
			continue
		_set_shot(shot)
		for k: int in 3:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		var red: int = 0
		for x: int in range(0, image.get_width(), 2):
			for y: int in range(0, image.get_height(), 2):
				var c: Color = image.get_pixel(x, y)
				red += int(c.r > 0.75 and c.g < 0.35 and c.b < 0.35)
		_expect(red > 40, "%s: gli occhi rossi si vedono (%d punti)" % [shot[0], red])

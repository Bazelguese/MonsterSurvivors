extends Node
## Vetrina del Coro (passo C1, docs/superpowers/specs/2026-12-27-boss-coro-design.md): il corpo fatto di
## maschere e il suo volto grande, nella radura del duello, con la squadra davanti per la misura.
## Si guarda e basta: il gioco non lo usa ancora.
## Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso; F da vicino;
## C corpo o volto grande; 1-3 le espressioni del volto; Tab chi guardano; M le bocche; G l'enigma;
## H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per gli shader; --part=1/2 un pezzo);
## -- --shots=<cartella> (--only=corpo,volto); -- --tour il giro automatico (--tour=1/4 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/choir_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MOST_MASK: int = 560
const MOST_BODY: int = 20000
const MOST_FACE: int = 15000
const MOST_MILLISECONDS: float = 4.0
## Due maschere possono sfiorarsi per così tanti secondi mentre si scambiano di posto, e in così poche volte su 12 viste.
const PASSING: float = 0.8
const MOST_BRUSHED: int = 1
const NEAR: float = 3.0
const FAR: float = 32.0
const FOV: float = 40.0
## I pini e le pietre più alti di così spariscono da qui a tanto da lui.
const TALL: float = 1.2
const CLEAR: float = 26.0
const TURN_SPEED: float = 80.0
## Le viste di partenza: distanza, inclinazione, giro, a che altezza guarda.
const WIDE: Vector4 = Vector4(19.0, 4.0, -44.0, 4.2)
const CLOSE: Vector4 = Vector4(6.5, 0.0, -48.0, 6.6)
const FACE: Vector4 = Vector4(20.0, 0.0, -48.0, 5.2)
const LOOKS: Array[String] = ["calmo", "bocca spalancata", "sorride"]
## Gli elementi dell'enigma da far vedere.
const RIDDLES: Array[Color] = [Color(0.35, 0.85, 1.0), Color(0.45, 1.0, 0.35), Color(1.0, 0.85, 0.2)]
## Foto: nome, volto grande, vista, espressione, chi guardano (-1 = la telecamera), bocche, enigma.
const SHOTS: Array[Array] = [
	["corpo_lontano", false, Vector4(19.0, 4.0, -44.0, 4.2), 0, -1, 0.0, -1],
	["corpo_intero", false, Vector4(15.0, 2.0, -44.0, 4.4), 0, -1, 0.0, -1],
	["corpo_mani", false, Vector4(4.5, 2.0, -36.0, 7.0), 0, -1, 0.0, -1],
	["corpo_fianco", false, Vector4(15.0, 4.0, 20.0, 4.4), 0, 0, 0.0, -1],
	["corpo_vicino", false, Vector4(6.5, 0.0, -48.0, 7.0), 0, -1, 0.0, -1],
	["corpo_spire", false, Vector4(9.0, 12.0, -48.0, 2.0), 0, -1, 0.0, -1],
	["corpo_lato", false, Vector4(19.0, 4.0, 46.0, 4.2), 0, -1, 0.0, -1],
	["corpo_dietro", false, Vector4(19.0, 6.0, 136.0, 4.2), 0, -1, 0.0, -1],
	["corpo_alto", false, Vector4(26.0, 45.0, -44.0, 3.0), 0, -1, 0.0, -1],
	["corpo_mostro", false, Vector4(19.0, 5.0, -44.0, 4.2), 0, 0, 0.0, -1],
	["corpo_canta", false, Vector4(12.0, 0.0, -48.0, 5.6), 0, -1, 1.0, -1],
	["corpo_enigma", false, Vector4(12.0, 0.0, -48.0, 5.6), 0, -1, 0.0, 0],
	["volto_calmo", true, Vector4(20.0, 0.0, -48.0, 5.2), 0, -1, 0.0, -1],
	["volto_spalancato", true, Vector4(20.0, 0.0, -48.0, 5.2), 1, -1, 1.0, -1],
	["volto_sorride", true, Vector4(20.0, 0.0, -48.0, 5.2), 2, -1, 0.0, -1],
	["volto_squadra", true, Vector4(25.0, 6.0, -20.0, 5.0), 0, 0, 0.0, -1],
	["volto_vicino", true, Vector4(8.0, 0.0, -48.0, 6.6), 0, -1, 0.0, -1],
	["volto_alto", true, Vector4(28.0, 45.0, -44.0, 4.0), 0, -1, 0.0, -1],
	["volto_fianco", true, Vector4(20.0, 4.0, 40.0, 5.2), 0, 0, 0.0, -1],
	["volto_dietro", true, Vector4(20.0, 6.0, 136.0, 5.2), 0, 0, 0.0, -1],
]

var _stage: DuelStage
var _choir: ChoirModel
var _view: Vector4 = WIDE
var _close: bool = false
var _automatic: bool = false
var _on: int = -1
var _singing: bool = false
var _open: float = 0.0
var _riddle: int = -1
var _help: Label
var _checks: int = 0
var _wrong: int = 0
var _faces: Dictionary[Mesh, PackedVector3Array] = {}
var _rims: Dictionary[Mesh, PackedVector3Array] = {}
var _hands: Dictionary[Mesh, PackedVector3Array] = {}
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
	_choir = BODY.instantiate() as ChoirModel
	add_child(_choir)
	_choir.position = _stage.config.boss_at
	# Il davanti del corpo guarda la squadra.
	var way: Vector3 = -_stage.config.line()
	_choir.rotation.y = atan2(way.x, way.z)
	_choir.paint(&"moon_direction", _stage.config.moon_direction)
	_choir.shade(&"shadow_reach", _stage.config.shadow_reach)
	_choir.shade(&"shadow_color", _stage.config.shadow_color)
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
	_choir.reset()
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
		_open = move_toward(_open, float(_singing), delta * 3.0)
		_choir.open_mouths(_open)
		_tell()
	_look()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _look() -> void:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = _stage.config.boss_at + Vector3.UP * _view.w
	shot.distance = _view.x
	shot.tilt = _view.y
	shot.turn = _view.z
	shot.fov = FOV
	_stage._camera.go(shot, 0.0)
	_choir.see_from(shot.eye())
	if _on < 0:
		_choir.watch_viewer()
	else:
		_choir.watch(_stage.figure_of(_on).home + Vector3.UP * 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	match key.physical_keycode:
		KEY_C:
			_choir.set_form(ChoirModel.Form.BODY if _is_face() else ChoirModel.Form.FACE)
			_reframe()
		KEY_F:
			_close = not _close
			_reframe()
		KEY_1, KEY_2, KEY_3:
			_choir.set_expression((key.physical_keycode - KEY_1) as ChoirModel.Look)
		KEY_TAB:
			_on = _on + 1 if _on < _monsters() else -1
		KEY_M:
			_singing = not _singing
		KEY_G:
			_riddle = _riddle + 1 if _riddle < RIDDLES.size() - 1 else -1
			_show_riddle()
		KEY_H:
			_help.visible = not _help.visible


func _is_face() -> bool:
	return _choir.form == ChoirModel.Form.FACE


# Cambia distanza e altezza, ma resta dalla parte da cui si guardava.
func _reframe() -> void:
	var goal: Vector4 = CLOSE if _close else (FACE if _is_face() else WIDE)
	_view = Vector4(goal.x, goal.y, _view.z, goal.w)


func _show_riddle() -> void:
	if _riddle < 0:
		_choir.unmark()
	else:
		_choir.mark(RIDDLES[_riddle])


func _tell() -> void:
	_help.text = "IL CORO   %d fps   %d maschere, %d triangoli\nQ / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    F da vicino\nC corpo o volto grande    1 calmo  2 bocca spalancata  3 sorride    TAB guardano: %s\nM cantano    G l'enigma: una maschera colorata    H scritte" % [
			Engine.get_frames_per_second(), _choir.masks_shown(), _choir.triangles(), "te" if _on < 0 else ("il domatore" if _on == _monsters() else "un mostro")]


func _monsters() -> int:
	return CLASS.field_monsters


# --- Foto e giro --------------------------------------------------------------------------------
func _set_shot(shot: Array) -> void:
	_view = shot[2]
	_on = shot[4]
	_choir.set_expression(shot[3] as ChoirModel.Look)
	_choir.open_mouths(shot[5])
	_riddle = shot[6]
	_show_riddle()
	_look()
	if (shot[0] as String) in ["volto_fianco", "volto_dietro"]:
		_choir.see_from(_stage.figure_of(0).home + Vector3.UP * 4.0)
	_choir.set_form(ChoirModel.Form.FACE if shot[1] else ChoirModel.Form.BODY)


func _take_shots(folder: String) -> void:
	_automatic = true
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


# Il giro da filmare: attorno al corpo e chi guardano; da vicino, il canto, l'enigma; il volto grande.
func _tour(part: String) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 38)
	_help.text = ""
	_view = WIDE
	_look()
	_choir.reset()
	if part in ["", "1/4"]:
		_help.text = "Gli giri attorno: le facce scivolano sulla stoffa e ti seguono"
		await _fly(Vector4(16.0, 4.0, 316.0, 4.4), 10.0)
	if part in ["", "2/4"]:
		_view = Vector4(20.0, 5.0, 14.0, 4.0)
		_look()
		_choir.reset()
		await _fly(_view, 1.2)
		_help.text = "Guardano un mostro. Una arriva dopo"
		_on = 0
		await _fly(Vector4(18.0, 5.0, 14.0, 4.2), 2.8)
		_help.text = "Ogni faccia è retta da una mano. Di chi sia non si vede"
		await _fly(Vector4(9.0, 4.0, 16.0, 5.6), 2.4)
		await _fly(Vector4(8.0, 3.0, 30.0, 5.0), 3.2)
		_help.text = "Guardano il domatore"
		_on = _monsters()
		await _fly(Vector4(18.0, 5.0, 14.0, 4.2), 2.4)
		_help.text = "Tornano a guardare te"
		_on = -1
		await _fly(Vector4(18.0, 5.0, 14.0, 4.2), 2.0)
	if part in ["", "3/4"]:
		_help.text = "Da vicino"
		_on = -1
		_view = Vector4(13.0, 2.0, -44.0, 5.4)
		await _fly(CLOSE, 3.0)
		await _fly(CLOSE + Vector4(0.0, 0.0, 22.0, 0.0), 3.0)
		_help.text = "Le bocche si aprono piano"
		await _fly(Vector4(10.0, 1.0, -44.0, 6.2), 1.2)
		for k: int in 90:
			_choir.open_mouths(sin(PI * k / 89.0))
			await get_tree().process_frame
		_help.text = "L'enigma: una maschera del colore dell'elemento"
		_choir.mark(RIDDLES[0])
		await _fly(Vector4(12.0, 2.0, -40.0, 5.8), 2.6)
		_choir.unmark()
	if part in ["", "4/4"]:
		_on = -1
		_choir.set_form(ChoirModel.Form.FACE)
		_view = Vector4(20.0, 0.0, -48.0, 5.2)
		_help.text = "Il volto di metà vita (fermo: come si forma arriva col passo C2)"
		await _fly(_view, 2.4)
		_help.text = "Cambia espressione voltando le maschere"
		_choir.set_expression(ChoirModel.Look.GAPE)
		await _fly(_view, 2.0)
		_choir.set_expression(ChoirModel.Look.CALM)
		await _fly(_view, 1.2)
		_choir.set_expression(ChoirModel.Look.SMILE)
		await _fly(_view, 2.2)
		_choir.set_expression(ChoirModel.Look.CALM)
		_help.text = "Anche lui si gira verso di te"
		await _fly(Vector4(24.0, 6.0, 20.0, 5.0), 4.5)
	get_tree().quit()


func _fly(goal: Vector4, seconds: float) -> void:
	var from: Vector4 = _view
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()
		_view = from.lerp(goal, smoothstep(0.0, 1.0, gone / seconds))


# --- Controlli ----------------------------------------------------------------------------------
func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])


func _check_all() -> void:
	_automatic = true
	_choir.set_process(false)
	var part: String = _option("--part=")
	if part != "2/2":
		_check_weight()
		_check_gaze()
		_check_late()
		_check_time()
		_check_face()
	if part != "1/2":
		_check_touching()
	if DisplayServer.get_name() != "headless":
		for shot: int in [0, 9]:
			_set_shot(SHOTS[shot])
			await RenderingServer.frame_post_draw
	OS.remove_logger(_errors)
	_expect(_errors.count + _errors.engine == 0, "nessun errore in tutta la prova, di script o del motore %s %s" % [_errors.first, _errors.first_engine])
	print("Il Coro, il corpo: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _steps(seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		_choir.advance(1.0 / 60.0)


func _check_weight() -> void:
	for face: bool in [false, true]:
		_choir.set_form(ChoirModel.Form.FACE if face else ChoirModel.Form.BODY)
		var most: int = MOST_FACE if face else MOST_BODY
		_expect(_choir.triangles() <= most, "%s: %d maschere, %d triangoli (al massimo %d)" % ["il volto" if face else "il corpo", _choir.masks_shown(), _choir.triangles(), most])
		var began: int = Time.get_ticks_usec()
		_steps(1.0)
		var spent: float = (Time.get_ticks_usec() - began) / 60000.0
		_expect(spent < MOST_MILLISECONDS, "%s: i suoi conti costano %.2f millesimi di secondo a fotogramma (al massimo %.0f)" % ["il volto" if face else "il corpo", spent, MOST_MILLISECONDS])
	_choir.set_form(ChoirModel.Form.BODY)
	_expect(_choir._count(_choir.mask_mesh(0)) <= MOST_MASK, "una maschera ha %d triangoli" % _choir._count(_choir.mask_mesh(0)))


# Di quanti gradi la faccia i guarda lontano da questo punto (nel suo spazio).
func _off(i: int, point: Vector3) -> float:
	var place: Transform3D = _choir.mask_place(i)
	return rad_to_deg(place.basis.z.angle_to(point - place.origin))


func _worst(point: Vector3) -> float:
	var out: float = 0.0
	for i: int in _choir.masks_shown():
		if i != _choir.config.late:
			out = maxf(out, _off(i, point))
	return out


func _check_gaze() -> void:
	_on = -1
	_choir.set_form(ChoirModel.Form.BODY)
	for view: Vector2 in [Vector2(-44.0, 4.0), Vector2(46.0, 0.0), Vector2(136.0, 20.0), Vector2(-134.0, 45.0), Vector2(0.0, 65.0)]:
		_view = Vector4(17.0, view.y, view.x, 4.2)
		_look()
		_steps(4.0)
		_expect(_worst(_choir._eye) < 3.0, "ti guardano tutte da %.0f gradi, %.0f in alto (la peggiore %.1f gradi)" % [view.x, view.y, _worst(_choir._eye)])
		# E stanno dalla tua parte: sul collo nessuna resta nascosta dietro.
		var hidden: int = 0
		for i: int in _choir.config.neck_count:
			var place: Vector3 = _choir.mask_place(i).origin
			var spot: Vector3 = _choir.spine_at(_choir._seats[i].x)
			var to: Vector3 = _choir._eye - spot
			# Dietro = coperta dalla stoffa: più indietro del suo mezzo spessore.
			if (place - spot).dot(to.normalized()) < -0.5 * _choir.girth_at(_choir._seats[i].x):
				hidden += 1
		_expect(hidden == 0, "e sul collo nessuna resta dietro (%d)" % hidden)


func _check_late() -> void:
	var late: int = _choir.config.late
	_view = WIDE
	_on = -1
	_look()
	_choir.reset()
	_on = 0
	_look()
	var target: Vector3 = _choir._watched
	_steps(0.3)
	_expect(_worst(target) < 8.0 and _off(late, target) > 15.0, "cambiano bersaglio insieme, una no (le altre %.1f gradi, lei %.1f)" % [_worst(target), _off(late, target)])
	_steps(1.2)
	_expect(_off(late, target) < 4.0, "poi arriva anche lei (%.1f)" % _off(late, target))
	_on = -1


func _check_time() -> void:
	_look()
	_choir.reset()
	_choir.on_sim_speed_changed(0.0)
	var before: Transform3D = _choir.mask_place(3)
	_view.z += 90.0
	_look()
	_choir._process(0.5)
	_expect(_choir.mask_place(3) == before, "col gioco fermo sta fermo anche lui")
	_choir.on_sim_speed_changed(1.0)
	_choir._process(0.5)
	_expect(_choir.mask_place(3) != before, "e poi riprende")


func _check_face() -> void:
	_view = FACE
	_look()
	_choir.set_expression(ChoirModel.Look.CALM)
	_choir.set_form(ChoirModel.Form.FACE)
	var dark: Array[int] = []
	var moved: Array[int] = []
	var calm: PackedVector2Array = _choir._spots.duplicate()
	for look: int in 3:
		_choir.set_expression(look as ChoirModel.Look)
		_steps(1.0)
		var count: int = 0
		for i: int in _choir.masks_shown():
			count += int(_choir.faces_shown(i) < 0.5)
		dark.append(count)
		var gone: int = 0
		for i: int in calm.size():
			gone += int(calm[i].distance_to(_choir._spots[i]) > _choir.face.size * 0.3)
		moved.append(gone)
	_expect(dark[1] > dark[0] and dark[2] != dark[0], "il volto cambia voltando le maschere (di schiena: %d calmo, %d spalancato, %d sorride)" % dark)
	_expect(moved[1] > 20 and moved[2] > 20, "e spostandole (%d spalancato, %d sorride)" % [moved[1], moved[2]])
	_expect(_choir.eyes().size() == 2 and _choir.eyes()[0].y > 6.0, "gli occhi del boss sono due, in alto")
	_choir.set_expression(ChoirModel.Look.CALM)


# Da ogni parte e in movimento: nessuna maschera ne buca un'altra, entra nella stoffa o va sotto terra.
func _check_touching() -> void:
	# Il corpo che guarda te, un mostro e il domatore; il volto nelle sue tre espressioni.
	for round_of: int in 6:
		if _option("--round=") != "" and int(_option("--round=")) != round_of:
			continue
		var face: bool = round_of >= 3
		_on = [-1, 0, _monsters(), -1, -1, -1][round_of]
		_choir.set_expression(maxi(round_of - 3, 0) as ChoirModel.Look)
		var pierced: Dictionary[Vector2i, int] = {}
		var brushed: int = 0
		var inside: Dictionary[int, float] = {}
		var crossed: Dictionary[Vector2i, int] = {}
		var lowest: float = INF
		# Da dove si comincia a girargli attorno: --from=giro,inclinazione per provarne altri.
		var from: PackedFloat64Array = _option("--from=").split_floats(",", false)
		_view = (FACE if face else WIDE) + (Vector4(0.0, from[1], from[0], 0.0) if from.size() == 2 else Vector4.ZERO)
		_look()
		_choir.set_form(ChoirModel.Form.FACE if face else ChoirModel.Form.BODY)
		_choir.reset()
		for step: int in 12:
			# Gli si gira attorno, con uno scatto a metà.
			_view.z += 160.0 if step == 6 else 24.0
			_look()
			_steps(2.5)
			var now: Dictionary[Vector2i, int] = {}
			_touching(now)
			var arms: Dictionary[Vector2i, int] = {}
			if not face:
				_arms_through(arms)
				_hands_through(arms)
			if not now.is_empty() or not arms.is_empty():
				# Due che si scambiano di posto si sfiorano: conta chi, un attimo dopo, è ancora dentro.
				_steps(PASSING)
				var after: Dictionary[Vector2i, int] = {}
				_touching(after)
				# Lo stesso per un braccio che sta girando attorno a una faccia.
				var still: Dictionary[Vector2i, int] = {}
				if not face:
					_arms_through(still)
					_hands_through(still)
				for pair: Vector2i in arms:
					if still.has(pair):
						crossed[pair] = crossed.get(pair, 0) + 1
				for pair: Vector2i in now:
					if after.has(pair):
						pierced[pair] = pierced.get(pair, 0) + 1
					else:
						brushed += 1
			for i: int in _choir.masks_shown():
				var place: Transform3D = _choir.mask_place(i)
				for point: Vector3 in _rim_of(i):
					var at: Vector3 = place * point
					lowest = minf(lowest, at.y)
					if not face:
						for k: int in 41:
							var deep: float = _choir.girth_at(k / 40.0) * 0.9 - at.distance_to(_choir.spine_at(k / 40.0))
							if deep > 0.0:
								inside[i] = maxf(inside.get(i, 0.0), deep)
		var name: String = ["corpo", "corpo che guarda un mostro", "corpo che guarda il domatore", "volto calmo", "volto spalancato", "volto che sorride"][round_of]
		# Per capire chi tocca chi.
		if "--pairs" in OS.get_cmdline_user_args():
			for pair: Vector2i in pierced:
				print(pair, " ", pierced[pair], " ", Vector2(_choir._cells[pair.x], _choir._cells[pair.y]) if face else (_choir._seats[pair.y] - _choir._seats[pair.x]), " profondita ", _choir.mask_place(pair.x).basis.z.normalized().dot(_choir.mask_place(pair.y).origin - _choir.mask_place(pair.x).origin), " mostra ", _choir.faces_shown(pair.x), " ", _choir.faces_shown(pair.y), " y ", _choir.mask_place(pair.x).origin.y)
			for i: int in inside:
				print("stoffa ", i, " ", inside[i], " ", _choir._offs[i])
		_expect(pierced.is_empty(), "%s: nessuna maschera resta dentro un'altra (%d coppie: %s; %d si sfiorano passando)" % [name, pierced.size(), str(pierced).left(300), brushed])
		_expect(brushed <= MOST_BRUSHED, "%s: di passaggio si sfiorano al massimo in %d" % [name, MOST_BRUSHED])
		if not face:
			_expect(crossed.is_empty(), "%s: nessun braccio e nessuna mano entrano in un'altra faccia (%d: %s)" % [name, crossed.size(), str(crossed).left(300)])
		_expect(inside.is_empty(), "%s: nessuna entra nella stoffa (%s)" % [name, str(inside).left(300)])
		_expect(lowest > 0.0, "%s: nessuna va sotto terra (la più bassa a %.2f)" % [name, lowest])


# La faccia di una maschera, senza mano e braccio: i suoi triangoli (tre punti l'uno) e il contorno, in ordine.
func _face_of(i: int) -> PackedVector3Array:
	var mesh: Mesh = _choir.mask_mesh(i)
	if not _faces.has(mesh):
		var arrays: Array = mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var moves: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var face: PackedVector3Array = PackedVector3Array()
		var rim: Array[Vector3] = []
		_hands[mesh] = _hand_edges(points, moves, arrays[Mesh.ARRAY_INDEX])
		for at: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			if moves[at].x > ChoirModel.LIMB_FROM:
				continue
			face.append(points[at])
			if absf(points[at].z) < 0.002 and not rim.any(func(q: Vector3) -> bool: return q.distance_to(points[at]) < 0.001):
				rim.append(points[at])
		rim.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.y, a.x) < atan2(b.y, b.x))
		_faces[mesh] = face
		_rims[mesh] = PackedVector3Array(rim)
	return _faces[mesh]


# I lati dei triangoli della mano di una maschera (due punti l'uno), ognuno una volta sola.
func _hand_edges(points: PackedVector3Array, moves: PackedVector2Array, order: PackedInt32Array) -> PackedVector3Array:
	var edges: PackedVector3Array = PackedVector3Array()
	var seen: Dictionary[Vector3, bool] = {}
	for at: int in range(0, order.size(), 3):
		if absf(moves[order[at]].x - 100.0) > 0.5:
			continue
		for side: int in 3:
			var a: Vector3 = points[order[at + side]]
			var b: Vector3 = points[order[at + (side + 1) % 3]]
			var middle: Vector3 = ((a + b) * 0.5).snapped(Vector3.ONE * 0.0005)
			if not seen.has(middle):
				seen[middle] = true
				edges.append(a)
				edges.append(b)
	return edges


# Le mani che entrano nella faccia di un'altra maschera.
func _hands_through(crossed: Dictionary[Vector2i, int]) -> void:
	for i: int in _choir.masks_shown():
		_face_of(i)
		var hand: PackedVector3Array = _hands[_choir.mask_mesh(i)]
		for j: int in _choir.masks_shown():
			var mine: Transform3D = _choir.mask_place(i)
			var other: Transform3D = _choir.mask_place(j)
			if i == j or mine.origin.distance_to(other.origin) > 1.2 * mine.basis.x.length():
				continue
			var into: Transform3D = other.affine_inverse() * mine
			var face: PackedVector3Array = _face_of(j)
			var hit: bool = false
			for k: int in range(0, hand.size(), 2):
				var a: Vector3 = into * hand[k]
				var b: Vector3 = into * hand[k + 1]
				if maxf(a.z, b.z) < 0.0 or minf(a.z, b.z) > 0.42 or minf(absf(a.x), absf(b.x)) > 0.4 or minf(absf(a.y), absf(b.y)) > 0.52:
					continue
				for q: int in range(0, face.size(), 3):
					if Geometry3D.segment_intersects_triangle(a, b, face[q], face[q + 1], face[q + 2]) != null:
						hit = true
						break
				if hit:
					break
			if hit:
				crossed[Vector2i(i, j)] = crossed.get(Vector2i(i, j), 0) + 1


func _rim_of(i: int) -> PackedVector3Array:
	_face_of(i)
	return _rims[_choir.mask_mesh(i)]


# Le braccia che passano dentro la faccia di un'altra maschera.
func _arms_through(crossed: Dictionary[Vector2i, int]) -> void:
	for i: int in _choir.masks_shown():
		var arm: PackedVector3Array = _choir.arm_of(i)
		for j: int in _choir.masks_shown():
			if i == j:
				continue
			var into: Transform3D = _choir.mask_place(j).affine_inverse()
			var face: PackedVector3Array = _face_of(j)
			for bone: int in 2:
				var a: Vector3 = into * arm[bone]
				var b: Vector3 = into * arm[bone + 1]
				if Geometry3D.get_closest_point_to_segment(Vector3(0.0, 0.0, 0.15), a, b).distance_to(Vector3(0.0, 0.0, 0.15)) > 0.7:
					continue
				for t: int in range(0, face.size(), 3):
					if Geometry3D.segment_intersects_triangle(a, b, face[t], face[t + 1], face[t + 2]) != null:
						crossed[Vector2i(i, j)] = crossed.get(Vector2i(i, j), 0) + 1
						break


func _touching(pierced: Dictionary[Vector2i, int]) -> void:
	var count: int = _choir.masks_shown()
	for i: int in count:
		# Nel volto grande chi è voltata non si vede: non conta.
		if _is_face() and _choir.faces_shown(i) < 0.5:
			continue
		var mine: Transform3D = _choir.mask_place(i)
		var rim: PackedVector3Array = _rim_of(i)
		for j: int in count:
			var other: Transform3D = _choir.mask_place(j)
			if i == j or (_is_face() and _choir.faces_shown(j) < 0.5) or mine.origin.distance_to(other.origin) > mine.basis.x.length():
				continue
			var into: Transform3D = other.affine_inverse() * mine
			var face: PackedVector3Array = _face_of(j)
			for k: int in rim.size():
				var a: Vector3 = into * rim[k]
				var b: Vector3 = into * rim[(k + 1) % rim.size()]
				# Tutto dietro o tutto davanti alla faccia: non la tocca.
				if maxf(a.z, b.z) < 0.0 or minf(a.z, b.z) > 0.42:
					continue
				var hit: bool = false
				for t: int in range(0, face.size(), 3):
					if Geometry3D.segment_intersects_triangle(a, b, face[t], face[t + 1], face[t + 2]) != null:
						hit = true
						break
				if hit:
					pierced[Vector2i(mini(i, j), maxi(i, j))] = pierced.get(Vector2i(mini(i, j), maxi(i, j)), 0) + 1
					break

extends Node
## Vetrina del boss in 3D (passo B1, docs/superpowers/specs/2026-12-26-boss-3d-design.md): il corpo
## nella radura del duello, al posto del boss, col domatore e i mostri davanti per la misura.
## Si guarda e basta: il gioco vero non lo usa ancora.
## Q/E lo girano; W/S più vicino o più lontano; Z/X la telecamera più in alto o più in basso;
## 1-4 le pose; F il volto da vicino; H nasconde le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader); -- --shots=<cartella>;
## -- --tour il giro automatico (--tour=1/3 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/boss_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const POSES: Array[StringName] = [BossModel.CALM, BossModel.ORDER, BossModel.SPLIT, BossModel.DOWN]
const POSE_NAMES: PackedStringArray = ["1 calmo", "2 dà un ordine", "3 la faccia aperta", "4 a terra"]
const MAX_TRIANGLES: int = 5000
const TURN_SPEED: float = 80.0
## Vicino e lontano: distanza, e quanto in alto guarda (in parti del corpo).
const NEAR: float = 4.0
const FAR: float = 24.0
## La vista di partenza: distanza, inclinazione, giro.
const VIEW: Vector3 = Vector3(17.0, 4.0, -33.0)
const FACE_VIEW: Vector3 = Vector3(4.0, 2.0, -36.0)
const FOV: float = 42.0

var _stage: DuelStage
var _boss: BossModel
var _turned: float = 12.0
var _distance: float = VIEW.x
var _tilt: float = VIEW.y
var _pose: int = 0
var _on_face: bool = false
var _automatic: bool = false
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
	_boss = BODY.instantiate() as BossModel
	add_child(_boss)
	_boss.position = _stage.config.boss_at
	_boss.paint(&"moon_direction", _stage.config.moon_direction)
	_boss.shade(&"shadow_reach", _stage.config.shadow_reach)
	_boss.shade(&"shadow_color", _stage.config.shadow_color)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_help = Label.new()
	_help.position = Vector2(28.0, 20.0)
	_help.add_theme_font_size_override(&"font_size", 24)
	_help.add_theme_constant_override(&"outline_size", 8)
	_help.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_help)
	_look(0.0)
	_tell()
	for option: String in OS.get_cmdline_user_args():
		if option == "--check":
			_check_all.call_deferred()
		elif option.begins_with("--shots="):
			_take_shots.call_deferred(option.get_slice("=", 1))
		elif option == "--tour" or option.begins_with("--tour="):
			_tour.call_deferred(option.get_slice("=", 1))


func _process(delta: float) -> void:
	if _automatic:
		return
	_turned += (_held(KEY_E) - _held(KEY_Q)) * TURN_SPEED * delta
	_distance = clampf(_distance * (1.0 + (_held(KEY_S) - _held(KEY_W)) * delta), NEAR, FAR)
	_tilt = clampf(_tilt + (_held(KEY_Z) - _held(KEY_X)) * 30.0 * delta, -6.0, 40.0)
	_look(0.0)


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_show_pose(key.physical_keycode - KEY_1)
		KEY_F:
			_on_face = not _on_face
			_distance = FACE_VIEW.x if _on_face else VIEW.x
			_tilt = FACE_VIEW.y if _on_face else VIEW.y
		KEY_H:
			_help.visible = not _help.visible
	_tell()


func _show_pose(index: int) -> void:
	_pose = index
	_boss.hold(POSES[index])


# La telecamera è quella del duello: da lontano si vede anche la squadra, da vicino il volto.
func _look(seconds: float, turn: float = VIEW.z) -> void:
	var way: Vector3 = -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z) + deg_to_rad(_turned)
	var shot: DuelShot = DuelShot.new()
	var eyes: PackedVector3Array = _boss.eyes()
	var chest: Vector3 = _stage.config.boss_at + Vector3.UP * _boss.config.size
	# Allontanandosi lo sguardo scende verso la squadra.
	var back: Vector3 = _stage.config.boss_at.lerp(_stage.config.tamer_at, 0.42) + Vector3.UP * 2.0
	shot.look_at = (eyes[0] + eyes[1]) * 0.5 if _on_face else chest.lerp(back, smoothstep(12.0, 18.0, _distance))
	shot.distance = _distance
	shot.tilt = _tilt
	shot.turn = turn
	shot.fov = FOV
	_stage.look(shot, seconds)


func _tell() -> void:
	_help.text = "Il boss in 3D, passo B1: il corpo (ancora fermo)\n%s\nQ / E lo gira    W / S vicino, lontano    Z / X alto, basso    F il volto    H scritte" % "    ".join(POSE_NAMES)


# --- Foto e filmato --------------------------------------------------------------------------------
# Nome, posa, giro del corpo, distanza, inclinazione, volto.
const SHOTS: Array[Array] = [
	["squadra", 0, 12.0, 17.0, 4.0, false], ["calmo", 0, 20.0, 11.5, 3.0, false], ["calmo_dietro", 0, 195.0, 11.5, 6.0, false], ["fianco", 0, 90.0, 11.5, 3.0, false],
	["ordine", 1, 20.0, 15.5, 2.0, false], ["faccia", 0, 12.0, 3.6, 2.0, true], ["faccia_aperta", 2, 12.0, 3.6, 2.0, true], ["a_terra", 3, 26.0, 10.0, 8.0, false],
	["gabbia", 0, 34.0, 5.0, 0.0, false], ["gabbia_aperta", 3, 34.0, 6.5, 6.0, false],
]


func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_automatic = true
	_help.visible = false
	for shot: Array in SHOTS:
		(await _photo(shot)).save_png(folder.path_join("%s.png" % shot[0]))
	get_tree().quit()


func _photo(shot: Array) -> Image:
	_show_pose(shot[1])
	_turned = shot[2]
	_distance = shot[3]
	_tilt = shot[4]
	_on_face = shot[5]
	_look(0.0)
	for k: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


# Secondi, posa, giro da e a, distanza da e a, inclinazione, volto, scritta.
const TOUR: Array[Array] = [
	[4.0, 0, 12.0, 12.0, 18.0, 13.0, 4.0, false, "L'ultimo domatore"], [8.0, 0, 12.0, 372.0, 11.0, 11.0, 3.0, false, ""],
	[3.0, 0, 12.0, 6.0, 5.0, 3.4, 2.0, true, ""], [3.5, 2, 6.0, 22.0, 3.4, 3.8, 2.0, true, "Sotto metà vita"],
	[4.0, 1, 0.0, 34.0, 16.0, 15.0, 2.0, false, "Dà un ordine"], [3.5, 0, 16.0, 46.0, 6.0, 4.6, 0.0, false, "Quello che tiene nella gabbia"],
	[5.0, 3, 4.0, 48.0, 10.0, 7.0, 7.0, false, "A terra: la gabbia si apre"],
]


# Tutto, o un pezzo solo (--tour=1/3), per registrarne più d'uno insieme.
func _tour(share: String) -> void:
	_automatic = true
	var piece: int = share.get_slice("/", 0).to_int() - 1 if "/" in share else 0
	var pieces: int = share.get_slice("/", 1).to_int() if "/" in share else 1
	_help.add_theme_font_size_override(&"font_size", 46)
	for part: Array in TOUR.slice(TOUR.size() * piece / pieces, TOUR.size() * (piece + 1) / pieces):
		_show_pose(part[1])
		_on_face = part[7]
		_tilt = part[6]
		_help.text = part[8]
		var gone: float = 0.0
		while gone < part[0]:
			var done: float = smoothstep(0.0, 1.0, gone / part[0]) if part[0] < 8.0 else gone / part[0]
			_turned = lerpf(part[2], part[3], done)
			_distance = lerpf(part[4], part[5], done)
			_look(0.0)
			await get_tree().process_frame
			gone += get_process_delta_time()
	get_tree().quit()


# --- Controlli ------------------------------------------------------------------------------------
func _check(what: String, right: bool, why: String = "") -> void:
	_checks += 1
	if not right:
		_wrong += 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if right or why.is_empty() else " (%s)" % why])


func _check_all() -> void:
	_automatic = true
	_help.visible = false
	for pose: StringName in POSES:
		_check("c'è la posa '%s'" % pose, pose in _boss.poses())
	_check("al massimo %d triangoli" % MAX_TRIANGLES, _boss.triangles() <= MAX_TRIANGLES, str(_boss.triangles()))
	# La posa si vede davvero nelle ossa, e tornando calmo non resta niente di prima.
	_turned = 0.0
	_show_pose(0)
	_look(0.0)
	await get_tree().process_frame
	var calm: PackedVector3Array = _boss.eyes()
	_check("gli occhi stanno in alto", calm[0].y > _boss.config.size * 1.7 and calm[1].y > _boss.config.size * 1.7, str(calm))
	_check("guarda verso la squadra", (calm[0] - _boss.position).dot(-_stage.config.line()) > 0.0)
	_show_pose(3)
	_check("a terra la testa scende", _boss.eyes()[0].y < calm[0].y * 0.75, "%.2f da %.2f" % [_boss.eyes()[0].y, calm[0].y])
	# Le mani appoggiate stanno a terra anche qui, non solo nel forno (l'ordine ne alza una).
	for pose: int in POSES.size():
		_show_pose(pose)
		var high: PackedStringArray = PackedStringArray()
		for hand: String in ["FL", "FR", "BL", "BR"]:
			var at: float = _boss.joint("hand" + hand).y / _boss.config.size
			if at > 0.3 and not (POSES[pose] == BossModel.ORDER and hand == "FR"):
				high.append("%s %.2f" % [hand, at])
		_check("%s: le mani sono a terra" % POSES[pose], high.is_empty(), ", ".join(high))
	_show_pose(0)
	_check("tornato calmo è come prima", _boss.eyes()[0].is_equal_approx(calm[0]))
	if DisplayServer.get_name() != "headless":
		await _check_picture()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count + _errors.engine == 0, _errors.told_all())
	print("Il boss in 3D: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Si vede da ogni parte, e gli occhi sono rossi dove lo scheletro dice che stanno.
func _check_picture() -> void:
	for turn: int in [0, 45, 90, 135, 180, 225, 270, 315]:
		var there: Image = await _photo(["", 0, float(turn), 11.5, 3.0, false])
		_boss.visible = false
		var gone: Image = await _photo(["", 0, float(turn), 11.5, 3.0, false])
		_boss.visible = true
		var changed: int = 0
		for y: int in range(0, there.get_height(), 4):
			for x: int in range(0, there.get_width(), 4):
				var a: Color = there.get_pixel(x, y)
				var b: Color = gone.get_pixel(x, y)
				changed += int(absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12)
		_check("si vede girato di %d gradi" % turn, changed > 5000, "%d punti" % changed)
	for pose: int in [0, 1, 3]:
		var picture: Image = await _photo(["", pose, 12.0, 3.6, 2.0, true])
		var camera: Camera3D = get_viewport().get_camera_3d()
		var red: int = 0
		for eye: Vector3 in _boss.eyes():
			var at: Vector2i = Vector2i(camera.unproject_position(eye))
			for y: int in range(-8, 9, 2):
				for x: int in range(-8, 9, 2):
					var c: Color = picture.get_pixelv((at + Vector2i(x, y)).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE))
					red += int(c.r > 0.75 and c.g < 0.5 and c.b < 0.5)
		_check("%s: occhi rossi al loro posto" % POSES[pose], red > 30, "%d punti rossi" % red)

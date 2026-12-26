extends Node
## Vetrina del boss in 3D (passo B2, docs/superpowers/specs/2026-12-26-boss-3d-design.md): il corpo e
## tutti i suoi momenti nella radura del duello, col domatore e i mostri davanti.
## Si guarda e basta: il gioco vero non lo usa ancora.
## 1-9, 0 e V i momenti (MOMENTS); Tab cambia chi prende di mira; R da capo; Q/E lo girano; W/S più
## vicino o più lontano; Z/X la telecamera più in alto o più in basso; F il volto; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader; --part=1/3 un pezzo);
## -- --shots=<cartella> (--only=carica,morto); -- --strip=<cartella> --only=slam,run i movimenti a fotogrammi;
## -- --tour il giro automatico (--tour=1/3 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/boss_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MAX_TRIANGLES: int = 5000
const TURN_SPEED: float = 80.0
## Vicino e lontano: distanza, e quanto in alto guarda (in parti del corpo).
const NEAR: float = 4.0
const FAR: float = 24.0
## La vista di partenza: distanza, inclinazione, giro.
const VIEW: Vector3 = Vector3(17.0, 4.0, -33.0)
const FACE_VIEW: Vector3 = Vector3(4.0, 2.0, -36.0)
const FOV: float = 42.0

## I momenti: nome, scritta, tasto.
const MOMENTS: Array[Array] = [
	["wait", "1 aspetta", KEY_1], ["point", "2 sceglie", KEY_2], ["slam", "3 schiaccia", KEY_3], ["sweep", "4 spazza", KEY_4], ["snap", "5 si chiude", KEY_5],
	["cast", "6 da lontano", KEY_6], ["alarm", "7 corre e resta sospeso", KEY_7], ["hit", "8 colpito", KEY_8], ["fall", "9 a terra / si rialza", KEY_9],
	["split", "0 la faccia si apre", KEY_0], ["die", "V vinto", KEY_V],
]
## L'allarme: quanto sta davanti al bersaglio (parti del corpo), a che velocità corre, quanto resta sospeso.
const ALARM_GAP: float = 2.35
const ALARM_SPEED: float = 14.0
const ALARM_HOLD: float = 2.2
## Il colpo che corre per terra fino a chi è lontano: metri al secondo, e ogni quanti alza la polvere.
const CRACK_SPEED: float = 26.0
const CRACK_STEP: float = 1.5
const GLOW_COLOR: Color = Color(0.62, 0.2, 1.0)

var _stage: DuelStage
var _boss: BossModel
var _turned: float = 12.0
var _distance: float = VIEW.x
var _tilt: float = VIEW.y
var _camera_turn: float = VIEW.z
var _on_face: bool = false
var _automatic: bool = false
var _help: Label
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _home: Vector3
## Chi prende di mira (0, 1, 2 = i mostri, poi il domatore) e se sta girato verso di lui.
var _on: int = 0
var _monsters: int = 0
var _facing: bool = false
## Ogni momento nuovo butta quello di prima.
var _turn_of: int = 0
var _landings: Array[StringName] = []


func _ready() -> void:
	OS.add_logger(_errors)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var scene: Node3D = DUEL.instantiate() as Node3D
	add_child(scene)
	_stage = scene.get_node(^"DuelStage") as DuelStage
	var squad: DuelSetup = SQUAD.for_class(CLASS)
	_monsters = squad.fighters.size()
	(scene.get_node(^"DuelSystem") as DuelSystem).start(squad)
	# Del duello serve solo il luogo: niente schermata, tasti e boss di prima.
	var screen: CanvasLayer = scene.get_node(^"Ui") as CanvasLayer
	screen.visible = false
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	_stage.boss_figure().visible = false
	_boss = BODY.instantiate() as BossModel
	add_child(_boss)
	_home = _stage.config.boss_at
	_boss.position = _home
	_boss.landed.connect(_on_landed)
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
		elif option.begins_with("--strip="):
			_strip.call_deferred(option.get_slice("=", 1))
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
	for moment: Array in MOMENTS:
		if key.physical_keycode == moment[2]:
			_do(moment[0])
	match key.physical_keycode:
		KEY_TAB:
			_on = (_on + 1) % (_monsters + 1)
		KEY_R:
			_again()
		KEY_F:
			_on_face = not _on_face
			_distance = FACE_VIEW.x if _on_face else VIEW.x
			_tilt = FACE_VIEW.y if _on_face else VIEW.y
		KEY_H:
			_help.visible = not _help.visible
	_tell()


# Da capo: al suo posto, calmo, col volto chiuso.
func _again() -> void:
	_turn_of += 1
	_facing = false
	_boss.position = _home
	_boss.reset()


func _do(moment: String) -> void:
	# Chi è a terra prima si rialza; chi è vinto ricomincia.
	if _boss.current_movement() == BossModel.DIE:
		_again()
	_turn_of += 1
	_facing = false
	_boss.position = _home
	match moment:
		"wait":
			_boss.play(BossModel.TWITCH)
		"point", "cast":
			_boss.aim(StringName(moment), _target(1.2))
		"slam", "sweep", "snap":
			_boss.strike(moment, _strike_target(moment))
		"alarm":
			_alarm(_turn_of)
		"charge":
			# Solo nel giro automatico: parte da più indietro, e afferra.
			_alarm(_turn_of, _home + _stage.config.line() * 7.0, BossModel.SNAP)
		"hit":
			_boss.play(BossModel.HIT)
			_stage.quake(0.4)
		"fall":
			if _boss.resting() == BossModel.DOWNED:
				_boss.rise()
			else:
				_boss.fall()
		"split":
			_boss.split()
		"die":
			_boss.play(BossModel.DIE)


# Corre dal bersaglio, gli resta sospeso sopra, colpisce e torna indietro senza voltarsi.
func _alarm(turn: int, from: Vector3 = Vector3.INF, blow: String = BossModel.SLAM) -> void:
	_facing = true
	var start: Vector3 = _home if from == Vector3.INF else from
	var target: Vector3 = _target(0.0)
	var there: Vector3 = target + (start - target).normalized() * ALARM_GAP * _boss.config.size
	await _walk(turn, start, there, ALARM_SPEED, 1.0)
	if turn != _turn_of:
		return
	_boss.play(BossModel.LOOM)
	await _wait(ALARM_HOLD)
	if turn != _turn_of:
		return
	_boss.strike(blow, _strike_target(blow))
	await _wait(_boss.config.strike_at[_boss.current_movement()] + 0.75)
	if turn != _turn_of:
		return
	await _walk(turn, there, _home, ALARM_SPEED * 0.6, -1.0)
	if turn == _turn_of:
		_facing = false
		_boss.play(BossModel.IDLE)


# Va da un punto all'altro, frenando in fondo; way -1 = indietreggia.
func _walk(turn: int, from: Vector3, to: Vector3, speed: float, way: float) -> void:
	var gone: float = 0.0
	var long: float = from.distance_to(to)
	while gone < long and turn == _turn_of:
		var pace: float = speed * clampf((long - gone) / 2.0 + 0.35, 0.35, 1.0)
		_boss.run(pace * way)
		gone = minf(long, gone + pace * get_process_delta_time())
		_boss.position = from.lerp(to, gone / maxf(long, 0.01))
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()


func _figure() -> DuelFigure:
	return _stage.figure_of(_on)


# Il bersaglio, a tanti metri da terra.
func _target(high: float) -> Vector3:
	return _figure().home + Vector3.UP * high


func _strike_target(kind: String) -> Vector3:
	return _target({"slam": 0.3, "sweep": 1.0, "snap": 1.3}[kind])


# Il colpo arriva: polvere, scossa e contraccolpo. Se il bersaglio è lontano, il colpo gli corre incontro.
func _on_landed(id: StringName, at: Vector3) -> void:
	_landings.append(id)
	if id == BossModel.SPLIT:
		_stage.quake(1.0)
	elif id == BossModel.FALL or id == BossModel.DIE:
		_stage.quake(1.0)
		_stage.kick_ground(Vector3(at.x, 0.0, at.z))
	elif id == BossModel.CAST:
		var from: Vector3 = _boss.joint("cage")
		var to: Vector3 = _figure().middle()
		_stage.sparks().flash(DuelSparks.Kind.HALO, from, GLOW_COLOR, 4.0, 0.3)
		_stage.sparks().fly(from, to, GLOW_COLOR, 1.8, 0.35, 0.3)
		_stage.quake(0.5)
		_stage.later(0.35, _struck.bind(_figure()))
	else:
		var ground: Vector3 = Vector3(at.x, 0.0, at.z)
		var target: Vector3 = _target(0.0)
		_stage.quake(1.0)
		if not String(id).begins_with(BossModel.SNAP):
			_stage.kick_ground(ground)
		var far: float = ground.distance_to(target)
		if far < 2.0:
			_struck(_figure())
			return
		for k: int in range(1, int(far / CRACK_STEP) + 1):
			_stage.later(k * CRACK_STEP / CRACK_SPEED, _stage.kick_ground.bind(ground.move_toward(target, k * CRACK_STEP)))
		_stage.later(far / CRACK_SPEED, _struck.bind(_figure()))


func _struck(figure: DuelFigure) -> void:
	_stage.sparks().flash(DuelSparks.Kind.STAR, figure.middle(), Color(1.0, 0.85, 0.8), 2.0, 0.2)
	figure.recoil((figure.home - _boss.position).normalized() * 0.9)


# La telecamera è quella del duello: da lontano si vede anche la squadra, da vicino il volto.
func _look(seconds: float) -> void:
	var way: Vector3 = _target(0.0) - _boss.position if _facing else -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z) + (0.0 if _facing else deg_to_rad(_turned))
	var shot: DuelShot = DuelShot.new()
	var eyes: PackedVector3Array = _boss.eyes()
	var chest: Vector3 = _boss.position + Vector3.UP * _boss.config.size
	# Allontanandosi lo sguardo scende verso la squadra.
	var back: Vector3 = _boss.position.lerp(_stage.config.tamer_at, 0.42) + Vector3.UP * 2.0
	shot.look_at = (eyes[0] + eyes[1]) * 0.5 if _on_face else chest.lerp(back, smoothstep(12.0, 18.0, _distance))
	shot.distance = _distance
	shot.tilt = _tilt
	shot.turn = _camera_turn
	shot.fov = FOV
	_stage.look(shot, seconds)


func _tell() -> void:
	var names: PackedStringArray = PackedStringArray(MOMENTS.map(func(moment: Array) -> String: return moment[1]))
	var who: String = "il domatore" if _on >= _monsters else "il mostro %d" % (_on + 1)
	_help.text = "Il boss in 3D, passo B2: si muove\n%s\n%s\nTab prende di mira: %s    R da capo    Q / E lo gira    W / S vicino, lontano    Z / X alto, basso    F il volto    H scritte" % [
		"    ".join(names.slice(0, 6)), "    ".join(names.slice(6)), who]


# --- Foto e filmato --------------------------------------------------------------------------------
# Nome, movimento, secondo, bersaglio, giro del corpo, distanza, inclinazione, volto.
const SHOTS: Array[Array] = [
	["indica_fianco", "point", 1.3, 0, 80.0, 9.0, 3.0, false], ["indica_altro", "point", 1.3, 2, -60.0, 9.0, 3.0, false],
	["aspetta", "idle", 1.0, 0, 12.0, 17.0, 4.0, false], ["scatto", "twitch", 0.5, 0, 12.0, 11.0, 3.0, false], ["indica", "point", 1.3, 0, 20.0, 11.0, 2.0, false],
	["schiaccia_su", "slam", 0.8, 0, 12.0, 17.0, 4.0, false], ["schiaccia", "slam", 1.0, 0, 12.0, 17.0, 4.0, false], ["spazza", "sweep", 0.87, 1, 12.0, 17.0, 4.0, false],
	["chiude", "snap", 0.9, 0, 12.0, 15.0, 4.0, false], ["carica", "cast", 0.95, 0, 20.0, 9.0, 2.0, false], ["spara", "cast", 1.15, 0, 20.0, 13.0, 2.0, false],
	["corre", "run", 0.3, 0, 40.0, 12.0, 3.0, false], ["sospeso", "loom", 1.0, 0, 12.0, 11.0, 3.0, false], ["colpito", "hit", 0.14, 0, 40.0, 11.0, 3.0, false],
	["cade", "fall", 0.7, 0, 30.0, 11.0, 5.0, false], ["a_terra", "downed", 1.0, 0, 26.0, 9.0, 7.0, false], ["strappa", "split", 1.05, 0, 12.0, 5.0, 2.0, true],
	["aperta", "split", 1.5, 0, 12.0, 6.0, 0.0, true], ["muore", "die", 2.9, 0, 26.0, 11.0, 6.0, false], ["morto", "die", 4.9, 0, 26.0, 11.0, 8.0, false],
]


func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_automatic = true
	_help.visible = false
	var only: PackedStringArray = PackedStringArray()
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			only = option.get_slice("=", 1).split(",")
	for shot: Array in SHOTS:
		if not only.is_empty() and shot[0] not in only:
			continue
		(await _photo(shot)).save_png(folder.path_join("%s.png" % shot[0]))
	get_tree().quit()


# Ferma il boss a quel secondo del movimento.
func _pose_at(id: String, second: float, on: int) -> void:
	_again()
	_boss.on_sim_speed_changed(0.0)
	_on = on
	if id in [BossModel.SLAM, BossModel.SWEEP, BossModel.SNAP]:
		_boss.strike(id, _strike_target(id))
	elif id == BossModel.POINT or id == BossModel.CAST:
		_boss.aim(StringName(id), _target(1.2))
	else:
		_boss.play(StringName(id))
	var left: float = second
	while left > 0.0001:
		_boss.advance(minf(left, 1.0 / 30.0))
		left -= 1.0 / 30.0


func _photo(shot: Array) -> Image:
	_turned = shot[4]
	_look(0.0)
	_pose_at(shot[1], shot[2], shot[3])
	_distance = shot[5]
	_tilt = shot[6]
	_on_face = shot[7]
	_look(0.0)
	for k: int in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


# Un movimento in dodici fotogrammi, visto nel motore: --only= i nomi, separati da virgole.
func _strip(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_automatic = true
	_help.visible = false
	for option: String in OS.get_cmdline_user_args():
		if not option.begins_with("--only="):
			continue
		for id: String in option.get_slice("=", 1).split(","):
			var long: float = _length(id)
			var sheet: Image = Image.create_empty(4 * 480, 3 * 270, false, Image.FORMAT_RGB8)
			for k: int in 12:
				var picture: Image = await _photo([id, id, long * k / 11.0, 0, 20.0, 13.0, 4.0, false])
				picture.resize(480, 270, Image.INTERPOLATE_LANCZOS)
				picture.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(picture, Rect2i(0, 0, 480, 270), Vector2i((k % 4) * 480, (k / 4) * 270))
			sheet.save_png(folder.path_join(id + ".png"))
	get_tree().quit()


func _length(id: String) -> float:
	return _boss.length_of(StringName(id if id in _boss.movements() else id + "L"))


# Secondi, momento, dopo quanto parte, bersaglio, giro della telecamera da e a, distanza da e a, inclinazione, volto, scritta.
const TOUR: Array[Array] = [
	[6.0, "wait", 3.6, 0, -33.0, -20.0, 17.0, 11.0, 4.0, false, "Aspetta"],
	[3.2, "point", 0.3, 0, -10.0, -4.0, 11.0, 9.5, 2.0, false, "Sceglie chi colpire"],
	[2.8, "slam", 0.2, 0, -33.0, -36.0, 17.0, 16.0, 4.0, false, "Schiaccia"],
	[2.8, "sweep", 0.2, 1, -30.0, -33.0, 17.0, 16.0, 6.0, false, "Spazza"],
	[2.6, "snap", 0.2, 0, -16.0, -20.0, 13.0, 12.5, 3.0, false, "Si chiude come una mascella"],
	[3.2, "cast", 0.3, 1, -18.0, -30.0, 9.0, 16.0, 2.0, false, "Colpisce da lontano"],
	[7.2, "charge", 0.0, 0, -6.0, -22.0, 15.5, 13.5, 4.0, false, "Allarme: corre, resta sospeso, colpisce"],
	[1.7, "hit", 0.4, 0, -10.0, -12.0, 11.0, 11.0, 3.0, false, "Colpito"],
	[5.0, "fall", 0.3, 0, -8.0, -22.0, 12.0, 8.0, 6.0, false, "A terra: la gabbia si spalanca"],
	[2.4, "fall", 0.2, 0, -22.0, -26.0, 8.0, 12.0, 5.0, false, "Si rialza"],
	[4.0, "split", 0.4, 0, -28.0, -38.0, 5.5, 6.5, 0.0, true, "Sotto metà vita"],
	[3.4, "slam", 0.6, 2, -28.0, -30.0, 13.0, 16.0, 3.0, false, "Da lì in poi resta aperta"],
	[7.5, "die", 0.5, 0, -12.0, -34.0, 13.0, 9.0, 6.0, false, "Vinto"],
]


# Tutto, o un pezzo solo (--tour=1/3), per registrarne più d'uno insieme.
func _tour(share: String) -> void:
	_automatic = true
	var piece: int = share.get_slice("/", 0).to_int() - 1 if "/" in share else 0
	var pieces: int = share.get_slice("/", 1).to_int() if "/" in share else 1
	_help.add_theme_font_size_override(&"font_size", 46)
	var from: int = TOUR.size() * piece / pieces
	# Un pezzo che comincia a metà trova il boss come l'ha lasciato quello di prima.
	for k: int in from:
		if TOUR[k][1] == "split":
			_pose_at("split", _length("split") + 0.2, 0)
			_boss.play(BossModel.IDLE)
			_boss.on_sim_speed_changed(1.0)
	for part: Array in TOUR.slice(from, TOUR.size() * (piece + 1) / pieces):
		_on = part[3]
		_on_face = part[9]
		_tilt = part[8]
		_help.text = part[10]
		var gone: float = 0.0
		var started: bool = false
		while gone < part[0]:
			if not started and gone >= part[2]:
				started = true
				_do(part[1])
			var done: float = smoothstep(0.0, 1.0, gone / part[0])
			_camera_turn = lerpf(part[4], part[5], done)
			_distance = lerpf(part[6], part[7], done)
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
	var part: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			part = option.get_slice("=", 1)
	_turned = 0.0
	_look(0.0)
	await get_tree().process_frame
	_boss.on_sim_speed_changed(0.0)
	if part.is_empty() or part.begins_with("1"):
		_check_body()
		_check_moves()
		_check_blows()
		_check_timed()
		_check_flow()
		await _check_alarm()
	if DisplayServer.get_name() != "headless":
		if part.is_empty() or part.begins_with("2"):
			await _check_sides()
		if part.is_empty() or part.begins_with("3"):
			await _check_lights()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count + _errors.engine == 0, _errors.told_all())
	print("Il boss in 3D: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_body() -> void:
	_check("al massimo %d triangoli" % MAX_TRIANGLES, _boss.triangles() <= MAX_TRIANGLES, str(_boss.triangles()))
	var calm: PackedVector3Array = _boss.eyes()
	_check("gli occhi stanno in alto", calm[0].y > _boss.config.size * 1.7 and calm[1].y > _boss.config.size * 1.7, str(calm))
	_check("guarda verso la squadra", (calm[0] - _boss.position).dot(-_stage.config.line()) > 0.0)


# Ogni movimento, un fotogramma alla volta: le mani d'appoggio non strisciano e niente va sotto terra.
func _check_moves() -> void:
	const ALL: PackedStringArray = ["idle", "twitch", "point", "slamL", "slamR", "poundL", "poundR", "sweepL", "sweepR", "snapL", "snapR", "slamB", "snapB", "grabL", "grabR", "cast", "run", "loom", "hit", "fall", "downed", "rise", "split", "die", "stuck", "stuckL", "asleep", "wake", "walk", "roar", "emerge"]
	const STILL: PackedStringArray = ["idle", "twitch", "point", "cast", "hit", "split"]
	var here: PackedStringArray = _boss.movements()
	for id: String in ALL:
		_check("c'è il movimento '%s'" % id, id in here)
	_boss.reset()
	var rest: PackedVector3Array = _hands()
	for id: String in ALL:
		_boss.reset()
		_boss.play(StringName(id))
		var low: float = INF
		var slid: float = 0.0
		for k: int in int(_boss.length_of(StringName(id)) * 30.0):
			_boss.advance(1.0 / 30.0)
			var hands: PackedVector3Array = _hands()
			for h: int in hands.size():
				# Uscendo da terra, prima del momento forte sono ancora sotto.
				if id != BossModel.EMERGE or k / 30.0 > _boss.config.strike_at[BossModel.EMERGE]:
					low = minf(low, hands[h].y / _boss.config.size)
				slid = maxf(slid, hands[h].distance_to(rest[h]) / _boss.config.size)
		_check("%s: nessuna mano va sotto terra" % id, low > 0.03, "%.2f" % low)
		if id in STILL:
			_check("%s: le mani a terra stanno ferme" % id, slid < 0.02, "%.3f" % slid)


func _hands() -> PackedVector3Array:
	return PackedVector3Array(["FL", "FR", "BL", "BR"].map(func(hand: String) -> Vector3: return _boss.joint("hand" + hand)))


# La mano arriva sul bersaglio vero, o dalla sua parte se è troppo lontano, e all'istante detto.
func _check_blows() -> void:
	var size: float = _boss.config.size
	for kind: String in [BossModel.SLAM, BossModel.SWEEP, BossModel.SNAP]:
		var high: float = {"slam": 0.1, "sweep": 0.4, "snap": 0.72}[kind]
		for at: Vector3 in [Vector3(0.7, high, 2.1), Vector3(-0.7, high, 2.1), Vector3(0.2, high, 2.7), Vector3(-0.9, high, 6.0)]:
			_boss.reset()
			_landings.clear()
			var target: Vector3 = _boss.to_global(at)
			var after: float = _boss.strike(kind, target)
			var gone: float = 0.0
			while _landings.is_empty() and gone < 3.0:
				_boss.advance(1.0 / 60.0)
				gone += 1.0 / 60.0
			_check("%s a %s: arriva quando ha detto" % [kind, at], absf(gone - after) < 0.03, "%.2f invece di %.2f" % [gone, after])
			var point: Vector3 = _boss.strike_point()
			var flat: Vector3 = Vector3(point.x - target.x, 0.0, point.z - target.z)
			if at.z < 3.0:
				_check("%s a %s: la mano è sul bersaglio" % [kind, at], flat.length() < size * 0.4, "a %.2f" % (flat.length() / size))
			else:
				var way: Vector3 = _boss.to_local(point)
				_check("%s lontano: la mano va dalla sua parte" % kind, way.z > 2.0 and way.x < 0.1, str(way))
			# Dopo torna tutto a posto: nessun braccio resta lungo.
			for k: int in 90:
				_boss.advance(1.0 / 30.0)
			_check("%s a %s: poi le mani tornano al loro posto" % [kind, at], _boss.joint("hand" + ("FL" if at.x > 0.0 else "FR")).y / size < 0.25)


# Un colpo chiesto fra tanti secondi arriva in quel momento, anche se è pochissimo; e la mano fermata
# rimbalza e poi torna a posto.
func _check_timed() -> void:
	var target: Vector3 = _boss.to_global(Vector3(0.7, 0.1, 2.3))
	for kind: String in [BossModel.SLAM, BossModel.SWEEP, BossModel.SNAP, BossModel.CAST]:
		for want: float in [0.29, 0.6, 1.0, 1.6]:
			_boss.reset()
			_landings.clear()
			if kind == BossModel.CAST:
				_boss.cast_at(target, want)
			else:
				_boss.strike(kind, target, want, "R")
			var gone: float = 0.0
			while _landings.is_empty() and gone < 3.0:
				_boss.advance(1.0 / 60.0)
				gone += 1.0 / 60.0
			_check("%s fra %.2f secondi: arriva allora" % [kind, want], absf(gone - want) < 0.03, "%.2f" % gone)
	for bounced: bool in [false, true]:
		_boss.reset()
		_boss.strike(BossModel.SLAM, target, 0.8)
		for k: int in 48:
			_boss.advance(1.0 / 60.0)
		var from: Vector3 = _boss.palm("FL")
		if bounced:
			_boss.rebound()
		var most: float = 0.0
		for k: int in 20:
			_boss.advance(1.0 / 60.0)
			most = maxf(most, _boss.palm("FL").y - from.y)
		_check("la mano %s" % ("fermata rimbalza" if bounced else "che arriva resta giù"), (most > 0.8) == bounced, "%.2f" % most)
	_boss.reset()
	_boss.pin(true)
	_run_for(1.0)
	_check("piantato: la mano destra è avanti, a terra", _boss.current_movement() == BossModel.STUCK and _boss.to_local(_boss.palm("FR")).z > 1.8 and _boss.palm("FR").y < 1.0, str(_boss.to_local(_boss.palm("FR"))))
	_boss.pin(false)
	_run_for(0.6)
	_check("e poi si libera", _boss.current_movement() == BossModel.IDLE)


# Chi viene dopo chi, e la faccia che resta aperta.
func _check_flow() -> void:
	_boss.reset()
	_run_for(0.5)
	_check("da fermo aspetta", _boss.current_movement() == BossModel.IDLE, _boss.current_movement())
	_run_for(14.0)
	_boss.play(BossModel.HIT)
	_run_for(1.2)
	_check("colpito, torna ad aspettare", _boss.current_movement() == BossModel.IDLE, _boss.current_movement())
	_boss.fall()
	_run_for(3.0)
	_check("caduto, resta a terra", _boss.current_movement() == BossModel.DOWNED, _boss.current_movement())
	var low: float = _boss.eyes()[0].y / _boss.config.size
	_check("a terra la testa è bassa", low < 1.45, "%.2f" % low)
	_boss.play(BossModel.HIT)
	_run_for(1.4)
	_check("colpito a terra, resta a terra", _boss.current_movement() == BossModel.DOWNED, _boss.current_movement())
	_boss.rise()
	_run_for(2.0)
	_check("rialzato, aspetta", _boss.current_movement() == BossModel.IDLE, _boss.current_movement())
	_check("il volto è chiuso", not _boss.is_face_open() and _face_gap() < 0.01, "%.3f" % _face_gap())
	_boss.split()
	_run_for(3.0)
	for id: StringName in [BossModel.IDLE, BossModel.HIT, BossModel.LOOM, &"slamR", BossModel.CAST, BossModel.DIE]:
		_boss.play(id)
		_run_for(0.6)
		_check("dopo lo strappo, in %s il volto resta aperto" % id, _boss.is_face_open() and _face_gap() > 0.05, "%.3f" % _face_gap())
	_run_for(6.0)
	_check("vinto, resta dov'è caduto", _boss.current_movement() == BossModel.DIE and _boss.eyes()[0].y / _boss.config.size < 1.45)
	_boss.reset()
	_check("da capo il volto è chiuso", _face_gap() < 0.01, "%.3f" % _face_gap())


func _run_for(seconds: float) -> void:
	for k: int in int(seconds * 30.0):
		_boss.advance(1.0 / 30.0)


# Quanto si sono allontanate le due metà del volto.
func _face_gap() -> float:
	return _boss.face_gap()


# Corre fin davanti al bersaglio, gli mette il volto vicino e poi gli mette la mano addosso.
func _check_alarm() -> void:
	_again()
	_boss.on_sim_speed_changed(1.0)
	_landings.clear()
	var ran: bool = false
	var nearest: float = INF
	var hit_far: float = INF
	_do("alarm")
	for k: int in 60 * 12:
		_look(0.0)
		await get_tree().process_frame
		ran = ran or _boss.current_movement() == BossModel.RUN
		if _boss.current_movement() == BossModel.LOOM:
			var face: Vector3 = _boss.eyes()[0] - _target(0.0)
			nearest = minf(nearest, Vector2(face.x, face.z).length())
		if not _landings.is_empty() and hit_far == INF:
			var at: Vector3 = _boss.strike_point() - _target(0.0)
			hit_far = Vector2(at.x, at.z).length()
		if hit_far < INF and _boss.current_movement() == BossModel.IDLE:
			break
	_check("allarme: corre", ran)
	_check("allarme: il volto arriva vicino", nearest < 5.5, "a %.1f" % nearest)
	_check("allarme: la mano arriva addosso", hit_far < 1.5, "a %.1f" % hit_far)
	_check("allarme: torna al suo posto", _boss.position.distance_to(_home) < 0.1)
	_boss.on_sim_speed_changed(0.0)


# Si vede da ogni parte.
func _check_sides() -> void:
	for turn: int in [0, 90, 180, 270]:
		var shot: Array = ["", "idle", 0.5, 0, float(turn), 11.5, 3.0, false]
		var there: Image = await _photo(shot)
		_boss.visible = false
		var gone: Image = await _photo(shot)
		_boss.visible = true
		var changed: int = 0
		for y: int in range(0, there.get_height(), 4):
			for x: int in range(0, there.get_width(), 4):
				var a: Color = there.get_pixel(x, y)
				var b: Color = gone.get_pixel(x, y)
				changed += int(absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12)
		_check("si vede girato di %d gradi" % turn, changed > 5000, "%d punti" % changed)


# Gli occhi sono rossi dove lo scheletro dice che stanno, anche quando ha perso; la massa si accende.
func _check_lights() -> void:
	for shot: Array in [["", "idle", 0.5, 0, 12.0, 3.6, 2.0, true], ["", "point", 1.2, 0, 12.0, 3.6, 2.0, true], ["", "downed", 1.0, 0, 12.0, 3.6, 2.0, true]]:
		var picture: Image = await _photo(shot)
		var camera: Camera3D = get_viewport().get_camera_3d()
		var red: int = 0
		for eye: Vector3 in _boss.eyes():
			var at: Vector2i = Vector2i(camera.unproject_position(eye))
			for y: int in range(-8, 9, 2):
				for x: int in range(-8, 9, 2):
					var c: Color = picture.get_pixelv((at + Vector2i(x, y)).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE))
					red += int(c.r > 0.75 and c.g < 0.5 and c.b < 0.5)
		_check("%s: occhi rossi al loro posto" % shot[1], red > 30, "%d punti rossi" % red)
	var dark: float = await _violet(["", "cast", 0.2, 0, 20.0, 9.0, 2.0, false])
	var bright: float = await _violet(["", "cast", 1.0, 0, 20.0, 9.0, 2.0, false])
	_check("la massa si accende prima del colpo da lontano", bright > dark * 1.6, "%.2f, prima %.2f" % [bright, dark])


# Quanto viola c'è attorno al centro della gabbia, in media.
func _violet(shot: Array) -> float:
	var picture: Image = await _photo(shot)
	var at: Vector2i = Vector2i(get_viewport().get_camera_3d().unproject_position(_boss.joint("cage")))
	var sum: float = 0.0
	for y: int in range(-60, 60, 3):
		for x: int in range(-60, 60, 3):
			sum += picture.get_pixelv((at + Vector2i(x, y)).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE)).b
	return sum / 1600.0

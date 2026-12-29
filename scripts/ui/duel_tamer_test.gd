extends Node
## Prova del domatore in 3D nel duello (DuelTamer), con la scena vera: ha la testa della classe,
## guarda il boss, dà gli ordini, si piega se colpito, cade, prende luce e sparisce come le altre
## figure, e nella schermata c'è il suo ritratto.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va); --shots=<cartella> non
## controlla niente e fotografa le tre teste nei momenti che contano (vuole xvfb-run e
## --fixed-fps 60), con --class=0|1|2 una sola. --look=N lo veste col set N del guardaroba (1-3), --look=mix coi pezzi mescolati.

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASSES: Array[ClassData] = [preload("res://data/classes/cacciatore.tres"), preload("res://data/classes/specialista.tres"), preload("res://data/classes/stratega.tres")]
const WARDROBE: GearWardrobeData = preload("res://data/tamer/gear_wardrobe.tres")
const NEAR: float = 0.02

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _tamer: DuelTamer
var _look: TamerLook
var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var only: int = -1
	var folder: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--class="):
			only = option.trim_prefix("--class=").to_int()
		elif option.begins_with("--look="):
			_look = LookSamples.named(option.trim_prefix("--look="), WARDROBE)
		elif option.begins_with("--shots="):
			folder = option.trim_prefix("--shots=")
	if not folder.is_empty():
		for k: int in CLASSES.size():
			if only < 0 or only == k:
				await _shoot(CLASSES[k], folder)
		get_tree().quit()
		return
	OS.add_logger(_errors)
	await _check_heads()
	await _check_stance()
	await _check_order()
	await _check_hit()
	await _check_looks()
	await _check_ending(true)
	await _check_ending(false)
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count == 0, _errors.told())
	print("Il domatore nel duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _open(tamer_class: ClassData) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	var setup: DuelSetup = SQUAD.for_class(tamer_class) if tamer_class != null else SQUAD.duplicate(true) as DuelSetup
	setup.tamer_look = _look
	_duel.start(setup)
	_tamer = _stage.figure_of(DuelStage.TAMER) as DuelTamer
	await _pause(0.6)


func _check_heads() -> void:
	if _look != null:
		await _check_worn()
		return
	var hud: DuelHud = _scene_hud(await _opened(null))
	_check("senza classe: la testa e il ritratto di riserva", LookSamples.is_worn(_tamer.model(), TamerLook.new(), CLASSES[2]) and _tamer.painted(&"cloth") == _tamer.model().cloth and hud.state.tamer_face(hud.config.tamer_face) == CLASSES[2].tamer_face)
	for one: ClassData in CLASSES:
		hud = _scene_hud(await _opened(one))
		_check("%s: la sua testa" % one.display_name, LookSamples.is_worn(_tamer.model(), TamerLook.new(), one) and _tamer.model().body().is_visible_in_tree())
		_check("%s: il suo ritratto" % one.display_name, one.tamer_face != null and hud.state.tamer_face(null) == one.tamer_face)


# Vestito dal guardaroba: il corpo, la sciarpa del colore della classe e, con lo schermo, il ritratto.
func _check_worn() -> void:
	var sheets: Array[Texture2D] = []
	for one: ClassData in CLASSES:
		var hud: DuelHud = _scene_hud(await _opened(one))
		await _pause(0.3)
		sheets.append(_tamer.painted(&"cloth"))
		_check("%s: indossa il set" % one.display_name, LookSamples.is_worn(_tamer.model(), _look, one) and _tamer.model().body().is_visible_in_tree())
		if DisplayServer.get_name() == "headless":
			_check("%s: senza schermo il ritratto è quello della classe" % one.display_name, hud.state.tamer_face(null) == one.tamer_face)
		else:
			_check("%s: il ritratto è quello di come è vestito" % one.display_name, hud.state.worn_face != null and hud.state.tamer_face(null) == hud.state.worn_face and hud.state.worn_eyes.y > 0.3 and hud.state.worn_eyes.y < 0.7, str(hud.state.worn_eyes))
	_check("la sciarpa cambia con la classe", sheets[0].get_image().get_data() != sheets[1].get_image().get_data())


func _opened(tamer_class: ClassData) -> Node3D:
	await _open(tamer_class)
	return _scene


func _scene_hud(scene: Node3D) -> DuelHud:
	return scene.find_children("*", "DuelHud", true, false)[0] as DuelHud


func _check_stance() -> void:
	await _open(CLASSES[0])
	var config: DuelStageConfig = _stage.config
	_check("sta al suo posto, coi piedi a terra", _feet().distance_to(config.tamer_at) < NEAR, str(_feet()))
	_check("guarda il boss", _tamer.model().global_basis.z.normalized().dot(config.line()) > 0.999)
	_check("sta dritto", _tamer.model().global_basis.y.normalized().dot(Vector3.UP) > 0.999)
	_check("fermo, respira", _moves() == TamerModel.GUARD)
	_check("il riquadro di misura non si disegna", _tamer.layers == 0 and (_tamer.get_node(^"Shadow") as MeshInstance3D).layers == 0)
	_check("è grande come il suo riquadro", _height() > config.tamer_height * 0.8 and _height() < config.tamer_height, "%.2f su %.2f" % [_height(), config.tamer_height])


func _check_order() -> void:
	await _open(CLASSES[0])
	_stage.on_overview_changed(false)
	_duel.on_action_chosen(1)
	await get_tree().process_frame
	_check("una mossa: dà l'ordine", _moves() == TamerModel.ORDER)
	await _until(func() -> bool: return _moves() == TamerModel.GUARD, 4.0)
	_check("poi abbassa il braccio", _moves() == TamerModel.GUARD)
	# Da capo: la mossa fa andare avanti il duello, che gli farebbe abbassare il braccio.
	await _open(CLASSES[0])
	_stage.order()
	await _pause(0.3)
	var before: float = _at()
	_stage.order()
	await get_tree().process_frame
	_check("un secondo ordine non lo fa ricominciare da capo", before > 0.1 and _at() >= before, "%.2f poi %.2f" % [before, _at()])
	_stage.rest_tamer()
	_check("riposo: smette subito", _moves() == TamerModel.GUARD)
	# Il fermo d'impatto ferma anche lui.
	_stage.order()
	await _pause(0.1)
	before = _at()
	_stage.freeze(0.2)
	await _pause(0.1)
	_check("fermo d'impatto: quasi fermo anche lui", _at() - before < 0.05, "%.3f" % (_at() - before))


func _check_hit() -> void:
	await _open(CLASSES[0])
	_tamer.recoil(-_stage.config.line() * _stage.config.recoil_distance)
	await _pause(0.06)
	_check("colpito: si piega e va indietro", _moves() == TamerModel.HIT and (_feet() - _tamer.home).dot(_stage.config.line()) < -0.05, "%s %s" % [_moves(), _feet() - _tamer.home])
	await _pause(1.0)
	_check("poi torna in piedi al suo posto", _moves() == TamerModel.GUARD and _feet().distance_to(_tamer.home) < NEAR)
	_tamer.lunge(_stage.config.line() * -1.0, 0.1, 0.1)
	await _pause(0.1)
	_check("scarta: il corpo va con la figura", _feet().distance_to(_tamer.feet) < 0.1 and _feet().distance_to(_tamer.home) > 0.3, "%.2f" % _feet().distance_to(_tamer.home))


func _check_looks() -> void:
	await _open(CLASSES[0])
	_stage.on_effect_lights_changed(PackedVector3Array([Vector3(1.0, 2.0, 5.0)]), PackedVector3Array([Vector3.ONE]))
	var lights: Variant = _tamer.painted(&"lights")
	_check("prende la luce degli effetti", lights is PackedVector4Array and is_equal_approx((lights as PackedVector4Array)[0].z, 5.0), str(lights))
	_tamer.appear(false, 0.1)
	await _pause(0.3)
	_check("sparisce", is_equal_approx(_tamer.painted(&"gone"), 1.0))
	_tamer.appear(true, 0.1)
	await _pause(0.3)
	_check("torna", is_zero_approx(_tamer.painted(&"gone")))
	_tamer.set_tint(Color.RED)
	_check("prende la tinta", _tamer.painted(&"tint") == Color.RED)
	_tamer.flash(0.0, Color.WHITE)
	await _pause(0.04)
	_check("lampeggia", _tamer.painted(&"flash") > 0.1)


func _check_ending(won: bool) -> void:
	await _open(CLASSES[0])
	_stage.on_duel_ending(won)
	if won:
		await _until(func() -> bool: return _moves() == TamerModel.WIN, 1.5 + _stage.boss_figure().ending_seconds())
		_check("vinto: fa il suo gesto, non un ordine", _moves() == TamerModel.WIN)
		await _until(func() -> bool: return _moves() == TamerModel.AFTER, 4.0)
		await _pause(1.0)
		_stage.rest_tamer()
		await _pause(0.5)
		_check("vinto: poi resta così", _moves() == TamerModel.AFTER)
		var bones: Skeleton3D = _tamer.model()._skeleton
		var chest: Vector3 = (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("chest"))).basis.z.normalized()
		var camera: Vector3 = get_viewport().get_camera_3d().global_position - _feet()
		_check("vinto: volta le spalle al boss, verso chi guarda", chest.dot(_stage.config.line()) < 0.5 and chest.dot((camera * Vector3(1.0, 0.0, 1.0)).normalized()) > 0.4, "%.2f %.2f" % [chest.dot(_stage.config.line()), chest.dot((camera * Vector3(1.0, 0.0, 1.0)).normalized())])
		return
	var seconds: Array[float] = [0.0]
	var landed: Array[float] = [-1.0, -1.0]
	_stage.ground_kicked.connect(func(_at: Vector2) -> void: landed[0] = seconds[0])
	while seconds[0] < _stage.config.defeat_seconds:
		await get_tree().process_frame
		seconds[0] += get_process_delta_time()
		if landed[1] < 0.0 and _height() < 0.75:
			landed[1] = seconds[0]
	_check("perso: cade e resta a terra", _moves() == TamerModel.DOWN and _tamer.fallen == 1.0 and _height() < 0.8, "%.2f" % _height())
	_check("perso: la polvere quando tocca terra", landed[0] > 0.0 and landed[1] > 0.0 and absf(landed[0] - landed[1]) < 0.12, str(landed))
	_check("perso: disteso, non piegato di lato", _tamer.model().global_basis.y.normalized().dot(Vector3.UP) > 0.999)


# --- Le foto ---

func _shoot(one: ClassData, folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# Si disegnano solo i fotogrammi delle foto (serve --fixed-fps).
	RenderingServer.render_loop_enabled = false
	var name_of: String = "%d%s" % [CLASSES.find(one), "" if _look == null else "_%s_%s" % [_look.families[0], _look.families[1]]]
	var config: DuelStageConfig = DuelStage.DEFAULT_CONFIG
	await _open(one)
	await _shot("%s/%s_generale.png" % [folder, name_of])
	_stage.look(config.order_shot, 0.2)
	await _pause(0.5)
	await _shot("%s/%s_vicino.png" % [folder, name_of])
	_stage.order()
	await _pause(0.6)
	await _shot("%s/%s_ordine.png" % [folder, name_of])
	_stage.rest_tamer()
	_stage.look(_stage.shot_on(config.defense_shot, DuelStage.TAMER), 0.2, DuelStage.TAMER)
	await _pause(0.5)
	_tamer.recoil(-config.line() * config.recoil_distance)
	await _pause(0.16)
	await _shot("%s/%s_colpito.png" % [folder, name_of])
	await _open(one)
	_stage.on_duel_ending(false)
	await _pause(2.0)
	await _shot("%s/%s_perso.png" % [folder, name_of])
	await _open(one)
	_stage.on_duel_ending(true)
	await _pause(2.55)
	await _shot("%s/%s_vinto1.png" % [folder, name_of])
	await _pause(2.2)
	await _shot("%s/%s_vinto.png" % [folder, name_of])


func _shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ---

func _moves() -> StringName:
	return _tamer.model().current_movement()


# A che punto è del movimento.
func _at() -> float:
	return (_tamer.model().find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).current_animation_position


func _feet() -> Vector3:
	return _tamer.model().global_position


# Quanto è alto adesso: l'osso più alto.
func _height() -> float:
	var bones: Skeleton3D = _tamer.model().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var top: float = 0.0
	for bone: int in bones.get_bone_count():
		top = maxf(top, (bones.global_transform * bones.get_bone_global_pose(bone)).origin.y)
	# La testa sta sopra il suo osso.
	return top + 0.25 * _stage.config.tamer_size * float(_tamer.fallen < 0.5)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(what: Callable, most: float) -> void:
	var left: float = most
	while not what.call() and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])

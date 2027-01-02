extends Node
## Prova del boss col corpo in 3D nel duello (DuelBoss), con la scena vera: sta al suo posto e
## guarda la squadra, indica, si piega se colpito, va a terra e si rialza, si infuria, muore; la
## targa dice il suo nome e niente copre i suoi occhi.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va); --shots=<cartella> non controlla
## niente e fotografa i momenti (vuole xvfb-run e --fixed-fps 60), con --only=entrance,wide,near,
## hit,down,rage,win,winlow solo quelli; --tour recita i momenti uno dopo l'altro, da filmare con
## --write-movie (--tour=1/3 un pezzo solo).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASSES: Array[ClassData] = [preload("res://data/classes/cacciatore.tres"), preload("res://data/classes/specialista.tres"), preload("res://data/classes/stratega.tres")]
const BOSSES: Array[BossData] = [preload("res://data/bosses/rampasso.tres"), preload("res://data/bosses/lombrico.tres"), preload("res://data/bosses/squalo.tres"), preload("res://data/bosses/sfinge.tres")]
const MOMENTS: PackedStringArray = ["entrance", "wide", "near", "hit", "down", "rage", "win", "winlow"]
const NEAR: float = 0.02

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _boss: DuelBoss
var _folder: String = ""
var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
## Quanto si è aperta la faccia al più prima di metà vita, e in che movimento.
var _opened: float = 0.0
var _opened_in: StringName = &""


func _ready() -> void:
	var only: PackedStringArray = MOMENTS
	var tour: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			only = option.trim_prefix("--only=").split(",")
		elif option.begins_with("--shots="):
			_folder = option.trim_prefix("--shots=")
		elif option.begins_with("--tour"):
			tour = option.trim_prefix("--tour").trim_prefix("=")
			tour = "1/1" if tour.is_empty() else tour
	if not tour.is_empty():
		await _play_tour(tour.get_slice("/", 0).to_int(), tour.get_slice("/", 1).to_int())
		get_tree().quit()
		return
	if not _folder.is_empty():
		DirAccess.make_dir_recursive_absolute(_folder)
		# Si disegnano solo i fotogrammi delle foto (serve --fixed-fps).
		RenderingServer.render_loop_enabled = false
		for moment: String in only:
			await _shoot(moment)
		get_tree().quit()
		return
	OS.add_logger(_errors)
	await _check_stance()
	await _check_hits()
	await _check_down()
	# Colpito, steso, mentre si rialza: quello che mostra solo dopo metà vita prima non si deve mai vedere.
	_check("prima di metà vita la faccia non si apre mai", _opened < 0.1, "%.2f in %s" % [_opened, _opened_in])
	await _check_rage()
	await _check_end(false)
	await _check_end(true)
	await _check_names()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count == 0, _errors.told())
	print("Il boss in 3D nel duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _open(boss: BossData = null, entrance: bool = false, floored: bool = false, tamer: ClassData = CLASSES[1]) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	DuelStage.DEFAULT_CONFIG.set(&"entrance", entrance)
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	_duel.boss = boss if boss != null else DuelGate.practice_boss if DuelGate.practice_boss != null else BOSSES[0]
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_hud = _scene.find_children("*", "DuelHud", true, false)[0] as DuelHud
	var setup: DuelSetup = SQUAD.for_class(tamer)
	setup.boss_starts_down = floored
	_duel.start(setup)
	_boss = _stage.boss_figure() as DuelBoss
	if not entrance:
		await _pause(0.6)


# --- I controlli ---

func _check_stance() -> void:
	await _open()
	var config: DuelStageConfig = _stage.numbers()
	_check("sta al suo posto, a terra", _boss.model().global_position.distance_to(config.boss_at) < NEAR)
	_check("guarda la squadra", _boss.model().global_basis.z.normalized().dot(-config.line()) > 0.999)
	_check("sta dritto", _boss.model().global_basis.y.normalized().dot(Vector3.UP) > 0.999)
	_check("aspetta", _moves() in [BossModel.IDLE, BossModel.POINT, BossModel.TWITCH], _moves())
	_check("il riquadro di misura non si disegna", _boss.layers == 0 and (_boss.get_node(^"Shadow") as MeshInstance3D).layers == 0 and _boss.model().body().is_visible_in_tree())
	var eyes: Vector3 = _stage.eyes_point()
	_check("gli occhi sono i suoi, davanti e in alto", eyes.y > _boss.side * 0.55 and eyes.y < _boss.side and (eyes - config.boss_at).dot(-config.line()) > -0.6, str(eyes - config.boss_at))
	_stage.freeze(0.2)
	await get_tree().process_frame
	var at: float = _boss.model().position_in_movement()
	await _pause(0.1)
	_check("il fermo d'impatto ferma anche lui", _boss.model().position_in_movement() - at < 0.05)
	await _pause(0.3)
	_boss.flash(0.0)
	await _pause(0.05)
	_check("il lampo del colpo lo accende", (_boss.model().body().material_override as ShaderMaterial).get_shader_parameter(&"flash") > 0.1)


func _check_hits() -> void:
	await _open()
	_stage.on_overview_changed(false)
	_duel.on_action_chosen(1)
	await _until(func() -> bool: return _moves() == BossModel.HIT, 5.0)
	_check("una mossa vera: si piega", _moves() == BossModel.HIT, _moves())
	await _until(func() -> bool: return _moves() != BossModel.HIT, 3.0)
	_check("poi torna ad aspettare", _moves() in [BossModel.IDLE, BossModel.POINT], _moves())
	var bent: int = 0
	for k: int in 6:
		_boss.recoil(Vector3.RIGHT)
		await get_tree().process_frame
		bent += int(_moves() == BossModel.HIT and _boss.model().position_in_movement() < 0.05)
		await _pause(0.1)
	_check("tanti colpi di fila: non trema da capo a ogni colpo", bent >= 1 and bent <= 3, str(bent))


func _check_down() -> void:
	await _open()
	await _knock_down()
	_check("va a terra", _boss.model().is_down() and _moves() == BossModel.FALL, _moves())
	var kicked: Array[float] = []
	var clock: Array[float] = [0.0]
	_stage.ground_kicked.connect(func(_at: Vector2) -> void: kicked.append(clock[0]))
	var landed: Array[float] = []
	_boss.model().landed.connect(func(_id: StringName, _at: Vector3) -> void: landed.append(clock[0]))
	while clock[0] < maxf(2.5, _boss.model().length_of(BossModel.FALL) + 0.4):
		await get_tree().process_frame
		clock[0] += get_process_delta_time()
	_check("la polvere si alza quando tocca terra", not kicked.is_empty() and not landed.is_empty() and absf(kicked[0] - landed[0]) < 0.12, "%s %s" % [kicked, landed])
	_check("e ci resta", _moves() == BossModel.DOWNED, _moves())
	_boss.react(_stage.numbers().reactions[0], _stage.numbers().line())
	_boss.recoil(Vector3.RIGHT)
	await _pause(0.2)
	_check("un colpo da steso non lo rimette in piedi", _moves() == BossModel.DOWNED, _moves())
	_check("da steso nessuno lo sposta", _boss.model().global_position.distance_to(_stage.numbers().boss_at) < 0.4)
	_stage.on_boss_downed(false)
	await get_tree().process_frame
	_check("si rialza, e la scena lo aspetta", _moves() == BossModel.RISE and _stage.busy_for() > 1.0)
	await _pause(maxf(2.0, _boss.model().length_of(BossModel.RISE) + 0.2))
	_check("poi aspetta in piedi", not _boss.model().is_down() and _moves() in [BossModel.IDLE, BossModel.POINT], _moves())
	await _open(null, true, true)
	await _pause(0.2)
	_check("entra già a terra, senza la caduta", _moves() == BossModel.DOWNED and _boss.model().is_down(), _moves())


func _check_rage() -> void:
	await _open()
	_duel._boss_hp = roundi(_duel._boss_max_hp * _duel.config.low_hp_fraction) - 1
	var times: Dictionary[String, float] = {}
	var clock: Array[float] = [0.0]
	_duel.boss_enraged.connect(func(_attacks: int) -> void: times["rage"] = clock[0])
	_stage.title_shown.connect(func(title: String, _under: String, _color: Color, _seconds: float) -> void: times[title] = clock[0])
	_boss.model().landed.connect(func(id: StringName, _at: Vector3) -> void: times[id] = clock[0])
	_duel.boss_preparing.connect(func(_attack: BossAttackData, _index: int) -> void: times["attack"] = times.get("attack", clock[0]))
	_duel._end_player_turn()
	while not times.has("attack") and clock[0] < 12.0:
		await get_tree().process_frame
		clock[0] += get_process_delta_time()
	_check("metà vita: la faccia si apre", times.has("rage") and times.has("split") and _boss.model().is_face_open() or _moves() == BossModel.SPLIT, str(times))
	_check("il titolo arriva quando si apre", absf(times.get("SI INFURIA!", -9.0) - times.get("split", 9.0)) < 0.12, str(times))
	_check("gli attacchi aspettano che abbia finito", times.get("attack", 0.0) > times.get("split", 99.0) + 1.0, str(times))
	await _pause(0.5)
	_check("la faccia resta aperta", _boss.model().is_face_open() and _boss.model().face_gap() > 0.1)
	await _knock_down()
	await _pause(1.8)
	_check("anche da steso", _boss.model().is_face_open() and _boss.model().face_gap() > 0.1)
	_duel.start(SQUAD.for_class(CLASSES[1]))
	_boss = _stage.boss_figure() as DuelBoss
	await _pause(0.3)
	_check("un duello nuovo: volto chiuso, occhi accesi", not _boss.model().is_face_open() and _boss.model().face_gap() < 0.01 and _boss.model().eyes_out() == 0.0)


func _check_end(low: bool) -> void:
	var when: String = "vinto da steso" if low else "vinto"
	await _open()
	if low:
		await _knock_down()
		await _pause(2.0)
	var body: BossModel = _boss.model()
	var material: ShaderMaterial = body.body().material_override as ShaderMaterial
	var clock: float = 0.0
	var ended: Array[bool] = [false]
	# Meno di zero: prima finisce di cambiare corpo, poi comincia da capo.
	var begins: float = maxf(body.death_start(), 0.0)
	_duel.duel_ended.connect(func(_won: bool) -> void: ended[0] = true)
	_duel._boss_hp = 1
	_duel.on_action_chosen(1)
	await _until(func() -> bool: return _moves() == BossModel.DIE, 6.0)
	_check("%s: muore" % when, _moves() == BossModel.DIE, _moves())
	_check("%s: comincia da dove sta" % when, absf(body.position_in_movement() - begins) < 0.1)
	var gone_at: float = -1.0
	var face_at: float = -1.0
	var tamer_at: float = -1.0
	var order: bool = true
	var before: float = 0.0
	while not ended[0] and clock < 16.0:
		await get_tree().process_frame
		clock += get_process_delta_time()
		var out: float = body.eyes_out()
		order = order and out >= before
		before = out
		if gone_at < 0.0 and body.cage_gone() >= 1.0:
			gone_at = clock
		if face_at < 0.0 and out >= 9.0:
			face_at = clock
		if tamer_at < 0.0 and _stage.camera().aim() == _stage.numbers().win_shot:
			tamer_at = clock
	_check("%s: la massa si disfa tutta" % when, gone_at > 0.0)
	_check("%s: gli occhi si spengono in fila, quelli del volto per ultimi" % when, order and face_at >= gone_at, "%.2f %.2f" % [gone_at, face_at])
	_check("%s: non dura più di quanto promette" % when, tamer_at <= DuelBoss.longest(_duel.boss.body) + _stage.numbers().finale_slow)
	_check("%s: poi si guarda il domatore" % when, tamer_at >= face_at and tamer_at > 0.0, "%.2f %.2f" % [face_at, tamer_at])
	_check("%s: il risultato arriva alla fine" % when, ended[0] and clock < DuelBoss.longest(_duel.boss.body) + 3.5, "%.2f" % clock)
	_check("%s: il corpo resta lì" % when, _moves() == BossModel.DIE and body.body().is_visible_in_tree() and material.get_shader_parameter(&"gone") == null)


func _check_names() -> void:
	for boss: BossData in BOSSES:
		await _open(boss)
		var texts: Array = _hud.shown_texts().map(func(line: Dictionary) -> String: return line["text"])
		_check("%s: sulla targa c'è chi si vede" % boss.display_name, texts.has(boss.body.display_name) and not texts.has(boss.display_name), str(texts))
		_check("%s: ma i numeri sono i suoi" % boss.display_name, texts.has(boss.types[0].display_name) and texts.has(boss.types[1].display_name))


# L'ultimo colpo di Squilibrio, come lo darebbe una mossa.
func _knock_down() -> void:
	_duel._down = true
	_stage.on_boss_downed(true)
	_hud.on_boss_downed(true)
	await get_tree().process_frame


# --- Le foto ---

func _shoot(moment: String) -> void:
	match moment:
		"entrance":
			await _open(null, true)
			await _series(moment, [0.5, 0.95, 1.3, 1.7, 2.8])
		"wide":
			for k: int in CLASSES.size():
				await _open(null, false, false, CLASSES[k])
				await _series("wide%d" % (k + 2), [3.0])
		"near":
			for k: int in CLASSES.size():
				await _open(null, false, false, CLASSES[k])
				_stage.on_overview_changed(false)
				await _series("near%d" % (k + 2), [3.2])
		"hit":
			await _open()
			_stage.on_overview_changed(false)
			_duel.on_action_chosen(1)
			await _until(func() -> bool: return _moves() == BossModel.HIT, 5.0)
			await _series(moment, [0.05, 0.15, 0.35, 0.7])
		"down":
			await _open()
			await _knock_down()
			await _series(moment, [0.3, 0.8, 1.2, 2.4])
			_stage.on_boss_downed(false)
			await _series("up", [0.4, 0.9, 1.5])
		"rage":
			await _open()
			_hud.visible = false
			_stage.on_boss_enraged(3)
			await _series(moment, [0.4, 0.9, 1.25, 1.8, 2.6, 3.4, 4.2, 5.0, 5.8, 6.6] if _boss.model().body_count() > 1 else [0.4, 0.9, 1.25, 1.8, 2.6])
		"win", "winlow":
			await _open()
			if moment == "winlow":
				await _knock_down()
				await _pause(2.0)
			_hud.visible = false
			_stage.on_duel_ending(true)
			await _series(moment, [0.3, 1.6, 2.6, 3.7, 4.5, 5.5, 6.3, 7.0, 7.8, 8.6, 9.6, 10.6, 11.4] if moment == "win" else [0.6, 1.4, 2.4, 3.2, 4.6, 6.2, 8.0, 9.6])


# Una foto a ognuno di questi secondi da adesso.
func _series(moment: String, at: Array) -> void:
	var clock: float = 0.0
	for k: int in at.size():
		await _pause(maxf(at[k] - clock, 0.02))
		clock = at[k]
		await _shot("%s/%s_%d.png" % [_folder, moment, k])


func _shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


# --- Il giro da filmare ---

func _play_tour(part: int, parts: int) -> void:
	var acts: Array[Callable] = [_tour_start, _tour_down, _tour_end]
	for k: int in acts.size():
		if k % parts == part - 1:
			await acts[k].call()


func _tour_start() -> void:
	await _open(null, true)
	await _pause(3.6)
	_stage.on_overview_changed(false)
	await _pause(5.5)
	_duel.on_action_chosen(1)
	await _pause(4.0)


func _tour_down() -> void:
	await _open()
	await _pause(0.8)
	await _knock_down()
	await _pause(4.2)
	# Da qui è il turno vero: si rialza, e scoperto che è a metà vita si infuria.
	_duel._down = false
	_stage.on_boss_downed(false)
	_hud.on_boss_downed(false)
	_duel._boss_hp = roundi(_duel._boss_max_hp * _duel.config.low_hp_fraction) - 1
	_duel._end_player_turn()
	await _pause(7.0 + _boss.model().split_seconds())


func _tour_end() -> void:
	await _open()
	await _pause(0.6)
	_stage.on_overview_changed(false)
	await _pause(0.6)
	_duel._boss_hp = 1
	_duel.on_action_chosen(1)
	await _pause(13.0)


# --- Attrezzi ---

func _process(_delta: float) -> void:
	if not is_instance_valid(_boss) or not _boss.is_inside_tree() or _boss.model() == null or _boss.model().is_face_open() or _moves() == BossModel.SPLIT:
		return
	if _boss.model().face_gap() > _opened:
		_opened = _boss.model().face_gap()
		_opened_in = _moves()


func _moves() -> StringName:
	return _boss.model().current_movement()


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

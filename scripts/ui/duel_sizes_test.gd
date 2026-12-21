extends Node
## Prova del passo R2 della riserva (docs/PIANO_RISERVA.md): il duello col
## boss con 2, 3 e 4 mostri. Usa la scena vera del duello, a passi: ogni
## mostro ha il suo turno, si vede, sta in un posto suo, dentro lo schermo e
## libero da lista e riquadri; il boss lo prende di mira dove sta davvero; si
## perde solo quando sono KO tutti.
## Opzioni dopo "--":
##   --quit-at-end        si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --pose=2|3|4         niente controlli: mostra il duello con tanti mostri
##   --moment=pick|boss   con --pose: la scelta della mossa, o il boss che mira
##                        all'ultimo mostro
##   --shot=<file>        con --pose: salva la schermata e si chiude

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const STEP: float = 0.02
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## Quanto devono stare lontani sullo schermo i centri di due mostri (pixel).
const APART: float = 100.0

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _offered: Array[int] = []
var _ended: Array[bool] = []
var _knocked: Array[int] = []
var _side: int = -1
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	var pose: int = 0
	var moment: String = "pick"
	var shot: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = arg.trim_prefix("--pose=").to_int()
		elif arg.begins_with("--moment="):
			moment = arg.trim_prefix("--moment=")
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	if pose > 0:
		await _show_pose(pose, moment, shot)
		return
	for count: int in [2, 3, 4]:
		await _check_size(count)
	print("Duello con 2, 3 e 4 mostri: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# La squadra di prova con tanti mostri, tutti allo stadio 3 (i più grandi).
func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = 3
		fighters.append(fighter)
	setup.fighters = fighters
	return setup


# Apre il duello. life > 0: tutti con quella vita, allo stadio 2 (così la medusa
# non si salva), e ogni attacco del boss va su un mostro.
func _open(count: int, life: float = 0.0) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_hud = _scene.get_node(^"Ui/DuelHud") as DuelHud
	_duel.set_process(false)
	_offered.clear()
	_ended.clear()
	_knocked.clear()
	_duel.choices_offered.connect(func(f: int, _n: PackedStringArray, _e: Array[TypeData], _c: PackedFloat32Array, _d: PackedInt32Array, _m: PackedInt32Array, _a: PackedByteArray, _r: PackedStringArray, _no: PackedStringArray) -> void: _offered.append(f))
	_duel.duel_ended.connect(func(won: bool) -> void: _ended.append(won))
	_duel.fighter_knocked_out.connect(func(f: int) -> void: _knocked.append(f))
	_duel.turn_changed.connect(func(side: DuelSystem.Side, _round: int) -> void: _side = side)
	var setup: DuelSetup = _squad(count)
	if life > 0.0:
		_duel.config = _duel.config.duplicate() as DuelConfig
		_duel.config.monster_target_every = 1
		for fighter: DuelFighter in setup.fighters:
			fighter.stage = 2
			fighter.max_life = life
			fighter.life = life
	_duel.start(setup)


func _check_size(count: int) -> void:
	await _open(count)
	var who: String = "%d mostri" % count
	var sprites: Array[MeshInstance3D] = _stage.get("_fighters")
	_check("%s: in scena ce ne sono %d" % [who, count], sprites.size() == count, "%d" % sprites.size())
	# Le inquadrature del turno del giocatore e di quello del boss.
	for shot: Array in [["scelta", DuelStage.SHOT_SQUAD_LOOK, DuelStage.SHOT_SQUAD_DISTANCE], ["difesa", DuelStage.SHOT_DEFENSE_LOOK, DuelStage.SHOT_DEFENSE_DISTANCE]]:
		_look(shot[1], shot[2])
		var rects: Array[Rect2] = []
		for sprite: MeshInstance3D in sprites:
			rects.append(_on_screen(sprite))
		var boss: Rect2 = _on_screen(_stage.get("_boss"), 0.5)
		var panel: Rect2 = _hud.squad_rect(_hud.status_rect())
		_check("%s, %s: la vita della squadra non copre il boss" % [who, shot[0]], panel.position.y >= boss.end.y, "riquadro da %.0f, boss fino a %.0f" % [panel.position.y, boss.end.y])
		var tamer: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(DuelStage.TAMER_AT + Vector3(0.0, 0.75, 0.0))
		for i: int in rects.size():
			_check("%s, %s: il mostro %d non copre il domatore" % [who, shot[0], i + 1], not rects[i].has_point(tamer), str(rects[i]))
			_check("%s, %s: il mostro %d è dentro lo schermo" % [who, shot[0], i + 1], Rect2(Vector2.ZERO, SCREEN).encloses(rects[i]), str(rects[i]))
			_check("%s, %s: il mostro %d non è sotto il riquadro del boss" % [who, shot[0], i + 1], not DuelHud.BOSS_PANEL.intersects(rects[i]), str(rects[i]))
			for k: int in range(i + 1, rects.size()):
				var gap: float = rects[i].get_center().distance_to(rects[k].get_center())
				_check("%s, %s: i mostri %d e %d sono staccati" % [who, shot[0], i + 1, k + 1], gap >= APART, "%.0f pixel" % gap)
			if shot[0] == "scelta":
				# La lista più lunga (5 voci): deve restare fuori metà del mostro.
				_check("%s: la lista non copre il mostro %d" % [who, i + 1], rects[i].get_center().y < _list_top(), "%.0f, lista da %.0f" % [rects[i].get_center().y, _list_top()])
	# Il boss mira a ognuno, e l'anello è sotto di lui.
	for i: int in count:
		_stage.on_boss_target_changed(i)
		var under: float = absf(_stage.target_position().x - sprites[i].position.x) if i < sprites.size() else INF
		_check("%s: l'anello del bersaglio è sotto il mostro %d" % [who, i + 1], under < 1.0, "%.1f" % under)
	_stage.on_boss_target_changed(-1)
	# Un giro intero: tocca a tutti, in ordine, poi al boss.
	for i: int in count:
		_wait_choice(i + 1)
		_duel.on_action_chosen(0)
	_wait_boss()
	var order: Array[int] = []
	for i: int in count:
		order.append(i)
	_check("%s: nel giro tocca a tutti, in ordine" % who, _offered == order, str(_offered))
	# Poca vita e il boss che mira solo ai mostri: si perde con l'ultimo KO,
	# non prima.
	await _open(count, 3.0)
	for k: int in 20000:
		if not _ended.is_empty():
			break
		_duel.on_action_chosen(0)  # fuori dalla scelta non fa niente
		_duel.advance(STEP)
	_check("%s: si perde quando sono KO tutti, non prima" % who, _knocked.size() == count and _ended == [false], "KO %s, fine %s" % [_knocked, _ended])


func _wait_choice(count: int) -> void:
	for k: int in 2000:
		if _offered.size() >= count:
			return
		_duel.advance(STEP)


func _wait_boss() -> void:
	for k: int in 2000:
		if _side == DuelSystem.Side.BOSS:
			return
		_duel.advance(STEP)


func _look(at: Vector3, distance: float) -> void:
	var camera: Camera3D = _stage.get("_camera")
	var shot: Tween = _stage.get("_shot")
	if shot != null and shot.is_valid():
		shot.kill()
	camera.position = at + CameraConfig.eye_offset_for(DuelStage.TILT_DEGREES, distance)


# Il rettangolo del mostro sullo schermo. share = mezzo lato contato: 0,42 toglie
# il vuoto ai bordi del disegno, 0,5 è il disegno intero.
func _on_screen(sprite: MeshInstance3D, share: float = 0.42) -> Rect2:
	var camera: Camera3D = _stage.get("_camera")
	var half: Vector2 = (sprite.mesh as QuadMesh).size * share
	var a: Vector2 = camera.unproject_position(sprite.global_transform * Vector3(-half.x, half.y, 0.0))
	var b: Vector2 = camera.unproject_position(sprite.global_transform * Vector3(half.x, -half.y, 0.0))
	return Rect2(a, b - a).abs()


func _list_top() -> float:
	return SCREEN.y - DuelHud.MARGIN - 50.0 - (DuelHud.ROW_HEIGHT + DuelHud.ROW_GAP) * 5.0 - 50.0


func _show_pose(count: int, moment: String, shot: String) -> void:
	await _open(count)
	_duel.set_process(true)
	await get_tree().create_timer(1.0).timeout
	if moment == "boss":
		_duel.set("_target", count - 1)
		_duel.boss_target_changed.emit(count - 1)
		_stage.on_boss_attack_started(null, 0)
		_stage.on_hit_incoming(0, 3.0, Color.RED)
		_hud.set("_side", DuelSystem.Side.BOSS)
		_hud.set("_names", PackedStringArray())
		_hud.queue_redraw()
	await get_tree().create_timer(1.2).timeout
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])

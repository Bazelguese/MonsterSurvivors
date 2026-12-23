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
##   --target=N           con --moment=boss: a chi mira (-1 = il domatore); se no
##                        chi sceglie
##   --move=<file .tres>  con --pose e --shot: lancia quella mossa dal posto
##                        dell'ultimo mostro e ne salva tre fotogrammi
##   --shot=<file>        con --pose: salva la schermata e si chiude

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const STEP: float = 0.02
const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## Quanto devono stare lontani sullo schermo i centri di due mostri (pixel).
const APART: float = 100.0
## E quanto dev'essere più a destra il boss.
const BOSS_APART: float = 200.0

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
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var pose: int = 0
	var moment: String = "pick"
	var move: String = ""
	var target: int = -2
	var shot: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = arg.trim_prefix("--pose=").to_int()
		elif arg.begins_with("--moment="):
			moment = arg.trim_prefix("--moment=")
		elif arg.begins_with("--target="):
			target = arg.trim_prefix("--target=").to_int()
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--move="):
			move = arg.trim_prefix("--move=")
	if move != "":
		await _show_drawing(maxi(pose, 2), move, shot)
		return
	if pose > 0:
		await _show_pose(pose, moment, target if target > -2 or moment != "boss" else pose - 1, shot)
		return
	for count: int in [2, 3, 4]:
		await _check_size(count)
	await _check_figures()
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
	_duel.waits_for_scene = false  # qui il tempo lo muove la prova, a passi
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
	var sprites: Array[DuelFigure] = _stage.get("_fighters")
	_check("%s: in scena ce ne sono %d" % [who, count], sprites.size() == count, "%d" % sprites.size())
	# Le inquadrature del turno del giocatore e di quello del boss, sporte verso
	# ognuno (nel turno del boss anche verso il domatore, -1).
	var config: DuelStageConfig = _stage.config
	for front: int in range(-1, count):
		for shot: Array in [["scelta", config.choice_shot], ["difesa", config.defense_shot]]:
			if front >= 0 or shot[0] == "difesa":
				_check_view(count, front, shot[0], shot[1])
	_stand(0)
	# Il colpo e il boss a terra: la camera stringe, chi aspetta può restare
	# fuori. Chi colpisce, arrivato dal boss, e il boss si vedono interi.
	for shot: Array in [["colpo", config.strike_shot], ["boss a terra", config.crowd_shot if count > 3 else config.close_shot]]:
		_look(shot[1])
		var struck: Rect2 = _on_screen(_stage.get("_boss"), 0.42)
		_check("%s, %s: il boss resta nello schermo" % [who, shot[0]], Rect2(Vector2.ZERO, SCREEN).encloses(struck), str(struck))
		for i: int in count:
			_stand(i)
			var figure: DuelFigure = _stage.figure_of(i)
			for feet: Vector3 in [_stage.reach_of(i)]:
				figure.feet = feet
				figure.pose()
				var rushing: Rect2 = _on_screen(figure, 0.3)
				_check("%s, %s: il mostro %d che colpisce resta nello schermo" % [who, shot[0], i + 1], Rect2(Vector2.ZERO, SCREEN).encloses(rushing), str(rushing))
		_stand(0)
	# In quattro il boss a terra si guarda da più lontano: dentro ci sono tutti.
	if count > 3:
		for i: int in sprites.size():
			var close: Rect2 = _on_screen(sprites[i], 0.3)
			_check("%s, boss a terra: il mostro %d si vede" % [who, i + 1], Rect2(Vector2.ZERO, SCREEN).encloses(close), str(close))
	# Il boss mira a ognuno, e l'anello è sotto di lui.
	for i: int in count:
		_stage.on_boss_target_changed(i)
		var under: float = absf(_stage.target_position().x - _stage.figure_of(i).middle().x) if i < sprites.size() else INF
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


# Un'inquadratura quando la parola è a front: tutti dentro, nessuno nascosto.
func _check_view(count: int, front: int, shot_name: String, shot: DuelShot) -> void:
	var who: String = "%d mostri, parola a %s" % [count, "il domatore" if front < 0 else "il %d" % (front + 1)]
	_stand(front)
	_look(_stage.call("_leaning", shot))
	_stage.call("_emit_anchors")
	_stage.call("_emit_front_anchor")
	var sprites: Array[DuelFigure] = _stage.get("_fighters")
	_check("%s, %s: nessuno ha cambiato posto" % [who, shot_name], _stage.speaker() == front and Array(_stage.config.places(count)) == sprites.map(func(figure: DuelFigure) -> Vector3: return figure.home))
	var rects: Array[Rect2] = []
	for sprite: MeshInstance3D in sprites:
		rects.append(_on_screen(sprite))
	var boss: Rect2 = _on_screen(_stage.get("_boss"), 0.5)
	var plate: Rect2 = _hud.part_rects()["boss"]
	var panel: Rect2 = _hud.part_rects()["squad"]
	_check("%s, %s: la targa in alto non copre la testa del boss" % [who, shot_name], plate.size.y > 0.0 and not plate.intersects(boss), "%s, boss %s" % [plate, boss])
	_check("%s, %s: il boss è tutto dentro lo schermo" % [who, shot_name], Rect2(Vector2.ZERO, SCREEN).encloses(boss), str(boss))
	_check("%s, %s: la vita della squadra non copre il boss" % [who, shot_name], panel.position.y >= boss.end.y, "riquadro da %.0f, boss fino a %.0f" % [panel.position.y, boss.end.y])
	var tamer_rect: Rect2 = _on_screen(_stage.get("_tamer"), 0.48)
	var tamer: Vector2 = tamer_rect.get_center()
	# La sagoma del domatore è più stretta del suo disegno.
	var tamer_body: Rect2 = Rect2(tamer.x - tamer_rect.size.x * 0.25, tamer_rect.position.y, tamer_rect.size.x * 0.5, tamer_rect.size.y)
	_check("%s, %s: il domatore è dentro lo schermo" % [who, shot_name], Rect2(Vector2.ZERO, SCREEN).encloses(tamer_rect), str(tamer_rect))
	for i: int in rects.size():
		_check("%s, %s: il mostro %d non copre il domatore" % [who, shot_name, i + 1], not rects[i].has_point(tamer), str(rects[i]))
		_check("%s, %s: il domatore non copre il mostro %d" % [who, shot_name, i + 1], not tamer_body.has_point(rects[i].get_center()), "%s su %s" % [tamer_body, rects[i]])
		_check("%s, %s: il boss è a destra del mostro %d, staccato" % [who, shot_name, i + 1], boss.get_center().x - rects[i].get_center().x >= BOSS_APART, "%.0f pixel" % (boss.get_center().x - rects[i].get_center().x))
		_check("%s, %s: il mostro %d è dentro lo schermo" % [who, shot_name, i + 1], Rect2(Vector2.ZERO, SCREEN).encloses(rects[i]), str(rects[i]))
		_check("%s, %s: il mostro %d non è sotto la targa del boss" % [who, shot_name, i + 1], not plate.intersects(rects[i]), str(rects[i]))
		for k: int in range(i + 1, rects.size()):
			var gap: float = rects[i].get_center().distance_to(rects[k].get_center())
			_check("%s, %s: i mostri %d e %d sono staccati" % [who, shot_name, i + 1, k + 1], gap >= APART, "%.0f pixel" % gap)
		if shot_name == "scelta":
			# Il ventaglio più lungo (6 voci) e il nome ai piedi: deve restare fuori
			# il centro del mostro.
			_check("%s: il ventaglio non copre il mostro %d" % [who, i + 1], not _hud.config.fan_room.has_point(rects[i].get_center()), str(rects[i]))
			_check("%s: il nome non copre il mostro %d" % [who, i + 1], not _name_box().has_point(rects[i].get_center()), "%s su %s" % [_name_box(), rects[i]])
	if shot_name == "scelta":
		# Gli occhi stanno nella metà alta del disegno.
		_check("%s: il ventaglio non copre gli occhi del boss" % who, boss.get_center().y < _hud.config.fan_room.position.y, str(boss))
		_check("%s: il nome non copre il domatore" % who, not _name_box().has_point(tamer), "%s su %s" % [_name_box(), tamer])


# Dà la parola a front, subito.
func _stand(front: int) -> void:
	_stage.call("_give_floor", front)
	for i: int in range(-1, (_stage.get("_fighters") as Array).size()):
		_stage.figure_of(i).snap_home()


# Passo G1 della regia: le figure cambiano tinta, disegno e ombra quando
# devono, e ricominciare non lascia pezzi della scena di prima.
func _check_figures() -> void:
	await _open(3)
	var turns: Array[float] = []
	_stage.turn_changed.connect(func(degrees: float) -> void: turns.append(degrees))
	_duel.start(_squad(4))
	await get_tree().process_frame
	_check("ricominciare: una radura sola", _stage.find_children("*", "DuelScenery", true, false).size() == 1)
	_check("ricominciare: una camera sola", _stage.find_children("*", "Camera3D", true, false).size() == 1)
	_check("la rotazione della camera arriva a chi disegna", not turns.is_empty() and is_equal_approx(turns[-1], (_stage.get("_camera") as DuelCamera).get("_angle").y), str(turns))
	for effects: String in ["AttackEffects", "VolumeEffects"]:
		_check("%s disegna girato come la camera" % effects, not turns.is_empty() and is_equal_approx(_scene.get_node(NodePath(effects)).get("_view_turn") as float, turns[-1]))
	var sprite: MeshInstance3D = (_stage.get("_fighters") as Array)[1]
	var shadow: MeshInstance3D = sprite.get_node_or_null(^"Shadow") as MeshInstance3D
	_check("il mostro ha la sua ombra", shadow != null and _value(shadow, &"sprite") == _value(sprite, &"sprite"))
	if shadow == null:
		return
	_stage.on_fighter_knocked_out(1)
	_check("KO: il mostro si spegne", _value(sprite, &"tint") == DuelStage.KO_TINT, str(_value(sprite, &"tint")))
	_stage.on_fighter_revived(1)
	_check("rialzato: torna com'è chi aspetta", _value(sprite, &"tint") == _stage.config.waiting_tint, str(_value(sprite, &"tint")))
	var before: Texture2D = _value(sprite, &"sprite")
	_stage.on_fighter_stage_changed(1, 1)
	_check("cambio di stadio: disegno nuovo, anche nell'ombra", _value(sprite, &"sprite") != before and _value(shadow, &"sprite") == _value(sprite, &"sprite"))
	await _check_self_save()
	sprite = (_stage.get("_fighters") as Array)[1]
	shadow = sprite.get_node(^"Shadow") as MeshInstance3D
	_stage.on_fighter_dug(1, true)
	await get_tree().create_timer(0.5).timeout
	_check("sottoterra: né mostro né ombra", not sprite.is_visible_in_tree() and not shadow.is_visible_in_tree())
	_stage.on_fighter_dug(1, false)
	_check("uscito: si rivede con la sua ombra", sprite.is_visible_in_tree() and shadow.is_visible_in_tree())
	# La luce degli effetti arriva alle figure e al boss.
	var volumes: VolumeEffects = _scene.get_node(^"VolumeEffects") as VolumeEffects
	volumes.lights_changed.emit(PackedVector3Array([Vector3(1.0, 2.0, 5.0)]), PackedVector3Array([Vector3.ONE]))
	for lit: MeshInstance3D in [sprite, _stage.get("_boss"), _stage.get("_tamer")]:
		var lights: Variant = _value(lit, &"lights")
		_check("la luce degli effetti arriva a %s" % lit.name, lights is PackedVector4Array and is_equal_approx((lights as PackedVector4Array)[0].z, 5.0), str(lights))
	# La nebbia sta dietro al boss: davanti gli velerebbe corpo e occhi.
	var toward: Vector3 = _stage.config.view_basis().z
	for bank: Vector2 in DuelScenery.FOG_BANKS:
		var depth: float = (_stage.config.middle() + toward * bank.x).dot(toward)
		_check("la nebbia a %.1f sta dietro al boss" % bank.x, depth < _stage.config.boss_at.dot(toward) - 0.2, "%.2f davanti a %.2f" % [depth, _stage.config.boss_at.dot(toward)])
	# F1: gli fps, nascosti finché non li si chiede.
	var fps: Label = _scene.get_node_or_null(^"Ui/Fps") as Label
	_check("fps: nascosti all'avvio", fps != null and not fps.visible)
	for shown: bool in [true, false]:
		var press: InputEventAction = InputEventAction.new()
		press.action = &"debug_toggle_overlay"
		press.pressed = true
		Input.parse_input_event(press)
		await get_tree().process_frame
		await get_tree().process_frame
		_check("fps: F1 li %s" % ("mostra" if shown else "nasconde"), fps != null and fps.visible == shown)
	# Senza numeri suoi la scena si apre lo stesso, coi valori di riserva.
	_stage.config = null
	_duel.start(_squad(3))
	_check("senza dati della scena: il duello si apre lo stesso", (_stage.get("_fighters") as Array).size() == 3)


# La medusa si salva a metà di un attacco (torna polipo, più bassa): sta coi
# piedi a terra, guarda il boss, e gli anelli che si stringono la seguono.
func _check_self_save() -> void:
	_duel.start(_squad(3))
	await get_tree().process_frame
	var medusa: MeshInstance3D = (_stage.get("_fighters") as Array)[0]
	_stage.on_boss_target_changed(0)
	_stage.on_fighter_shield_changed(0, true)
	_stage.on_hit_incoming(0, 0.05, Color.RED)
	_stage.on_hit_incoming(1, 9.0, Color.RED)
	_stage.on_hit_resolved(0, DuelSystem.Defense.TAKEN, 5)
	_stage.on_fighter_stage_changed(0, 1)
	var home: Vector3 = _stage.figure_of(0).middle()
	var target: MeshInstance3D = _stage.get("_target_ring")
	_check("medusa salva: l'anello del bersaglio è su di lei", target.position.is_equal_approx(home), "%s, lei %s" % [target.position, home])
	for ring: Dictionary in _stage.get("_rings") as Array:
		_check("medusa salva: l'anello in arrivo è su di lei", (ring["node"] as MeshInstance3D).position.is_equal_approx(home), str((ring["node"] as MeshInstance3D).position))
	var shield: MeshInstance3D = (_stage.get("_monster_shields") as Dictionary)[0]
	_check("medusa salva: lo scudo è su di lei", shield.position.is_equal_approx(home), str(shield.position))
	var data: MonsterData = _squad(3).fighters[0].monster
	for figure: MeshInstance3D in [medusa, medusa.get_node(^"Shadow")]:
		_check("medusa salva: %s guarda il boss" % figure.name, _value(figure, &"flip") == not data.stages[0].sprite_faces_right)
	await get_tree().create_timer(0.7).timeout
	_check("medusa salva: resta coi piedi a terra", medusa.position.distance_to(_stage.figure_of(0).middle()) < 0.02, "%s, a terra %s" % [medusa.position, _stage.figure_of(0).middle()])


func _value(node: MeshInstance3D, what: StringName) -> Variant:
	var material: ShaderMaterial = node.material_override as ShaderMaterial
	return material.get_shader_parameter(what) if material != null else null


# Una mossa sola dal posto dell'ultimo mostro, fotografata mentre si vede:
# per controllare che il disegno ci sia (senza schermo non si può).
func _show_drawing(count: int, move: String, shot: String) -> void:
	await _open(count)
	await get_tree().create_timer(1.0).timeout
	var setup: DuelSetup = _stage.get("_setup")
	setup.fighters[count - 1].moves = [load(move) as TechniqueData]
	_stage.call("show_move", count - 1, 1)
	for k: int in 12:
		await get_tree().process_frame
		if k % 4 == 3:
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [shot.get_basename(), k])
	get_tree().quit()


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


func _look(shot: DuelShot) -> void:
	var camera: DuelCamera = _stage.get("_camera")
	camera.setup(_stage.config)
	camera.go(shot, 0.0)
	camera.advance(0.0)


# Il rettangolo del mostro sullo schermo. share = mezzo lato contato: 0,42 toglie
# il vuoto ai bordi del disegno, 0,5 è il disegno intero.
func _on_screen(sprite: MeshInstance3D, share: float = 0.42) -> Rect2:
	var camera: Camera3D = _stage.get("_camera")
	var half: Vector2 = (sprite.mesh as QuadMesh).size * share
	var a: Vector2 = camera.unproject_position(sprite.global_transform * Vector3(-half.x, half.y, 0.0))
	var b: Vector2 = camera.unproject_position(sprite.global_transform * Vector3(half.x, -half.y, 0.0))
	return Rect2(a, b - a).abs()


# Dove sta il nome di chi ha la parola, con tacche e scritta sotto.
func _name_box() -> Rect2:
	var tag: DuelNameTag = (_hud.get("_parts") as Dictionary)["name"]
	return Rect2(tag.position + Vector2(0.0, -70.0), Vector2(_hud.config.name_width, 150.0))


func _show_pose(count: int, moment: String, target: int, shot: String) -> void:
	await _open(count)
	_duel.set_process(true)
	_duel.waits_for_scene = true
	await get_tree().create_timer(1.0).timeout
	if moment == "boss":
		_duel.set_process(false)
		_stage.on_side_changed(DuelSystem.Side.BOSS, 1)
		_duel.set("_target", target)
		_duel.boss_target_changed.emit(target)
		_stage.on_boss_preparing(null, 0)
		await get_tree().create_timer(0.7).timeout
		_stage.on_boss_attack_started(null, 0)
		_stage.on_hit_incoming(0, 3.0, Color.RED)
		_hud.on_turn_changed(DuelSystem.Side.BOSS, 1)
	elif target >= 0:
		while _duel.get("_actor") as int != target:
			_duel.on_fighter_selected(1)
	await get_tree().create_timer(1.2).timeout
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])

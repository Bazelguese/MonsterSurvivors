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
## E quanto dev'essere più a destra il boss.
const BOSS_APART: float = 200.0
## Chi ha la parola è alto almeno tanto dello schermo; nessuno sta più vicino di
## così alla camera; ognuno è vicino al domatore, ma non addosso.
const TALL_ENOUGH: float = 0.2
const NEAR_CAMERA: float = 3.9
const TAMER_NEAR: Vector2 = Vector2(2.4, 5.4)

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
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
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
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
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
	for sprite: DuelFigure in sprites:
		var gap: float = sprite.home.distance_to(_stage.figure_of(-1).home)
		_check("%s: %s è vicino al domatore, non addosso" % [who, sprite.name], gap >= TAMER_NEAR.x and gap <= TAMER_NEAR.y, "%.1f" % gap)
	_check_wide(count)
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
		var struck: Rect2 = _on_screen(_stage.get("_boss"), 0.42).intersection(_boss_body())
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


# Un'inquadratura quando la parola è a front: lui e il boss interi, e nessuno
# davanti a loro. Gli altri possono restare fuori (deciso da Davide il 2026-12-23).
func _check_view(count: int, front: int, shot_name: String, shot: DuelShot) -> void:
	var who: String = "%d mostri, parola a %s, %s" % [count, "il domatore" if front < 0 else "il %d" % (front + 1), shot_name]
	var screen: Rect2 = Rect2(Vector2.ZERO, SCREEN)
	_stand(front)
	# Come fa il gioco: nella scelta si vede solo lui, nella difesa si fa da parte
	# chi lo coprirebbe.
	if shot_name == "scelta":
		_stage.call("_show_only", front, 0.0)
	else:
		_stage.look(_stage.shot_on(shot, front), 0.0, front)
	_look(_stage.shot_on(shot, front))
	_stage.call("_emit_anchors")
	_stage.call("_emit_front_anchor")
	var sprites: Array[DuelFigure] = _stage.get("_fighters")
	_check("%s: nessuno ha cambiato posto" % who, _stage.speaker() == front and Array(_stage.config.places(count)) == sprites.map(func(figure: DuelFigure) -> Vector3: return figure.home))
	var boss: Rect2 = _boss_body()
	var plate: Rect2 = _hud.part_rects()["boss"]
	var panel: Rect2 = _hud.part_rects()["squad"]
	_check("%s: la targa in alto non copre la testa del boss" % who, plate.size.y > 0.0 and not plate.intersects(boss), "%s, boss %s" % [plate, boss])
	_check("%s: il boss è tutto dentro lo schermo" % who, screen.encloses(boss), str(boss))
	_check("%s: la vita della squadra non copre il boss" % who, panel.position.y >= boss.end.y, "riquadro da %.0f, boss fino a %.0f" % [panel.position.y, boss.end.y])
	var mine: Rect2 = _body(front)
	_check("%s: chi ha la parola è tutto dentro lo schermo" % who, screen.encloses(mine), str(mine))
	_check("%s: ed è grande" % who, mine.size.y > SCREEN.y * TALL_ENOUGH, "%.0f pixel" % mine.size.y)
	_check("%s: il boss è alla sua destra, staccato" % who, boss.get_center().x - mine.get_center().x >= BOSS_APART, "%.0f pixel" % (boss.get_center().x - mine.get_center().x))
	_check("%s: la targa del boss non lo copre" % who, not plate.intersects(mine), str(mine))
	var eyes: Array[Rect2] = _boss_eyes()
	_check("%s: chi ha la parola non copre gli occhi del boss" % who, not _covers(mine, eyes), "%s su %s" % [mine, eyes])
	var camera: Camera3D = _stage.get("_camera")
	for i: int in range(-1, count):
		if i == front or not _stage.is_seen(i):
			continue
		var other: DuelFigure = _stage.figure_of(i)
		var body: Rect2 = _body(i)
		if camera.is_position_behind(other.global_position) or not screen.intersects(body):
			continue
		var called: String = "il domatore" if i < 0 else "il mostro %d" % (i + 1)
		_check("%s: %s non copre gli occhi del boss" % [who, called], not _covers(body, eyes), "%s su %s" % [body, eyes])
		var before: bool = camera.global_position.distance_to(other.global_position) < camera.global_position.distance_to(_stage.figure_of(front).global_position)
		_check("%s: %s non gli sta davanti" % [who, called], not before or not body.has_point(mine.get_center()), "%s, lui %s" % [body, mine])
		_check("%s: %s non è attaccato alla camera" % [who, called], camera.global_position.distance_to(other.global_position) > NEAR_CAMERA, "%.1f" % camera.global_position.distance_to(other.global_position))
	if shot_name == "scelta":
		# Il ventaglio più lungo (6 voci) e il nome ai piedi.
		_check("%s: il ventaglio non lo copre" % who, not _hud.config.fan_room.intersects(mine), str(mine))
		_check("%s: il nome non lo copre" % who, not _name_box().has_point(mine.get_center()), "%s su %s" % [_name_box(), mine])
		_check("%s: il nome sta sopra la striscia della squadra" % who, _name_box().end.y <= _hud.config.squad_corner.y, "%.0f" % _name_box().end.y)
		_check("%s: il ventaglio non copre gli occhi del boss" % who, not _covers(_hud.config.fan_room, eyes), str(eyes))


# La vista generale: si vedono tutti, nessuno copre un altro o gli occhi del boss,
# e i nomi a destra non coprono nessuno. Sporta verso ognuno.
func _check_wide(count: int) -> void:
	_stage.call("_show_only", DuelStage.EVERYONE, 0.0)
	for chosen: int in count:
		_look(_stage.config.leaning(_stage.place_of(chosen)))
		var who: String = "%d mostri, generale sul %d" % [count, chosen + 1]
		var boss: Rect2 = _boss_body()
		var eyes: Array[Rect2] = _boss_eyes()
		_check("%s: il boss è tutto nello schermo" % who, Rect2(Vector2.ZERO, SCREEN).encloses(boss), str(boss))
		_check("%s: la targa non copre la testa del boss" % who, not _covers((_hud.part_rects()["boss"] as Rect2), eyes), str(eyes))
		for i: int in range(-1, count):
			var body: Rect2 = _body(i)
			var called: String = "il domatore" if i < 0 else "il mostro %d" % (i + 1)
			_check("%s: %s è nello schermo" % [who, called], Rect2(Vector2.ZERO, SCREEN).encloses(body), str(body))
			_check("%s: %s non copre gli occhi del boss" % [who, called], not _covers(body, eyes), str(body))
			_check("%s: i nomi non coprono %s" % [who, called], not _hud.part_rects()["roster"].has_point(body.get_center()), str(body))
			for k: int in range(i + 1, count):
				var other: Rect2 = _body(k)
				var shared: float = body.intersection(other).get_area() / minf(body.get_area(), other.get_area())
				_check("%s: %s e il mostro %d si vedono bene tutti e due" % [who, called, k + 1], shared < 0.35, "%.2f" % shared)


# Quanto si vede di una figura: il domatore è più stretto del suo disegno.
func _body(who: int) -> Rect2:
	var rect: Rect2 = _on_screen(_stage.figure_of(who), 0.42)
	if who >= 0:
		return rect
	return Rect2(rect.get_center().x - rect.size.x * 0.25, rect.position.y, rect.size.x * 0.5, rect.size.y)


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
	# Puntata dal boss si ritrae: qui si guardano i piedi quando si raddrizza.
	_stage.moods().relax()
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


# Il boss sullo schermo, senza il vuoto che il suo disegno ha sopra e sotto.
func _boss_body() -> Rect2:
	var square: Rect2 = _on_screen(_stage.get("_boss"), 0.5)
	var drawn: Rect2 = _stage.body_box()
	return Rect2(square.position + Vector2(0.0, square.size.y * drawn.position.y), square.size * Vector2(1.0, drawn.size.y))


# I suoi occhi: a sinistra nel disegno, in alto o in basso secondo la creatura.
func _boss_eyes() -> Array[Rect2]:
	var square: Rect2 = _on_screen(_stage.get("_boss"), 0.5)
	var out: Array[Rect2] = []
	for box: Rect2 in _stage.eyes_boxes(Rect2(0.1, 0.0, 0.5, 0.35)):
		out.append(Rect2(square.position + square.size * box.position, square.size * box.size))
	return out


func _covers(rect: Rect2, eyes: Array[Rect2]) -> bool:
	return eyes.any(func(eye: Rect2) -> bool: return rect.intersects(eye))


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

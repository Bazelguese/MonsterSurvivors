class_name DuelStage
extends Node3D
## La scena del duello col boss (docs/PIANO_BOSS.md, docs/PIANO_REGIA_DUELLO.md):
## domatore, punta e boss sulla stessa linea, nella radura (DuelScenery), e gli
## anelli che si stringono sul bersaglio quando arriva un colpo. Ascolta i
## segnali del duello; non decide niente. Posti, inquadrature e luce stanno in
## data/config/duel_stage.tres. La camera tiene un angolo solo: gli sprite sono
## quad girati una volta con CameraConfig.sprite_basis (niente billboard).
## Regia (passo D4): il boss è corrotto come i nemici dell'orda (shader
## duel_boss, occhi rossi); ogni mossa manda il suo disegno agli effetti del
## gioco (segnali technique_shown e hits_shown, per AttackEffects); la camera
## cambia inquadratura secondo chi agisce e dice all'interfaccia dove sono
## boss e domatore sullo schermo (anchors_changed).

## L'inclinazione della camera, per gli effetti (come tilt_changed della camera del gioco).
signal tilt_changed(tilt_degrees: float)
## Quanto è girata la camera, per gli effetti (come turn_changed della camera del gioco).
signal turn_changed(turn_degrees: float)
signal tamer_position_changed(tamer_position: Vector3)
## Una mossa è partita: stessi argomenti di technique_launched della squadra
## (per i cerchi a = b = centro; per linee e coni a = inizio, b = fine; senza
## mira a = b = origin).
signal technique_shown(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## Il disegno di una mossa nel punto in cui colpisce: stessi argomenti di
## hit_area_shown del combattimento. Serve alle mosse che nella partita si
## disegnano dopo il lancio (atterraggi, trappole che scattano, cristalli).
signal area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Un colpo è arrivato sul boss: stessi argomenti di enemies_hit dell'orda.
signal hits_shown(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray)
## Dove sono sullo schermo la testa del boss e quella del domatore (da 0 a 1).
signal anchors_changed(boss: Vector2, tamer: Vector2)
## Vita dei mostri (V9): dove sta sullo schermo (da 0 a 1) la testa del
## bersaglio dell'attacco del boss, il domatore o un mostro: lì nascono le scritte.
signal target_anchor_changed(at: Vector2)

## La corruzione dei nemici (data/config/corruption.tres) e lo shader del boss.
## Senza, il boss resta tinto di viola.
@export var corruption: CorruptionConfig
@export var boss_shader: Shader
## I numeri della scena. Senza, si usano quelli del gioco.
@export var config: DuelStageConfig

const DEFAULT_CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const ACTOR_SHADER: Shader = preload("res://shaders/duel_actor.gdshader")
const SHADOW_SHADER: Shader = preload("res://shaders/sprite_shadow.gdshader")
const CAMERA_FAR: float = 300.0
## Di quanto avanza il mostro di turno, e fin dove scatta quando colpisce.
const STEP_FORWARD: float = 0.8
const LUNGE_TO_BOSS: float = 3.0
## Quanto davanti al boss si vedono i colpi: al centro li coprirebbe lui.
const HIT_BEFORE_BOSS: float = 1.5
## Quanto restano larghi quando arrivano dal boss i mostri che scattano insieme.
const LUNGE_SPREAD: float = 0.25
const BOSS_TINT: Color = Color(0.62, 0.42, 0.9)
const FLASH: Color = Color(2.2, 2.2, 2.2)
## Gli scoppi sul boss si misurano su questa altezza, non sulla sua: con lui
## così grande coprirebbero tutto.
const BOSS_BURST: float = 3.2
## L'anello: parte largo così tante volte il bersaglio e si stringe fino a 1.
const RING_START: float = 3.4
const RING_RADIUS: float = 1.05
## L'anello dello scudo sta appena dentro quello del bersaglio.
const SHIELD_RING_SCALE: float = 0.86
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const DODGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const TAKEN_COLOR: Color = Color(1.0, 0.25, 0.2)
const WASTED_COLOR: Color = Color(0.45, 0.45, 0.5)
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
## Vita dei mostri (V9): un mostro KO è steso (gradi) e spento.
const KO_LEAN_DEGREES: float = 80.0
const KO_TINT: Color = Color(0.42, 0.42, 0.5)
## Le mosse che nella partita mostrano il disegno quando il colpo arriva, non
## al lancio (lo manda il combattimento): nel duello lo mostra la scena.
const LATE_DRAWN_EFFECTS: Array[TechniqueData.Effect] = [
	TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CRYSTAL_RAIN,
	TechniqueData.Effect.TRAP, TechniqueData.Effect.FLURRY, TechniqueData.Effect.DISCHARGE,
	TechniqueData.Effect.BOLT_RAIN, TechniqueData.Effect.DAMAGE_AND_BURN,
]
## Il raggio più piccolo con cui si disegna un colpo sul boss.
const MIN_AREA_RADIUS: float = 1.2

## I numeri in uso (config, o quelli del gioco se manca).
var _numbers: DuelStageConfig = DEFAULT_CONFIG
var _basis: Basis = Basis.IDENTITY
var _scenery: DuelScenery
var _root: Node3D
var _setup: DuelSetup
var _camera: Camera3D
## Il movimento della camera in corso, e dove sta andando.
var _shot: Tween
var _shot_position: Vector3 = Vector3.ZERO
var _anim_time: float = 0.0
var _tamer: MeshInstance3D
var _boss: MeshInstance3D
var _fighters: Array[MeshInstance3D] = []
## Dove sta ogni mostro a riposo (centro del quad).
var _homes: PackedVector3Array = PackedVector3Array()
## I posti a terra della squadra di questo duello.
var _places: PackedVector3Array = PackedVector3Array()
var _boss_home: Vector3 = Vector3.ZERO
## Dove sta il boss adesso a riposo: in piedi o sdraiato a terra.
var _boss_rest: Vector3 = Vector3.ZERO
## Il movimento del boss in corso (scossa, passo avanti, caduta): uno alla
## volta, così l'ultimo non viene disfatto da quello di prima.
var _boss_motion: Tween
## La posa del boss (in piedi o schiacciato a terra): a parte, così uno
## spostamento che parte subito dopo non la lascia a metà.
var _boss_pose: Tween
var _tamer_home: Vector3 = Vector3.ZERO
var _active: int = -1
var _target_ring: MeshInstance3D
## Vita dei mostri (V9): il bersaglio dell'attacco del boss (-1 = il domatore),
## dove stanno i suoi piedi, e chi è KO.
var _target: int = -1
var _target_at: Vector3 = Vector3.ZERO
var _knocked_out: Dictionary = {}
## Vita dei mostri (V10): l'anello dello scudo di ogni mostro che ce l'ha.
var _monster_shields: Dictionary = {}
## L'anello azzurro attorno al domatore finché ha lo scudo.
var _shield_ring: MeshInstance3D
var _shield: bool = false
var _barrier: bool = false
## Gli anelli in arrivo: {node, hit, left, total}.
var _rings: Array[Dictionary] = []


func _process(delta: float) -> void:
	_anim_time += delta
	if _boss != null and _boss.material_override is ShaderMaterial:
		(_boss.material_override as ShaderMaterial).set_shader_parameter(&"anim_time", _anim_time)
	for ring: Dictionary in _rings:
		ring["left"] = maxf(ring["left"] - delta, 0.0)
		var share: float = ring["left"] / ring["total"]
		var scale_now: float = lerpf(1.0, RING_START, share)
		(ring["node"] as MeshInstance3D).scale = Vector3(scale_now, 1.0, scale_now)


func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	_rings.clear()
	_fighters.clear()
	_homes.clear()
	_target = -1
	_numbers = config if config != null else DEFAULT_CONFIG
	_basis = _numbers.view_basis()
	_target_at = _numbers.tamer_at
	_knocked_out.clear()
	_monster_shields.clear()
	_active = -1
	_setup = setup
	_boss = null
	_build_world()
	_tamer = _add_tamer()
	_places = _numbers.places(setup.fighters.size())
	for i: int in mini(setup.fighters.size(), _places.size()):
		var fighter: DuelFighter = setup.fighters[i]
		var stage: int = fighter.stage - 1
		var faces_right: bool = _faces_right(fighter.monster, stage)
		var sprite: MeshInstance3D = _add_sprite(fighter.monster.sprite_at(stage), _sprite_size(fighter.monster, stage), _places[i], not faces_right, Color.WHITE)
		sprite.name = "Fighter%d" % i
		_fighters.append(sprite)
		_homes.append(sprite.position)
	var boss_stage: int = boss.stage - 1
	_boss = _add_sprite(boss.monster.sprite_at(boss_stage), boss.sprite_size, _numbers.boss_at, _faces_right(boss.monster, boss_stage), BOSS_TINT)
	_boss.name = "Boss"
	_corrupt_boss(boss.monster.sprite_at(boss_stage), _faces_right(boss.monster, boss_stage))
	_boss_home = _boss.position
	_boss_rest = _boss_home
	_target_ring = _add_ring(Color.WHITE)
	_target_ring.visible = false
	_shield_ring = _add_ring(SHIELD_COLOR)
	_shield_ring.position = _tamer_home
	_shield_ring.scale = Vector3(SHIELD_RING_SCALE, 1.0, SHIELD_RING_SCALE)
	_shield_ring.visible = false
	tilt_changed.emit(_numbers.tilt_degrees)
	turn_changed.emit(_numbers.turn_degrees)
	tamer_position_changed.emit(_numbers.tamer_at)
	_emit_anchors()


func on_choices_offered(fighter: int, _names: PackedStringArray, _elements: Array[TypeData], _costs: PackedFloat32Array, _damages: PackedInt32Array, _matchups: PackedInt32Array, _affordable: PackedByteArray, _reactions: PackedStringArray, _notes: PackedStringArray) -> void:
	_active = fighter
	_frame(_numbers.choice_shot, 0.35)
	for i: int in _fighters.size():
		if _knocked_out.has(i):
			continue  # chi è KO resta steso
		var forward: Vector3 = _numbers.line() * STEP_FORWARD if i == fighter else Vector3.ZERO
		_new_motion(_fighters[i]).tween_property(_fighters[i], ^"position", _homes[i] + forward, 0.15)


func on_action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int) -> void:
	_strike(fighter, element)
	_show_move(fighter, choice)
	_show_hit(element, damage, matchup)


func on_counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int) -> void:
	_strike(fighter, element)
	_show_hit(element, damage, matchup)


# Tutta la squadra scatta sul boss.
func on_all_out_resolved(_damage: int) -> void:
	for i: int in _fighters.size():
		_strike(i, null)
	_burst(_boss_rest, Color.WHITE, BOSS_BURST * 0.55, 0.12)
	_frame(_numbers.close_shot, 0.15)


# La reazione: uno scoppio più grande, del colore dei suoi due elementi.
func on_reaction_triggered(reaction: ReactionData, _damage: int, _effect: int) -> void:
	_burst(_boss_rest, reaction.element_a.color if reaction.element_a != null else Color.WHITE, BOSS_BURST * 0.5, 0.22)
	_burst(_boss_rest, reaction.element_b.color if reaction.element_b != null else Color.WHITE, BOSS_BURST * 0.35, 0.3)


# Il boss va a terra (sdraiato e schiacciato) o si rialza.
func on_boss_downed(down: bool) -> void:
	var height: float = _boss.mesh.get_aabb().size.y
	_boss_rest = _boss_home - _basis.y * (height * 0.28) if down else _boss_home
	if down:
		_frame(_numbers.close_shot, 0.2)
	if _boss_pose != null and _boss_pose.is_valid():
		_boss_pose.kill()
	_boss_pose = _boss.create_tween()
	_boss_pose.tween_property(_boss, ^"scale", Vector3(1.15, 0.45, 1.0) if down else Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_new_boss_motion().tween_property(_boss, ^"position", _boss_rest, 0.25)


# Il mostro fighter scatta verso il boss e torna al suo posto; il boss incassa.
func _strike(fighter: int, element: TypeData) -> void:
	if fighter < _fighters.size() and not _knocked_out.has(fighter):  # chi è KO resta steso
		# Scatta verso il boss e torna al suo posto.
		var sprite: MeshInstance3D = _fighters[fighter]
		var line: Vector3 = _numbers.line()
		var aside: Vector3 = _places[fighter] - _numbers.tamer_at
		aside = (aside - line * aside.dot(line)) * LUNGE_SPREAD
		var reach: Vector3 = _numbers.boss_at - line * LUNGE_TO_BOSS + aside + _homes[fighter] - _places[fighter]
		var lunge: Tween = _new_motion(sprite)
		lunge.tween_property(sprite, ^"position", reach, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lunge.tween_property(sprite, ^"position", _homes[fighter], 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_frame(_numbers.strike_shot, 0.15)
	_flash(_boss, 0.1)
	_shake(_boss, _boss_rest, 0.25, 0.1)


func on_boss_attack_started(_attack: BossAttackData, _index: int) -> void:
	# Il boss si fa avanti verso la squadra e torna.
	_frame(_numbers.defense_shot, 0.3)
	var lunge: Tween = _new_boss_motion()
	lunge.tween_property(_boss, ^"position", _boss_rest - _numbers.line() * 0.8, 0.15)
	lunge.tween_property(_boss, ^"position", _boss_rest, 0.3)


## Vita dei mostri (V9): da collegare al segnale boss_target_changed del duello.
## L'anello e gli effetti dei colpi vanno sul bersaglio: il domatore o un mostro.
func on_boss_target_changed(fighter: int) -> void:
	_target = fighter
	_target_at = ground_of(fighter)
	if _target_ring != null:
		_target_ring.position = _middle_of(fighter)
	_emit_target_anchor()


## Vita dei mostri (V9): da collegare al segnale fighter_knocked_out del duello.
func on_fighter_knocked_out(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out[fighter] = true
	var sprite: MeshInstance3D = _fighters[fighter]
	var side: float = (sprite.mesh as QuadMesh).size.y
	var lie: Tween = sprite.create_tween().set_parallel(true)
	lie.tween_property(sprite, ^"rotation_degrees:z", KO_LEAN_DEGREES, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	lie.tween_property(sprite, ^"position", _homes[fighter] - _basis.y * (side * 0.3), 0.35)
	_set_tint(sprite, KO_TINT)


## Dove stanno i piedi del mostro fighter a riposo (-1 = il domatore).
func ground_of(fighter: int) -> Vector3:
	return _places[fighter] if fighter >= 0 and fighter < _places.size() else _numbers.tamer_at


# Il centro della figura a riposo, dove si stringono gli anelli.
func _middle_of(fighter: int) -> Vector3:
	return _homes[fighter] if fighter >= 0 and fighter < _homes.size() else _tamer_home


## Da collegare al segnale lights_changed degli effetti a volume: scoppi e
## fulmini accendono la radura, i mostri, il domatore e il boss.
func on_effect_lights_changed(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	if _scenery == null or _boss == null:
		return
	_scenery.set_lights(spots, glows)
	for figure: MeshInstance3D in _fighters + [_tamer, _boss]:
		DuelScenery.teach_lights(figure.material_override as ShaderMaterial, spots, glows, _numbers.light_gain)


## Per le prove: chi è steso e dove sta l'anello.
func knocked_out_fighters() -> Array:
	return _knocked_out.keys()


func target_position() -> Vector3:
	return _target_at


func on_hit_incoming(hit: int, seconds: float, color: Color) -> void:
	var node: MeshInstance3D = _add_ring(color)
	node.position = _middle_of(_target)
	node.scale = Vector3(RING_START, 1.0, RING_START)
	_rings.append({"node": node, "hit": hit, "left": seconds, "total": maxf(seconds, 0.01)})
	_target_ring.visible = true


# Una mossa senza colpo: chi la usa fa un saltello sul posto.
func on_support_resolved(fighter: int, choice: int, _family: int) -> void:
	_show_move(fighter, choice)
	if fighter >= _fighters.size():
		return
	var sprite: MeshInstance3D = _fighters[fighter]
	var hop: Tween = sprite.create_tween()
	hop.tween_property(sprite, ^"position", _homes[fighter] + Vector3(0.0, 0.5, 0.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, ^"position", _homes[fighter], 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func on_shield_changed(active: bool) -> void:
	_shield = active
	_shield_ring.visible = _shield or _barrier


func on_tamer_healed(_amount: int) -> void:
	_burst(_tamer_home, Color(0.35, 0.8, 0.45), 0.9, 0.0)


# La Raffica: uno scoppio in più per ogni colpo dopo il primo.
func on_flurry_resolved(hits: int, _damage_each: int) -> void:
	for k: int in range(1, hits):
		_burst(_boss_rest + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), 0.0), Color.WHITE, BOSS_BURST * 0.18, 0.1 + 0.1 * k)


# Pressione fuori tempo: l'anello di quel colpo diventa grigio.
func on_hit_wasted(hit: int) -> void:
	for ring: Dictionary in _rings:
		if ring["hit"] == hit:
			((ring["node"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = WASTED_COLOR
			return


## Vita dei mostri (V10): da collegare al segnale fighter_revived del duello.
func on_fighter_revived(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out.erase(fighter)
	var sprite: MeshInstance3D = _fighters[fighter]
	var rise: Tween = sprite.create_tween().set_parallel(true)
	rise.tween_property(sprite, ^"rotation_degrees:z", 0.0, 0.3)
	rise.tween_property(sprite, ^"position", _homes[fighter], 0.3)
	_set_tint(sprite, Color.WHITE)
	_burst(_places[fighter], Color(0.35, 0.8, 0.45), 1.0, 0.0)


## Vita dei mostri (V10): da collegare al segnale fighter_shield_changed del duello.
func on_fighter_shield_changed(fighter: int, active: bool) -> void:
	if fighter < 0 or fighter >= _places.size():
		return
	if active and not _monster_shields.has(fighter):
		var ring: MeshInstance3D = _add_ring(SHIELD_COLOR)
		ring.position = _homes[fighter]
		ring.scale = Vector3(SHIELD_RING_SCALE, 1.0, SHIELD_RING_SCALE)
		_monster_shields[fighter] = ring
	elif not active and _monster_shields.has(fighter):
		(_monster_shields[fighter] as MeshInstance3D).queue_free()
		_monster_shields.erase(fighter)


## Vita dei mostri (V10): da collegare al segnale fighter_stage_changed del duello
## (la medusa che salva torna allo stadio 1: cambia disegno).
func on_fighter_stage_changed(fighter: int, stage: int) -> void:
	if fighter < 0 or fighter >= _fighters.size() or _setup == null:
		return
	var data: MonsterData = _setup.fighters[fighter].monster
	var sprite: MeshInstance3D = _fighters[fighter]
	var side: float = _sprite_size(data, stage - 1)
	# L'ombra usa la stessa forma: cambia di misura con lei.
	(sprite.mesh as QuadMesh).size = Vector2(side, side)
	(sprite.material_override as ShaderMaterial).set_shader_parameter(&"sprite", data.sprite_at(stage - 1))
	((sprite.get_node(^"Shadow") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"sprite", data.sprite_at(stage - 1))
	# Il disegno nuovo può guardare dall'altra parte.
	var mirrored: bool = not _faces_right(data, stage - 1)
	for figure: MeshInstance3D in [sprite, sprite.get_node(^"Shadow")]:
		(figure.material_override as ShaderMaterial).set_shader_parameter(&"flip", mirrored)
	# Una scossa o un saltello a metà la riporterebbe all'altezza di prima.
	for motion: Tween in sprite.get_meta(&"motions", []) as Array:
		motion.kill()
	_homes[fighter] = _places[fighter] + _basis.y * (side * 0.5)
	sprite.position = _homes[fighter]
	# Gli anelli già in scena la seguono.
	if _monster_shields.has(fighter):
		(_monster_shields[fighter] as MeshInstance3D).position = _homes[fighter]
	if _target == fighter:
		_target_ring.position = _homes[fighter]
		for ring: Dictionary in _rings:
			(ring["node"] as MeshInstance3D).position = _homes[fighter]
	_burst(_places[fighter], SHIELD_COLOR, 1.4, 0.0)


## Da collegare al segnale boss_state_damage del duello: scariche, trappole,
## creature, colpi che tornano. Un lampo piccolo in un punto a caso del boss.
func on_boss_state_damage(_kind: String, _damage: int) -> void:
	_burst(_boss_rest + Vector3(randf_range(-0.7, 0.7), randf_range(-0.6, 0.8), 0.0), SHIELD_COLOR, 0.6, 0.0)


## Da collegare al segnale move_closed del duello: la mossa incassa, il colpo
## si sente di più.
func on_move_closed(_fighter: int, _choice: int, _text: String) -> void:
	_shake_camera(0.3)
	for k: int in 3:
		_burst(_boss_rest, PARRY_COLOR, 1.2 + 0.5 * k, 0.08 * k)


## Da collegare al segnale barrier_changed del duello: l'anello dello scudo
## attorno al domatore, finché la barriera regge.
func on_barrier_changed(amount: int) -> void:
	_barrier = amount > 0
	_shield_ring.visible = _shield or _barrier


## Da collegare al segnale fighter_dug del duello: la talpa va sottoterra e ne esce.
func on_fighter_dug(fighter: int, under: bool) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	var sprite: MeshInstance3D = _fighters[fighter]
	var depth: float = (sprite.mesh as QuadMesh).size.y
	var move: Tween = sprite.create_tween()
	if not under:
		sprite.visible = true
	move.tween_property(sprite, ^"position", _homes[fighter] - _basis.y * (depth if under else 0.0), 0.25)
	if under:
		move.tween_property(sprite, ^"visible", false, 0.0)
	_burst(_places[fighter], Color(0.62, 0.46, 0.3), 1.0, 0.0)


func on_hit_resolved(hit: int, result: int, _damage: int) -> void:
	# Vita dei mostri (V10): il boss confuso si colpisce da solo.
	if result == DuelSystem.Defense.SELF:
		_burst(_boss_rest + Vector3(0.0, 1.0, 0.0), TAKEN_COLOR, 1.2, 0.0)
		_shake(_boss, _boss_rest, 0.2, 0.12)
		return
	for i: int in _rings.size():
		if _rings[i]["hit"] == hit:
			(_rings[i]["node"] as MeshInstance3D).queue_free()
			_rings.remove_at(i)
			break
	_target_ring.visible = not _rings.is_empty()
	# Vita dei mostri (V9): il colpo è su un mostro.
	if _target >= 0 and _target < _fighters.size():
		_monster_hit_result(_target, result)
		return
	match result:
		DuelSystem.Defense.PARRIED:
			_burst(_tamer_home, PARRY_COLOR, 1.3, 0.0)
			var punch: Tween = _tamer.create_tween()
			punch.tween_property(_tamer, ^"scale", Vector3(1.25, 0.85, 1.25), 0.05)
			punch.tween_property(_tamer, ^"scale", Vector3.ONE, 0.15)
		DuelSystem.Defense.BLOCKED:
			_burst(_tamer_home, SHIELD_COLOR, 1.2, 0.0)
		DuelSystem.Defense.DODGED:
			_burst(_tamer_home, DODGE_COLOR, 0.7, 0.0)
			var hop: Tween = _tamer.create_tween()
			hop.tween_property(_tamer, ^"position", _tamer_home - _numbers.line(), 0.08)
			hop.tween_property(_tamer, ^"position", _tamer_home, 0.22)
		_:
			_shake_camera(0.18)
			_burst(_tamer_home, TAKEN_COLOR, 1.0, 0.0)
			_flash(_tamer, 0.12, TAKEN_COLOR)
			_shake(_tamer, _tamer_home, 0.2, 0.12)


# Vita dei mostri (V9): com'è andato un colpo del boss sul mostro i.
func _monster_hit_result(i: int, result: int) -> void:
	var sprite: MeshInstance3D = _fighters[i]
	var home: Vector3 = _homes[i]
	match result:
		DuelSystem.Defense.PARRIED:
			_burst(home, PARRY_COLOR, 1.3, 0.0)
		DuelSystem.Defense.DODGED:
			_burst(home, DODGE_COLOR, 0.7, 0.0)
			if not _knocked_out.has(i):
				var hop: Tween = _new_motion(sprite)
				hop.tween_property(sprite, ^"position", home - _numbers.line() * 0.8, 0.08)
				hop.tween_property(sprite, ^"position", home, 0.22)
		_:
			_shake_camera(0.15)
			_burst(home, TAKEN_COLOR, 1.0, 0.0)
			if not _knocked_out.has(i):
				_flash(sprite, 0.12, TAKEN_COLOR)
				_shake(sprite, home, 0.2, 0.12)


# Dove sta sullo schermo la testa del bersaglio (come _emit_anchors).
func _emit_target_anchor() -> void:
	if _camera == null or not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var height: float = _numbers.tamer_height
	if _target >= 0 and _target < _fighters.size():
		height = (_fighters[_target].mesh as QuadMesh).size.y
	var now: Vector3 = _camera.position
	_camera.position = _shot_position
	var head: Vector2 = _camera.unproject_position(_target_at + Vector3(0.0, height * 0.6, 0.0)) / view
	_camera.position = now
	target_anchor_changed.emit(head)


func on_duel_ended(won: bool) -> void:
	_frame(_numbers.wide_shot, 0.6)
	for ring: Dictionary in _rings:
		(ring["node"] as MeshInstance3D).queue_free()
	_rings.clear()
	_target_ring.visible = false
	if won:
		# Il boss si accascia e svanisce.
		if _boss_pose != null and _boss_pose.is_valid():
			_boss_pose.kill()
		var fall: Tween = _new_boss_motion().set_parallel(true)
		fall.tween_property(_boss, ^"scale", Vector3(1.15, 0.05, 1.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(_boss, ^"position", _boss_home - _basis.y * (_boss.mesh.get_aabb().size.y * 0.5), 0.9)
	else:
		# Il domatore cade a terra.
		var fall: Tween = _tamer.create_tween().set_parallel(true)
		fall.tween_property(_tamer, ^"rotation:z", PI * 0.5, 0.5)
		fall.tween_property(_tamer, ^"position", _numbers.tamer_at + _basis.y * (_numbers.tamer_height * 0.22), 0.5)


# --- Costruzione ---

func _build_world() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = _numbers.fov_degrees
	camera.far = CAMERA_FAR
	_root.add_child(camera)
	camera.basis = _basis
	camera.position = _numbers.eye_for(_numbers.wide_shot)
	camera.current = true
	_camera = camera
	_shot_position = camera.position
	_scenery = DuelScenery.new()
	_scenery.name = "Scenery"
	_root.add_child(_scenery)
	_scenery.build(_numbers)


# Il domatore: la sagoma provvisoria, finché non c'è il disegno vero.
func _add_tamer() -> MeshInstance3D:
	var tamer: MeshInstance3D = _add_sprite(_numbers.tamer_idle, _numbers.tamer_height, _numbers.tamer_at, false, Color.WHITE)
	tamer.name = "Tamer"
	_tamer_home = tamer.position
	return tamer


# Uno sprite in piedi sul terreno nel punto ground, alto side unità, rivolto
# alla camera. mirrored = specchiato in orizzontale.
func _add_sprite(texture: Texture2D, side: float, ground: Vector3, mirrored: bool, tint: Color) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(side, side)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ACTOR_SHADER
	material.set_shader_parameter(&"sprite", texture)
	material.set_shader_parameter(&"flip", mirrored)
	var sprite: MeshInstance3D = MeshInstance3D.new()
	sprite.mesh = quad
	sprite.material_override = material
	sprite.basis = _basis
	sprite.position = ground + _basis.y * (side * 0.5)
	_set_tint(sprite, tint)
	_root.add_child(sprite)
	_add_shadow(sprite, texture, mirrored)
	return sprite


func _set_tint(sprite: MeshInstance3D, tint: Color) -> void:
	(sprite.material_override as ShaderMaterial).set_shader_parameter(&"tint", tint)


# L'ombra a terra: la stessa forma dello sprite, attaccata a lui (ne segue
# scatti e cadute), che lo shader stende dalla parte opposta alla luna.
func _add_shadow(sprite: MeshInstance3D, texture: Texture2D, mirrored: bool) -> void:
	var tilt: float = deg_to_rad(_numbers.tilt_degrees)
	var turn: float = deg_to_rad(_numbers.turn_degrees)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADOW_SHADER
	material.render_priority = -1
	material.set_shader_parameter(&"sprite", texture)
	material.set_shader_parameter(&"use_sprite", true)
	material.set_shader_parameter(&"flip", mirrored)
	material.set_shader_parameter(&"view_tilt", Vector2(sin(tilt), cos(tilt)))
	material.set_shader_parameter(&"view_turn", Vector2(sin(turn), cos(turn)))
	material.set_shader_parameter(&"shadow_reach", _numbers.shadow_reach)
	material.set_shader_parameter(&"shadow_color", _numbers.shadow_color)
	TerrainData.teach(null, material)
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = sprite.mesh
	shadow.material_override = material
	# L'ombra finisce lontano dalla forma da cui nasce: senza margine Godot la
	# toglierebbe quando la forma esce dallo schermo.
	shadow.extra_cull_margin = 8.0
	sprite.add_child(shadow)


# Un anello in piedi attorno a una figura, rivolto alla camera e sempre
# davanti a tutto: con la camera così bassa, steso a terra sarebbe una riga.
func _add_ring(color: Color) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.07
	torus.outer_radius = RING_RADIUS
	torus.rings = 64
	torus.ring_segments = 6
	var material: StandardMaterial3D = _flat_material(color, true)
	material.no_depth_test = true
	material.render_priority = 10
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	ring.basis = _basis * Basis(Vector3.RIGHT, PI * 0.5)
	ring.position = _tamer_home
	_root.add_child(ring)
	return ring


func _flat_material(color: Color, transparent: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _faces_right(monster: MonsterData, stage: int) -> bool:
	if monster.stages.is_empty():
		return monster.sprite_faces_right
	return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].sprite_faces_right


func _sprite_size(monster: MonsterData, stage: int) -> float:
	if monster.stages.is_empty():
		return monster.sprite_size
	return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].sprite_size


# --- Piccoli effetti ---

# Uno scoppio: una palla del colore dato che si allarga e svanisce.
func _burst(at: Vector3, color: Color, radius: float, delay: float) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	var material: StandardMaterial3D = _flat_material(Color(color, 0.7), true)
	var burst: MeshInstance3D = MeshInstance3D.new()
	burst.mesh = ball
	burst.material_override = material
	burst.position = at + _basis.z * 0.4
	burst.scale = Vector3.ONE * 0.2
	_root.add_child(burst)
	var grow: Tween = burst.create_tween()
	grow.tween_interval(delay)
	grow.tween_property(burst, ^"scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grow.parallel().tween_property(material, ^"albedo_color:a", 0.0, 0.18)
	grow.tween_callback(burst.queue_free)


# --- Regia ---

# Il boss corrotto: lo sprite passa nello shader della corruzione dei nemici,
# con la maschera dei suoi occhi (sempre rossi).
func _corrupt_boss(texture: Texture2D, faces_right: bool) -> void:
	if corruption == null or boss_shader == null or texture == null:
		return
	var image: Image = texture.get_image()
	image.generate_mipmaps()
	var stack: Texture2DArray = Texture2DArray.new()
	stack.create_from_images([image])
	var eyes: Texture2DArray = Texture2DArray.new()
	eyes.create_from_images([corruption.eye_mask(texture)])
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = boss_shader
	material.set_shader_parameter(&"sprites", stack)
	material.set_shader_parameter(&"eye_masks", eyes)
	# Il boss guarda a sinistra, verso la squadra: specchiato se il disegno guarda a destra.
	material.set_shader_parameter(&"mirrored", -1.0 if faces_right else 1.0)
	material.set_shader_parameter(&"flash", 0.0)
	material.set_shader_parameter(&"anim_time", 0.0)
	corruption.apply(material)
	_boss.material_override = material


# Porta la camera su un'inquadratura (DuelStageConfig), in seconds secondi.
# Cambia solo la posizione: l'inclinazione resta quella degli sprite.
func _frame(shot: Vector4, seconds: float) -> void:
	if _camera == null:
		return
	if _shot != null and _shot.is_valid():
		_shot.kill()
	_shot_position = _numbers.eye_for(shot)
	_emit_anchors()
	_shot = _camera.create_tween()
	_shot.tween_property(_camera, ^"position", _shot_position, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Una scossa della camera (colpo preso), poi torna dov'era diretta.
func _shake_camera(amount: float) -> void:
	if _camera == null:
		return
	if _shot != null and _shot.is_valid():
		_shot.kill()
	_shot = _camera.create_tween()
	for k: int in 4:
		var side: float = amount * (1.0 - k * 0.25) * (1.0 if k % 2 == 0 else -1.0)
		_shot.tween_property(_camera, ^"position", _shot_position + _basis * Vector3(side, side * 0.5, 0.0), 0.035)
	_shot.tween_property(_camera, ^"position", _shot_position, 0.05)


# Dice agli effetti del gioco di disegnare la mossa: dal mostro al boss.
func _show_move(fighter: int, choice: int) -> void:
	if _setup == null or choice <= 0 or fighter >= _setup.fighters.size() or fighter >= _places.size():
		return
	var moves: Array[TechniqueData] = _setup.fighters[fighter].moves
	if choice > moves.size():
		return
	var move: TechniqueData = moves[choice - 1]
	var origin: Vector2 = Vector2(_places[fighter].x, _places[fighter].z)
	var target: Vector2 = _hit_point()
	if move.shape == TechniqueData.Shape.CIRCLE or move.effect == TechniqueData.Effect.CHAIN:
		# Le catene non hanno mira: nella partita partono dal primo nemico.
		technique_shown.emit(fighter, move, origin, target, target)
	elif move.shape == TechniqueData.Shape.NO_AIM:
		technique_shown.emit(fighter, move, origin, origin, origin)
	else:
		technique_shown.emit(fighter, move, origin, origin, target)
	if LATE_DRAWN_EFFECTS.has(move.effect) or move.gesture == TechniqueData.Gesture.SUMMON or move.grab_count > 0:
		var color: Color = move.type.color if move.type != null else Color.WHITE
		area_shown.emit(TechniqueData.Shape.CIRCLE, target, target, maxf(move.radius, MIN_AREA_RADIUS), color, move.vfx, move.vfx_sheet)


# Dove si vedono i colpi sul boss (x, z): un passo davanti a lui.
func _hit_point() -> Vector2:
	var at: Vector3 = _numbers.boss_at - _numbers.line() * HIT_BEFORE_BOSS
	return Vector2(at.x, at.z)


# Dice agli effetti del gioco che un colpo è arrivato sul boss.
func _show_hit(element: TypeData, damage: int, matchup: int) -> void:
	hits_shown.emit(PackedVector2Array([_hit_point()]), PackedFloat32Array([float(damage)]),
			PackedColorArray([element.color if element != null else Color.WHITE]), PackedByteArray([1 if matchup > 0 else 0]))


# Dove saranno sullo schermo boss e domatore quando la camera arriva dove sta
# andando: l'interfaccia ci mette le scritte, che così nascono al posto giusto
# anche mentre l'inquadratura cambia.
func _emit_anchors() -> void:
	if _camera == null or _boss == null or not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	# Si guarda dalla posizione d'arrivo, poi la camera torna dov'era (nello
	# stesso istante: a schermo non si vede).
	var now: Vector3 = _camera.position
	_camera.position = _shot_position
	var boss_top: Vector3 = _boss_home + _basis.y * (_boss.mesh.get_aabb().size.y * 0.5)
	var boss_at: Vector2 = _camera.unproject_position(boss_top) / view
	var tamer_at: Vector2 = _camera.unproject_position(_tamer_home + _basis.y * (_numbers.tamer_height * 0.5)) / view
	_camera.position = now
	anchors_changed.emit(boss_at, tamer_at)


# Un lampo di colore sulla figura, poi torna com'era. Il boss lampeggia sempre
# di bianco (il suo shader ha un colore solo).
func _flash(node: MeshInstance3D, delay: float, flash_color: Color = FLASH) -> void:
	var material: ShaderMaterial = node.material_override as ShaderMaterial
	if node != _boss:
		material.set_shader_parameter(&"flash_color", Vector3(flash_color.r, flash_color.g, flash_color.b))
	var flash: Tween = node.create_tween()
	flash.tween_interval(delay)
	var light_up: Callable = func(amount: float) -> void: material.set_shader_parameter(&"flash", amount)
	flash.tween_method(light_up, 0.0, 0.85, 0.03)
	flash.tween_method(light_up, 0.85, 0.0, 0.2)


# Un movimento di una figura, ricordato: chi cambia stadio a metà lo ferma.
func _new_motion(node: MeshInstance3D) -> Tween:
	var motion: Tween = node.create_tween()
	var motions: Array = (node.get_meta(&"motions", []) as Array).filter(func(old: Tween) -> bool: return old.is_valid())
	motions.append(motion)
	node.set_meta(&"motions", motions)
	return motion


# Un movimento nuovo del boss: ferma quello che c'era.
func _new_boss_motion() -> Tween:
	if _boss_motion != null and _boss_motion.is_valid():
		_boss_motion.kill()
	_boss_motion = _boss.create_tween()
	return _boss_motion


func _shake(node: MeshInstance3D, home: Vector3, amount: float, delay: float) -> void:
	var shake: Tween = _new_boss_motion() if node == _boss else _new_motion(node)
	shake.tween_interval(delay)
	for k: int in 4:
		var side: float = amount * (1.0 - k * 0.25) * (1.0 if k % 2 == 0 else -1.0)
		shake.tween_property(node, ^"position", home + _basis.x * side, 0.04)
	shake.tween_property(node, ^"position", home, 0.04)

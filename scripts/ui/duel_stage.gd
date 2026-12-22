class_name DuelStage
extends Node3D
## La scena del duello col boss vista di lato (docs/PIANO_BOSS.md): domatore e
## mostri a sinistra, boss a destra, e gli anelli che si stringono sul
## domatore quando arriva un colpo. Ascolta i segnali del duello; non decide
## niente. Camera fissa: gli sprite sono quad girati una volta sola con
## CameraConfig.sprite_basis (niente billboard).
## Regia (passo D4): il boss è corrotto come i nemici dell'orda (shader
## duel_boss, occhi rossi); ogni mossa manda il suo disegno agli effetti del
## gioco (segnali technique_shown e hits_shown, per AttackEffects); la camera
## cambia inquadratura secondo chi agisce e dice all'interfaccia dove sono
## boss e domatore sullo schermo (anchors_changed).

## L'inclinazione della camera, per gli effetti (come tilt_changed della camera del gioco).
signal tilt_changed(tilt_degrees: float)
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

const TILT_DEGREES: float = 24.0
const CAMERA_DISTANCE: float = 15.5
const CAMERA_FOV: float = 38.0
const LOOK_AT: Vector3 = Vector3(0.0, 0.5, 0.0)
const TAMER_AT: Vector3 = Vector3(-5.6, 0.0, 0.0)
## I posti dei mostri, per quanti sono in campo (passo R2 della riserva): in 4
## stanno su due file, sfalsate perché si vedano tutti.
const SQUAD_PLACES: Dictionary = {
	2: [Vector3(-2.2, 0.0, -1.5), Vector3(-2.9, 0.0, 1.1)],
	3: [Vector3(-2.3, 0.0, -1.9), Vector3(-3.1, 0.0, 0.0), Vector3(-2.3, 0.0, 1.9)],
	4: [Vector3(-0.9, 0.0, -2.0), Vector3(-3.2, 0.0, -2.0), Vector3(-1.7, 0.0, 1.6), Vector3(-4.1, 0.0, 1.6)],
}
const BOSS_AT: Vector3 = Vector3(3.6, 0.0, 0.0)
## Di quanto avanza il mostro di turno, e fin dove scatta quando colpisce.
const STEP_FORWARD: float = 0.8
const LUNGE_TO_BOSS: float = 1.9
const BACKGROUND: Color = Color(0.05, 0.06, 0.1)
const GROUND: Color = Color(0.1, 0.11, 0.17)
const BOSS_TINT: Color = Color(0.62, 0.42, 0.9)
const FLASH: Color = Color(2.2, 2.2, 2.2)
const TAMER_COLOR: Color = Color(0.95, 0.95, 0.95)
const TAMER_HEIGHT: float = 1.5
## L'anello: parte largo così tante volte il bersaglio e si stringe fino a 1.
const RING_START: float = 3.4
const RING_RADIUS: float = 1.05
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const DODGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const TAKEN_COLOR: Color = Color(1.0, 0.25, 0.2)
const WASTED_COLOR: Color = Color(0.45, 0.45, 0.5)
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
## Vita dei mostri (V9): un mostro KO è steso (gradi) e spento.
const KO_LEAN_DEGREES: float = 80.0
const KO_TINT: Color = Color(0.42, 0.42, 0.5)
## Le inquadrature: il punto guardato e la distanza della camera.
## Le mosse che nella partita mostrano il disegno quando il colpo arriva, non
## al lancio (lo manda il combattimento): nel duello lo mostra la scena.
const LATE_DRAWN_EFFECTS: Array[TechniqueData.Effect] = [
	TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CRYSTAL_RAIN,
	TechniqueData.Effect.TRAP, TechniqueData.Effect.FLURRY, TechniqueData.Effect.DISCHARGE,
	TechniqueData.Effect.BOLT_RAIN, TechniqueData.Effect.DAMAGE_AND_BURN,
]
## Il raggio più piccolo con cui si disegna un colpo sul boss.
const MIN_AREA_RADIUS: float = 1.2
const SHOT_SQUAD_LOOK: Vector3 = Vector3(-0.9, 0.5, 0.0)
const SHOT_SQUAD_DISTANCE: float = 14.2
const SHOT_BOSS_LOOK: Vector3 = Vector3(1.0, 0.7, 0.0)
const SHOT_BOSS_DISTANCE: float = 13.6
const SHOT_BOSS_CLOSE_LOOK: Vector3 = Vector3(1.6, 0.8, 0.0)
const SHOT_BOSS_CLOSE_DISTANCE: float = 12.4
const SHOT_DEFENSE_LOOK: Vector3 = Vector3(-1.5, 0.5, 0.0)
const SHOT_DEFENSE_DISTANCE: float = 13.6

var _basis: Basis = CameraConfig.sprite_basis(TILT_DEGREES, 0.0)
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
## I posti a terra della squadra di questo duello (da SQUAD_PLACES).
var _places: Array = []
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
var _target_at: Vector3 = TAMER_AT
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
	_target_at = TAMER_AT
	_knocked_out.clear()
	_monster_shields.clear()
	_active = -1
	_setup = setup
	_boss = null
	_build_world()
	_tamer = _add_tamer()
	# Con un mostro solo si usano i posti da 2.
	_places = SQUAD_PLACES[clampi(setup.fighters.size(), 2, 4)]
	for i: int in mini(setup.fighters.size(), _places.size()):
		var fighter: DuelFighter = setup.fighters[i]
		var stage: int = fighter.stage - 1
		var faces_right: bool = _faces_right(fighter.monster, stage)
		var sprite: MeshInstance3D = _add_sprite(fighter.monster.sprite_at(stage), _sprite_size(fighter.monster, stage), _places[i], not faces_right, Color.WHITE)
		_fighters.append(sprite)
		_homes.append(sprite.position)
	var boss_stage: int = boss.stage - 1
	_boss = _add_sprite(boss.monster.sprite_at(boss_stage), boss.sprite_size, BOSS_AT, _faces_right(boss.monster, boss_stage), BOSS_TINT)
	_corrupt_boss(boss.monster.sprite_at(boss_stage), _faces_right(boss.monster, boss_stage))
	_boss_home = _boss.position
	_boss_rest = _boss_home
	_target_ring = _add_ring(Color.WHITE, 0.03)
	_target_ring.visible = false
	_shield_ring = _add_ring(SHIELD_COLOR, 0.07)
	_shield_ring.scale = Vector3(0.6, 1.0, 0.6)
	_shield_ring.visible = false
	tilt_changed.emit(TILT_DEGREES)
	tamer_position_changed.emit(TAMER_AT)
	_emit_anchors()


func on_choices_offered(fighter: int, _names: PackedStringArray, _elements: Array[TypeData], _costs: PackedFloat32Array, _damages: PackedInt32Array, _matchups: PackedInt32Array, _affordable: PackedByteArray, _reactions: PackedStringArray, _notes: PackedStringArray) -> void:
	_active = fighter
	_frame(SHOT_SQUAD_LOOK, SHOT_SQUAD_DISTANCE, 0.35)
	for i: int in _fighters.size():
		if _knocked_out.has(i):
			continue  # chi è KO resta steso
		var forward: Vector3 = Vector3(STEP_FORWARD, 0.0, 0.0) if i == fighter else Vector3.ZERO
		_fighters[i].create_tween().tween_property(_fighters[i], ^"position", _homes[i] + forward, 0.15)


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
	_burst(_boss_rest, Color.WHITE, _boss.mesh.get_aabb().size.y * 0.55, 0.12)
	_frame(SHOT_BOSS_CLOSE_LOOK, SHOT_BOSS_CLOSE_DISTANCE, 0.15)


# La reazione: uno scoppio più grande, del colore dei suoi due elementi.
func on_reaction_triggered(reaction: ReactionData, _damage: int, _effect: int) -> void:
	_burst(_boss_rest, reaction.element_a.color if reaction.element_a != null else Color.WHITE, _boss.mesh.get_aabb().size.y * 0.5, 0.22)
	_burst(_boss_rest, reaction.element_b.color if reaction.element_b != null else Color.WHITE, _boss.mesh.get_aabb().size.y * 0.35, 0.3)


# Il boss va a terra (sdraiato e schiacciato) o si rialza.
func on_boss_downed(down: bool) -> void:
	var height: float = _boss.mesh.get_aabb().size.y
	_boss_rest = _boss_home - _basis.y * (height * 0.28) if down else _boss_home
	if down:
		_frame(SHOT_BOSS_CLOSE_LOOK, SHOT_BOSS_CLOSE_DISTANCE, 0.2)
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
		var reach: Vector3 = Vector3(_boss_home.x - LUNGE_TO_BOSS, _homes[fighter].y, _homes[fighter].z * 0.4)
		var lunge: Tween = sprite.create_tween()
		lunge.tween_property(sprite, ^"position", reach, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lunge.tween_property(sprite, ^"position", _homes[fighter], 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_frame(SHOT_BOSS_LOOK, SHOT_BOSS_DISTANCE, 0.15)
	_flash(_boss, BOSS_TINT, 0.1)
	_shake(_boss, _boss_rest, 0.25, 0.1)


func on_boss_attack_started(_attack: BossAttackData, _index: int) -> void:
	# Il boss si fa avanti verso la squadra e torna.
	_frame(SHOT_DEFENSE_LOOK, SHOT_DEFENSE_DISTANCE, 0.3)
	var lunge: Tween = _new_boss_motion()
	lunge.tween_property(_boss, ^"position", _boss_rest + Vector3(-0.8, 0.0, 0.0), 0.15)
	lunge.tween_property(_boss, ^"position", _boss_rest, 0.3)


## Vita dei mostri (V9): da collegare al segnale boss_target_changed del duello.
## L'anello e gli effetti dei colpi vanno sul bersaglio: il domatore o un mostro.
func on_boss_target_changed(fighter: int) -> void:
	_target = fighter
	_target_at = _places[fighter] if fighter >= 0 and fighter < _places.size() else TAMER_AT
	if _target_ring != null:
		_target_ring.position = _target_at + Vector3(0.0, 0.03, 0.0)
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
	(sprite.material_override as StandardMaterial3D).albedo_color = KO_TINT


## Per le prove: chi è steso e dove sta l'anello.
func knocked_out_fighters() -> Array:
	return _knocked_out.keys()


func target_position() -> Vector3:
	return _target_at


func on_hit_incoming(hit: int, seconds: float, color: Color) -> void:
	var node: MeshInstance3D = _add_ring(color, 0.05)
	node.position = _target_at + Vector3(0.0, 0.05, 0.0)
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
		_burst(_boss_rest + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), 0.0), Color.WHITE, _boss.mesh.get_aabb().size.y * 0.18, 0.1 + 0.1 * k)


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
	(sprite.material_override as StandardMaterial3D).albedo_color = Color.WHITE
	_burst(_places[fighter], Color(0.35, 0.8, 0.45), 1.0, 0.0)


## Vita dei mostri (V10): da collegare al segnale fighter_shield_changed del duello.
func on_fighter_shield_changed(fighter: int, active: bool) -> void:
	if fighter < 0 or fighter >= _places.size():
		return
	if active and not _monster_shields.has(fighter):
		var ring: MeshInstance3D = _add_ring(SHIELD_COLOR, 0.07)
		ring.position = _places[fighter] + Vector3(0.0, 0.07, 0.0)
		ring.scale = Vector3(0.6, 1.0, 0.6)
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
	(sprite.mesh as QuadMesh).size = Vector2(side, side)
	(sprite.material_override as StandardMaterial3D).albedo_texture = data.sprite_at(stage - 1)
	_homes[fighter] = _places[fighter] + _basis.y * (side * 0.5)
	sprite.position = _homes[fighter]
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
			hop.tween_property(_tamer, ^"position", _tamer_home + Vector3(-1.0, 0.0, 0.0), 0.08)
			hop.tween_property(_tamer, ^"position", _tamer_home, 0.22)
		_:
			_shake_camera(0.18)
			_burst(_tamer_home, TAKEN_COLOR, 1.0, 0.0)
			_flash(_tamer, TAMER_COLOR, 0.12, TAKEN_COLOR)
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
				var hop: Tween = sprite.create_tween()
				hop.tween_property(sprite, ^"position", home + Vector3(0.0, 0.0, 0.8), 0.08)
				hop.tween_property(sprite, ^"position", home, 0.22)
		_:
			_shake_camera(0.15)
			_burst(home, TAKEN_COLOR, 1.0, 0.0)
			if not _knocked_out.has(i):
				_flash(sprite, Color.WHITE, 0.12, TAKEN_COLOR)
				_shake(sprite, home, 0.2, 0.12)


# Dove sta sullo schermo la testa del bersaglio (come _emit_anchors).
func _emit_target_anchor() -> void:
	if _camera == null or not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var height: float = TAMER_HEIGHT
	if _target >= 0 and _target < _fighters.size():
		height = (_fighters[_target].mesh as QuadMesh).size.y
	var now: Vector3 = _camera.position
	_camera.position = _shot_position
	var head: Vector2 = _camera.unproject_position(_target_at + Vector3(0.0, height * 0.6, 0.0)) / view
	_camera.position = now
	target_anchor_changed.emit(head)


func on_duel_ended(won: bool) -> void:
	_frame(LOOK_AT, CAMERA_DISTANCE, 0.6)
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
		fall.tween_property(_tamer, ^"position", TAMER_AT + Vector3(0.0, 0.32, 0.0), 0.5)


# --- Costruzione ---

func _build_world() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = CAMERA_FOV
	_root.add_child(camera)
	camera.position = LOOK_AT + CameraConfig.eye_offset_for(TILT_DEGREES, CAMERA_DISTANCE)
	camera.look_at(LOOK_AT)
	camera.current = true
	_camera = camera
	_shot_position = camera.position
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	_root.add_child(world)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 24.0)
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = _flat_material(GROUND, false)
	_root.add_child(ground)


func _add_tamer() -> MeshInstance3D:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = 0.32
	capsule.height = TAMER_HEIGHT
	var tamer: MeshInstance3D = MeshInstance3D.new()
	tamer.mesh = capsule
	tamer.material_override = _flat_material(TAMER_COLOR, false)
	_tamer_home = TAMER_AT + Vector3(0.0, TAMER_HEIGHT * 0.5, 0.0)
	tamer.position = _tamer_home
	_root.add_child(tamer)
	_add_shadow(TAMER_AT, 0.5)
	return tamer


# Uno sprite in piedi sul terreno nel punto ground, alto side unità, rivolto
# alla camera. mirrored = specchiato in orizzontale.
func _add_sprite(texture: Texture2D, side: float, ground: Vector3, mirrored: bool, tint: Color) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(side, side)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = texture
	material.albedo_color = tint
	if mirrored:
		material.uv1_scale = Vector3(-1.0, 1.0, 1.0)
		material.uv1_offset = Vector3(1.0, 0.0, 0.0)
	var sprite: MeshInstance3D = MeshInstance3D.new()
	sprite.mesh = quad
	sprite.material_override = material
	sprite.basis = _basis
	sprite.position = ground + _basis.y * (side * 0.5)
	_root.add_child(sprite)
	_add_shadow(ground, side * 0.32)
	return sprite


func _add_shadow(ground: Vector3, radius: float) -> void:
	var disc: SphereMesh = SphereMesh.new()
	disc.radius = radius
	disc.height = radius * 2.0
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.mesh = disc
	shadow.material_override = _flat_material(Color(0.0, 0.0, 0.0, 0.35), true)
	shadow.position = ground + Vector3(0.0, 0.01, 0.0)
	shadow.scale = Vector3(1.0, 0.01, 0.6)
	_root.add_child(shadow)


# Un anello a terra attorno al domatore.
func _add_ring(color: Color, lift: float) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.07
	torus.outer_radius = RING_RADIUS
	torus.rings = 48
	torus.ring_segments = 6
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = _flat_material(color, false)
	ring.position = TAMER_AT + Vector3(0.0, lift, 0.0)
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
	burst.position = at + Vector3(0.0, 0.0, 0.2)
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


# Porta la camera a guardare look da distance unità, in seconds secondi.
# Cambia solo la posizione: l'inclinazione resta quella degli sprite.
func _frame(look: Vector3, distance: float, seconds: float) -> void:
	if _camera == null:
		return
	if _shot != null and _shot.is_valid():
		_shot.kill()
	_shot_position = look + CameraConfig.eye_offset_for(TILT_DEGREES, distance)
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
		_shot.tween_property(_camera, ^"position", _shot_position + Vector3(side, side * 0.5, 0.0), 0.035)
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
	var target: Vector2 = Vector2(BOSS_AT.x, BOSS_AT.z)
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


# Dice agli effetti del gioco che un colpo è arrivato sul boss.
func _show_hit(element: TypeData, damage: int, matchup: int) -> void:
	hits_shown.emit(PackedVector2Array([Vector2(BOSS_AT.x, BOSS_AT.z)]), PackedFloat32Array([float(damage)]),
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
	var tamer_at: Vector2 = _camera.unproject_position(_tamer_home + Vector3(0.0, TAMER_HEIGHT * 0.5, 0.0)) / view
	_camera.position = now
	anchors_changed.emit(boss_at, tamer_at)


# Un lampo di colore sullo sprite, poi torna al suo colore. Il boss corrotto
# lampeggia di bianco dal suo shader.
func _flash(node: MeshInstance3D, back_to: Color, delay: float, flash_color: Color = FLASH) -> void:
	if node.material_override is ShaderMaterial:
		var shader_flash: Tween = node.create_tween()
		shader_flash.tween_interval(delay)
		shader_flash.tween_property(node.material_override, ^"shader_parameter/flash", 0.85, 0.03)
		shader_flash.tween_property(node.material_override, ^"shader_parameter/flash", 0.0, 0.2)
		return
	var material: StandardMaterial3D = node.material_override as StandardMaterial3D
	var flash: Tween = node.create_tween()
	flash.tween_interval(delay)
	flash.tween_property(material, ^"albedo_color", flash_color, 0.03)
	flash.tween_property(material, ^"albedo_color", back_to, 0.2)


# Un movimento nuovo del boss: ferma quello che c'era.
func _new_boss_motion() -> Tween:
	if _boss_motion != null and _boss_motion.is_valid():
		_boss_motion.kill()
	_boss_motion = _boss.create_tween()
	return _boss_motion


func _shake(node: MeshInstance3D, home: Vector3, amount: float, delay: float) -> void:
	var shake: Tween = _new_boss_motion() if node == _boss else node.create_tween()
	shake.tween_interval(delay)
	for k: int in 4:
		var side: float = amount * (1.0 - k * 0.25) * (1.0 if k % 2 == 0 else -1.0)
		shake.tween_property(node, ^"position", home + Vector3(side, 0.0, 0.0), 0.04)
	shake.tween_property(node, ^"position", home, 0.04)

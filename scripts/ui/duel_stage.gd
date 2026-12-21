class_name DuelStage
extends Node3D
## La scena del duello col boss vista di lato (docs/PIANO_BOSS.md): domatore e
## mostri a sinistra, boss a destra, e gli anelli che si stringono sul
## domatore quando arriva un colpo. Ascolta i segnali del duello; non decide
## niente. Camera fissa: gli sprite sono quad girati una volta sola con
## CameraConfig.sprite_basis (niente billboard).
## Passo D1: grafica minima. Il boss è solo tinto di viola (lo shader della
## corruzione e i disegni delle mosse arrivano col passo D4).

const TILT_DEGREES: float = 24.0
const CAMERA_DISTANCE: float = 15.5
const CAMERA_FOV: float = 38.0
const LOOK_AT: Vector3 = Vector3(0.0, 0.5, 0.0)
const TAMER_AT: Vector3 = Vector3(-5.6, 0.0, 0.0)
const SQUAD_AT: Array[Vector3] = [Vector3(-2.3, 0.0, -1.9), Vector3(-3.1, 0.0, 0.0), Vector3(-2.3, 0.0, 1.9)]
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

var _basis: Basis = CameraConfig.sprite_basis(TILT_DEGREES, 0.0)
var _root: Node3D
var _tamer: MeshInstance3D
var _boss: MeshInstance3D
var _fighters: Array[MeshInstance3D] = []
## Dove sta ogni mostro a riposo (centro del quad).
var _homes: PackedVector3Array = PackedVector3Array()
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
## L'anello azzurro attorno al domatore finché ha lo scudo.
var _shield_ring: MeshInstance3D
## Gli anelli in arrivo: {node, hit, left, total}.
var _rings: Array[Dictionary] = []


func _process(delta: float) -> void:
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
	_active = -1
	_build_world()
	_tamer = _add_tamer()
	for i: int in mini(setup.fighters.size(), SQUAD_AT.size()):
		var fighter: DuelFighter = setup.fighters[i]
		var stage: int = fighter.stage - 1
		var faces_right: bool = _faces_right(fighter.monster, stage)
		var sprite: MeshInstance3D = _add_sprite(fighter.monster.sprite_at(stage), _sprite_size(fighter.monster, stage), SQUAD_AT[i], not faces_right, Color.WHITE)
		_fighters.append(sprite)
		_homes.append(sprite.position)
	var boss_stage: int = boss.stage - 1
	_boss = _add_sprite(boss.monster.sprite_at(boss_stage), boss.sprite_size, BOSS_AT, _faces_right(boss.monster, boss_stage), BOSS_TINT)
	_boss_home = _boss.position
	_boss_rest = _boss_home
	_target_ring = _add_ring(Color.WHITE, 0.03)
	_target_ring.visible = false
	_shield_ring = _add_ring(SHIELD_COLOR, 0.07)
	_shield_ring.scale = Vector3(0.6, 1.0, 0.6)
	_shield_ring.visible = false


func on_choices_offered(fighter: int, _names: PackedStringArray, _elements: Array[TypeData], _costs: PackedFloat32Array, _damages: PackedInt32Array, _matchups: PackedInt32Array, _affordable: PackedByteArray, _reactions: PackedStringArray, _notes: PackedStringArray) -> void:
	_active = fighter
	for i: int in _fighters.size():
		var forward: Vector3 = Vector3(STEP_FORWARD, 0.0, 0.0) if i == fighter else Vector3.ZERO
		_fighters[i].create_tween().tween_property(_fighters[i], ^"position", _homes[i] + forward, 0.15)


func on_action_resolved(fighter: int, _choice: int, element: TypeData, _damage: int, _matchup: int) -> void:
	_strike(fighter, element)


func on_counter_resolved(fighter: int, element: TypeData, _damage: int, _matchup: int) -> void:
	_strike(fighter, element)


# Tutta la squadra scatta sul boss.
func on_all_out_resolved(_damage: int) -> void:
	for i: int in _fighters.size():
		_strike(i, null)
	_burst(_boss_rest, Color.WHITE, _boss.mesh.get_aabb().size.y * 0.55, 0.12)


# La reazione: uno scoppio più grande, del colore dei suoi due elementi.
func on_reaction_triggered(reaction: ReactionData, _damage: int, _effect: int) -> void:
	_burst(_boss_rest, reaction.element_a.color if reaction.element_a != null else Color.WHITE, _boss.mesh.get_aabb().size.y * 0.5, 0.22)
	_burst(_boss_rest, reaction.element_b.color if reaction.element_b != null else Color.WHITE, _boss.mesh.get_aabb().size.y * 0.35, 0.3)


# Il boss va a terra (sdraiato e schiacciato) o si rialza.
func on_boss_downed(down: bool) -> void:
	var height: float = _boss.mesh.get_aabb().size.y
	_boss_rest = _boss_home - _basis.y * (height * 0.28) if down else _boss_home
	if _boss_pose != null and _boss_pose.is_valid():
		_boss_pose.kill()
	_boss_pose = _boss.create_tween()
	_boss_pose.tween_property(_boss, ^"scale", Vector3(1.15, 0.45, 1.0) if down else Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_new_boss_motion().tween_property(_boss, ^"position", _boss_rest, 0.25)


# Il mostro fighter scatta verso il boss e torna al suo posto; il boss incassa.
func _strike(fighter: int, element: TypeData) -> void:
	if fighter < _fighters.size():
		# Scatta verso il boss e torna al suo posto.
		var sprite: MeshInstance3D = _fighters[fighter]
		var reach: Vector3 = Vector3(_boss_home.x - LUNGE_TO_BOSS, _homes[fighter].y, _homes[fighter].z * 0.4)
		var lunge: Tween = sprite.create_tween()
		lunge.tween_property(sprite, ^"position", reach, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lunge.tween_property(sprite, ^"position", _homes[fighter], 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var color: Color = element.color if element != null else Color.WHITE
	_burst(_boss_rest, color, _boss.mesh.get_aabb().size.y * 0.3, 0.1)
	_flash(_boss, BOSS_TINT, 0.1)
	_shake(_boss, _boss_rest, 0.25, 0.1)


func on_boss_attack_started(_attack: BossAttackData, _index: int) -> void:
	# Il boss si fa avanti verso la squadra e torna.
	var lunge: Tween = _new_boss_motion()
	lunge.tween_property(_boss, ^"position", _boss_rest + Vector3(-0.8, 0.0, 0.0), 0.15)
	lunge.tween_property(_boss, ^"position", _boss_rest, 0.3)


func on_hit_incoming(hit: int, seconds: float, color: Color) -> void:
	var node: MeshInstance3D = _add_ring(color, 0.05)
	node.scale = Vector3(RING_START, 1.0, RING_START)
	_rings.append({"node": node, "hit": hit, "left": seconds, "total": maxf(seconds, 0.01)})
	_target_ring.visible = true


# Una mossa senza colpo: chi la usa fa un saltello sul posto.
func on_support_resolved(fighter: int, _choice: int, _family: int) -> void:
	if fighter >= _fighters.size():
		return
	var sprite: MeshInstance3D = _fighters[fighter]
	var hop: Tween = sprite.create_tween()
	hop.tween_property(sprite, ^"position", _homes[fighter] + Vector3(0.0, 0.5, 0.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, ^"position", _homes[fighter], 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func on_shield_changed(active: bool) -> void:
	_shield_ring.visible = active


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


func on_hit_resolved(hit: int, result: int, _damage: int) -> void:
	for i: int in _rings.size():
		if _rings[i]["hit"] == hit:
			(_rings[i]["node"] as MeshInstance3D).queue_free()
			_rings.remove_at(i)
			break
	_target_ring.visible = not _rings.is_empty()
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
			_burst(_tamer_home, TAKEN_COLOR, 1.0, 0.0)
			_flash(_tamer, TAMER_COLOR, 0.12, TAKEN_COLOR)
			_shake(_tamer, _tamer_home, 0.2, 0.12)


func on_duel_ended(won: bool) -> void:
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


# Un lampo di colore sullo sprite, poi torna al suo colore.
func _flash(node: MeshInstance3D, back_to: Color, delay: float, flash_color: Color = FLASH) -> void:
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

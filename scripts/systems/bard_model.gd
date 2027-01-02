class_name BardModel
extends Node3D
## La Bardatura, la bestia da sella (tools/bard_model.py la sforna in art/bard/). Sono due modelli che stanno anche da
## soli: lo SPIRITO, una bestia intera fatta di luce, e i FINIMENTI, un'armatura vuota modellata addosso a lui. Insieme
## sono sullo stesso scheletro; carry sceglie cosa c'è, let_out fa uscire lo spirito (diventa un altro BardModel, che va
## per conto suo) e take_in lo riprende. Senza spirito crepe e occhi si spengono e lei sta a testa bassa.
## wear mette allo spirito il segno del suo elemento (criniera, coda), grande secondo lo stadio; il segno neutro è lo
## spirito di nessuno. Va col tempo del gioco (on_sim_speed_changed).
## Come si muove lo decide BardMotion: chi la usa le dice la velocità con on_moved, lei si gira, si piega e segue il
## pendio. Numeri: data/config/bard_model.tres. Nella brughiera la guida ZonesBard (passo BD3).

@export var config: BardModelConfig
@export var shade_config: SpriteShadeConfig
@export var armor_scene: PackedScene
@export var armor_cloth: Texture2D
@export var spirit_scene: PackedScene
@export var spirit_cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

## Le ossa che crescono con lo stadio. Della coda basta la prima.
const GROWS: PackedStringArray = ["crown", "brow", "mane0", "mane1", "mane2", "back", "sideL", "sideR", "tail0"]

var sign: BardSignData
var stage: int = 0
## Cosa c'è adesso.
var has_spirit: bool = true
var has_armor: bool = true

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _model: Node3D
var _motion: BardMotion = BardMotion.new()
var _armor_mesh: MeshInstance3D
var _spirit_mesh: MeshInstance3D
var _sign_mesh: MeshInstance3D
var _iron: ShaderMaterial
var _soul: ShaderMaterial
var _mark: ShaderMaterial
var _shadow: ShaderMaterial
var _seat: int = -1
var _sim_speed: float = 1.0
var _seconds: float = 0.0
var _momentum: float = 0.0
var _speed: float = 0.0
var _facing: float = 0.0
var _lean: float = 0.0
var _terrain: TerrainData
var _held: bool = false
# Quanto sono accesi i finimenti: va dietro a has_spirit.
var _kindled: float = 1.0
# Quanto si vede attraverso, e quanto deve arrivarci.
var _faded: float = 0.0
# Il ferro è al suo posto (se no lo fa vedere BardPieces); quanto è ancora sotto terra (0-1); quanto è accesa di colpo.
var _dressed: bool = true
var _sunk: float = 0.0
# Fin dove arriva la luce dal petto (FULL = dappertutto), e dove sta andando.
var _reach: float = FULL
var _reach_to: float = FULL
const FULL: float = 9.0
## Dal petto alla punta della coda, con lo stadio più grande.
const FARTHEST: float = 2.6
var _flash: float = 0.0
var _fade_to: float = 0.0


func _ready() -> void:
	var model: Node3D = armor_scene.instantiate() as Node3D
	add_child(model)
	_model = model
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_armor_mesh = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_spirit_mesh = _taken_from(spirit_scene)
	_seat = _skeleton.find_bone("saddle")
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	set_terrain(null)
	_iron = _painted(armor_cloth)
	_soul = _painted(spirit_cloth)
	_mark = _painted(null)
	_iron.set_shader_parameter(&"filled", true)
	_put_on(_armor_mesh, _iron)
	_put_on(_spirit_mesh, _soul)
	_motion.setup(_skeleton, _player, config)
	pose(BardMotion.STAND)


## Il segno di questo elemento, allo stadio del mostro (0-2). Cambiarlo non tocca posa, posto e corsa.
func wear(new_sign: BardSignData, new_stage: int) -> void:
	stage = clampi(new_stage, 0, 2)
	if new_sign != sign:
		sign = new_sign
		if _sign_mesh != null:
			_skeleton.remove_child(_sign_mesh)
			_sign_mesh.queue_free()
		_sign_mesh = _taken_from(sign.model)
		_sign_mesh.visible = has_spirit
		_mark.set_shader_parameter(&"cloth", sign.cloth)
		_mark.set_shader_parameter(&"told_cloth", sign.cloth)
		_put_on(_sign_mesh, _mark)
		for paint: ShaderMaterial in _paints():
			paint.set_shader_parameter(&"glow_scale", sign.light)
			paint.set_shader_parameter(&"flow_speed", sign.flow_speed)
			paint.set_shader_parameter(&"flow_waves", sign.flow_waves)
	_grow()


## Cosa c'è: lo spirito, i finimenti, o tutti e due. at_once = senza che le crepe si spengano (o accendano) piano.
func carry(spirit: bool, armor: bool, at_once: bool = false) -> void:
	has_spirit = spirit
	has_armor = armor
	_spirit_mesh.visible = spirit
	_armor_mesh.visible = armor and _dressed
	if _sign_mesh != null:
		_sign_mesh.visible = spirit
	if spirit and _reach_to == 0.0:
		_reach_to = FULL
		_reach = FULL
		_tell_reach()
	if at_once:
		_kindled = 1.0 if spirit else 0.0
		_iron.set_shader_parameter(&"kindled", _kindled)
	_motion.settle(BardMotion.STAND if spirit else BardMotion.HOLLOW, 0.0 if at_once else config.settle_seconds)


## Si vede attraverso, a quadretti (0 = intera, 1 = non si vede più, ombra compresa). at_once = subito.
func fade(amount: float, at_once: bool = false) -> void:
	_fade_to = amount
	if at_once:
		_set_faded(amount)


func _set_faded(amount: float) -> void:
	_faded = amount
	# L'ombra va via con lei.
	_shadow.set_shader_parameter(&"gone", amount)
	_model.visible = amount < 1.0
	for paint: ShaderMaterial in _paints():
		paint.set_shader_parameter(&"faded", _faded)


## Il ferro c'è, o lo sta facendo vedere qualcun altro (BardPieces, mentre si chiude).
func dress(on: bool) -> void:
	_dressed = on
	_armor_mesh.visible = has_armor and on


## Quanto è bassa sulle zampe (unità): montandosi si alza, smontandosi si posa.
func sink(depth: float) -> void:
	_sunk = depth
	_model.position.y = -depth
	_shadow.set_shader_parameter(&"raised", -depth)


func depth() -> float:
	return _sunk


## La creatura le si è tuffata dentro: la luce corre dal petto alla testa e alla coda.
func fill() -> void:
	_reach = 0.0
	_reach_to = FARTHEST
	_kindled = 1.0
	_iron.set_shader_parameter(&"kindled", 1.0)
	_tell_reach()


## La creatura esce: la luce torna al petto e si spegne. Poi restano i finimenti vuoti.
func drain() -> void:
	_reach = minf(_reach, FARTHEST)
	_reach_to = 0.0
	_tell_reach()


func is_draining() -> bool:
	return _reach_to == 0.0


func _tell_reach() -> void:
	for paint: ShaderMaterial in _paints():
		paint.set_shader_parameter(&"reach", _reach)


## Si accende tutta per un attimo.
func flare() -> void:
	_flash = config.flash


func armor_mesh() -> MeshInstance3D:
	return _armor_mesh


func skeleton() -> Skeleton3D:
	return _skeleton


func iron() -> ShaderMaterial:
	return _iron


## Lo spirito esce: qui restano i finimenti vuoti, e lui è il modello che torna indietro, nella stessa posa e nello
## stesso posto. Chi chiama lo muove, e alla fine lo ridà con take_in (o lo libera).
func let_out() -> BardModel:
	var out: BardModel = (load(scene_file_path) as PackedScene).instantiate() as BardModel
	get_parent().add_child(out)
	out.global_transform = global_transform
	out.set_terrain(_terrain)
	out.wear(sign, stage)
	out.on_sim_speed_changed(_sim_speed)
	out._facing = _facing
	out._speed = _speed
	out._lean = _lean
	out._seconds = _seconds
	out._momentum = _momentum
	out._model.basis = _model.basis
	out._motion.copy_from(_motion)
	out._grow()
	out.carry(true, false, true)
	carry(false, true)
	return out


## Lo spirito torna dentro.
func take_in(spirit: BardModel) -> void:
	wear(spirit.sign, spirit.stage)
	spirit.queue_free()
	carry(true, true)


## Una posa ferma, per foto e prove: share = a che punto del movimento. Finisce con move_again.
func pose(movement: StringName, share: float = 0.0) -> void:
	_held = true
	_motion.hold(movement, share)
	_grow()


func move_again() -> void:
	_held = false


func motion() -> BardMotion:
	return _motion


## La velocità sul terreno (x, z): da lì il passo e il verso.
func on_moved(velocity: Vector2) -> void:
	_held = false
	_speed = velocity.length()
	if _speed > config.still_speed:
		_facing = atan2(velocity.x, velocity.y)


## Subito, senza girarsi.
func face_now(way: Vector2) -> void:
	_facing = atan2(way.x, way.y)
	rotation.y = _facing


func on_hit() -> void:
	_motion.flinch()


## Il galoppo di chi sta in sella (ride_along di TamerModel): a che punto è, o -1 se la bestia è ferma.
func rider_beat() -> float:
	var beat: float = _motion.beat()
	return -1.0 if beat < 0.0 or _held else fposmod(beat - config.rider_late, 1.0)


## Dove sta il punto della sella e com'è girata: x = avanti, y = su, contati da dove sta la bestia. È quello che
## vuole on_seat_changed del domatore, con side = 1.
func seat() -> Transform3D:
	var at: Transform3D = Transform3D(global_basis, Vector3.ZERO) * (global_transform.affine_inverse() * _skeleton.global_transform * _skeleton.get_bone_global_pose(_seat))
	var ahead: Vector3 = at.basis.z.normalized()
	var up: Vector3 = at.basis.y.normalized()
	return Transform3D(Basis(ahead, up, ahead.cross(up)), at.origin - up * config.rider_sinks * global_basis.y.length())


## Quanto è lanciata (0-1): la luce si accende.
func on_momentum_changed(share: float) -> void:
	_momentum = share


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Le colline su cui si piega l'ombra (null = piatto).
func set_terrain(terrain: TerrainData) -> void:
	_terrain = terrain
	TerrainData.teach(terrain, _shadow)
	_shadow.set_shader_parameter(&"ground_height", shade_config.ground_height + (shade_config.hill_lift if terrain != null else 0.0))


func triangles() -> int:
	var count: int = 0
	for mesh: MeshInstance3D in _meshes().filter(func(one: MeshInstance3D) -> bool: return one.visible):
		count += (mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Quanti segni ha addosso (per le prove: uno solo).
func signs_worn() -> int:
	return _meshes().size() - 2


## Quanto è lontana dal corpo la punta della coda, con la grandezza dello stadio (per le prove).
func tail_length() -> float:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone("tail4")).origin.distance_to(_skeleton.get_bone_global_pose(_skeleton.find_bone("tail0")).origin)


func _process(delta: float) -> void:
	var step: float = delta * _sim_speed
	_seconds += step
	if step > 0.0 and not _held:
		_go(step)
	if _reach != _reach_to and step > 0.0:
		_reach = move_toward(_reach, _reach_to, FARTHEST * step / (config.fill_seconds if _reach_to > 0.0 else config.drain_seconds))
		if _reach == FARTHEST:
			_reach = FULL
			_reach_to = FULL
		_tell_reach()
		if _reach == 0.0 and has_spirit:
			carry(false, has_armor)
	_flash = maxf(_flash - config.flash * step / config.flash_seconds, 0.0)
	var kindled: float = move_toward(_kindled, 1.0 if has_spirit else 0.0, step / config.settle_seconds)
	if kindled != _kindled:
		_kindled = kindled
		_iron.set_shader_parameter(&"kindled", _kindled)
	if _faded != _fade_to:
		# A tempo vero: nel Focus il gioco è quasi fermo.
		_set_faded(move_toward(_faded, _fade_to, delta / config.fade_seconds))
	var lift: float = config.breath * sin(_seconds * TAU / config.breath_seconds) + config.full_glow * _momentum + _flash
	for paint: ShaderMaterial in _paints():
		paint.set_shader_parameter(&"clock", _seconds)
		paint.set_shader_parameter(&"lift", lift)


# Si gira verso dove va, si piega in curva, e con le zampe segue il pendio.
func _go(step: float) -> void:
	var before: float = rotation.y
	rotation.y = rotate_toward(before, _facing, deg_to_rad(config.turn_degrees_per_second) * step)
	var turned: float = angle_difference(before, rotation.y)
	_motion.advance(step, _speed, turned, angle_difference(rotation.y, _facing))
	var pull: float = clampf(-rad_to_deg(turned / step) * config.lean_per_turn, -config.lean_most, config.lean_most) if _speed > config.still_speed else 0.0
	_lean = lerpf(_lean, pull, 1.0 - exp(-config.lean_speed * step))
	_model.basis = Basis(Vector3.BACK, deg_to_rad(_lean))
	if _terrain != null:
		var turn: Basis = Basis(Vector3.UP, rotation.y)
		_model.basis = turn.inverse() * TerrainData.lean(_terrain, Vector2(global_position.x, global_position.z)) * turn * _model.basis
	_grow()


func _paints() -> Array[ShaderMaterial]:
	return [_iron, _soul, _mark]


# La figura di un altro modello, cucita su questo scheletro (hanno le stesse ossa).
func _taken_from(scene: PackedScene) -> MeshInstance3D:
	var part: Node = scene.instantiate()
	var mesh: MeshInstance3D = part.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.get_parent().remove_child(mesh)
	mesh.owner = null
	part.free()
	_skeleton.add_child(mesh)
	mesh.skeleton = ^".."
	return mesh


func _meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: Node in _skeleton.find_children("*", "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


func _grow() -> void:
	if sign == null:
		return
	for id: String in GROWS:
		_skeleton.set_bone_pose_scale(_skeleton.find_bone(id), Vector3.ONE * sign.growth[stage])


func _painted(cloth: Texture2D) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = body_shader
	paint.set_shader_parameter(&"cloth", cloth)
	paint.set_shader_parameter(&"told_cloth", cloth)
	config.light.light_up(paint)
	paint.set_shader_parameter(&"fray_from", config.fray_from)
	paint.set_shader_parameter(&"flow_strength", config.flow_strength)
	paint.set_shader_parameter(&"glow_rim", config.rim)
	paint.next_pass = _shadow
	return paint


func _put_on(mesh: MeshInstance3D, paint: ShaderMaterial) -> void:
	mesh.material_override = paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

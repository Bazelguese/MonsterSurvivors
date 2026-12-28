class_name BardModel
extends Node3D
## La Bardatura, la bestia da sella (tools/bard_model.py la sforna in art/bard/): finimenti vuoti e spiritati che un
## mostro riempie con la sua luce. È un corpo solo; wear mette il segno del suo elemento (criniera, dorso, coda) sullo
## stesso scheletro, grande secondo lo stadio. Il segno neutro è lei senza nessuno. Va col tempo del gioco (on_sim_speed_changed).
## Numeri: data/config/bard_model.tres. Per ora la usa solo la vetrina (passo BD1): ha tre pose ferme.

@export var config: BardModelConfig
@export var shade_config: SpriteShadeConfig
@export var body_scene: PackedScene
@export var body_cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const STAND: StringName = &"stand"
## Le ossa che crescono con lo stadio. Della coda basta la prima.
const GROWS: PackedStringArray = ["crown", "brow", "mane0", "mane1", "mane2", "back", "sideL", "sideR", "tail0"]

var sign: BardSignData
var stage: int = 0

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _body: MeshInstance3D
var _sign_mesh: MeshInstance3D
var _iron: ShaderMaterial
var _mark: ShaderMaterial
var _shadow: ShaderMaterial
var _seat: int = -1
var _sim_speed: float = 1.0
var _seconds: float = 0.0
var _momentum: float = 0.0


func _ready() -> void:
	var model: Node3D = body_scene.instantiate() as Node3D
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_body = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_seat = _skeleton.find_bone("saddle")
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	set_terrain(null)
	_iron = _painted(body_cloth)
	_mark = _painted(null)
	_put_on(_body, _iron)
	pose(STAND)


## Il segno di questo elemento, allo stadio del mostro (0-2). Cambiarlo non tocca posa, posto e corsa.
func wear(new_sign: BardSignData, new_stage: int) -> void:
	stage = clampi(new_stage, 0, 2)
	if new_sign != sign:
		sign = new_sign
		if _sign_mesh != null:
			_skeleton.remove_child(_sign_mesh)
			_sign_mesh.queue_free()
		var part: Node = sign.model.instantiate()
		_sign_mesh = part.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_sign_mesh.get_parent().remove_child(_sign_mesh)
		_sign_mesh.owner = null
		part.free()
		_skeleton.add_child(_sign_mesh)
		_sign_mesh.skeleton = ^".."
		_mark.set_shader_parameter(&"cloth", sign.cloth)
		_mark.set_shader_parameter(&"told_cloth", sign.cloth)
		_put_on(_sign_mesh, _mark)
		for paint: ShaderMaterial in [_iron, _mark] as Array[ShaderMaterial]:
			paint.set_shader_parameter(&"glow_scale", sign.light)
			paint.set_shader_parameter(&"flow_speed", sign.flow_speed)
			paint.set_shader_parameter(&"flow_waves", sign.flow_waves)
	_grow()


## Una posa ferma (stand, stretched, gathered).
func pose(movement: StringName) -> void:
	_player.play(movement)
	_player.advance(0.0)
	_grow()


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
	TerrainData.teach(terrain, _shadow)
	_shadow.set_shader_parameter(&"ground_height", shade_config.ground_height + (shade_config.hill_lift if terrain != null else 0.0))


func triangles() -> int:
	var count: int = 0
	for mesh: MeshInstance3D in _meshes():
		count += (mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Quanti segni ha addosso (per le prove: uno solo).
func signs_worn() -> int:
	return _meshes().size() - 1


## Quanto è lontana dal corpo la punta della coda, con la grandezza dello stadio (per le prove).
func tail_length() -> float:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone("tail4")).origin.distance_to(_skeleton.get_bone_global_pose(_skeleton.find_bone("tail0")).origin)


func _process(delta: float) -> void:
	_seconds += delta * _sim_speed
	var lift: float = config.breath * sin(_seconds * TAU / config.breath_seconds) + config.full_glow * _momentum
	for paint: ShaderMaterial in [_iron, _mark] as Array[ShaderMaterial]:
		paint.set_shader_parameter(&"clock", _seconds)
		paint.set_shader_parameter(&"lift", lift)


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

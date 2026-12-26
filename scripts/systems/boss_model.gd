class_name BossModel
extends Node3D
## Il corpo del boss in 3D (tools/boss_model.py lo sforna in art/boss/), con la massa di buio nella
## gabbia delle costole: lo veste col suo shader e lo tiene in una posa. Per ora (passo B1) è fermo
## e sta solo nella vetrina: i movimenti arrivano col passo B2, il duello col B3.
## Numeri: data/config/boss_model.tres.

@export var config: BossModelConfig
@export var shade_config: SpriteShadeConfig
@export var model_scene: PackedScene
@export var cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const CALM: StringName = &"calm"
const ORDER: StringName = &"order"
const DOWN: StringName = &"down"
const SPLIT: StringName = &"split"
## Gli ossi che dicono dove sono gli occhi.
const EYE_BONES: PackedStringArray = ["eyeL", "eyeR"]

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _pose: StringName = CALM
var _paint: ShaderMaterial
var _shadow: ShaderMaterial


func _ready() -> void:
	scale = Vector3.ONE * config.size
	var model: Node = model_scene.instantiate()
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# Il tempo glielo dà chi lo usa.
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	shade(&"shadow_reach", shade_config.shadow_reach)
	shade(&"shadow_color", shade_config.shadow_color)
	shade(&"ground_height", shade_config.ground_height)
	_mesh = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_dress()
	hold(CALM)


## Una posa ferma: calma, ordine, a terra, faccia aperta.
func hold(pose: StringName) -> void:
	_pose = pose
	_skeleton.reset_bone_poses()
	_player.play(pose)
	_player.seek(0.0, true)


func current_pose() -> StringName:
	return _pose


func poses() -> PackedStringArray:
	return _player.get_animation_list()


func body() -> MeshInstance3D:
	return _mesh


## Dove sono gli occhi, nel mondo.
func eyes() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for bone: String in EYE_BONES:
		out.append(joint(bone))
	return out


## Dov'è adesso un osso, nel mondo.
func joint(bone: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin


## Quanti triangoli si disegnano.
func triangles() -> int:
	var count: int = 0
	for surface: int in _mesh.mesh.get_surface_count():
		count += (_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Un numero dello shader del corpo.
func paint(what: StringName, value: Variant) -> void:
	_paint.set_shader_parameter(what, value)


## Un numero dello shader dell'ombra.
func shade(what: StringName, value: Variant) -> void:
	_shadow.set_shader_parameter(what, value)


func _dress() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = body_shader
	paint(&"cloth", cloth)
	for what: StringName in [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]:
		paint(what, config.get(what))
	_paint.next_pass = _shadow
	_mesh.material_override = _paint
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# L'ombra finisce lontano dal corpo: senza margine sparirebbe quando lui esce dallo schermo.
	_mesh.extra_cull_margin = 4.0

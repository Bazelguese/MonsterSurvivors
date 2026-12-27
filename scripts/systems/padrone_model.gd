class_name PadroneModel
extends Node3D
## Il Padrone (tools/padrone_model.py lo sforna in art/padrone/): una bestia che porta addosso la faccia,
## il cappotto e la sciarpa del suo padrone. Sono due corpi con le stesse ossa, e se ne vede uno per
## volta: in piedi e incappucciato (UPRIGHT), a quattro zampe con la faccia che pende (CRAWLING).
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/padrone_model.tres.

enum Form { UPRIGHT, CRAWLING }

@export var config: PadroneModelConfig
@export var shade_config: SpriteShadeConfig
@export var upright_scene: PackedScene
@export var upright_cloth: Texture2D
@export var crawling_scene: PackedScene
@export var crawling_cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const IDLE: StringName = &"idle"
const LIT: Array[StringName] = [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]

var form: Form = Form.UPRIGHT

var _bodies: Array[Node3D] = []
var _players: Array[AnimationPlayer] = []
var _meshes: Array[MeshInstance3D] = []
var _bones: Array[Skeleton3D] = []
var _paints: Array[ShaderMaterial] = []
var _shadows: Array[ShaderMaterial] = []
var _sim_speed: float = 1.0


func _ready() -> void:
	_dress(upright_scene, upright_cloth)
	_dress(crawling_scene, crawling_cloth)
	shade(&"shadow_reach", shade_config.shadow_reach)
	shade(&"shadow_color", shade_config.shadow_color)
	scale = Vector3.ONE * config.size
	set_form(form)


func _dress(scene: PackedScene, cloth: Texture2D) -> void:
	var body: Node3D = scene.instantiate() as Node3D
	add_child(body)
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = shadow_shader
	shadow.render_priority = -1
	var paint_on: ShaderMaterial = ShaderMaterial.new()
	paint_on.shader = body_shader
	paint_on.next_pass = shadow
	paint_on.set_shader_parameter(&"cloth", cloth)
	for what: StringName in LIT:
		paint_on.set_shader_parameter(what, config.get(what))
	var mesh: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.material_override = paint_on
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ossa e ombra lo portano fuori da dov'è nato: senza margine sparirebbe ai bordi dello schermo.
	mesh.extra_cull_margin = 10.0
	_bodies.append(body)
	_players.append(player)
	_meshes.append(mesh)
	_bones.append(body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	_paints.append(paint_on)
	_shadows.append(shadow)


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	_players[form].advance(seconds)


## Cambia corpo di colpo.
func set_form(which: Form) -> void:
	form = which
	for k: int in _bodies.size():
		_bodies[k].visible = k == which
	play(IDLE)


func play(movement: StringName, at: float = 0.0) -> void:
	_players[form].play(movement)
	_players[form].seek(at, true)


## Un numero dello shader, per tutti e due i corpi.
func paint(what: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _paints:
		one.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _shadows:
		one.set_shader_parameter(what, value)


## Le ossa del corpo che si vede.
func bones() -> Skeleton3D:
	return _bones[form]


## Dove sta un osso adesso, nel mondo.
func bone_place(bone: String) -> Vector3:
	return (bones().global_transform * bones().get_bone_global_pose(bones().find_bone(bone))).origin


func body_mesh() -> Mesh:
	return _meshes[form].mesh

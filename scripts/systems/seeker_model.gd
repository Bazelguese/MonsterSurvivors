class_name SeekerModel
extends Node3D
## Il Cercatore (tools/seeker_model.py lo sforna in art/seeker/): un domatore che ha mangiato la sua creatura
## per non perderla, e la cerca con la testa nella propria pancia. È un corpo solo: la testa c'è davvero, in
## fondo al buio, e dopo metà vita sta fuori. Passo R1: le due pose, che respirano; i movimenti arrivano con R2.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/seeker_model.tres.

enum Form { SEARCHING, FOUND }

@export var config: SeekerModelConfig
@export var shade_config: SpriteShadeConfig
@export var body_scene: PackedScene
@export var cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const CALM: StringName = &"calm"
const OUT: StringName = &"out"
const LOOPING: Array[StringName] = [CALM, OUT]
const LIT: Array[StringName] = [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost", &"gut_dark"]
## L'osso senza pelle che dice dov'è la pancia.
const GUT: String = "gut"

var form: Form = Form.SEARCHING

var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _bones: Skeleton3D
var _gut: int = -1
var _paint: ShaderMaterial
var _shadow: ShaderMaterial
var _sim_speed: float = 1.0


func _ready() -> void:
	var body: Node3D = body_scene.instantiate() as Node3D
	add_child(body)
	_player = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for movement: StringName in LOOPING:
		_player.get_animation(movement).loop_mode = Animation.LOOP_LINEAR
	_bones = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_gut = _bones.find_bone(GUT)
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	_paint = ShaderMaterial.new()
	_paint.shader = body_shader
	_paint.next_pass = _shadow
	_paint.set_shader_parameter(&"cloth", cloth)
	for what: StringName in LIT:
		_paint.set_shader_parameter(what, config.get(what))
	_mesh = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_mesh.material_override = _paint
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ossa e ombra lo portano fuori da dov'è nato: senza margine sparirebbe ai bordi dello schermo.
	_mesh.extra_cull_margin = 10.0
	scale = Vector3.ONE * config.size
	set_form(form)


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	_player.advance(seconds)
	_follow_gut()


# Il buio sta nella pancia, dovunque la porti la posa.
func _follow_gut() -> void:
	var place: Transform3D = _bones.get_bone_global_pose(_gut)
	place.basis = place.basis * Basis(Vector3.RIGHT, deg_to_rad(config.gut_tilt)) * Basis.from_scale(Vector3(config.gut_size.x, config.gut_size.y, 1.0))
	_paint.set_shader_parameter(&"gut", Projection(place.affine_inverse()))


## Prima o dopo metà vita, di colpo.
func set_form(which: Form) -> void:
	form = which
	play(OUT if which == Form.FOUND else CALM)


## Comincia un movimento di colpo, da quel secondo.
func play(movement: StringName, at: float = 0.0) -> void:
	_player.play(movement, 0.0)
	_player.seek(at, true)
	_follow_gut()


func current_movement() -> StringName:
	return _player.current_animation


func length_of(movement: StringName) -> float:
	return _player.get_animation(movement).length


## Un numero dello shader.
func paint(what: StringName, value: Variant) -> void:
	_paint.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	_shadow.set_shader_parameter(what, value)


func bones() -> Skeleton3D:
	return _bones


## Dove sta un osso adesso, nel mondo.
func bone_place(bone: String) -> Vector3:
	return (_bones.global_transform * _bones.get_bone_global_pose(_bones.find_bone(bone))).origin


func body_mesh() -> Mesh:
	return _mesh.mesh


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	TerrainData.teach(terrain, _shadow)

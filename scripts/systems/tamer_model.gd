class_name TamerModel
extends Node3D
## Il corpo del domatore in 3D (tools/tamer_model.py lo sforna in art/tamer/): lo veste con i
## suoi shader, sceglie il movimento e lo gira verso dove cammina. Va col tempo del gioco: chi lo
## usa gli passa la velocità con on_moved e il tempo con on_sim_speed_changed.
## Numeri: data/config/tamer_model.tres.

@export var config: TamerModelConfig
@export var shade_config: SpriteShadeConfig
@export var model_scene: PackedScene
@export var cloth: Texture2D
@export var body_shader: Shader
@export var outline_shader: Shader
@export var shadow_shader: Shader

const IDLE: StringName = &"idle"
const RUN: StringName = &"run"
const RIDE: StringName = &"ride"
const ORDER: StringName = &"order"
const HIT: StringName = &"hit"
const DOWN: StringName = &"down"

var _model: Node
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _body: ShaderMaterial
var _outline: ShaderMaterial
var _shadow: ShaderMaterial
var _sim_speed: float = 1.0
var _speed: float = 0.0
var _facing: float = 0.0
var _seated: bool = false
var _flash: float = 0.0


func _ready() -> void:
	wear(model_scene, cloth)


## Mette un altro aspetto (stesso scheletro, stessi movimenti).
func wear(new_model: PackedScene, new_cloth: Texture2D) -> void:
	if _model != null:
		_model.queue_free()
		remove_child(_model)
	cloth = new_cloth
	_model = new_model.instantiate()
	add_child(_model)
	_mesh = _model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# Il tempo glielo diamo noi, così in Focus rallenta con tutto il resto.
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id: StringName in config.looping:
		_player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_dress()
	_player.play(IDLE)
	_player.advance(0.0)


func _process(delta: float) -> void:
	var step: float = delta * _sim_speed
	if not _is_busy():
		_go_on()
	var pace: float = 1.0
	if _player.current_animation == RUN:
		pace = maxf(_speed / config.run_speed, config.run_slowest)
	_player.advance(step * pace)
	rotation.y = rotate_toward(rotation.y, _facing, deg_to_rad(config.turn_degrees_per_second) * step)
	if _flash > 0.0:
		_flash = maxf(_flash - step / config.hit_flash_seconds, 0.0)
		_body.set_shader_parameter(&"hit_flash", _flash)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## La velocità sul terreno (x, z): da lì il movimento e il verso.
func on_moved(velocity: Vector2) -> void:
	_speed = velocity.length()
	if _speed > config.still_speed:
		face(velocity)


func face(way: Vector2) -> void:
	_facing = atan2(way.x, way.y)


## Subito, senza girarsi.
func face_now(way: Vector2) -> void:
	face(way)
	rotation.y = _facing


## In sella: raised = quanto sta sopra il terreno, perché l'ombra resti a terra.
func on_seat_changed(seated: bool, raised: float) -> void:
	_seated = seated
	_shadow.set_shader_parameter(&"raised", raised)


func give_order() -> void:
	_play(ORDER, config.blend_seconds)


func on_hit() -> void:
	_flash = 1.0
	_body.set_shader_parameter(&"hit_flash", _flash)
	_play(HIT, config.hit_blend_seconds)


func fall() -> void:
	_play(DOWN, config.blend_seconds)


## Di nuovo in piedi, da qualunque movimento.
func stand() -> void:
	_player.play(IDLE, config.blend_seconds)


func movements() -> PackedStringArray:
	return _player.get_animation_list()


func current_movement() -> StringName:
	return _player.current_animation if _player.is_playing() else _player.assigned_animation


func triangles() -> int:
	var count: int = 0
	for surface: int in _mesh.mesh.get_surface_count():
		count += (_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Mette il movimento a un punto preciso (0-1): serve alle foto.
func hold(movement: StringName, share: float) -> void:
	_player.play(movement)
	_player.seek(_player.get_animation(movement).length * share, true)
	set_process(false)


func set_outline(color: Color, pixels: float) -> void:
	_outline.set_shader_parameter(&"outline_color", color)
	_outline.set_shader_parameter(&"outline_pixels", pixels)
	_body.next_pass = _outline if pixels > 0.0 else _shadow


# Un ordine o un colpo si finiscono; a terra si resta finché qualcuno non lo rialza.
func _is_busy() -> bool:
	var now: StringName = current_movement()
	return now == DOWN or (now in config.passing and _player.is_playing())


func _go_on() -> void:
	var wanted: StringName = IDLE
	if _seated:
		wanted = RIDE
	elif _speed > config.still_speed:
		wanted = RUN
	if current_movement() != wanted:
		_player.play(wanted, config.blend_seconds)


func _play(movement: StringName, blend: float) -> void:
	# Lo stesso movimento da capo: senza fermarlo continuerebbe da dov'era.
	if current_movement() == movement:
		_player.stop(true)
	_player.play(movement, blend)


func _dress() -> void:
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	_shadow.set_shader_parameter(&"ground_height", shade_config.ground_height)
	_outline = ShaderMaterial.new()
	_outline.shader = outline_shader
	_outline.next_pass = _shadow
	_body = ShaderMaterial.new()
	_body.shader = body_shader
	_body.set_shader_parameter(&"cloth", cloth)
	_body.set_shader_parameter(&"light_from", config.light_from)
	_body.set_shader_parameter(&"tone_dark", config.tone_dark)
	_body.set_shader_parameter(&"tone_middle", config.tone_middle)
	_body.set_shader_parameter(&"tone_light", config.tone_light)
	_body.set_shader_parameter(&"step_low", config.step_low)
	_body.set_shader_parameter(&"step_high", config.step_high)
	_body.set_shader_parameter(&"step_soft", config.step_soft)
	_body.set_shader_parameter(&"rim_direction", config.rim_direction)
	_body.set_shader_parameter(&"rim_color", config.rim_color)
	_body.set_shader_parameter(&"rim_strength", config.rim_strength)
	_body.set_shader_parameter(&"rim_from", config.rim_from)
	_body.set_shader_parameter(&"hit_color", config.hit_color)
	set_outline(config.outline_color, config.outline_pixels)
	_mesh.material_override = _body
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

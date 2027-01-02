class_name WispGuest
extends Node3D
## Una creatura sana che dorme in fondo alla scia dei fuochi fatui (ZonesWispsView), con le sue ossa e i suoi
## colori. Se un'altra viene scelta si sveglia e scappa; se è lei, al suo posto compare il mostro della squadra.

const SKIN: Shader = preload("res://shaders/lake_monster.gdshader")
const RISE_SECONDS: float = 0.45
const RUN_SECONDS: float = 3.2
const FADE_SECONDS: float = 0.7
## Quanto si scosta da sola chi si accorge del domatore: niente, dorme. Quanto respira (parti dell'altezza).
const BREATH: float = 0.018

var kind: EnemyData
var at: Vector2 = Vector2.ZERO
var terrain: TerrainData
var shade_config: SpriteShadeConfig

var _body: RigBody
var _skin: ShaderMaterial
var _shade: ShaderMaterial
var _side: float = 1.0
var _clock: float = 0.0
var _awake: float = -1.0
var _way: Vector2 = Vector2.RIGHT
var _right: bool = false
var _speed: float = 9.0


func lie(tilt: float, turn: float) -> void:
	kind.monster.prepare_rig(0)
	_side = kind.monster.stages[0].sprite_size
	_clock = absf(at.x * 1.7 + at.y) 
	face(tilt, turn)


## Un passo del gioco.
func step(sim: float) -> void:
	if _body == null:
		if not kind.monster.is_rig_ready(0):
			return
		_build()
	_clock += sim
	if _awake >= 0.0:
		_run(sim)
	else:
		_body.scale.y = _side * (1.0 + BREATH * sin(_clock * 1.7))
	if visible:
		_body.move_on(sim)
	global_position = TerrainData.ground(terrain, at)


func flee(from: Vector2, speed: float) -> void:
	if _awake >= 0.0:
		return
	_awake = 0.0
	_speed = speed
	_way = from.direction_to(at).rotated(randf_range(-0.5, 0.5))
	if _body != null:
		_body.play(_clip("rise"), 0.1)
		_body.pace = _body.clip_seconds(_clip("rise")) / RISE_SECONDS


func is_gone() -> bool:
	return _awake > RUN_SECONDS


func is_built() -> bool:
	return _body != null


func tall() -> float:
	return _side


func face(tilt: float, turn: float) -> void:
	global_basis = CameraConfig.sprite_basis(tilt, turn)
	if _shade != null:
		SpriteShadeConfig.set_tilt(_shade, tilt)
		SpriteShadeConfig.set_turn(_shade, turn)


func _run(sim: float) -> void:
	_awake += sim
	if _awake < RISE_SECONDS:
		return
	at += _way * _speed * sim
	var right: bool = _way.dot(Vector2(global_basis.x.x, global_basis.x.z)) > 0.0
	if right != _right:
		_right = right
		_body.scale.x = -_body.scale.x
	if _body.clip != _clip("gallop"):
		_body.play(_clip("gallop"), 0.12)
	_body.scale.y = _side
	_body.pace = clampf(_speed / _body.ground_speed(_clip("gallop"), _side), 0.5, 2.0)
	var gone: float = clampf((_awake - RUN_SECONDS + FADE_SECONDS) / FADE_SECONDS, 0.0, 1.0)
	_skin.set_shader_parameter(&"gone", gone)
	if _shade != null:
		_shade.set_shader_parameter(&"gone", gone)


func _clip(role: String) -> StringName:
	var roles: Dictionary = _body.data.roles
	return StringName(roles.get(role, roles["stand"]) as String)


func _build() -> void:
	var rig: RigData = kind.monster.rig_at(0)
	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	_skin.set_shader_parameter(&"picture", kind.monster.sprite_at(0))
	_skin.set_shader_parameter(&"lit", 1.0)
	_skin.set_shader_parameter(&"night", Color(1.3, 1.34, 1.42))
	_skin.set_shader_parameter(&"rim_color", Color(0.55, 0.92, 1.15))
	_shade = EvolutionView.make_shade(rig, shade_config, terrain, 45.0, TerrainData.ground(terrain, at).y)
	_body = EvolutionView.add_body(self, rig, _skin, _shade)
	_body.scale = Vector3(_side, _side, _side)
	_body.play(_clip("fall"), 0.0, INF)

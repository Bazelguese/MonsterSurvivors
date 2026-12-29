class_name TamerLantern
extends Node3D
## La lanterna che il domatore tiene nella destra (docs/superpowers/specs/2026-12-28-lanterna-design.md): il ferro della
## Bardatura ripiegato, con dentro la fiamma dell'ultimo mostro che l'ha portato. Il disegno lo fa tools/bard_lantern.py.
## Pende dalla mano e dondola. Si chiude una piastra alla volta (empty, poi lock) e si accende quando ci sono tutte.
## Sta nel mondo e va dove le dice carry: il tempo lo dà chi la chiama, quindi è quello del domatore, scene comprese.

const MODEL: PackedScene = preload("res://art/bard/lantern.glb")
const CLOTH: Texture2D = preload("res://art/bard/lantern.png")

var config: LanternConfig = preload("res://data/config/lantern.tres")

var _skeleton: Skeleton3D
var _paint: ShaderMaterial
var _shade: ShaderMaterial
var _terrain: TerrainData
var _flame: int = -1
# Per ogni piastra: il suo osso, e quanto è al suo posto (0-1; sotto zero = non c'è).
var _bones: PackedInt32Array = PackedInt32Array()
var _shut: PackedFloat32Array = PackedFloat32Array()
var _kindled: float = 0.0
var _flash: float = 0.0
var _clock: float = 0.0
var _flow: float = 0.35
var _hand: Vector3 = Vector3.INF
var _bob: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _facing: float = 0.0


## iron = il ferro della bestia: qui se ne usa una copia col suo tessuto.
func setup(iron: ShaderMaterial, terrain: TerrainData) -> void:
	top_level = true
	_terrain = terrain
	var model: Node3D = MODEL.instantiate() as Node3D
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_paint = iron.duplicate() as ShaderMaterial
	_shade = iron.next_pass.duplicate() as ShaderMaterial
	_paint.next_pass = _shade
	_paint.set_shader_parameter(&"cloth", CLOTH)
	_paint.set_shader_parameter(&"told_cloth", CLOTH)
	_paint.set_shader_parameter(&"faded", 0.0)
	mesh.material_override = _paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	_flame = _skeleton.find_bone("flame")
	while _skeleton.find_bone("plate%d" % _bones.size()) >= 0:
		_bones.append(_skeleton.find_bone("plate%d" % _bones.size()))
	_shut.resize(_bones.size())
	scale = Vector3.ONE * config.size
	whole()


func plates() -> int:
	return _bones.size()


## Il colore della fiamma: il segno del tipo che c'era dentro.
func wear(sign: BardSignData) -> void:
	_paint.set_shader_parameter(&"glow_scale", sign.light)
	_paint.set_shader_parameter(&"flow_waves", sign.flow_waves)
	_flow = sign.flow_speed


## C'è, tutta chiusa e accesa.
func whole() -> void:
	visible = true
	_shut.fill(1.0)
	_kindled = 1.0
	_flash = 0.0
	_dress()


## In mano non ha niente: le piastre stanno per arrivare (lock).
func empty() -> void:
	visible = true
	_shut.fill(-1.0)
	_kindled = 0.0
	_flash = 0.0
	_dress()


## Non c'è: è tornata bestia.
func put_out() -> void:
	visible = false


## Questa piastra è arrivata. Con l'ultima la fiamma si accende.
func lock(plate: int) -> void:
	_shut[plate] = maxf(_shut[plate], 0.0)
	if is_shut() and _flash == 0.0 and _kindled < 1.0:
		_flash = config.flash


## Ci sono tutte.
func is_shut() -> bool:
	return visible and not Array(_shut).any(func(share: float) -> bool: return share < 0.0)


func is_lit() -> bool:
	return is_shut() and _kindled >= 1.0


## Dove sta il centro della gabbia, nel mondo.
func heart() -> Vector3:
	return global_transform * Vector3(0.0, -0.7, 0.0)


## La mano è qui (il centro del palmo), a tanti secondi da prima; body = l'asse del domatore, facing = da che parte guarda.
func carry(hand: Vector3, body: Vector3, facing: float, step: float) -> void:
	var long: float = config.size * 1.05
	if _hand == Vector3.INF or hand.distance_to(_hand) > config.jump:
		_hand = hand
		_bob = hand + Vector3.DOWN * long
		_speed = Vector3.ZERO
		_facing = facing
	elif step > 0.0:
		_speed.y -= config.gravity * step
		_speed *= exp(-config.damping * step)
		var to: Vector3 = _bob + _speed * step
		for again: int in 3:
			to = _kept(to, hand, body, long)
		_speed = (to - _bob) / step
		_bob = to
		_facing = lerp_angle(_facing, facing, 1.0 - exp(-9.0 * step))
	_hand = hand
	var up: Vector3 = (hand - _bob).normalized()
	var ahead: Vector3 = Vector3(sin(_facing), 0.0, cos(_facing))
	var side_way: Vector3 = up.cross(ahead).normalized()
	global_transform = Transform3D(Basis(side_way, up, side_way.cross(up)) * config.size, hand)
	_live(step)


# Fuori dal cappotto e dal terreno, e appesa: sempre alla stessa distanza dalla mano, mai a testa in su.
func _kept(to: Vector3, hand: Vector3, body: Vector3, long: float) -> Vector3:
	var out: Vector3 = Vector3(to.x - body.x, 0.0, to.z - body.z)
	if out.length() < config.keep_out:
		var side: Vector3 = out if out.length() > 0.05 else Vector3(hand.x - body.x, 0.0, hand.z - body.z)
		to += side.normalized() * (config.keep_out - out.length())
	if _terrain != null:
		to.y = maxf(to.y, _terrain.height_at(Vector2(to.x, to.z)) + config.size * 0.2)
	var way: Vector3 = (to - hand).normalized()
	var bent: float = Vector3.DOWN.angle_to(way)
	var most: float = deg_to_rad(config.swing_most)
	if bent > most:
		way = Vector3.DOWN.slerp(way, most / bent) if bent < PI - 0.01 else Vector3.DOWN
	return hand + way * long


func _live(step: float) -> void:
	_clock += step
	for k: int in _shut.size():
		if _shut[k] >= 0.0:
			_shut[k] = minf(_shut[k] + step / config.lock_seconds, 1.0)
	if is_shut():
		_kindled = minf(_kindled + step / config.kindle_seconds, 1.0)
	_flash = maxf(_flash - config.flash * step / config.flash_seconds, 0.0)
	_dress()


func _dress() -> void:
	for k: int in _bones.size():
		# Arriva un po' più grande e si stringe al suo posto.
		var here: float = _shut[k]
		_skeleton.set_bone_pose_scale(_bones[k], Vector3.ONE * (0.001 if here < 0.0 else lerpf(1.5, 1.0, here)))
	_skeleton.set_bone_pose_scale(_flame, Vector3.ONE * maxf(_kindled * (1.0 + _flash * 0.35), 0.001))
	_paint.set_shader_parameter(&"kindled", _kindled)
	_paint.set_shader_parameter(&"lift", config.light_lift + _flash)
	_paint.set_shader_parameter(&"clock", _clock * _flow)

class_name Horde
extends Node3D
## Sistema Orda: i nemici sono righe di dati in array, non nodi.
## Un solo ciclo li muove tutti e un solo MultiMesh li disegna tutti.

signal enemy_count_changed(count: int)

## Numeri per nemico nel buffer del MultiMesh: 12 di posizione/forma + 4 di colore.
const STRIDE: int = 16

@export var config: HordeConfig
@export var enemy_types: Array[EnemyData] = []
@export var tamer_data: TamerData
@export var arena: ArenaConfig
@export var camera_config: CameraConfig

@onready var _sprites: MultiMeshInstance3D = %Sprites

# Dati dei nemici: l'indice i è lo stesso nemico in tutti gli array.
var _pos: PackedVector2Array = PackedVector2Array()  # x = X del mondo, y = Z del mondo
var _vel: PackedVector2Array = PackedVector2Array()
var _hp: PackedFloat32Array = PackedFloat32Array()
var _type: PackedInt32Array = PackedInt32Array()
var _state: PackedByteArray = PackedByteArray()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _count: int = 0

var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _quad_basis: Basis = Basis.IDENTITY
var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _spawn_outline: PackedVector2Array = PackedVector2Array()
var _spawn_center: Vector2 = Vector2.ZERO
var _initial_spawn_done: bool = false


func _ready() -> void:
	_pos.resize(config.capacity)
	_vel.resize(config.capacity)
	_hp.resize(config.capacity)
	_type.resize(config.capacity)
	_state.resize(config.capacity)
	_speed.resize(config.capacity)
	_radius.resize(config.capacity)
	_buffer.resize(config.capacity * STRIDE)
	# I quad guardano la camera fissa: stessa inclinazione, nessun billboard.
	_quad_basis = Basis(Vector3.RIGHT, deg_to_rad(-camera_config.tilt_degrees))
	_multimesh = _sprites.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.instance_count = config.capacity
	_multimesh.visible_instance_count = 0
	# Riquadro fisso grande quanto l'arena: Godot non deve ricalcolarlo a ogni frame.
	var half: float = arena.size * 0.5
	_multimesh.custom_aabb = AABB(Vector3(-half, -1.0, -half), Vector3(arena.size, 6.0, arena.size))


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug per lo stress test.
	if event.is_action_pressed(&"debug_spawn_enemies"):
		spawn(config.debug_spawn_count)


func _process(delta: float) -> void:
	if not _initial_spawn_done:
		_initial_spawn_done = true
		spawn(config.initial_count)
	_update_enemies(delta * _sim_speed)


## Fa nascere dei nemici appena fuori dallo schermo.
func spawn(amount: int, type_index: int = 0) -> void:
	if _spawn_outline.is_empty():
		push_warning("Orda: non so ancora cosa inquadra la camera, non posso far nascere nemici.")
		return
	var data: EnemyData = enemy_types[type_index]
	var limit: float = arena.size * 0.5 - data.radius
	var x_axis: Vector3 = _quad_basis.x * data.radius * 2.0
	var y_axis: Vector3 = _quad_basis.y * data.radius * 2.0
	var z_axis: Vector3 = _quad_basis.z * data.radius * 2.0
	var free_slots: int = config.capacity - _count
	for n: int in mini(amount, free_slots):
		var i: int = _count
		var p: Vector2 = _tamer_pos + _random_spawn_offset()
		p.x = clampf(p.x, -limit, limit)
		p.y = clampf(p.y, -limit, limit)
		_pos[i] = p
		_vel[i] = Vector2.ZERO
		_hp[i] = data.max_hp
		_type[i] = type_index
		_state[i] = 0
		_speed[i] = data.move_speed
		_radius[i] = data.radius
		# Forma e colore si scrivono una volta; la posizione a ogni frame.
		var b: int = i * STRIDE
		_buffer[b] = x_axis.x
		_buffer[b + 1] = y_axis.x
		_buffer[b + 2] = z_axis.x
		_buffer[b + 4] = x_axis.y
		_buffer[b + 5] = y_axis.y
		_buffer[b + 6] = z_axis.y
		_buffer[b + 7] = _quad_basis.y.y * data.radius  # il bordo basso tocca terra
		_buffer[b + 8] = x_axis.z
		_buffer[b + 9] = y_axis.z
		_buffer[b + 10] = z_axis.z
		_buffer[b + 12] = data.color.r
		_buffer[b + 13] = data.color.g
		_buffer[b + 14] = data.color.b
		_buffer[b + 15] = data.color.a
		_count += 1
	enemy_count_changed.emit(_count)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale ground_view_changed della camera.
func on_ground_view_changed(corners: PackedVector2Array) -> void:
	# Allarga il contorno dello schermo: i nemici nascono su questa linea.
	var center: Vector2 = Vector2.ZERO
	for c: Vector2 in corners:
		center += c
	center /= corners.size()
	_spawn_center = center
	_spawn_outline.clear()
	for c: Vector2 in corners:
		_spawn_outline.append(c + (c - center).normalized() * config.spawn_margin * 2.0)


# Un solo ciclo: muove ogni nemico verso il domatore e ne aggiorna il disegno.
func _update_enemies(sim_delta: float) -> void:
	var target: Vector2 = _tamer_pos
	var tamer_radius: float = tamer_data.radius
	var up_z: float = _quad_basis.y.z
	for i: int in _count:
		var p: Vector2 = _pos[i]
		var to_target: Vector2 = target - p
		var dist: float = to_target.length()
		var gap: float = dist - (_radius[i] + tamer_radius)
		var v: Vector2 = Vector2.ZERO
		if gap > 0.0:
			v = to_target * (_speed[i] / dist)
			p += v * minf(sim_delta, gap / _speed[i])
			_pos[i] = p
		_vel[i] = v
		var b: int = i * STRIDE
		_buffer[b + 3] = p.x
		_buffer[b + 11] = p.y + up_z * _radius[i]
	_multimesh.visible_instance_count = _count
	if _count > 0:
		_multimesh.buffer = _buffer


# Un punto a caso sul contorno allargato dello schermo, relativo al domatore.
func _random_spawn_offset() -> Vector2:
	var n: int = _spawn_outline.size()
	var perimeter: float = 0.0
	for k: int in n:
		perimeter += _spawn_outline[k].distance_to(_spawn_outline[(k + 1) % n])
	var pick: float = randf() * perimeter
	for k: int in n:
		var a: Vector2 = _spawn_outline[k]
		var b: Vector2 = _spawn_outline[(k + 1) % n]
		var length: float = a.distance_to(b)
		if pick <= length:
			var point: Vector2 = a.lerp(b, pick / length)
			# Un po' più in là, a caso, dentro la fascia di nascita.
			return point + (point - _spawn_center).normalized() * randf() * config.spawn_depth
		pick -= length
	return _spawn_outline[0]

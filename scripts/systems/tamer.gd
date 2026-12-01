class_name Tamer
extends Node3D
## Sistema Domatore: movimento, HP, input. Non attacca.

signal position_changed(new_position: Vector3)
signal hp_changed(hp: int, max_hp: int)

@export var data: TamerData
@export var arena: ArenaConfig

var hp: int = 0
var _sim_speed: float = 1.0


func _ready() -> void:
	hp = data.max_hp
	hp_changed.emit(hp, data.max_hp)
	position_changed.emit(global_position)


func _process(delta: float) -> void:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input == Vector2.ZERO:
		return
	# Sullo schermo "su" è lontano dalla camera, cioè -Z.
	var next: Vector3 = global_position + Vector3(input.x, 0.0, input.y) * data.move_speed * delta * _sim_speed
	var limit: float = arena.size * 0.5 - arena.edge_margin
	next.x = clampf(next.x, -limit, limit)
	next.z = clampf(next.z, -limit, limit)
	global_position = next
	position_changed.emit(global_position)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed

class_name FreeCameraTamer
extends Tamer
## PROVA (docs/PIANO_MAPPA3D.md, passo T1): il domatore del gioco, ma WASD
## segue lo sguardo: W va sempre verso il fondo dello schermo.

var _view_turn: float = 0.0


## Da collegare al segnale turn_changed della camera.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees


func _process(delta: float) -> void:
	# Il gioco fa tutto il resto (lampi, colori); al passo ci si pensa qui sotto,
	# quindi per un attimo gli si fa credere di essere in Focus, dove sta fermo.
	var in_focus: bool = _focus_active
	_focus_active = true
	super(delta)
	_focus_active = in_focus
	if hp <= 0 or _focus_active:
		return
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input == Vector2.ZERO:
		return
	var way: Vector2 = CameraConfig.turn_ground(input, _view_turn) * data.move_speed * (1.0 - _guard_slow) * delta * _sim_speed
	var limit: float = arena.size * 0.5 - arena.edge_margin
	global_position = Vector3(clampf(global_position.x + way.x, -limit, limit), global_position.y, clampf(global_position.z + way.y, -limit, limit))
	position_changed.emit(global_position)

class_name CameraRig
extends Camera3D
## Camera fissa in diagonale che segue un bersaglio. Non ruota mai.

@export var config: CameraConfig


func _ready() -> void:
	fov = config.fov_degrees
	rotation_degrees = Vector3(-config.tilt_degrees, 0.0, 0.0)


## Da collegare al segnale position_changed del domatore.
func follow_target(target_position: Vector3) -> void:
	global_position = target_position + _offset()


func _offset() -> Vector3:
	var tilt: float = deg_to_rad(config.tilt_degrees)
	return Vector3(0.0, sin(tilt), cos(tilt)) * config.distance

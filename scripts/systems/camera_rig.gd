class_name CameraRig
extends Camera3D
## Camera fissa in diagonale che segue un bersaglio. Non ruota mai.

## Gli angoli del terreno inquadrato, relativi al punto guardato (x = X, y = Z),
## in ordine: alto-sinistra, alto-destra, basso-destra, basso-sinistra.
signal ground_view_changed(corners: PackedVector2Array)

@export var config: CameraConfig


func _ready() -> void:
	fov = config.fov_degrees
	rotation_degrees = Vector3(-config.tilt_degrees, 0.0, 0.0)
	get_viewport().size_changed.connect(_emit_ground_view)
	_emit_ground_view()


## Da collegare al segnale position_changed del domatore.
func follow_target(target_position: Vector3) -> void:
	global_position = target_position + config.eye_offset()


# La camera non ruota e resta alla stessa altezza: il terreno inquadrato ha
# sempre la stessa forma, si sposta soltanto insieme al bersaglio.
func _emit_ground_view() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / size.y
	ground_view_changed.emit(PackedVector2Array([
		config.ground_point(Vector2(0.0, 0.0), aspect),
		config.ground_point(Vector2(1.0, 0.0), aspect),
		config.ground_point(Vector2(1.0, 1.0), aspect),
		config.ground_point(Vector2(0.0, 1.0), aspect),
	]))

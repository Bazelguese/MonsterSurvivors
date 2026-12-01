class_name CameraRig
extends Camera3D
## Camera fissa in diagonale che segue un bersaglio. Non ruota mai.

## Gli angoli del terreno inquadrato, relativi al punto guardato (x = X, y = Z),
## in ordine: alto-sinistra, alto-destra, basso-destra, basso-sinistra.
signal ground_view_changed(corners: PackedVector2Array)

## Oltre questa distanza un raggio quasi orizzontale viene tagliato.
const MAX_VIEW_DISTANCE: float = 500.0

@export var config: CameraConfig


func _ready() -> void:
	fov = config.fov_degrees
	rotation_degrees = Vector3(-config.tilt_degrees, 0.0, 0.0)
	get_viewport().size_changed.connect(_emit_ground_view)
	_emit_ground_view()


## Da collegare al segnale position_changed del domatore.
func follow_target(target_position: Vector3) -> void:
	global_position = target_position + _offset()


func _offset() -> Vector3:
	var tilt: float = deg_to_rad(config.tilt_degrees)
	return Vector3(0.0, sin(tilt), cos(tilt)) * config.distance


# La camera non ruota e resta alla stessa altezza: il terreno inquadrato ha
# sempre la stessa forma, si sposta soltanto insieme al bersaglio.
func _emit_ground_view() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var screen_corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	var eye: Vector3 = _offset()
	var corners: PackedVector2Array = PackedVector2Array()
	for screen_point: Vector2 in screen_corners:
		var direction: Vector3 = project_ray_normal(screen_point)
		var distance: float = MAX_VIEW_DISTANCE
		if direction.y < -0.001:
			distance = minf(eye.y / -direction.y, MAX_VIEW_DISTANCE)
		var hit: Vector3 = eye + direction * distance
		corners.append(Vector2(hit.x, hit.z))
	ground_view_changed.emit(corners)

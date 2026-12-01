class_name CameraConfig
extends Resource
## Impostazioni della camera: angolo e distanza stanno solo qui.
## I valori veri sono in data/config/camera.tres.

## Oltre questa distanza un raggio quasi orizzontale viene tagliato.
const MAX_VIEW_DISTANCE: float = 500.0

## Inclinazione verso il basso: 90 = dall'alto a piombo, 0 = orizzontale.
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_degrees: float = 0.0
## Distanza della camera dal punto che guarda (i piedi del domatore).
@export_range(1.0, 100.0, 0.1) var distance: float = 0.0
## Apertura verticale dell'obiettivo: più è alta, più si vede.
@export_range(1.0, 120.0, 0.5, "degrees") var fov_degrees: float = 0.0


## Posizione della camera rispetto al punto che guarda.
func eye_offset() -> Vector3:
	var tilt: float = deg_to_rad(tilt_degrees)
	return Vector3(0.0, sin(tilt), cos(tilt)) * distance


## Il punto del terreno che si vede in un punto dello schermo, relativo al
## punto guardato (x = X del mondo, y = Z del mondo).
## uv va da (0, 0) in alto a sinistra a (1, 1) in basso a destra;
## aspect è larghezza diviso altezza dello schermo.
func ground_point(uv: Vector2, aspect: float) -> Vector2:
	var tilt: float = deg_to_rad(tilt_degrees)
	var half_height: float = tan(deg_to_rad(fov_degrees) * 0.5)
	var forward: Vector3 = Vector3(0.0, -sin(tilt), -cos(tilt))
	var up: Vector3 = Vector3(0.0, cos(tilt), -sin(tilt))
	var direction: Vector3 = forward \
			+ Vector3.RIGHT * ((uv.x * 2.0 - 1.0) * half_height * aspect) \
			+ up * ((1.0 - uv.y * 2.0) * half_height)
	direction = direction.normalized()
	var eye: Vector3 = eye_offset()
	var reach: float = MAX_VIEW_DISTANCE
	if direction.y < -0.001:
		reach = minf(eye.y / -direction.y, MAX_VIEW_DISTANCE)
	var hit: Vector3 = eye + direction * reach
	return Vector2(hit.x, hit.z)

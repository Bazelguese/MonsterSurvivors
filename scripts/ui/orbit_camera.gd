class_name OrbitCamera
extends Camera3D
## Solo per le scene di prova: una camera che gira attorno a un punto, per
## guardare gli effetti da ogni lato. A e D la girano, W e S la inclinano,
## Q ed E la avvicinano e allontanano. Con "auto" gira da sola.
## Non è la camera del gioco (quella è CameraRig e non ruota).

## Da che parte guarda adesso: per chi deve restarle rivolto (effetti a volume).
signal facing_changed(facing: Basis)

## Il punto del terreno che guarda.
@export var target: Vector3 = Vector3.ZERO
## Inclinazione verso il basso (90 = a piombo) e i suoi limiti.
@export_range(5.0, 89.0, 0.5, "degrees") var tilt_degrees: float = 55.0
@export_range(5.0, 89.0, 0.5, "degrees") var tilt_min: float = 12.0
@export_range(5.0, 89.0, 0.5, "degrees") var tilt_max: float = 85.0
## Da che lato guarda (0 = da sud, come la camera del gioco).
@export_range(-360.0, 360.0, 0.5, "degrees") var turn_degrees: float = 0.0
## Distanza dal punto guardato e i suoi limiti.
@export var distance: float = 18.5
@export var distance_min: float = 6.0
@export var distance_max: float = 40.0
## Quanto in fretta risponde ai tasti: gradi e unità al secondo.
@export var turn_speed: float = 70.0
@export var zoom_speed: float = 10.0
## Se gira da sola, e a che velocità (gradi al secondo).
@export var auto: bool = false
@export var auto_speed: float = 25.0


func _ready() -> void:
	_place()


func _process(delta: float) -> void:
	var turn: float = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var tilt: float = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var zoom: float = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	if auto:
		turn += auto_speed / turn_speed
	turn_degrees = fposmod(turn_degrees + turn * turn_speed * delta, 360.0)
	tilt_degrees = clampf(tilt_degrees + tilt * turn_speed * delta, tilt_min, tilt_max)
	distance = clampf(distance + zoom * zoom_speed * delta, distance_min, distance_max)
	_place()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_R:
		auto = not auto


func _place() -> void:
	var tilt: float = deg_to_rad(tilt_degrees)
	var turn: float = deg_to_rad(turn_degrees)
	var offset: Vector3 = Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * distance
	look_at_from_position(target + offset, target, Vector3.UP)
	facing_changed.emit(global_basis)

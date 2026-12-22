class_name CombatZones
extends Node3D
## Le tre zone di combattimento, calcolate attorno al domatore:
## - Attorno: un cerchio attorno al domatore;
## - Perimetro: la fascia esterna;
## - Campo: tutto quello che sta in mezzo.
## Nel gioco sono cerchi (passo C2 di docs/PIANO_RILIEVO.md): la telecamera gira
## e le zone restano uguali da ogni parte. Con perimeter_radius a zero hanno
## invece la forma dello schermo che guarda a nord. In tutti e due i casi non
## dipendono da come è girata la camera: si calcolano una volta sola.

## Le forme sono relative al domatore (x = X del mondo, y = Z del mondo).
## field: il bordo interno del Perimetro, cioè il limite esterno del Campo.
## screen: il terreno inquadrato, cioè il limite esterno del Perimetro.
## Punti in ordine: alto-sinistra, alto-destra, basso-destra, basso-sinistra. Le
## zone rotonde hanno più punti, sempre in quest'ordine e lo stesso numero per
## lato: il primo quarto è il lato in alto (nord), poi destra, basso, sinistra.
signal layout_changed(around_radius: float, field: PackedVector2Array, screen: PackedVector2Array)

const CIRCLE_STEPS: int = 64  # multiplo di 4: i quattro lati delle zone
const DEBUG_HEIGHT: float = 0.03
const FILL_COLOR: Color = Color(1.0, 1.0, 1.0, 0.07)
const LINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)

@export var config: ZoneConfig
@export var camera_config: CameraConfig
## Se il disegno di debug delle zone è acceso all'avvio. F3 lo accende e spegne.
@export var debug_visible: bool = false

# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
var _view_tilt: float = 45.0
var _view_turn: float = 0.0
var _round_sent: bool = false
@onready var _debug: Node3D = %Debug
@onready var _shapes: MeshInstance3D = %Shapes
@onready var _around_label: Label3D = %AroundLabel
@onready var _field_label: Label3D = %FieldLabel
@onready var _perimeter_label: Label3D = %PerimeterLabel


func _ready() -> void:
	_debug.visible = debug_visible
	get_viewport().size_changed.connect(_rebuild)
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_zones"):
		_debug.visible = not _debug.visible


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	global_position = Vector3(tamer_position.x, 0.0, tamer_position.z)


func _rebuild() -> void:
	if config.perimeter_radius > 0.0:
		_rebuild_round()
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / size.y
	var f: float = config.perimeter_fraction
	var screen: PackedVector2Array = _ground_rect(0.0, aspect)
	var field: PackedVector2Array = _ground_rect(f, aspect)
	layout_changed.emit(config.around_radius, field, screen)
	_draw_debug(field, screen)


# Le zone rotonde: non dipendono dallo schermo, quindi si mandano una volta sola
# (ogni invio rimette i mostri al loro posto di partenza).
func _rebuild_round() -> void:
	if _round_sent:
		return
	_round_sent = true
	var field: PackedVector2Array = _circle(config.field_radius)
	# Il giro del Perimetro passa a metà fra il Campo e il bordo esterno.
	var outer: PackedVector2Array = _circle(config.perimeter_radius * 2.0 - config.field_radius)
	layout_changed.emit(config.around_radius, field, outer)
	_draw_debug(field, outer)


# Un cerchio che parte da nord-ovest e gira verso est.
func _circle(radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in CIRCLE_STEPS:
		points.append(Vector2.from_angle(-PI * 0.75 + TAU * k / CIRCLE_STEPS) * radius)
	return points


# Il rettangolo di schermo rientrato di "inset" su ogni lato, proiettato a terra.
func _ground_rect(inset: float, aspect: float) -> PackedVector2Array:
	return PackedVector2Array([
		camera_config.ground_point(Vector2(inset, inset), aspect),
		camera_config.ground_point(Vector2(1.0 - inset, inset), aspect),
		camera_config.ground_point(Vector2(1.0 - inset, 1.0 - inset), aspect),
		camera_config.ground_point(Vector2(inset, 1.0 - inset), aspect),
	])


func _draw_debug(field: PackedVector2Array, screen: PackedVector2Array) -> void:
	var radius: float = config.around_radius
	var mesh: ImmediateMesh = ImmediateMesh.new()
	# Fascia del Perimetro: quattro pezzi tra il bordo dello schermo e il Campo.
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(FILL_COLOR)
	for k: int in field.size():
		var n: int = (k + 1) % field.size()
		_add_triangle(mesh, screen[k], screen[n], field[n])
		_add_triangle(mesh, screen[k], field[n], field[k])
	# Disco dell'Attorno.
	for k: int in CIRCLE_STEPS:
		var a: Vector2 = Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius
		var b: Vector2 = Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius
		_add_triangle(mesh, Vector2.ZERO, a, b)
	mesh.surface_end()
	# Contorni: bordo interno del Perimetro e cerchio dell'Attorno.
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(LINE_COLOR)
	for k: int in field.size():
		mesh.surface_add_vertex(_lift(field[k]))
		mesh.surface_add_vertex(_lift(field[(k + 1) % field.size()]))
	for k: int in CIRCLE_STEPS:
		mesh.surface_add_vertex(_lift(Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius))
		mesh.surface_add_vertex(_lift(Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius))
	mesh.surface_end()
	_shapes.mesh = mesh
	# Etichette, inclinate come la camera così si leggono dritte.
	var tilt: Vector3 = Vector3(-camera_config.tilt_degrees, _view_turn, 0.0)
	var side: int = field.size() / 4
	var field_right: float = (field[side].x + field[side * 2].x) * 0.5
	_place_label(_around_label, Vector2(0.0, -radius), tilt)
	_place_label(_field_label, Vector2((radius + field_right) * 0.5, 0.0), tilt)
	_place_label(_perimeter_label, Vector2(0.0, (screen[0].y + field[0].y) * 0.5), tilt)


func _add_triangle(mesh: ImmediateMesh, a: Vector2, b: Vector2, c: Vector2) -> void:
	mesh.surface_add_vertex(_lift(a))
	mesh.surface_add_vertex(_lift(b))
	mesh.surface_add_vertex(_lift(c))


func _place_label(label: Label3D, at: Vector2, tilt_degrees: Vector3) -> void:
	label.position = _lift(at)
	label.rotation_degrees = tilt_degrees


# Da punto piatto (x, z) a punto 3D appena sopra il pavimento.
func _lift(p: Vector2) -> Vector3:
	return Vector3(p.x, DEBUG_HEIGHT, p.y)


## Da collegare al segnale tilt_changed della camera: le etichette di prova
## restano leggibili anche quando in Focus la camera si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	if not is_node_ready():
		return
	_view_tilt = tilt_degrees
	for label: Label3D in [_around_label, _field_label, _perimeter_label]:
		label.rotation_degrees = Vector3(-tilt_degrees, _view_turn, 0.0)


## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira, e le etichette con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	if not is_node_ready():
		return
	for label: Label3D in [_around_label, _field_label, _perimeter_label]:
		label.rotation_degrees = Vector3(-_view_tilt, turn_degrees, 0.0)

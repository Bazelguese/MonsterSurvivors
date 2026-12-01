class_name AimPreview
extends Node3D
## La mira di una tecnica scelta dalla ruota: disegna a terra la gittata
## (cerchio tratteggiato attorno al mostro) e l'area (piena, verso il cursore),
## e mostra quanti nemici ci sono dentro. Gira a tempo reale.
##
## Regole del design:
## - CIRCLE: l'area segue il cursore; oltre la gittata si ferma sul bordo.
## - LINE: parte dal mostro, si orienta verso il cursore, è lunga quanto la gittata.
## - NO_AIM: niente da mirare.

## L'area mirata in questo momento, per chi deve sapere chi c'è dentro.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
## I punti sono nel mondo (x = X, y = Z). active = false: nessuna area.
signal aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float)
## Il giocatore ha confermato la tecnica mirata con il clic sinistro.
## Per i cerchi a = b = centro; per le linee a = inizio, b = fine; senza mira a = b = mostro.
signal technique_confirmed(slot: int, a: Vector2, b: Vector2)

const HEIGHT: float = 0.05
const CIRCLE_STEPS: int = 48
## Il cerchio della gittata è fatto di tanti trattini quanti questi.
const RANGE_DASHES: int = 40
const RANGE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.75)
const FILL_ALPHA: float = 0.3
const OUTLINE_ALPHA: float = 0.95
## Le aree già in coda si vedono più tenui di quella che si sta mirando.
const QUEUED_FADE: float = 0.55
## Secondi reali per cui un'area lampeggia quando la sua tecnica parte.
const FLASH_SECONDS: float = 0.35

@onready var _shapes: MeshInstance3D = %Shapes
@onready var _count_label: Label = %Count

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _chosen: int = -1
var _mouse_position: Vector2 = Vector2.ZERO
var _area_active: bool = false
var _area_center: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _mesh: ImmediateMesh = ImmediateMesh.new()
# L'ultima area calcolata per la tecnica scelta: è quella che il clic conferma.
var _aim_ready: bool = false
var _aim_a: Vector2 = Vector2.ZERO
var _aim_b: Vector2 = Vector2.ZERO
# Aree delle tecniche in coda (slot -> [a, b]) e di quelle appena partite
# (ogni voce: [slot, a, b, secondi rimasti]).
var _queued: Dictionary = {}
var _flashes: Array = []


func _ready() -> void:
	_shapes.mesh = _mesh
	_count_label.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_position = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	# Il clic che sceglie lo spicchio lo consuma la ruota: qui arriva solo quello
	# fatto dopo, a tecnica già scelta.
	if event.is_action_pressed(&"focus_confirm") and _chosen != -1 and _aim_ready:
		var slot: int = _chosen
		_queued[slot] = [_aim_a, _aim_b]
		_stop_aiming()
		technique_confirmed.emit(slot, _aim_a, _aim_b)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	_draw_queued_and_flashes(delta)
	if _chosen == -1:
		return
	var technique: TechniqueData = _techniques[_chosen]
	var monster: Vector2 = _monster_positions[_owner_slots[_chosen]]
	var cursor: Vector2 = _cursor_on_ground()
	var color: Color = technique.type.color
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = monster + (cursor - monster).limit_length(technique.attack_range)
			_draw_range(monster, technique.attack_range)
			_draw_circle_area(center, technique.radius, color, 1.0)
			_set_area(true, technique.shape, center, center, technique.radius, center)
		TechniqueData.Shape.LINE:
			var direction: Vector2 = cursor - monster
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			var end: Vector2 = monster + direction * technique.attack_range
			_draw_range(monster, technique.attack_range)
			_draw_line_area(monster, end, technique.width, color, 1.0)
			_set_area(true, technique.shape, monster, end, technique.width, (monster + end) * 0.5)
		_:
			_set_area(false, technique.shape, monster, monster, 0.0, monster)
	_aim_ready = true
	_update_count_label()


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale technique_chosen della ruota.
func on_technique_chosen(slot: int) -> void:
	_chosen = slot
	_aim_ready = false


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	for slot: int in _queued.keys():
		if not slots.has(slot):
			_queued.erase(slot)


## Da collegare al segnale technique_launched della squadra: l'area lampeggia.
func on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2) -> void:
	_flashes.append([slot, a, b, FLASH_SECONDS])


## Da collegare al segnale choice_cancelled della ruota.
func on_choice_cancelled() -> void:
	_stop_aiming()


func _stop_aiming() -> void:
	_chosen = -1
	_aim_ready = false
	_enemy_count = 0
	if is_node_ready():
		_count_label.visible = false
	if _area_active:
		_area_active = false
		aim_area_changed.emit(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0)


## Da collegare al segnale aim_preview_count_changed dell'orda.
func on_aim_preview_count_changed(count: int) -> void:
	_enemy_count = count


func _set_area(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, label_at: Vector2) -> void:
	_area_active = active
	_area_center = label_at
	_aim_a = a
	_aim_b = b
	aim_area_changed.emit(active, shape, a, b, size)


# Le aree in coda restano a terra, tenui; quelle appena partite lampeggiano.
func _draw_queued_and_flashes(delta: float) -> void:
	for slot: int in _queued:
		_draw_technique_area(slot, _queued[slot][0], _queued[slot][1], QUEUED_FADE)
	var k: int = 0
	while k < _flashes.size():
		var flash: Array = _flashes[k]
		flash[3] -= delta
		if flash[3] <= 0.0:
			_flashes.remove_at(k)
			continue
		_draw_technique_area(flash[0], flash[1], flash[2], 1.0 + 2.0 * flash[3] / FLASH_SECONDS)
		k += 1


func _draw_technique_area(slot: int, a: Vector2, b: Vector2, strength: float) -> void:
	var technique: TechniqueData = _techniques[slot]
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_draw_circle_area(a, technique.radius, technique.type.color, strength)
		TechniqueData.Shape.LINE:
			_draw_line_area(a, b, technique.width, technique.type.color, strength)


# Il conteggio sta sullo schermo, appena sopra l'area.
func _update_count_label() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _area_active or camera == null:
		_count_label.visible = false
		return
	_count_label.visible = true
	_count_label.text = "%d colpiti" % _enemy_count
	var on_screen: Vector2 = camera.unproject_position(Vector3(_area_center.x, 0.0, _area_center.y))
	_count_label.position = on_screen - Vector2(_count_label.size.x * 0.5, _count_label.size.y + 12.0)


# Il punto del terreno sotto il cursore del mouse.
func _cursor_on_ground() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var origin: Vector3 = camera.project_ray_origin(_mouse_position)
	var direction: Vector3 = camera.project_ray_normal(_mouse_position)
	if direction.y > -0.001:
		return Vector2(origin.x, origin.z)
	var hit: Vector3 = origin + direction * (origin.y / -direction.y)
	return Vector2(hit.x, hit.z)


# --- Disegno ---------------------------------------------------------------

func _draw_range(center: Vector2, radius: float) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	_mesh.surface_set_color(RANGE_COLOR)
	var step: float = TAU / (RANGE_DASHES * 2)
	for k: int in RANGE_DASHES:
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(step * (k * 2)) * radius))
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(step * (k * 2 + 1)) * radius))
	_mesh.surface_end()


# strength: 1 = area che si sta mirando, meno di 1 = più tenue, più di 1 = lampo.
func _draw_circle_area(center: Vector2, radius: float, color: Color, strength: float) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.surface_set_color(Color(color, minf(FILL_ALPHA * strength, 1.0)))
	for k: int in CIRCLE_STEPS:
		_mesh.surface_add_vertex(_lift(center))
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius))
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius))
	_mesh.surface_end()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	_mesh.surface_set_color(Color(color, minf(OUTLINE_ALPHA * strength, 1.0)))
	for k: int in CIRCLE_STEPS:
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius))
		_mesh.surface_add_vertex(_lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius))
	_mesh.surface_end()


func _draw_line_area(from: Vector2, to: Vector2, width: float, color: Color, strength: float) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	var corners: PackedVector2Array = PackedVector2Array([from + side, to + side, to - side, from - side])
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.surface_set_color(Color(color, minf(FILL_ALPHA * strength, 1.0)))
	for index: int in [0, 1, 2, 0, 2, 3]:
		_mesh.surface_add_vertex(_lift(corners[index]))
	_mesh.surface_end()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	_mesh.surface_set_color(Color(color, minf(OUTLINE_ALPHA * strength, 1.0)))
	for k: int in 4:
		_mesh.surface_add_vertex(_lift(corners[k]))
		_mesh.surface_add_vertex(_lift(corners[(k + 1) % 4]))
	_mesh.surface_end()


# Da punto piatto (x, z) a punto 3D appena sopra il pavimento.
func _lift(p: Vector2) -> Vector3:
	return Vector3(p.x, HEIGHT, p.y)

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
## attack_type è il tipo della tecnica: serve a segnare i nemici deboli.
signal aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack_type: TypeData)
## Il giocatore ha confermato la tecnica mirata con il clic sinistro.
## Per i cerchi a = b = centro; per le linee a = inizio, b = fine; senza mira a = b = mostro.
signal technique_confirmed(slot: int, a: Vector2, b: Vector2)
## Lancio diretto fuori dal Focus: il giocatore ha premuto il tasto di una
## tecnica, che va lanciata subito verso il cursore. Stessi punti di sopra.
signal technique_cast_requested(slot: int, a: Vector2, b: Vector2)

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
var _weak_count: int = 0
var _resist_count: int = 0
var _reaction_count: int = 0
var _mesh: ImmediateMesh = ImmediateMesh.new()
# L'ultima area calcolata per la tecnica scelta: è quella che il clic conferma.
var _aim_ready: bool = false
var _aim_a: Vector2 = Vector2.ZERO
var _aim_b: Vector2 = Vector2.ZERO
# Aree delle tecniche in coda (slot -> [a, b]) e di quelle appena partite
# (ogni voce: [slot, a, b, secondi rimasti]).
var _queued: Dictionary = {}
var _flashes: Array = []
var _focus_active: bool = false


func _ready() -> void:
	_shapes.mesh = _mesh
	_count_label.visible = false
	_mouse_position = get_viewport().get_mouse_position()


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
		return
	# Lancio diretto: solo a Focus chiuso, tasti da 1 in su nell'ordine delle caselle.
	if _focus_active:
		return
	for slot: int in _techniques.size():
		if event.is_action_pressed(StringName("technique_%d" % (slot + 1))):
			var target: Array = _target_for(slot)
			technique_cast_requested.emit(slot, target[0], target[1])
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	_draw_queued_and_flashes(delta)
	if _chosen == -1:
		return
	var technique: TechniqueData = _techniques[_chosen]
	var monster: Vector2 = _monster_positions[_owner_slots[_chosen]]
	var target: Array = _target_for(_chosen)
	var a: Vector2 = target[0]
	var b: Vector2 = target[1]
	var color: Color = technique.type.color
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			GroundShapes.dashed_ring(_mesh, monster, technique.attack_range, RANGE_COLOR, RANGE_DASHES)
			GroundShapes.circle(_mesh, a, technique.radius, color, FILL_ALPHA, OUTLINE_ALPHA)
			_set_area(true, technique.shape, a, b, technique.radius, a)
		TechniqueData.Shape.LINE:
			GroundShapes.dashed_ring(_mesh, monster, technique.attack_range, RANGE_COLOR, RANGE_DASHES)
			GroundShapes.strip(_mesh, a, b, technique.width, color, FILL_ALPHA, OUTLINE_ALPHA)
			_set_area(true, technique.shape, a, b, technique.width, (a + b) * 0.5)
		TechniqueData.Shape.CONE:
			GroundShapes.dashed_ring(_mesh, monster, technique.attack_range, RANGE_COLOR, RANGE_DASHES)
			GroundShapes.sector(_mesh, a, (b - a).normalized(), technique.attack_range, technique.angle_degrees, color, FILL_ALPHA, OUTLINE_ALPHA)
			_set_area(true, technique.shape, a, b, technique.angle_degrees, a.lerp(b, 0.6))
		_:
			_set_area(false, technique.shape, a, b, 0.0, monster)
	_aim_ready = true
	_update_count_label()


# Dove colpirebbe adesso una tecnica, con il cursore dov'è: [a, b].
# CIRCLE: a = b = centro, dentro la gittata. LINE e CONE: a = mostro, b = punto
# alla gittata verso il cursore. Senza mira: a = b = mostro.
func _target_for(slot: int) -> Array:
	var technique: TechniqueData = _techniques[slot]
	var monster: Vector2 = _monster_positions[_owner_slots[slot]]
	var cursor: Vector2 = _cursor_on_ground()
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = monster + (cursor - monster).limit_length(technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = cursor - monster
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			return [monster, monster + direction * technique.attack_range]
	return [monster, monster]


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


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
func on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2, _from_queue: bool) -> void:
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
		aim_area_changed.emit(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0, null)


## Da collegare al segnale aim_preview_count_changed dell'orda.
func on_aim_preview_count_changed(count: int, weak_count: int, resist_count: int, reaction_count: int) -> void:
	_resist_count = resist_count
	_reaction_count = reaction_count
	_enemy_count = count
	_weak_count = weak_count


func _set_area(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, label_at: Vector2) -> void:
	_area_active = active
	_area_center = label_at
	_aim_a = a
	_aim_b = b
	aim_area_changed.emit(active, shape, a, b, size, _techniques[_chosen].type if _chosen != -1 else null)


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
			GroundShapes.circle(_mesh, a, technique.radius, technique.type.color, FILL_ALPHA * strength, OUTLINE_ALPHA * strength)
		TechniqueData.Shape.LINE:
			GroundShapes.strip(_mesh, a, b, technique.width, technique.type.color, FILL_ALPHA * strength, OUTLINE_ALPHA * strength)
		TechniqueData.Shape.CONE:
			GroundShapes.sector(_mesh, a, (b - a).normalized(), a.distance_to(b), technique.angle_degrees, technique.type.color, FILL_ALPHA * strength, OUTLINE_ALPHA * strength)


# Il conteggio sta sullo schermo, appena sopra l'area.
func _update_count_label() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _area_active or camera == null:
		_count_label.visible = false
		return
	_count_label.visible = true
	_count_label.text = "%d colpiti · %d a terra · %d %s" % [_enemy_count, _weak_count, _reaction_count, "reazione" if _reaction_count == 1 else "reazioni"]
	if _resist_count > 0:
		_count_label.text += " · %d %s" % [_resist_count, "resiste" if _resist_count == 1 else "resistono"]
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

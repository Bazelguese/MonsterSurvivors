class_name RelicModel
extends Node3D
## Un cimelio in 3D (tools/relic_model.py li sforna in art/relics/): lo veste con la luce del
## domatore e lo fa girare piano su sé stesso, sospeso. Va col tempo del gioco
## (on_sim_speed_changed); nella schermata della scelta il tempo è quello vero.
## Numeri: data/config/relic_model.tres.

const DEFAULT_CONFIG: RelicModelConfig = preload("res://data/config/relic_model.tres")

@export var config: RelicModelConfig = DEFAULT_CONFIG
## Quanto sta sopra il terreno, per la sua ombra (0 = senza ombra).
@export var raised: float = 0.0
## Il rilievo su cui cade la sua ombra (vuoto = piatto).
@export var terrain: TerrainData

var _model: Node3D
var _mesh: MeshInstance3D
var _seconds: float = 0.0
var _sim_speed: float = 1.0


## Mette questo cimelio e lo fa entrare girando. Falso se non ha ancora un modello.
func wear(relic: RelicData) -> bool:
	if _model != null:
		remove_child(_model)
		_model.queue_free()
		_model = null
		_mesh = null
	_seconds = 0.0
	if relic == null or relic.model == null:
		return false
	_model = relic.model.instantiate() as Node3D
	add_child(_model)
	_mesh = _model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body: ShaderMaterial = ShaderMaterial.new()
	body.shader = config.body_shader
	body.set_shader_parameter(&"cloth", relic.cloth)
	config.light.light_up(body)
	if raised > 0.0:
		body.next_pass = _shadow()
	_mesh.material_override = body
	_place()
	return true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Una tinta che lo spegne (l'alfa dice quanta; trasparente = com'è).
func dim(tint: Color) -> void:
	if _mesh != null:
		(_mesh.material_override as ShaderMaterial).set_shader_parameter(&"tint", tint)


## Per le foto e le prove: fermo a questo punto del suo giro.
func hold(degrees: float) -> void:
	set_process(false)
	if _model != null:
		_model.position = Vector3.ZERO
		_model.rotation_degrees.y = degrees


## Da dove lo si appende: la sua cima, se sta in mezzo; se no (una sedia, una sella) due punti, la
## cima e quello più lontano da lei fra i punti alti.
func hooks() -> PackedVector3Array:
	var points: PackedVector3Array = _mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box: AABB = bounds()
	var most: float = maxf(box.size.y, maxf(box.size.x, box.size.z))
	var first: Vector3 = Vector3(0.0, -INF, 0.0)
	for point: Vector3 in points:
		if point.y > first.y:
			first = point
	var aside: Callable = func(from: Vector3, to: Vector3) -> float: return Vector2(from.x - to.x, from.z - to.z).length()
	if aside.call(first, box.get_center()) < most * 0.2:
		return PackedVector3Array([first])
	var second: Vector3 = first
	for point: Vector3 in points:
		if point.y >= box.end.y - most * 0.4 and aside.call(point, first) > aside.call(second, first):
			second = point
	return PackedVector3Array([first, second])


func bounds() -> AABB:
	return _mesh.mesh.get_aabb()


func triangles() -> int:
	var count: int = 0
	for surface: int in _mesh.mesh.get_surface_count():
		count += (_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Com'è girato adesso (gradi).
func turned() -> float:
	return _model.rotation_degrees.y if _model != null else 0.0


func _process(delta: float) -> void:
	if _model == null:
		return
	_seconds += delta * _sim_speed
	_place()


func _place() -> void:
	# Entra girando in fretta, poi rallenta fino al suo passo.
	var left: float = 0.0
	if config.enter_seconds > 0.0:
		left = pow(1.0 - minf(_seconds / config.enter_seconds, 1.0), 3.0)
	_model.rotation_degrees.y = config.start_degrees + config.turn_degrees_per_second * _seconds - config.enter_degrees * left
	_model.position.y = config.bob * sin(TAU * _seconds / config.bob_seconds)


func _shadow() -> ShaderMaterial:
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = config.shadow_shader
	shadow.render_priority = -1
	shadow.set_shader_parameter(&"shadow_reach", config.shade.shadow_reach)
	shadow.set_shader_parameter(&"shadow_color", config.shade.shadow_color)
	shadow.set_shader_parameter(&"raised", raised)
	TerrainData.teach(terrain, shadow)
	return shadow

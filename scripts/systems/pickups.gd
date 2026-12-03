class_name Pickups
extends Node3D
## Sistema Oggetti a terra: gli oggetti lasciati dall'orda che il domatore
## raccoglie passandoci sopra (oggi i frammenti di cristallo per l'evoluzione
## della talpa). Sono pochi: un nodo per oggetto, un cristallo che galleggia
## e gira, con un cerchio chiaro a terra.
##
## Non decide quando cadono: lo chiede l'evoluzione (item_drop_requested), che
## sa a chi servono. Ogni oggetto ricorda il mostro a cui serve.

## Il domatore ha raccolto un oggetto che serve al mostro monster.
signal item_collected(monster: int)
## Gli oggetti a terra: dove sono (x = X, y = Z) e a chi servono. Parte a ogni
## oggetto che cade, viene raccolto o sparisce.
signal items_changed(positions: PackedVector2Array, monsters: PackedInt32Array)

@export var config: PickupsConfig

var _nodes: Array[Node3D] = []
var _crystals: Array[MeshInstance3D] = []
var _positions: PackedVector2Array = PackedVector2Array()
var _owners: PackedInt32Array = PackedInt32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()  # a che punto del su e giù è (0-1)
var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _crystal_mesh: ArrayMesh
var _ring_mesh: CylinderMesh
var _ring_material: StandardMaterial3D


func _ready() -> void:
	_crystal_mesh = _build_crystal_mesh(config.item_size)
	_ring_mesh = CylinderMesh.new()
	_ring_mesh.top_radius = config.ground_ring_radius
	_ring_mesh.bottom_radius = config.ground_ring_radius
	_ring_mesh.height = 0.02
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = Color(1.0, 1.0, 1.0, 0.35)


func _process(delta: float) -> void:
	if _nodes.is_empty():
		return
	var sim_delta: float = delta * _sim_speed
	var removed: bool = false
	var k: int = 0
	while k < _nodes.size():
		# Raccolto: il domatore ci è passato sopra (non a gioco fermo).
		if _sim_speed > 0.0 and _positions[k].distance_to(_tamer_pos) <= config.pickup_radius:
			var monster: int = _owners[k]
			_remove(k)
			removed = true
			item_collected.emit(monster)
			continue
		_phase[k] = fmod(_phase[k] + sim_delta / maxf(config.bob_seconds, 0.01), 1.0)
		var crystal: MeshInstance3D = _crystals[k]
		crystal.position.y = config.hover_height + sin(_phase[k] * TAU) * config.bob_height
		crystal.rotation.y += deg_to_rad(config.spin_degrees_per_second) * sim_delta
		k += 1
	if removed:
		_emit_items()


## Da collegare al segnale item_drop_requested dell'evoluzione: un oggetto
## cade a terra dov'era il nemico (x = X, y = Z).
func on_item_drop_requested(position: Vector2, monster: int, color: Color) -> void:
	if config.max_items > 0 and _nodes.size() >= config.max_items:
		_remove(0)
	var node: Node3D = Node3D.new()
	node.position = Vector3(position.x, 0.0, position.y)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = _ring_material
	ring.position.y = 0.02
	node.add_child(ring)
	var crystal: MeshInstance3D = MeshInstance3D.new()
	crystal.mesh = _crystal_mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	material.roughness = 0.2
	material.metallic_specular = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	crystal.material_override = material
	crystal.position.y = config.hover_height
	node.add_child(crystal)
	add_child(node)
	_nodes.append(node)
	_crystals.append(crystal)
	_positions.append(position)
	_owners.append(monster)
	_phase.append(randf())
	_emit_items()


## Da collegare al segnale items_cleared dell'evoluzione: gli oggetti del
## mostro monster non servono più e spariscono.
func on_items_cleared(monster: int) -> void:
	var k: int = 0
	var removed: bool = false
	while k < _nodes.size():
		if _owners[k] == monster:
			_remove(k)
			removed = true
		else:
			k += 1
	if removed:
		_emit_items()


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func _remove(k: int) -> void:
	_nodes[k].queue_free()
	_nodes.remove_at(k)
	_crystals.remove_at(k)
	_positions.remove_at(k)
	_owners.remove_at(k)
	_phase.remove_at(k)


func _emit_items() -> void:
	items_changed.emit(_positions, _owners)


# Un cristallo a otto facce (due piramidi unite per la base), alto size, con
# le facce piatte: si legge bene anche piccolo.
static func _build_crystal_mesh(size: float) -> ArrayMesh:
	var half: float = size * 0.5
	var width: float = size * 0.3
	var top: Vector3 = Vector3(0.0, half, 0.0)
	var bottom: Vector3 = Vector3(0.0, -half, 0.0)
	var ring: Array[Vector3] = [Vector3(width, 0.0, 0.0), Vector3(0.0, 0.0, width), Vector3(-width, 0.0, 0.0), Vector3(0.0, 0.0, -width)]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in 4:
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % 4]
		# Le facce guardano in fuori (ordine orario visto da fuori, come vuole Godot).
		tool.add_vertex(top)
		tool.add_vertex(b)
		tool.add_vertex(a)
		tool.add_vertex(bottom)
		tool.add_vertex(a)
		tool.add_vertex(b)
	tool.generate_normals()
	return tool.commit()

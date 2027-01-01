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
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La mappa: oggetti e fiori vanno su un punto libero (vuoto = dove capita, come sempre).
@export var map_shape: MapShape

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
	_update_flowers(delta * _sim_speed)  # Passo M33b: Fioritura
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
## cade a terra dov'era il nemico (x = X, y = Z), o nel punto libero più vicino.
func on_item_drop_requested(position: Vector2, monster: int, color: Color) -> void:
	position = _free_spot(position)
	if config.max_items > 0 and _nodes.size() >= config.max_items:
		_remove(0)
	var node: Node3D = Node3D.new()
	node.position = TerrainData.ground(terrain, position)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = _ring_material
	# L'anello si posa sul pendio, il cristallo resta dritto.
	ring.basis = TerrainData.lean(terrain, position)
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


## Da collegare al segnale loot_carried della squadra (Daylight Robbery): quello che c'è a terra lungo la strada, largo
## width, arriva al domatore.
func on_loot_carried(from: Vector2, to: Vector2, width: float) -> void:
	for k: int in _positions.size():
		if _on_the_way(_positions[k], from, to, width):
			_positions[k] = _tamer_pos
	for flower: Array in _flowers:
		if _on_the_way(flower[1], from, to, width):
			flower[1] = _tamer_pos


func _on_the_way(at: Vector2, from: Vector2, to: Vector2, width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) <= width * 0.5 + config.pickup_radius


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


# Dove il domatore può arrivare a prenderlo: il punto libero più vicino della
# mappa (senza mappa, il punto stesso).
func _free_spot(at: Vector2) -> Vector2:
	return map_shape.nearest_free(at, false) if map_shape != null else at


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


# --- Passo M33b: i fiori della Fioritura -----------------------------------------

## Fioritura (Acqua + Natura): il domatore è passato sopra un fiore e
## raccoglie amount di Focus (TimeSystem.on_focus_granted).
signal focus_flower_collected(amount: float)

# I fiori a terra, uno per voce: [nodo, dove (x = X, y = Z), Focus che dà,
# secondi di gioco che restano].
var _flowers: Array = []
var _flower_mesh: ArrayMesh
var _flower_heart_mesh: ArrayMesh


## Da collegare al segnale reactions_triggered dell'orda: con la Fioritura
## spuntano fiori a terra attorno a chi ha reagito (al centro del gruppo, su
## una spirale larga flower_spread). Oltre il massimo sparisce il più vecchio.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if reaction.flower_count <= 0 or reaction.flower_seconds <= 0.0 or positions.is_empty():
		return
	var center: Vector2 = Vector2.ZERO
	for point: Vector2 in positions:
		center += point
	center /= positions.size()
	for k: int in reaction.flower_count:
		# Il primo al centro, gli altri su una spirale (angolo d'oro) fino al bordo.
		var spot: Vector2 = center
		if reaction.flower_count > 1:
			spot += Vector2.from_angle(2.39996323 * k) * reaction.flower_spread * sqrt(float(k) / (reaction.flower_count - 1))
		_add_flower(spot, reaction.element_a.color.lightened(0.35), reaction.element_b.color, reaction.flower_focus, reaction.flower_seconds)


## Dove sono i fiori a terra (per le prove: lettura sola).
func flower_positions() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for flower: Array in _flowers:
		points.append(flower[1])
	return points


## Un fiore che dà Focus fuori dalla Fioritura (la brughiera, dove è in fiore).
func on_flower_wanted(spot: Vector2, focus: float, seconds: float, petals: Color, heart: Color) -> void:
	_add_flower(spot, petals, heart, focus, seconds)


func _add_flower(spot: Vector2, petal_color: Color, heart_color: Color, focus: float, seconds: float) -> void:
	spot = _free_spot(spot)
	if config.max_flowers > 0 and _flowers.size() >= config.max_flowers:
		_remove_flower(0)
	if _flower_mesh == null:
		_flower_mesh = _build_flower_mesh(config.flower_size, false)
		_flower_heart_mesh = _build_flower_mesh(config.flower_size, true)
	var node: Node3D = Node3D.new()
	node.position = TerrainData.ground(terrain, spot)
	node.basis = TerrainData.lean(terrain, spot) * Basis(Vector3.UP, randf() * TAU)
	var petals: MeshInstance3D = MeshInstance3D.new()
	petals.mesh = _flower_mesh
	petals.material_override = _flower_material(petal_color)
	petals.position.y = 0.04
	node.add_child(petals)
	var heart: MeshInstance3D = MeshInstance3D.new()
	heart.mesh = _flower_heart_mesh
	heart.material_override = _flower_material(heart_color)
	heart.position.y = 0.05
	node.add_child(heart)
	add_child(node)
	_flowers.append([node, spot, focus, seconds])


# I fiori: raccolti dal domatore che ci passa sopra (non a gioco fermo),
# appassiti col tempo di gioco; intanto girano piano.
func _update_flowers(sim_delta: float) -> void:
	var k: int = 0
	while k < _flowers.size():
		var flower: Array = _flowers[k]
		if _sim_speed > 0.0 and (flower[1] as Vector2).distance_to(_tamer_pos) <= config.pickup_radius:
			var amount: float = flower[2]
			_remove_flower(k)
			focus_flower_collected.emit(amount)
			continue
		flower[3] = float(flower[3]) - sim_delta
		if float(flower[3]) <= 0.0:
			_remove_flower(k)
			continue
		(flower[0] as Node3D).rotate_object_local(Vector3.UP, deg_to_rad(config.flower_spin_degrees_per_second) * sim_delta)
		k += 1


func _remove_flower(k: int) -> void:
	(_flowers[k][0] as Node3D).queue_free()
	_flowers.remove_at(k)


static func _flower_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


# Un fiore steso a terra: cinque petali a punta attorno al centro (heart =
# false), oppure il cuore, un pentagono piccolo (heart = true). Facce piatte
# verso l'alto, si leggono bene dalla camera inclinata.
static func _build_flower_mesh(size: float, heart: bool) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var reach: float = size * 0.5
	for k: int in 5:
		var angle: float = TAU * k / 5.0
		if heart:
			var a: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * reach * 0.3
			var b: Vector3 = Vector3(cos(angle + TAU / 5.0), 0.0, sin(angle + TAU / 5.0)) * reach * 0.3
			tool.add_vertex(Vector3.ZERO)
			tool.add_vertex(b)
			tool.add_vertex(a)
			continue
		var tip: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * reach
		var left: Vector3 = Vector3(cos(angle - 0.45), 0.0, sin(angle - 0.45)) * reach * 0.55
		var right: Vector3 = Vector3(cos(angle + 0.45), 0.0, sin(angle + 0.45)) * reach * 0.55
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(right)
		tool.add_vertex(left)
		tool.add_vertex(left)
		tool.add_vertex(right)
		tool.add_vertex(tip)
	tool.generate_normals()
	return tool.commit()


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active

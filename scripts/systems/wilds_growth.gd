class_name WildsGrowth
extends Node3D
## Quello che cresce sulla Terra intatta (passo T1). Le piante basse sono gli stessi riquadri ripetuti attorno
## al domatore: che pianta è lo decide lo shader dalla terra su cui cade. Gli alberi stanno dove li ha messi il
## forno (WildsLandData): interi vicino, semplici lontano, divisi in riquadri perché si disegnino solo quelli
## che si vedono. Numeri in data/config/wilds.tres.

const TREES: String = "res://art/wilds/%s.obj"
## I riquadri degli alberi lontani sono grandi tante volte quelli vicini.
const FAR_TILES: int = 3
const TALLEST: float = 26.0
## Di notte il cespuglio è fatto di rami.
const NIGHT_BUSH: String = "bramble"
const NIGHT_TREES: Array[StringName] = [&"wood_leaf", &"wood_leaf_high", &"bark_dark", &"bark_light", &"stone_low", &"stone_mid", &"stone_high", &"cap"]
const NIGHT_PLANTS: Array[StringName] = [&"bell", &"foxglove", &"cap"]

@export var config: WildsConfig
@export var terrain: TerrainData
@export var data: WildsLandData
@export var plant_material: ShaderMaterial
@export var tree_material: ShaderMaterial
## La notte del Bosco: più piante, cespugli di rami e le cose a terra (tronchi caduti, ceppi, sassi, funghi).
@export var is_night: bool = false

var _plants: Array[MultiMeshInstance3D] = []
var _cells: PackedVector2Array = PackedVector2Array()
# I riquadri di alberi interi, col loro centro: accesi solo vicino alla telecamera.
var _near: Array[MultiMeshInstance3D] = []
var _near_at: PackedVector2Array = PackedVector2Array()
var _near_material: ShaderMaterial
var _far_material: ShaderMaterial
# Le cose a terra: come gli alberi vicini, ma non si aprono mai per far vedere il campo.
var _thing_material: ShaderMaterial
var _clock: float = 0.0
var _walker: Vector2 = Vector2.INF
var _tilt: float = 45.0
var _turn: float = 0.0
var _sim_speed: float = 1.0


# I materiali prima di tutto: chi sta prima nella scena li usa già nel suo _ready.
func _enter_tree() -> void:
	if _near_material != null:
		return
	plant_material = plant_material.duplicate() as ShaderMaterial
	_near_material = tree_material.duplicate() as ShaderMaterial
	_near_material.set_shader_parameter(&"swap_at", config.tree_swap)
	_far_material = tree_material.duplicate() as ShaderMaterial
	_far_material.set_shader_parameter(&"swap_at", -config.tree_swap)
	_thing_material = _near_material.duplicate() as ShaderMaterial
	plant_material.set_shader_parameter(&"reach", config.plant_reach)
	for material: ShaderMaterial in _materials():
		WildsLand.teach(material, config, terrain)


func _ready() -> void:
	_build_plants()
	_build_trees()
	if is_night:
		_build_things()


func _materials() -> Array[ShaderMaterial]:
	return [plant_material, _near_material, _far_material, _thing_material]


func on_tamer_position_changed(at: Vector3) -> void:
	_walker = Vector2(at.x, at.z)
	plant_material.set_shader_parameter(&"walker", _walker)
	for material: ShaderMaterial in [_near_material, _far_material, _thing_material]:
		material.set_shader_parameter(&"walker_at", at + Vector3.UP * 0.9)
	_move_plants()


func on_air_changed(woods: float) -> void:
	for material: ShaderMaterial in _materials():
		material.set_shader_parameter(&"in_woods", woods)


## Davanti a chi si guarda in una scena (dal segnale grass_parted) le piante si abbassano e i tronchi si aprono.
func on_grass_parted(at: Vector3, way: Vector2, radius: float, amount: float) -> void:
	plant_material.set_shader_parameter(&"parted", Vector4(at.x, at.z, radius, amount))
	plant_material.set_shader_parameter(&"parted_way", way)
	for material: ShaderMaterial in [_near_material, _far_material, _thing_material]:
		material.set_shader_parameter(&"parted_at", at)
		material.set_shader_parameter(&"parted_wide", radius * 0.75 * amount)


## Chi si ammala con la terra: piante e alberi.
func sick_materials() -> Array[ShaderMaterial]:
	return _materials()


## Da ZonesWood: quanto si aprono le chiome fra la telecamera e il campo (zero = mai).
func open_around(opening: Vector2) -> void:
	for material: ShaderMaterial in [_near_material, _far_material]:
		material.set_shader_parameter(&"opening", opening)


## Da ZonesWood: la luce di adesso.
func light(look: WildsHourData) -> void:
	for material: ShaderMaterial in _materials():
		WildsLand.shine(material, look)
	if not is_night:
		return
	for material: ShaderMaterial in [_near_material, _far_material, _thing_material]:
		WildsLand.enchant(material, look, NIGHT_TREES)
	WildsLand.enchant(plant_material, look, NIGHT_PLANTS)
	plant_material.set_shader_parameter(&"wood_low", look.plant_low)
	plant_material.set_shader_parameter(&"wood_high", look.plant_high)


## Da collegare al segnale sim_speed_changed del Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_tell_view()


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_tell_view()


## Quanti riquadri di alberi interi sono accesi adesso (per le prove).
func lit_tiles() -> int:
	return _near.filter(func(tile: MultiMeshInstance3D) -> bool: return tile.visible).size()


func _tell_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	plant_material.set_shader_parameter(&"cam_right", view.x)
	plant_material.set_shader_parameter(&"cam_up", view.y)


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for material: ShaderMaterial in _materials():
		material.set_shader_parameter(&"clock", _clock)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector2 = Vector2(camera.global_position.x, camera.global_position.z)
	var reach: float = config.tree_swap + config.tree_tile * 0.75 + 14.0
	for k: int in _near.size():
		_near[k].visible = _near_at[k].distance_to(eye) < reach


# --- Piante basse ----------------------------------------------------------------------------

func _build_plants() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 77
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = config.night_plants if is_night else config.plants_per_tile
	for k: int in many.instance_count:
		var at: Vector2 = (Vector2(dice.randf(), dice.randf()) - Vector2.ONE * 0.5) * config.plant_tile
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)))
		many.set_instance_custom_data(k, Color(dice.randf(), dice.randf_range(config.plant_size.x, config.plant_size.y), float(dice.randi() % 2), dice.randf()))
	var span: int = ceili(config.plant_reach / config.plant_tile)
	for j: int in range(-span, span + 1):
		for i: int in range(-span, span + 1):
			# Negli angoli non arriva nessuno sguardo utile.
			if Vector2(i, j).length() > span + 0.6:
				continue
			var tile: MultiMeshInstance3D = MultiMeshInstance3D.new()
			tile.multimesh = many
			tile.material_override = plant_material
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tile.custom_aabb = AABB(Vector3(-0.6, -0.2, -0.6) * config.plant_tile + Vector3.DOWN * 100.0, Vector3(config.plant_tile * 1.2, 260.0, config.plant_tile * 1.2))
			add_child(tile)
			_plants.append(tile)
			_cells.append(Vector2(i, j))


func _move_plants() -> void:
	var here: Vector2 = (_walker / config.plant_tile).round()
	for k: int in _plants.size():
		var at: Vector2 = (here + _cells[k]) * config.plant_tile
		_plants[k].position = Vector3(at.x, 0.0, at.y)


# --- Alberi ----------------------------------------------------------------------------------

func _build_trees() -> void:
	var near: Dictionary[Vector3i, PackedInt32Array] = {}
	var far: Dictionary[Vector3i, PackedInt32Array] = {}
	for k: int in data.tree_count():
		var at: int = k * WildsLandData.TREE
		var kind: int = roundi(data.trees[at + 5])
		var cell: Vector2i = Vector2i((Vector2(data.trees[at], data.trees[at + 2]) / config.tree_tile).floor())
		_drop(near, Vector3i(cell.x, cell.y, kind), at)
		_drop(far, Vector3i(floori(float(cell.x) / FAR_TILES), floori(float(cell.y) / FAR_TILES), kind), at)
	for key: Vector3i in near:
		var kind: String = NIGHT_BUSH if is_night and key.z == WildsLandData.BUSH else WildsLandData.KINDS[key.z]
		_near.append(_plant(near[key], load(TREES % kind) as Mesh, _near_material))
		_near_at.append((Vector2(key.x, key.y) + Vector2.ONE * 0.5) * config.tree_tile)
	for key: Vector3i in far:
		_plant(far[key], load(TREES % (WildsLandData.KINDS[key.z] + "_far")) as Mesh, _far_material)


# Le cose a terra del Bosco: i loro numeri hanno un posto in meno di quelli degli alberi.
func _build_things() -> void:
	var tiles: Dictionary[Vector3i, Array] = {}
	for k: int in data.thing_count():
		var at: int = k * WildsLandData.THING
		var place: Vector3 = Vector3(data.things[at], data.things[at + 1] - 0.05, data.things[at + 2])
		var cell: Vector2i = Vector2i((Vector2(place.x, place.z) / config.tree_tile).floor())
		var kind: int = roundi(data.things[at + 5])
		var turned: Basis = Basis(Vector3.UP, deg_to_rad(data.things[at + 4])).scaled(Vector3.ONE * data.things[at + 3])
		# Il legno brucia e si infesta come gli alberi del Bosco (2); pietra e funghi no.
		var own: Color = Color(data.things[at + 6], 2.0 if kind < 2 else 0.0, 0.0, 0.0)
		tiles.get_or_add(Vector3i(cell.x, cell.y, kind), []).append([Transform3D(turned, place), own])
	for key: Vector3i in tiles:
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = load(TREES % WildsLandData.THINGS[key.z]) as Mesh
		many.instance_count = tiles[key].size()
		for k: int in tiles[key].size():
			many.set_instance_transform(k, tiles[key][k][0])
			many.set_instance_color(k, Color.WHITE)
			many.set_instance_custom_data(k, tiles[key][k][1])
		_near.append(_show(many, _thing_material))
		_near_at.append((Vector2(key.x, key.y) + Vector2.ONE * 0.5) * config.tree_tile)


static func _drop(into: Dictionary[Vector3i, PackedInt32Array], key: Vector3i, at: int) -> void:
	var list: PackedInt32Array = into.get(key, PackedInt32Array())
	list.append(at)
	into[key] = list


func _plant(list: PackedInt32Array, mesh: Mesh, material: ShaderMaterial) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	# Senza i colori suoi il motore, qui, perde quelli del modello.
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = list.size()
	for k: int in list.size():
		var at: int = list[k]
		var turned: Basis = Basis(Vector3.UP, deg_to_rad(data.trees[at + 4])).scaled(Vector3.ONE * data.trees[at + 3])
		many.set_instance_transform(k, Transform3D(turned, Vector3(data.trees[at], data.trees[at + 1], data.trees[at + 2])))
		many.set_instance_color(k, Color.WHITE)
		many.set_instance_custom_data(k, Color(data.trees[at + 6], data.trees[at + 7], 0.0, 0.0))
	return _show(many, material)


func _show(many: MultiMesh, material: ShaderMaterial) -> MultiMeshInstance3D:
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view

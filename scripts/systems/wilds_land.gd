class_name WildsLand
extends Node3D
## La terra della prova "Terra intatta" (passo T1): il terreno ad anelli attorno a chi guarda (fitto vicino,
## rado lontano), il mare e il fiume, il cielo, e le cose che si vedono da lontano: Albero padre, Dente nero,
## Grande arco, cascata, frane e falò. Le quote e le tabelle le sforna tools/wilds_bake.py; i materiali sono in
## data/wilds/, i numeri in data/config/wilds.tres. Le piante e gli alberi li fa WildsGrowth.

const GROUND: Texture2D = preload("res://art/wilds/ground.png")
const LANDS: Texture2D = preload("res://art/wilds/lands.png")
const LIGHT: Texture2D = preload("res://art/wilds/light.png")
const NORMAL: Texture2D = preload("res://art/wilds/normal.png")
const FATHER: Mesh = preload("res://art/wilds/father.obj")
const TOOTH: Mesh = preload("res://art/wilds/tooth.obj")
const ARCH: Mesh = preload("res://art/wilds/arch.obj")
const OUTCROP: Mesh = preload("res://art/wilds/outcrop.obj")
const BOULDERS: Array[Mesh] = [preload("res://art/wilds/boulder_0.obj"), preload("res://art/wilds/boulder_1.obj"), preload("res://art/wilds/boulder_2.obj")]
const CAMP: CampConfig = preload("res://data/config/camp.tres")
## Fra che quote può stare un riquadro di terreno (per non farlo sparire ai bordi dello schermo).
const DEEPEST: float = -150.0
const TALLEST: float = 340.0
const FIRE_STONES: int = 8

@export var config: WildsConfig
@export var terrain: TerrainData
@export var data: WildsLandData
@export var ground_material: ShaderMaterial
@export var water_material: ShaderMaterial
@export var fall_material: ShaderMaterial
@export var sky_material: ShaderMaterial
@export var tree_material: ShaderMaterial
## Pietra grigia col muschio, pietra del canyon a strati, pietra nera.
@export var grey_material: ShaderMaterial
@export var red_material: ShaderMaterial
@export var black_material: ShaderMaterial

var _rings: Node3D
var _ground: Array[ShaderMaterial] = []
var _sea: MeshInstance3D
var _sky: MeshInstance3D
var _materials: Array[ShaderMaterial] = []
var _fires: Array[CampFire] = []
var _clock: float = 0.0
var _turn: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	# Con la notte cambiano: copie, se no resterebbero così anche nelle altre scene.
	for name_: StringName in [&"sky_material", &"tree_material", &"water_material", &"fall_material", &"grey_material", &"red_material", &"black_material"]:
		set(name_, (get(name_) as ShaderMaterial).duplicate())
	_materials = [water_material, fall_material, tree_material, grey_material, red_material, black_material]
	_build_rings()
	_build_water()
	_build_sky()
	_build_landmarks()
	_build_slides()
	for at: Vector2 in config.fires:
		_build_fire(at)
	for material: ShaderMaterial in _materials:
		teach(material, config, terrain)
	_follow()


## Quello che ogni shader della Terra intatta deve sapere: quote, tabelle, sole e aria.
static func teach(material: ShaderMaterial, numbers: WildsConfig, land: TerrainData) -> void:
	TerrainData.teach(land, material)
	material.set_shader_parameter(&"ground_map", GROUND)
	material.set_shader_parameter(&"lands_map", LANDS)
	material.set_shader_parameter(&"light_map", LIGHT)
	material.set_shader_parameter(&"normal_map", NORMAL)
	material.set_shader_parameter(&"sun_way", numbers.sun_way.normalized())
	for name_: StringName in [&"sun_color", &"shade_color", &"haze_color", &"haze_sun", &"haze_from", &"haze_span", &"haze_most", &"wood_air"]:
		material.set_shader_parameter(name_, numbers.get(name_))


## I colori di un'ora, a tutto quello che ha la luce della Terra intatta.
static func shine(material: ShaderMaterial, look: WildsHourData) -> void:
	for name_: StringName in [&"sun_color", &"shade_color", &"haze_color", &"haze_sun", &"wood_air"]:
		material.set_shader_parameter(name_, look.get(name_))


## La notte del Bosco: quello che cambia con l'ora in ogni shader, e sotto che nome lo legge.
const NIGHT: Array[StringName] = [&"dream", &"mist_color", &"mist_most", &"glow_color", &"moss_low", &"moss_high"]
const NIGHT_GROUND: Array[StringName] = [&"wood_soil", &"wood_low", &"wood_high", &"litter_low", &"litter_high", &"fallen_low", &"fallen_high", &"trail_low", &"trail_high"]


## La notte del Bosco com'è a quest'ora, a uno shader che la sa disegnare.
static func enchant(material: ShaderMaterial, look: WildsHourData, names: Array[StringName] = []) -> void:
	material.set_shader_parameter(&"enchanted", 1)
	for name_: StringName in NIGHT + names:
		material.set_shader_parameter(name_, look.get(name_))


## Da ZonesWood: la luce di adesso.
func light(look: WildsHourData) -> void:
	for material: ShaderMaterial in _materials:
		shine(material, look)
	for material: ShaderMaterial in _ground:
		enchant(material, look, NIGHT_GROUND)
	enchant(tree_material, look, WildsGrowth.NIGHT_TREES)
	for material: ShaderMaterial in [grey_material, red_material, black_material]:
		material.set_shader_parameter(&"mist_color", look.mist_color)
		material.set_shader_parameter(&"mist_most", look.mist_most)
	for material: ShaderMaterial in [grey_material, red_material, black_material, water_material, fall_material]:
		material.set_shader_parameter(&"hour_light", 1.0)
	for name_: StringName in [&"low", &"mid", &"high", &"cloud", &"stars"]:
		sky_material.set_shader_parameter(name_, look.get(StringName("sky_" + name_)))


## Tutti i materiali della terra e di quello che ci sta sopra.
func all_materials() -> Array[ShaderMaterial]:
	return _materials


## Chi si ammala con la terra: gli anelli del terreno e l'Albero padre.
func sick_materials() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = _ground.duplicate()
	all.append(tree_material)
	return all


## Gli anelli del terreno.
func grounds() -> Array[ShaderMaterial]:
	return _ground


## Da collegare al segnale sim_speed_changed del Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(at: Vector3) -> void:
	for material: ShaderMaterial in [tree_material, grey_material, red_material, black_material]:
		material.set_shader_parameter(&"walker_at", at + Vector3.UP * 0.9)


## Da collegare al segnale air_changed della visita: 0 = all'aperto, 1 = nel bosco.
func on_air_changed(woods: float) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"in_woods", woods)


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	for fire: CampFire in _fires:
		fire.face(turn_degrees)


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"clock", _clock)
	for fire: CampFire in _fires:
		fire.advance(delta * _sim_speed)
	_follow()


# Terreno, mare e cielo stanno attorno alla telecamera.
func _follow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	_sky.global_position = eye
	_sea.global_position = Vector3(eye.x, config.sea_level, eye.z)
	var snap: float = config.ring_step * pow(2.0, config.rings)
	var center: Vector2 = (Vector2(eye.x, eye.z) / snap).round() * snap
	if _rings.position != Vector3(center.x, 0.0, center.y) or _clock == 0.0:
		_rings.position = Vector3(center.x, 0.0, center.y)
		for material: ShaderMaterial in _ground:
			material.set_shader_parameter(&"ring_center", center)


func _build_rings() -> void:
	_rings = Node3D.new()
	add_child(_rings)
	var half: int = config.ring_tiles / 2
	for ring: int in config.rings:
		var step: float = config.ring_step * pow(2.0, ring)
		var side: float = step * config.ring_cells
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2.ONE * side
		plane.subdivide_width = config.ring_cells - 1
		plane.subdivide_depth = config.ring_cells - 1
		var material: ShaderMaterial = ground_material.duplicate() as ShaderMaterial
		material.set_shader_parameter(&"step_size", step)
		material.set_shader_parameter(&"half_size", side * half)
		material.set_shader_parameter(&"sea_level", config.sea_level)
		_ground.append(material)
		_materials.append(material)
		for j: int in config.ring_tiles:
			for i: int in config.ring_tiles:
				# In mezzo c'è già l'anello più fitto.
				if ring > 0 and i >= half / 2 and i < half + half / 2 and j >= half / 2 and j < half + half / 2:
					continue
				var tile: MeshInstance3D = _put(plane, material, Vector3((i - half + 0.5) * side, 0.0, (j - half + 0.5) * side), _rings)
				tile.custom_aabb = AABB(Vector3(-side * 0.5, DEEPEST, -side * 0.5), Vector3(side, TALLEST, side))


func _build_water() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * config.farthest * 2.0
	_sea = _put(plane, water_material, Vector3.ZERO)
	for k: int in config.falls.size() / 2:
		var top: Vector3 = config.falls[k * 2]
		var end: Vector3 = config.falls[k * 2 + 1]
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corners: Array[Vector3] = [Vector3(top.x - end.x, top.y, top.z), Vector3(top.x + end.x, top.y, top.z), Vector3(top.x + end.x, end.y, end.z), Vector3(top.x - end.x, end.y, end.z)]
		var uvs: Array[Vector2] = [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
		for q: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(uvs[q])
			tool.add_vertex(corners[q])
		_put(tool.commit(), fall_material, Vector3.ZERO)


func _build_sky() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = config.farthest * 0.95
	ball.height = ball.radius * 2.0
	_sky = _put(ball, sky_material, Vector3.ZERO)


func _build_landmarks() -> void:
	_put(FATHER, tree_material, TerrainData.ground(terrain, config.father_at))
	_put(TOOTH, black_material, TerrainData.ground(terrain, config.tooth_at))
	_put(ARCH, red_material, TerrainData.ground(terrain, config.arch_at)).rotation.y = deg_to_rad(config.arch_turn)
	_put(OUTCROP, grey_material, TerrainData.ground(terrain, config.lookout_at)).rotation.y = deg_to_rad(config.lookout_way)


func _build_slides() -> void:
	var places: Array[Array] = [[], [], []]
	for k: int in data.slide_count():
		var at: int = k * WildsLandData.SLIDE
		var basis_: Basis = Basis(Vector3.UP, deg_to_rad(data.slides[at + 4])).scaled(Vector3.ONE * data.slides[at + 3])
		places[k % 3].append(Transform3D(basis_, Vector3(data.slides[at], data.slides[at + 1], data.slides[at + 2])))
	for k: int in 3:
		if places[k].is_empty():
			continue
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = BOULDERS[k]
		many.instance_count = places[k].size()
		for i: int in places[k].size():
			many.set_instance_transform(i, places[k][i])
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.multimesh = many
		view.material_override = grey_material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)


# Un falò già acceso, col suo cerchio di pietre.
func _build_fire(at: Vector2) -> void:
	var fire: CampFire = CampFire.new()
	add_child(fire)
	fire.build(CAMP)
	fire.position = TerrainData.ground(terrain, at)
	_fires.append(fire)
	for k: int in FIRE_STONES:
		var way: Vector2 = Vector2.from_angle(TAU * k / FIRE_STONES)
		var stone: MeshInstance3D = _put(BOULDERS[k % 3], grey_material, TerrainData.ground(terrain, at + way * 1.15, -0.05))
		stone.scale = Vector3.ONE * (0.24 + 0.06 * (k % 3))
		stone.rotation.y = k * 1.9


func _put(mesh: Mesh, material: ShaderMaterial, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = at
	parent.add_child(view)
	return view

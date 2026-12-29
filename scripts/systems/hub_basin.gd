class_name HubBasin
extends Node3D
## La conca dell'hub: il prato, la roccia, la cascata, il lago che riflette, la cabina, gli alberi e le
## creature che ci vivono. Di giorno e di notte. Modelli in art/hub (tools/hub_basin.gd, hub_pack.gd).

const LAND: ArrayMesh = preload("res://art/hub/conca.res")
const CABIN: ArrayMesh = preload("res://art/hub/cabina.res")
const CABIN_CLOTH: Texture2D = preload("res://art/hub/cabina.webp")
const CABIN_SKIN: Shader = preload("res://shaders/hub_cabin.gdshader")
const WATER: Shader = preload("res://shaders/hub_water.gdshader")
const SKY: Shader = preload("res://shaders/hub_sky.gdshader")
const SOFT: Shader = preload("res://shaders/hub_soft.gdshader")
const CREATURE: Shader = preload("res://shaders/hub_creature.gdshader")
const CABIN_HIGH: float = 0.10
const LAKE_WIDE: float = 34.0
## Le luci della cabina: le due finestre e il neon sopra la porta.
const WINDOWS: PackedVector3Array = [Vector3(1.9, 4.0, 0.25), Vector3(0.6, 3.9, 1.9)]
const NEON: Vector3 = Vector3(-0.15, 2.45, 1.75)
const WINDOW_COLOR: Color = Color(1.0, 0.61, 0.2)
const NEON_COLOR: Color = Color(0.77, 0.94, 0.44)
## Gli sbuffi sotto la cascata.
const SPRAY: int = 7
const SHAFTS: int = 5

var config: HubConfig
var _water: ShaderMaterial
var _fall: ShaderMaterial
var _skin: ShaderMaterial
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _world: Environment
var _lights: Array[OmniLight3D] = []
var _leaves: Array[StandardMaterial3D] = []
var _bodies: Array[RigBody] = []
var _hides: Array[ShaderMaterial] = []
var _sprays: Array[ShaderMaterial] = []
var _shafts: Array[MeshInstance3D] = []


func build(new_config: HubConfig, mirror: Texture2D) -> void:
	config = new_config
	var land: MeshInstance3D = _view(LAND, null)
	for k: int in LAND.get_surface_count():
		if LAND.surface_get_name(k) == "fall":
			_fall = LAND.surface_get_material(k).duplicate() as ShaderMaterial
			land.set_surface_override_material(k, _fall)
	_skin = _made(CABIN_SKIN)
	_skin.set_shader_parameter(&"cloth", CABIN_CLOTH)
	_view(CABIN, _skin).position.y = CABIN_HIGH
	var lake: PlaneMesh = PlaneMesh.new()
	lake.size = Vector2.ONE * LAKE_WIDE
	_water = _made(WATER)
	_water.set_shader_parameter(&"mirror", mirror)
	var water: MeshInstance3D = _view(lake, _water)
	water.layers = HubMirror.NOT_MIRRORED
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky = _made(SKY)
	HubVisit.dome(self, _sky)
	for one: HubTree in config.trees:
		_plant(one)
	for one: HubCreature in config.creatures:
		_settle(one)
	_build_air()
	_build_lights()


## Il giorno o la notte.
func show_mood(mood: HubMood) -> void:
	HubVisit.paint_sky(_sky, mood)
	HubVisit.fill_air(_world, mood)
	_water.set_shader_parameter(&"shine", mood.water)
	_fall.set_shader_parameter(&"shine", mood.fall)
	_skin.set_shader_parameter(&"shine", mood.cabin_shine)
	_skin.set_shader_parameter(&"lift", mood.cabin_lift)
	_sun.look_at_from_position(mood.sun_from, Vector3.ZERO)
	_sun.light_color = mood.sun_color
	_sun.light_energy = mood.sun_energy
	for k: int in _lights.size():
		var power: Vector2 = mood.neon if k == 0 else mood.windows
		_lights[k].light_energy = power.x
		_lights[k].omni_range = power.y
	for leaf: StandardMaterial3D in _leaves:
		leaf.albedo_color = mood.leaves
	for hide_: ShaderMaterial in _hides:
		hide_.set_shader_parameter(&"tint", mood.creatures)
	for puff: ShaderMaterial in _sprays:
		puff.set_shader_parameter(&"tone", Color(0.9, 0.97, 0.92, mood.spray))
	for shaft: MeshInstance3D in _shafts:
		shaft.visible = mood.stars <= 0.0


## Le creature respirano e stanno girate verso chi guarda.
func live(delta: float, eye: Vector3) -> void:
	for body: RigBody in _bodies:
		body.move_on(delta)
		var way: Vector3 = eye - body.global_position
		body.rotation.y = atan2(way.x, way.z)


## Se la telecamera può stare lì: sopra il terreno, dentro la conca, fuori dalla cabina.
func is_open(p: Vector3) -> bool:
	if p.y < maxf(HubGround.height(p.x, p.z), 0.0) + 0.3:
		return false
	var flat: Vector2 = Vector2(p.x, p.z)
	if config.cabin_block.grow(0.35).has_point(flat) and p.y < 7.6:
		return false
	var a: float = atan2(p.z, p.x)
	if absf(wrapf(a - PI / 2.0, -PI, PI)) > config.gap_half * 1.6 and flat.length() > HubGround.wall(a) - 0.4:
		return false
	return true


## Dove arriva chi vuole andare in to: fuori dall'acqua, dalla roccia e dalla cabina.
func kept(from: Vector2, to: Vector2) -> Vector2:
	for goal: Vector2 in [to, Vector2(to.x, from.y), Vector2(from.x, to.y)]:
		if _is_free(goal):
			return goal
	return from


func _is_free(p: Vector2) -> bool:
	var r: float = p.length()
	if config.cabin_block.grow(config.body_radius).has_point(p):
		return false
	if r < config.isle_radius:
		return true
	if absf(p.x) < HubGround.BRIDGE_HALF - 0.12 and p.y > 0.0 and p.y < HubGround.BRIDGE_TO + 0.4:
		return true
	var a: float = atan2(p.y, p.x)
	if r < HubGround.shore(a) + config.shore_room:
		return false
	var most: float = config.gap_reach if absf(wrapf(a - PI / 2.0, -PI, PI)) < config.gap_half else HubGround.wall(a) - config.wall_room
	return r < most


func _build_air() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(5.0, 3.2)
	for k: int in SPRAY:
		var puff: ShaderMaterial = _made(SOFT)
		_sprays.append(puff)
		var view: MeshInstance3D = _view(quad, puff)
		view.position = Vector3(3.4 * sin(k * 2.4), 0.5 + 0.22 * (k % 6), -12.4 + k * 0.2)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k: int in SHAFTS:
		var beam: QuadMesh = QuadMesh.new()
		beam.size = Vector2(1.6 + (k % 3) * 0.7, 17.0)
		var paint: ShaderMaterial = _made(SOFT)
		paint.set_shader_parameter(&"shape", 1)
		paint.set_shader_parameter(&"tone", Color(1.0, 0.93, 0.68, 0.13))
		var view: MeshInstance3D = _view(beam, paint)
		view.transform = Transform3D(Basis(Vector3.BACK, -0.62), Vector3(-7.0 + k * 2.6, 7.5, -7.5 + k * 0.9))
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shafts.append(view)


func _build_lights() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	_sun.shadow_bias = 0.05
	add_child(_sun)
	var air: WorldEnvironment = WorldEnvironment.new()
	_world = Environment.new()
	air.environment = _world
	add_child(air)
	for at: Vector3 in [NEON, WINDOWS[0], WINDOWS[1]]:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = at
		light.light_color = NEON_COLOR if _lights.is_empty() else WINDOW_COLOR
		light.omni_attenuation = 1.2
		add_child(light)
		_lights.append(light)


func _plant(one: HubTree) -> void:
	var tree: Node3D = one.model.instantiate() as Node3D
	tree.position = one.at + (Vector3.UP * HubGround.height(one.at.x, one.at.z) if one.on_ground else Vector3.ZERO)
	tree.scale = Vector3.ONE * one.size
	tree.rotation.y = one.turn
	var leaf: StandardMaterial3D = StandardMaterial3D.new()
	leaf.albedo_texture = one.cloth
	leaf.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	leaf.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_leaves.append(leaf)
	for part: Node in tree.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = leaf
	add_child(tree)


func _settle(one: HubCreature) -> void:
	var rig: RigData = one.monster.rig_at(0)
	if rig == null:
		return
	var skin: ShaderMaterial = _made(CREATURE)
	skin.set_shader_parameter(&"sprite", rig.atlas)
	_hides.append(skin)
	var body: RigBody = RigBody.new()
	add_child(body)
	body.build(rig, skin, null)
	body.mesh_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.scale = Vector3(-one.tall if one.mirrored != rig.flipped else one.tall, one.tall, one.tall)
	body.position = Vector3(one.at.x, HubGround.floor_at(one.at.x, one.at.y) + one.high, one.at.y)
	var stand: StringName = StringName(rig.roles["stand"] as String)
	body.play(stand, 0.0, fposmod(one.at.x * 1.7, body.clip_seconds(stand)))
	_bodies.append(body)


func _made(shader: Shader) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	return paint


func _view(mesh: Mesh, material: Material) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	add_child(view)
	return view

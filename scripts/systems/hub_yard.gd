class_name HubYard
extends Node3D
## Quello che c'è dietro la porta della cabina: il pozzo, la via delle botteghe e i bagni. Diciotto
## modelli (art/hub/dentro_*) con la luce cotta nel tessuto, quattro luci vere, l'acqua che riflette.

const PIECES: PackedStringArray = ["0", "1", "2", "3", "fondo", "aria", "vn", "vw", "vs", "ve", "vf", "va", "bn", "bw", "bs", "be", "bf", "ba"]
## Quelli che si tolgono guardando dalla parte del muro tolto: i muri davanti e i tetti.
const FRONT: PackedStringArray = ["2", "vs", "bs", "va", "ba", "aria"]
## I muri fra un'ala e l'altra, coi varchi.
const BETWEEN: PackedStringArray = ["0", "3", "ve", "bw"]
## Quelli coi buchi (la rete).
const NETS: PackedStringArray = ["aria", "va"]
const SKIN: Shader = preload("res://shaders/hub_yard.gdshader")
const PUDDLE: Shader = preload("res://shaders/hub_puddle.gdshader")
const SKY: Shader = preload("res://shaders/hub_sky.gdshader")
const SOFT: Shader = preload("res://shaders/hub_soft.gdshader")
## Solo la via delle botteghe, per chi non ci cammina (il guardaroba).
const STREET: PackedStringArray = ["vn", "vw", "vs", "ve", "vf", "va"]
## L'acqua: il pozzo, la via, la vasca (posto, larghezza e profondità, 1 = vasca, il pavimento su cui sta).
const WATERS: Array[Array] = [[Vector3(0.0, -0.030, 0.0), Vector2(7.9, 7.9), 0.0, "fondo"], [Vector3(-10.8, -0.045, 1.0), Vector2(12.0, 6.0), 0.0, "vf"], [Vector3(11.5, -0.07, 1.2), Vector2(5.8, 3.1), 1.0, "bf"]]
const STEAM: int = 9

var config: HubConfig
var _pieces: Dictionary[String, MeshInstance3D] = {}
var _lights: Array[OmniLight3D] = []
var _dome: MeshInstance3D
var _lantern: OmniLight3D
var _age: float = 0.0


static func path_of(piece: String, what: String) -> String:
	return "res://art/hub/dentro_%s%s" % [piece, what]


# Il file, già letto in sottofondo se qualcuno l'ha chiesto.
static func _read(piece: String, what: String) -> Resource:
	var path: String = path_of(piece, what)
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return load(path)
	return ResourceLoader.load_threaded_get(path)


## Tutti i file che servono, per leggerli in sottofondo mentre si è fuori.
static func files(only: PackedStringArray = PIECES) -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for piece: String in only:
		for what: String in [".res", ".webp", "_luce.webp"]:
			all.append(path_of(piece, what))
	return all


## only = quali pezzi: con meno di tutti ci sono solo la loro acqua e il loro vapore.
func build(new_config: HubConfig, mirror: Texture2D, only: PackedStringArray = PIECES) -> void:
	config = new_config
	for piece: String in only:
		var skin: ShaderMaterial = ShaderMaterial.new()
		skin.shader = SKIN
		skin.set_shader_parameter(&"cloth", _read(piece, ".webp"))
		skin.set_shader_parameter(&"lume", _read(piece, "_luce.webp"))
		skin.set_shader_parameter(&"holes", NETS.has(piece))
		_pieces[piece] = _view(_read(piece, ".res") as Mesh, skin)
	for spot: Array in WATERS:
		if not only.has(spot[3]):
			continue
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = spot[1]
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = PUDDLE
		paint.set_shader_parameter(&"mirror", mirror)
		paint.set_shader_parameter(&"pool", spot[2])
		var water: MeshInstance3D = _view(plane, paint)
		water.position = spot[0]
		water.layers = HubMirror.NOT_MIRRORED
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for one: HubLight in config.yard_lights:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = one.at
		light.light_color = one.color
		light.light_energy = one.energy
		light.omni_range = one.reach
		light.omni_attenuation = 1.2
		light.shadow_bias = 0.06
		light.shadow_enabled = true
		add_child(light)
		_lights.append(light)
	_lantern = OmniLight3D.new()
	_lantern.light_color = config.lantern.color
	_lantern.light_energy = config.lantern.energy
	_lantern.omni_range = config.lantern.reach
	add_child(_lantern)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	HubVisit.fill_air(air.environment, config.yard_sky)
	add_child(air)
	var sky: ShaderMaterial = ShaderMaterial.new()
	sky.shader = SKY
	HubVisit.paint_sky(sky, config.yard_sky)
	_dome = HubVisit.dome(self, sky)
	for k: int in STEAM if only.has("bf") else 0:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(2.2, 1.1)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = SOFT
		paint.set_shader_parameter(&"tone", Color(0.55, 0.85, 0.66, 0.10))
		var puff: MeshInstance3D = _view(quad, paint)
		puff.position = Vector3(9.0 + k * 0.62, 0.35 + 0.25 * sin(k * 2.0), 1.2 + 0.7 * cos(k * 2.4))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Coi muri davanti e i tetti, o senza.
func open_front(open: bool) -> void:
	for piece: String in FRONT:
		_pieces[piece].visible = not open
	for piece: String in BETWEEN:
		(_pieces[piece].material_override as ShaderMaterial).set_shader_parameter(&"cut", open)
	_dome.visible = not open


## Il fuoco trema, e la lanterna segue chi cammina.
func live(delta: float, tamer: Vector3) -> void:
	_lantern.position = tamer + config.lantern.at
	_age += delta
	for k: int in _lights.size():
		var one: HubLight = config.yard_lights[k]
		if one.flicker > 0.0:
			_lights[k].light_energy = one.energy * (1.0 - one.flicker * (0.5 + 0.3 * sin(_age * 11.0) + 0.2 * sin(_age * 23.7 + 1.0)))


## Se la telecamera vicina può stare lì.
func is_open(p: Vector3) -> bool:
	for solid: AABB in config.camera_solids:
		if solid.has_point(p):
			return false
	if p.y < config.block_high:
		var flat: Vector2 = Vector2(p.x, p.z)
		for block: Rect2 in config.blocks:
			if block.has_point(flat):
				return false
		for one: Vector3 in config.rounds:
			if flat.distance_to(Vector2(one.x, one.y)) < one.z:
				return false
	return config.camera_rooms.any(func(room: AABB) -> bool: return room.has_point(p))


## Dove arriva chi vuole andare in to: scivola lungo muri e cose.
func kept(from: Vector2, to: Vector2) -> Vector2:
	var p: Vector2 = to
	for again: int in 3:
		for block: Rect2 in config.blocks:
			p = _off_block(p, block)
		for one: Vector3 in config.rounds:
			var away: Vector2 = p - Vector2(one.x, one.y)
			var least: float = one.z + config.body_radius
			if away.length() < least:
				p = Vector2(one.x, one.y) + (away.normalized() if away.length() > 0.001 else Vector2.DOWN) * least
	for goal: Vector2 in [p, Vector2(p.x, from.y), Vector2(from.x, p.y)]:
		if is_free(goal):
			return goal
	return from


func is_free(p: Vector2) -> bool:
	if not config.rooms.any(func(room: Rect2) -> bool: return room.has_point(p)):
		return false
	# Un pelo di tolleranza: chi scivola sta proprio sul bordo.
	var near: float = config.body_radius - 0.01
	for block: Rect2 in config.blocks:
		if p.distance_to(p.clamp(block.position, block.end)) < near:
			return false
	for one: Vector3 in config.rounds:
		if p.distance_to(Vector2(one.x, one.y)) < one.z + near:
			return false
	return true


func _off_block(p: Vector2, block: Rect2) -> Vector2:
	var close: Vector2 = p.clamp(block.position, block.end)
	var away: Vector2 = p - close
	if away.length() >= config.body_radius:
		return p
	if away.length() > 0.001:
		return close + away.normalized() * config.body_radius
	# Dentro: si esce dal lato più vicino.
	var outs: Array[Vector2] = [Vector2(block.position.x - config.body_radius, p.y), Vector2(block.end.x + config.body_radius, p.y), Vector2(p.x, block.position.y - config.body_radius), Vector2(p.x, block.end.y + config.body_radius)]
	outs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(p) < b.distance_to(p))
	return outs[0]


func _view(mesh: Mesh, material: Material) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	add_child(view)
	return view

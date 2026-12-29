class_name ZonesAltarView
extends Node3D
## Gli altari dei cimeli da vedere (tools/altar_model.py sforna la pietra in art/relics/): escono
## dalla terra tremando, con una luce fioca sopra finché non si sceglie; poi il cimelio gira lì,
## nella luce del suo colore. Rubato è grigio, dato via lascia la pietra spenta. Vale il tempo del
## gioco. Solo disegno: dove e quando lo dice ZonesAltars.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var model: PackedScene
@export var cloth: Texture2D
@export var light_material: ShaderMaterial
@export var glow_shader: Shader

const GROW_SECONDS: float = 0.7
## Mentre sale: quanto trema, e quante volte al secondo.
const TREMBLE: float = 0.035
const TREMBLE_SPEED: float = 41.0
const GLOW_CUTS: int = 8
const GLOW_LIFT: float = 0.05

class Stone:
	var root: Node3D
	var body: Node3D
	var shadow: ShaderMaterial
	var pillar: MeshInstance3D
	var beam: ShaderMaterial
	var glow: ShaderMaterial
	var relic: RelicModel
	var worn: RelicData
	var strength: float = 0.0
	var shine: float = 0.0
	var tint: Color = Color.WHITE

var _altars: Array[ZonesAltars.Altar] = []
var _stones: Array[Stone] = []
var _clock: float = 0.0
var _sim_speed: float = 1.0


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_altars = altars
	while _stones.size() < _altars.size():
		_stones.append(_build(_altars[_stones.size()]))
	for k: int in _stones.size():
		_dress(_stones[k], _altars[k])


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	for stone: Stone in _stones:
		stone.relic.on_sim_speed_changed(sim_speed)


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for stone: Stone in _stones:
		stone.pillar.layers = 0 if active else 1


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for k: int in _stones.size():
		_move(_stones[k], _altars[k], delta * _sim_speed)


## Per le prove.
func stones() -> Array[Stone]:
	return _stones


func _build(altar: ZonesAltars.Altar) -> Stone:
	var looks: RelicModelConfig = RelicModel.DEFAULT_CONFIG
	var stone: Stone = Stone.new()
	stone.root = Node3D.new()
	stone.root.position = TerrainData.ground(terrain, altar.at)
	add_child(stone.root)
	stone.body = model.instantiate() as Node3D
	stone.body.rotation.y = altar.turn
	stone.root.add_child(stone.body)
	var mesh: MeshInstance3D = stone.body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = looks.body_shader
	paint.set_shader_parameter(&"cloth", cloth)
	looks.light.light_up(paint)
	stone.shadow = ShaderMaterial.new()
	stone.shadow.shader = looks.shadow_shader
	stone.shadow.render_priority = -1
	stone.shadow.set_shader_parameter(&"shadow_reach", looks.shade.shadow_reach)
	stone.shadow.set_shader_parameter(&"shadow_color", looks.shade.shadow_color)
	TerrainData.teach(terrain, stone.shadow)
	paint.next_pass = stone.shadow
	mesh.material_override = paint
	# La luce che sale, e il chiarore a terra.
	stone.beam = light_material.duplicate() as ShaderMaterial
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = config.altar_light_size.y
	shape.bottom_radius = config.altar_light_size.y
	shape.height = config.altar_light_size.x
	shape.cap_top = false
	shape.cap_bottom = false
	stone.pillar = _show(shape, stone.beam, stone.root)
	stone.glow = ShaderMaterial.new()
	stone.glow.shader = glow_shader
	stone.glow.set_shader_parameter(&"softness", 1.0)
	stone.glow.set_shader_parameter(&"ground_height", GLOW_LIFT)
	TerrainData.teach(terrain, stone.glow)
	var disc: PlaneMesh = PlaneMesh.new()
	disc.size = Vector2.ONE * config.altar_glow_radius * 2.0
	disc.subdivide_width = GLOW_CUTS
	disc.subdivide_depth = GLOW_CUTS
	_show(disc, stone.glow, stone.root)
	stone.relic = RelicModel.new()
	stone.relic.raised = config.altar_relic_height
	stone.relic.terrain = terrain
	stone.relic.position.y = config.altar_relic_height
	stone.relic.scale = Vector3.ONE * config.altar_relic_scale
	stone.relic.on_sim_speed_changed(_sim_speed)
	stone.root.add_child(stone.relic)
	stone.tint = config.altar_light
	_move(stone, altar, 0.0)
	return stone


func _show(mesh: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view


func _dress(stone: Stone, altar: ZonesAltars.Altar) -> void:
	if stone.worn != altar.relic:
		stone.worn = altar.relic
		stone.relic.wear(altar.relic)
	stone.relic.dim(config.altar_lost_tint if altar.state == ZonesAltars.State.LOST else Color.TRANSPARENT)


func _move(stone: Stone, altar: ZonesAltars.Altar, sim_delta: float) -> void:
	# Esce in fretta e si ferma piano.
	var share: float = clampf(altar.age / maxf(config.altar_rise_seconds, 0.01), 0.0, 1.0)
	var under: float = config.altar_depth * pow(1.0 - share, 2.0)
	stone.body.position = Vector3(sin(_clock * TREMBLE_SPEED) * TREMBLE * (1.0 - share), -under, 0.0)
	stone.shadow.set_shader_parameter(&"raised", -under)
	var wanted: Vector2 = Vector2.ZERO
	match altar.state:
		ZonesAltars.State.WAITING:
			wanted = Vector2(config.altar_light_strength.x, config.altar_glow_strength.x)
		ZonesAltars.State.HOLDING:
			wanted = Vector2(config.altar_light_strength.y, config.altar_glow_strength.y)
			stone.tint = altar.relic.color
	stone.strength = move_toward(stone.strength, wanted.x, sim_delta / GROW_SECONDS)
	stone.shine = move_toward(stone.shine, wanted.y, sim_delta / GROW_SECONDS)
	stone.pillar.visible = stone.strength > 0.0
	stone.pillar.position.y = config.altar_light_size.x * 0.5 + 0.7
	stone.beam.set_shader_parameter(&"tint", stone.tint)
	stone.beam.set_shader_parameter(&"clock", _clock)
	stone.beam.set_shader_parameter(&"strength", stone.strength)
	stone.glow.set_shader_parameter(&"light_color", Color(stone.tint, stone.shine))

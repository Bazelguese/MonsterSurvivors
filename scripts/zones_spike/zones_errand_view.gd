class_name ZonesErrandView
extends Node3D
## Vene della tana e pietre dormienti (prova sulla brughiera, pezzo C4): la radice che
## batte e la pietra col segno del suo elemento, ognuna con un filo di luce sopra che si
## vede da lontano. Finite, si spengono. Solo disegno: le regole sono di ZonesErrands.

## Quanto è grosso ogni pezzo in piedi (come boxed di ZonesMoor): a chi gira una scena.
signal boxed(from: StringName, boxes: Array[Transform3D])

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var body_material: ShaderMaterial
## Da che distanza, e fino a dove, la foschia copre le cose (come fog_span di ZonesMoor).
@export var fog_span: Vector2 = Vector2(30.0, 66.0)
@export var light_material: ShaderMaterial
@export var stone_shape: Mesh

const STONE_SIZE: Vector3 = Vector3(0.95, 1.15, 0.85)
const STONE_DARK: Color = Color(0.1255, 0.1490, 0.1686)
const STONE_MID: Color = Color(0.2627, 0.2980, 0.3216)
const STONE_LIGHT: Color = Color(0.5059, 0.5490, 0.5647)
## La radice: un nodo in mezzo e sei rami che escono da terra e ci rientrano.
const ROOT_ARMS: int = 6
const ROOT_STEPS: int = 9
const ROOT_SIDES: int = 7
const BULB_HEIGHT: float = 2.6
const BEAM_RADIUS: float = 0.4
const BEAM_HEIGHT: float = 9.0
const BEAM_STRENGTH: float = 0.55
const SHADOW_STEPS: int = 20
const FADE_SECONDS: float = 1.2
const FLASH_SECONDS: float = 0.25


# Quello che c'è in un posto.
class Mark:
	var body: MeshInstance3D
	var beam: MeshInstance3D
	var alive: float = 1.0
	var flash: float = 0.0
	var is_done: bool = false


var _marks: Dictionary[int, Mark] = {}
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _root: ArrayMesh


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for child: Node in get_children():
		child.queue_free()
	_marks.clear()
	for k: int in config.errands.size():
		if config.errands[k].kind in [ZonesErrandData.Kind.VEIN, ZonesErrandData.Kind.STONE]:
			_build(k)
	boxed.emit(name, SightLine.boxes_under(get_children()))


func on_states_changed(done: PackedByteArray) -> void:
	for k: int in _marks:
		_marks[k].is_done = done[k] == 1


func on_vein_struck(errand: int, _hits: int, _most: int) -> void:
	_marks[errand].flash = 1.0


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for mark: Mark in _marks.values():
		mark.beam.layers = 0 if active else 1


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	for mark: Mark in _marks.values():
		mark.flash = maxf(mark.flash - sim_delta / FLASH_SECONDS, 0.0)
		mark.alive = move_toward(mark.alive, 0.0 if mark.is_done else 1.0, sim_delta / FADE_SECONDS)
		var paint: ShaderMaterial = mark.body.material_override
		paint.set_shader_parameter(&"clock", _clock)
		paint.set_shader_parameter(&"alive", mark.alive)
		paint.set_shader_parameter(&"flash", mark.flash)
		mark.beam.visible = mark.alive > 0.0
		(mark.beam.material_override as ShaderMaterial).set_shader_parameter(&"clock", _clock)
		(mark.beam.material_override as ShaderMaterial).set_shader_parameter(&"strength", mark.alive * BEAM_STRENGTH)


func _build(k: int) -> void:
	var errand: ZonesErrandData = config.errands[k]
	var is_stone: bool = errand.kind == ZonesErrandData.Kind.STONE
	var mark: Mark = Mark.new()
	mark.body = MeshInstance3D.new()
	mark.body.mesh = stone_shape if is_stone else _root_mesh()
	var paint: ShaderMaterial = body_material.duplicate()
	paint.set_shader_parameter(&"fog_span", fog_span)
	paint.set_shader_parameter(&"tint", errand.shade())
	paint.set_shader_parameter(&"is_stone", 1.0 if is_stone else 0.0)
	if is_stone:
		paint.set_shader_parameter(&"dark", STONE_DARK)
		paint.set_shader_parameter(&"mid", STONE_MID)
		paint.set_shader_parameter(&"light", STONE_LIGHT)
		mark.body.basis = Basis(Vector3.UP, 0.3 * (k % 3 - 1)).scaled_local(STONE_SIZE)
	mark.body.material_override = paint
	mark.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.body.position = TerrainData.ground(terrain, errand.at, -0.1)
	add_child(mark.body)
	add_child(_shadow(errand.at, 1.5 if is_stone else 3.4))
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = BEAM_RADIUS
	shape.bottom_radius = BEAM_RADIUS
	shape.height = BEAM_HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	mark.beam = MeshInstance3D.new()
	mark.beam.mesh = shape
	mark.beam.material_override = light_material.duplicate()
	(mark.beam.material_override as ShaderMaterial).set_shader_parameter(&"tint", errand.shade())
	mark.beam.position = TerrainData.ground(terrain, errand.at, BEAM_HEIGHT * 0.5 + (2.0 if is_stone else 1.6))
	add_child(mark.beam)
	_marks[k] = mark


# La radice: il nodo gonfio in mezzo, e i rami ad arco.
func _root_mesh() -> ArrayMesh:
	if _root != null:
		return _root
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spine: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for n: int in ROOT_STEPS:
		var t: float = float(n) / (ROOT_STEPS - 1)
		spine.append(Vector3(sin(t * 5.0) * 0.18, t * BULB_HEIGHT - 0.3, cos(t * 4.0) * 0.14))
		widths.append(lerpf(1.05, 0.06, t * t) * (1.0 + 0.35 * sin(t * PI)))
	_tube(tool, spine, widths)
	for arm: int in ROOT_ARMS:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * arm / ROOT_ARMS + 0.35 * sin(arm * 2.1))
		var far: float = 2.7 + 0.9 * absf(sin(arm * 1.7))
		var tall: float = 0.75 + 0.5 * absf(cos(arm * 2.3))
		spine = PackedVector3Array()
		widths = PackedFloat32Array()
		for n: int in ROOT_STEPS:
			var t: float = float(n) / (ROOT_STEPS - 1)
			spine.append(way * lerpf(0.3, far, t) + way.cross(Vector3.UP) * sin(t * 6.0 + arm) * 0.25 + Vector3.UP * (sin(t * PI) * tall + 0.25 - t * 0.45))
			widths.append(lerpf(0.42, 0.1, t))
		_tube(tool, spine, widths)
	tool.generate_normals()
	_root = tool.commit()
	return _root


# Un tubo lungo una linea, largo ogni volta quanto dice widths.
func _tube(tool: SurfaceTool, spine: PackedVector3Array, widths: PackedFloat32Array) -> void:
	var rings: Array[PackedVector3Array] = []
	for n: int in spine.size():
		var way: Vector3 = (spine[mini(n + 1, spine.size() - 1)] - spine[maxi(n - 1, 0)]).normalized()
		var side: Vector3 = way.cross(Vector3.FORWARD if absf(way.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var ring: PackedVector3Array = PackedVector3Array()
		for s: int in ROOT_SIDES:
			ring.append(spine[n] + side.rotated(way, TAU * s / ROOT_SIDES) * widths[n])
		rings.append(ring)
	for n: int in rings.size() - 1:
		for s: int in ROOT_SIDES:
			var next: int = (s + 1) % ROOT_SIDES
			for corner: Vector3 in [rings[n][s], rings[n + 1][s], rings[n][next], rings[n][next], rings[n + 1][s], rings[n + 1][next]]:
				tool.add_vertex(corner)


# Una macchia scura a terra, che segue il rilievo.
func _shadow(at: Vector2, radius: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: int in SHADOW_STEPS:
		tool.set_color(Color(0.0, 0.0, 0.0, 0.55))
		tool.add_vertex(TerrainData.ground(terrain, at, 0.04))
		for turn: int in [n, n + 1]:
			tool.set_color(Color(0.0, 0.0, 0.0, 0.0))
			tool.add_vertex(TerrainData.ground(terrain, at + Vector2.from_angle(TAU * turn / SHADOW_STEPS) * radius, 0.04))
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = -1
	var stain: MeshInstance3D = MeshInstance3D.new()
	stain.mesh = tool.commit()
	stain.material_override = paint
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return stain


## Da collegare al segnale light_changed di ZonesDay: la foschia lontana.
func on_light_changed(look: ZonesHourData) -> void:
	body_material.set_shader_parameter(&"fog_color", look.fog)

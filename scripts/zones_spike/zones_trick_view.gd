class_name ZonesTrickView
extends Node3D
## Le cose speciali dei luoghi, da vedere (docs/PIANO_LUOGHI.md, pezzo C2): i segni a
## terra, la pala del mulino che gira, la campana che oscilla, i rami della Quercia che si
## accendono, la luce fra due pietre. Arancio = colpisce anche il domatore, verde = solo i
## nemici. Solo disegno: cosa succede lo dice ZonesTricks.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var mark_material: ShaderMaterial
@export var light_material: ShaderMaterial
@export var oak_material: ShaderMaterial
@export var wood_material: ShaderMaterial
@export var iron_material: ShaderMaterial

const DANGER: Color = Color(1.0, 0.55, 0.15)
const SAFE: Color = Color(0.45, 0.95, 0.55)
## In quanti quadretti si divide il piano di un segno, per seguire il rilievo.
const CUTS: int = 48
const MARGIN: float = 1.0
const LINK_SECONDS: float = 0.55
const LINK_HEIGHT: float = 7.0
const BELL_HEIGHT: float = 3.0
const SWING_SECONDS: float = 4.0
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.03, 0.4)

var _marks: Array[MeshInstance3D] = []
var _plane: PlaneMesh = PlaneMesh.new()
var _blade: Node3D
var _blade_at: Vector2 = Vector2.ZERO
var _blade_long: float = 1.0
var _bell: Node3D
var _swing_left: float = 0.0
var _lights: Array[MeshInstance3D] = []
var _link_left: float = 0.0
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	_plane.size = Vector2.ONE
	_plane.subdivide_width = CUTS
	_plane.subdivide_depth = CUTS
	TerrainData.teach(terrain, mark_material)
	oak_material.set_shader_parameter(&"lit", 0.0)
	for place: StrongholdData in config.places:
		if place.trick.kind == ZonesTrickData.Kind.BLADE:
			_build_blade(place)
		elif place.trick.kind == ZonesTrickData.Kind.BELL:
			_build_bell(place)
	for n: int in 2:
		var shape: CylinderMesh = CylinderMesh.new()
		shape.top_radius = 1.3
		shape.bottom_radius = 1.3
		shape.height = LINK_HEIGHT
		shape.cap_top = false
		shape.cap_bottom = false
		var light: MeshInstance3D = _part(self, shape, light_material.duplicate(), Transform3D.IDENTITY)
		light.visible = false
		_lights.append(light)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	if _swing_left > 0.0:
		_swing_left = maxf(_swing_left - sim_delta, 0.0)
		_bell.rotation.z = sin(_swing_left * 6.5) * 0.75 * _swing_left / SWING_SECONDS
	if _link_left > 0.0:
		_link_left = maxf(_link_left - delta, 0.0)
		for light: MeshInstance3D in _lights:
			light.visible = _link_left > 0.0
			(light.material_override as ShaderMaterial).set_shader_parameter(&"strength", 1.6 * _link_left / LINK_SECONDS)
			(light.material_override as ShaderMaterial).set_shader_parameter(&"clock", _clock)


# --- Collegamenti -----------------------------------------------------------------------

func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_marks_changed(marks: Array) -> void:
	while _marks.size() < marks.size():
		var view: MeshInstance3D = _part(self, _plane, mark_material.duplicate(), Transform3D.IDENTITY)
		view.extra_cull_margin = 8.0
		_marks.append(view)
	for k: int in _marks.size():
		_marks[k].visible = k < marks.size()
		if k < marks.size():
			_lay(_marks[k], marks[k])


func on_charge_changed(place: StrongholdData, share: float) -> void:
	if place.landmark == StrongholdData.Landmark.OAK:
		oak_material.set_shader_parameter(&"lit", share)


func on_blade_turned(angle: float) -> void:
	var out: Vector2 = Vector2.from_angle(angle)
	var near: Vector3 = TerrainData.ground(terrain, _blade_at, 0.35)
	var far: Vector3 = TerrainData.ground(terrain, _blade_at + out * _blade_long, 0.35)
	var x: Vector3 = (far - near).normalized()
	var z: Vector3 = x.cross(Vector3.UP).normalized()
	_blade.transform = Transform3D(Basis(x, z.cross(x), z), near)


func on_bell_rung() -> void:
	_swing_left = SWING_SECONDS


func on_echo_shown(from: Vector2, to: Vector2, color: Color) -> void:
	_link_left = LINK_SECONDS
	for n: int in 2:
		_lights[n].position = TerrainData.ground(terrain, [from, to][n], LINK_HEIGHT * 0.5 - 0.1)
		(_lights[n].material_override as ShaderMaterial).set_shader_parameter(&"tint", color)


## Quanti segni si vedono adesso (per le prove).
func shown() -> int:
	return _marks.filter(func(view: MeshInstance3D) -> bool: return view.visible).size()


# --- Disegno ----------------------------------------------------------------------------

# Il piano copre appena la forma, girato come lei.
func _lay(view: MeshInstance3D, mark: ZonesTricks.Mark) -> void:
	var middle: Vector2 = mark.a
	var wide: Vector2 = Vector2.ONE * mark.size * 2.0
	var turn: float = 0.0
	match mark.shape:
		ZonesTricks.Shape.STRIP:
			middle = (mark.a + mark.b) * 0.5
			wide = Vector2(mark.a.distance_to(mark.b), mark.size * 2.0)
			turn = -(mark.b - mark.a).angle()
		ZonesTricks.Shape.SECTOR:
			wide = Vector2.ONE * mark.a.distance_to(mark.b) * 2.0
		ZonesTricks.Shape.SHADOW:
			wide = Vector2.ONE * mark.size * 2.6
	view.transform = Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(wide.x + MARGIN, 1.0, wide.y + MARGIN)), Vector3(middle.x, 0.0, middle.y))
	var paint: ShaderMaterial = view.material_override
	paint.set_shader_parameter(&"form", mark.shape)
	paint.set_shader_parameter(&"a", mark.a)
	paint.set_shader_parameter(&"b", mark.b)
	paint.set_shader_parameter(&"size", mark.size)
	paint.set_shader_parameter(&"hole", mark.hole)
	paint.set_shader_parameter(&"sweep", mark.sweep)
	paint.set_shader_parameter(&"share", mark.share)
	paint.set_shader_parameter(&"tint", mark.color if mark.is_echo else (DANGER if mark.harms else SAFE))
	paint.set_shader_parameter(&"clock", _clock)


func _part(parent: Node3D, mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.transform = at
	parent.add_child(view)
	return view


func _box(parent: Node3D, material: Material, size: Vector3, at: Vector3, turn: Vector3 = Vector3.ZERO) -> void:
	_part(parent, BoxMesh.new(), material, Transform3D(Basis.from_euler(turn).scaled_local(size), at))


# La pala: la trave davanti, la griglia di listelli dietro, il mozzo in mezzo al luogo.
func _build_blade(place: StrongholdData) -> void:
	_blade_at = place.center + place.trick.spots[0]
	_blade_long = place.trick.sizes[1]
	_blade = Node3D.new()
	add_child(_blade)
	var shade: StandardMaterial3D = StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = SHADOW_COLOR
	_box(_blade, shade, Vector3(_blade_long, 0.01, 3.2), Vector3(_blade_long * 0.5, -0.2, -1.0))
	_box(_blade, wood_material, Vector3(_blade_long, 0.6, 0.65), Vector3(_blade_long * 0.5, 0.2, 0.0))
	_box(_blade, wood_material, Vector3(_blade_long * 0.8, 0.28, 0.28), Vector3(_blade_long * 0.58, 0.1, -2.5))
	for n: int in 13:
		if n != 4 and n != 9:
			_box(_blade, wood_material, Vector3(0.3, 0.2, 2.6), Vector3(_blade_long * (0.2 + n * 0.063), 0.15, -1.25), Vector3(0.0, sin(n * 2.3) * 0.07, 0.0))
	var hub: CylinderMesh = CylinderMesh.new()
	hub.top_radius = 1.0
	hub.bottom_radius = 1.25
	hub.height = 1.7
	hub.radial_segments = 9
	_part(_blade, hub, iron_material, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.0)))
	on_blade_turned(0.0)


func _build_bell(place: StrongholdData) -> void:
	var at: Vector2 = place.center + place.trick.spots[0]
	var frame: Node3D = Node3D.new()
	add_child(frame)
	frame.position = TerrainData.ground(terrain, at)
	for side: int in [-1, 1]:
		_box(frame, wood_material, Vector3(0.36, BELL_HEIGHT + 0.6, 0.36), Vector3(side * 1.55, BELL_HEIGHT * 0.5 + 0.2, 0.0), Vector3(0.0, 0.0, side * 0.1))
		_box(frame, wood_material, Vector3(0.3, 0.3, 1.9), Vector3(side * 1.65, 0.15, 0.0))
	_box(frame, wood_material, Vector3(3.7, 0.36, 0.4), Vector3(0.0, BELL_HEIGHT + 0.35, 0.0))
	_bell = Node3D.new()
	_bell.position = Vector3(0.0, BELL_HEIGHT + 0.15, 0.0)
	frame.add_child(_bell)
	for ring: Vector4 in [Vector4(0.34, 0.62, 0.7, -0.45), Vector4(0.62, 0.82, 0.7, -1.1), Vector4(0.86, 1.08, 0.24, -1.55)]:
		var bronze: CylinderMesh = CylinderMesh.new()
		bronze.top_radius = ring.x
		bronze.bottom_radius = ring.y
		bronze.height = ring.z
		bronze.radial_segments = 12
		_part(_bell, bronze, iron_material, Transform3D(Basis.IDENTITY, Vector3(0.0, ring.w, 0.0)))
	_box(_bell, iron_material, Vector3(0.3, 0.45, 0.3), Vector3(0.0, -1.85, 0.0))

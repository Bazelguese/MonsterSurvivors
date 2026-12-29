class_name ZonesTrickView
extends Node3D
## Le cose speciali dei luoghi, da vedere (docs/PIANO_LUOGHI.md, pezzo C2): i segni a
## terra, la pala del mulino che gira, la campana che oscilla, i rami della Quercia che si
## accendono, la luce fra due pietre. Rosso = colpisce anche il domatore, verde = solo i
## nemici (GroundMark: il gigante ha un aspetto suo). Solo disegno: cosa succede lo dice ZonesTricks.

@export var config: ZonesConfig
@export var terrain: TerrainData
## L'ombra della madre, e da dove riparte la tecnica che si sta mirando.
@export var mark_material: ShaderMaterial
@export var boss_look: MarkLook
@export var place_look: MarkLook
@export var light_material: ShaderMaterial
@export var oak_material: ShaderMaterial
@export var wood_material: ShaderMaterial
@export var iron_material: ShaderMaterial

const SHAPES: Dictionary[ZonesTricks.Shape, TechniqueData.Shape] = {
	ZonesTricks.Shape.CIRCLE: TechniqueData.Shape.CIRCLE,
	ZonesTricks.Shape.STRIP: TechniqueData.Shape.LINE,
	ZonesTricks.Shape.SECTOR: TechniqueData.Shape.CONE,
}
## In quanti quadretti si divide il piano di un segno, per seguire il rilievo.
const CUTS: int = 48
const MARGIN: float = 1.0
const LINK_SECONDS: float = 0.55
const LINK_HEIGHT: float = 7.0
const BELL_HEIGHT: float = 3.0
const SWING_SECONDS: float = 4.0
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.03, 0.4)

var _marks: Array[MeshInstance3D] = []
var _boss_marks: Array[GroundMark] = []
var _place_marks: Array[GroundMark] = []
# Quelli con un aspetto proprio.
var _own_marks: Array[GroundMark] = []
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


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for marks: Array in [_marks, _boss_marks, _place_marks, _own_marks]:
		for mark: MeshInstance3D in marks:
			mark.layers = 0 if active else 1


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
	var plain: int = 0
	var boss: int = 0
	var place: int = 0
	var own: int = 0
	for mark: ZonesTricks.Mark in marks:
		if mark.is_echo or mark.shape == ZonesTricks.Shape.SHADOW:
			if plain == _marks.size():
				var view: MeshInstance3D = _part(self, _plane, mark_material.duplicate(), Transform3D.IDENTITY)
				view.extra_cull_margin = 8.0
				_marks.append(view)
			_marks[plain].visible = true
			_lay(_marks[plain], mark)
			plain += 1
		elif mark.look != null:
			_lay_blow(_own_marks, own, mark.look, mark)
			own += 1
		elif mark.is_boss:
			_lay_blow(_boss_marks, boss, boss_look, mark)
			boss += 1
		else:
			_lay_blow(_place_marks, place, place_look, mark)
			place += 1
	_hide_from(_marks, plain)
	_hide_from(_boss_marks, boss)
	_hide_from(_place_marks, place)
	_hide_from(_own_marks, own)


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
	return shown_with(null) + shown_with(boss_look) + shown_with(place_look) + _own_marks.filter(func(view: GroundMark) -> bool: return view.visible).size()


## Con quale aspetto (null = ombra ed eco della mira).
func shown_with(look: MarkLook) -> int:
	var views: Array = _marks if look == null else (_boss_marks if look == boss_look else _place_marks)
	return views.filter(func(view: MeshInstance3D) -> bool: return view.visible).size()


# --- Disegno ----------------------------------------------------------------------------

func _lay_blow(views: Array[GroundMark], k: int, look: MarkLook, mark: ZonesTricks.Mark) -> void:
	if k == views.size():
		views.append(GroundMark.make(look, terrain))
		add_child(views[k])
	elif views[k].look != look:
		views[k].look = look
		look.teach(views[k].material_override)
	# La mezza larghezza di una striscia, qui; per GroundMark è quella intera.
	var size: float = mark.size * 2.0 if mark.shape == ZonesTricks.Shape.STRIP else mark.size
	views[k].lay(SHAPES[mark.shape], mark.a, mark.b, size, mark.share, mark.harms, _clock, mark.hole, mark.sweep)


func _hide_from(views: Array, from: int) -> void:
	for k: int in range(from, views.size()):
		(views[k] as MeshInstance3D).visible = false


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
	paint.set_shader_parameter(&"tint", mark.color)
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

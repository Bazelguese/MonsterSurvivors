class_name ZonesPassageView
extends Node3D
## I passaggi "Vai tu!": il cunicolo (una bocca nera fra i sassi), il masso in bilico su una
## punta, lo sperone con un nido in cima; sopra ognuno un filo di luce. E chi va: corre fin
## là, sparisce dentro o in cima, e alla fine ne riesce. Solo disegno.

## Quanto è grosso ogni pezzo in piedi (come boxed di ZonesMoor): a chi gira una scena.
signal boxed(from: StringName, boxes: Array[Transform3D])

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var rock_material: ShaderMaterial
@export var light_material: ShaderMaterial
@export var stone_shapes: Array[Mesh] = []

const HOLE_RADIUS: float = 1.25
const RIM: int = 9
## Il raggio del masso, e quanto è alta la punta su cui sta.
const BOULDER_SIZE: float = 1.6
const PIN: float = 1.4
const LEDGE_HEIGHT: float = 3.4
const BEAM_RADIUS: float = 0.4
const BEAM_HEIGHT: float = 9.0
const BEAM_STRENGTH: float = 0.5
const DROP: float = 0.12
const BACK_SECONDS: float = 0.9
const HOP: float = 0.35
const HOLE_COLOR: Color = Color(0.03, 0.04, 0.05)
const NEST_COLOR: Color = Color(0.25, 0.19, 0.13)
const FADE_SECONDS: float = 1.0


# Quello che c'è in un posto.
class Site:
	var kind: ZonesPassageData.Kind
	var at: Vector2
	var top: float = 0.0  # quanto in alto arriva chi va
	var boulder: MeshInstance3D
	var beam: MeshInstance3D
	var alive: float = 1.0
	var is_done: bool = false


var _sites: Dictionary[int, Site] = {}
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _hero: Sprite3D
var _faces_right: bool = false
var _size: float = 1.0
# Il viaggio: verso dove (1 = va, -1 = torna, 0 = niente), a che punto, quanto dura.
var _going: int = 0
var _hero_site: int = -1
var _hero_from: Vector2 = Vector2.ZERO
var _hero_clock: float = 0.0
var _hero_seconds: float = 1.0


func _ready() -> void:
	_hero = Sprite3D.new()
	_hero.shaded = false
	_hero.visible = false
	_hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_hero)


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for child: Node in get_children():
		if child != _hero:
			child.queue_free()
	_sites.clear()
	for k: int in config.errands.size():
		if config.errands[k].passage != null:
			_build(k)
	boxed.emit(name, SightLine.boxes_under(get_children()))


func on_boulder_set(errand: int, way: Vector2) -> void:
	# Pende dalla parte in cui cadrà.
	var site: Site = _sites.get(errand)
	if site != null:
		var axis: Vector3 = Vector3.UP.cross(Vector3(way.x, 0.0, way.y)).normalized()
		site.boulder.basis = Basis(axis, 0.22) * site.boulder.basis


func on_boulder_moved(errand: int, at: Vector2, rolling: bool) -> void:
	var boulder: MeshInstance3D = _sites[errand].boulder
	if not rolling:
		_shatter(at, boulder)
		return
	var before: Vector3 = boulder.position
	var goal: Vector3 = TerrainData.ground(terrain, at, BOULDER_SIZE * 0.85)
	# Cade dalla punta, poi rotola.
	goal.y = maxf(goal.y, before.y - DROP)
	var step: Vector3 = Vector3(goal.x - before.x, 0.0, goal.z - before.z)
	if step.length() > 0.001:
		boulder.basis = Basis(Vector3.UP.cross(step).normalized(), step.length() / BOULDER_SIZE) * boulder.basis
	boulder.position = goal


# In fondo si spacca: restano dei sassi.
func _shatter(at: Vector2, boulder: MeshInstance3D) -> void:
	boulder.visible = false
	for n: int in 5:
		_stone(at + Vector2.from_angle(TAU * n / 5.0) * (0.5 + 0.4 * (n % 3)), Vector3(0.6, 0.7 + 0.2 * (n % 2), 0.6), n)


func on_states_changed(done: PackedByteArray) -> void:
	for k: int in _sites:
		_sites[k].is_done = done[k] == 1


func on_trip_begun(errand: int, picture: Texture2D, faces_right: bool, size: float, from: Vector2, run: float) -> void:
	_hero.texture = picture
	_hero.pixel_size = size / picture.get_height() if picture != null else 0.01
	_faces_right = faces_right
	_size = size
	_hero_site = errand
	_hero_from = from
	_hero_seconds = run
	_hero_clock = 0.0
	_going = 1


func on_trip_over(errand: int) -> void:
	_hero_site = errand
	_hero_seconds = BACK_SECONDS
	_hero_clock = 0.0
	_going = -1


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	if _going < 0:
		_hero_from = Vector2(at.x, at.z)


func on_tilt_changed(tilt_deg: float) -> void:
	_tilt = tilt_deg


func on_turn_changed(turn_deg: float) -> void:
	_turn = turn_deg


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for site: Site in _sites.values():
		site.beam.layers = 0 if active else 1


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	for site: Site in _sites.values():
		site.alive = move_toward(site.alive, 0.0 if site.is_done else 1.0, sim_delta / FADE_SECONDS)
		site.beam.visible = site.alive > 0.0
		var paint: ShaderMaterial = site.beam.material_override
		paint.set_shader_parameter(&"clock", _clock)
		paint.set_shader_parameter(&"strength", site.alive * BEAM_STRENGTH)
	if _going != 0:
		_move_hero(sim_delta)


# Va a balzelli fino alla bocca (o in cima), e ne riesce verso il domatore.
func _move_hero(sim_delta: float) -> void:
	_hero_clock += sim_delta
	var share: float = clampf(_hero_clock / _hero_seconds, 0.0, 1.0)
	_hero.visible = share < 1.0
	if share >= 1.0:
		_going = 0
		return
	var site: Site = _sites[_hero_site]
	var away: Vector2 = _hero_from - site.at
	if _going < 0:
		away = away.limit_length(config.passage_reach)
	var where: float = share if _going > 0 else 1.0 - share
	var spot: Vector2 = site.at + away * (1.0 - where)
	var up: float = absf(sin(_hero_clock * 11.0)) * HOP + site.top * smoothstep(0.35, 0.95, where)
	# Dentro un buco si rimpicciolisce; in cima no.
	var tall: float = 1.0 - (0.75 * smoothstep(0.7, 1.0, where) if site.top <= 0.0 else 0.0)
	var view: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	_hero.flip_h = (away.dot(Vector2(view.x.x, view.x.z)) * -_going > 0.0) != _faces_right
	_hero.basis = view.scaled_local(Vector3(tall, tall, 1.0))
	_hero.position = TerrainData.ground(terrain, spot, up) + view.y * _size * 0.5 * tall


# --- Le forme ---------------------------------------------------------------------------------

func _build(k: int) -> void:
	var errand: ZonesErrandData = config.errands[k]
	var site: Site = Site.new()
	site.kind = errand.passage.kind
	site.at = errand.at
	var from: float = 1.2
	match site.kind:
		ZonesPassageData.Kind.TUNNEL:
			_hole(errand.at, HOLE_RADIUS)
			for n: int in RIM:
				var spot: Vector2 = errand.at + Vector2.from_angle(TAU * n / RIM + k) * HOLE_RADIUS * 1.25
				var big: float = 0.5 + 0.28 * absf(sin(n * 2.3 + k))
				_stone(spot, Vector3(big, big * (0.9 + 0.5 * absf(cos(n * 1.7))), big), n)
		ZonesPassageData.Kind.BOULDER:
			_hole(errand.at, HOLE_RADIUS * 0.8)
			for n: int in 5:
				_stone(errand.at + Vector2.from_angle(TAU * n / 5.0 + k) * 0.75, Vector3(0.5, PIN * (0.8 + 0.1 * n), 0.5), n)
			site.boulder = MeshInstance3D.new()
			site.boulder.mesh = _round_rock()
			site.boulder.material_override = rock_material
			site.boulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			site.boulder.position = TerrainData.ground(terrain, errand.at, PIN + BOULDER_SIZE * 0.85)
			add_child(site.boulder)
			from = PIN + BOULDER_SIZE * 2.0
		ZonesPassageData.Kind.LEDGE:
			_stone(errand.at, Vector3(1.5, LEDGE_HEIGHT, 1.5), 0)
			for n: int in 5:
				_stone(errand.at + Vector2.from_angle(TAU * n / 5.0 + k) * 1.5, Vector3(0.7, 0.8 + 0.5 * absf(sin(n * 1.9)), 0.7), n + 1)
			_nest(errand.at)
			site.top = LEDGE_HEIGHT
			from = LEDGE_HEIGHT
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = BEAM_RADIUS
	shape.bottom_radius = BEAM_RADIUS
	shape.height = BEAM_HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	site.beam = MeshInstance3D.new()
	site.beam.mesh = shape
	site.beam.material_override = light_material.duplicate()
	(site.beam.material_override as ShaderMaterial).set_shader_parameter(&"tint", errand.shade())
	site.beam.position = TerrainData.ground(terrain, errand.at, BEAM_HEIGHT * 0.5 + from)
	add_child(site.beam)
	_sites[k] = site


# Una roccia larga due volte size.x e size.z, alta size.y.
func _piece(shape: Mesh, size: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = rock_material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ogni roccia ha la sua grandezza: qui conta quella chiesta.
	var box: AABB = shape.get_aabb()
	piece.scale = Vector3(size.x / maxf(box.size.x, 0.01), size.y / maxf(box.size.y, 0.01), size.z / maxf(box.size.z, 0.01)) * Vector3(2.0, 1.0, 2.0)
	add_child(piece)
	return piece


func _stone(at: Vector2, size: Vector3, n: int) -> void:
	var piece: MeshInstance3D = _piece(stone_shapes[n % stone_shapes.size()], size)
	piece.basis = Basis(Vector3.UP, n * 1.9) * piece.basis
	# La base della roccia un po' sotto terra.
	piece.position = TerrainData.ground(terrain, at, -0.12 - piece.mesh.get_aabb().position.y * piece.scale.y)


# Una palla di roccia con le bozze, a facce larghe.
func _round_rock() -> ArrayMesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = BOULDER_SIZE
	ball.height = BOULDER_SIZE * 2.0
	ball.radial_segments = 9
	ball.rings = 5
	var arrays: Array = ball.get_mesh_arrays()
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for n: int in spots.size():
		var way: Vector3 = spots[n].normalized()
		spots[n] *= 0.93 + 0.13 * sin(way.x * 5.1 + 1.0) * cos(way.z * 4.3) + 0.05 * sin(way.y * 7.0 + way.x * 3.0)
	arrays[Mesh.ARRAY_VERTEX] = spots
	var rock: ArrayMesh = ArrayMesh.new()
	rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return rock


# Un cerchio nero steso sul terreno.
func _hole(at: Vector2, radius: float) -> void:
	add_child(_disc(at, radius, HOLE_COLOR, 0.06))


func _nest(at: Vector2) -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.8
	ring.rings = 14
	ring.ring_segments = 6
	var nest: MeshInstance3D = MeshInstance3D.new()
	nest.mesh = ring
	nest.material_override = _flat(NEST_COLOR)
	nest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nest.position = TerrainData.ground(terrain, at, LEDGE_HEIGHT - 0.25)
	add_child(nest)


func _disc(at: Vector2, radius: float, color: Color, lift: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: int in 20:
		tool.add_vertex(TerrainData.ground(terrain, at, lift))
		for turn: int in [n, n + 1]:
			tool.add_vertex(TerrainData.ground(terrain, at + Vector2.from_angle(TAU * turn / 20.0) * radius, lift))
	var disc: MeshInstance3D = MeshInstance3D.new()
	disc.mesh = tool.commit()
	disc.material_override = _flat(color)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disc


func _flat(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint

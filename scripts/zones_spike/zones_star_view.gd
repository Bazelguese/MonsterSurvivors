class_name ZonesStarView
extends Node3D
## La stella che cade (ZonesStar): il masso acceso che viene giù con la sua coda, le lastre che saltano, e il
## cratere che resta a terra per tutta la partita, col masso in mezzo che si raffredda. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var crater_shader: Shader
@export var star_shader: Shader
@export var rock_shape: Mesh

## Da dove arriva, rispetto a dove cade: a sinistra di chi guarda, in alto, e dalla sua parte, così attraversa
## lo schermo con qualunque inclinazione. Quanto è grosso il masso, quanto è lunga la coda.
const FROM: Vector3 = Vector3(-24.0, 32.0, 24.0)
const ROCK: float = 2.3
const TAIL: float = 24.0
const TAIL_WIDE: float = 2.6
## Il masso fermo sta un po' sotto terra.
const SUNK: float = 0.45
const SLABS: int = 20
const SLAB_COLOR: Color = Color(0.20, 0.17, 0.15)
const SLAB_TALL: float = 1.7
const SLAB_AT: float = 0.62
## Quanto è largo il segno rispetto all'impatto, e in quanti quadretti segue il rilievo.
const CRATER_WIDE: float = 1.05
const CUTS: int = 40

var _rock: MeshInstance3D
var _rock_paint: ShaderMaterial
var _tail: MeshInstance3D
var _tail_paint: ShaderMaterial
var _crater: MeshInstance3D
var _crater_paint: ShaderMaterial
var _slabs: ZonesGiantCrater
var _clock: float = 0.0
var _landed: float = -1.0
var _sim_speed: float = 1.0
var _spin: Basis = Basis.IDENTITY
var _turn: float = 0.0
var _from: Vector3 = FROM


func _ready() -> void:
	_rock_paint = _new_paint(star_shader)
	_rock = _new_view(rock_shape, _rock_paint)
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = TAIL_WIDE * 0.5
	cone.height = TAIL
	cone.radial_segments = 9
	cone.rings = 1
	cone.cap_bottom = false
	_tail_paint = _new_paint(star_shader)
	_tail_paint.set_shader_parameter(&"is_tail", true)
	_tail = _new_view(cone, _tail_paint)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.subdivide_width = CUTS
	plane.subdivide_depth = CUTS
	_crater_paint = _new_paint(crater_shader)
	_crater_paint.render_priority = -4
	TerrainData.teach(terrain, _crater_paint)
	_crater = _new_view(plane, _crater_paint)
	_crater.extra_cull_margin = 8.0
	_slabs = ZonesGiantCrater.new()
	add_child(_slabs)


func _new_paint(shader: Shader) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	return paint


func _new_view(shape: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = shape
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visible = false
	add_child(view)
	return view


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Il colore dell'aria e dell'ora: il cratere è terra come l'altra.
func on_light_changed(look: ZonesHourData) -> void:
	_crater_paint.set_shader_parameter(&"day_tint", look.tint)


func on_star_told(at: Vector2, left: float) -> void:
	var falling: bool = left <= config.star_falls
	if falling and not _tail.visible:
		var side: Vector2 = CameraConfig.turn_ground(Vector2(FROM.x, FROM.z), _turn)
		_from = Vector3(side.x, FROM.y, side.y)
	_tail.visible = falling
	if not falling:
		if left == INF and _landed < 0.0:
			_rock.visible = false
		return
	_rock.visible = true
	_rock_paint.set_shader_parameter(&"heat", 0.8)
	var share: float = clampf(left / config.star_falls, 0.0, 1.0)
	var way: Vector3 = _from.normalized()
	var spot: Vector3 = TerrainData.ground(terrain, at) + _from * share
	_spin = Basis(Vector3(0.3, 0.8, 0.5).normalized(), _clock * 7.0)
	_rock.global_transform = Transform3D(_spin.scaled(Vector3.ONE * ROCK), spot)
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	_tail.global_transform = Transform3D(Basis(side.cross(way).normalized(), way, side), spot + way * TAIL * 0.48)


func on_star_fell(at: Vector2) -> void:
	_landed = 0.0
	_tail.visible = false
	var ground: Vector3 = TerrainData.ground(terrain, at)
	_rock.visible = true
	_rock.global_transform = Transform3D(_spin.scaled(Vector3.ONE * ROCK), ground + Vector3.DOWN * ROCK * SUNK * 0.5)
	_crater.visible = true
	var wide: float = config.star_radius * 2.0 * CRATER_WIDE
	_crater.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(wide, 1.0, wide)), Vector3(at.x, 0.0, at.y))
	_crater_paint.set_shader_parameter(&"middle", at)
	_crater_paint.set_shader_parameter(&"radius", config.star_radius)
	_slabs.open(terrain, at, config.star_radius * SLAB_AT, SLABS, SLAB_TALL, SLAB_COLOR)


func on_staged_changed(active: bool) -> void:
	visible = not active


## Per le prove.
func has_crater() -> bool:
	return _crater.visible


func slabs() -> int:
	return _slabs.standing()


func is_falling() -> bool:
	return _tail.visible


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	_clock += sim
	_slabs.advance(sim)
	_tail_paint.set_shader_parameter(&"clock", _clock)
	if _landed < 0.0:
		return
	_landed += sim
	_rock_paint.set_shader_parameter(&"heat", 0.15 + 0.85 * exp(-_landed / 9.0))
	_crater_paint.set_shader_parameter(&"age", _landed)
	_crater_paint.set_shader_parameter(&"clock", _clock)

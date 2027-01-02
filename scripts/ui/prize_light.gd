class_name PrizeLight
extends Node3D
## La luce di un premio vista da vicino (PrizeFilm): la colonna, chi ci si vede dentro fatto di luce, il cerchio del
## posto in più. Solo disegno, tempo vero: cosa e dove lo dice un PrizeGlow a ogni fotogramma.

const BEAM: Shader = preload("res://shaders/prize_beam.gdshader")
const FIGURE: Shader = preload("res://shaders/prize_figure.gdshader")
const RING: Shader = preload("res://shaders/prize_ring.gdshader")
const HEIGHT: float = 9.0
const RING_WIDE: float = 2.3
const LIFT: float = 0.05
## Chi fa le sue mosse: ogni quanto una nuova, e i tempi del gesto.
const AGAIN: float = 1.5
const BEATS: PackedFloat32Array = [0.0, 0.26, 0.25, 0.5]

@export var terrain: TerrainData
@export var bones_config: FieldBonesConfig
@export var film: PrizeFilmConfig

var _beam: MeshInstance3D
var _ring: MeshInstance3D
var _stand: Node3D
var _body: RigBody
var _rig: RigData
var _skin: ShaderMaterial
var _side: float = 1.0
var _size: Vector2 = Vector2.ONE
var _clock: float = 0.0
var _again: float = 0.0
var _gesture: int = 0
var _tilt: float = 45.0
var _turn: float = 0.0


func _ready() -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = HEIGHT
	tube.cap_top = false
	tube.cap_bottom = false
	_beam = _make(tube, BEAM)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * RING_WIDE
	_ring = _make(plane, RING)
	visible = false


func _make(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	view.mesh = mesh
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view


func on_tilt_changed(tilt: float) -> void:
	_tilt = tilt


func on_turn_changed(turn: float) -> void:
	_turn = turn


## Da collegare al segnale prize_lit di CardScene (null = spenta).
func on_prize_lit(glow: PrizeGlow) -> void:
	visible = glow != null
	if glow == null:
		_drop()
		return
	var delta: float = minf(get_process_delta_time(), 0.1)
	_clock += delta
	_beam.visible = glow.power > 0.0
	_beam.global_position = TerrainData.ground(terrain, glow.at, HEIGHT * 0.5 - 0.1)
	_beam.scale = Vector3(glow.wide, 1.0, glow.wide)
	_paint(_beam.material_override, glow.tint, glow.power)
	_ring.visible = glow.ring.is_finite() and glow.ring_power > 0.0
	if _ring.visible:
		_ring.global_transform = Transform3D(TerrainData.lean(terrain, glow.ring), TerrainData.ground(terrain, glow.ring, LIFT))
		_paint(_ring.material_override, glow.tint, glow.ring_power * (0.9 + 0.1 * sin(_clock * 4.0)))
	_show_figure(glow, delta)


func _paint(paint: ShaderMaterial, tint: Color, strength: float) -> void:
	paint.set_shader_parameter(&"tint", tint)
	paint.set_shader_parameter(&"strength", strength)
	paint.set_shader_parameter(&"clock", _clock)


## Per le prove: di chi è il corpo di luce che si vede (null = nessuno), e quanto è grande.
func shown_rig() -> RigData:
	return _rig if visible and _stand != null and _stand.visible else null


func shown_size() -> Vector2:
	return _size * _stand.scale.x if _stand != null else Vector2.ZERO


func _show_figure(glow: PrizeGlow, delta: float) -> void:
	var rig: RigData = glow.line.rig_at(glow.stage) if glow.line != null else null
	if rig != _rig:
		_drop()
		if rig != null:
			_build(rig, glow.line.stages[glow.stage].sprite_size, glow.line.stages[glow.stage].sprite_faces_right)
	if _stand == null:
		return
	# Dentro la luce un gigante ci sta rimpicciolito; addosso a lui no.
	var fit: float = 1.0 if glow.ahead > 0.0 else minf(1.0, minf(film.figure_most.x / _size.x, film.figure_most.y / _size.y))
	var cover: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	var at: Vector3 = TerrainData.ground(terrain, glow.figure_at, 0.0 if glow.ahead > 0.0 else 0.08 + 0.05 * sin(_clock * 1.6))
	_stand.global_transform = Transform3D(cover.scaled_local(Vector3.ONE * fit * glow.figure_size), at + cover.z * glow.ahead)
	_body.scale.x = _side * (1.0 if glow.looks_right else -1.0)
	_skin.set_shader_parameter(&"tint", glow.tint)
	_skin.set_shader_parameter(&"clock", _clock)
	_skin.set_shader_parameter(&"shown", glow.figure_shown)
	_body.move_on(delta)
	if glow.gestures.is_empty():
		return
	_again -= delta
	if _again <= 0.0:
		_again = AGAIN
		var role: String = bones_config.role_of(glow.gestures[_gesture % glow.gestures.size()])
		_gesture += 1
		if _rig.roles.has(role):
			_body.play_to(StringName(_rig.roles[role]), BEATS, 0.1)


func _build(rig: RigData, side: float, faces_right: bool) -> void:
	_rig = rig
	_size = EvolutionCast.figure_size(rig, side)
	_side = side if faces_right else -side
	_stand = Node3D.new()
	add_child(_stand)
	_skin = ShaderMaterial.new()
	_skin.shader = FIGURE
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	_body = EvolutionView.add_body(_stand, rig, _skin, null)
	_body.scale = Vector3(_side, side, side)
	_body.play(StringName(rig.roles.get("stand", "idle")), 0.0)
	_again = 0.5
	_gesture = 0


func _drop() -> void:
	if _stand != null:
		_stand.queue_free()
	_stand = null
	_body = null
	_rig = null

class_name ZonesWispsView
extends Node3D
## I fuochi fatui da vedere (ZonesWisps dice quali sono accesi): le fiammelle e la loro luce sull'erba sono due
## MultiMesh soli, le creature che dormono in fondo sono WispGuest. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var shade_config: SpriteShadeConfig
@export var flame_shader: Shader
@export var halo_shader: Shader

## Fiammella e luce a terra: quanto sono grandi, e a che altezza sta la prima.
const FLAME: float = 1.5
const HALO: float = 5.4
const HEIGHT: float = 1.15
const HALO_LIFT: float = 0.12
## Chi dorme ha la sua luce sotto, larga così.
const BED: float = 4.6
## In quanti secondi se ne accende o se ne spegne una.
const LIGHT_SECONDS: float = 0.35
## Da quanto vicino si preparano le creature in fondo.
const GUESTS_FROM: float = 90.0

var _flames: MultiMesh
var _halos: MultiMesh
var _paints: Array[ShaderMaterial] = []
var _views: Array[MultiMeshInstance3D] = []
var _trail: ZonesWisps.Trail
var _beds: MultiMesh
# Per ogni luce: dov'è e quanto è accesa. Prima quelle giuste, poi quelle delle strade false.
var _spots: PackedVector2Array = PackedVector2Array()
var _is_pair: PackedByteArray = PackedByteArray()
var _power: PackedFloat32Array = PackedFloat32Array()
var _guests: Dictionary[int, WispGuest] = {}
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _tamer: Vector2 = Vector2.ZERO


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.5, 1.1)
	_flames = _many(quad, flame_shader)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	_halos = _many(plane, halo_shader)
	_beds = _many(plane, halo_shader)


func _many(shape: Mesh, shader: Shader) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = shape
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	_paints.append(paint)
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visible = false
	_views.append(view)
	add_child(view)
	return many


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"betray", config.wisp_betray)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_face()


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_face()


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_staged_changed(active: bool) -> void:
	visible = not active


func on_trail_told(trail: ZonesWisps.Trail) -> void:
	if trail == _trail:
		return
	# Finita: quelle accese si spengono da sole.
	_trail = trail
	if trail != null:
		_lay(trail)


func on_guests_told(guests: Array[ZonesWisps.Guest]) -> void:
	var here: Dictionary[int, bool] = {}
	for guest: ZonesWisps.Guest in guests:
		here[guest.id] = true
		if not _guests.has(guest.id) and not guest.is_taken and not guest.flees:
			var figure: WispGuest = WispGuest.new()
			figure.kind = guest.kind
			figure.at = guest.at
			figure.terrain = terrain
			figure.shade_config = shade_config
			figure.visible = false
			add_child(figure)
			figure.lie(_tilt, _turn)
			_guests[guest.id] = figure
		elif _guests.has(guest.id):
			if guest.is_taken:
				_drop(guest.id)
			elif guest.flees:
				if _guests[guest.id].visible:
					_guests[guest.id].flee(_tamer, config.wisp_flee)
				else:
					_drop(guest.id)
	for id: int in _guests.keys():
		if not here.has(id):
			_drop(id)
	_lay_beds(guests)


## Per le prove: quante luci si vedono, e chi c'è in fondo.
func shown() -> int:
	return Array(_power).filter(func(power: float) -> bool: return power > 0.3).size()


func figures() -> Array[WispGuest]:
	var all: Array[WispGuest] = []
	all.assign(_guests.values())
	return all


func _drop(id: int) -> void:
	_guests[id].queue_free()
	_guests.erase(id)


func _face() -> void:
	for id: int in _guests:
		_guests[id].face(_tilt, _turn)


func _lay(trail: ZonesWisps.Trail) -> void:
	_spots = trail.spots.duplicate()
	_is_pair.resize(_spots.size())
	_is_pair.fill(0)
	for branch: ZonesWisps.Branch in trail.wrong:
		for spot: Vector2 in branch.spots:
			_spots.append(spot)
			_is_pair.append(1)
	_power.resize(_spots.size())
	_power.fill(0.0)
	var box: AABB = AABB(TerrainData.ground(terrain, _spots[0]), Vector3.ZERO)
	for many: MultiMesh in [_flames, _halos]:
		many.instance_count = _spots.size()
	for k: int in _spots.size():
		var spot: Vector2 = _spots[k]
		var ground: Vector3 = TerrainData.ground(terrain, spot)
		box = box.expand(ground)
		var size: float = FLAME * (0.9 + 0.25 * fposmod(k * 0.618, 1.0))
		_flames.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), ground + Vector3.UP * (HEIGHT + 0.3 * sin(k * 1.9))))
		var lean: Basis = TerrainData.lean(terrain, spot) if terrain != null else Basis.IDENTITY
		_halos.set_instance_transform(k, Transform3D(lean.scaled_local(Vector3(HALO, 1.0, HALO)), ground + Vector3.UP * HALO_LIFT))
	for view: MultiMeshInstance3D in [_views[0], _views[1]]:
		view.custom_aabb = box.grow(6.0)


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	_clock += sim
	var any: bool = false
	for k: int in _spots.size():
		_power[k] = move_toward(_power[k], 1.0 if _is_lit(k) else 0.0, sim / LIGHT_SECONDS)
		any = any or _power[k] > 0.0
		var mine: Color = Color(fposmod(k * 0.381, 1.0), float(_is_pair[k]), _power[k], 0.0)
		_flames.set_instance_custom_data(k, mine)
		_halos.set_instance_custom_data(k, mine)
	for view: MultiMeshInstance3D in [_views[0], _views[1]]:
		view.visible = any
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"clock", _clock)
		paint.set_shader_parameter(&"tamer", _tamer)
	for id: int in _guests.keys():
		var figure: WispGuest = _guests[id]
		if not figure.visible and _tamer.distance_to(figure.at) < GUESTS_FROM:
			figure.visible = true
		if figure.visible:
			figure.step(sim)
		if figure.is_gone():
			_drop(id)


# La luce sotto chi dorme: si spegne appena si sveglia.
func _lay_beds(guests: Array[ZonesWisps.Guest]) -> void:
	_beds.instance_count = guests.size()
	_views[2].visible = false
	for k: int in guests.size():
		var guest: ZonesWisps.Guest = guests[k]
		var sleeps: bool = not guest.is_taken and not guest.flees
		_views[2].visible = _views[2].visible or sleeps
		var lean: Basis = TerrainData.lean(terrain, guest.at) if terrain != null else Basis.IDENTITY
		_beds.set_instance_transform(k, Transform3D(lean.scaled_local(Vector3(BED, 1.0, BED)), TerrainData.ground(terrain, guest.at, HALO_LIFT)))
		_beds.set_instance_custom_data(k, Color(k * 0.31, 0.0, 1.3 if sleeps else 0.0, 0.0))


func _is_lit(k: int) -> bool:
	if _trail == null:
		return false
	var right: int = _trail.spots.size()
	if k < right:
		return k >= _trail.burnt and k < _trail.lit
	k -= right
	for branch: ZonesWisps.Branch in _trail.wrong:
		if k < branch.spots.size():
			return not branch.is_shut and branch.fork + 1 + k < _trail.lit and branch.fork >= _trail.burnt - 1.0
		k -= branch.spots.size()
	return false

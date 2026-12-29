class_name ZonesObstacleView
extends Node3D
## Gli ostacoli della corruzione da vedere (prova sulla brughiera, C8 e D8): il groviglio di
## rovi coi suoi cespugli sparsi in tutta l'arena, la rupe inclinata sul bordo, la palude con
## le sue vesciche e i miasmi, e la pietra con l'occhio che segue il domatore. Rotti,
## crollano, e l'onda del terreno nuovo cambia i pezzi sparsi (il terreno lo colora
## ZonesMoor). Anche il mostro che esce dalla riserva e torna. Solo disegno.

## Quanto è grosso ogni pezzo in piedi (come boxed di ZonesMoor): a chi gira una scena.
signal boxed(from: StringName, boxes: Array[Transform3D])

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var body_material: ShaderMaterial
## Da che distanza, e fino a dove, la foschia copre le cose (come fog_span di ZonesMoor).
@export var fog_span: Vector2 = Vector2(30.0, 66.0)
@export var light_material: ShaderMaterial
@export var mist_shader: Shader
@export var eye_shader: Shader
@export var rock_shapes: Array[Mesh] = []
@export var shard_shapes: Array[Mesh] = []

## I pezzi sparsi: quanti, e quanto stanno lontani da ostacolo, premio e bordo.
const PARTS: int = 26
const PART_KEEP: float = 3.6
const PART_EDGE: float = 1.5
const TUFT_SIZE: Vector2 = Vector2(0.75, 1.15)
const SAC_SIZE: Vector2 = Vector2(0.35, 0.65)
const RUBBLE_SIZE: Vector2 = Vector2(0.28, 0.55)
const SHARD_SIZE: Vector2 = Vector2(0.45, 0.85)
## La rupe, un masso per riga: dove (a destra, in su, in fondo), misura, quanto pende.
const CLIFF: Array[Array] = [
	[Vector3(-0.9, 0.4, 0.3), Vector3(1.5, 1.5, 1.4), 0.1], [Vector3(1.0, 0.3, 0.5), Vector3(1.4, 1.2, 1.3), -0.15], [Vector3(0.0, 1.4, -0.2), Vector3(1.4, 1.6, 1.3), 0.3],
	[Vector3(-0.9, 2.9, -0.3), Vector3(1.25, 1.35, 1.15), 0.5], [Vector3(-2.0, 4.1, -0.2), Vector3(1.0, 1.0, 1.0), 0.75], [Vector3(1.9, 0.1, -0.6), Vector3(0.8, 0.8, 0.8), -0.3]]
## La palude, una vescica per riga: dove, misura. Una pozza sotto, e i miasmi in tutta l'arena.
const SACS: Array[Array] = [[Vector3(-0.2, 0.0, 0.1), Vector3(1.5, 1.7, 1.5)], [Vector3(1.7, 0.0, 0.5), Vector3(0.95, 1.0, 0.95)], [Vector3(-1.8, 0.0, 0.6), Vector3(1.05, 1.25, 1.05)],
	[Vector3(0.7, 0.0, 1.8), Vector3(0.7, 0.75, 0.7)], [Vector3(-0.9, 0.0, -1.7), Vector3(0.85, 0.95, 0.85)], [Vector3(1.1, 0.0, -1.5), Vector3(0.6, 0.65, 0.6)]]
const POOL_WIDTH: float = 3.3
const MISTS: int = 40
const MIST_SIZE: Vector2 = Vector2(4.5, 7.5)
## La pietra con l'occhio: metà sagoma, dal basso in alto; quanto è spessa; dove sta l'occhio
## (altezza, quanto davanti) e quanto è grande.
const STONE_SIDE: Array[Vector2] = [Vector2(0.95, 0.0), Vector2(1.22, 1.2), Vector2(1.12, 2.4), Vector2(0.72, 3.4), Vector2(0.3, 3.95)]
const STONE_CUT: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.12, 0.9), Vector2(-0.1, 1.9), Vector2(0.1, 2.9), Vector2(0.02, 4.0)]
const STONE_DEPTH: float = 0.7
const EYE_PLACE: Vector2 = Vector2(2.35, 1.35)
const EYE_SIZE: Vector2 = Vector2(2.5, 1.6)
const FALL_SECONDS: float = 0.7
## Quanto resta alto il groviglio bruciato, e dove finiscono i massi crollati.
const BURNT_HEIGHT: float = 0.4
const FALL_FAR: float = 3.4
const FADE_SECONDS: float = 1.6
const TUBE_SIDES: int = 5
const TUBE_STEPS: int = 8
const BEAM_HEIGHT: float = 8.0
const BEAM_STRENGTH: float = 0.5
const HELPER_SIZE: float = 1.9
const HELPER_HEIGHT: float = 2.6
const HELPER_STAY: float = 0.15


class Site:
	var place: StrongholdData
	var body: Node3D
	var pieces: Array[MeshInstance3D] = []
	var stands: Array[Transform3D] = []
	var falls: Array[Transform3D] = []
	var body_paint: ShaderMaterial
	var parts: MultiMeshInstance3D
	var spots: Array[Transform3D] = []
	var parts_paint: ShaderMaterial
	var beam: MeshInstance3D
	# Solo per la palude e per l'occhio.
	var mist: MultiMeshInstance3D
	var eye: MeshInstance3D
	var gaze: float = INF
	var state: int = ZonesObstacles.State.STANDING
	# Fin dove è arrivata l'onda, quanto è crollato (0-1), quanto resta (0-1).
	var reach: float = 0.0
	var fallen: float = 0.0
	var left: float = 1.0


var _sites: Array[Site] = []
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _view: Basis = Basis.IDENTITY
var _tilt: float = 45.0
var _turn: float = 0.0
var _knot: ArrayMesh
var _tuft: ArrayMesh
var _sac: ArrayMesh
var _tamer: Vector2 = Vector2.ZERO
# Il mostro uscito dalla riserva: da dove, dove, quanto ci mette, quanto è passato.
var _helper: Sprite3D
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _helper_seconds: float = 1.0
var _helper_time: float = 1000.0


func _ready() -> void:
	_helper = Sprite3D.new()
	_helper.visible = false
	_helper.shaded = false
	_helper.offset = Vector2(0.0, 0.0)
	add_child(_helper)
	_tell_view()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for site: Site in _sites:
		site.body.queue_free()
		site.parts.queue_free()
		site.beam.queue_free()
		if site.mist != null:
			site.mist.queue_free()
	_sites.clear()
	for place: StrongholdData in config.strongholds:
		if place.obstacle != null:
			_build(place)
	_tell_boxes()


func on_states_changed(states: PackedByteArray, _keys: PackedByteArray) -> void:
	for site: Site in _sites:
		site.state = states[config.strongholds.find(site.place)]
	_tell_boxes()


# Quelli rotti sono solo sassi a terra.
func _tell_boxes() -> void:
	var bodies: Array[Node] = []
	for site: Site in _sites:
		if site.state <= ZonesObstacles.State.CALLED:
			bodies.append(site.body)
	var boxes: Array[Transform3D] = SightLine.boxes_under(bodies)
	for site: Site in _sites:
		# I sassi della rupe e della pietra spuntano solo dopo.
		if site.state > ZonesObstacles.State.CALLED or site.place.obstacle.kind in [ZonesObstacleData.Kind.BRAMBLES, ZonesObstacleData.Kind.MARSH]:
			boxes.append_array(SightLine.boxes_of(site.parts.multimesh.mesh, site.spots))
	boxed.emit(name, boxes)


## Da collegare al segnale grass_parted delle carte: anche rovi e sassi si aprono davanti a chi si guarda.
func on_grass_parted(at: Vector2, _way: Vector2, radius: float, amount: float) -> void:
	for site: Site in _sites:
		for paint: ShaderMaterial in [site.body_paint, site.parts_paint]:
			paint.set_shader_parameter(&"parted_at", TerrainData.ground(terrain, at, 0.7))
			paint.set_shader_parameter(&"parted_wide", radius * 0.75 * amount)


func on_ground_changed(index: int, ground: ZonesGroundData, _life_lost: float) -> void:
	for site: Site in _sites:
		if site.place != config.strongholds[index]:
			continue
		site.reach = 0.01
		if ground.pattern in [ZonesGroundData.Pattern.SHARDS, ZonesGroundData.Pattern.CHARGED]:
			_shape_parts(site, shard_shapes, SHARD_SIZE)
		for paint: ShaderMaterial in [site.body_paint, site.parts_paint]:
			paint.set_shader_parameter(&"after_dark", ground.part_dark)
			paint.set_shader_parameter(&"after_mid", ground.part_mid)
			paint.set_shader_parameter(&"after_light", ground.part_light)
			paint.set_shader_parameter(&"after_tint", ground.glow)
			paint.set_shader_parameter(&"lit", Vector2(1.0, ground.part_glow))
		site.parts_paint.set_shader_parameter(&"sizes", Vector2(1.0 if _is_overgrown(site.place) else 0.0, ground.part_size))
		if ground.pattern in [ZonesGroundData.Pattern.THORNS, ZonesGroundData.Pattern.GAZE]:
			site.falls = site.stands  # i rovi guariti e l'occhio che cambia padrone restano in piedi
		if ground.pattern == ZonesGroundData.Pattern.WIND:
			# Il vento piega le vesciche da una parte.
			for k: int in range(1, site.falls.size()):
				site.falls[k] = Transform3D(Basis(Vector3.BACK, -1.25) * site.stands[k].basis.scaled_local(Vector3(0.6, 0.75, 0.6)), site.stands[k].origin)
		if site.eye != null:
			site.eye.material_override.set_shader_parameter(&"after_tint", ground.glow)
			site.eye.material_override.set_shader_parameter(&"burnt", 1.0 if ground.pattern == ZonesGroundData.Pattern.CHARGED else 0.0)


## Da ZonesObstacles: da che parte guarda l'occhio che ha cambiato padrone.
func on_gaze_moved(index: int, angle: float) -> void:
	for site: Site in _sites:
		if site.place == config.strongholds[index]:
			site.gaze = angle


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


# I tipi coi pezzi sparsi già lì, prima di rompersi.
func _is_overgrown(place: StrongholdData) -> bool:
	return place.obstacle.kind in [ZonesObstacleData.Kind.BRAMBLES, ZonesObstacleData.Kind.MARSH]


func on_helper_called(picture: Texture2D, from: Vector2, at: Vector2, seconds: float) -> void:
	_helper.texture = picture
	_helper.pixel_size = HELPER_SIZE / picture.get_height()
	_from = from
	_to = at
	_helper_seconds = seconds
	_helper_time = 0.0


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_tell_view()


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_tell_view()


## Per le prove: quanto è crollato, fin dove è arrivata l'onda, quanto resta.
func look_of(index: int) -> Vector3:
	return Vector3(_sites[index].fallen, _sites[index].reach, _sites[index].left)


func _tell_view() -> void:
	_view = CameraConfig.sprite_basis(_tilt, _turn)
	if _helper != null:
		_helper.basis = _view


# --- Ogni fotogramma ----------------------------------------------------------------------

## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for site: Site in _sites:
		site.beam.layers = 0 if active else 1
		if site.mist != null:
			site.mist.layers = 0 if active else 1


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	for site: Site in _sites:
		if site.reach > 0.0:
			site.reach = ZonesMoor.grown(site.reach, delta)
			site.fallen = minf(site.fallen + sim_delta / FALL_SECONDS, 1.0)
		if site.state == ZonesObstacles.State.GONE:
			site.left = maxf(site.left - sim_delta / FADE_SECONDS, 0.0)
		site.body.visible = site.left > 0.0
		site.parts.visible = site.left > 0.0
		var at: Vector2 = site.place.obstacle_at()
		for paint: ShaderMaterial in [site.body_paint, site.parts_paint]:
			paint.set_shader_parameter(&"clock", _clock)
			paint.set_shader_parameter(&"left", site.left)
			paint.set_shader_parameter(&"wave", Vector3(at.x, at.y, site.reach))
		# Cade accelerando, e i massi rotolano in fuori.
		var fall: float = site.fallen * site.fallen
		for k: int in site.pieces.size():
			site.pieces[k].transform = site.stands[k].interpolate_with(site.falls[k], fall)
		var beam: ShaderMaterial = site.beam.material_override
		site.beam.visible = site.state <= ZonesObstacles.State.CALLED
		beam.set_shader_parameter(&"clock", _clock)
		beam.set_shader_parameter(&"strength", BEAM_STRENGTH)
		if site.mist != null:
			_blow(site, at)
		if site.eye != null:
			_turn_eye(site, at)
	_move_helper(sim_delta)


# I miasmi: l'onda li porta via.
func _blow(site: Site, at: Vector2) -> void:
	var paint: ShaderMaterial = site.mist.material_override
	site.mist.visible = site.left > 0.0 and site.reach < _far_end(site.place)
	paint.set_shader_parameter(&"clock", _clock)
	paint.set_shader_parameter(&"left", site.left)
	paint.set_shader_parameter(&"wave", Vector3(at.x, at.y, site.reach))
	paint.set_shader_parameter(&"cam_right", _view.x)
	paint.set_shader_parameter(&"cam_up", _view.y)


# L'occhio sta sul lato della pietra verso la camera. Finché serve la corruzione segue il
# domatore; dopo guarda dove va il suo sguardo.
func _turn_eye(site: Site, at: Vector2) -> void:
	var paint: ShaderMaterial = site.eye.material_override
	var flat: Vector3 = Vector3(_view.z.x, 0.0, _view.z.z).normalized()
	site.eye.global_transform = Transform3D(_view, TerrainData.ground(terrain, at, EYE_PLACE.x) + flat * EYE_PLACE.y)
	var way: Vector2 = at.direction_to(_tamer) if site.gaze == INF else Vector2.from_angle(site.gaze)
	paint.set_shader_parameter(&"look", Vector2(way.dot(Vector2(_view.x.x, _view.x.z)), way.dot(Vector2(flat.x, flat.z))))
	paint.set_shader_parameter(&"clock", _clock)
	paint.set_shader_parameter(&"left", site.left)
	paint.set_shader_parameter(&"turned", site.fallen)


func _far_end(place: StrongholdData) -> float:
	return place.obstacle_at().distance_to(place.center) + place.radius


# Va in un salto, colpisce, e torna indietro.
func _move_helper(sim_delta: float) -> void:
	_helper_time += sim_delta
	var most: float = _helper_seconds * 2.0 + HELPER_STAY
	_helper.visible = _helper_time < most
	if not _helper.visible:
		return
	var share: float = clampf(_helper_time / _helper_seconds, 0.0, 1.0)
	if _helper_time > _helper_seconds + HELPER_STAY:
		share = clampf((most - _helper_time) / _helper_seconds, 0.0, 1.0)
	var at: Vector2 = _from.lerp(_to, share)
	_helper.position = TerrainData.ground(terrain, at, HELPER_SIZE * 0.5 + sin(share * PI) * HELPER_HEIGHT)
	_helper.flip_h = (_to - _from).dot(Vector2(_view.x.x, _view.x.z)) * (1.0 if _helper_time <= _helper_seconds + HELPER_STAY else -1.0) < 0.0


# --- Costruzione ---------------------------------------------------------------------------

func _build(place: StrongholdData) -> void:
	var site: Site = Site.new()
	site.place = place
	var at: Vector2 = place.obstacle_at()
	site.body = Node3D.new()
	site.body.position = TerrainData.ground(terrain, at, -0.1)
	add_child(site.body)
	site.body_paint = body_material.duplicate()
	site.body_paint.set_shader_parameter(&"fog_span", fog_span)
	site.body_paint.set_shader_parameter(&"tint", place.obstacle.color)
	site.parts_paint = site.body_paint.duplicate()
	if place.obstacle.kind == ZonesObstacleData.Kind.BRAMBLES:
		_add_piece(site, _knot_mesh(), Transform3D.IDENTITY, Transform3D(Basis.from_scale(Vector3(1.15, BURNT_HEIGHT, 1.15)), Vector3.ZERO))
	elif place.obstacle.kind == ZonesObstacleData.Kind.MARSH:
		_add_piece(site, _pool_mesh(at), Transform3D.IDENTITY, Transform3D(Basis.from_scale(Vector3(0.05, 1.0, 0.05)), Vector3.DOWN * 0.5))  # la pozza si prosciuga
		for k: int in SACS.size():
			var stand: Transform3D = Transform3D(Basis(Vector3.UP, k * 1.3).scaled_local(SACS[k][1]), SACS[k][0] + _drop(at, SACS[k][0]))
			_add_piece(site, _sac_mesh(), stand, Transform3D(stand.basis.scaled_local(Vector3(0.6, 0.35, 0.6)), stand.origin))
		_add_mist(site)
	elif place.obstacle.kind == ZonesObstacleData.Kind.EYE:
		# Due metà di una pietra ritta (il fulmine la spacca) e qualche sasso al piede.
		site.body.rotation.y = -(place.center - at).angle() + PI * 0.5
		for side: float in [-1.0, 1.0]:
			_add_piece(site, _stone_mesh(side), Transform3D.IDENTITY, Transform3D(Basis(Vector3.BACK, -side * 0.34), Vector3(side * 0.35, -0.15, 0.0)))
		for k: int in 4:
			var spot: Vector3 = Vector3(1.75, 0.05, 0.0).rotated(Vector3.UP, 0.5 + k * 1.75)
			var pose: Transform3D = Transform3D(Basis(Vector3.UP, k * 1.1).scaled_local(Vector3.ONE * (0.34 + 0.12 * (k % 3))), spot + _drop(at, spot.rotated(Vector3.UP, site.body.rotation.y)))
			_add_piece(site, rock_shapes[k % rock_shapes.size()], pose, pose)
		_add_eye(site)
	else:
		# Si sporge verso il centro dell'arena, e crolla da quella parte.
		site.body.rotation.y = -(at - place.center).angle()
		for k: int in CLIFF.size():
			var spot: Vector3 = CLIFF[k][0]
			var size: Vector3 = CLIFF[k][1]
			var pose: Basis = Basis(Vector3.BACK, CLIFF[k][2]) * Basis(Vector3.UP, k * 1.7).scaled_local(size)
			var far: Vector3 = Vector3(spot.x * 1.3 - spot.y * 0.95, 0.15, spot.z + (FALL_FAR if k % 2 == 0 else -FALL_FAR) * minf(spot.y / 4.0, 1.0))
			_add_piece(site, rock_shapes[k % rock_shapes.size()], Transform3D(pose, spot), Transform3D(Basis(Vector3.BACK, 1.4 + k) * Basis(Vector3.UP, k * 1.7).scaled_local(size * 0.85), far))
	site.parts = MultiMeshInstance3D.new()
	site.parts.material_override = site.parts_paint
	site.parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(site.parts)
	if place.obstacle.kind == ZonesObstacleData.Kind.BRAMBLES:
		_shape_parts(site, [_tuft_mesh()], TUFT_SIZE)
	elif place.obstacle.kind == ZonesObstacleData.Kind.MARSH:
		_shape_parts(site, [_sac_mesh()], SAC_SIZE)
	else:
		_shape_parts(site, rock_shapes, RUBBLE_SIZE)
		site.parts_paint.set_shader_parameter(&"sizes", Vector2(0.0, 1.0))
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = 0.45
	shape.bottom_radius = 0.45
	shape.height = BEAM_HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	site.beam = MeshInstance3D.new()
	site.beam.mesh = shape
	site.beam.material_override = light_material.duplicate()
	(site.beam.material_override as ShaderMaterial).set_shader_parameter(&"tint", place.obstacle.color)
	site.beam.position = TerrainData.ground(terrain, at, BEAM_HEIGHT * 0.5 + 2.0)
	add_child(site.beam)
	_sites.append(site)


# I miasmi: nuvole basse in tutta l'arena, più fitte attorno alla pozza.
func _add_mist(site: Site) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (site.place.display_name + " miasmi").hash()
	var puff: QuadMesh = QuadMesh.new()
	puff.size = Vector2.ONE
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = puff
	many.instance_count = MISTS
	for k: int in MISTS:
		var at: Vector2 = site.place.center + site.place.spread(rng.randf() * TAU, rng.randf() * 0.92)
		if k % 4 == 0:
			at = site.place.obstacle_at() + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 4.5)
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, TerrainData.ground(terrain, at)))
		many.set_instance_custom_data(k, Color(rng.randf_range(MIST_SIZE.x, MIST_SIZE.y), rng.randf(), 0.0, 0.0))
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = mist_shader
	paint.set_shader_parameter(&"tint", site.place.obstacle.color)
	paint.set_shader_parameter(&"fog_color", body_material.get_shader_parameter(&"fog_color"))
	paint.set_shader_parameter(&"fog_span", fog_span)
	site.mist = MultiMeshInstance3D.new()
	site.mist.multimesh = many
	site.mist.material_override = paint
	site.mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(site.mist)


func _add_eye(site: Site) -> void:
	var shape: QuadMesh = QuadMesh.new()
	shape.size = EYE_SIZE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = eye_shader
	paint.set_shader_parameter(&"tint", site.place.obstacle.color)
	paint.set_shader_parameter(&"fog_color", body_material.get_shader_parameter(&"fog_color"))
	paint.set_shader_parameter(&"fog_span", fog_span)
	site.eye = MeshInstance3D.new()
	site.eye.mesh = shape
	site.eye.material_override = paint
	site.eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.body.add_child(site.eye)


# Di quanto il terreno lì è più basso o più alto che al centro dell'ostacolo.
func _drop(at: Vector2, spot: Vector3) -> Vector3:
	return TerrainData.ground(terrain, at + Vector2(spot.x, spot.z)) * Vector3.UP - TerrainData.ground(terrain, at) * Vector3.UP


func _add_piece(site: Site, shape: Mesh, stand: Transform3D, fall: Transform3D) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = site.body_paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.body.add_child(piece)
	site.pieces.append(piece)
	site.stands.append(stand)
	site.falls.append(fall)


# I pezzi sparsi, sempre negli stessi posti per lo stesso luogo.
func _shape_parts(site: Site, shapes: Array[Mesh], size: Vector2) -> void:
	var place: StrongholdData = site.place
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = place.display_name.hash()
	var spots: Array[Transform3D] = []
	var tries: int = 0
	while spots.size() < PARTS and tries < PARTS * 20:
		tries += 1
		var at: Vector2 = place.center + place.spread(rng.randf() * TAU, rng.randf())
		if place.depth(at) > -PART_EDGE or at.distance_to(place.obstacle_at()) < PART_KEEP or at.distance_to(place.center + place.prize_spot) < PART_KEEP:
			continue
		if spots.any(func(one: Transform3D) -> bool: return Vector2(one.origin.x, one.origin.z).distance_to(at) < PART_KEEP):
			continue
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * rng.randf_range(size.x, size.y)), TerrainData.ground(terrain, at, -0.05)))
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = shapes[rng.randi() % shapes.size()]
	many.instance_count = spots.size()
	for k: int in spots.size():
		many.set_instance_transform(k, spots[k])
	site.parts.multimesh = many
	site.spots = spots


# Il groviglio: rami spinosi che escono da terra, si arcuano e si intrecciano.
func _knot_mesh() -> ArrayMesh:
	if _knot == null:
		_knot = _brambles(9, Vector2(1.5, 3.0), Vector2(1.6, 3.4), Vector2(0.34, 0.1), 0.42)
	return _knot


func _tuft_mesh() -> ArrayMesh:
	if _tuft == null:
		_tuft = _brambles(4, Vector2(0.5, 1.0), Vector2(0.7, 1.2), Vector2(0.13, 0.04), 0.24)
	return _tuft


# La pozza: un disco sbilenco steso sul terreno.
func _pool_mesh(at: Vector2) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for ring: int in 4:
		var row: PackedVector3Array = PackedVector3Array()
		for n: int in 18:
			var way: float = TAU * n / 18.0
			var spot: Vector3 = Vector3(cos(way), 0.0, sin(way)) * POOL_WIDTH * ring / 3.0 * (1.0 + 0.13 * sin(way * 3.0 + at.x) + 0.08 * sin(way * 5.0))
			row.append(spot + _drop(at, spot) + Vector3.UP * (0.2 if ring < 3 else 0.06))
		rings.append(row)
	for ring: int in 3:
		for n: int in 18:
			var next: int = (n + 1) % 18
			for corner: Vector3 in [rings[ring][n], rings[ring + 1][n], rings[ring][next], rings[ring][next], rings[ring + 1][n], rings[ring + 1][next]]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


# Una vescica panciuta, aperta in cima.
func _sac_mesh() -> ArrayMesh:
	if _sac != null:
		return _sac
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.62, -0.1), Vector2(0.95, 0.32), Vector2(0.98, 0.7), Vector2(0.68, 1.08), Vector2(0.36, 1.24), Vector2(0.5, 1.42), Vector2(0.28, 1.26), Vector2(0.02, 1.0)]:
		var row: PackedVector3Array = PackedVector3Array()
		for n: int in 9:
			var way: float = TAU * n / 9.0 + step.y * 0.3
			row.append(Vector3(cos(way), 0.0, sin(way)) * step.x * (1.0 + 0.1 * sin(n * 2.6 + step.y * 3.0)) + Vector3.UP * step.y)
		rows.append(row)
	for k: int in rows.size() - 1:
		for n: int in 9:
			var next: int = (n + 1) % 9
			for corner: Vector3 in [rows[k][n], rows[k + 1][n], rows[k][next], rows[k][next], rows[k + 1][n], rows[k + 1][next]]:
				tool.add_vertex(corner)
	tool.generate_normals()
	_sac = tool.commit()
	return _sac


# Mezza pietra ritta (side: da che parte), tagliata dentro a zigzag.
func _stone_mesh(side: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad: Callable = func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		for corner: Vector3 in [a, b, c, c, b, d]:
			tool.add_vertex(corner)
	for k: int in STONE_SIDE.size() - 1:
		for face: float in [-1.0, 1.0]:
			var low: Vector3 = Vector3(STONE_SIDE[k].x * side, STONE_SIDE[k].y, 0.0)
			var high: Vector3 = Vector3(STONE_SIDE[k + 1].x * side, STONE_SIDE[k + 1].y, 0.0)
			# Lo spigolo di mezzo sporge: la pietra è a sei facce.
			var deep: float = STONE_DEPTH * (1.0 - 0.12 * k)
			var deep_up: float = STONE_DEPTH * (1.0 - 0.12 * (k + 1))
			var mid: Vector3 = Vector3(low.x * 0.55, low.y, face * deep)
			var mid_up: Vector3 = Vector3(high.x * 0.55, high.y, face * deep_up)
			var cut: Vector3 = Vector3(STONE_CUT[k].x, STONE_CUT[k].y, face * deep * 1.15)
			var cut_up: Vector3 = Vector3(STONE_CUT[k + 1].x, STONE_CUT[k + 1].y, face * deep_up * 1.15)
			quad.call(low, high, mid, mid_up)
			quad.call(mid, mid_up, cut, cut_up)
			quad.call(cut, cut_up, Vector3(cut.x, cut.y, 0.0), Vector3(cut_up.x, cut_up.y, 0.0))
			if k == STONE_SIDE.size() - 2:
				quad.call(high, high, mid_up, cut_up)
				quad.call(high, cut_up, Vector3(cut_up.x, cut_up.y, 0.0), Vector3(cut_up.x, cut_up.y, 0.0))
	tool.generate_normals()
	return tool.commit()


# far: fin dove arriva un ramo; tall: quanto è alto; widths: spessore all'inizio e in punta;
# thorn: quanto sono lunghe le spine.
func _brambles(arms: int, far: Vector2, tall: Vector2, widths: Vector2, thorn: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arm: int in arms:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * arm / arms + 0.4 * sin(arm * 2.1))
		var side: Vector3 = way.cross(Vector3.UP)
		var out: float = lerpf(far.x, far.y, absf(sin(arm * 1.7)))
		var up: float = lerpf(tall.x, tall.y, absf(cos(arm * 2.3)))
		var spine: PackedVector3Array = PackedVector3Array()
		for n: int in TUBE_STEPS:
			var t: float = float(n) / (TUBE_STEPS - 1)
			spine.append(way * lerpf(-out * 0.35, out, t) + side * sin(t * 5.0 + arm) * out * 0.28 + Vector3.UP * (sin(t * PI * 0.86) * up - 0.2))
		var rings: Array[PackedVector3Array] = []
		for n: int in TUBE_STEPS:
			var along: Vector3 = (spine[mini(n + 1, TUBE_STEPS - 1)] - spine[maxi(n - 1, 0)]).normalized()
			var across: Vector3 = along.cross(Vector3.FORWARD if absf(along.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
			var width: float = lerpf(widths.x, widths.y, float(n) / (TUBE_STEPS - 1))
			var ring: PackedVector3Array = PackedVector3Array()
			for s: int in TUBE_SIDES:
				ring.append(spine[n] + across.rotated(along, TAU * s / TUBE_SIDES) * width)
			rings.append(ring)
			# Una spina per giro, ogni volta da un'altra parte.
			var out_way: Vector3 = across.rotated(along, n * 2.4 + arm)
			var foot: Vector3 = spine[n] + out_way * width * 0.7
			var base: PackedVector3Array = PackedVector3Array([foot + along * thorn * 0.3, foot - along * thorn * 0.3 + along.cross(out_way) * thorn * 0.25, foot - along * thorn * 0.3 - along.cross(out_way) * thorn * 0.25])
			for s: int in 3:
				for corner: Vector3 in [base[s], base[(s + 1) % 3], foot + (out_way + along * 0.4) * thorn]:
					tool.add_vertex(corner)
		for n: int in rings.size() - 1:
			for s: int in TUBE_SIDES:
				var next: int = (s + 1) % TUBE_SIDES
				for corner: Vector3 in [rings[n][s], rings[n + 1][s], rings[n][next], rings[n][next], rings[n + 1][s], rings[n + 1][next]]:
					tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## Da collegare al segnale light_changed di ZonesDay: la foschia lontana.
func on_light_changed(look: ZonesHourData) -> void:
	body_material.set_shader_parameter(&"fog_color", look.fog)
	for site: Site in _sites:
		for part: GeometryInstance3D in [site.mist, site.eye]:
			if part != null:
				(part.material_override as ShaderMaterial).set_shader_parameter(&"fog_color", look.fog)

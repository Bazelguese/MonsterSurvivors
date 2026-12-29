class_name ZonesMoor
extends Node3D
## La brughiera da vedere (docs/PIANO_ZONE.md): dà ai materiali i posti, i sentieri e
## l'ora, semina piante e rocce, disegna gli otto luoghi (ZonesLandmarks) e fa correre
## l'onda del verde quando una roccaforte è libera. La terra è sempre uguale e nasce
## subito; stendardi e tana arrivano col sorteggio. Il terreno lo disegna l'Arena, col
## materiale moor_ground. Solo disegno: niente qui ferma qualcuno.

## Le costruzioni dei luoghi: dove (x, z), e quanto posto libero vogliono attorno.
signal solids_built(solids: PackedVector3Array)
## Rocce e pezzi delle costruzioni com'è davvero grosso ognuno: un cubo di lato 1 portato al suo posto. Per chi
## deve sapere cosa sta in mezzo a uno sguardo (CardScene).
signal boxed(from: StringName, boxes: Array[Transform3D])
## Dove sbuca il gigante sprofonda tutto: di quanto spostare chi disegna il resto (attività, ostacoli, altari).
signal sank(by: Vector3)

## Falso = terra intatta: niente passerelle né segni incisi sulle pietre (il Bosco vecchio).
@export var is_built: bool = true
@export var config: ZonesConfig
@export var terrain: TerrainData
@export var arena: ArenaConfig
@export var ground_material: ShaderMaterial
@export var plant_material: ShaderMaterial
@export var banner_material: ShaderMaterial
@export var oak_material: ShaderMaterial
@export var rock_material: ShaderMaterial
@export var stone_material: ShaderMaterial
@export var wood_material: ShaderMaterial
@export var iron_material: ShaderMaterial
@export var shell_material: ShaderMaterial
@export var dead_material: ShaderMaterial
@export var reed_material: ShaderMaterial
## Le forme delle rocce (dal forno delle mappe): prima quelle in piedi del
## Cerchio, poi i massi.
@export var standing_shapes: Array[Mesh] = []
@export var boulder_shapes: Array[Mesh] = []
@export var iron_shapes: Array[Mesh] = []
@export var shade_shader: Shader
## Il fondo oltre la mappa: ha il colore della foschia.
@export var sky: Environment
## Da che distanza comincia la foschia, e dove è piena.
@export var fog_span: Vector2 = Vector2(30.0, 66.0)

const SEED: int = 11
## Le piante stanno in riquadri che si ripetono: lato, quanti diversi, quante in ognuno.
const PATCH: float = 40.0
const PATCH_KINDS: int = 4
const PATCH_PLANTS: int = 560
## Quanto misura il prato battuto in mezzo a ogni luogo, nell'ordine di Landmark.
const COURTS: PackedFloat32Array = [15.0, 8.0, 13.0, 15.0, 4.0, 15.0, 5.0, 12.0, 14.0]
## Uno stendardo ogni tante unità di bordo.
const BANNER_STEP: float = 8.3
const SCATTERED_ROCKS: int = 170
## Oltre il bordo si vede ancora terra per tante unità, poi nebbia.
const SKIRT: float = 40.0
## Quanto posto lascia un altare attorno ai cocci sparsi, e dal bordo delle pozze.
const LOOSE_ROOM: float = 2.2
const POOL_ROOM: float = 2.5
const BORDER_STEP: float = 6.5
## Da che parte cade l'ombra delle rocce, per ogni unità di altezza.
const SHADOW_WAY: Vector2 = Vector2(0.62, 0.36)
## Quanto corre l'onda del verde (unità al secondo, all'inizio e poi) e dove si ferma.
const WAVE_SPEED: Vector2 = Vector2(9.0, 24.0)
const WAVE_END: float = 55.0
## Ai materiali si danno solo i luoghi e i sentieri più vicini al domatore (gli altri sono
## nella nebbia): quanti, come in moor.gdshaderinc, e ogni quanti passi si rifà la scelta.
const NEAR_PLACES: int = 5
const NEAR_ROADS: int = 10
const NEAR_STEP: float = 6.0
const POOLS: int = 9
## Di quanto e in quanti secondi sprofondano le costruzioni dove sbuca il gigante.
const SINKS: float = 24.0
const SINK_SECONDS: float = 1.7

var _materials: Array[ShaderMaterial] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _clock: float = 0.0
var _flash: float = 0.0
var _sim_speed: float = 1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _reach: PackedFloat32Array = PackedFloat32Array()
# Le strade libere, e quanto è largo il loro verde.
var _green: Dictionary[Vector4, float] = {}
var _freeing: PackedByteArray = PackedByteArray()
var _pools: Array[Vector4] = []
# Le arene con l'ostacolo rotto: il terreno nuovo, e fin dove è arrivata l'onda.
var _grounds: Dictionary[int, ZonesGroundData] = {}
var _spread: Dictionary[int, float] = {}
var _walker: Vector2 = Vector2.ZERO
var _shown_arena: int = -1  # l'arena cambiata che si disegna
var _told_at: Vector2 = Vector2.INF
var _shade_paint: ShaderMaterial = ShaderMaterial.new()
# Dove è sbucato il gigante, e a che punto è quello che sprofonda (0-1).
var _hollow: Vector2 = Vector2.INF
var _sunk: float = 0.0
# Chi arriva col buio: le costruzioni spariscono tutte insieme, quando la luna è spenta da tanto.
var _sinks_in: float = 0.0
## I pezzi delle costruzioni, di lato 1.
var block: BoxMesh = BoxMesh.new()
var beam: BoxMesh = BoxMesh.new()
var roof: CylinderMesh = CylinderMesh.new()
var branch: CylinderMesh = CylinderMesh.new()
var shell: SphereMesh = SphereMesh.new()
# Il materiale di una forma che non è roccia.
var _cover: Dictionary[Mesh, ShaderMaterial] = {}
# Le rocce da mettere: forma -> le loro posizioni; quelle del Cerchio col segno.
var _rocks: Dictionary[Mesh, Array] = {}
var _signed: Dictionary[Mesh, bool] = {}
var _faces: Dictionary[Mesh, PackedVector3Array] = {}
var _shadow: SurfaceTool = SurfaceTool.new()
var _marks: ZonesLandmarks = ZonesLandmarks.new()
var _solids: PackedVector3Array = PackedVector3Array()
var _noting: bool = false
var _boxes: Array[Transform3D] = []
## Cocci e travi sparsi: ci si può stare accanto. Lo accende chi costruisce (ZonesLandmarks).
var loose: bool = false


func _ready() -> void:
	_rng.seed = SEED
	_materials = [ground_material, plant_material, banner_material, oak_material, rock_material, stone_material, wood_material, iron_material, shell_material, dead_material, reed_material, _shade_paint]
	_shade_paint.shader = shade_shader
	_shade_paint.render_priority = -1
	for material: ShaderMaterial in _materials:
		TerrainData.teach(terrain, material)
		material.set_shader_parameter(&"half_side", arena.size * 0.5)
		material.set_shader_parameter(&"fog_span", fog_span)
		material.set_shader_parameter(&"storm", Vector4.ZERO)
		material.set_shader_parameter(&"sunk", Vector4.ZERO)
	on_grass_parted(Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"storm_flash", 0.0)
	for material: ShaderMaterial in [ground_material, plant_material]:
		material.set_shader_parameter(&"quarter_kind", -1)
	roof.top_radius = 0.0
	roof.bottom_radius = 1.0
	roof.height = 1.0
	roof.radial_segments = 9
	branch.top_radius = 0.28
	branch.bottom_radius = 0.5
	branch.height = 1.0
	branch.radial_segments = 6
	branch.rings = 0
	shell.is_hemisphere = true
	shell.height = 1.0
	shell.radius = 1.0
	shell.radial_segments = 10
	shell.rings = 5
	for mesh: Mesh in [beam, roof, branch]:
		_cover[mesh] = wood_material
	_cover[shell] = shell_material
	_cover[block] = stone_material
	for mesh: Mesh in iron_shapes:
		_cover[mesh] = iron_material
	_marks.moor = self
	_marks.rng = _rng
	_shadow.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_skirt()
	_noting = true
	for place: StrongholdData in config.places:
		_marks.build(place)
	_noting = false
	solids_built.emit(_solids)
	_scatter_rocks()
	_lay_rocks()
	_plant_patches()
	_pools.resize(POOLS)
	_tell_pools()
	# I materiali sono gli stessi da una partita all'altra.
	for material: ShaderMaterial in [ground_material, plant_material]:
		material.set_shader_parameter(&"arena_wave", Vector3.ZERO)
	_tell_view()


## Da ZonesDraw: gli stendardi delle roccaforti e la tana.
func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_reach.resize(config.strongholds.size())
	_freeing.resize(config.strongholds.size())
	_marks.lair(config.lair, config.lair_radius)
	_lay_rocks()
	_plant_banners()
	_tell_places()
	_tell_quarter()


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"clock", _clock)
	var moved: bool = false
	for k: int in _reach.size():
		if _freeing[k] == 1 and _reach[k] < WAVE_END:
			_reach[k] = grown(_reach[k], delta)
			moved = true
		elif _freeing[k] == 2 and _reach[k] > 0.0:
			_reach[k] = maxf(_reach[k] - delta * WAVE_SPEED.y, 0.0)
			moved = true
	for k: int in _spread:
		if _spread[k] < WAVE_END:
			_spread[k] = grown(_spread[k], delta)
			moved = true
	if moved:
		_tell_places()
	var widens: bool = false
	for road: Vector4 in _green:
		if _green[road] < config.road_half:
			_green[road] = minf(_green[road] + delta * config.road_half / config.road_seconds, config.road_half)
			widens = true
	if widens:
		_tell_roads()
	if _sinks_in > 0.0:
		_sinks_in -= delta * _sim_speed
	elif _hollow != Vector2.INF and _sunk < 1.0:
		_sunk = 1.0 if _is_dark() else minf(_sunk + delta * _sim_speed / SINK_SECONDS, 1.0)
		var down: float = SINKS * _sunk * _sunk
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"sunk", Vector4(_hollow.x, _hollow.y, config.lair_radius, down))
		sank.emit(Vector3.DOWN * down)


## Un'onda che corre: parte piano e accelera.
static func grown(reach: float, delta: float) -> float:
	return minf(reach + delta * lerpf(WAVE_SPEED.x, WAVE_SPEED.y, minf(reach / 20.0, 1.0)), WAVE_END)


## Da collegare al segnale ground_changed di ZonesObstacles: l'onda parte dall'ostacolo.
func on_ground_changed(index: int, ground: ZonesGroundData, _life_lost: float) -> void:
	_grounds[index] = ground
	_spread[index] = 0.01


## Da ZonesObstacles: fin dove è arrivata la scossa, e da che parte guarda lo sguardo. Si
## vedono solo nell'arena disegnata adesso.
func on_shock_moved(index: int, _from: float, to: float) -> void:
	if index == _shown_arena:
		_tell_grounds(&"arena_shock", to)


func on_gaze_moved(index: int, angle: float) -> void:
	if index == _shown_arena:
		_tell_grounds(&"arena_gaze", Vector2(angle, _grounds[index].gaze_width))


## Da ZonesGiant: sbuca qui. Mentre la terra trema, dentro l'anello sprofonda ogni costruzione: la battaglia
## ha il campo libero, come nella tana.
func on_surfaced(center: Vector2) -> void:
	_hollow = center
	_sinks_in = config.boss.body.rise_blink.x if _is_dark() else 0.0
	_solids = solids_around(center)
	solids_built.emit(_solids)


## Da collegare al segnale grass_parted della scena dell'evoluzione: erba e canne si aprono davanti a chi evolve.
func on_grass_parted(at: Vector2, way: Vector2, radius: float, amount: float) -> void:
	for material: ShaderMaterial in [plant_material, reed_material, banner_material]:
		material.set_shader_parameter(&"parted", Vector4(at.x, at.y, radius, amount))
		material.set_shader_parameter(&"parted_way", way)
	# Se non c'era un lato libero, la pietra che resta in mezzo si apre anche lei.
	for material: ShaderMaterial in [rock_material, stone_material, wood_material, iron_material, shell_material]:
		material.set_shader_parameter(&"parted_at", TerrainData.ground(terrain, at, 0.7))
		material.set_shader_parameter(&"parted_wide", radius * 0.75 * amount)


func _is_dark() -> bool:
	return config.boss != null and config.boss.body != null and config.boss.body.comes_in_dark()


## Le costruzioni che restano se sbuca qui, più l'anello di massi che si alza (ZonesLairView).
func solids_around(center: Vector2) -> PackedVector3Array:
	var left: PackedVector3Array = PackedVector3Array()
	for solid: Vector3 in _solids:
		if center.distance_to(Vector2(solid.x, solid.y)) >= config.lair_radius:
			left.append(solid)
	for n: int in ZonesLairView.RING_ROCKS:
		var rock: Vector2 = center + Vector2.from_angle(TAU * n / ZonesLairView.RING_ROCKS) * (config.lair_radius + 0.6)
		left.append(Vector3(rock.x, rock.y, ZonesLairView.RING_SIZE.x * 0.6))
	return left


## Quanto è cambiata l'arena di una roccaforte: fin dove è arrivata l'onda (per le prove).
func changed_reach(index: int) -> float:
	return _spread.get(index, 0.0)


## Da collegare al segnale flames_moved di ZonesQuarter (null = niente più fuoco).
func on_flames_moved(fire: ZonesFire) -> void:
	for material: ShaderMaterial in _changing():
		material.set_shader_parameter(&"fire_lines", fire.lines if fire != null else Vector3.ONE * -1000.0)
		if fire != null:
			material.set_shader_parameter(&"fire_road", Vector4(fire.way.x, fire.way.y, fire.from, fire.length))
			material.set_shader_parameter(&"fire_look", Vector2(fire.depth, fire.quarter.chance))


# Chi cambia con l'arena di un ostacolo rotto e col quarto: la terra e quello che ci cresce.
func _changing() -> Array[ShaderMaterial]:
	return [ground_material, plant_material]


# La sola terra.
func _grounds_shown() -> Array[ShaderMaterial]:
	return [ground_material]


func _tell_grounds(name_: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _grounds_shown():
		material.set_shader_parameter(name_, value)


# Il quarto che cambia: solo terra e piante.
func _tell_quarter() -> void:
	var quarter: ZonesQuarterData = config.quarter
	if quarter == null:
		return
	for material: ShaderMaterial in _changing():
		material.set_shader_parameter(&"quarter_kind", quarter.kind)
		material.set_shader_parameter(&"quarter_area", quarter.sides(arena.size))
		material.set_shader_parameter(&"quarter_soil", quarter.soil)
		material.set_shader_parameter(&"quarter_low", quarter.low)
		material.set_shader_parameter(&"quarter_high", quarter.high)
		material.set_shader_parameter(&"quarter_glow", quarter.glow)
		material.set_shader_parameter(&"quarter_leaf_low", quarter.leaf_low)
		material.set_shader_parameter(&"quarter_leaf_high", quarter.leaf_high)


## Da collegare al segnale light_changed di ZonesDay: i colori dell'ora.
func on_light_changed(look: ZonesHourData) -> void:
	sky.background_color = look.fog
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"fog_color", look.fog)
		material.set_shader_parameter(&"cloud_dark", look.cloud_dark)
		material.set_shader_parameter(&"day_tint", look.tint_light())
	for material: ShaderMaterial in [ground_material, plant_material, banner_material, reed_material]:
		material.set_shader_parameter(&"free_low", look.free_low)
		material.set_shader_parameter(&"free_high", look.free_high)
	for field: StringName in [&"soil", &"grass_low", &"grass_high", &"path_color", &"free_bloom"]:
		ground_material.set_shader_parameter(field, look.get(field))
	for field: StringName in [&"leaf_low", &"leaf_high", &"flower"]:
		plant_material.set_shader_parameter(field, look.get(field))
	for material: ShaderMaterial in [plant_material, reed_material]:
		material.set_shader_parameter(&"free_flower", look.free_bloom)
	for material: ShaderMaterial in [rock_material, stone_material, wood_material, iron_material]:
		material.set_shader_parameter(&"free_moss", look.free_high)
	for material: ShaderMaterial in [rock_material, stone_material]:
		material.set_shader_parameter(&"moss", look.moss)


## Da collegare al segnale storm_moved di ZonesStorm: l'ombra delle nuvole.
func on_storm_moved(center: Vector2, radius: float, strength: float) -> void:
	var at: Vector4 = Vector4(center.x, center.y, radius, strength) if strength > 0.0 else Vector4.ZERO
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"storm", at)


## Da collegare al segnale flash_changed di ZonesStormView.
func on_flash_changed(light: float) -> void:
	if light == _flash:
		return
	_flash = light
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"storm_flash", light)


## Da collegare al segnale stronghold_freed di ZonesWar.
func on_stronghold_freed(index: int) -> void:
	_freeing[index] = 1


## Da collegare al segnale stronghold_retaken di ZonesWar: il verde si ritira e gli stendardi tornano.
func on_stronghold_retaken(index: int, _size: int) -> void:
	_freeing[index] = 2
	_reach[index] = minf(_reach[index], config.strongholds[index].half_length() * 1.5)


## Da collegare al segnale sim_speed_changed del Tempo: vento, acqua e nuvole.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale roads_changed di ZonesRoads: quelli nuovi diventano verdi piano piano.
func on_roads_changed(roads: Array[Vector4]) -> void:
	var before: Dictionary[Vector4, float] = _green
	_green = {}
	for road: Vector4 in roads:
		_green[road] = before.get(road, 0.0)
	_tell_roads()


## Quanto è largo il verde di un tratto (per le prove).
func green_of(road: Vector4) -> float:
	return _green.get(road, 0.0)


# Solo i più vicini al domatore, come posti e sentieri.
func _tell_roads() -> void:
	var near: Array[Vector4] = []
	near.assign(_green.keys())
	near.sort_custom(func(a: Vector4, b: Vector4) -> bool: return _to_road(_walker, a) < _to_road(_walker, b))
	near.resize(mini(near.size(), NEAR_ROADS))
	var wide: PackedFloat32Array = PackedFloat32Array()
	for road: Vector4 in near:
		wide.append(_green[road] if _green[road] < config.road_half else -config.road_half)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"green_count", near.size())
		if not near.is_empty():
			material.set_shader_parameter(&"green_roads", near)
			material.set_shader_parameter(&"green_wide", wide)


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_tell_view()


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_tell_view()


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(at: Vector3) -> void:
	plant_material.set_shader_parameter(&"walker", Vector2(at.x, at.z))
	for material: ShaderMaterial in [rock_material, stone_material, wood_material, iron_material, shell_material]:
		material.set_shader_parameter(&"walker_at", at + Vector3.UP * 0.9)
	_walker = Vector2(at.x, at.z)
	if _walker.distance_to(_told_at) > NEAR_STEP:
		_tell_places()


## Da collegare al segnale pool_changed di ZonesTricks: la pozza più vicina a quel punto
## bolle (sotto zero), è di fango (1) o si asciuga (2).
func on_pool_changed(at: Vector2, state: float) -> void:
	for k: int in _pools.size():
		if _pools[k].z > 0.0 and at.distance_to(Vector2(_pools[k].x, _pools[k].y)) < 0.5:
			_pools[k].w = state
			_tell_pools()
			return


## Fin dove è arrivato il verde attorno a una roccaforte (per le prove).
func freed_reach(index: int) -> float:
	return _reach[index]


func _tell_pools() -> void:
	ground_material.set_shader_parameter(&"pools", _pools)


func _tell_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	for material: ShaderMaterial in [plant_material, banner_material, oak_material, dead_material, reed_material]:
		material.set_shader_parameter(&"cam_right", view.x)
		material.set_shader_parameter(&"cam_up", view.y)


func _tell_places() -> void:
	_told_at = _walker
	var places: Array[Vector4] = [Vector4(config.lair.x, config.lair.y, config.lair_radius, 0.0)]
	for start: Vector2 in config.starts:
		places.append(Vector4(start.x, start.y, config.start_radius, 0.0))
	for place: StrongholdData in config.quiet_places():
		places.append(Vector4(place.center.x, place.center.y, COURTS[place.landmark], 0.0))
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		places.append(Vector4(place.center.x, place.center.y, COURTS[place.landmark], _reach[k]))
	places.sort_custom(func(a: Vector4, b: Vector4) -> bool: return _walker.distance_to(Vector2(a.x, a.y)) < _walker.distance_to(Vector2(b.x, b.y)))
	places.resize(NEAR_PLACES)
	var roads: Array[Vector4] = config.paths.duplicate()
	roads.sort_custom(func(a: Vector4, b: Vector4) -> bool: return _to_road(_walker, a) < _to_road(_walker, b))
	roads.resize(NEAR_ROADS)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"places", places)
		material.set_shader_parameter(&"place_count", NEAR_PLACES)
		material.set_shader_parameter(&"roads", roads)
		material.set_shader_parameter(&"road_count", NEAR_ROADS)
	_tell_roads()
	_tell_ground()


# Di arene cambiate se ne disegna una sola, la più vicina: le altre sono nella nebbia.
func _tell_ground() -> void:
	var best: int = -1
	for k: int in _grounds:
		if best < 0 or config.strongholds[k].depth(_walker) < config.strongholds[best].depth(_walker):
			best = k
	if best < 0:
		return
	if best != _shown_arena:
		_shown_arena = best
		_tell_grounds(&"arena_shock", 0.0)
		_tell_grounds(&"arena_gaze", Vector2.ZERO)
	var place: StrongholdData = config.strongholds[best]
	var from: Vector2 = place.obstacle_at()
	for material: ShaderMaterial in _changing():
		material.set_shader_parameter(&"arena_shape", Vector4(place.center.x, place.center.y, place.radius, place.half_width if place.half_width > 0.0 else place.radius))
		material.set_shader_parameter(&"arena_turn", deg_to_rad(place.turn))
		material.set_shader_parameter(&"arena_wave", Vector3(from.x, from.y, _spread[best]))
		material.set_shader_parameter(&"arena_dark", _grounds[best].soil_dark)
		material.set_shader_parameter(&"arena_light", _grounds[best].soil_light)
		material.set_shader_parameter(&"arena_glow", _grounds[best].glow)
	_tell_grounds(&"arena_pattern", _grounds[best].pattern)


func _to_road(at: Vector2, road: Vector4) -> float:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(road.x, road.y), Vector2(road.z, road.w)))


# --- Terra, piante e stendardi --------------------------------------------------------

# La terra oltre il bordo, che finisce nella nebbia.
func _build_skirt() -> void:
	var half: float = arena.size * 0.5
	for side: Rect2 in [Rect2(-half - SKIRT, -half - SKIRT, arena.size + SKIRT * 2.0, SKIRT), Rect2(-half - SKIRT, half, arena.size + SKIRT * 2.0, SKIRT),
			Rect2(-half - SKIRT, -half, SKIRT, arena.size), Rect2(half, -half, SKIRT, arena.size)]:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = side.size
		var center: Vector2 = side.get_center()
		_show(plane, ground_material, Vector3(center.x, 0.0, center.y))


func _plant_patches() -> void:
	var kinds: Array[MultiMesh] = []
	for n: int in PATCH_KINDS:
		var plants: Array[Array] = []
		for k: int in PATCH_PLANTS:
			plants.append([Vector2(_rng.randf(), _rng.randf()) * PATCH - Vector2.ONE * PATCH * 0.5] + _plant_look())
		kinds.append(_plants(plants))
	var count: int = roundi(arena.size / PATCH)
	for j: int in count:
		for i: int in count:
			var at: Vector2 = (Vector2(i, j) + Vector2.ONE * 0.5) * PATCH - Vector2.ONE * arena.size * 0.5
			_show_many(kinds[(i * 3 + j * 5 + (i * j) % 3) % PATCH_KINDS], plant_material, Vector3(at.x, 0.0, at.y))


# Casella e grandezza di una pianta a caso.
func _plant_look() -> Array:
	var r: float = _rng.randf()
	if r < 0.26:
		return [0, _rng.randf_range(1.2, 1.7)]
	if r < 0.46:
		return [1, _rng.randf_range(1.2, 1.6)]
	if r < 0.68:
		return [2 + _rng.randi() % 2, _rng.randf_range(1.2, 1.7)]
	if r < 0.73:
		return [5, _rng.randf_range(1.2, 1.6)]
	if r > 0.996:
		return [7, _rng.randf_range(3.0, 4.2)]
	return [4, _rng.randf_range(1.0, 1.4)]


# Gli stendardi sul bordo di ogni roccaforte: spariscono quando è libera.
func _plant_banners() -> void:
	for place: StrongholdData in config.strongholds:
		var flags: Array[Array] = []
		var last: Vector2 = Vector2.INF
		for n: int in 361:
			var at: Vector2 = place.rim(deg_to_rad(n))
			if at.distance_to(last) >= BANNER_STEP and (n < 180 or at.distance_to(flags[0][0]) > BANNER_STEP * 0.6):
				last = at
				flags.append([at + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)), 6, _rng.randf_range(2.6, 3.3)])
		plant(flags, banner_material, place.center)


# Un gruppo di riquadri: ogni pianta è [dove, casella, grandezza].
func _plants(list: Array[Array]) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = list.size()
	var reach: float = 1.0
	for k: int in list.size():
		var at: Vector2 = list[k][0]
		var size: float = list[k][2]
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)))
		many.set_instance_custom_data(k, Color(float(list[k][1]), size, float(_rng.randi() % 2), _rng.randf()))
		reach = maxf(reach, maxf(absf(at.x), absf(at.y)) + size)
	many.custom_aabb = AABB(Vector3(-reach, -1.0, -reach), Vector3(reach * 2.0, 22.0, reach * 2.0))
	return many


# --- Luoghi e rocce -------------------------------------------------------------------

func _note(at: Vector2, room: float) -> void:
	if _noting:
		_solids.append(Vector3(at.x, at.y, room))


## Piante messe a mano, ognuna [dove rispetto al centro, casella, grandezza].
func plant(list: Array[Array], material: ShaderMaterial, center: Vector2) -> void:
	_show_many(_plants(list), material, Vector3(center.x, 0.0, center.y))


## Una pozza sul terreno: d'acqua calda, o di fango.
func pool(at: Vector2, radius: float, is_mud: bool) -> void:
	_pools.append(Vector4(at.x, at.y, radius, 1.0 if is_mud else 0.0))
	_note(at, radius + POOL_ROOM)


func _scatter_rocks() -> void:
	var half: float = arena.size * 0.5
	for n: int in SCATTERED_ROCKS:
		var at: Vector2 = Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half)) * 0.97
		if not _is_open(at):
			continue
		var size: float = _rng.randf_range(0.8, 1.9)
		for k: int in _rng.randi_range(1, 3):
			var aside: Vector2 = Vector2(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.4, 1.4)) * minf(k, 1.0)
			rock(boulder_shapes[_rng.randi() % boulder_shapes.size()], at + aside, _rng.randf() * TAU, Vector3.ONE * size * (1.0 if k == 0 else 0.6))
	# Massi lungo il bordo: si capisce perché ci si ferma.
	var along: float = -half
	while along < half:
		for corner: Vector2 in [Vector2(along, -half), Vector2(along, half), Vector2(-half, along), Vector2(half, along)]:
			var out: Vector2 = Vector2(signf(corner.x) if absf(corner.x) == half else 0.0, signf(corner.y) if absf(corner.y) == half else 0.0)
			rock(boulder_shapes[_rng.randi() % boulder_shapes.size()], corner + out * _rng.randf_range(0.5, 3.5), _rng.randf() * TAU, Vector3(2.6, _rng.randf_range(1.6, 3.2), 2.4) * _rng.randf_range(0.8, 1.3))
		along += BORDER_STEP


# Un punto lontano da luoghi, tana, partenza e sentieri.
func _is_open(at: Vector2) -> bool:
	return not (Array(config.lairs).any(func(lair: Vector2) -> bool: return at.distance_to(lair) < config.lair_radius + 14.0)
			or Array(config.starts).any(func(start: Vector2) -> bool: return at.distance_to(start) < config.start_radius + 6.0)
			or config.places.any(func(place: StrongholdData) -> bool: return place.depth(at) < 3.0)
			or config.paths.any(func(road: Vector4) -> bool: return _to_road(at, road) < 9.0))


func rock(shape: Mesh, at: Vector2, turn: float, size: Vector3, is_signed: bool = false) -> void:
	_signed[shape] = is_signed
	piece(shape, at, 0.0, Basis(Vector3.UP, turn).scaled_local(size), true)


## Un pezzo qualunque, alzato da terra di up; senza ombra se la fa il gruppo (shade).
func piece(shape: Mesh, at: Vector2, up: float, pose: Basis, has_shadow: bool) -> void:
	if not _rocks.has(shape):
		_rocks[shape] = []
	_rocks[shape].append(Transform3D(pose, TerrainData.ground(terrain, at, up)))
	_note(at, LOOSE_ROOM if loose else config.altar_room)
	if not has_shadow:
		return
	if not _faces.has(shape):
		_faces[shape] = shape.get_faces()
	var corners: PackedVector3Array = PackedVector3Array()
	for corner: Vector3 in _faces[shape]:
		corners.append(pose * corner + Vector3.UP * up)
	shade(at, corners)


## L'ombra: la sagoma stesa a terra, dalla parte delle ombre degli sprite. I punti sono
## rispetto ad at, con l'altezza contata dal terreno.
func shade(at: Vector2, corners: PackedVector3Array) -> void:
	var flat: PackedVector2Array = PackedVector2Array()
	for corner: Vector3 in corners:
		if corner.y > -0.1:
			flat.append(Vector2(corner.x, corner.z) + SHADOW_WAY * corner.y)
	var hull: PackedVector2Array = Geometry2D.convex_hull(flat)
	if hull.size() < 3:
		return
	var middle: Vector2 = Vector2.ZERO
	for k: int in hull.size() - 1:
		middle += hull[k] / (hull.size() - 1)
	for k: int in hull.size() - 1:
		for corner: Vector2 in [middle, hull[k], hull[k + 1]]:
			_shadow.add_vertex(TerrainData.ground(terrain, at + corner, 0.06))


# Un MultiMesh per forma, e tutte le ombre in un pezzo solo; poi si riparte da vuoto.
func _lay_rocks() -> void:
	for shape: Mesh in _rocks:
		_boxes.append_array(SightLine.boxes_of(shape, _rocks[shape]))
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = shape
		many.instance_count = _rocks[shape].size()
		for k: int in _rocks[shape].size():
			many.set_instance_transform(k, _rocks[shape][k])
			many.set_instance_custom_data(k, Color(1.0 if _signed.get(shape, false) else 0.0, 0.0, 0.0))
		_show_many(many, _cover.get(shape, rock_material), Vector3.ZERO)
	boxed.emit(name, _boxes)
	_show(_shadow.commit(), _shade_paint, Vector3.ZERO)
	_rocks.clear()
	_shadow.clear()
	_shadow.begin(Mesh.PRIMITIVE_TRIANGLES)


func _show(mesh: Mesh, material: Material, at: Vector3) -> void:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	_add(view, material, at)


func _show_many(many: MultiMesh, material: Material, at: Vector3) -> void:
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	_add(view, material, at)


func _add(view: GeometryInstance3D, material: Material, at: Vector3) -> void:
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = at
	add_child(view)

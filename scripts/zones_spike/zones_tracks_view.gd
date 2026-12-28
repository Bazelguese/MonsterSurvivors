class_name ZonesTracksView
extends Node3D
## Partendo da soli, le file di impronte che dai piedi del domatore portano alle creature: una fila
## per creatura, col disegno della sua linea (tools/track_prints.py) e il colore del suo elemento. Si
## spengono quando non portano più a niente. Solo disegno: cosa succede lo dice ZonesFirst.

@export var solo: ZonesSoloConfig
@export var terrain: TerrainData
## Un materiale da copiare per ogni fila.
@export var material: ShaderMaterial

const SHEET_COLUMNS: int = 4
const HEIGHT: float = 30.0

var _views: Array[MultiMeshInstance3D] = []
var _paths: Array[PackedVector2Array] = []
var _placed: Array[Array] = []
var _drawings: PackedInt32Array = PackedInt32Array()
var _strengths: PackedFloat32Array = PackedFloat32Array()
var _tracks: Array[ZonesFirst.Track] = []
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _look: ZonesHourData


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	for k: int in _views.size():
		var there: bool = k < _tracks.size() and _tracks[k].is_there()
		_strengths[k] = move_toward(_strengths[k], 1.0 if there else 0.0, 1.0 if there else sim_delta / solo.print_fade)
		_views[k].visible = _strengths[k] > 0.0
		if _views[k].visible:
			var paint: ShaderMaterial = _views[k].material_override
			paint.set_shader_parameter(&"strength", _strengths[k])
			paint.set_shader_parameter(&"drawn", _clock * solo.print_reveal)
			paint.set_shader_parameter(&"glow_at", _clock * solo.print_glow_speed)


func on_run_drawn(drawn: ZonesConfig) -> void:
	for view: MultiMeshInstance3D in _views:
		view.queue_free()
	_views = []
	_paths = []
	_placed = []
	_drawings = PackedInt32Array()
	_strengths = PackedFloat32Array()
	_clock = 0.0
	for k: int in drawn.first_kinds.size():
		_lay(drawn.start, drawn.first_spots[k], drawn.first_kinds[k], k)
	_light()


func on_tracks_changed(tracks: Array[ZonesFirst.Track], _chosen: int) -> void:
	_tracks = tracks


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Durante una scena (l'ingresso nella tana) il campo è solo suo.
func on_staged_changed(active: bool) -> void:
	visible = not active


## Da ZonesDay: la luce di quest'ora.
func on_light_changed(look: ZonesHourData) -> void:
	_look = look
	_light()


## Per le prove.
func path(k: int) -> PackedVector2Array:
	return _paths[k]


func placed(k: int) -> Array[Transform3D]:
	return _placed[k]


func drawing(k: int) -> int:
	return _drawings[k]


func strength(k: int) -> float:
	return _strengths[k]


func clock() -> float:
	return _clock


## Dove passa la strada della fila k, a gone unità dalla partenza.
static func road(gone: float, from: Vector2, to: Vector2, k: int, numbers: ZonesSoloConfig) -> Vector2:
	var far: float = from.distance_to(to) - numbers.print_to
	var share: float = clampf((gone - numbers.print_from) / (far - numbers.print_from), 0.0, 1.0)
	var across: Vector2 = from.direction_to(to).orthogonal() * (1.0 if k % 2 == 0 else -1.0)
	return from + from.direction_to(to) * gone + across * sin(share * TAU) * sin(share * PI) * numbers.print_sway


# Una fila: piega prima da una parte e poi dall'altra, a passi uguali.
func _lay(from: Vector2, to: Vector2, kind: EnemyData, side: int) -> void:
	var far: float = from.distance_to(to) - solo.print_to
	var spot: Callable = road.bind(from, to, side, solo)
	var spots: PackedVector2Array = PackedVector2Array([spot.call(solo.print_from)])
	var gone: float = solo.print_from
	while true:
		# Il passo si misura sulla curva, non sulla linea dritta.
		var next: float = gone + solo.print_step
		for _again: int in 3:
			next = gone + (next - gone) * solo.print_step / spots[-1].distance_to(spot.call(next))
		if next > far:
			break
		gone = next
		spots.append(spot.call(gone))
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * solo.print_step
	plane.subdivide_width = 2
	plane.subdivide_depth = 2
	many.mesh = plane
	many.instance_count = spots.size()
	var placed_now: Array[Transform3D] = []
	for n: int in spots.size():
		var ahead: Vector2 = spots[maxi(n - 1, 0)].direction_to(spots[mini(n + 1, spots.size() - 1)])
		var z: Vector3 = Vector3(-ahead.x, 0.0, -ahead.y)
		placed_now.append(Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(spots[n].x, 0.0, spots[n].y)))
		many.set_instance_transform(n, placed_now[n])
		many.set_instance_custom_data(n, Color(n * solo.print_step, 0.0, 0.0))
	many.custom_aabb = AABB(Vector3(minf(from.x, to.x) - 8.0, -HEIGHT, minf(from.y, to.y) - 8.0), Vector3(absf(from.x - to.x) + 16.0, HEIGHT * 2.0, absf(from.y - to.y) + 16.0))
	var drawing_now: int = maxi(solo.print_lines.find(kind.monster), 0)
	var paint: ShaderMaterial = material.duplicate()
	TerrainData.teach(terrain, paint)
	paint.set_shader_parameter(&"cell", Vector2(drawing_now % SHEET_COLUMNS, drawing_now / SHEET_COLUMNS))
	paint.set_shader_parameter(&"tint", kind.types[0].color)
	paint.set_shader_parameter(&"glow_every", solo.print_glow_every)
	paint.set_shader_parameter(&"glow_long", solo.print_glow_long)
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	_views.append(view)
	_paths.append(spots)
	_placed.append(placed_now)
	_drawings.append(drawing_now)
	_strengths.append(1.0)


func _light() -> void:
	if _look == null:
		return
	for view: MultiMeshInstance3D in _views:
		var paint: ShaderMaterial = view.material_override
		paint.set_shader_parameter(&"fog_color", _look.fog)
		paint.set_shader_parameter(&"day_tint", _look.tint_light())

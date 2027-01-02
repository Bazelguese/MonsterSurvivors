class_name ZonesTrailView
extends MultiMeshInstance3D
## Le impronte della creatura rara: una dopo l'altra dove passa davvero, col disegno della sua linea
## (tools/track_prints.py) e il colore del suo elemento. Finito l'evento si spengono. Solo disegno:
## dov'è lo dice ZonesEvents.

@export var config: ZonesConfig
## Il disegno di ogni linea, e quanto spesso ci corre sopra la luce.
@export var prints: ZonesSoloConfig
@export var terrain: TerrainData
@export var material: ShaderMaterial
## Da che distanza, e fino a dove, la foschia lo copre (come fog_span di ZonesMoor).
@export var fog_span: Vector2 = Vector2(30.0, 66.0)

const MOST: int = 400
const SHEET_COLUMNS: int = 4
const SIZE: float = 2.0
const FADE_SECONDS: float = 4.0

var _paint: ShaderMaterial
var _last: Vector2 = Vector2.INF
var _count: int = 0
var _running: bool = false
var _strength: float = 0.0
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	_paint = material.duplicate()
	_paint.set_shader_parameter(&"fog_span", fog_span)
	TerrainData.teach(terrain, _paint)
	_paint.set_shader_parameter(&"glow_every", prints.print_glow_every)
	_paint.set_shader_parameter(&"glow_long", prints.print_glow_long)
	# Sono già tutte disegnate: nascono una alla volta.
	_paint.set_shader_parameter(&"drawn", 100000.0)
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2000.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * SIZE
	plane.subdivide_width = 2
	plane.subdivide_depth = 2
	multimesh.mesh = plane
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	visible = false


func _process(delta: float) -> void:
	if _count == 0:
		return
	_clock += delta * _sim_speed
	_strength = move_toward(_strength, 1.0 if _running else 0.0, delta * _sim_speed / (0.3 if _running else FADE_SECONDS))
	_paint.set_shader_parameter(&"strength", _strength)
	_paint.set_shader_parameter(&"glow_at", _clock * prints.print_glow_speed)
	visible = _strength > 0.0
	if not _running and _strength <= 0.0:
		_clear()


func on_event_shown(show: ZonesEvents.Show) -> void:
	_running = show != null and show.event.kind == ZonesEventData.Kind.RARE and show.phase == ZonesEvents.Phase.RUNNING
	if not _running:
		_last = Vector2.INF
		return
	if not _last.is_finite():
		_clear()
		_last = show.from
		var kind: EnemyData = show.event.line
		var drawing: int = maxi(prints.print_lines.find(kind.monster), 0)
		_paint.set_shader_parameter(&"cell", Vector2(drawing % SHEET_COLUMNS, drawing / SHEET_COLUMNS))
		_paint.set_shader_parameter(&"tint", kind.types[0].color)
	while _last.distance_to(show.at) >= config.rare_step and _count < MOST:
		var way: Vector2 = _last.direction_to(show.at)
		_last += way * config.rare_step
		var back: Vector3 = Vector3(-way.x, 0.0, -way.y)
		multimesh.set_instance_transform(_count, Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), Vector3(_last.x, 0.0, _last.y)))
		multimesh.set_instance_custom_data(_count, Color(_count * config.rare_step, 0.0, 0.0))
		_count += 1
	multimesh.visible_instance_count = _count


func _clear() -> void:
	_count = 0
	multimesh.visible_instance_count = 0
	visible = false


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da ZonesDay: la luce di quest'ora.
func on_light_changed(look: ZonesHourData) -> void:
	_paint.set_shader_parameter(&"fog_color", look.fog)
	_paint.set_shader_parameter(&"day_tint", look.tint_light())


func on_staged_changed(active: bool) -> void:
	layers = 0 if active else 1


## Per le prove: quante sono, e quanto si vedono.
func count() -> int:
	return _count


func strength() -> float:
	return _strength

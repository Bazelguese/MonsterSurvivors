class_name ZonesShieldView
extends MultiMeshInstance3D
## Gli scudi della prima fila di un assalto (ZonesHorde.shields_told): lastroni di corteccia nera girati
## verso il domatore, così si vede da che parte non passano i colpi. Rotto, va in pezzi. Solo disegno.

@export var terrain: TerrainData
@export var shield_shader: Shader
@export var break_sound: SoundData
## Da che distanza, e fino a dove, la foschia lo copre (come fog_span di ZonesMoor).
@export var fog_span: Vector2 = Vector2(30.0, 66.0)

signal sound_wanted(sound: SoundData)

const MOST: int = 128
const WIDE: float = 1.0
const TALL: float = 0.95
const THICK: float = 0.14
const AHEAD: float = 0.62
const LEAN: float = 0.16
## I pezzi: quanti, per quanto volano, quanto lontano.
const PIECES: int = 4
const FALL_SECONDS: float = 0.7
const FALL_FAR: float = 1.5

var _spots: PackedVector2Array = PackedVector2Array()
var _ways: PackedVector2Array = PackedVector2Array()
# Di ogni scudo rotto: dove, verso dove guardava, da quanto.
var _broken: Array[Vector2] = []
var _broken_ways: Array[Vector2] = []
var _ages: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shield_shader
	paint.set_shader_parameter(&"fog_span", fog_span)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2000.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _slab()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for k: int in range(_ages.size() - 1, -1, -1):
		_ages[k] += delta * _sim_speed
		if _ages[k] >= FALL_SECONDS:
			_ages.remove_at(k)
			_broken.remove_at(k)
			_broken_ways.remove_at(k)
	var count: int = 0
	for k: int in mini(_spots.size(), MOST):
		multimesh.set_instance_transform(count, Transform3D(_stood(_ways[k]), TerrainData.ground(terrain, _spots[k] + _ways[k] * AHEAD)))
		count += 1
	for k: int in _broken.size():
		var share: float = _ages[k] / FALL_SECONDS
		for n: int in PIECES:
			if count >= MOST:
				break
			var side: float = (n + 0.5) / PIECES - 0.5
			var away: Vector2 = _broken_ways[k].rotated(side * 2.6) * FALL_FAR * share
			var up: float = 0.5 + 1.6 * share - 2.3 * share * share + 0.2 * n / PIECES
			var turned: Basis = _stood(_broken_ways[k]) * Basis(Vector3(1.0, side, 0.4).normalized(), share * (5.0 + n))
			multimesh.set_instance_transform(count, Transform3D(turned.scaled_local(Vector3.ONE * 0.42 * (1.0 - share * share)), TerrainData.ground(terrain, _broken[k] + _broken_ways[k] * AHEAD + away, maxf(up, 0.05))))
			count += 1
	multimesh.visible_instance_count = count
	visible = count > 0
	(material_override as ShaderMaterial).set_shader_parameter(&"clock", _clock)


func on_shields_told(spots: PackedVector2Array, ways: PackedVector2Array) -> void:
	_spots = spots
	_ways = ways


func on_shield_broken(at: Vector2, way: Vector2) -> void:
	_broken.append(at)
	_broken_ways.append(way)
	_ages.append(0.0)
	sound_wanted.emit(break_sound)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da ZonesDay: la luce di quest'ora.
func on_light_changed(look: ZonesHourData) -> void:
	var paint: ShaderMaterial = material_override
	paint.set_shader_parameter(&"fog_color", look.fog)
	paint.set_shader_parameter(&"day_tint", look.tint_light())


func on_staged_changed(active: bool) -> void:
	layers = 0 if active else 1


# In piedi, di faccia al domatore, appena piegato indietro.
func _stood(way: Vector2) -> Basis:
	return Basis(Vector3.UP, atan2(way.x, way.y)) * Basis(Vector3.RIGHT, -LEAN)


# Un lastrone di sette lati, rotto in cima e più spesso in mezzo.
func _slab() -> ArrayMesh:
	var rim: PackedVector2Array = PackedVector2Array([Vector2(-0.42, 0.0), Vector2(-0.5, 0.55), Vector2(-0.36, 0.94), Vector2(-0.08, 0.84), Vector2(0.16, 1.0), Vector2(0.5, 0.72), Vector2(0.44, 0.0)])
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boss: Vector3 = Vector3(0.02, TALL * 0.5, THICK * 1.5)
	var back: Vector3 = Vector3(0.0, TALL * 0.5, -THICK * 0.5)
	for n: int in rim.size():
		var one: Vector3 = Vector3(rim[n].x * WIDE, rim[n].y * TALL, THICK * 0.5)
		var next: Vector2 = rim[(n + 1) % rim.size()]
		var two: Vector3 = Vector3(next.x * WIDE, next.y * TALL, THICK * 0.5)
		var deep: Vector3 = Vector3(0.0, 0.0, -THICK)
		for tip: Vector3 in [boss, one, two, back, two + deep, one + deep, one, one + deep, two, two, one + deep, two + deep]:
			tool.add_vertex(tip)
	return tool.commit()


## Per le prove: quanti scudi si vedono, e quanti sono in pezzi.
func shown() -> Vector2i:
	return Vector2i(_spots.size(), _ages.size())

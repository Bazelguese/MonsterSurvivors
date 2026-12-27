class_name LakeScarf
extends MeshInstance3D
## Una sciarpa del lago delle domande: un nastro col suo spessore lungo una linea di POINTS punti. Appesa al
## ramo la muove lei (hang); quando è scelta la linea la fa ScarfFlight (fly). La forma la piega lo shader
## lake_scarf, quindi qui si contano solo i punti.

const SHADER: Shader = preload("res://shaders/lake_scarf.gdshader")
## Gli stessi dello shader.
const POINTS: int = 56
const ROWS: int = 150
const SIDES: int = 18
const THIN: float = 0.008

## Dove sta appesa, quanto è lunga e larga, quanta se n'è srotolata (0-1), quanto si muove.
var hook: Vector3
var length: float = 1.75
var width: float = 0.3
var roll: float = 0.0
var fold: float = 0.75
var number: int = 0
## Quanto è inclinata da dritta in giù, in radianti.
var angle: float = 0.0
var lit: float = 0.0

var spots: PackedVector3Array = PackedVector3Array()
var sides: PackedVector3Array = PackedVector3Array()
## Metà larghezza e metà spessore di ogni punto.
var sizes: PackedVector2Array = PackedVector2Array()

static var _shape: ArrayMesh
var _skin: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	spots.resize(POINTS)
	sides.resize(POINTS)
	sizes.resize(POINTS)
	if _shape == null:
		_shape = _build()
	mesh = _shape
	_skin.shader = SHADER
	material_override = _skin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# I punti veri li sa solo lo shader: senza margine il motore la scarterebbe.
	custom_aabb = AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)


func dye(shades: PackedColorArray) -> void:
	var tones: PackedVector3Array = PackedVector3Array()
	for shade: Color in shades:
		var own: Color = shade.srgb_to_linear()
		tones.append(Vector3(own.r, own.g, own.b))
	_skin.set_shader_parameter(&"shades", tones)
	_skin.set_shader_parameter(&"seed", number * 1.9 + 0.6)


func paint(what: StringName, value: Variant) -> void:
	_skin.set_shader_parameter(what, value)


## Appesa: pende dal ramo e il vento ci fa le pieghe.
func hang(clock: float) -> void:
	visible = roll > 0.02
	if not visible:
		return
	var seed_value: float = number * 1.9 + 0.6
	var spot: Vector3 = hook
	for k: int in POINTS:
		var share: float = k / (POINTS - 1.0)
		var along: float = share * roll
		var turn: float = angle + 0.17 * fold * sin(along * 6.6 + seed_value - clock) * smoothstep(0.0, 0.25, along)
		var deep: float = 0.31 * fold * cos(along * 9.0 + seed_value * 1.7 - clock * 1.6)
		var way: Vector3 = Vector3(sin(turn), -cos(turn), deep).normalized()
		var twist: float = 0.55 * fold * sin(along * 7.0 + seed_value * 2.3 - clock * 1.2)
		spots[k] = spot
		sides[k] = Vector3(cos(turn), sin(turn), 0.0).rotated(way, twist)
		sizes[k] = Vector2(lerpf(width * 0.55, width, smoothstep(0.0, 0.35, along)) * 0.5, THIN)
		spot += way * length * roll / (POINTS - 1.0)
	show_line(length * roll)


## Dà allo shader i punti di adesso.
func show_line(long: float) -> void:
	var middle: PackedVector4Array = PackedVector4Array()
	var wide: PackedVector4Array = PackedVector4Array()
	for k: int in POINTS:
		middle.append(Vector4(spots[k].x, spots[k].y, spots[k].z, sizes[k].x))
		wide.append(Vector4(sides[k].x, sides[k].y, sides[k].z, sizes[k].y))
	_skin.set_shader_parameter(&"spine", middle)
	_skin.set_shader_parameter(&"across", wide)
	_skin.set_shader_parameter(&"len", long)
	_skin.set_shader_parameter(&"lit", lit)


# Un tubo di giri: x = a che punto della lunghezza, y e z = il punto del giro (schiacciato, coi lati tondi).
static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in ROWS + 1:
		for side: int in SIDES + 1:
			var turn: float = TAU * side / SIDES
			tool.set_uv(Vector2(float(row) / ROWS, float(side) / SIDES))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(float(row) / ROWS, signf(cos(turn)) * pow(absf(cos(turn)), 0.7), signf(sin(turn)) * pow(absf(sin(turn)), 0.8)))
	for row: int in ROWS:
		for side: int in SIDES:
			var first: int = row * (SIDES + 1) + side
			for corner: int in [0, 1, SIDES + 1, 1, SIDES + 2, SIDES + 1]:
				tool.add_index(first + corner)
	return tool.commit()

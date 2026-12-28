class_name GroundMark
extends MeshInstance3D
## Il segno a terra di un colpo in arrivo: rosso se colpisce anche il domatore, verde se no.
## Lo disegna lo shader danger_mark con l'aspetto di un MarkLook (boss, élite, luoghi) e lo
## posa sul rilievo. Chi lo usa ne tiene pochi e li riusa: EliteTelegraphs, ZonesTrickView.
## Copre esattamente l'area che colpisce (prova: scenes/tests/test_ground_marks.tscn).

const SHADER: Shader = preload("res://shaders/danger_mark.gdshader")
## In quanti quadretti si divide il piano per seguire il rilievo, e quanto ci sta sopra.
const CUTS: int = 48
const LIFT: float = 0.1
## Quanto il piano esce dalla forma, in tutto.
const MARGIN: float = 1.0
## Prima della luce ai piedi del domatore e delle ombre, che così gli restano sopra.
const PRIORITY: int = -3

static var _plane: PlaneMesh

var look: MarkLook
var _terrain: TerrainData


static func make(with_look: MarkLook, terrain: TerrainData) -> GroundMark:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2.ONE
		_plane.subdivide_width = CUTS
		_plane.subdivide_depth = CUTS
	var mark: GroundMark = GroundMark.new()
	mark.look = with_look
	mark._terrain = terrain
	mark.mesh = _plane
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Il piano sta a quota zero e lo alza lo shader.
	mark.extra_cull_margin = 8.0
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.render_priority = PRIORITY
	paint.set_shader_parameter(&"lift", LIFT)
	with_look.teach(paint)
	TerrainData.teach(terrain, paint)
	mark.material_override = paint
	return mark


## Le grandezze sono quelle di EliteAttacks.inside: raggio, larghezza della linea, gradi del
## cono. share = quanto è carico; hole e sweep solo per la spazzata del boss.
func lay(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, share: float, harms: bool, clock: float, hole: float = 0.0, sweep: float = 0.0) -> void:
	var middle: Vector2 = a
	var wide: Vector2 = Vector2.ONE * size * 2.0
	var turn: float = 0.0
	var form: int = 0
	if shape == TechniqueData.Shape.LINE:
		form = 1
		middle = (a + b) * 0.5
		wide = Vector2(a.distance_to(b), size)
		turn = -(b - a).angle()
	elif shape == TechniqueData.Shape.CONE:
		form = 2
		wide = Vector2.ONE * a.distance_to(b) * 2.0
	transform = Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(wide.x + MARGIN, 1.0, wide.y + MARGIN)), Vector3(middle.x, 0.0, middle.y))
	var paint: ShaderMaterial = material_override
	paint.set_shader_parameter(&"form", form)
	paint.set_shader_parameter(&"a", a)
	paint.set_shader_parameter(&"b", b)
	paint.set_shader_parameter(&"size", size * 0.5 if form == 1 else size)
	paint.set_shader_parameter(&"hole", hole)
	paint.set_shader_parameter(&"sweep", sweep)
	paint.set_shader_parameter(&"share", share)
	paint.set_shader_parameter(&"clock", clock)
	paint.set_shader_parameter(&"hot", look.danger_hot if harms else look.safe_hot)
	paint.set_shader_parameter(&"deep", look.danger_deep if harms else look.safe_deep)
	visible = true


## I triangoli dove li mette lo shader (per le prove: devono stare tutti sopra il terreno).
func triangles() -> PackedVector3Array:
	var out: PackedVector3Array = mesh.get_faces()
	for k: int in out.size():
		var at: Vector3 = transform * out[k]
		out[k] = TerrainData.ground(_terrain, Vector2(at.x, at.z), LIFT)
	return out

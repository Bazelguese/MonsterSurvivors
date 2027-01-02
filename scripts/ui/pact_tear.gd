class_name PactTear
extends CanvasLayer
## Lo strappo del patto girato dove si gioca (PactFilm), disegnato: il foglio che divide lo schermo in due tinte, il
## fondale a raggi subito dietro alle figure, e le due bande nere della ripresa. Tutto arriva dai segnali di CardScene.

const SHEET: Shader = preload("res://shaders/pact_tear.gdshader")
const WALL: Shader = preload("res://shaders/pact_wall.gdshader")
## Deve coprire tutto lo schermo: cosa diventa fondale lo decide lo shader.
const WALL_SIZE: Vector2 = Vector2(80.0, 60.0)
const HEART_Y: float = 430.0

var _sheet: ColorRect = ColorRect.new()
var _wall: MeshInstance3D = MeshInstance3D.new()
var _frame: CardFrame = CardFrame.new()
var _inks: Array[ShaderMaterial] = []


func _ready() -> void:
	layer = 116
	# Non è un pezzo dell'interfaccia da nascondere (HudCurtain): c'è solo durante il patto.
	visible = false
	_frame.visibility_changed.connect(func() -> void: visible = _frame.visible)
	for shader: Shader in [SHEET, WALL]:
		var ink: ShaderMaterial = ShaderMaterial.new()
		ink.shader = shader
		_inks.append(ink)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.material = _inks[0]
	_sheet.visible = false
	add_child(_sheet)
	add_child(_frame)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = WALL_SIZE
	_wall.mesh = quad
	_wall.material_override = _inks[1]
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.visible = false
	add_child(_wall)


## Da collegare al segnale torn di CardScene.
func on_torn(points: PackedVector2Array, tip: float, force: float, tones: EnamelTones, clock: float) -> void:
	var is_torn: bool = not points.is_empty()
	_sheet.visible = is_torn
	_wall.visible = is_torn and force > 0.0
	if not is_torn:
		return
	var heart: Vector2 = Vector2(points[1].x, HEART_Y)
	for ink: ShaderMaterial in _inks:
		ink.set_shader_parameter(&"torn", points)
		ink.set_shader_parameter(&"torn_tip", tip)
		ink.set_shader_parameter(&"force", force)
		ink.set_shader_parameter(&"heart", heart)
		ink.set_shader_parameter(&"clock", clock)
	_inks[1].set_shader_parameter(&"deep", tones.tones[1])
	_inks[1].set_shader_parameter(&"mid", tones.tones[2])
	_inks[1].set_shader_parameter(&"light", tones.tones[3])


## Da collegare al segnale wall_placed di CardScene.
func on_wall_placed(place: Transform3D) -> void:
	_wall.global_transform = place
	_inks[1].set_shader_parameter(&"place", place.origin)
	_inks[1].set_shader_parameter(&"away", -place.basis.z)


## Da collegare al segnale pact_filmed_changed di CardScene: le bande ci sono per tutta la ripresa.
func on_filmed_changed(active: bool) -> void:
	if active:
		visible = true
	_frame.show_frame(active)


## Per le prove.
func is_torn() -> bool:
	return visible and _sheet.visible and find_children("*", "CanvasModulate", true, false).is_empty()


func wall() -> MeshInstance3D:
	return _wall

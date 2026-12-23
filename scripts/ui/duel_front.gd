class_name DuelFront
extends Node3D
## La punta della formazione nel duello (docs/PIANO_REGIA_DUELLO.md, sezione
## 2): il cerchio di luce a terra dove sta chi ha la parola, e il filo che ci
## arriva dai piedi del domatore. Colori e misure li dà la scena.

const FRONT_SHADER: Shader = preload("res://shaders/duel_front.gdshader")
const THREAD_SHADER: Shader = preload("res://shaders/duel_thread.gdshader")
## Il disegno del cerchio è più grande del cerchio, per l'alone.
const GLOW_ROOM: float = 1.5
## Un filo sopra le ombre.
const ABOVE_GROUND: float = 0.03
const FADE: float = 5.0

var speed: float = 1.0

var _circle: MeshInstance3D
var _thread: MeshInstance3D
## Quanto sono accesi adesso e quanto devono diventare.
var _lit: Vector2 = Vector2.ZERO
var _wanted: Vector2 = Vector2.ZERO
var _color: Color = Color.WHITE
var _color_wanted: Color = Color.WHITE


func setup(config: DuelStageConfig) -> void:
	var reach: float = config.front_radius * GLOW_ROOM * 2.0
	_circle = _plane(Vector2(reach, reach), FRONT_SHADER)
	_circle.position = config.front() + Vector3.UP * ABOVE_GROUND
	var from: Vector3 = config.tamer_at
	var to: Vector3 = config.front() - config.line() * config.front_radius
	_thread = _plane(Vector2(from.distance_to(to), config.thread_width), THREAD_SHADER)
	_thread.position = (from + to) * 0.5 + Vector3.UP * ABOVE_GROUND
	_thread.rotation.y = atan2(-config.line().z, config.line().x)
	_show()


## Il colore di chi è in punta, quanto è acceso il cerchio e quanto il filo.
func light(color: Color, circle: float, thread: float) -> void:
	_color_wanted = color
	_wanted = Vector2(circle, thread)


## Per le prove: colore, cerchio e filo come devono diventare.
func wanted() -> Array:
	return [_color_wanted, _wanted.x, _wanted.y]


func _process(delta: float) -> void:
	var share: float = clampf(delta * FADE * speed, 0.0, 1.0)
	_lit = _lit.move_toward(_wanted, delta * FADE * speed)
	_color = _color.lerp(_color_wanted, share)
	_show()


func _show() -> void:
	for part: Array in [[_circle, _lit.x], [_thread, _lit.y]]:
		var material: ShaderMaterial = (part[0] as MeshInstance3D).material_override as ShaderMaterial
		material.set_shader_parameter(&"color", _color)
		material.set_shader_parameter(&"amount", part[1])


func _plane(size: Vector2, shader: Shader) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = -1
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

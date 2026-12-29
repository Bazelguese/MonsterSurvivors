class_name DuelFront
extends Node3D
## Chi ha la parola nel duello (docs/PIANO_REGIA_DUELLO.md, sezione 2): il
## cerchio di luce sotto i suoi piedi e il filo che ci arriva da quelli del
## domatore. I mostri stanno fermi: sono cerchio e filo a spostarsi da uno
## all'altro. Colori e misure li dà la scena.

const FRONT_SHADER: Shader = preload("res://shaders/duel_front.gdshader")
const THREAD_SHADER: Shader = preload("res://shaders/duel_thread.gdshader")
## Il disegno del cerchio è più grande del cerchio, per l'alone.
const GLOW_ROOM: float = 1.5
## Un filo sopra le ombre.
const ABOVE_GROUND: float = 0.03
const FADE: float = 5.0
## Quanto in fretta passano da uno all'altro.
const GLIDE: float = 14.0

var speed: float = 1.0

var _config: DuelStageConfig
var _circle: MeshInstance3D
var _thread: MeshInstance3D
## Quanto sono accesi adesso e quanto devono diventare.
var _lit: Vector2 = Vector2.ZERO
var _wanted: Vector2 = Vector2.ZERO
## Dove sono adesso, e dove vanno.
var _at: Vector3 = Vector3.ZERO
var _at_wanted: Vector3 = Vector3.ZERO
## Da dove parte il filo.
var _from: Vector3 = Vector3.ZERO
var _color: Color = Color.WHITE
var _color_wanted: Color = Color.WHITE


func setup(config: DuelStageConfig) -> void:
	_config = config
	var reach: float = config.front_radius * GLOW_ROOM * 2.0
	_circle = _plane(Vector2(reach, reach), FRONT_SHADER)
	_thread = _plane(Vector2(1.0, config.thread_width), THREAD_SHADER)
	_at = config.tamer_at
	_from = config.tamer_at
	_at_wanted = _at
	_lay()
	_show()


## Cerchio e filo vanno a questo posto a terra.
func point_at(place: Vector3) -> void:
	_at_wanted = place


## Il filo parte da qui: i piedi del domatore.
func start_from(place: Vector3) -> void:
	_from = place
	_lay()


## Per le prove: dov'è adesso il cerchio e dove finisce il filo.
func spot() -> Vector3:
	return _at


func thread_end() -> Vector3:
	return _thread.global_transform * Vector3(0.5, 0.0, 0.0)


# Il cerchio dov'è adesso, il filo dai piedi del domatore al suo bordo.
func _lay() -> void:
	_circle.position = _at + Vector3.UP * ABOVE_GROUND
	var way: Vector3 = _at - _from
	var long: float = way.length() - _config.front_radius
	# Sotto al domatore stesso il filo non serve.
	_thread.visible = long > 0.1
	if not _thread.visible:
		return
	way = way.normalized()
	_thread.position = _from + way * long * 0.5 + Vector3.UP * ABOVE_GROUND
	_thread.rotation.y = atan2(-way.z, way.x)
	_thread.scale.x = long


## Il colore di chi ha la parola, quanto è acceso il cerchio e quanto il filo.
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
	if _at != _at_wanted:
		_at = _at.lerp(_at_wanted, clampf(delta * GLIDE * speed, 0.0, 1.0))
		if _at.distance_to(_at_wanted) < 0.01:
			_at = _at_wanted
		_lay()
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

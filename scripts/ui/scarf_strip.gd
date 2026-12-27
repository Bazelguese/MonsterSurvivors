class_name ScarfStrip
extends MeshInstance3D
## Una striscia della sciarpa del domatore con una scritta sopra: la voce di un menu. Va da sé
## verso la posa che le si dà (aim) e si srotola (roll). Le pieghe scorrono lungo la stoffa.
## Aspetto: shaders/scarf.gdshader; numeri: MenuStageConfig.

const PARTS: int = 72
const INK_HEIGHT: int = 256
const INK_MARGIN: float = 14.0

var root: Vector3
var angle: float
var length: float = 1.0
var root_width: float = 0.1
var width: float = 0.2
var lit: float = 0.5
var chosen: float = 0.0
var dyed: float = 1.0
var fold: float = 0.3
var name_at: float = 0.2
var value_end: float = 0.2
## Quanto è alta la riga della scritta.
var letter: float = 0.2
## Quanta è fuori (0-1).
var roll: float = 1.0
var seed_value: float = 0.0

var _mesh: ImmediateMesh = ImmediateMesh.new()
var _material: ShaderMaterial = ShaderMaterial.new()
var _name: SubViewport
var _value: SubViewport
var _goal: Dictionary[StringName, Variant] = {}
var _spine: PackedVector3Array = PackedVector3Array()


func setup(shader: Shader, font: Font, letter_share: float, letter_lift: float, number: int) -> void:
	seed_value = number * 1.9 + 0.6
	_material.shader = shader
	_material.set_shader_parameter(&"seed", seed_value)
	mesh = _mesh
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La forma cambia a ogni fotogramma: senza margine il motore potrebbe scartarla.
	custom_aabb = AABB(Vector3.ONE * -10.0, Vector3.ONE * 20.0)
	_name = _board(font, letter_share, letter_lift)
	_value = _board(font, letter_share, letter_lift)


## Di che colore è la stoffa: dal più scuro al più chiaro, quattro toni.
func dye(shades: PackedColorArray) -> void:
	for k: int in 4:
		_material.set_shader_parameter([&"deep", &"shade", &"cloth", &"bright"][k], shades[k])
	_material.set_shader_parameter(&"band", shades[0].darkened(0.4))


func write(text: String, value: String) -> void:
	_letter(_name, text, &"name_mask", &"name_aspect")
	_letter(_value, value, &"value_mask", &"value_aspect")


## Da dove a dove arrivano il nome e il valore lungo la striscia, in unità (per le prove).
func name_span() -> Vector2:
	return Vector2(name_at, name_at + float(_material.get_shader_parameter(&"name_aspect")) * letter)


func value_span() -> Vector2:
	var end: float = length - value_end
	return Vector2(end - float(_material.get_shader_parameter(&"value_aspect")) * letter, end)


## Dove cominciano e quanto sono alte le lettere perché il nome finisca sulla stoffa: prima si
## sposta indietro, fino a earliest, poi si rimpicciolisce. Restituisce (inizio, altezza).
func fitted(at: float, tall: float, long: float, tip: float, earliest: float) -> Vector2:
	var aspect: float = _material.get_shader_parameter(&"name_aspect")
	var start: float = maxf(minf(at, long - tip - aspect * tall), minf(at, earliest))
	return Vector2(start, minf(tall, (long - tip - start) / maxf(aspect, 0.001)))


## Dove deve andare. at_once = ci sta già.
func aim(goal: Dictionary[StringName, Variant], at_once: bool) -> void:
	_goal = goal
	if at_once:
		for what: StringName in goal:
			set(what, goal[what])


func advance(delta: float, follow: float, clock: float) -> void:
	var share: float = 1.0 - exp(-follow * delta)
	for what: StringName in _goal:
		set(what, lerp(get(what), _goal[what], share))
	_shape(clock)


## La linea di mezzo, dalla radice alla punta: serve a sapere cosa c'è sotto il mouse.
func spine() -> PackedVector3Array:
	return _spine


func _shape(clock: float) -> void:
	visible = roll > 0.02
	if not visible:
		return
	var long: float = length * roll
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_spine.clear()
	var last: Vector3 = root
	for k: int in PARTS + 1:
		var share: float = float(k) / PARTS
		# Le pieghe contano i metri di stoffa, non la parte srotolata: così non si stirano.
		var along: float = share * roll
		var turn: float = angle + 0.17 * fold * sin(along * 6.6 + seed_value - clock) * smoothstep(0.0, 0.25, along)
		var deep: float = 0.13 * fold * cos(along * 12.0 + seed_value * 1.7 - clock * 1.6) + 0.06 * fold * cos(along * 23.0 + seed_value - clock * 2.3)
		var way: Vector3 = Vector3(cos(turn), sin(turn), deep * 2.4).normalized()
		var twist: float = 0.55 * fold * sin(along * 9.0 + seed_value * 2.3 - clock * 1.2)
		var side: Vector3 = Vector3(-sin(turn), cos(turn), 0.0).rotated(way, twist)
		var half: float = lerpf(root_width, width, smoothstep(0.0, 0.35, along)) * 0.5
		var out: Vector3 = way.cross(side).normalized()
		if out.z < 0.0:
			out = -out
		_mesh.surface_set_normal(out)
		_mesh.surface_set_uv(Vector2(share, 0.0))
		_mesh.surface_add_vertex(last + side * half)
		_mesh.surface_set_normal(out)
		_mesh.surface_set_uv(Vector2(share, 1.0))
		_mesh.surface_add_vertex(last - side * half)
		_spine.append(last)
		last += way * long / PARTS
	_mesh.surface_end()
	_material.set_shader_parameter(&"len", long)
	_material.set_shader_parameter(&"wide", width)
	_material.set_shader_parameter(&"lit", lit)
	_material.set_shader_parameter(&"chosen", chosen)
	# Mentre si srotola la tinta resta dov'è sulla stoffa.
	_material.set_shader_parameter(&"dyed", 2.0 if dyed >= 0.999 else -1.0 if dyed <= 0.001 else dyed / maxf(roll, 0.02))
	_material.set_shader_parameter(&"name_at", name_at)
	_material.set_shader_parameter(&"value_end", value_end)
	_material.set_shader_parameter(&"letter", letter)


func _board(font: Font, letter_share: float, letter_lift: float) -> SubViewport:
	var board: SubViewport = SubViewport.new()
	board.transparent_bg = true
	board.disable_3d = true
	board.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var label: Label = Label.new()
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", roundi(INK_HEIGHT * letter_share))
	label.add_theme_color_override(&"font_color", Color.WHITE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(INK_MARGIN, -INK_HEIGHT * letter_lift)
	board.add_child(label)
	add_child(board)
	return board


func _letter(board: SubViewport, text: String, mask: StringName, aspect: StringName) -> void:
	var label: Label = board.get_child(0) as Label
	if text.is_empty():
		_material.set_shader_parameter(aspect, 0.0)
		return
	if label.text != text:
		label.text = text
		var wide: float = label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size(&"font_size")).x
		board.size = Vector2i(ceili(wide + INK_MARGIN * 2.0), INK_HEIGHT)
		label.size = Vector2(wide, INK_HEIGHT)
		board.render_target_update_mode = SubViewport.UPDATE_ONCE
	_material.set_shader_parameter(mask, board.get_texture())
	_material.set_shader_parameter(aspect, float(board.size.x) / board.size.y)

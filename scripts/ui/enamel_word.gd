class_name EnamelWord
extends Control
## Una parola grande, per i momenti forti (All-Out, patto, evoluzione): tutta intera, di un materiale solo.

enum Look { ENAMEL, CLOTH, STONE }
const SHADER: Shader = preload("res://shaders/enamel_word.gdshader")
const KEY: Color = Color(1.0, 0.0, 1.0)
static var look: Look = Look.ENAMEL

var _text: String = ""
var _at: Vector2
var _size: int = 0
var _turn: float = 0.0
var _tones: EnamelTones
var _back: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	var coat: ShaderMaterial = ShaderMaterial.new()
	coat.shader = SHADER
	coat.set_shader_parameter(&"grid", Enamel.CONFIG.grid)
	_ink.material = coat
	_ink.draw.connect(_write)
	add_child(_ink)


func say(text: String, at: Vector2, size_px: int, tones: EnamelTones, turn: float = 0.0) -> void:
	_text = text
	_at = at
	_size = size_px
	_turn = turn
	_tones = tones
	var coat: ShaderMaterial = _ink.material
	coat.set_shader_parameter(&"tones", tones.tones)
	coat.set_shader_parameter(&"tall", float(size_px))
	_back.begin()
	var wide: float = Enamel.wide(text, size_px)
	var s: float = size_px
	if look == Look.CLOTH:
		var cloth: EnamelTones = Enamel.tinted(Color(0.86, 0.55, 0.1))
		var dark: EnamelTones = Enamel.dimmed(cloth)
		_strip(PackedVector2Array([Vector2(-s * 0.75, -s * 0.42), Vector2(s * 0.2, -s * 0.5), Vector2(s * 0.2, s * 0.42), Vector2(-s * 0.85, s * 0.46), Vector2(-s * 0.55, s * 0.05)]), dark)
		_strip(PackedVector2Array([Vector2(wide - s * 0.1, -s * 0.62), Vector2(wide + s * 0.75, -s * 0.72), Vector2(wide + s * 0.5, -s * 0.24), Vector2(wide + s * 0.8, s * 0.16), Vector2(wide - s * 0.1, s * 0.3)]), dark)
		_strip(PackedVector2Array([Vector2(-s * 0.26, -s * 0.8), Vector2(wide * 0.3, -s * 0.9), Vector2(wide * 0.7, -s * 0.84), Vector2(wide + s * 0.3, -s * 0.93), Vector2(wide + s * 0.26, s * 0.18), Vector2(wide * 0.68, s * 0.3), Vector2(wide * 0.3, s * 0.22), Vector2(-s * 0.3, s * 0.34)]), cloth)
		# Le pieghe: fasce storte più scure, e un filo di luce lungo l'orlo alto.
		for fold: Array in [[0.02, 0.1, 1], [0.3, 0.07, 1], [0.68, 0.09, 1], [0.93, 0.05, 1], [0.12, 0.03, 3], [0.38, 0.02, 3], [0.78, 0.03, 3]]:
			var x: float = lerpf(-s * 0.2, wide + s * 0.14, fold[0])
			var w: float = fold[1] * wide * 0.7
			_back.flat(_placed(PackedVector2Array([Vector2(x + s * 0.1, -s * 0.8), Vector2(x + s * 0.1 + w, -s * 0.82), Vector2(x + w, s * 0.2), Vector2(x, s * 0.2)])), cloth.tones[fold[2]])
	elif look == Look.STONE:
		var slab: PackedVector2Array = _placed(PackedVector2Array([Vector2(-s * 0.32, -s * 0.72), Vector2(-s * 0.2, -s * 0.9), Vector2(wide * 0.5, -s * 0.95), Vector2(wide + s * 0.22, -s * 0.9), Vector2(wide + s * 0.36, -s * 0.66), Vector2(wide + s * 0.34, s * 0.14), Vector2(wide + s * 0.16, s * 0.34), Vector2(wide * 0.45, s * 0.38), Vector2(-s * 0.22, s * 0.33), Vector2(-s * 0.36, s * 0.12)]))
		_back.plate(slab, Enamel.CONFIG.off, maxf(s * 0.085, 9.0), _at + Vector2(0.0, -s).rotated(turn), _at + Vector2(wide, -s).rotated(turn), s * 1.4, EnamelSheet.FULL)
	_back.commit()
	_ink.queue_redraw()


func _placed(points: PackedVector2Array) -> PackedVector2Array:
	return Enamel.turned(Enamel.shifted(points, _at), _at, _turn)


func _strip(points: PackedVector2Array, tones: EnamelTones) -> void:
	var out: PackedVector2Array = _placed(points)
	_back.flat(Enamel.shifted(out, Vector2(0.03, 0.06) * _size), Enamel.CONFIG.shadow)
	_back.flat(out, tones.tones[2])


func _write() -> void:
	if _text == "":
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var s: float = _size
	_ink.draw_set_transform(_at, _turn)
	match look:
		Look.ENAMEL:
			_layer(Vector2(s * 0.05, s * 0.13), s * 0.24, colors.shadow)
			for k: int in range(5, 0, -1):
				_layer(Vector2(0.0, s * 0.016 * k), s * 0.21, _tones.tones[0])
			_layer(Vector2.ZERO, s * 0.21, colors.paper)
			_layer(Vector2.ZERO, s * 0.1, colors.ink)
			_layer(Vector2.ZERO, 0.0, KEY)
		Look.CLOTH:
			_layer(Vector2(s * 0.035, s * 0.05), s * 0.02, Color(0.22, 0.09, 0.0))
			_layer(Vector2.ZERO, 0.0, colors.paper)
		Look.STONE:
			_layer(Vector2(0.0, s * 0.03), s * 0.03, Color(0.72, 0.71, 0.78))
			_layer(Vector2(0.0, -s * 0.012), s * 0.05, colors.ink)
			_layer(Vector2.ZERO, 0.0, KEY)
	_ink.draw_set_transform(Vector2.ZERO)


func _layer(by: Vector2, rim: float, color: Color) -> void:
	if rim >= 1.0:
		_ink.draw_string_outline(Enamel.CONFIG.font, by, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, int(rim), color)
	else:
		_ink.draw_string(Enamel.CONFIG.font, by, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, color)

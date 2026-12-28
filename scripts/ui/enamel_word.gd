class_name EnamelWord
extends Control
## Una parola grande, solo per i momenti forti (All-Out, patto, nome di chi evolve): tutta intera, di smalto
## spesso, col bordo di carta (scelta da Davide il 2026-12-28 al posto delle lettere ritagliate). say la
## scrive; le bande di colore le fa lo shader enamel_word.

const SHADER: Shader = preload("res://shaders/enamel_word.gdshader")
## Il colore che lo shader riempie di bande.
const KEY: Color = Color(1.0, 0.0, 1.0)
## In parti della grandezza: orlo di carta, orlo scuro, ombra, spessore e di quanti scalini.
const PAPER_RIM: float = 0.21
const INK_RIM: float = 0.1
const SHADOW_RIM: float = 0.24
const SHADOW_BY: Vector2 = Vector2(0.05, 0.13)
const DEEP: float = 0.08
const STEPS: int = 5
const SLICES: int = 6
## Le lettere che scendono sotto la riga.
const HANGING: PackedStringArray = ["g", "j", "p", "q", "y"]

var _text: String = ""
var _at: Vector2
var _size: int = 0
var _turn: float = 0.0
var _tones: EnamelTones


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coat: ShaderMaterial = ShaderMaterial.new()
	coat.shader = SHADER
	coat.set_shader_parameter(&"grid", Enamel.CONFIG.grid)
	material = coat


## at = dove comincia la linea di base.
func say(text: String, at: Vector2, size_px: int, tones: EnamelTones, turn: float = 0.0) -> void:
	if text == _text and at == _at and size_px == _size and tones == _tones and turn == _turn:
		return
	_text = text
	_at = at
	_size = size_px
	_turn = turn
	_tones = tones
	var coat: ShaderMaterial = material
	coat.set_shader_parameter(&"tones", tones.tones)
	coat.set_shader_parameter(&"tall", float(size_px))
	queue_redraw()


## Dove sta davvero, orlo e ombra compresi, a fette da sinistra: è storta, un riquadro solo conterebbe posto che
## non occupa (per le prove).
func rooms() -> Array[Rect2]:
	var rim: float = _size * SHADOW_RIM * 0.5
	var low: float = 0.0
	for letter: String in HANGING:
		if _text.contains(letter):
			low = 0.2
	var wide: float = (Enamel.wide(_text, _size) + rim * 2.0 + _size * SHADOW_BY.x) / SLICES
	var out: Array[Rect2] = []
	for k: int in SLICES:
		out.append(Transform2D(_turn, _at) * Rect2(wide * k - rim, -_size * 0.76 - rim, wide, _size * (0.76 + low + SHADOW_BY.y) + rim * 2.0))
	return out


func _draw() -> void:
	if _text == "":
		return
	var colors: EnamelConfig = Enamel.CONFIG
	draw_set_transform(_at, _turn)
	_layer(SHADOW_BY * _size, SHADOW_RIM, colors.shadow)
	for k: int in range(STEPS, 0, -1):
		_layer(Vector2(0.0, _size * DEEP * k / STEPS), PAPER_RIM, _tones.tones[0])
	_layer(Vector2.ZERO, PAPER_RIM, colors.paper)
	_layer(Vector2.ZERO, INK_RIM, colors.ink)
	draw_string(colors.font, Vector2.ZERO, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, KEY)


func _layer(by: Vector2, rim: float, color: Color) -> void:
	draw_string_outline(Enamel.CONFIG.font, by, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, int(rim * _size), color)

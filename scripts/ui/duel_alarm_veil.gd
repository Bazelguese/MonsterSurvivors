class_name DuelAlarmVeil
extends DuelHudPart
## La scena che diventa rosso scuro quando il boss attacca, o nera quando è il suo
## attacco speciale (docs/PIANO_ALLARME.md):
## ricolora quello che sta sotto la schermata e lascia accesi gli occhi del boss.
## Serve lo schermo: senza non si vede niente.

const SHADER: Shader = preload("res://shaders/duel_alarm.gdshader")
## Fotogrammi in cui si disegna trasparente all'inizio del duello, perché la
## scheda video lo prepari mentre lo schermo è ancora nero.
const WARM_FRAMES: int = 4

var _paint_with: ShaderMaterial = ShaderMaterial.new()
var _warming: int = WARM_FRAMES


func _init() -> void:
	_paint_with.shader = SHADER
	material = _paint_with


func wanted() -> bool:
	return (state.alarm or state.dark) and not state.ended


func _open_time() -> float:
	return config.alarm_in_seconds


func _process(delta: float) -> void:
	super(delta)
	if _warming > 0:
		_warming -= 1
		queue_redraw()


## Quanto è rossa la scena (0-1).
func amount() -> float:
	return _open * (config.alarm_throat_veil if state.attack_captures and state.is_black() else config.alarm_black_veil if state.is_black() else config.alarm_veil)


func _opening() -> void:
	modulate.a = 1.0
	var colors: PackedColorArray = config.alarm_black if state.is_black() else config.alarm_red
	_paint_with.set_shader_parameter(&"deep", colors[0])
	_paint_with.set_shader_parameter(&"middle", colors[1])
	_paint_with.set_shader_parameter(&"high", colors[2])
	_paint_with.set_shader_parameter(&"amount", amount())


func _live(_delta: float) -> void:
	if wanted():
		_paint_with.set_shader_parameter(&"pulse", state.pulse * config.alarm_force)


func _draw() -> void:
	_texts.clear()
	if _open > 0.0 or _warming > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)

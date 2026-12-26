class_name DuelAlarmTeeth
extends DuelHudPart
## I denti neri e rossi sopra e sotto lo schermo, quando il boss attacca
## (docs/PIANO_ALLARME.md). Si agitano col battito; quando si è scelto si chiudono
## di scatto e spariscono. Stanno sotto a tutto il resto e non hanno scritte.

## Quanto manca alla fine del morso (1-0).
var _bite: float = 0.0
var _was_alarm: bool = false
## Il disegno di adesso: cambia a scatti, più in fretta quando il cuore batte.
var _shape: int = 0
var _wait: float = 0.0


func wanted() -> bool:
	return state.alarm and not state.ended


func _open_time() -> float:
	return config.alarm_in_seconds


func refresh() -> void:
	super()
	if _was_alarm and not state.alarm:
		_bite = 1.0
	_was_alarm = state.alarm


# Si vedono anche mentre si chiudono: quanto sporgono lo dice height().
func _opening() -> void:
	modulate.a = 1.0 if _open > 0.0 or _bite > 0.0 else 0.0


func _live(delta: float) -> void:
	if _bite > 0.0:
		_bite = maxf(_bite - delta / maxf(config.teeth_bite_seconds, 0.01), 0.0)
		_opening()
		queue_redraw()
	if not wanted():
		return
	_wait -= delta * lerpf(0.25, 1.0, state.pulse) * config.alarm_force
	if _wait <= 0.0:
		_wait = 1.0 / maxf(config.edge_fps, 1.0)
		_shape += 1
	queue_redraw()


## Quanto sporgono i denti più lunghi adesso, in pixel.
func height() -> float:
	if _bite > 0.0:
		# Il morso: avanti in un terzo del tempo, poi via.
		var gone: float = 1.0 - _bite
		return config.teeth_bite * (smoothstep(0.0, 0.35, gone) if gone < 0.35 else 1.0 - smoothstep(0.35, 1.0, gone))
	return config.teeth_height * _open * (1.0 + 0.35 * state.pulse * config.alarm_force) if wanted() else 0.0


func _draw() -> void:
	# Anche a pezzo chiuso, finché dura il morso.
	_texts.clear()
	var tall: float = height()
	if tall <= 0.5:
		return
	for low: bool in [false, true]:
		_row_of_teeth(low, tall, config.teeth_line, DuelHudState.ALARM_COLOR)
		_row_of_teeth(low, tall, 0.0, INK)


# Una fila: denti storti, ognuno lungo a modo suo.
func _row_of_teeth(low: bool, tall: float, more: float, color: Color) -> void:
	var count: int = ceili(size.x / maxf(config.teeth_width, 8.0))
	var points: PackedVector2Array = PackedVector2Array([Vector2(-20.0, -20.0)])
	for k: int in count * 2 + 1:
		var x: float = k * 0.5 * config.teeth_width + (_chance(k, 1) - 0.5) * config.teeth_width * 0.3
		var y: float = tall * (lerpf(0.55, 1.0, _chance(k, _shape)) if k % 2 == 1 else lerpf(0.12, 0.3, _chance(k, _shape)))
		points.append(Vector2(clampf(x, -20.0, size.x + 20.0), y + more))
	points.append(Vector2(size.x + 21.0, -20.0))
	if low:
		for k: int in points.size():
			points[k].y = size.y - points[k].y
	draw_colored_polygon(points, color)


# Un numero fra 0 e 1, sempre lo stesso per lo stesso dente e lo stesso scatto.
static func _chance(k: int, step: int) -> float:
	return fposmod(sin(k * 78.233 + step * 12.9898) * 43758.5453, 1.0)

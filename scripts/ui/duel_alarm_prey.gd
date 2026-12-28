class_name DuelAlarmPrey
extends DuelHudPart
## Il riquadro di chi è nel mirino, sotto al titolo dell'allarme
## (docs/PIANO_ALLARME.md): il suo muso che trema e la vita che perderebbe con la
## voce del menu che si sta guardando. Se non gli succede niente si calma, e il
## fondo da rosso diventa del suo colore. Se l'attacco prende tutti ci sono tutti.

## Al buio c'è una lastra sola con un "?": who è UNKNOWN.
const UNKNOWN: int = -1

## Il titolo sotto cui sta.
var banner: DuelBanner

## Per ognuno: quanto perderebbe e se andrebbe KO. Restano anche mentre si chiude.
var _losses: PackedInt32Array = PackedInt32Array()
var _falls: PackedByteArray = PackedByteArray()
## I numeri sono appena cambiati (1-0): saltano.
var _pop: float = 0.0
## Il tremito, a scatti.
var _step: int = 0
var _wait: float = 0.0


func wanted() -> bool:
	return state.alarm and state.helping and not state.prey.is_empty() and not state.ended


func _open_time() -> float:
	return config.alarm_in_seconds


func refresh() -> void:
	super()
	var end: DuelInterventions.Outcome = state.outcome()
	if not wanted() or end == null:
		return
	var losses: PackedInt32Array = PackedInt32Array()
	var falls: PackedByteArray = PackedByteArray()
	for one: Dictionary in state.prey:
		var nobody: bool = one["who"] == UNKNOWN
		losses.append((state.dark_span(end).y if not end.cases.is_empty() else end.total()) if nobody else end.losses.get(one["who"], 0))
		falls.append(1 if (not end.falls.is_empty() if nobody else end.falls.has(one["who"])) else 0)
	if losses != _losses or falls != _falls:
		_pop = 1.0
	_losses = losses
	_falls = falls


func _live(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta / maxf(config.prey_pop_seconds, 0.01), 0.0)
		queue_redraw()
	if not wanted():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0 / maxf(config.alarm_tremble_fps, 1.0)
		_step += 1
		queue_redraw()


## Quanto è spostato adesso il muso numero k: trema se il colpo gli fa male, di
## più a ogni battito.
func shiver(k: int) -> Vector2:
	if k >= _losses.size() or _losses[k] <= 0:
		return Vector2.ZERO
	var force: float = config.prey_shiver * config.alarm_force * (0.45 + 0.55 * state.pulse) * (1.5 if _falls[k] == 1 else 1.0)
	return Vector2.from_angle(fposmod(sin(_step * 12.9898 + k * 78.233) * 43758.5453, 1.0) * TAU) * force


func _box() -> Rect2:
	return Rect2(0.0, 0.0, config.prey_size.x, config.prey_size.y)


func _place() -> void:
	_lay(Vector2((_open - 1.0) * config.prey_size.x, banner.alarm_bottom() + config.prey_gap), config.prey_turn)


func area() -> Rect2:
	if _open <= 0.5 or not wanted():
		return Rect2()
	return get_global_transform() * (_at * _box().grow(5.0))


func _paint() -> void:
	_place()
	var count: int = mini(state.prey.size(), _losses.size())
	for k: int in count:
		_paint_one(k, count)


# La lastra numero k: comincia fuori dallo schermo, a destra è tagliata di sbieco.
func _paint_one(k: int, count: int) -> void:
	var one: Dictionary = state.prey[k]
	var hurt: bool = _losses[k] > 0
	var falls: bool = _falls[k] == 1
	var wide: float = config.prey_size.x / count
	var tall: float = config.prey_size.y
	var cut: float = config.prey_cut
	var left: float = wide * k
	var plate: PackedVector2Array = PackedVector2Array([
			Vector2(left + (cut if k > 0 else -60.0), 0.0), Vector2(left + wide, 0.0),
			Vector2(left + wide - cut, tall), Vector2(left if k > 0 else -60.0, tall)])
	var color: Color = DuelHudState.ALARM_COLOR if hurt else (one["color"] as Color)
	draw_polygon(plate, PackedColorArray([color.darkened(0.6), color.darkened(0.15), color.darkened(0.4), color.darkened(0.75)]))
	# Il muso, ritagliato dentro la lastra: gli occhi al centro della parte libera.
	var texture: Texture2D = one["face"]
	if texture != null:
		var side: float = tall * (config.prey_face if count == 1 else config.prey_face * 0.62)
		var center: Vector2 = Vector2(left + wide * (0.7 if count == 1 else 0.52), tall * (0.5 if count == 1 else 0.36)) + shiver(k)
		var uvs: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in plate:
			var uv: Vector2 = (point - center) / side + (one["eyes"] as Vector2)
			uvs.append(Vector2(1.0 - uv.x, uv.y) if one["mirrored"] else uv)
		draw_colored_polygon(plate, Color.WHITE, uvs, texture)
	elif one["who"] == UNKNOWN:
		var at: Vector2 = Vector2(left + wide * 0.76, tall * 0.5) + shiver(k)
		_title(at + Vector2(0.0, tall * 0.31), "?", roundi(tall * 0.86), DuelHudState.ALARM_COLOR, 0.5, INK)
	ElectricUi.outline(self, plate, INK, 9.0)
	ElectricUi.outline(self, plate, CREAM, 3.5)
	_paint_words(k, count, left, wide, tall, hurt, falls)


func _paint_words(k: int, count: int, left: float, wide: float, tall: float, hurt: bool, falls: bool) -> void:
	var one: Dictionary = state.prey[k]
	var alone: bool = count == 1
	var x: float = left + (34.0 if alone else 20.0)
	var room: float = wide * 0.48 if alone else wide - 44.0
	var unknown: bool = one["who"] == UNKNOWN
	var title: String = _guess_title() if unknown else state.target_name(one["who"])
	var name_size: int = ElectricUi.fit(ElectricUi.title_font(), title, 44 if alone else 28, room, 0.5, 14)
	_title(Vector2(x, tall - (24.0 if alone else 16.0)), title, name_size, CREAM, 0.0, INK)
	var number: String = "−%d" % _losses[k] if hurt else "0"
	var end: DuelInterventions.Outcome = state.outcome()
	if unknown and hurt and end != null and not end.cases.is_empty():
		var span: Vector2i = state.dark_span(end)
		number = "−%d" % span.y if span.x == span.y else "−%d / −%d" % [span.x, span.y]
	var letters: int = ElectricUi.fit(ElectricUi.title_font(), number, config.prey_number_size if alone else roundi(config.prey_number_size * 0.5), room, 0.5, 20)
	# Il numero salta attorno al suo posto quando cambia.
	var at: Vector2 = Vector2(x, tall - (88.0 if alone else 54.0))
	var before: Transform2D = _at
	var grow: float = 1.0 + 0.3 * _pop * _pop
	_at = before * Transform2D(0.0, Vector2(grow, grow), 0.0, at)
	draw_set_transform_matrix(_at)
	_title(Vector2.ZERO, number, letters, CREAM if hurt else LIFE, 0.0, INK)
	_at = before
	draw_set_transform_matrix(_at)
	if falls:
		var word: String = "KO POSSIBILE" if unknown else ("ANDREBBE KO" if one["who"] > 0 else "CADREBBE")
		if alone:
			_tag(Vector2(x - 4.0, 14.0), word, INK, 30)
		else:
			_tag(Vector2(x - 6.0, 8.0), "KO", INK, 24)


# Al buio: chi si sta per coprire, o la domanda.
func _guess_title() -> String:
	var row: DuelInterventions.Row = state.help_row(state.cursor)
	return "se punta %s" % state.target_name(row.cover) if row != null and row.cover >= 0 else "su chi?"

class_name DuelBanner
extends DuelHudPart
## In alto a sinistra: di chi è il turno, o il nome dell'attacco del boss.


func wanted() -> bool:
	return not state.is_playing() and not state.ended and not _line().is_empty()


func _line() -> String:
	if state.side == DuelSystem.Side.PLAYER:
		return "Giro %d" % state.round
	if state.sleeping:
		return "Il boss dorme: salta il turno"
	return "Il boss è a terra: salta il turno" if state.skips_turn and state.attack_name.is_empty() else state.attack_name


func _paint() -> void:
	var line: String = _line()
	var mine: bool = state.side == DuelSystem.Side.PLAYER
	var text_size: int = 34 if mine else 50
	var color: Color = GOLD if mine or state.down else WARM
	_lay(config.banner_at, -2.0)
	var width: float = ElectricUi.text_width(ElectricUi.title_font(), line, text_size, 0.5)
	if mine:
		width += 16.0 + ElectricUi.text_width(ElectricUi.title_font(), "tocca a te", text_size, 0.5)
	_slab(Rect2(-60.0, -text_size * 0.95, width + 90.0, text_size * 1.3), Color(INK, 0.88), 16.0)
	_slab(Rect2(-60.0, text_size * 0.35, width + 70.0, 6.0), color, 2.0)
	var x: float = _title(Vector2.ZERO, line, text_size, CREAM)
	if mine:
		_title(Vector2(x + 16.0, 0.0), "tocca a te", text_size, color)
	elif state.with_help and not state.attack_line().is_empty():
		_lay(config.banner_at + Vector2(3.0, text_size * 0.98), -2.0)
		var under: float = ElectricUi.text_width(ElectricUi.small_font(), state.attack_line(), 25, 0.5)
		_slab(Rect2(-60.0, -23.0, under + 82.0, 32.0), Color(INK, 0.88), 8.0)
		_small(Vector2.ZERO, state.attack_line(), 25, color.lightened(0.35))

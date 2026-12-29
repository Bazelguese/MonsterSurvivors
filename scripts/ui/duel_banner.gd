class_name DuelBanner
extends DuelHudPart
## In alto a sinistra: di chi è il turno, o il nome dell'attacco del boss. Quando
## si sceglie chi interviene grida che il boss attacca: grande al primo attacco
## del turno, più piccolo dopo.

## Da quando è cominciato l'allarme (0-1): il titolo piomba giù.
var _slam: float = 1.0
var _was_alarm: bool = false
## Il titolo com'era quando la schermata ha cominciato ad andarsene.
var _leaves_red: bool = false


func refresh() -> void:
	super()
	if state.alarm and not _was_alarm:
		_slam = 0.0
	if not state.away:
		_leaves_red = state.alarm
	_was_alarm = state.alarm


func _live(delta: float) -> void:
	if _slam < 1.0:
		_slam = minf(_slam + delta / maxf(config.alarm_in_seconds, 0.01), 1.0)
		queue_redraw()


func wanted() -> bool:
	return not state.is_playing() and not state.ended and not _line().is_empty()


func _line() -> String:
	if state.side == DuelSystem.Side.PLAYER:
		return "Giro %d" % state.round
	if state.sleeping:
		return "Il boss dorme: salta il turno"
	return "Il boss è a terra: salta il turno" if state.skips_turn and state.attack_name.is_empty() else state.attack_name


func _paint() -> void:
	if state.alarm or _leaves_red:
		_paint_alarm()
		return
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


# L'attacco speciale: il titolo è il suo nome, su due righe grandi.
func _paint_special(grow: float) -> float:
	var words: PackedStringArray = state.attack_name.to_upper().split(" ", true, 1)
	var letters: int = config.alarm_special_size
	for line: String in words:
		letters = mini(letters, ElectricUi.fit(ElectricUi.title_font(), line, letters, config.alarm_special_wide, 0.5, 30))
	_lay(config.alarm_at + Vector2(0.0, letters - config.alarm_name_size) * 0.5, config.alarm_turn, grow)
	_title(Vector2.ZERO, words[0], letters, CREAM, 0.0, INK)
	if words.size() > 1:
		_title(Vector2(-6.0, letters * 0.88), words[1], letters, DuelHudState.ALARM_COLOR, 0.0, INK)
	return config.alarm_title_size * 0.88


## Fin dove arrivano le scritte dell'allarme.
func alarm_bottom() -> float:
	return config.alarm_at.y + (config.alarm_title_size * 0.88 if state.alarm_strong or state.alarm_black() else 0.0) + 102.0


# "RAMPASSO ATTACCA!", con sotto il nome dell'attacco, quanti colpi e su chi.
func _paint_alarm() -> void:
	var who: String = state.boss.title().to_upper()
	var red: Color = DuelHudState.ALARM_COLOR
	var grow: float = lerpf(1.7, 1.0, _slam * _slam)
	var y: float = 0.0
	if state.alarm_black():
		y = _paint_special(grow)
	elif state.alarm_strong:
		_lay(config.alarm_at, config.alarm_turn, grow)
		# Un nome lungo si stringe, se no arriva fino agli occhi del boss.
		var letters: int = ElectricUi.fit(ElectricUi.title_font(), who, config.alarm_name_size, config.alarm_name_wide, 0.5, 30)
		_title(Vector2(8.0, 0.0), who, letters, CREAM, 0.0, INK)
		y = config.alarm_title_size * 0.88
		_title(Vector2(-8.0, y), "ATTACCA!", config.alarm_title_size, red, 0.0, INK)
	else:
		_lay(config.alarm_at, config.alarm_turn * 0.6, grow)
		var x: float = _title(Vector2.ZERO, who, config.alarm_short_size, CREAM, 0.0, INK)
		_title(Vector2(x + 14.0, 0.0), "ATTACCA!", config.alarm_short_size, red, 0.0, INK)
	# Sotto al titolo, dritto: si legge.
	_lay(config.alarm_at + Vector2(6.0, y + 58.0), -2.0)
	var font: Font = ElectricUi.title_font()
	var under_title: String = "%s: attacco speciale" % state.boss.title() if state.alarm_black() else state.attack_name
	var wide: float = ElectricUi.text_width(font, under_title, 40, 0.5)
	_slab(Rect2(-70.0, -36.0, wide + 92.0, 48.0), Color(INK, 0.9), 12.0)
	_title(Vector2.ZERO, under_title, 40, CREAM)
	if state.attack_line().is_empty():
		return
	_lay(config.alarm_at + Vector2(8.0, y + 93.0), -2.0)
	var under: float = ElectricUi.text_width(ElectricUi.small_font(), state.attack_line(), 25, 0.5)
	_slab(Rect2(-70.0, -23.0, under + 92.0, 32.0), Color(INK, 0.9), 8.0)
	_small(Vector2.ZERO, state.attack_line(), 25, red.lightened(0.4))

class_name DuelNameTag
extends DuelHudPart
## Il nome di chi agisce, grande accanto a lui quando la camera gli è addosso, con
## le tacche della sua linea e chi altro può agire. Nella scelta del bersaglio
## dice con quale mossa. Sta fermo sullo schermo, sopra le caselle della squadra.

const NAME_SIZE: int = 80

var _whose: Array = []


func wanted() -> bool:
	return state.picks_what()


func _open_time() -> float:
	return config.fan_open_seconds


func refresh() -> void:
	super()
	var whose: Array = [state.fighter, state.overview]
	if state.is_choosing() and whose != _whose:
		_whose = whose
		_open = 0.0
		modulate.a = 0.0
	_opening()


func _opening() -> void:
	if config != null:
		position = config.name_at - Vector2((1.0 - smoothstep(0.0, 1.0, _open)) * 120.0, 0.0)


func _paint() -> void:
	if not state.is_choosing():
		return
	var color: Color = state.fighter_color(state.fighter)
	_lay(Vector2.ZERO, config.name_turn)
	var title: String = state.fighter_name(state.fighter)
	var text_size: int = ElectricUi.fit(ElectricUi.title_font(), title, NAME_SIZE, config.name_width, 0.5)
	var width: float = ElectricUi.text_width(ElectricUi.title_font(), title, text_size, 0.5)
	_slab(Rect2(-10.0, 9.0, width + 24.0, 9.0), color, 4.0)
	_title(Vector2.ZERO, title, text_size, CREAM, 0.0, INK)
	if state.targeting:
		var ask: float = _title(Vector2(0.0, 50.0), state.question(), 34, GOLD, 0.0, INK)
		_small(Vector2(ask + 16.0, 49.0), state.asking, 23, CREAM, 0.0, INK)
		return
	var line: Array = state.line_of(state.fighter)
	var y: float = 46.0
	if state.helping:
		var asked: float = _title(Vector2(0.0, y), "chi copre?" if state.covering else "interviene?", 28, GOLD, 0.0, INK)
		var strength: String = state.help_strength_text()
		if not strength.is_empty():
			var at: float = asked + 18.0
			var size_of: int = ElectricUi.fit(ElectricUi.small_font(), strength, 21, config.name_width - at, 0.5, 15)
			_slab(Rect2(at - 9.0, y - 22.0, ElectricUi.text_width(ElectricUi.small_font(), strength, size_of, 0.5) + 18.0, 29.0), Color(INK, 0.85), 6.0)
			_small(Vector2(at, y - 1.0), strength, size_of, GOLD if state.helps_fully(state.fighter) else CREAM, 0.0, INK)
		y += 38.0
	elif state.ordering:
		_title(Vector2(0.0, y), "chi entra?" if state.asks_who_enters() else "che ordine dà?", 28, GOLD, 0.0, INK)
		y += 38.0
	elif not state.return_text(state.fighter).is_empty():
		_title(Vector2(0.0, y), state.return_text(state.fighter), 28, GOLD, 0.0, INK)
		y += 38.0
	if not line.is_empty():
		_slab(Rect2(-10.0, y - 24.0, ElectricUi.text_width(ElectricUi.small_font(), line[0], 25, 0.5) + 34.0 + 24.3 * (line[2] as int), 32.0), Color(INK, 0.85), 6.0)
		var named: float = _small(Vector2(0.0, y), line[0], 25, CREAM, 0.0, INK)
		_notches(Vector2(named + 24.0, y - 9.0), line[1], line[2], 9.0, GOLD)
		y += 34.0
	var passive: String = state.passive_name(state.fighter)
	if not passive.is_empty():
		var said: String = "passiva: %s" % passive
		_slab(Rect2(-10.0, y - 21.0, ElectricUi.text_width(ElectricUi.small_font(), said, 21, 0.5) + 20.0, 28.0), Color(INK, 0.85), 6.0)
		_small(Vector2(0.0, y - 1.0), said, 21, CREAM, 0.0, INK)
		y += 32.0
	var others: String = state.others_to_act()
	if not others.is_empty() and not state.covering:
		# Sotto c'è il corpo del mostro, chiaro o scuro: serve un fondo.
		var text: String = ("fai intervenire %s" if state.helping else "fai agire %s") % others
		var key: float = ElectricUi.text_width(ElectricUi.title_font(), "A / D", 22, 0.5)
		var small_size: int = ElectricUi.fit(ElectricUi.small_font(), text, 20, config.name_width - key - 10.0, 0.5, 15)
		_slab(Rect2(-10.0, y - 20.0, key + 30.0 + ElectricUi.text_width(ElectricUi.small_font(), text, small_size, 0.5), 27.0), Color(INK, 0.85), 6.0)
		_title(Vector2(0.0, y), "A / D", 22, GOLD, 0.0, INK)
		_small(Vector2(key + 10.0, y - 1.0), text, small_size, CREAM, 0.0, INK)

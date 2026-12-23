class_name DuelNameTag
extends DuelHudPart
## Il nome del mostro di turno, grande ai suoi piedi, con le tacche della sua
## linea e chi altro può agire. Nella scelta del bersaglio dice con quale mossa.

const NAME_SIZE: int = 80

var _front: Vector2 = Vector2.INF
## Dov'è il domatore (0-1 in orizzontale): il nome gli sta accanto, mai sopra.
var _tamer: float = INF
var _whose: int = -1


func wanted() -> bool:
	return state.is_choosing()


func _open_time() -> float:
	return config.fan_open_seconds


func refresh() -> void:
	super()
	if state.is_choosing() and state.fighter != _whose:
		_whose = state.fighter
		_open = 0.0
		modulate.a = 0.0
	_place()


## I piedi di chi ha la parola, da 0 a 1 sullo schermo.
func stand_at(at: Vector2) -> void:
	_front = at
	_place()


## Il domatore è qui (0-1 in orizzontale).
func keep_off(tamer: float) -> void:
	_tamer = tamer
	_place()


func _opening() -> void:
	_place()


func _place() -> void:
	if config == null:
		return
	var room: Vector2 = get_viewport_rect().size
	var feet: Vector2 = _front if _front.is_finite() else config.front_default
	var at: Vector2 = feet * room + config.name_offset
	if is_finite(_tamer):
		if feet.x >= _tamer:
			at.x = maxf(at.x, _tamer * room.x + config.name_from_tamer)
		else:
			at.x = minf(at.x, _tamer * room.x - config.name_from_tamer - config.name_width)
	at.x = maxf(at.x, config.name_margin)
	position = at - Vector2((1.0 - smoothstep(0.0, 1.0, _open)) * 120.0, 0.0)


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
		var ask: float = _title(Vector2(0.0, 50.0), "su chi?", 34, GOLD, 0.0, INK)
		_small(Vector2(ask + 16.0, 49.0), state.asking, 23, CREAM, 0.0, INK)
		return
	var line: Array = state.line_of(state.fighter)
	var y: float = 46.0
	if state.helping:
		_title(Vector2(0.0, y), "interviene?", 28, GOLD, 0.0, INK)
		y += 38.0
	if not line.is_empty():
		var named: float = _small(Vector2(0.0, y), line[0], 25, CREAM, 0.0, INK)
		_notches(Vector2(named + 24.0, y - 9.0), line[1], line[2], 9.0, GOLD)
		y += 30.0
	var others: String = state.others_to_act()
	if not others.is_empty():
		var key: float = _title(Vector2(0.0, y), "A / D", 22, GOLD, 0.0, INK)
		var text: String = ("fai intervenire %s" if state.helping else "fai agire %s") % others
		_small(Vector2(key + 10.0, y - 1.0), text, ElectricUi.fit(ElectricUi.small_font(), text, 20, config.name_width - key - 10.0, 0.5, 15), CREAM, 0.0, INK)

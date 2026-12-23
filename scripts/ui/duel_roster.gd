class_name DuelRoster
extends DuelHudPart
## Chi agisce? Nella vista generale, sotto il boss, i nomi della squadra, e per
## ultimo il domatore se può dare un ordine
## (docs/PIANO_ORDINI_DOMATORE.md, sezione 3). Chi è scelto è una lastra chiara
## con le sue tacche e quello che le sue mosse promettono; gli altri strisce
## scure, grigie se in questo giro non possono più agire. Con Invio la camera va
## addosso a chi è scelto e al suo posto si apre il ventaglio delle mosse.

const NAME_SIZE: int = 54
const STRIP_NAME_SIZE: int = 28
const TAG_SIZE: int = 19
## Dove cominciano le scritte della lastra chiara.
const CARD_LEFT: float = 104.0

## Quanto è aperta come lastra ogni voce (0-1).
var _raised: PackedFloat32Array = PackedFloat32Array()
var _was: int = -1


func wanted() -> bool:
	return state.picks_who()


# Scelto chi agisce, i nomi lasciano subito il posto alle sue mosse.
func _open_time() -> float:
	return config.fan_open_seconds if wanted() else config.fan_fold_seconds


func refresh() -> void:
	super()
	if state.picks_who() and _raised.size() != state.who_count():
		_raised.resize(state.who_count())
		_raised.fill(0.0)
		_raised[state.fighter] = 1.0


func _live(delta: float) -> void:
	if not state.picks_who():
		return
	if state.fighter != _was:
		_was = state.fighter
		_stir = 1.0
	_run_edges(delta)
	for row: int in _raised.size():
		var goal: float = 1.0 if row == state.fighter else 0.0
		if _raised[row] != goal:
			_raised[row] = move_toward(_raised[row], goal, delta / maxf(config.cursor_seconds, 0.01))
			queue_redraw()


# Quanto è alta una voce adesso.
func _height(row: int) -> float:
	return lerpf(config.roster_row.y, config.roster_card.y, _raised[row])


# Il centro del bordo sinistro di una voce: finiscono in basso, sopra il Focus.
func _spot(row: int) -> Vector2:
	var y: float = config.fan_room.end.y
	for k: int in range(_raised.size() - 1, row, -1):
		y -= _height(k) + config.roster_gap
	return Vector2(config.fan_room.position.x + 14.0 * (_raised.size() - 1 - row), y - _height(row) * 0.5)


## Il rettangolo di una voce sullo schermo.
func row_rect(row: int) -> Rect2:
	var box: Vector2 = config.roster_card if row == state.fighter else config.roster_row
	return Rect2(_spot(row) - Vector2(0.0, box.y * 0.5), box)


func area() -> Rect2:
	var out: Rect2 = Rect2()
	if shown_texts().is_empty():
		return out
	for row: int in _raised.size():
		out = row_rect(row) if row == 0 else out.merge(row_rect(row))
	return out


func _paint() -> void:
	if not state.is_choosing() or _raised.size() != state.who_count():
		return
	for row: int in _raised.size():
		_row = row
		if row == state.fighter:
			_paint_card(row)
		else:
			_paint_strip(row)
	_row = -1


func _paint_strip(row: int) -> void:
	var usable: bool = row < state.can_act.size() and state.can_act[row] == 1
	var color: Color = state.fighter_color(row) if usable else GREY.darkened(0.35)
	var ink: Color = CREAM if usable else GREY
	_lay(_spot(row))
	var box: Vector2 = config.roster_row
	var rect: Rect2 = Rect2(0.0, -box.y * 0.5, box.x, box.y)
	_edge_tip(config.edge_of(state.fighter_type(row)), rect, 11.0, color, INK, 4.0, row * 0.37)
	_slab(rect, Color(INK, 0.92 if usable else 0.78), 11.0)
	_slab(Rect2(rect.position, Vector2(9.0, box.y)), color, 11.0)
	_title(Vector2(32.0, 11.0), str(row + 1), 31, color.lightened(0.3) if usable else GREY, 0.5)
	var why: String = state.idle_reason(row)
	var width: float = _small(Vector2(box.x - 18.0, 8.0), why, 20, GREY, 1.0) if not why.is_empty() else 0.0
	_put(ElectricUi.body_font(), Vector2(56.0, 10.0), state.fighter_name(row), ElectricUi.fit(ElectricUi.body_font(), state.fighter_name(row), STRIP_NAME_SIZE, box.x - 96.0 - width, 0.5, 16), ink)


func _paint_card(row: int) -> void:
	_lay(_spot(row), 0.0, lerpf(0.94, 1.0, _raised[row]))
	var box: Vector2 = config.roster_card
	var color: Color = state.fighter_color(row)
	var rect: Rect2 = Rect2(0.0, -box.y * 0.5, box.x, box.y)
	_slab(rect.grow(8.0), INK, 18.0)
	_edge_around(config.edge_of(state.fighter_type(row)), rect, 18.0, color, INK, 7.0)
	_slab(rect, color, 18.0)
	_slab(Rect2(rect.position + Vector2(80.0, 5.0), Vector2(box.x - 85.0, box.y - 10.0)), CREAM, 17.0)
	_title(Vector2(40.0, 28.0), str(row + 1), 78, CREAM, 0.5, INK)
	var right: float = box.x - 30.0
	var top: float = rect.position.y
	var title: String = state.fighter_name(row)
	_title(Vector2(CARD_LEFT, top + 52.0), title, ElectricUi.fit(ElectricUi.title_font(), title, NAME_SIZE, right - CARD_LEFT, 0.5, 24), INK)
	var line: Array = state.line_of(row)
	if not line.is_empty():
		var named: float = _small(Vector2(CARD_LEFT - 2.0, top + 82.0), line[0], 22, INK)
		_notches(Vector2(CARD_LEFT + named + 18.0, top + 74.0), line[1], line[2], 8.0, color.darkened(0.2), Color(INK, 0.08), INK)
	elif state.is_tamer_picked():
		_small(Vector2(CARD_LEFT - 2.0, top + 82.0), "un ordine per giro, in più", 22, INK)
	# In fondo cosa promettono le sue mosse, e il tasto per andargli addosso.
	var key: float = _small(Vector2(right, top + box.y - 14.0), "scegli l'ordine" if state.is_tamer_picked() else "scegli la mossa", 20, INK, 1.0)
	_title(Vector2(right - key - 10.0, top + box.y - 13.0), "INVIO", 25, color.darkened(0.35), 1.0)
	var x: float = CARD_LEFT - 6.0
	for promise: Array in state.promises():
		x += _tag(Vector2(x, top + box.y - 36.0), promise[0], promise[1], TAG_SIZE) + 12.0

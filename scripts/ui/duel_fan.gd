class_name DuelFan
extends DuelHudPart
## Il ventaglio delle mosse, sotto il boss: chi agisce si vede da vicino a sinistra. La voce
## col cursore è una carta grande e chiara con tutto quello che c'è da sapere;
## le altre sono strisce scure con numero, nome, danno, costo e un segno solo.
## Per "su chi?" ci sono i bersagli al posto delle mosse; nel turno del boss i
## modi di intervenire, e ognuno dice già come finirà.
## Nasce dai piedi di chi agisce, col bordo del suo elemento (DuelEdge), e quando
## la scelta passa ad altri ci rientra; la coda la disegna DuelMenuTail.
## Ogni voce si disegna attorno al centro del suo bordo sinistro.

## Al buio: scelta la mossa si dirà anche chi coprire.
const ASKS: String = "poi: chi copre?"
const TAG_SIZE: int = 18
const TAG_SMALL: int = 16
const NOTE_LARGEST: int = 21
const NOTE_SMALLEST: int = 16
## Come finirà l'attacco: sulla carta e sulle strisce.
const OUTCOME_LARGEST: int = 23
const OUTCOME_SMALLEST: int = 15
const STRIP_SMALLEST: int = 15
## Dove cominciano le scritte della carta, e dove finiscono.
const CARD_LEFT: float = 106.0
const CARD_RIGHT: float = 34.0

## Quanto è aperta come carta ogni voce (0-1).
var _raised: PackedFloat32Array = PackedFloat32Array()
## Di chi è il ventaglio che si vede: se cambia, si riapre.
var _whose: Array = []
## La scelta com'era all'ultimo cambio, e quella che sta rientrando nei piedi del
## mostro di prima (con le sue voci aperte), e quanto manca (1-0).
var _last: DuelHudState
var _last_raised: PackedFloat32Array = PackedFloat32Array()
var _old: DuelHudState
var _old_raised: PackedFloat32Array = PackedFloat32Array()
var _fold: float = 0.0
## Quella che si sta disegnando adesso rientra.
var _folding: bool = false
var _was_cursor: int = -1


func wanted() -> bool:
	return state.picks_what()


func _open_time() -> float:
	return config.fan_open_seconds


func refresh() -> void:
	super()
	var whose: Array = [state.fighter, state.targeting, state.helping, state.ordering, state.covering] if wanted() else []
	if whose != _whose:
		_whose = whose
		if _last != null and _open > 0.3:
			_old = _last
			_old_raised = _last_raised
			_fold = 1.0
		_last = null
		_open = 0.0
		# Un elenco nuovo: quello di prima serve a chi rientra.
		_raised = PackedFloat32Array()
		_stir = 1.0
	if not wanted():
		return
	if _raised.size() != state.names.size():
		_raised.resize(state.names.size())
		_raised.fill(0.0)
		_raised[state.cursor] = 1.0
	if state.cursor != _was_cursor:
		_was_cursor = state.cursor
		_stir = 1.0
	_last = state.frozen()
	_last_raised = _raised


func _opening() -> void:
	# Si vede subito: a nascere piano ci pensano le voci.
	modulate.a = 1.0 if _open > 0.0 or _fold > 0.0 else 0.0


# Quanto è alto il ventaglio: una carta e le altre strisce.
func _height() -> float:
	return config.card_size.y + (config.row_size.y + config.row_gap) * maxi(state.names.size() - 1, 0)


func _live(delta: float) -> void:
	if _fold > 0.0:
		_fold = maxf(_fold - delta / maxf(config.fan_fold_seconds, 0.01), 0.0)
		if _fold <= 0.0:
			_old = null
			_opening()
		queue_redraw()
	if not wanted():
		return
	_run_edges(delta)
	for row: int in _raised.size():
		var goal: float = 1.0 if row == state.cursor else 0.0
		if _raised[row] != goal:
			_raised[row] = move_toward(_raised[row], goal, delta / maxf(config.cursor_seconds, 0.01))
			queue_redraw()


func _draw() -> void:
	super()
	if _old == null or _fold <= 0.0:
		return
	# Il ventaglio di prima: stesso disegno, coi dati di allora; non si legge più.
	var now: Array = [state, _raised, _texts]
	state = _old
	_raised = _old_raised
	_texts = []
	_folding = true
	_paint()
	_folding = false
	state = now[0]
	_raised = now[1]
	_texts = now[2]


# Il centro del bordo sinistro di una voce e di quanti gradi è girata: a
# ventaglio, con quelle in mezzo più avanti.
func _spot(row: int) -> Array:
	var room: Rect2 = config.fan_room
	var y: float = maxf(room.get_center().y - _height() * 0.5, room.position.y)
	for k: int in row:
		y += lerpf(config.row_size.y, config.card_size.y, _raised[k]) + config.row_gap
	y += lerpf(config.row_size.y, config.card_size.y, _raised[row]) * 0.5
	var half: float = maxf((_raised.size() - 1) * 0.5, 0.5)
	var off: float = row - (_raised.size() - 1) * 0.5
	var flat: float = 1.0 - _raised[row] * 0.7
	return [Vector2(room.position.x - config.fan_curve * pow(off / half, 2.0) * flat, y), off * config.fan_turn * flat]


# Quanto è uscita una voce dai piedi del mostro (0-1, e un po' oltre).
func _out(row: int) -> float:
	if _folding:
		return _fold * _fold
	var from: float = config.fan_wait + config.fan_stagger * absi(row - state.cursor)
	return _spring((_open - from) / maxf(1.0 - config.fan_wait - config.fan_stagger * maxi(_raised.size() - 1, 0), 0.05), config.fan_snap)


# Da qui si disegna una voce: al suo posto, o in strada dai piedi del mostro.
func _lay_row(row: int, grow: float = 1.0) -> void:
	var spot: Array = _spot(row)
	var out: float = _out(row)
	if is_equal_approx(out, 1.0):
		_lay(spot[0], spot[1], grow)
		return
	_lay(_root().lerp(spot[0], out), lerpf(-14.0, spot[1], out), maxf(grow * out, 0.001))


# I piedi di chi si guarda, in pixel. Finché la scena non li dice, accanto al ventaglio.
func _root() -> Vector2:
	if not state.menu_root.is_finite():
		return config.fan_room.position + Vector2(-200.0, config.fan_room.size.y)
	return (state.menu_root * size).clamp(Vector2(0.0, size.y * 0.5), Vector2(config.fan_room.position.x - 120.0, config.tail_lowest))


## Le code da disegnare: [da dove, fin dove, colore, quanto è cresciuta].
func tails() -> Array[Array]:
	var out: Array[Array] = []
	if _old != null and _fold > 0.0:
		var now: Array = [state, _raised]
		state = _old
		_raised = _old_raised
		out.append(_tail(_fold))
		state = now[0]
		_raised = now[1]
	if wanted() and _open > 0.0 and _raised.size() == state.names.size():
		out.append(_tail(clampf(_open / maxf(config.fan_wait * 2.0, 0.05), 0.0, 1.0)))
	return out


func _tail(share: float) -> Array:
	# Scorrendo le voci la coda va da una carta all'altra insieme a loro.
	var end: Vector2 = Vector2.ZERO
	var whole: float = 0.0
	for row: int in _raised.size():
		end += (_spot(row)[0] as Vector2) * _raised[row]
		whole += _raised[row]
	end = end / whole if whole > 0.0 else _spot(state.cursor)[0]
	return [_root(), end + Vector2(20.0, 0.0), _tint(state.cursor), share]


# Il colore di una voce, spento se non si può scegliere.
func _tint(row: int) -> Color:
	return state.menu_color(row) if state.is_usable(row) else GREY.darkened(0.3)


func _edge() -> DuelEdge:
	return config.edge_of(state.fighter_type(state.fighter))


## La cima del ventaglio, aperto del tutto: non cambia scorrendo le voci.
func top() -> float:
	return maxf(config.fan_room.get_center().y - _height() * 0.5, config.fan_room.position.y)


## Il rettangolo di una voce sullo schermo.
func row_rect(row: int) -> Rect2:
	var spot: Array = _spot(row)
	var box: Vector2 = config.card_size if row == state.cursor else config.row_size
	var turned: Transform2D = Transform2D(deg_to_rad(spot[1]), spot[0])
	return get_global_transform() * (turned * Rect2(0.0, -box.y * 0.5, box.x, box.y))


func area() -> Rect2:
	var out: Rect2 = Rect2()
	if shown_texts().is_empty():
		return out
	for row: int in _raised.size():
		out = row_rect(row) if row == 0 else out.merge(row_rect(row))
	return out


func _paint() -> void:
	if not state.is_choosing() or _raised.size() != state.names.size():
		return
	for row: int in state.names.size():
		if row != state.cursor:
			_paint_strip(row)
	_paint_card(state.cursor)
	_row = -1


func _paint_strip(row: int) -> void:
	_row = row
	_lay_row(row)
	var box: Vector2 = config.row_size
	var usable: bool = state.is_usable(row)
	var lit: bool = state.is_lit(row)
	var color: Color = state.menu_color(row) if usable else GREY.darkened(0.35)
	var ink: Color = CREAM if usable else GREY
	var rect: Rect2 = Rect2(0.0, -box.y * 0.5, box.x, box.y)
	if lit:
		_slab(rect.grow(4.0), GOLD, 10.0)
	_edge_tip(_edge(), rect, 10.0, color, GOLD if lit else INK, 4.0, row * 0.37)
	_slab(rect, Color(INK, 0.92 if usable else 0.78), 10.0)
	_slab(Rect2(rect.position, Vector2(9.0, box.y)), color, 10.0)
	_title(Vector2(30.0, 10.0), str(row + 1), 29, color.lightened(0.3) if usable else GREY, 0.5)
	var title: String = state.names[row]
	_put(ElectricUi.body_font(), Vector2(52.0, 9.0), title, ElectricUi.fit(ElectricUi.body_font(), title, 26, 204.0, 0.5, 16), ink)
	if state.helping:
		_paint_strip_end(row, usable)
		return
	if state.ordering and not state.targeting:
		_paint_order_end(row, usable)
		return
	if state.damages[row] > 0:
		_small(Vector2(272.0, 8.0), "danno %d" % state.damages[row], 19, ink)
	_small(Vector2(374.0, 8.0), state.cost_text(row), 19, FOCUS if usable else GREY)
	var sign: DuelHudState.Sign = state.sign_of(row)
	if sign != DuelHudState.Sign.NONE:
		_tag(Vector2(box.x - 8.0, -12.5), state.sign_text(row, sign, false), _sign_color(row, sign), 16, 1.0)


# In fondo alla striscia di un intervento: che tipo è, e come finirà.
func _paint_strip_end(row: int, usable: bool) -> void:
	var help: DuelInterventions.Row = state.help_row(row)
	var ink: Color = state.style_color(help.style) if usable else GREY
	_title(Vector2(268.0, 8.0), state.style_text(help.style), 18, ink)
	var end: String = state.outcome_line(row) if usable else state.sign_text(row, DuelHudState.Sign.BLOCKED, false)
	var font: Font = ElectricUi.small_font()
	var room: float = config.row_size.x - 18.0 - (362.0 if help.style >= 0 else 268.0)
	var text_size: int = ElectricUi.fit(font, end, 18, room, 0.5, STRIP_SMALLEST)
	# Quello che non ci sta si legge sulla carta grande.
	while end.contains(" · ") and ElectricUi.text_width(font, end, text_size, 0.5) > room:
		end = end.left(end.rfind(" · "))
	_small(Vector2(config.row_size.x - 14.0, 7.0), end, text_size, CREAM if usable else GREY, 1.0)


# In fondo alla striscia di un ordine: cosa succederà, o perché non si può.
func _paint_order_end(row: int, usable: bool) -> void:
	var order: DuelOrders.Row = state.order_rows[row]
	var end: String = order.reason
	if usable:
		end = "danno %d" % order.damage if order.damage > 0 else order.effect
	var room: float = config.row_size.x - 18.0 - 252.0
	_small(Vector2(config.row_size.x - 14.0, 7.0), end, ElectricUi.fit(ElectricUi.small_font(), end, 18, room, 0.5, STRIP_SMALLEST - 2), CREAM if usable else GREY, 1.0)


# Un ordine: cosa fa, e in fondo cosa succederà coi numeri di adesso.
func _paint_order(row: int, top: float, right: float, deep: Color) -> void:
	var order: DuelOrders.Row = state.order_rows[row]
	var name_end: float = right
	if order.damage > 0:
		name_end -= _title(Vector2(right, top + 50.0), str(order.damage), 58, deep, 1.0) + 10.0
		name_end -= _small(Vector2(name_end, top + 49.0), "danno", 19, INK, 1.0) + 16.0
	_title(Vector2(CARD_LEFT + 6.0, top + 45.0), order.title, ElectricUi.fit(ElectricUi.title_font(), order.title, 42, name_end - CARD_LEFT - 6.0, 0.5, 18), INK)
	_paint_note(order.text, Vector2(CARD_LEFT - 2.0, top + 74.0), right - CARD_LEFT - 6.0, 3)
	if not state.is_usable(row):
		_tag(Vector2(CARD_LEFT - 8.0, top + 134.0), order.reason, GREY, TAG_SIZE)
	elif not order.effect.is_empty():
		var room: float = right - CARD_LEFT - 14.0
		_tag(Vector2(CARD_LEFT - 8.0, top + 133.0), order.effect, GOLD, ElectricUi.fit(ElectricUi.title_font(), order.effect, OUTCOME_LARGEST, room, 0.5, OUTCOME_SMALLEST))


# Un intervento: nome e tipo, cosa fa, e in fondo come finirà per ognuno.
func _paint_help(row: int, top: float, right: float, color: Color) -> void:
	var help: DuelInterventions.Row = state.help_row(row)
	var name_end: float = right
	if help.style >= 0:
		name_end -= _tag(Vector2(right + 8.0, top + 17.0), state.style_text(help.style).to_upper(), state.style_color(help.style), 24, 1.0) + 14.0
	_title(Vector2(CARD_LEFT + 6.0, top + 45.0), help.title, ElectricUi.fit(ElectricUi.title_font(), help.title, 42, name_end - CARD_LEFT - 6.0, 0.5, 18), INK)
	var x: float = CARD_LEFT + 2.0
	if not state.element_label(row).is_empty():
		_diamond(Vector2(x + 6.0, top + 65.0), 8.0, color)
		x += 20.0 + _small(Vector2(x + 20.0, top + 72.0), state.element_label(row), 20, INK) + 18.0
	for sign: DuelHudState.Sign in state.signs_of(row):
		if sign != DuelHudState.Sign.BLOCKED:
			x += _title(Vector2(x, top + 72.0), "sul boss: %s" % state.sign_text(row, sign, true), 20, INK) + 14.0
	if help.asks:
		x += _title(Vector2(x, top + 72.0), ASKS, 20, INK) + 14.0
	_paint_note(state.help_text(row), Vector2(CARD_LEFT - 2.0, top + 98.0), right - CARD_LEFT - 6.0, 2)
	var tag_x: float = CARD_LEFT - 8.0
	if not state.is_usable(row):
		_tag(Vector2(tag_x, top + 134.0), state.sign_text(row, DuelHudState.Sign.BLOCKED, true), GREY, TAG_SIZE)
		return
	var parts: Array[Array] = state.outcome_parts(row)
	var text_size: int = OUTCOME_LARGEST
	while text_size > OUTCOME_SMALLEST and _tags_width(parts, text_size) > right + 8.0 - tag_x:
		text_size -= 1
	for part: Array in parts:
		tag_x += _tag(Vector2(tag_x, top + 133.0), part[0], part[1], text_size) + 9.0


func _tags_width(parts: Array[Array], text_size: int) -> float:
	var out: float = -9.0
	for part: Array in parts:
		out += ElectricUi.text_width(ElectricUi.title_font(), part[0], text_size, 0.5) + 31.0
	return out


func _paint_card(row: int) -> void:
	_row = row
	_lay_row(row, lerpf(0.92, 1.0, _raised[row]))
	var box: Vector2 = config.card_size
	var usable: bool = state.is_usable(row)
	var color: Color = _tint(row)
	var rect: Rect2 = Rect2(0.0, -box.y * 0.5, box.x, box.y)
	var ink: Color = GOLD if state.is_lit(row) else INK
	_slab(rect.grow(8.0), ink, 20.0)
	_edge_around(_edge(), rect, 20.0, color, ink, 7.0)
	_slab(rect, color, 20.0)
	_slab(Rect2(rect.position + Vector2(84.0, 5.0), Vector2(box.x - 89.0, box.y - 10.0)), CREAM if usable else Color(0.78, 0.77, 0.8), 19.0)
	_title(Vector2(41.0, 32.0), str(row + 1), 88, CREAM, 0.5, INK)
	var top: float = rect.position.y
	var right: float = box.x - CARD_RIGHT
	if state.helping:
		_paint_help(row, top, right, state.row_color(row) if usable else color)
		return
	var deep: Color = color.darkened(0.35)
	if state.ordering and not state.targeting:
		_paint_order(row, top, right, color.darkened(0.55))
		return
	# Nome a sinistra, danno a destra.
	var name_end: float = right
	if state.damages[row] > 0:
		name_end -= _title(Vector2(right, top + 50.0), str(state.damages[row]), 58, deep, 1.0) + 10.0
		name_end -= _small(Vector2(name_end, top + 49.0), "danno", 19, INK, 1.0) + 16.0
	var title: String = state.names[row]
	_title(Vector2(CARD_LEFT + 6.0, top + 45.0), title, ElectricUi.fit(ElectricUi.title_font(), title, 42, name_end - CARD_LEFT - 6.0, 0.5, 18), INK)
	# Costo, elemento, ruolo.
	var x: float = CARD_LEFT + 2.0
	var y: float = top + 76.0
	if not state.cost_text(row).is_empty():
		x += _title(Vector2(x, y), state.cost_text(row), 25, deep) + 22.0
	if not state.element_label(row).is_empty():
		_diamond(Vector2(x + 6.0, y - 7.0), 8.0, color)
		x += 20.0 + _small(Vector2(x + 20.0, y), state.element_label(row), 20, INK) + 22.0
	if not state.is_lit(row):
		_small(Vector2(x, y), state.role_text(row), 20, INK)
	# In fondo i segni; quello che resta è della nota.
	var signs: Array[DuelHudState.Sign] = state.signs_of(row)
	var tag_x: float = CARD_LEFT - 8.0
	var tags: Array[Array] = []
	for sign: DuelHudState.Sign in signs:
		tags.append([state.sign_text(row, sign, true), _sign_color(row, sign)])
	var tag_size: int = TAG_SIZE
	# Con tanti segni insieme la reazione tiene solo il suo nome: rimpicciolire non basta.
	if _tags_width(tags, TAG_SMALL) > right + 8.0 - tag_x and signs.has(DuelHudState.Sign.REACTION):
		tags[signs.find(DuelHudState.Sign.REACTION)][0] = state.reactions[row]
	# Con tanti frutti le loro frasi vanno a capo nella nota, e il segno dice solo che ci sono.
	var note: String = state.note_text(row)
	if _tags_width(tags, OUTCOME_SMALLEST) > right + 8.0 - tag_x and signs.has(DuelHudState.Sign.ORDER) and state.boosts[row].contains(DuelFruits.WORD):
		tags[signs.find(DuelHudState.Sign.ORDER)][0] = state.sign_text(row, DuelHudState.Sign.ORDER, false)
		note = state.boosts[row] if note.is_empty() else "%s · %s" % [note, state.boosts[row]]
	while tag_size > OUTCOME_SMALLEST and _tags_width(tags, tag_size) > right + 8.0 - tag_x:
		tag_size -= 1
	for tag: Array in tags:
		tag_x += _tag(Vector2(tag_x, top + 134.0), tag[0], tag[1], tag_size) + 9.0
	_paint_note(note, Vector2(CARD_LEFT - 2.0, top + 102.0), right - CARD_LEFT - 6.0, 2 if not signs.is_empty() else 3)


# La nota intera, a capo, più grande che si può in tante righe.
func _paint_note(note: String, at: Vector2, width: float, most: int) -> void:
	if note.is_empty():
		return
	var text_size: int = NOTE_LARGEST
	var lines: PackedStringArray = _wrap(note, text_size, width)
	while lines.size() > most and text_size > NOTE_SMALLEST:
		text_size -= 1
		lines = _wrap(note, text_size, width)
	for k: int in lines.size():
		_small(at + Vector2(-1.5 * k, (text_size + 2.0) * k), lines[k], text_size, INK)


func _wrap(text: String, text_size: int, width: float) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var line: String = ""
	for word: String in text.split(" "):
		var longer: String = word if line.is_empty() else line + " " + word
		if not line.is_empty() and ElectricUi.text_width(ElectricUi.small_font(), longer, text_size, 0.5) > width:
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out


func _sign_color(row: int, sign: DuelHudState.Sign) -> Color:
	match sign:
		DuelHudState.Sign.CLOSES:
			return WARM
		DuelHudState.Sign.REACTION:
			return DuelHudState.REACTION_COLOR
		DuelHudState.Sign.ORDER:
			return LIFE
		DuelHudState.Sign.WEAK:
			return GOLD
	return GREY

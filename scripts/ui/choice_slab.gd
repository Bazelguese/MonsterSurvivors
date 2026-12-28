class_name ChoiceSlab
extends Control
## Una scelta in smalto (passo S4): una lastra del suo elemento con la gemma del tasto, il nome e il numero che
## cambia. Quella guardata (lit) si apre: bordo bianco, tutti i numeri, e sotto, sul nero, tutto quello che c'è
## da sapere. Le altre sono corte e in ombra. Cosa dire lo sanno i fatti (ChoiceFacts).
## Tutte le scritte passano da words(): le usa il disegno e le leggono le prove. La mette in fila ChoiceList,
## che le dà anche mouse e tasti. Solo disegno. Tempo reale.

## Quanto è alta chiusa, di norma; aperta, la parte colorata; e il numero più grande possibile di righe.
const SHORT: float = 134.0
const HEAD: float = 152.0
## Dove comincia il testo, dopo la gemma, aperta e chiusa; e il margine a destra.
const LEFT_LIT: float = 100.0
const LEFT: float = 76.0
const RIGHT: float = 34.0
const TITLE_LIT: int = 80
const TITLE: int = 58
const SUB_LIT: int = 34
const SUB: int = 28
const LINE: int = 28
const LINE_STEP: float = 34.0
const LINES_PAD: Vector2 = Vector2(18.0, 20.0)
const TIP: float = 26.0
## Il riquadro nero dei numeri.
const TICKET: float = 316.0
const TICKET_PAD: float = 22.0
const TICKET_LEAN: float = 14.0
const LABEL: int = 26
const NUMBER_LIT: int = 84
const NUMBER: int = 62
const ROW: int = 36
const ROW_STEP: float = 41.0
const SECOND_STEP: float = 34.0
const PIPS_TALL: float = 36.0
const PIP: float = 10.5
const PIP_STEP: float = 28.0
const DIM: Color = Color(0.74, 0.72, 0.78)
## Quanto il bordo bianco esce dalla lastra aperta.
const RIM_OUT: Vector2 = Vector2(40.0, 27.0)
const RIM_PLAIN: Vector2 = Vector2(27.0, 16.0)
## Entrata e uscita.
const ENTER_SECONDS: float = 0.2
const ENTER_FROM: float = 1080.0
const PICKED_SECONDS: float = 0.42
const DROPPED_SECONDS: float = 0.26
const DROP_DISTANCE: float = 170.0
## Quando si apre dà un colpo verso chi la guarda.
const KICK: float = 22.0
const KICK_SECONDS: float = 0.12

enum Fate { NONE, PICKED, DROPPED }


## Una scritta: dove comincia (o finisce, o sta al centro: align) la sua linea di base.
class Word:
	var text: String
	var size: int
	var at: Vector2
	var color: Color
	var align: float = 0.0
	var has_shadow: bool = true

	static func of(what: String, big: int, where: Vector2, tint: Color, side: float = 0.0, shadow: bool = true) -> Word:
		var word: Word = Word.new()
		word.text = what
		word.size = big
		word.at = where
		word.color = tint
		word.align = side
		word.has_shadow = shadow
		return word

	## Il posto che occupa, per le prove.
	func rect() -> Rect2:
		var wide: float = Enamel.wide(text, size)
		return Rect2(at.x - wide * align, at.y - size * 0.72, wide, size * 0.9)


var key_text: String = ""
var tones: EnamelTones = Enamel.CONFIG.off
var facts: ChoiceFacts = null
## Chi la riceve, per il poster accanto (la lastra non lo disegna).
var sprite: Texture2D = null
## Falso: non si può scegliere (grigia).
var enabled: bool = true
## È quella guardata. La cambia ChoiceList.
var lit: bool = false
## Dove se ne prendono più d'una (mosse d'inizio): 1 = presa (accesa), 0 = no (spenta), anche se guardata.
var picked: int = -1
## La riga sotto il nome quando è chiusa.
var brief: String = ""
## Quello che si perde scegliendola: prima riga da aperta, in rosso.
var warning: String = ""
## Senza riga del genere e senza testi sotto: un pulsante.
var is_plain: bool = false
var wide: float = 900.0
var short_tall: float = SHORT
## Le righe sotto: più piccole dove le lastre sono tante.
var line: int = LINE
var line_step: float = LINE_STEP
## Da che parte entra (1 = da destra) e fra quanto.
var side: float = 1.0
var delay: float = 0.0
## Quanto è storta.
var turn: float = 0.0

var _appear: float = 0.0
var _kick: float = 0.0
var _fate: Fate = Fate.NONE
var _fate_time: float = 0.0
var _place: Vector2 = Vector2.ZERO
var _sheet: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.draw.connect(_write)
	add_child(_ink)
	modulate.a = 0.0


## Mette la lastra al suo posto, aperta o chiusa, e la scolpisce.
func settle(at: Vector2, tall: float, is_lit: bool) -> void:
	if is_lit and not lit and _appear >= 1.0:
		_kick = 1.0
	lit = is_lit
	_place = at
	size = Vector2(wide, tall)
	# In riga il bordo bianco passa sopra alle vicine.
	z_index = 1 if is_lit else 0
	pivot_offset = size * 0.5
	_move()
	_carve()
	_ink.queue_redraw()


## La scelta è fatta: lampeggia (picked) o cade, poi si toglie da sé.
func leave(picked: bool) -> void:
	_fate = Fate.PICKED if picked else Fate.DROPPED
	_fate_time = 0.0
	_appear = 1.0


## Vero quando l'entrata è finita. Per le prove.
func is_settled() -> bool:
	return _appear >= 1.0 and _fate == Fate.NONE


func _process(delta: float) -> void:
	if _fate != Fate.NONE:
		_fate_time += delta
		if _fate_time >= (PICKED_SECONDS if _fate == Fate.PICKED else DROPPED_SECONDS):
			queue_free()
			return
	elif delay > 0.0:
		delay -= delta
		return
	elif _appear >= 1.0 and _kick <= 0.0:
		return
	_appear = minf(_appear + delta / ENTER_SECONDS, 1.0)
	_kick = maxf(_kick - delta / KICK_SECONDS, 0.0)
	_move()


func _move() -> void:
	var enter: float = 1.0 - pow(1.0 - _appear, 3.0)
	position = _place + Vector2((ENTER_FROM * (1.0 - enter) + KICK * _kick) * side, 0.0)
	rotation = turn
	var light: float = 1.0
	# Mai semitrasparente: entra piena da fuori schermo, ed esce chiudendosi come una lama.
	var alpha: float = 1.0 if _appear > 0.0 else 0.0
	if _fate == Fate.PICKED:
		var t: float = clampf(_fate_time / PICKED_SECONDS, 0.0, 1.0)
		scale = Vector2(1.0 + 0.1 * sin(t * PI * 0.5), 1.0 if t < 0.55 else maxf(1.0 - pow((t - 0.55) / 0.45, 2.0), 0.01))
		light = 1.0 + 3.0 * maxf(1.0 - t * 2.2, 0.0)
	elif _fate == Fate.DROPPED:
		var t: float = clampf(_fate_time / DROPPED_SECONDS, 0.0, 1.0)
		position.y += DROP_DISTANCE * t * t
		scale.y = maxf(1.0 - t * t, 0.01)
	modulate = Color(light, light, light, alpha)


# --- Misure ------------------------------------------------------------------------------------

## Quanto è alta la parte colorata da aperta: cresce coi numeri.
func head_tall() -> float:
	return maxf(HEAD, _ticket_tall() + 24.0) if not is_plain else short_tall


## Quanto è alta aperta.
func open_tall() -> float:
	var rows: int = lines().size()
	return head_tall() + (LINES_PAD.x + line_step * rows + LINES_PAD.y if rows > 0 else 0.0)


## Le righe sotto, da aperta: [testo, colore]. Prima quello che si perde, il genere e a chi va, cosa fa,
## carattere e gemma, e il duello.
func lines() -> Array[Array]:
	var out: Array[Array] = []
	if facts == null or is_plain:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	var notes: PackedStringArray = split_notes(facts.duel)
	var room: float = wide - LEFT_LIT - RIGHT
	for one: Array in [[warning, colors.danger], [_tag_line(), DIM], [facts.sentence, colors.paper], [notes[0], tones.tones[4]], [notes[1], colors.bright]]:
		for piece: String in str(one[0]).split("\n", false):
			for row: String in Enamel.wrapped(piece, line, room):
				out.append([row, one[1]])
	return out


## Le note di una mossa in due: carattere e gemma, e la frase del duello.
static func split_notes(notes: String) -> PackedStringArray:
	var at: int = notes.rfind(TechniqueInfo.DUEL_PREFIX)
	if at == -1 or (at > 0 and notes[at - 1] != "\n"):
		# "Nel duello non vale" (le gemme) è una frase del duello anche lei.
		return PackedStringArray(["", notes]) if notes.begins_with("Nel duello") else PackedStringArray([notes, ""])
	return PackedStringArray([notes.left(at).strip_edges(), notes.substr(at)])


func _tag_line() -> String:
	var said: PackedStringArray = PackedStringArray()
	if facts.tag != "":
		said.append(ChoiceRibbon.sentence_case(facts.tag))
	if facts.who != "" and facts.who.to_lower() != facts.tag.to_lower():
		said.append(facts.who)
	# Senza il riquadro dei numeri le tacche si contano qui.
	if facts.pips_max > 0 and facts.rows.is_empty():
		said.append("%s %d di %d" % [facts.pips_label.to_lower(), facts.pips_have + facts.pips_gain, facts.pips_max])
	return "  ·  ".join(said)


func _text_left() -> float:
	if key_text == "":
		return 26.0
	return LEFT_LIT if lit and not is_plain else LEFT + (8.0 if is_plain else 0.0)


func _text_room() -> float:
	return (_ticket_rect().position.x - 12.0 if facts != null and not facts.rows.is_empty() else wide - RIGHT - 8.0) - _text_left()


## Quanto sono alti i numeri da aperta.
func _ticket_tall() -> float:
	if facts == null or facts.rows.is_empty():
		return 0.0
	var tall: float = 0.0
	if facts.rows.size() == 1:
		tall = 118.0 + (SECOND_STEP if _is_stacked(facts.rows[0], NUMBER_LIT) and facts.rows[0][3] != "" else 0.0)
	else:
		tall = 18.0
		for row: PackedStringArray in facts.rows:
			tall += ROW_STEP + (SECOND_STEP if not _is_one_line(row) else 0.0)
	return tall + (PIPS_TALL if facts.pips_max > 0 else 0.0)


func _ticket_rect() -> Rect2:
	var is_open: bool = lit and not is_plain
	var tall: float = head_tall() - 24.0 if is_open else size.y - 18.0
	return Rect2(wide - RIGHT - TICKET, 12.0 if is_open else 9.0, TICKET, tall)


static func _ticket_room() -> float:
	return TICKET - TICKET_PAD * 2.0


# Il numero di prima è più piccolo di quello dopo.
static func _small(big: int) -> int:
	return maxi(int(big * 0.6), LABEL)


static func _change_wide(row: PackedStringArray, big: int) -> float:
	return Enamel.wide(row[2], big) + (Enamel.wide(row[1], _small(big)) + Enamel.wide(" › ", _small(big)) if row[1] != "" else 0.0)


# Un solo numero: vero se "prima › dopo" non sta su una riga abbastanza grande (i nomi delle gemme, l'esperienza).
static func _is_stacked(row: PackedStringArray, big: int) -> bool:
	return row[1] != "" and _change_wide(row, maxi(int(big * 0.55), 40)) > _ticket_room()


static func _is_one_line(row: PackedStringArray) -> bool:
	return Enamel.wide(row[0].to_lower(), LABEL) + 14.0 + _change_wide(row, ROW) <= _ticket_room()


# --- Scritte -----------------------------------------------------------------------------------

## Tutte le scritte della lastra com'è adesso. Le misura il disegno e le leggono le prove.
func words() -> Array[Word]:
	var out: Array[Word] = []
	if facts == null:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	var white: Color = colors.paper if enabled else FocusMoves.UNREADY
	var left: float = _text_left()
	var room: float = _text_room()
	var top: float = head_tall() if lit else size.y
	if key_text != "":
		var key: int = Enamel.fit(key_text, 70 if lit else 46, 60.0)
		out.append(Word.of(key_text, key, _key_at() + Vector2(-1.0, key * 0.32), colors.dark_ink if _is_full() and enabled else colors.paper, 0.5, not _is_full() or not enabled))
	var sub: String = facts.subtitle if lit and not is_plain else brief
	# Una lastra bassa ha anche il nome più piccolo, se no la riga sotto tocca il bordo.
	var big: int = Enamel.fit(facts.title, TITLE_LIT if lit and not is_plain else mini(TITLE, int(top * 0.54)), room)
	var small: int = SUB_LIT if lit and not is_plain else SUB
	var middle: float = top * 0.5 + big * 0.32
	if sub != "":
		small = Enamel.fit(sub, small if top > 100.0 or lit and not is_plain else SUB - 2, room)
		middle = (top - big * 0.8 - small) * 0.5 + big * 0.72
	out.append(Word.of(_cut(facts.title, big, room), big, Vector2(left, middle), white))
	if sub != "":
		out.append(Word.of(_cut(sub, small, room), small, Vector2(left + 2.0, middle + small * 1.12), Color(white, white.a * 0.92)))
	if not facts.rows.is_empty():
		_ticket_words(out)
	if lit:
		var rows: Array[Array] = lines()
		for k: int in rows.size():
			out.append(Word.of(rows[k][0], line, Vector2(LEFT_LIT, head_tall() + LINES_PAD.x + line_step * k + line * 0.86), rows[k][1], 0.0, false))
	return out


# Un testo che non ci sta nemmeno piccolo finisce coi puntini.
static func _cut(text: String, big: int, room: float) -> String:
	var out: String = text
	while Enamel.wide(out, big) > room + 4.0 and out.length() > 2:
		out = out.left(-2).strip_edges() + "…"
	return out


func _ticket_words(out: Array[Word]) -> void:
	var is_open: bool = lit and not is_plain
	var rect: Rect2 = _ticket_rect()
	var from: float = rect.position.x + TICKET_PAD
	var to: float = rect.end.x - TICKET_PAD
	var y: float = rect.position.y
	var bottom: float = rect.end.y - (PIPS_TALL if is_open and facts.pips_max > 0 else 0.0)
	var colors: EnamelConfig = Enamel.CONFIG
	# Chiusa: più numeri solo se stanno su due righe, se no il primo.
	var is_list: bool = facts.rows.size() > 1 and (is_open or (_is_one_line(facts.rows[0]) and _is_one_line(facts.rows[1])))
	# In una lastra bassa anche un numero solo sta su una riga.
	is_list = is_list or not is_open and size.y < 100.0 and facts.rows.size() == 1
	if is_list:
		var shown: int = facts.rows.size() if is_open else mini(facts.rows.size(), 2)
		var pace: float = minf(ROW_STEP, (bottom - y - 2.0) / shown) if not is_open else ROW_STEP
		var number: int = mini(ROW, int(pace * 0.88))
		var step: float = 0.0
		for k: int in shown:
			step += pace + (SECOND_STEP if not _is_one_line(facts.rows[k]) else 0.0)
		y += (bottom - y - step) * 0.5
		for k: int in shown:
			var row: PackedStringArray = facts.rows[k]
			var base: float = y + pace * 0.76
			out.append(Word.of(row[0].to_lower(), LABEL, Vector2(from, base), DIM))
			if not _is_one_line(row):
				base += SECOND_STEP
				y += SECOND_STEP
			elif row[3] != "" and Enamel.wide(row[0].to_lower(), LABEL) + Enamel.wide(row[3], LABEL) + 40.0 + _change_wide(row, ROW) <= _ticket_room():
				out.append(Word.of(row[3], LABEL, Vector2(from + Enamel.wide(row[0].to_lower(), LABEL) + 14.0, base), colors.bright))
			_change(out, row, Vector2(to, base), number, 1.0)
			y += pace
	else:
		_single(out, facts.rows[0], from, to, y, bottom)
	if is_open and facts.pips_max > 0:
		out.append(Word.of(facts.pips_label.to_lower(), LABEL, Vector2(from + PIP_STEP * facts.pips_max + 2.0, rect.end.y - 15.0), DIM))


# Un numero solo, grande: sopra cosa è, sotto "prima › dopo"; se è troppo lungo, uno sotto l'altro.
func _single(out: Array[Word], row: PackedStringArray, from: float, to: float, top: float, bottom: float) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var most: int = NUMBER_LIT if lit else NUMBER
	var first: float = top + 31.0
	out.append(Word.of(row[0].to_lower(), LABEL, Vector2(from, first), DIM))
	if _is_stacked(row, most):
		var before: int = Enamel.fit(row[1], LABEL + 2, to - from - Enamel.wide(row[0].to_lower(), LABEL) - 14.0)
		out.append(Word.of(row[1], before, Vector2(to, first), DIM, 1.0))
		var has_more: bool = row[3] != "" and lit
		var arrow: float = Enamel.wide("› ", 40)
		var after: int = Enamel.fit(row[2], 50, to - from - arrow)
		var base: float = first + (bottom - first) * (0.5 if has_more else 0.62) + after * 0.16
		out.append(Word.of("›", 40, Vector2(from, base - 2.0), colors.bright))
		out.append(Word.of(row[2], after, Vector2(from + arrow, base), colors.paper))
		if has_more:
			out.append(Word.of(row[3], Enamel.fit(row[3], LABEL + 2, to - from - arrow), Vector2(from + arrow, bottom - 9.0), colors.bright))
		return
	if row[3] != "":
		out.append(Word.of(row[3], LABEL + 2, Vector2(to, first), colors.bright, 1.0))
	var big: int = most
	while big > 40 and _change_wide(row, big) > to - from:
		big -= 2
	_change(out, row, Vector2(to, first + (bottom - first) * 0.5 + big * 0.34), big, 1.0)


# "prima › dopo", che finisce in at.
func _change(out: Array[Word], row: PackedStringArray, at: Vector2, big: int, align: float) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	out.append(Word.of(row[2], big, at, colors.paper, align))
	if row[1] == "":
		return
	var small: int = _small(big)
	var x: float = at.x - Enamel.wide(row[2], big)
	out.append(Word.of("›", small, Vector2(x - Enamel.wide(" ", small), at.y), colors.bright, 1.0))
	out.append(Word.of(row[1], small, Vector2(x - Enamel.wide(" › ", small), at.y), DIM, 1.0))


# --- Disegno -----------------------------------------------------------------------------------

# Coi suoi colori accesi.
func _is_full() -> bool:
	return lit if picked < 0 else picked == 1


func _key_at() -> Vector2:
	return Vector2(26.0 if lit and not is_plain else 30.0, (head_tall() if lit else size.y) * 0.5)


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var skin: EnamelTones = tones if enabled else colors.off
	var top: float = head_tall() if lit else size.y
	_sheet.begin()
	if lit:
		var rim: Vector2 = RIM_PLAIN if is_plain else RIM_OUT
		var shape: PackedVector2Array = _outline(rim)
		_sheet.flat(Enamel.shifted(shape, Vector2(9.0, 12.0)), colors.shadow)
		_sheet.flat(shape, colors.paper)
		_sheet.flat(_outline(rim - (Vector2(10.0, 8.0) if is_plain else Vector2(13.0, 11.0))), colors.ink)
	else:
		_sheet.flat(PackedVector2Array([Vector2(-20.0, -7.0), Vector2(wide * 0.5, -13.0), Vector2(wide + 18.0, -8.0), Vector2(wide + 4.0, top + 12.0), Vector2(wide * 0.45, top + 14.0), Vector2(-14.0, top + 7.0)]), colors.ink)
	if not _is_full():
		skin = Enamel.dimmed(skin)
	_sheet.plate(Enamel.blade(Vector2.ZERO, Vector2(wide, top), 0.0, 0.0 if lit and not lines().is_empty() else TIP, -6.0), skin, 11.0 if lit else 7.0, Vector2.ZERO, Vector2(wide, 0.0), top - 8.0,
			EnamelSheet.FULL, 0.0, null, null, false)
	if facts != null and not facts.rows.is_empty():
		var rect: Rect2 = _ticket_rect()
		_sheet.flat(PackedVector2Array([rect.position + Vector2(TICKET_LEAN, 0.0), Vector2(rect.end.x + 6.0, rect.position.y), rect.end - Vector2(TICKET_LEAN - 6.0, 0.0), Vector2(rect.position.x - 4.0, rect.end.y)]), colors.ink)
		if lit:
			for k: int in facts.pips_max:
				var is_had: bool = k < facts.pips_have
				var is_new: bool = not is_had and k < facts.pips_have + facts.pips_gain
				_sheet.gem(Vector2(rect.position.x + TICKET_PAD + 6.0 + PIP_STEP * k, rect.end.y - 23.0), PIP, colors.charge if is_new else skin if is_had else colors.off, 1.0 if is_had or is_new else 0.0, 4.0)
	if key_text != "":
		_sheet.gem(_key_at(), 48.0 if lit and not is_plain else 34.0, colors.charge if _is_full() and enabled else skin, 1.0, 8.0 if lit else 6.0, true)
	_sheet.commit()


# Il contorno storto della lastra aperta, che esce di by.
func _outline(by: Vector2) -> PackedVector2Array:
	var tall: float = size.y
	return PackedVector2Array([Vector2(-by.x, -by.y * 0.5), Vector2(wide * 0.4, -by.y), Vector2(wide + by.x, -by.y * 0.62), Vector2(wide + by.x * 0.72, tall * 0.55),
			Vector2(wide + by.x * 0.4, tall + by.y * 0.7), Vector2(wide * 0.42, tall + by.y), Vector2(-by.x * 0.8, tall + by.y * 0.56)])


func _write() -> void:
	for word: Word in words():
		Enamel.write(_ink, word.at, word.text, word.size, word.color, word.align, 0.0, word.has_shadow)

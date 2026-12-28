class_name DuelReactionSlip
extends DuelHudPart
## Sotto "tocca a te": la reazione che la voce scelta farebbe, e cosa succede. Così si sa
## prima di confermare, senza impararle a memoria. Con due segni sul boss sono due.
## Mentre si sceglie chi interviene sta sotto le voci, e dice anche come resta il boss per il
## turno dopo.

const TITLE: int = 34
const LARGEST: int = 23
const SMALLEST: int = 17
const LEFT: float = 18.0
## Quando si interviene: il titolo, e le frasi.
const HELP_TITLE: int = 25
const HELP_LARGEST: int = 19
const HELP_SMALLEST: int = 14


func wanted() -> bool:
	return not state.is_playing() and state.picks_what() and not _cards().is_empty()


# [nome, cosa succede, prezzo], una dopo l'altra.
func _cards() -> PackedStringArray:
	return state.help_cards(state.cursor) if state.helping else state.reaction_card(state.cursor)


func _paint() -> void:
	var cards: PackedStringArray = _cards()
	if state.helping:
		_paint_help(cards)
		return
	var y: float = 0.0
	var count: int = cards.size() / 3
	for k: int in count:
		var mark: TypeData = state.second_mark if count > 1 and k == 0 else state.mark
		y += _paint_one(cards.slice(k * 3, k * 3 + 3), mark, y) + 12.0


# Una cosa sola ha il titolo sopra; se sono due, il titolo sta in testa alla frase.
func _paint_help(cards: PackedStringArray) -> void:
	var box: Vector2 = config.help_slip.size
	_lay(config.help_slip.position, 0.0)
	_slab(Rect2(Vector2.ZERO, box), Color(INK, 0.92), 12.0)
	var count: int = cards.size() / 3
	var room: float = box.x - LEFT * 2.0
	var tall: float = box.y / count
	var font: Font = ElectricUi.small_font()
	for k: int in count:
		var title: String = _help_title(cards, k)
		var color: Color = _help_color(k)
		var text: String = cards[k * 3 + 1] + (" Prezzo: %s." % cards[k * 3 + 2] if not cards[k * 3 + 2].is_empty() else "")
		var top: float = tall * k
		_slab(Rect2(0.0, top, 7.0, tall), color, 4.0)
		if count == 1:
			_title(Vector2(LEFT, top + 28.0), title, ElectricUi.fit(ElectricUi.title_font(), title, HELP_TITLE, room, 0.5, 16), color)
			_lines(text, 0.0, top + 32.0, box.y - 36.0, room, font)
		else:
			var wide: float = _title(Vector2(LEFT, top + 19.0), title, HELP_SMALLEST + 4, color)
			_lines(text, wide + 12.0, top + 2.0, tall - 4.0, room, font)


# La frase a capo, più grande che si può nello spazio che c'è; la prima riga comincia a indent.
func _lines(text: String, indent: float, top: float, tall: float, room: float, font: Font) -> void:
	var text_size: int = HELP_LARGEST
	var lines: PackedStringArray = PackedStringArray()
	while true:
		lines = _wrapped(text, font, text_size, room, indent)
		if lines.size() * (text_size + 4.0) <= tall or text_size <= HELP_SMALLEST:
			break
		text_size -= 1
	for k: int in lines.size():
		_small(Vector2(LEFT + (indent if k == 0 else 0.0), top + (text_size + 4.0) * k + text_size), lines[k], text_size, CREAM)


func _help_title(cards: PackedStringArray, k: int) -> String:
	return cards[k * 3] if _is_opening(k) else "REAZIONE: %s" % cards[k * 3]


func _is_opening(k: int) -> bool:
	return k * 3 >= state.help_row(state.cursor).reaction.size()


func _help_color(k: int) -> Color:
	if _is_opening(k):
		return state.help_row(state.cursor).opening.color
	var twice: bool = state.help_row(state.cursor).reaction.size() > 3
	var mark: TypeData = state.second_mark if twice and k == 0 else state.mark
	return ElectricUi.vivid(mark.color).lightened(0.2) if mark != null else GOLD


# Una reazione, da y in giù. Torna quanto è alta.
func _paint_one(card: PackedStringArray, mark: TypeData, y: float) -> float:
	_lay(config.slip_at + Vector2(0.0, y), -1.0)
	var wide: float = config.slip_width
	var font: Font = ElectricUi.small_font()
	var text_size: int = LARGEST
	var lines: PackedStringArray = PackedStringArray()
	while true:
		lines = _wrapped(card[1], font, text_size, wide - LEFT * 2.0)
		if lines.size() <= 2 or text_size <= SMALLEST:
			break
		text_size -= 1
	var price: String = "Prezzo: %s" % card[2] if not card[2].is_empty() else ""
	var step: float = text_size + 6.0
	var height: float = 55.0 + step * (lines.size() + (1 if not price.is_empty() else 0))
	var element: TypeData = state.elements[state.cursor]
	var own: Color = ElectricUi.vivid(element.color) if element != null else GOLD
	var other: Color = ElectricUi.vivid(mark.color) if mark != null else own
	_slab(Rect2(0.0, 0.0, wide, height), Color(INK, 0.9), 14.0)
	_slab(Rect2(0.0, 0.0, 8.0, height * 0.5), other, 4.0)
	_slab(Rect2(0.0, height * 0.5, 8.0, height * 0.5), own, 4.0)
	_diamond(Vector2(LEFT + 14.0, 24.0), 10.0, other)
	_diamond(Vector2(LEFT + 36.0, 24.0), 10.0, own)
	_title(Vector2(LEFT + 58.0, 36.0), "REAZIONE: %s" % card[0], ElectricUi.fit(ElectricUi.title_font(), "REAZIONE: %s" % card[0], TITLE, wide - LEFT * 2.0 - 58.0, 0.5, 20), CREAM)
	var at: float = 49.0 + step * 0.72
	for line: String in lines:
		_small(Vector2(LEFT, at), line, text_size, CREAM)
		at += step
	if not price.is_empty():
		_small(Vector2(LEFT, at), price, ElectricUi.fit(font, price, text_size, wide - LEFT * 2.0, 0.5, SMALLEST), WARM.lightened(0.25))
	return height


static func _wrapped(text: String, font: Font, text_size: int, width: float, indent: float = 0.0) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var line: String = ""
	for word: String in text.split(" "):
		var longer: String = word if line.is_empty() else line + " " + word
		if not line.is_empty() and ElectricUi.text_width(font, longer, text_size, 0.5) > width - (indent if out.is_empty() else 0.0):
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out

class_name DuelReactionSlip
extends DuelHudPart
## Sotto "tocca a te": la reazione che la voce scelta farebbe, e cosa succede. Così si sa
## prima di confermare, senza impararle a memoria. Con due segni sul boss sono due.

const TITLE: int = 34
const LARGEST: int = 23
const SMALLEST: int = 17
const LEFT: float = 18.0


func wanted() -> bool:
	return not state.is_playing() and state.picks_what() and not _cards().is_empty()


# [nome, cosa succede, prezzo], una dopo l'altra.
func _cards() -> PackedStringArray:
	return state.reaction_card(state.cursor)


func _paint() -> void:
	var cards: PackedStringArray = _cards()
	var y: float = 0.0
	var count: int = cards.size() / 3
	for k: int in count:
		var mark: TypeData = state.second_mark if count > 1 and k == 0 else state.mark
		y += _paint_one(cards.slice(k * 3, k * 3 + 3), mark, y) + 12.0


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


static func _wrapped(text: String, font: Font, text_size: int, width: float) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var line: String = ""
	for word: String in text.split(" "):
		var longer: String = word if line.is_empty() else line + " " + word
		if not line.is_empty() and ElectricUi.text_width(font, longer, text_size, 0.5) > width:
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out

class_name SlabChecks
extends RefCounted
## Per le prove: cosa non va in una lastra (ChoiceSlab). Scritte troppo piccole, fuori dalla lastra, una sopra
## l'altra, o un fatto che da aperta non si legge. Vuoto = tutto bene.


static func wrong(slab: ChoiceSlab) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var words: Array[ChoiceSlab.Word] = slab.words()
	var area: Rect2 = Rect2(Vector2(-4.0, -4.0), slab.size + Vector2(8.0, 8.0))
	for k: int in words.size():
		var rect: Rect2 = words[k].rect()
		if words[k].size < Enamel.CONFIG.smallest:
			out.append("\"%s\" piccola (%d)" % [words[k].text, words[k].size])
		if not area.encloses(rect):
			out.append("\"%s\" esce (%s, lastra %s)" % [words[k].text, rect, slab.size])
		for n: int in k:
			if words[n].rect().grow(-2.0).intersects(rect.grow(-2.0)):
				out.append("\"%s\" sopra \"%s\"" % [words[k].text, words[n].text])
	if slab.lit and not slab.is_plain:
		var said: String = said_by(slab)
		for text: String in told(slab):
			if text != "" and not said.to_lower().contains(_flat(text).to_lower()):
				out.append("manca \"%s\"" % text)
	return out


## Tutte le scritte di seguito.
static func said_by(slab: ChoiceSlab) -> String:
	return _flat(" ".join(slab.words().map(func(word: ChoiceSlab.Word) -> String: return word.text)))


# Quello che una scelta deve dire da aperta.
static func told(slab: ChoiceSlab) -> PackedStringArray:
	var facts: ChoiceFacts = slab.facts
	var all: PackedStringArray = PackedStringArray([facts.title, facts.subtitle, facts.who, ChoiceRibbon.sentence_case(facts.tag), facts.sentence, facts.duel, slab.warning])
	if facts.pips_max > 0:
		all.append(facts.pips_label.to_lower())
	for row: PackedStringArray in facts.rows:
		all.append_array(PackedStringArray([row[0].to_lower(), row[1], row[2]]))
		if facts.rows.size() == 1:
			all.append(row[3])
	return all


static func _flat(text: String) -> String:
	return " ".join(text.replace("\n", " ").split(" ", false))


## La mossa da imparare (LearnBoard): scritte troppo piccole, fuori dallo schermo o una sopra l'altra, e della
## mossa guardata tutto quello che deve dire.
static func board_wrong(board: LearnBoard, facts: ChoiceFacts) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var taken: Array[Rect2] = []
	for text: Array in board.texts():
		var room: Rect2 = Rect2(0.0, -text[1] * 0.72, Enamel.wide(text[0], text[1]), text[1] * 0.9)
		var rect: Rect2 = Transform2D(text[4], text[2]) * room
		if text[1] < Enamel.CONFIG.smallest:
			out.append("\"%s\" piccola (%d)" % [text[0], text[1]])
		if rect.position.x < 20.0 or rect.end.x > 1900.0 or rect.end.y > 1078.0 or (text[4] == 0.0 and rect.position.x < LearnBoard.RIGHT - 20.0 and rect.end.x > LearnBoard.RIGHT - 20.0):
			out.append("\"%s\" esce (%s)" % [text[0], rect.abs()])
		for other: Rect2 in taken:
			if other.grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("\"%s\" sopra qualcosa (%s, %s)" % [text[0], rect, other])
		taken.append(rect)
	if board.title_size() < 40 or Enamel.wide(board.title(), board.title_size()) > LearnBoard.TITLE_ROOM + 1.0:
		out.append("il titolo è piccolo o esce (%d)" % board.title_size())
	var said: String = board_said(board).to_lower()
	for text: String in PackedStringArray([facts.title, facts.sentence, facts.duel]):
		if text != "" and not said.contains(_flat(text).to_lower()):
			out.append("manca \"%s\"" % text)
	return out


static func board_said(board: LearnBoard) -> String:
	return _flat(" ".join(board.texts().map(func(text: Array) -> String: return text[0])))

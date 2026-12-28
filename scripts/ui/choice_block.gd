class_name ChoiceBlock
extends ChoiceSlab
## Una scelta che dice tutto subito, senza aprirsi (smalto, passo S5): nome, una riga breve, la frase a capo e,
## in fondo, la striscia nera coi numeri che cambiano, uno accanto all'altro. Per i prezzi del patto, le strade
## dell'evoluzione, le passive. Quella guardata si accende e prende il bordo bianco.

const TITLE_BIG: int = 60
const TITLE_AT: Vector2 = Vector2(94.0, 66.0)
const BRIEF_DOWN: float = 35.0
const FIRST_DOWN: float = 42.0
const PAD: float = 40.0
## La frase, dove ci sono i numeri: un po' a destra della gemma del tasto.
const SENTENCE_LEFT: float = 64.0
const STRIP: float = 68.0
const STRIP_UP: float = 14.0
const STRIP_NUMBER: int = 58

## I numeri stanno in riga: quanto è grande al massimo il numero.
var number: int = STRIP_NUMBER


func head_tall() -> float:
	return size.y


func open_tall() -> float:
	return short_tall


## Quanto deve essere alta per dire tutto.
func needed_tall() -> float:
	var rows: int = sentence_rows().size()
	return _first() + line_step * maxi(rows - 1, 0) + 18.0 + (STRIP + STRIP_UP if not facts.rows.is_empty() else 10.0)


func lines() -> Array[Array]:
	return []


func sentence_rows() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for piece: String in facts.sentence.split("\n", false):
		out.append_array(Enamel.wrapped(piece, line, wide - _left() - PAD))
	return out


func _left() -> float:
	return SENTENCE_LEFT if not facts.rows.is_empty() else TITLE_AT.x


func _first() -> float:
	return TITLE_AT.y + (BRIEF_DOWN if brief != "" else 0.0) + FIRST_DOWN


func words() -> Array[Word]:
	var out: Array[Word] = []
	if facts == null:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	var key: int = 66 if lit else 48
	out.append(Word.of(key_text, key, _key_at() + Vector2(-1.0, key * 0.32), colors.dark_ink if lit else colors.paper, 0.5, not lit))
	var room: float = wide - TITLE_AT.x - PAD
	var big: int = Enamel.fit(facts.title, TITLE_BIG, room)
	out.append(Word.of(facts.title, big, TITLE_AT, colors.paper))
	if brief != "":
		out.append(Word.of(brief, Enamel.fit(brief, SUB, room), TITLE_AT + Vector2(2.0, BRIEF_DOWN), colors.bright if lit else DIM))
	var rows: PackedStringArray = sentence_rows()
	for k: int in rows.size():
		out.append(Word.of(rows[k], line, Vector2(_left(), _first() + line_step * k), colors.paper if lit else Color(0.9, 0.88, 0.84)))
	if not facts.rows.is_empty():
		_strip_words(out)
	return out


func _strip_words(out: Array[Word]) -> void:
	var rect: Rect2 = _ticket_rect()
	var share: float = (rect.size.x - TICKET_PAD * 2.0) / facts.rows.size()
	for k: int in facts.rows.size():
		var row: PackedStringArray = facts.rows[k]
		var from: float = rect.position.x + TICKET_PAD + share * k + (12.0 if k > 0 else 0.0)
		var to: float = rect.position.x + TICKET_PAD + share * (k + 1) - (12.0 if k < facts.rows.size() - 1 else 0.0)
		var label: String = row[0].to_lower() if row[0] == row[0].to_upper() else row[0].left(1).to_lower() + row[0].substr(1)
		var big: int = number
		while big > 34 and _change_wide(row, big) + Enamel.wide(label, LABEL) + 18.0 > to - from:
			big -= 2
		var middle: float = rect.get_center().y
		out.append(Word.of(label, LABEL, Vector2(from, middle + LABEL * 0.34), DIM))
		var noted: float = from + Enamel.wide(label, LABEL) + 16.0
		if row[3] != "" and noted + Enamel.wide(row[3], LABEL + 2) + 16.0 + _change_wide(row, big) <= to:
			out.append(Word.of(row[3], LABEL + 2, Vector2(noted, middle + LABEL * 0.34), Enamel.CONFIG.bright))
		_change(out, row, Vector2(to, middle + big * 0.34), big, 1.0)


func _ticket_rect() -> Rect2:
	return Rect2(26.0, size.y - STRIP - STRIP_UP, wide - 26.0 - 34.0, STRIP)


func _key_at() -> Vector2:
	return Vector2(38.0, 45.0)

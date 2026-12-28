class_name ChoiceRibbon
extends ChoiceCard
## La fascia di una scelta nello stile "Manifesto" (scelto da Davide il
## 2026-12-22 per le schermate di scelta): una striscia larga e inclinata col
## tasto grande a sinistra, genere e a chi va, il titolo, una o due righe di
## testo, e a destra il foglietto bianco coi numeri "prima ▶ dopo" e le tacche.
## Per una mossa, sotto, una banda con la frase "Nel duello: ..."; coi colpi
## legati, sopra di lei, il carattere (e la gemma): quello non si rimpicciolisce
## né si taglia, è la banda che si alza. La creatura non sta sulla fascia: la
## mostra il poster accanto (ChoicePoster).
## È una ChoiceCard con un altro disegno: stessi fatti (ChoiceFacts), stessa
## entrata, stesso lampo quando è scelta. Accesa (mouse sopra, o lit) scivola
## verso il poster. Il testo non esce mai: si rimpicciolisce, poi i puntini.

## Misure (pixel): larghezza, altezza, altezza in più con la frase del duello,
## di quanto lo spigolo alto va a destra (su HEIGHT), di quanto scivola accesa.
const WIDTH: float = 1010.0
const HEIGHT: float = 164.0
const DUEL_HEIGHT: float = 48.0
const SLANT: float = 46.0
const HOT_SHIFT: float = 40.0
## Dove comincia il testo, il foglietto dei numeri (larghezza, altezza, margine
## a destra e in alto, inclinazione).
const TEXT_X: float = 196.0
const TICKET_SIZE: Vector2 = Vector2(330.0, 120.0)
const TICKET_RIGHT: float = 56.0
const TICKET_TOP: float = 22.0
const TICKET_SLANT: float = 30.0
const DARK: Color = Color(0.04, 0.04, 0.08)
## La fascia di una scelta "wordy" (nomi invece di numeri e frase lunga, la carta
## gemma): quanto è più alta (normale e bassa) e quanto è alto il suo foglietto,
## per la frase a tutta larghezza lì sotto. Sul foglietto i nomi vanno su righe
## separate (quello di prima, "▶ quello nuovo" e sotto l'eventuale aggiunta),
## dopo la freccia di ARROW_ROOM pixel.
const WORDY_HEIGHT: float = 12.0
const COMPACT_WORDY_HEIGHT: float = 32.0
const WORDY_TICKET_HEIGHT: float = 104.0
const COMPACT_WORDY_TICKET_HEIGHT: float = 90.0
const ARROW_ROOM: float = 26.0

## Misure della fascia bassa (compact), per le pagine con quattro scelte.
const COMPACT_HEIGHT: float = 120.0
const COMPACT_DUEL_HEIGHT: float = 38.0
const COMPACT_TICKET_SIZE: Vector2 = Vector2(300.0, 100.0)
const SLIM: float = 0.87
## Carattere e gemma, nella banda: grandezza fissa (fascia normale e bassa).
const NOTE_SIZE: int = 17
const COMPACT_NOTE_SIZE: int = 16
## La frase del duello non scende sotto questa grandezza.
const DUEL_SMALLEST: int = 11

## Larghezza di questa fascia: va data prima di setup.
var ribbon_width: float = WIDTH
## Vero: fascia più bassa, con le scritte più strette (va dato prima di setup).
var compact: bool = false
## Vero: ancora più bassa (SLIM volte quella bassa), per le pagine con cinque
## o sei scelte o con un pulsante sotto (va dato prima di setup).
var slim: bool = false
## Di quanto è più bassa una fascia slim: con sei mosse d'inizio meno di SLIM
## (MoveChoice.crowd).
var slim_scale: float = SLIM


func _init() -> void:
	# La grandezza si decide in setup, una volta sola: un riquadro a cui si è
	# già data una misura non si lascia poi rimpicciolire sotto quella.
	custom_minimum_size = Vector2.ZERO


func setup(key: String, color: Color, picture: Texture2D, what: ChoiceFacts, delay: float = 0.0) -> void:
	super.setup(key, color, picture, what, delay)
	custom_minimum_size = Vector2(ribbon_width, base_height() + (duel_height() if what != null and what.duel != "" else 0.0))
	size = custom_minimum_size


## Quanto è alta la fascia normale (non bassa) per questi fatti: per chi deve
## sapere se ci sta, prima di costruirla.
static func tall_height(what: ChoiceFacts) -> float:
	var height: float = HEIGHT
	if what != null:
		height += WORDY_HEIGHT if what.wordy else 0.0
		height += _band_height(what.duel, WIDTH - TEXT_X, DUEL_HEIGHT, 10.0, NOTE_SIZE, 17)
	return height


# Le note di una mossa divise in due: carattere e gemma, e la frase del duello.
static func _split(notes: String) -> PackedStringArray:
	var at: int = notes.rfind(TechniqueInfo.DUEL_PREFIX)
	if at == -1 or (at > 0 and notes[at - 1] != "\n"):
		return PackedStringArray([notes, ""])
	return PackedStringArray([notes.left(at).strip_edges(), notes.substr(at)])


# Quanto è alta la banda in fondo (0 senza note). text_room: la larghezza della
# fascia meno dove comincia il testo; old: la banda della sola frase del duello,
# che resta tale; con carattere e gemma cresce quanto serve a scriverli interi.
static func _band_height(notes: String, text_room: float, old: float, pad: float, note_size: int, duel_size: int) -> float:
	if notes == "":
		return 0.0
	var parts: PackedStringArray = _split(notes)
	if parts[0] == "":
		return old
	var duel: float = 0.0
	if parts[1] != "":
		# La frase del duello viene dopo: nel posto di sempre, rimpicciolita; se
		# nemmeno alla grandezza minima ci sta, la banda si alza.
		duel = minf(_text_height(parts[1], text_room - 96.0, duel_size), maxf(old - pad, _text_height(parts[1], text_room - 96.0, DUEL_SMALLEST)))
	return maxf(old, ceilf(1.0 + _text_height(parts[0], text_room - 96.0, note_size) + duel + pad))


static func _text_height(text: String, width: float, text_size: int) -> float:
	return ElectricUi.small_font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, text_size).y


## L'altezza senza la banda del duello, e quella della banda.
func base_height() -> float:
	return _m(HEIGHT, COMPACT_HEIGHT) + (_m(WORDY_HEIGHT, COMPACT_WORDY_HEIGHT) if facts != null and facts.wordy else 0.0)


func duel_height() -> float:
	var old: float = _m(DUEL_HEIGHT, COMPACT_DUEL_HEIGHT)
	if facts == null:
		return old
	return _band_height(facts.duel, ribbon_width - _text_x(), old, _m(10.0, 6.0), _note_size(), int(_m(17.0, 16.0))) if facts.duel != "" else old


## Carattere e gemma ("" senza colpi legati), e la frase del duello.
func note_text() -> String:
	return _split(facts.duel)[0] if facts != null else ""


func duel_text() -> String:
	if facts == null:
		return ""
	return facts.duel if note_text() == "" else _split(facts.duel)[1]


# La grandezza di carattere e gemma: la stessa anche sulle fasce più basse.
func _note_size() -> int:
	return COMPACT_NOTE_SIZE if compact or slim else NOTE_SIZE


# Una misura: quella normale, quella della fascia bassa, o (slim) un po' meno.
func _m(normal: float, small: float) -> float:
	if slim:
		return small * slim_scale
	return small if compact else normal


func _text_x() -> float:
	return _m(TEXT_X, 164.0)


## Una scritta tutta maiuscola come frase: grande solo la prima lettera (di
## ogni pezzo separato da " · ").
static func sentence_case(text: String) -> String:
	# Solo le scritte tutte maiuscole: le altre hanno già le loro maiuscole (i nomi).
	if text != text.to_upper():
		return text
	var pieces: PackedStringArray = PackedStringArray()
	for piece: String in text.to_lower().split(" · "):
		pieces.append(piece.left(1).to_upper() + piece.substr(1))
	return " · ".join(pieces)


## La riga piccola sopra il titolo: genere e a chi va.
func tag_line() -> String:
	if facts == null:
		return ""
	var tag: String = sentence_case(facts.tag)
	if facts.who == "" or facts.who.to_lower() == facts.tag.to_lower():
		return tag
	return facts.who if tag == "" else "%s · %s" % [tag, facts.who]


## Le righe di testo sotto il titolo: la riga sotto (o la frase, se non c'è) e
## la frase.
func text_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if facts == null:
		return lines
	if facts.subtitle != "":
		lines.append(facts.subtitle)
	if facts.sentence != "":
		lines.append(facts.sentence)
	return lines


## Per le prove: le righe del foglietto, quando sono più d'una, stanno nella
## sua larghezza (e la loro altezza nel posto di una riga).
func rows_fit() -> bool:
	if facts == null or facts.rows.size() < 2:
		return true
	var room: float = _ticket_rect().size.x - 78.0
	for row: PackedStringArray in facts.rows:
		var shown: PackedStringArray = PackedStringArray([sentence_case(row[0]), row[1], row[2], row[3]])
		var label: float = ElectricUi.text_width(ElectricUi.small_font(), shown[0], 15, 2.0) + 16.0
		if label + _row_width(shown, 13) > room:
			return false
	return true


func measured_texts() -> Array:
	var list: Array = []
	if facts == null:
		return list
	var room: float = _text_room()
	var lines: PackedStringArray = text_lines()
	var all: Array = [[ElectricUi.small_font(), tag_line(), int(_m(19.0, 17.0)), 12, 1.5], [ElectricUi.title_font(), facts.title, int(_m(78.0, 56.0)), 30, 1.0]]
	if lines.size() > 1:
		for k: int in (1 if facts.wordy else lines.size()):
			all.append([ElectricUi.small_font(), lines[k], _line_size(k), 13 if k == 0 else 12, 0.5])
	for line: Array in all:
		if line[1] == "":
			continue
		var fitted: Array = one_line(line[0], line[1], line[2], line[3], room, line[4])
		list.append([fitted[0], fitted[1], ElectricUi.text_width(line[0], fitted[0], fitted[1], line[4]), room])
	if facts.wordy and not facts.rows.is_empty():
		list.append_array(_names_measured(facts.rows[0]))
	# Le frasi che vanno a capo: quanto sono alte e quanto posto hanno.
	var blocks: Array = []
	if lines.size() == 1:
		blocks.append([lines[0], lines_rect().size, _line_size(0), 13])
	elif facts.wordy:
		blocks.append([_wordy_text(lines[1]), wordy_rect().size, _wordy_size(), _wordy_smallest()])
	if note_text() != "":
		blocks.append([note_text(), notes_rect().size, _note_size(), _note_size()])
	if duel_text() != "":
		blocks.append([duel_text(), duel_rect().size, int(_m(17.0, 16.0)), DUEL_SMALLEST])
	for block: Array in blocks:
		var text_size: int = block_size(ElectricUi.small_font(), block[0], block[1], block[2], block[3])
		list.append([block[0], text_size, ElectricUi.small_font().get_multiline_string_size(block[0], HORIZONTAL_ALIGNMENT_LEFT, (block[1] as Vector2).x, text_size).y, (block[1] as Vector2).y])
	return list


# Accesa scivola verso sinistra, incontro al poster.
func _hover_offset() -> Vector2:
	return Vector2(-HOT_SHIFT * _hover, 0.0)


func _ticket_rect() -> Rect2:
	return Rect2(size.x - TICKET_RIGHT - _m(TICKET_SIZE.x, COMPACT_TICKET_SIZE.x / (slim_scale if slim else 1.0)), _m(TICKET_TOP, 10.0), _m(TICKET_SIZE.x, COMPACT_TICKET_SIZE.x / (slim_scale if slim else 1.0)), _m(WORDY_TICKET_HEIGHT, COMPACT_WORDY_TICKET_HEIGHT) if facts != null and facts.wordy else _m(TICKET_SIZE.y, COMPACT_TICKET_SIZE.y))


# La grandezza delle righe sotto il titolo: la prima, la seconda.
func _line_size(k: int) -> int:
	return int(_m(21.0, 18.0)) if k == 0 else int(_m(17.0, 14.0))


# Quanto spazio ha il testo: fino al foglietto, o fino in fondo se non c'è.
func _text_room() -> float:
	var right: float = _ticket_rect().position.x - 14.0 if facts != null and not facts.rows.is_empty() else size.x - 76.0
	return right - _text_x()


func _draw_card(flash: float) -> void:
	var tint: Color = accent if enabled else Color(0.55, 0.55, 0.6)
	var white: Color = ElectricUi.style().white
	var full: Vector2 = size
	var slant: float = SLANT * full.y / HEIGHT
	var points: PackedVector2Array = PackedVector2Array([Vector2(slant, 0.0), Vector2(full.x, 0.0), Vector2(full.x - slant, full.y), Vector2(0.0, full.y)])
	# Ombra sotto, luce attorno quando è accesa, fondo che va dal buio al colore.
	var shadow: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		shadow.append(point + Vector2(0.0, 12.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.34))
	if _hover > 0.01:
		ElectricUi.outline(self, points, Color(tint, 0.16 * _hover), 30.0)
		ElectricUi.outline(self, points, Color(tint, 0.3 * _hover), 14.0)
	var left: Color = DARK.lerp(tint, 0.3 + 0.32 * _hover)
	var right: Color = tint.darkened(0.06 * (1.0 - _hover))
	draw_polygon(points, PackedColorArray([left, right, right.darkened(0.12), left.darkened(0.1)]))
	if facts.duel != "":
		# La banda della frase del duello, più scura.
		var top: float = base_height()
		var lean: float = slant * (1.0 - top / full.y)
		draw_colored_polygon(PackedVector2Array([Vector2(lean, top), Vector2(full.x - (slant - lean), top), Vector2(full.x - slant, full.y), Vector2(0.0, full.y)]), Color(DARK, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(slant * 7.0 / full.y, full.y - 7.0), Vector2(full.x - slant + slant * 7.0 / full.y, full.y - 7.0), Vector2(full.x - slant, full.y), Vector2(0.0, full.y)]), tint)
	if _hover > 0.01:
		ElectricUi.outline(self, points, Color(white, _hover), 4.0)
	# Il tasto, grande: spento è un'ombra chiara, acceso è bianco pieno.
	if key_text != "":
		var key_size: int = ElectricUi.fit(ElectricUi.title_font(), key_text, int(_m(212.0, 158.0)), _m(108.0, 88.0), 0.0, 70)
		var key_at: Vector2 = Vector2(SLANT * base_height() / HEIGHT + _m(16.0, 12.0), base_height() - _m(8.0, 4.0))
		if _hover > 0.01:
			ElectricUi.letters(self, ElectricUi.title_font(), key_at + Vector2(6.0, 6.0), key_text, key_size, Color(DARK, _hover))
		ElectricUi.letters(self, ElectricUi.title_font(), key_at, key_text, key_size, Color(white, lerpf(0.17, 1.0, _hover)))
	_draw_texts(white)
	if not facts.rows.is_empty():
		_draw_ticket(tint)
	if flash > 0.0:
		draw_colored_polygon(points, Color(1.0, 1.0, 1.0, flash))


# Genere e a chi va, titolo, le righe sotto e la frase del duello.
func _draw_texts(white: Color) -> void:
	var room: float = _text_room()
	var small: Font = ElectricUi.small_font()
	var x: float = _text_x()
	var tag: Array = one_line(small, tag_line(), int(_m(19.0, 17.0)), 12, room, 1.5)
	ElectricUi.letters(self, small, Vector2(x + 2.0, _m(36.0, 27.0)), tag[0], tag[1], Color(white, 0.84), 1.5)
	var title: Array = one_line(ElectricUi.title_font(), facts.title, int(_m(78.0, 56.0)), 30, room, 1.0)
	# Con la frase lunga, sulla fascia alta titolo e riga sotto salgono un po'.
	var title_base: float = _m(96.0 if facts.wordy else 100.0, 73.0)
	ElectricUi.letters(self, ElectricUi.title_font(), Vector2(x + 4.0, title_base + 4.0), title[0], title[1], Color(DARK, 0.72), 1.0)
	ElectricUi.letters(self, ElectricUi.title_font(), Vector2(x, title_base), title[0], title[1], white, 1.0)
	var lines: PackedStringArray = text_lines()
	if lines.size() == 1:
		# Una riga sola: può andare a capo su due.
		_block(small, lines_rect(), lines[0], _line_size(0), 13, white, false)
	else:
		if facts.wordy:
			_block(small, wordy_rect(), _wordy_text(lines[1]), _wordy_size(), _wordy_smallest(), white, false)
		for k: int in (1 if facts.wordy else lines.size()):
			var line: Array = one_line(small, lines[k], _line_size(k), 13 if k == 0 else 12, room, 0.5)
			ElectricUi.letters(self, small, Vector2(x + 2.0, _m(123.0 if facts.wordy else 128.0, 96.0) if k == 0 else _m(151.0, 113.0)), line[0], line[1], Color(white, 1.0 if k == 0 else 0.84), 0.5)
	if note_text() != "":
		_block(small, notes_rect(), note_text(), _note_size(), _note_size(), white, false)
	if duel_text() != "":
		_block(small, duel_rect(), duel_text(), int(_m(17.0, 16.0)), DUEL_SMALLEST, DUEL_COLOR if enabled else Color(white, 0.8), false)


## Il riquadro della riga sotto il titolo, quando è una sola (va a capo).
func lines_rect() -> Rect2:
	# Coi colpi legati le mosse vanno anche sulle fasce più basse: due righe alla
	# grandezza minima ci devono stare.
	var height: float = _m(50.0, 40.0)
	return Rect2(_text_x() + 2.0, _m(108.0, 78.0), _text_room(), maxf(height, 36.0) if note_text() != "" else height)


## Il riquadro della frase lunga di una scelta "wordy", sotto il foglietto e
## largo quanto la fascia.
func wordy_rect() -> Rect2:
	var top: float = _m(130.0, 101.0)
	return Rect2(_text_x() + 2.0, top, size.x - _text_x() - 96.0, base_height() - top - 2.0)


# La frase lunga sta di seguito (i capoversi restano al poster), grande almeno
# come quella del duello.
func _wordy_text(sentence: String) -> String:
	return sentence.replace("\n", " · ")


func _wordy_size() -> int:
	return int(_m(17.0, 16.0))


func _wordy_smallest() -> int:
	return int(_m(16.0, 16.0))


## Il riquadro di carattere e gemma, in cima alla banda (vuoto se non ci sono).
func notes_rect() -> Rect2:
	var width: float = size.x - _text_x() - 96.0
	var height: float = _text_height(note_text(), width, _note_size()) if note_text() != "" else 0.0
	return Rect2(_text_x() + 2.0, base_height() + 1.0, width, height)


## Il riquadro della frase del duello, nella banda in fondo, sotto il carattere.
func duel_rect() -> Rect2:
	var above: float = notes_rect().size.y
	return Rect2(_text_x() + 2.0, base_height() + 1.0 + above, size.x - _text_x() - 96.0, duel_height() - _m(10.0, 6.0) - above)


# Il foglietto bianco a destra: un numero solo va grande ("prima ▶ dopo");
# più righe vanno una sotto l'altra; in fondo le tacche.
func _draw_ticket(tint: Color) -> void:
	var rect: Rect2 = _ticket_rect()
	var deep: Color = tint.darkened(0.5)
	draw_colored_polygon(PackedVector2Array([rect.position + Vector2(TICKET_SLANT, 0.0), Vector2(rect.end.x, rect.position.y), rect.end - Vector2(TICKET_SLANT, 0.0), Vector2(rect.position.x, rect.end.y)]), ElectricUi.style().white)
	var left: float = rect.position.x + 46.0
	var right: float = rect.end.x - 40.0
	var has_pips: bool = facts.pips_max > 0
	var bottom: float = rect.end.y - (30.0 if has_pips else 8.0)
	if facts.rows.size() == 1 and facts.wordy:
		_draw_names(facts.rows[0], left, right, rect, deep)
	elif facts.rows.size() == 1:
		var row: PackedStringArray = facts.rows[0]
		ElectricUi.write(self, Vector2(left, rect.position.y + 28.0), sentence_case(row[0]), 17, GREY, 0.0, 1.5)
		var font: Font = ElectricUi.title_font()
		var base: float = bottom - (2.0 if has_pips else 12.0)
		# Sulle fasce basse il numero si rimpicciolisce, per non salire sull'etichetta.
		var big: int = mini(58 if has_pips else 70, int((base - rect.position.y - 34.0) / 0.74))
		while big > 24 and _value_width(row, big) > right - left:
			big -= 2
		var x: float = left - 2.0
		if row[1] != "":
			var before: int = int(big * 0.68)
			x += ElectricUi.letters(self, font, Vector2(x, base), row[1], before, GREY) + big * 0.14
			var side: float = big * 0.36
			draw_colored_polygon(PackedVector2Array([Vector2(x, base - side * 1.05), Vector2(x + side, base - side * 0.5), Vector2(x, base + side * 0.05)]), deep)
			x += side + big * 0.16
		ElectricUi.letters(self, font, Vector2(x, base), row[2], big, INK)
		if row[3] != "":
			ElectricUi.write(self, Vector2(right + 6.0, rect.position.y + 29.0), row[3], 21, deep, 1.0, 0.5)
	else:
		var top: float = rect.position.y + 8.0
		var step: float = minf((bottom - top) / facts.rows.size(), 34.0)
		var y: float = top + (bottom - top - step * facts.rows.size()) * 0.5
		for row: PackedStringArray in facts.rows:
			_draw_row(PackedStringArray([sentence_case(row[0]), row[1], row[2], row[3]]), left - 8.0, right, y + step * 0.5 + 8.0, deep, int(step) + 2)
			y += step
	if has_pips:
		var base: float = rect.end.y - 12.0
		var x: float = left - 14.0
		for k: int in facts.pips_max:
			var center: Vector2 = Vector2(x + 8.0, base - 6.0)
			var diamond: PackedVector2Array = PackedVector2Array([center + Vector2(0.0, -8.0), center + Vector2(8.0, 0.0), center + Vector2(0.0, 8.0), center + Vector2(-8.0, 0.0)])
			if k < facts.pips_have:
				draw_colored_polygon(diamond, INK)
			elif k < facts.pips_have + facts.pips_gain:
				ElectricUi.outline(self, diamond, Color(tint, 0.5), 5.0)
				draw_colored_polygon(diamond, tint)
			ElectricUi.outline(self, diamond, INK, 2.0)
			x += 21.0
		var count: String = "%s · %d di %d" % [facts.pips_label.to_lower(), facts.pips_have + facts.pips_gain, facts.pips_max]
		var fitted: Array = one_line(ElectricUi.small_font(), count, 15, 11, right - x - 6.0, 0.5)
		ElectricUi.write(self, Vector2(x + 6.0, base), fitted[0], fitted[1], GREY, 0.0, 0.5)


# Quanto è largo "prima ▶ dopo" col numero grande a questa grandezza.
func _value_width(row: PackedStringArray, big: int) -> float:
	var font: Font = ElectricUi.title_font()
	var width: float = ElectricUi.text_width(font, row[2], big)
	if row[1] != "":
		width += ElectricUi.text_width(font, row[1], int(big * 0.68)) + big * 0.66
	return width


# Le righe di nomi del foglietto, come vanno scritte: [testo, grandezza] di
# quello di prima (accanto all'etichetta), di quello nuovo e dell'aggiunta.
func _name_lines(row: PackedStringArray) -> Array:
	var font: Font = ElectricUi.title_font()
	var room: float = _ticket_room()
	return [one_line(font, row[1], 26, 18, room - _label_width(row), 0.0),
			one_line(font, row[2], 34 if row[3] != "" else 46, 20, room - ARROW_ROOM, 0.0),
			one_line(font, row[3], 22, 16, room - ARROW_ROOM, 0.0)]


# Quanto posto prende l'etichetta ("Gemma"), con lo spazio dopo.
func _label_width(row: PackedStringArray) -> float:
	return ElectricUi.text_width(ElectricUi.small_font(), sentence_case(row[0]), 17, 1.5) + 12.0


# Quanto spazio ha una riga di nomi dentro il foglietto.
func _ticket_room() -> float:
	return _ticket_rect().size.x - 86.0


# Sopra, in grigio, il nome di prima; sotto "▶ quello nuovo"; e sotto ancora,
# insieme a lui, quello che aggiunge (il secondo carattere).
func _draw_names(row: PackedStringArray, left: float, right: float, rect: Rect2, deep: Color) -> void:
	var font: Font = ElectricUi.title_font()
	var lines: Array = _name_lines(row)
	var has_extra: bool = row[3] != ""
	var first: float = rect.position.y + rect.size.y * (0.28 if has_extra else 0.34)
	var base: float = rect.position.y + rect.size.y * (0.64 if has_extra else 0.78)
	ElectricUi.write(self, Vector2(left, first), sentence_case(row[0]), 17, GREY, 0.0, 1.5)
	ElectricUi.letters(self, font, Vector2(left + _label_width(row), first), lines[0][0], lines[0][1], GREY)
	var side: float = int(lines[1][1]) * 0.4
	var x: float = left - 8.0
	draw_colored_polygon(PackedVector2Array([Vector2(x, base - side * 1.05), Vector2(x + side, base - side * 0.5), Vector2(x, base + side * 0.05)]), deep)
	ElectricUi.letters(self, font, Vector2(left - 8.0 + ARROW_ROOM, base), lines[1][0], lines[1][1], INK)
	if has_extra:
		ElectricUi.letters(self, font, Vector2(left - 8.0 + ARROW_ROOM, rect.end.y - 7.0), lines[2][0], lines[2][1], deep)


# Le scritte del foglietto coi nomi, per le prove: come le misura il disegno.
func _names_measured(row: PackedStringArray) -> Array:
	var font: Font = ElectricUi.title_font()
	var room: float = _ticket_room()
	var rooms: Array[float] = [room - _label_width(row), room - ARROW_ROOM, room - ARROW_ROOM]
	var list: Array = []
	var lines: Array = _name_lines(row)
	for k: int in lines.size():
		if lines[k][0] != "":
			list.append([lines[k][0], lines[k][1], ElectricUi.text_width(font, lines[k][0], lines[k][1]), rooms[k]])
	return list

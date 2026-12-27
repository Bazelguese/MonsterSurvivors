class_name MenuPage
extends Control
## Quello che le colonne dei menu hanno uguale (mappa, squadra): il nome in gotico che va a capo, il
## tratto di stoffa sotto, le parole col bordo scuro e gli elementi del loro colore. Cosa scrivere e
## con che ordine lo decide chi la estende.

const NAME_FONT: Font = preload("res://art/fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2")
const BONE: Color = Color(0.918, 0.875, 0.784)
const FAINT: Color = Color(0.72, 0.69, 0.635)
const OFF: Color = Color(0.5, 0.48, 0.46)
const OCHRE: Color = Color(0.878, 0.541, 0.133)
const OCHRE_DARK: Color = Color(0.54, 0.27, 0.063)
## Quanto è alta una riga del nome, in parti della sua grandezza.
const TITLE_LINE: float = 0.86

## I nomi degli elementi, col loro colore: nelle frasi si accendono.
var _tints: Dictionary[String, Color] = {}
var _titles: PackedStringArray = PackedStringArray()
var _title_size: int = 0


func tint(elements: Array[TypeData]) -> void:
	for element: TypeData in elements:
		_tints[element.display_name] = element.color.lightened(0.28)


# Il nome su una o due righe: se non ci sta si stringe, invece di spezzarsi in tre.
func _fit_title(title: String, size_wanted: int, room: float) -> void:
	_title_size = size_wanted
	_titles = _title_lines(title, room)
	while _titles.size() > 2 or _title_width() > room:
		_title_size -= 4
		_titles = _title_lines(title, room)


func _title_lines(title: String, room: float) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for word: String in title.split(" "):
		var longer: String = word if lines.is_empty() else "%s %s" % [lines[-1], word]
		if not lines.is_empty() and _wide(NAME_FONT, longer, _title_size) <= room:
			lines[-1] = longer
		else:
			lines.append(word)
	return lines


func _title_width() -> float:
	var most: float = 0.0
	for line: String in _titles:
		most = maxf(most, _wide(NAME_FONT, line, _title_size))
	return most


func _title_tall() -> float:
	return _titles.size() * _title_size * TITLE_LINE


# Il nome e la stoffa, dall'alto a sinistra.
func _draw_title(from: Vector2, room: float) -> void:
	var y: float = from.y
	for line: String in _titles:
		y += _title_size * TITLE_LINE
		_text(NAME_FONT, Vector2(from.x, y - _title_size * 0.12), line, _title_size, BONE)
	_cloth(Vector2(from.x - 6.0, y + 13.0), minf(_title_width() + 40.0, room))


func _wide(font: Font, text: String, size: int) -> float:
	return ElectricUi.text_width(font, text, size)


# Il colore di una parola: quello del suo elemento, se lo è.
func _tone(word: String, color: Color) -> Color:
	return _tints.get(word.rstrip(".,:;"), color)


# Manda a capo dei pezzi di frase [testo, colore] in tanto spazio: per ogni riga, le sue parole.
func _wrap(pieces: Array[Array], size_wanted: int, room: float) -> Array[Array]:
	var font: Font = ElectricUi.small_font()
	var lines: Array[Array] = [[]]
	var wide: float = 0.0
	for piece: Array in pieces:
		for word: String in (piece[0] as String).split(" ", false):
			var step: float = _wide(font, word + " ", size_wanted)
			if wide + step > room and not lines[-1].is_empty():
				lines.append([])
				wide = 0.0
			lines[-1].append([word, _tone(word, piece[1]) if piece[1] != OFF else OFF])
			wide += step
	return lines


# Una riga di parole, ognuna del suo colore.
func _draw_words(at: Vector2, words: Array, size_wanted: int) -> void:
	var font: Font = ElectricUi.small_font()
	for word: Array in words:
		_text(font, at, word[0], size_wanted, word[1])
		at.x += _wide(font, (word[0] as String) + " ", size_wanted)


# Il tratto di stoffa sotto al nome: bordo mosso, punta strappata e cuciture.
func _cloth(at: Vector2, wide: float) -> void:
	var over: PackedVector2Array = PackedVector2Array()
	var under: PackedVector2Array = PackedVector2Array()
	var steps: int = 14
	for n: int in steps + 1:
		var t: float = n / float(steps)
		var lift: float = 2.4 * sin(t * 9.0) + 1.3 * sin(t * 23.0)
		var half: float = 7.5 * (1.0 - 0.25 * t)
		over.append(at + Vector2(t * wide, lift - half))
		under.append(at + Vector2(t * wide, lift + half))
	var shape: PackedVector2Array = over.duplicate()
	shape.append(at + Vector2(wide + 22.0, 1.0))
	shape.append(at + Vector2(wide + 6.0, 3.0))
	under.reverse()
	shape.append_array(under)
	draw_colored_polygon(shape, OCHRE)
	for n: int in steps:
		if n % 2 == 0:
			var from: Vector2 = under[steps - n] - Vector2(0.0, 3.5)
			draw_line(from, under[steps - n - 1] - Vector2(0.0, 3.5), OCHRE_DARK, 2.0, true)


func _text(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 7, Color(0.0, 0.0, 0.0, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)

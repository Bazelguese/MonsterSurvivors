class_name CampPage
extends MenuPage
## La colonna a destra della pagina Squadra: tutto quello che si legge di un mostro. Riceve un
## CampMonster e lo impagina; se è lungo si stringe da sola.

const TIGHT_TITLE: float = 0.68
const AFTER_TITLE: float = 42.0
const SHRINK: float = 0.95
const LINE: float = 1.2
## Lo spazio prima di una cosa nuova, e fra le righe della stessa.
const GAP: float = 22.0


## Una riga: le parole coi loro colori, oppure il nome di una mossa coi numeri di fianco.
class Row:
	var words: Array = []
	var move_name: String = ""
	var numbers: String = ""
	var size: int = 0
	var tall: float = 0.0
	var before: float = 0.0


@export var config: CampConfig

var _rows: Array[Row] = []
var _shares: float = 1.0
var _is_flowing: bool = false
var _end: float = 0.0


func show_monster(monster: CampMonster) -> void:
	# Prima si stringe; se non basta, quello che si sa di una mossa va tutto di fila,
	# sotto un nome un po' più piccolo.
	for flowing: bool in [false, true]:
		_is_flowing = flowing
		_fit_title(monster.display_name, roundi(config.title_size * (TIGHT_TITLE if flowing else 1.0)), config.page_width)
		_shares = 1.0
		_set_rows(monster)
		while _end > config.page_bottom and config.line_size * _shares > config.least_size:
			_shares *= SHRINK
			_set_rows(monster)
		if _end <= config.page_bottom:
			break
	queue_redraw()


# --- Per le prove -------------------------------------------------------------------------

func end() -> float:
	return _end


func smallest() -> int:
	return _rows.map(func(row: Row) -> int: return row.size).min()


## Tutto quello che c'è scritto, una riga dopo l'altra.
func told() -> String:
	var lines: PackedStringArray = PackedStringArray([" ".join(_titles)])
	for row: Row in _rows:
		lines.append("%s: %s" % [row.move_name, row.numbers] if row.move_name != "" else " ".join(row.words.map(func(word: Array) -> String: return word[0])))
	return " ".join(lines)


# --- Impaginare ----------------------------------------------------------------------------

func _set_rows(monster: CampMonster) -> void:
	_rows.clear()
	_end = config.page_top + _title_tall() + AFTER_TITLE
	_say([[monster.lead(), BONE]], config.lead_size, 0.0)
	_say([[monster.place_line(), FAINT]], config.line_size, 0.0)
	for move: CampMonster.Move in monster.moves:
		_name(move)
		var facts: Array[Array] = [[[monster.does(move) + ".", FAINT]]]
		var nature: PackedStringArray = CampMonster.character(move)
		if not nature.is_empty():
			facts.append([[nature[0] + ".", BONE], [nature[1] + ".", FAINT]])
		for gift: PackedStringArray in CampMonster.gifts(move):
			facts.append([[gift[0] + ".", OCHRE], [gift[1] + ".", FAINT]])
		if _is_flowing:
			facts = [facts.reduce(func(all: Array, fact: Array) -> Array: return all + fact, [])]
		for fact: Array in facts:
			var pieces: Array[Array] = []
			pieces.assign(fact)
			_say(pieces, config.line_size, 0.0)
	if monster.passive != null:
		_say([[monster.passive.display_name.trim_suffix("!") + ("!" if monster.passive.display_name.ends_with("!") else "."), OCHRE], [monster.passive.description, BONE], ["Nel duello: " + monster.passive.duel_text, FAINT]], config.line_size, GAP * 1.3)
	_say([[monster.goal_line(), FAINT]], config.line_size, GAP * 0.5)
	_say([[monster.growth_line(), FAINT]], config.line_size, GAP * 0.5 if monster.goal_line().is_empty() else 0.0)


func _name(move: CampMonster.Move) -> void:
	var row: Row = Row.new()
	row.move_name = move.data.display_name
	row.numbers = CampMonster.numbers(move)
	row.size = roundi(config.move_size * _shares)
	_add(row, GAP, 1.0)


func _say(pieces: Array[Array], size_wanted: int, before: float) -> void:
	if (pieces[0][0] as String).is_empty():
		return
	var fit: int = maxi(roundi(size_wanted * _shares), config.least_size)
	var first: bool = true
	for words: Array in _wrap(pieces, fit, config.page_width):
		var row: Row = Row.new()
		row.words = words
		row.size = fit
		_add(row, before if first else 0.0, LINE)
		first = false


func _add(row: Row, before: float, line: float) -> void:
	row.before = before * _shares
	row.tall = row.size * line
	_rows.append(row)
	_end += row.before + row.tall


# --- Disegno --------------------------------------------------------------------------------

func _draw() -> void:
	if _rows.is_empty():
		return
	var x: float = config.page_left
	_draw_title(Vector2(x, config.page_top), config.page_width)
	var y: float = config.page_top + _title_tall() + AFTER_TITLE
	for row: Row in _rows:
		y += row.before
		if row.move_name != "":
			_text(NAME_FONT, Vector2(x, y + row.size * 0.8), row.move_name, row.size, BONE)
			var small: int = maxi(roundi(config.numbers_size * _shares), config.least_size)
			_text(ElectricUi.small_font(), Vector2(x + config.page_width - _wide(ElectricUi.small_font(), row.numbers, small), y + row.size * 0.8), row.numbers, small, BONE)
		else:
			_draw_words(Vector2(x, y + row.size), row.words, row.size)
		y += row.tall

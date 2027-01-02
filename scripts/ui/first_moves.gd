class_name FirstMoves
extends FirstPart
## La tabella delle mosse della prima schermata: la firma, che c'è già, e quelle fra cui si sceglie, col tasto.
## Tipo, danno, ricarica e cosa allena; tutto il resto di quella che si legge lo dice FirstCard.

const PANEL: PackedVector2Array = [Vector2(640.0, 755.0), Vector2(1940.0, 724.0), Vector2(1940.0, 1100.0), Vector2(600.0, 1100.0)]
const EDGE: PackedVector2Array = [Vector2(700.0, 742.0), Vector2(1940.0, 712.0), Vector2(1940.0, 1100.0), Vector2(655.0, 1100.0)]
const LEFT: float = 776.0
const NAME_AT: float = 814.0
const KINDS_AT: float = 1190.0
const DAMAGE_AT: float = 1410.0
const WAIT_AT: float = 1540.0
const TRAINS_AT: float = 1670.0
const HEAD_AT: float = 776.0
const ROWS_AT: float = 817.0
## Fin dove arriva l'ultima riga, e quanto è alta una riga se ce n'è il posto.
const LAST_AT: float = 1054.0
const ROW: float = 39.0
const NONE: String = "–"


func _init() -> void:
	super()
	enters_from = Vector2(0.0, 440.0)


func _carve() -> void:
	_low.flat(EDGE, BONE)
	_low.flat(PANEL, Enamel.CONFIG.ink)
	if state.is_missing(state.looked):
		_put(Vector2(LEFT, HEAD_AT + 40.0), "Fai un patto con una creatura così, nella brughiera.", 30, BONE)
		return
	var is_full: bool = state.picked.size() == state.move_count
	var x: float = LEFT + _put(Vector2(LEFT, HEAD_AT), "Le sue mosse", 32, GOLD) + 12.0
	_put(Vector2(x, HEAD_AT), "%d di %d" % [state.picked.size(), state.move_count], 32, BONE if is_full else GOLD)
	for head: Array in [[KINDS_AT, "tipo"], [DAMAGE_AT, "danno"], [WAIT_AT, "ricarica"], [TRAINS_AT, "allena"]]:
		_put(Vector2(head[0], HEAD_AT), head[1], 25, DIM)
	var reads: Array[TechniqueData] = state.reads()
	var step: float = minf(ROW, (LAST_AT - ROWS_AT) / maxi(reads.size() - 1, 1))
	for k: int in reads.size():
		_row(reads[k], k, ROWS_AT + k * step, step)


func _row(move: TechniqueData, k: int, y: float, step: float) -> void:
	var choice: int = k - state.signatures.size()
	var is_signature: bool = choice < 0
	var is_in: bool = is_signature or state.picked.has(choice)
	var is_read: bool = k == state.told
	var tones: EnamelTones = tones_of(state.monster())
	if is_read:
		_low.flat(PackedVector2Array([Vector2(LEFT - 22.0, y - 32.0), Vector2(1940.0, y - 32.0), Vector2(1940.0, y + 10.0), Vector2(LEFT - 22.0, y + 10.0)]), BONE)
	if is_in and not is_signature:
		_low.plate(Enamel.blade(Vector2(LEFT - 14.0, y - 28.0), Vector2(1200.0, step - 3.0), 0.0, 0.0, 10.0), tones, 5.0, Vector2(LEFT, y - 8.0), Vector2(1940.0, y - 8.0), step - 3.0, EnamelSheet.FULL, 0.0, null, null, false)
	elif is_read:
		_low.flat(PackedVector2Array([Vector2(LEFT - 18.0, y - 28.0), Vector2(1940.0, y - 28.0), Vector2(1940.0, y + 6.0), Vector2(LEFT - 18.0, y + 6.0)]), Color(0.13, 0.12, 0.14))
	var color: Color = _lit(BONE if is_in or is_read else DIM, &"move", choice)
	if is_signature:
		_low.gem(Vector2(LEFT + 9.0, y - 10.0), 10.0, tones, 1.0, 4.0)
	else:
		_put(Vector2(LEFT, y), MoveChoice.start_key_name(choice), 27, BONE if is_in else GOLD)
	var wide: float = _put(Vector2(NAME_AT, y), move.display_name, 29, color)
	if is_signature:
		_put(Vector2(NAME_AT + wide + 12.0, y), "firma", 25, GOLD)
	_put(Vector2(KINDS_AT, y), kinds_of(move), 26, color)
	var numbers: PackedStringArray = numbers_of(move)
	_put(Vector2(DAMAGE_AT, y), numbers[0], 28, color)
	_put(Vector2(WAIT_AT, y), numbers[1], 28, color)
	_put(Vector2(TRAINS_AT, y), MonsterData.STAT_SHORT[move.trains], 26, color)
	_spot(Rect2(LEFT - 14.0, y - 29.0, 1940.0 - LEFT, step), &"move", choice)


## "Colpo", "Colpo e Cura": gli scheletri della mossa.
static func kinds_of(move: TechniqueData) -> String:
	var words: PackedStringArray = PackedStringArray()
	for k: int in FirstPage.KIND_WORDS.size():
		if move.skeletons & (1 << k):
			words.append(FirstPage.KIND_WORDS[k])
	return " e ".join(words)


## Danno e ricarica, come si leggono nella tabella.
static func numbers_of(move: TechniqueData) -> PackedStringArray:
	var all: PackedStringArray = [NONE, NONE]
	for row: PackedStringArray in MoveChoice.numbers(move):
		if row[0] == "RICARICA":
			all[1] = row[1]
		else:
			all[0] = row[1] if row[0] == "DANNO" else row[1] + " al s"
	return all

class_name HudConditions
extends HudPiece
## Sotto l'orologio, accanto al radar: le cose che durano (temporale, quarto della mappa, branco con te, chi
## sta tornando, ondata in corso), una riga ciascuna che finisce con la sua gemma. La gemma si svuota se la
## cosa ha una fine. Se la lama del centro arriva fin lì, le righe scendono sotto.

## La gemma della prima riga, dal bordo destro dello schermo.
const RIGHT: float = 262.0
const TOP: float = 116.0
const STEP: float = 34.0
const GEM: float = 11.0
const SETTING: float = 5.0
const SYMBOL: float = 28.0
const TEXT_SIZE: int = 28
const ROOM: float = 300.0
const GAP: float = 26.0
## Quanto sta sotto un cartello che la copre.
const UNDER: float = 34.0
const TOTAL_ROOM: float = 30.0
const FOLLOW: float = 14.0

var _said: Dictionary[StringName, HudMessage] = {}
var _board: Rect2 = Rect2()
var _with_total: bool = false
var _top: float = TOP


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


func shown() -> Array[HudMessage]:
	var all: Array[HudMessage] = []
	all.assign(_said.values())
	return all


## Dove sta la lama del centro adesso, e se sotto l'orologio c'è anche la durata della partita (Tab).
func make_room(board: Rect2, with_total: bool) -> void:
	_board = board
	_with_total = with_total


func _process(delta: float) -> void:
	# Sotto un cartello si scende subito, se no per un attimo ci si finisce sopra; si risale piano.
	_top = maxf(_wanted_top(), lerpf(_top, _wanted_top(), minf(delta * FOLLOW, 1.0)))
	position.y = roundf(_top - TOP)
	super(delta)


func _wanted_top() -> float:
	var top: float = TOP + (TOTAL_ROOM if _with_total else 0.0)
	return maxf(top, _board.end.y + UNDER) if _board.end.x > size.x - RIGHT - GAP - _longest() - 20.0 else top


func _longest() -> float:
	var long: float = 0.0
	for message: HudMessage in shown():
		long = maxf(long, Enamel.wide(message.title, _size_of(message)))
	return long


func frame() -> Rect2:
	if _said.is_empty():
		return Rect2()
	var long: float = _longest() + GAP + 28.0
	return Rect2(size.x - RIGHT + 18.0 - long, _wanted_top() - 24.0, long, (_said.size() - 1) * STEP + 42.0)


static func _size_of(message: HudMessage) -> int:
	return Enamel.fit(message.title, TEXT_SIZE, ROOM)


static func sizes(message: HudMessage) -> PackedInt32Array:
	var font_size: int = _size_of(message)
	return PackedInt32Array([font_size if Enamel.wide(message.title, font_size) <= ROOM + 1.0 else 0])


func _signature() -> String:
	var all: PackedStringArray = PackedStringArray([str(size.x)])
	for message: HudMessage in shown():
		all.append("%s|%s|%s|%s" % [message.title, message.color.to_html(), snappedf(message.share, 0.02), message.symbol.is_valid()])
	return "/".join(all)


func _spot(k: int) -> Vector2:
	return Vector2(size.x - RIGHT, TOP + k * STEP)


func _carve() -> void:
	var all: Array[HudMessage] = shown()
	for k: int in all.size():
		var at: Vector2 = _spot(k)
		var long: float = Enamel.wide(all[k].title, _size_of(all[k])) + GAP
		_sheet.flat(PackedVector2Array([at + Vector2(-long - 8.0, -17.0), at + Vector2(20.0, -21.0), at + Vector2(12.0, 20.0), at + Vector2(-long - 20.0, 18.0)]), Enamel.CONFIG.ink)
		if not all[k].symbol.is_valid():
			_sheet.gem(at, GEM, Enamel.tinted(all[k].color), all[k].share if all[k].share >= 0.0 else 1.0, SETTING)


func _write() -> void:
	var all: Array[HudMessage] = shown()
	for k: int in all.size():
		if all[k].symbol.is_valid():
			all[k].symbol.call(_ink, _spot(k), SYMBOL)
		Enamel.write(_ink, _spot(k) + Vector2(-GAP, 10.0), all[k].title, _size_of(all[k]), Enamel.CONFIG.paper, 1.0)

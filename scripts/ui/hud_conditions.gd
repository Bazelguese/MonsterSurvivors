class_name HudConditions
extends HudPiece
## Sotto l'orologio, accanto al radar: le cose che durano (temporale, quarto della mappa, branco con te, chi
## sta tornando, ondata in corso), una gemma ciascuna. La gemma si svuota se la cosa ha una fine. Il nome si
## legge quando arriva, finché cambiano i suoi numeri e con Tab (passo S2b).

## La gemma della prima riga, dal bordo destro dello schermo.
const RIGHT: float = 244.0
const TOP: float = 88.0
const STEP: float = 33.0
const GEM: float = 9.0
const SETTING: float = 4.0
const SYMBOL: float = 26.0
const TEXT_SIZE: int = 28
const ROOM: float = 300.0
const GAP: float = 24.0
## Di quanto si scende quando sotto l'orologio c'è la durata della partita (Tab).
const TOTAL_ROOM: float = 32.0

var _said: Dictionary[StringName, HudMessage] = {}
var _opens: PackedFloat32Array = PackedFloat32Array()


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


func shown() -> Array[HudMessage]:
	var all: Array[HudMessage] = []
	all.assign(_said.values())
	return all


## I nomi che si leggono adesso. Per le prove.
func open_titles() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for k: int in mini(_said.size(), _opens.size()):
		if _opens[k] >= 1.0:
			all.append(shown()[k].title)
	return all


func _process(delta: float) -> void:
	position.y = _down()
	_opens = PackedFloat32Array()
	for source: StringName in _said:
		_opens.append(news.tell(source, _said[source].title, _news_delta(delta), details_held()))
	news.forget()
	super(delta)


func _down() -> float:
	return TOTAL_ROOM if details_held() else 0.0


func _longest() -> float:
	var long: float = 0.0
	for k: int in mini(_said.size(), _opens.size()):
		if _opens[k] > 0.0:
			long = maxf(long, Enamel.wide(shown()[k].title, _size_of(shown()[k])) + GAP + 10.0)
	return long


func frame() -> Rect2:
	if _said.is_empty():
		return Rect2()
	var long: float = _longest() + GEM + SETTING + 5.0
	return Rect2(size.x - RIGHT + GEM + SETTING + 5.0 - long - GEM - SETTING, TOP + _down() - 20.0, long + GEM + SETTING, (_said.size() - 1) * STEP + 40.0)


static func _size_of(message: HudMessage) -> int:
	return Enamel.fit(message.title, TEXT_SIZE, ROOM)


static func sizes(message: HudMessage) -> PackedInt32Array:
	var font_size: int = _size_of(message)
	return PackedInt32Array([font_size if Enamel.wide(message.title, font_size) <= ROOM + 1.0 else 0])


func _signature() -> String:
	var all: PackedStringArray = PackedStringArray([str(size.x)])
	for k: int in _said.size():
		var message: HudMessage = shown()[k]
		all.append("%s|%s|%s|%s|%.1f" % [message.title if _opens[k] > 0.0 else "", message.color.to_html(), snappedf(message.share, 0.02), message.symbol.is_valid(), _opens[k]])
	return "/".join(all)


func _spot(k: int) -> Vector2:
	return Vector2(size.x - RIGHT, TOP + k * STEP)


func _carve() -> void:
	var all: Array[HudMessage] = shown()
	for k: int in all.size():
		if not all[k].symbol.is_valid():
			_sheet.gem(_spot(k), GEM, Enamel.tinted(all[k].color), all[k].share if all[k].share >= 0.0 else 1.0, SETTING, true)


func _write() -> void:
	var all: Array[HudMessage] = shown()
	for k: int in mini(all.size(), _opens.size()):
		if all[k].symbol.is_valid():
			all[k].symbol.call(_ink, _spot(k), SYMBOL)
		if _opens[k] > 0.0:
			strip(_ink, _spot(k) + Vector2(-GAP, 9.0), all[k].title, _size_of(all[k]), Color(Enamel.CONFIG.paper, _opens[k]), 1.0)

class_name HudPrompt
extends HudPiece
## Sopra la squadra, al centro: un tasto alla volta, su una gemma, e cosa fa. Fra due vince quello che si
## può premere adesso (E), poi l'ultimo arrivato.

## Quanto sopra il fondo dello schermo sta il centro della gemma, senza righe sotto.
const UP: float = 320.0
const GEM: float = 27.0
const KEY_SIZE: int = 40
const LONG_KEY_SIZE: int = 30
const TEXT_SIZE: int = 38
const MORE_SIZE: int = 28
const MORE_STEP: float = 36.0
const WIDEST: float = 1000.0
const GAP: float = 18.0
const TURN: float = -0.012

var _said: Dictionary[StringName, HudMessage] = {}


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


func shown() -> HudMessage:
	var best: HudMessage = null
	for source: StringName in _said:
		var one: HudMessage = _said[source]
		if best == null or one.key == "E" or best.key != "E":
			best = one
	return best


static func sizes(message: HudMessage) -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for one: Array in [[message.title, _title_size(message), WIDEST - _cap(message)], [message.line, _more_size(message), WIDEST]]:
		all.append(one[1] if Enamel.wide(one[0], one[1]) <= one[2] + 1.0 else 0)
	return all


static func _title_size(message: HudMessage) -> int:
	return Enamel.fit(message.title, TEXT_SIZE, WIDEST - _cap(message))


static func _more_size(message: HudMessage) -> int:
	return Enamel.fit(message.line, MORE_SIZE, WIDEST)


static func _cap(message: HudMessage) -> float:
	return _gem_radius(message) * 2.0 + GAP if not message.key.is_empty() else 0.0


# Un tasto lungo ("1-3") vuole una gemma più grande e lettere più piccole.
static func _gem_radius(message: HudMessage) -> float:
	return maxf(GEM, Enamel.wide(message.key, _key_size(message)) * 0.92)


static func _key_size(message: HudMessage) -> int:
	return KEY_SIZE if message.key.length() == 1 else LONG_KEY_SIZE


func frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null:
		return Rect2()
	var long: float = _long(message)
	var middle: Vector2 = _middle(message)
	return Rect2(middle.x - long * 0.5 - 34.0, middle.y - 38.0, long + 68.0, 72.0 + (MORE_STEP if not message.line.is_empty() else 0.0))


static func _long(message: HudMessage) -> float:
	return maxf(Enamel.wide(message.title, _title_size(message)) + _cap(message), Enamel.wide(message.line, _more_size(message)))


func _middle(message: HudMessage) -> Vector2:
	return Vector2(size.x * 0.5, size.y - UP - (MORE_STEP if not message.line.is_empty() else 0.0))


func _signature() -> String:
	var message: HudMessage = shown()
	return "|".join([message.key, message.title, message.line, message.line_color.to_html(), size]) if message != null else ""


func _carve() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var half: float = _long(message) * 0.5
	var deep: float = 30.0 + (MORE_STEP if not message.line.is_empty() else 0.0)
	var place: Transform2D = Transform2D(TURN, _middle(message))
	_sheet.flat(place * PackedVector2Array([Vector2(-half - 22.0, -26), Vector2(half * 0.2, -34), Vector2(half + 34.0, -28), Vector2(half + 18.0, deep), Vector2(-half * 0.3, deep + 6.0), Vector2(-half - 34.0, deep - 2.0)]), Enamel.CONFIG.ink)
	if not message.key.is_empty():
		_sheet.gem(_gem_at(message), _gem_radius(message), Enamel.CONFIG.charge, 1.0, 8.0, true, Enamel.CONFIG.gold)


func _gem_at(message: HudMessage) -> Vector2:
	return _middle(message) + Vector2(-_title_wide(message) * 0.5 + _gem_radius(message), 0.0)


static func _title_wide(message: HudMessage) -> float:
	return Enamel.wide(message.title, _title_size(message)) + _cap(message)


func _write() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var middle: Vector2 = _middle(message)
	if not message.key.is_empty():
		Enamel.write(_ink, _gem_at(message) + Vector2(-1.0, _key_size(message) * 0.3), message.key, _key_size(message), colors.dark_ink, 0.5, 0.0, false)
	Enamel.write(_ink, middle + Vector2(-_title_wide(message) * 0.5 + _cap(message), 12.0), message.title, _title_size(message), colors.paper, 0.0, TURN)
	Enamel.write(_ink, middle + Vector2(0.0, 12.0 + MORE_STEP), message.line, _more_size(message), colors.bright, 0.5, TURN)

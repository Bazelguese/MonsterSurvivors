class_name HudPrompt
extends HudPiece
## Sopra le caselle dei mostri: un tasto alla volta e cosa fa. Fra due vince quello che si
## può premere adesso (E), poi l'ultimo arrivato.

## Quanto sopra il fondo dello schermo sta il centro della scritta.
const UP: float = 312.0
const CAP: float = 34.0
const TEXT_SIZE: int = 26
const MORE_SIZE: int = 21
const WIDEST: float = 1100.0
const GAP: float = 14.0
const NOT_NOW: Color = Color(0.85, 0.87, 0.9)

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


func sizes(message: HudMessage) -> PackedInt32Array:
	var small: Font = ElectricUi.small_font()
	return PackedInt32Array([ElectricUi.fit(small, message.title, TEXT_SIZE, WIDEST - 80.0, 0.6), ElectricUi.fit(small, message.line, MORE_SIZE, WIDEST, 0.6)])


func frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null:
		return Rect2()
	var fonts: PackedInt32Array = sizes(message)
	var long: float = maxf(wide(ElectricUi.small_font(), message.title, fonts[0]) + _cap(message), wide(ElectricUi.small_font(), message.line, fonts[1]))
	var top: float = size.y - UP - (52.0 if not message.line.is_empty() else 22.0)
	return Rect2((size.x - long) * 0.5 - 8.0, top, long + 16.0, size.y - UP + 22.0 - top)


func _cap(message: HudMessage) -> float:
	return key_width(message.key, CAP) + GAP if not message.key.is_empty() else 0.0


func _draw() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var fonts: PackedInt32Array = sizes(message)
	var middle: Vector2 = Vector2(size.x * 0.5, size.y - UP)
	if not message.line.is_empty():
		ink(self, ElectricUi.small_font(), middle + Vector2(0.0, 12.0), message.line, fonts[1], message.line_color, 0.5)
		middle.y -= 32.0
	var cap: float = _cap(message)
	var x: float = middle.x - (wide(ElectricUi.small_font(), message.title, fonts[0]) + cap) * 0.5
	if cap > 0.0:
		key_cap(self, Vector2(x + (cap - GAP) * 0.5, middle.y), message.key, CAP)
	ink(self, ElectricUi.small_font(), Vector2(x + cap, middle.y + 9.0), message.title, fonts[0], ElectricUi.style().white if cap > 0.0 else NOT_NOW)

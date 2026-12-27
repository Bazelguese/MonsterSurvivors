class_name HudConditions
extends HudPiece
## A sinistra, sotto il medaglione del domatore: le cose che durano (temporale, quarto della mappa, branco con te, chi sta
## tornando, ondata in corso), una targhetta ciascuna.

const FROM: Vector2 = Vector2(30.0, 352.0)
const TAG: Vector2 = Vector2(296.0, 36.0)
const STEP: float = 44.0
const SKEW: float = 6.0
const TEXT_SIZE: int = 21

var _said: Dictionary[StringName, HudMessage] = {}


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


func shown() -> Array[HudMessage]:
	var all: Array[HudMessage] = []
	all.assign(_said.values())
	return all


func frame() -> Rect2:
	if _said.is_empty():
		return Rect2()
	return Rect2(FROM, Vector2(TAG.x, (_said.size() - 1) * STEP + TAG.y)).grow_individual(SKEW, 0.0, SKEW, 0.0)


static func sizes(message: HudMessage) -> PackedInt32Array:
	return PackedInt32Array([ElectricUi.fit(ElectricUi.small_font(), message.title, TEXT_SIZE, TAG.x - 34.0 - (28.0 if _has_mark(message) else 0.0), 0.6)])


static func _has_mark(message: HudMessage) -> bool:
	return message.symbol.is_valid() or message.share >= 0.0


func _draw() -> void:
	var top: float = FROM.y
	for message: HudMessage in shown():
		var rect: Rect2 = Rect2(Vector2(FROM.x, top), TAG)
		var tint: Color = ElectricUi.vivid(message.color)
		plate(self, rect, tint, SKEW, 8.0)
		if message.danger:
			draw_colored_polygon(ElectricUi.shape(rect, SKEW), Color(1.0, 0.25, 0.1, 0.25 + 0.25 * sin(Time.get_ticks_msec() * 0.012)))
		var x: float = rect.position.x + 20.0
		if message.symbol.is_valid():
			message.symbol.call(self, Vector2(x + 10.0, top + 17.0), 24.0)
		elif message.share >= 0.0:
			draw_arc(Vector2(x + 10.0, top + 17.0), 9.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(message.share, 0.0, 1.0), 24, GOLD, 5.0, true)
		if _has_mark(message):
			x += 28.0
		ink(self, ElectricUi.small_font(), Vector2(x, top + 25.0), message.title, sizes(message)[0], ElectricUi.style().white)
		top += STEP

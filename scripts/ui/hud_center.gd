class_name HudCenter
extends HudPiece
## In alto al centro: una cosa sola, la più urgente fra quelle che hanno qualcosa da dire
## (HudMessage.Rank). Nome, numero e barra, o tacche; sotto, una riga o due. Quando la più
## urgente finisce torna quella sotto.

const TOP: float = 20.0
## Quanto il suo centro sta a destra di quello dello schermo: a sinistra c'è il domatore.
const ASIDE: float = 160.0
const PLATE: Vector2 = Vector2(680.0, 84.0)
## Con le tacche al posto della barra: più bassa, e larga quanto serve.
const NOTCH_PLATE: Vector2 = Vector2(620.0, 66.0)
const NOTCH: Vector2 = Vector2(26.0, 24.0)
const NOTCH_GAP: float = 6.0
const SKEW: float = 18.0
const PAD: float = 46.0
const ROW_TALL: float = 38.0
const ROW_GAP: float = 6.0
const ROW_WIDEST: float = 900.0
const TITLE_SIZE: int = 40
const VALUE_SIZE: int = 50
const LABEL_SIZE: int = 20
const ROW_SIZE: int = 23
const COME_SECONDS: float = 0.18
const PULSE_SECONDS: float = 0.2

var _said: Dictionary[StringName, HudMessage] = {}
var _source: StringName = &""
var _value: String = ""
var _come: float = 0.0
var _pulse: float = 0.0


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


## Quello che si legge adesso (null = niente).
func shown() -> HudMessage:
	return _said.get(_top(), null)


## Le righe sotto: le sue, o la prima e quello che resta da sapere di chi sta dietro (dentro
## una roccaforte, quanti nemici mancano anche mentre al centro c'è un evento o un élite).
func rows(message: HudMessage) -> PackedStringArray:
	var brief: String = ""
	if message == shown() and message.rank < HudMessage.Rank.GIANT:
		for source: StringName in _said:
			if _said[source] != message and not _said[source].brief.is_empty():
				brief = _said[source].brief
	if brief.is_empty():
		return message.rows()
	var all: PackedStringArray = message.rows().slice(0, 1)
	all.append(brief)
	return all


func _top() -> StringName:
	var best: StringName = &""
	for source: StringName in _said:
		if best == &"" or _said[source].rank > _said[best].rank:
			best = source
	return best


func _process(delta: float) -> void:
	super(delta)
	_come = minf(_come + delta / COME_SECONDS, 1.0)
	_pulse = maxf(_pulse - delta / PULSE_SECONDS, 0.0)
	var top: StringName = _top()
	var value: String = _said[top].value if _said.has(top) else ""
	if top != _source:
		_come = 0.0
	elif value != _value:
		_pulse = 1.0
	_source = top
	_value = value


func frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null:
		return Rect2()
	var whole: Rect2 = _plate_of(message).grow_individual(SKEW, 0.0, SKEW, 0.0)
	for k: int in rows(message).size():
		whole = whole.merge(_row_rect(message, k))
	return whole


## Le grandezze delle scritte di un messaggio: titolo, poi le righe. Per le prove.
func sizes(message: HudMessage) -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array([_title_size(message)])
	for text: String in rows(message):
		all.append(_row_size(text))
	return all


func _plate_of(message: HudMessage) -> Rect2:
	var area: Vector2 = PLATE
	if message.notches > 0:
		area = Vector2(maxf(NOTCH_PLATE.x, wide(ElectricUi.title_font(), message.title, TITLE_SIZE) + _notches_wide(message) + PAD * 2.0 + 24.0), NOTCH_PLATE.y)
	return Rect2(Vector2((size.x - area.x) * 0.5 + ASIDE, TOP), area)


func _notches_wide(message: HudMessage) -> float:
	return message.notches * (NOTCH.x + NOTCH_GAP) - NOTCH_GAP


func _row_size(text: String) -> int:
	return ElectricUi.fit(ElectricUi.small_font(), text, ROW_SIZE, ROW_WIDEST - 50.0, 0.6)


func _row_rect(message: HudMessage, k: int) -> Rect2:
	var text: String = rows(message)[k]
	var long: float = wide(ElectricUi.small_font(), text, _row_size(text)) + 50.0
	return Rect2((size.x - long) * 0.5 + ASIDE, _plate_of(message).end.y + 8.0 + k * (ROW_TALL + ROW_GAP), long, ROW_TALL)


# Quanto posto resta al titolo, tolti numero, etichetta e simbolo.
func _title_size(message: HudMessage) -> int:
	var room: float = _plate_of(message).size.x - PAD * 2.0 - (44.0 if message.symbol.is_valid() else 0.0)
	if message.notches > 0:
		room -= _notches_wide(message) + 20.0
	else:
		room -= wide(ElectricUi.title_font(), message.value, VALUE_SIZE) + wide(ElectricUi.small_font(), message.label, LABEL_SIZE) + 34.0
	return ElectricUi.fit(ElectricUi.title_font(), message.title, TITLE_SIZE, room, 0.6)


func _draw() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var white: Color = ElectricUi.style().white
	var rect: Rect2 = _plate_of(message)
	draw_set_transform(Vector2(0.0, -14.0 * (1.0 - _come)))
	var tint: Color = ElectricUi.vivid(message.color)
	plate(self, rect, tint, SKEW, 12.0, 0.4 + 0.6 * _come)
	var base: float = rect.position.y + (44.0 if message.notches == 0 else 46.0)
	ink(self, ElectricUi.title_font(), Vector2(rect.position.x + PAD, base), message.title, _title_size(message), white)
	if message.notches > 0:
		_draw_notches(message, Vector2(rect.end.x - PAD - _notches_wide(message), rect.position.y + 20.0))
	else:
		var x: float = rect.end.x - 26.0
		x -= ink(self, ElectricUi.title_font(), Vector2(x, base + 3.0), message.value, VALUE_SIZE + roundi(8.0 * _pulse), tint.lightened(0.35), 1.0) + 14.0
		x -= ink(self, ElectricUi.small_font(), Vector2(x, base - 6.0), message.label, LABEL_SIZE, white.darkened(0.15), 1.0) + 24.0
		if message.symbol.is_valid():
			message.symbol.call(self, Vector2(x - 6.0, base - 14.0), 32.0)
		if message.share >= 0.0:
			_draw_bar(message, Rect2(rect.position + Vector2(PAD - 8.0, 60.0), Vector2(rect.size.x - PAD - 26.0, 9.0)), tint)
	for k: int in rows(message).size():
		var row: Rect2 = _row_rect(message, k)
		draw_colored_polygon(ElectricUi.shape(row, 7.0), Color(BACK, 0.85))
		ElectricUi.letters(self, ElectricUi.small_font(), row.get_center() + Vector2(0.0, 8.0), rows(message)[k], _row_size(rows(message)[k]), message.line_color, 0.6, 0.5)
	draw_set_transform(Vector2.ZERO)


func _draw_bar(message: HudMessage, bar: Rect2, tint: Color) -> void:
	draw_rect(bar, Color(1.0, 1.0, 1.0, 0.16))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(message.share, 0.0, 1.0), bar.size.y)), tint)
	if message.mark >= 0.0:
		draw_rect(Rect2(bar.position.x + bar.size.x * minf(message.mark, 1.0) - 2.0, bar.position.y - 5.0, 4.0, bar.size.y + 10.0), ElectricUi.style().white)


func _draw_notches(message: HudMessage, from: Vector2) -> void:
	for k: int in message.notches:
		var box: Rect2 = Rect2(from + Vector2(k * (NOTCH.x + NOTCH_GAP), 0.0), NOTCH)
		draw_colored_polygon(ElectricUi.shape(box, 5.0), GOLD if k < message.lit else EMPTY)
	if message.half >= 0:
		draw_rect(Rect2(from.x + message.half * (NOTCH.x + NOTCH_GAP) - NOTCH_GAP * 0.5 - 2.0, from.y - 6.0, 4.0, NOTCH.y + 12.0), message.half_color)

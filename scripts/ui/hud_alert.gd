class_name HudAlert
extends HudPiece
## A sinistra, sotto il medaglione: il pericolo, su una lastra gialla. Il nome grande, e sotto cosa fare.
## Sta lì perché non copra mai il punto da cui scappare. Uno solo: l'ultimo arrivato. Se il messaggio dice
## quanto manca (share), la lastra si svuota.

const AT: Vector2 = Vector2(34.0, 404.0)
const TURN: float = -0.05
const TITLE_SIZE: int = 92
const LINE_SIZE: int = 40
const ROOM: float = 560.0
const LINE_STEP: float = 40.0
const COME_SECONDS: float = 0.14
const SLIDE: float = 340.0
## Batte: un colpetto di lato, tante volte al secondo.
const BEATS: float = 2.4
const BEAT: float = 9.0

var _said: Dictionary[StringName, HudMessage] = {}
var _come: float = 0.0
var _beat: float = 0.0


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


func shown() -> HudMessage:
	return _said.values()[-1] if not _said.is_empty() else null


func clear() -> void:
	_said.clear()


func _process(delta: float) -> void:
	_come = minf(_come + delta / COME_SECONDS, 1.0) if shown() != null else 0.0
	_beat = fposmod(_beat + delta * BEATS, 1.0) if shown() != null else 0.0
	position.x = -SLIDE * pow(1.0 - _come, 2.0) + BEAT * pow(1.0 - _beat, 3.0)
	super(delta)


static func sizes(message: HudMessage) -> PackedInt32Array:
	var title: int = Enamel.fit(message.title, TITLE_SIZE, ROOM)
	var all: PackedInt32Array = PackedInt32Array([title if Enamel.wide(message.title, title) <= ROOM + 1.0 else 0])
	for text: String in _rows(message):
		all.append(LINE_SIZE if Enamel.wide(text, LINE_SIZE) <= ROOM + 1.0 else 0)
	return all


static func _rows(message: HudMessage) -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for text: String in message.rows():
		all.append_array(Enamel.wrapped(text, LINE_SIZE, ROOM))
	return all


static func _width(message: HudMessage) -> float:
	var long: float = Enamel.wide(message.title, Enamel.fit(message.title, TITLE_SIZE, ROOM))
	for text: String in _rows(message):
		long = maxf(long, Enamel.wide(text, LINE_SIZE))
	return long + 90.0


func frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null:
		return Rect2()
	var long: float = _width(message)
	return Rect2(0.0, AT.y - 122.0 + TURN * long, AT.x + long + 54.0, 200.0 - TURN * long + (_rows(message).size() - 1) * LINE_STEP)


func _signature() -> String:
	var message: HudMessage = shown()
	return "|".join([message.title, "/".join(message.rows()), snappedf(message.share, 0.005)]) if message != null else ""


func _carve() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var long: float = _width(message)
	var deep: float = 28.0 + _rows(message).size() * LINE_STEP
	var place: Transform2D = Transform2D(TURN, AT)
	_sheet.flat(place * PackedVector2Array([Vector2(-60, -100), Vector2(long * 0.4, -120), Vector2(long + 54.0, -104), Vector2(long + 20.0, -20), Vector2(long - 20.0, deep), Vector2(-60, deep + 6.0)]), Enamel.CONFIG.ink)
	var share: float = message.share if message.share >= 0.0 else 1.0
	_sheet.plate(place * PackedVector2Array([Vector2(-60, -84), Vector2(long + 24.0, -84), Vector2(long - 8.0, 14), Vector2(-60, 14)]), Enamel.CONFIG.charge, 15.0,
			place * Vector2(-50.0, -84.0), place * Vector2(long, -84.0), 98.0, EnamelSheet.FULL if share >= 1.0 else share, 0.0, Enamel.CONFIG.gold, Enamel.dimmed(Enamel.CONFIG.charge))


func _write() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var title: int = Enamel.fit(message.title, TITLE_SIZE, ROOM)
	var place: Transform2D = Transform2D(TURN, AT)
	Enamel.write(_ink, place * Vector2(16.0, -34.0 + title * 0.28), message.title, title, Enamel.CONFIG.dark_ink, 0.0, TURN, false)
	var rows: PackedStringArray = _rows(message)
	for k: int in rows.size():
		Enamel.write(_ink, place * Vector2(22.0, 52.0 + k * LINE_STEP), rows[k], LINE_SIZE, Enamel.CONFIG.paper, 0.0, TURN)

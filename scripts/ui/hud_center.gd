class_name HudCenter
extends HudPiece
## In alto al centro: una cosa sola, la più urgente fra quelle che hanno qualcosa da dire
## (HudMessage.Rank). La sua iniziale su una tessera d'osso, il nome, il numero e sotto la lama che si
## riempie; poi una riga o due. Le tacche del gigante e i colpi di una vena sono un numero ("4/10") e la
## stessa lama, coi segni di dove finisce ogni tacca. Quando la più urgente finisce torna quella sotto.

## Dove comincia su uno schermo largo 1920 (il medaglione finisce poco prima), e quanto può essere larga:
## poi c'è l'orologio.
const LEFT: float = 818.0
const TOP: float = 20.0
const SCREEN: float = 1920.0
const NARROWEST: float = 470.0
const WIDEST: float = 648.0
const TURN: float = -0.02
const TILE_TURN: float = -0.09
const TITLE_SIZE: int = 72
const VALUE_SIZE: int = 80
const LABEL_SIZE: int = 30
const LINE_SIZE: int = 32
const ROW_SIZE: int = 28
const ROW_STEP: float = 33.0
const ROW_LEFT: float = 40.0
const ROW_TOP: float = 154.0
const ROW_ROOM: float = 440.0
const SYMBOL: float = 30.0
const GAP: float = 26.0
const BASE: float = 64.0
const BLADE_AT: Vector2 = Vector2(8.0, 80.0)
const BLADE_TALL: float = 40.0
const BONE: PackedColorArray = [Color(0.2, 0.17, 0.14), Color(0.52, 0.46, 0.37), Color(0.79, 0.73, 0.62), Color(0.91, 0.87, 0.77), Color(1.0, 0.98, 0.94)]
const COME_SECONDS: float = 0.18
const PULSE_SECONDS: float = 0.2
const PULSE: float = 10.0

static var _bone: EnamelTones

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
	_come = minf(_come + delta / COME_SECONDS, 1.0)
	_pulse = maxf(_pulse - delta / PULSE_SECONDS, 0.0)
	var top: StringName = _top()
	var value: String = value_of(_said[top]) if _said.has(top) else ""
	if top != _source:
		_come = 0.0
	elif value != _value:
		_pulse = 1.0
	_source = top
	_value = value
	position.y = -18.0 * (1.0 - _come)
	modulate.a = 0.3 + 0.7 * _come
	super(delta)


## Il numero grande: il suo, o le tacche.
static func value_of(message: HudMessage) -> String:
	return "%d/%d" % [message.lit, message.notches] if message.notches > 0 else message.value


static func share_of(message: HudMessage) -> float:
	return float(message.lit) / message.notches if message.notches > 0 else message.share


## Il riquadro di nome, numero e lama, senza le righe.
func plate_frame() -> Rect2:
	var message: HudMessage = shown()
	return Rect2(_from() + Vector2(-26.0, -TOP), Vector2(_width(message) + 66.0, 126.0 + TOP)) if message != null else Rect2()


## Il riquadro delle righe sotto (vuoto = nessuna).
func rows_frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null or rows(message).is_empty():
		return Rect2()
	var lines: Array[PackedStringArray] = _lines(message)
	var long: float = 0.0
	var count: int = 0
	for k: int in lines.size():
		count += lines[k].size()
		for text: String in lines[k]:
			long = maxf(long, Enamel.wide(text, _row_size(k)))
	return Rect2(_from() + Vector2(ROW_LEFT - 14.0, ROW_TOP - 30.0), Vector2(long + 34.0 + _symbol_room(message), count * ROW_STEP + 8.0))


func frame() -> Rect2:
	return plate_frame().merge(rows_frame()) if rows_frame().has_area() else plate_frame()


## Le grandezze delle scritte di un messaggio: titolo, poi le righe. Per le prove (0 = non ci sta).
func sizes(message: HudMessage) -> PackedInt32Array:
	var title: int = _title_size(message)
	var fits: bool = _needed(message, title) <= WIDEST + 1.0
	var all: PackedInt32Array = PackedInt32Array([title if fits else 0])
	var lines: Array[PackedStringArray] = _lines(message)
	for k: int in lines.size():
		for text: String in lines[k]:
			all.append(_row_size(k) if Enamel.wide(text, _row_size(k)) <= ROW_ROOM + 1.0 else 0)
	return all


func _from() -> Vector2:
	return Vector2(LEFT + maxf(size.x - SCREEN, 0.0) * 0.5, TOP)


func _title_size(message: HudMessage) -> int:
	var font_size: int = TITLE_SIZE
	while font_size > SMALLEST and _needed(message, font_size) > WIDEST:
		font_size -= 2
	return font_size


# Quanto è largo un messaggio col titolo di quella grandezza.
func _needed(message: HudMessage, title_size: int) -> float:
	var long: float = Enamel.wide(message.title, title_size) + 14.0
	var value: String = value_of(message)
	if not value.is_empty():
		long += GAP + Enamel.wide(value, VALUE_SIZE) + 6.0
	if not message.label.is_empty():
		long += Enamel.wide(message.label, LABEL_SIZE) + 14.0
	return long


func _width(message: HudMessage) -> float:
	return clampf(_needed(message, _title_size(message)), NARROWEST if share_of(message) >= 0.0 else 0.0, WIDEST)


func _row_size(k: int) -> int:
	return LINE_SIZE if k == 0 else ROW_SIZE


func _symbol_room(message: HudMessage) -> float:
	return SYMBOL + 12.0 if message.symbol.is_valid() else 0.0


# Le righe, ognuna già a capo.
func _lines(message: HudMessage) -> Array[PackedStringArray]:
	var all: Array[PackedStringArray] = []
	var texts: PackedStringArray = rows(message)
	for k: int in texts.size():
		all.append(Enamel.wrapped(texts[k], _row_size(k), ROW_ROOM - (_symbol_room(message) if k == 0 else 0.0)))
	return all


func _signature() -> String:
	var message: HudMessage = shown()
	if message == null:
		return ""
	return "|".join([message.title, value_of(message), message.label, snappedf(share_of(message), 0.004), snappedf(message.mark, 0.01), message.half,
			message.half_color.to_html(), message.color.to_html(), message.symbol.get_method() if message.symbol.is_valid() else "", message.symbol.get_object_id(), "/".join(rows(message)), ceili(_pulse * 5.0), size.x])


func _carve() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _from()
	var long: float = _width(message)
	var share: float = share_of(message)
	var deep: float = 126.0 if share >= 0.0 else 88.0
	_sheet.flat(Transform2D(0.0, at) * PackedVector2Array([Vector2(-26, -30), Vector2(long + 44, -30), Vector2(long + 34, 14), Vector2(long + 6, deep - 14.0), Vector2(long * 0.6, deep - 8.0), Vector2(10, deep), Vector2(-20, 60)]), colors.ink)
	if share >= 0.0:
		var blade: PackedVector2Array = Enamel.blade(at + BLADE_AT, Vector2(long, BLADE_TALL), TURN, 32.0, 6.0)
		var from: Vector2 = at + BLADE_AT + Vector2(14.0, 1.0)
		var to: Vector2 = at + BLADE_AT + Vector2(long - 28.0, 1.0 + TURN * long)
		_sheet.plate(blade, Enamel.tinted(message.color), 11.0, from, to, BLADE_TALL - 6.0, EnamelSheet.FULL if share >= 1.0 else share)
		if message.half >= 0:
			_tick(from, to, float(message.half) / message.notches, 8.0, message.half_color)
		elif message.mark >= 0.0:
			_tick(from, to, message.mark, 8.0, colors.paper)
	var title: int = _title_size(message)
	var wide_first: float = Enamel.wide(message.title.left(1), title)
	var tall: float = title * 1.16
	var tile: PackedVector2Array = PackedVector2Array([Vector2(-10, 74.0 - tall), Vector2(wide_first + 7.0, 70.0 - tall), Vector2(wide_first + 9.0, 80), Vector2(-13, 84)])
	_sheet.plate(Transform2D(0.0, at) * Enamel.turned(tile, Vector2(20, 40), TILE_TURN), bone(), 9.0, at + Vector2(0.0, 40.0), at + Vector2(80.0, 40.0), tall, EnamelSheet.FULL, 0.0, bone())


# Un segno bianco che attraversa la lama.
func _tick(from: Vector2, to: Vector2, share: float, wide: float, color: Color) -> void:
	var spot: Vector2 = from.lerp(to, clampf(share, 0.0, 1.0))
	var half: Vector2 = Vector2(wide * 0.5, 0.0)
	_sheet.flat(PackedVector2Array([spot + Vector2(3.0, -7.0) - half * 1.7, spot + Vector2(3.0, -7.0) + half * 1.7, spot + Vector2(-3.0, 45.0) + half * 1.7, spot + Vector2(-3.0, 45.0) - half * 1.7]), Enamel.CONFIG.ink)
	_sheet.flat(PackedVector2Array([spot + Vector2(3.0, -4.0) - half, spot + Vector2(3.0, -4.0) + half, spot + Vector2(-3.0, 42.0) + half, spot + Vector2(-3.0, 42.0) - half]), color)


## La tessera d'osso delle iniziali.
static func bone() -> EnamelTones:
	if _bone == null:
		_bone = EnamelTones.of(BONE)
	return _bone


func _write() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _from()
	var long: float = _width(message)
	var title: int = _title_size(message)
	var first: String = message.title.left(1)
	Enamel.write(_ink, at + Vector2(-2.0, BASE + 2.0), first, title, colors.dark_ink, 0.0, TURN, false)
	Enamel.write(_ink, at + Vector2(Enamel.wide(first, title) + 7.0, BASE), message.title.substr(1), title, colors.paper, 0.0, TURN)
	var value: String = value_of(message)
	var end: Vector2 = at + Vector2(long - 4.0, BASE - 2.0 + TURN * long)
	if not value.is_empty():
		Enamel.write(_ink, end, value, VALUE_SIZE + roundi(PULSE * _pulse), _value_color(message), 1.0, TURN)
		end.x -= Enamel.wide(value, VALUE_SIZE) + 14.0
	Enamel.write(_ink, end, message.label, LABEL_SIZE, colors.paper, 1.0, TURN)
	var spot: Vector2 = at + Vector2(ROW_LEFT, ROW_TOP - (0.0 if share_of(message) >= 0.0 else 36.0))
	var lines: Array[PackedStringArray] = _lines(message)
	for k: int in lines.size():
		var room: float = _symbol_room(message) if k == 0 else 0.0
		if room > 0.0:
			message.symbol.call(_ink, spot + Vector2(SYMBOL * 0.5, -10.0), SYMBOL)
		for text: String in lines[k]:
			strip(_ink, spot + Vector2(room, 0.0), text, _row_size(k), colors.bright if k == 0 else colors.paper, 0.0)
			spot.y += ROW_STEP


func _value_color(message: HudMessage) -> Color:
	if message.rank == HudMessage.Rank.PLACE:
		return Enamel.CONFIG.danger
	return Enamel.tinted(message.color).tones[3] if message.rank >= HudMessage.Rank.FOE and message.rank != HudMessage.Rank.EVENT else Enamel.CONFIG.bright

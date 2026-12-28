class_name HudCenter
extends HudPiece
## In alto al centro: una cosa sola, la più urgente fra quelle che hanno qualcosa da dire
## (HudMessage.Rank). Il nome, il numero e sotto un filo che si riempie, senza fondo (dal passo S2b lo
## schermo "respira"); le righe e cosa conta il numero si leggono all'arrivo e con Tab, poi si ritirano. Le
## tacche del gigante e i colpi di una vena sono un numero ("4/10") e lo stesso filo, col segno di dove
## finisce la tacca che conta. Quando la più urgente finisce torna quella sotto.

const TOP: float = 18.0
const NARROWEST: float = 260.0
const WIDEST: float = 700.0
const TURN: float = -0.012
const TITLE_SIZE: int = 44
const VALUE_SIZE: int = 54
const LABEL_SIZE: int = 28
const LINE_SIZE: int = 30
const ROW_SIZE: int = 26
const ROW_STEP: float = 36.0
const ROW_TOP: float = 106.0
const ROW_ROOM: float = 560.0
const SYMBOL: float = 28.0
const GAP: float = 24.0
## Dove poggiano nome e numero, e il filo sotto.
const BASE: float = 38.0
const THREAD_DOWN: float = 52.0
const THREAD: float = 9.0
const COME_SECONDS: float = 0.18
const PULSE_SECONDS: float = 0.2
const PULSE: float = 10.0

var _said: Dictionary[StringName, HudMessage] = {}
var _source: StringName = &""
var _value: String = ""
var _come: float = 0.0
var _pulse: float = 0.0
# Quanto è aperta ogni riga, 0-1.
var _opens: PackedFloat32Array = PackedFloat32Array()


func put(source: StringName, message: HudMessage) -> void:
	if message == null:
		_said.erase(source)
	else:
		_said[source] = message


## Quello che si legge adesso (null = niente).
func shown() -> HudMessage:
	return _said.get(_top(), null)


## Tutte le righe sotto (quali si leggono adesso lo dice open_rows): le sue, o la prima e quello che resta da sapere di chi sta dietro (dentro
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


## Le righe che si leggono adesso.
func open_rows() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	var message: HudMessage = shown()
	var texts: PackedStringArray = rows(message) if message != null else PackedStringArray()
	for k: int in mini(texts.size(), _opens.size()):
		if _opens[k] > 0.0:
			all.append(texts[k])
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
	_opens = PackedFloat32Array()
	if _said.has(top):
		var texts: PackedStringArray = rows(_said[top])
		# Chi sta dietro si annuncia una volta: i suoi numeri cambiano di continuo.
		for k: int in range(mini(_said[top].rows().size(), 1), texts.size()):
			if _is_brief(texts[k]):
				texts[k] = "brief"
		_opens = news.tell_rows(top, texts, _news_delta(delta), details_held())
	news.forget()
	super(delta)


func _is_brief(text: String) -> bool:
	return _said.values().any(func(one: HudMessage) -> bool: return one.brief == text)


## Il numero grande: il suo, o le tacche.
static func value_of(message: HudMessage) -> String:
	return "%d/%d" % [message.lit, message.notches] if message.notches > 0 else message.value


static func share_of(message: HudMessage) -> float:
	return float(message.lit) / message.notches if message.notches > 0 else message.share


## Il riquadro di nome, numero e filo, senza le righe.
func plate_frame() -> Rect2:
	var message: HudMessage = shown()
	if message == null:
		return Rect2()
	var long: float = _width(message)
	var label: float = Enamel.wide(message.label, LABEL_SIZE) + 14.0 if _label_open() > 0.0 and not message.label.is_empty() else 0.0
	return Rect2(_from(message) - Vector2(8.0, TOP), Vector2(long + 16.0 + label, TOP + THREAD_DOWN + THREAD + 6.0))


## Il riquadro delle righe che si leggono adesso (vuoto = nessuna).
func rows_frame() -> Rect2:
	var message: HudMessage = shown()
	if open_rows().is_empty():
		return Rect2()
	var lines: Array[PackedStringArray] = _lines(message)
	var long: float = 0.0
	var deep: float = 0.0
	for k: int in mini(lines.size(), _opens.size()):
		if _opens[k] > 0.0:
			deep += lines[k].size() * ROW_STEP * _opens[k]
			for text: String in lines[k]:
				long = maxf(long, Enamel.wide(text, _row_size(k)) + _symbol_room(message))
	return Rect2(size.x * 0.5 - long * 0.5 - 16.0, ROW_TOP - 28.0, long + 32.0, deep + 4.0)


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


# Dove comincia: sta in mezzo allo schermo.
func _from(message: HudMessage) -> Vector2:
	return Vector2(size.x * 0.5 - _width(message) * 0.5, TOP)


# Cosa conta il numero ("nemici") si legge insieme alla prima riga.
func _label_open() -> float:
	return _opens[0] if not _opens.is_empty() else 1.0


func _title_size(message: HudMessage) -> int:
	var font_size: int = TITLE_SIZE
	while font_size > SMALLEST and _needed(message, font_size) > WIDEST:
		font_size -= 2
	return font_size


# Quanto è largo un messaggio col titolo di quella grandezza.
func _needed(message: HudMessage, title_size: int) -> float:
	var long: float = Enamel.wide(message.title, title_size)
	var value: String = value_of(message)
	return long if value.is_empty() else long + GAP + Enamel.wide(value, VALUE_SIZE)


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
			message.half_color.to_html(), message.color.to_html(), message.symbol.get_method() if message.symbol.is_valid() else "", message.symbol.get_object_id(), "/".join(open_rows()), ",".join(Array(_opens).map(func(one: float) -> String: return "%.1f" % one)), ceili(_pulse * 5.0), size.x])


func _carve() -> void:
	var message: HudMessage = shown()
	if message == null or share_of(message) < 0.0:
		return
	var long: float = _width(message)
	var at: Vector2 = _from(message) + Vector2(0.0, THREAD_DOWN)
	_sheet.thread(at, Vector2(long, THREAD), Enamel.tinted(message.color), share_of(message), 0.0, TURN)
	if message.half >= 0:
		_tick(at, long, float(message.half) / message.notches, message.half_color)
	elif message.mark >= 0.0:
		_tick(at, long, message.mark, Enamel.CONFIG.paper)


# Un segno che attraversa il filo.
func _tick(at: Vector2, long: float, share: float, color: Color) -> void:
	var spot: Vector2 = at + Vector2(long * clampf(share, 0.0, 1.0), 0.0).rotated(TURN)
	_sheet.flat(PackedVector2Array([spot + Vector2(-4.0, -9.0), spot + Vector2(10.0, -9.0), spot + Vector2(5.0, 18.0), spot + Vector2(-9.0, 18.0)]), Enamel.CONFIG.shadow)
	_sheet.flat(PackedVector2Array([spot + Vector2(0.0, -6.0), spot + Vector2(6.0, -6.0), spot + Vector2(2.0, 15.0), spot + Vector2(-4.0, 15.0)]), color)


func _write() -> void:
	var message: HudMessage = shown()
	if message == null:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var at: Vector2 = _from(message) + Vector2(0.0, BASE)
	var long: float = _width(message)
	var value: String = value_of(message)
	var title: int = _title_size(message)
	var spare: float = maxf(long - _needed(message, title), 0.0) * 0.5
	Enamel.write(_ink, at + Vector2(spare, spare * TURN), message.title, title, colors.paper, 0.0, TURN)
	var end: Vector2 = at + Vector2(long - spare, 2.0 + TURN * long)
	Enamel.write(_ink, end, value, VALUE_SIZE + roundi(PULSE * _pulse), _value_color(message), 1.0, TURN)
	Enamel.write(_ink, end + Vector2(12.0, 0.0), message.label, LABEL_SIZE, Color(colors.paper, _label_open()), 0.0, TURN)
	var y: float = ROW_TOP
	var lines: Array[PackedStringArray] = _lines(message)
	for k: int in mini(lines.size(), _opens.size()):
		if _opens[k] <= 0.0:
			continue
		var room: float = _symbol_room(message) if k == 0 else 0.0
		for n: int in lines[k].size():
			var text: String = lines[k][n]
			var spot: Vector2 = Vector2(size.x * 0.5 + room * 0.5, y + n * ROW_STEP)
			strip(_ink, spot, text, _row_size(k), Color(colors.bright if k == 0 else colors.paper, _opens[k]))
			if room > 0.0 and n == 0 and _opens[k] >= 1.0:
				message.symbol.call(_ink, spot + Vector2(-Enamel.wide(text, _row_size(k)) * 0.5 - SYMBOL * 0.5 - 14.0, -9.0), SYMBOL)
		y += lines[k].size() * ROW_STEP * _opens[k]


func _value_color(message: HudMessage) -> Color:
	if message.rank == HudMessage.Rank.PLACE:
		return Enamel.CONFIG.danger
	return Enamel.tinted(message.color).tones[3] if message.rank >= HudMessage.Rank.FOE and message.rank != HudMessage.Rank.EVENT else Enamel.CONFIG.bright

class_name HudNotices
extends HudPiece
## Sotto l'orologio: gli avvisi, al massimo due insieme. Quelli senza nome stanno in fila e
## restano qualche secondo; quelli con un nome (un conto alla rovescia, cosa fare adesso)
## restano finché chi li ha mandati non li toglie. Un pericolo sta davanti a tutti. Se c'è
## qualcuno in fila ha sempre il suo posto, anche con due conti alla rovescia aperti.
## Il tempo passa solo con run, che l'Hud chiama quando gli avvisi si vedono.

const TOP: float = 92.0
const CARD: Vector2 = Vector2(420.0, 78.0)
const RIGHT: float = 22.0
const SKEW: float = 10.0
const GAP: float = 12.0
const MORE_TALL: float = 27.0
const MOST: int = 2
const TITLE_SIZE: int = 31
const ROW_SIZE: int = 21
const SECONDS_ROOM: float = 78.0
const SYMBOL_ROOM: float = 40.0
const TEXT_LEFT: float = 26.0
const TEXT_RIGHT: float = 22.0
const ROW_ROOM: float = CARD.x - TEXT_LEFT - TEXT_RIGHT
## Una risposta a un tasto non aspetta: quello che si sta leggendo le lascia il posto.
const HURRY_SECONDS: float = 0.8
const FADE_SECONDS: float = 0.25
const SLIDE: float = 46.0
## Il nome che prende quello di turno nella fila.
const TURN: StringName = &"_turn"
const MOST_KNOWN: int = 100

static var _known: Dictionary[String, PackedStringArray] = {}

var _held: Dictionary[StringName, HudMessage] = {}
var _queue: Array[HudMessage] = []
var _now: HudMessage
var _elapsed: float = 0.0
var _hurry: bool = false
## Con la mappa grande aperta il gioco va avanti: gli avvisi aspettano, i pericoli no.
var only_dangers: bool = false
# Dove sta ogni avviso e da quanto c'è, per farlo entrare e scivolare.
var _tops: Dictionary[StringName, float] = {}
var _ages: Dictionary[StringName, float] = {}


func put(source: StringName, message: HudMessage) -> void:
	if source != &"":
		if message == null:
			_held.erase(source)
		else:
			_held[source] = message
		return
	if message == null:  # cambia tutto (si scende dal gigante): la fila non serve più
		_queue.clear()
		_now = null
		_hurry = false
		return
	if _now != null and _same(_now, message):
		_elapsed = 0.0  # lo stesso avviso di nuovo: resta quello
		return
	if _queue.any(_same.bind(message)):
		return
	if message.urgent and _now != null and _now.urgent:
		_now = message  # una risposta nuova prende il posto di quella di prima
		_elapsed = 0.0
	elif message.first:
		_queue.push_front(message)
	elif message.urgent:
		_queue.push_front(message)
		_hurry = true
	else:
		_queue.append(message)
	if _now == null:
		_next()


## Gli avvisi che si leggono adesso, dall'alto.
func shown() -> Array[HudMessage]:
	var all: Array[HudMessage] = []
	for who: StringName in _names():
		all.append(_message(who))
	return all


## Quanti aspettano il loro turno.
func waiting() -> int:
	return _queue.size()


## Per le prove: cosa dicono quelli in fila.
func waiting_titles() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for message: HudMessage in _queue:
		all.append(message.title)
	return all


func clear() -> void:
	_held.clear()
	_queue.clear()
	_now = null
	_hurry = false


## Passa il tempo di quello di turno, se si vede.
func run(delta: float) -> void:
	if _now == null or not _names().has(TURN):
		return
	_elapsed += delta
	if _elapsed >= _limit():
		_next()


func _limit() -> float:
	if _hurry and not _now.urgent:
		return HURRY_SECONDS
	if _queue.size() >= CONFIG.long_queue:
		return CONFIG.rush_seconds
	return CONFIG.notice_seconds if _queue.is_empty() else CONFIG.busy_seconds


func _next() -> void:
	_now = _queue.pop_front() if not _queue.is_empty() else null
	_elapsed = 0.0
	_ages.erase(TURN)
	if _now != null and _now.urgent:
		_hurry = false


static func _same(one: HudMessage, other: HudMessage) -> bool:
	return one.title == other.title and one.line == other.line


func _message(who: StringName) -> HudMessage:
	return _now if who == TURN else _held[who]


# Chi si vede: i pericoli, poi quello di turno, poi gli ultimi arrivati fra quelli che restano.
func _names() -> Array[StringName]:
	var names: Array[StringName] = []
	var calm: Array[StringName] = []
	for who: StringName in _held:
		if _held[who].danger:
			names.append(who)
		else:
			calm.push_front(who)
	if only_dangers:
		return names.slice(0, MOST)
	if _now != null:
		names.append(TURN)
	names.append_array(calm)
	return names.slice(0, MOST)


static func tall(message: HudMessage) -> float:
	return CARD.y + maxi(lines(message).size() - 1, 0) * MORE_TALL


## Le righe sotto il titolo come si leggono: quelle troppo lunghe vanno a capo.
static func lines(message: HudMessage) -> PackedStringArray:
	if message.broken.is_empty():
		for text: String in message.rows():
			message.broken.append_array(_split(text))
	return message.broken


# Una riga a capo. I messaggi si rifanno a ogni fotogramma, i testi quasi mai: si ricordano.
static func _split(text: String) -> PackedStringArray:
	if not _known.has(text):
		if _known.size() >= MOST_KNOWN:
			_known.clear()
		var rows: PackedStringArray = PackedStringArray()
		var row: String = ""
		for word: String in text.split(" "):
			var longer: String = word if row.is_empty() else row + " " + word
			if not row.is_empty() and wide(ElectricUi.small_font(), longer, ROW_SIZE) > ROW_ROOM:
				rows.append(row)
				longer = word
			row = longer
		rows.append(row)
		_known[text] = rows
	return _known[text]


func frame() -> Rect2:
	var whole: Rect2 = Rect2()
	var top: float = TOP
	for message: HudMessage in shown():
		var card: Rect2 = Rect2(size.x - RIGHT - CARD.x, top, CARD.x, tall(message)).grow_individual(SKEW, 0.0, SKEW, 0.0)
		whole = card if not whole.has_area() else whole.merge(card)
		top += tall(message) + GAP
	return whole


## Le grandezze delle scritte di un messaggio: titolo, poi le righe. Per le prove.
static func sizes(message: HudMessage) -> PackedInt32Array:
	var room: float = CARD.x - TEXT_LEFT - TEXT_RIGHT - (SYMBOL_ROOM if message.symbol.is_valid() else 0.0) - (SECONDS_ROOM if message.seconds >= 0.0 else 0.0)
	var all: PackedInt32Array = PackedInt32Array([ElectricUi.fit(ElectricUi.title_font(), message.title, TITLE_SIZE, room, 0.6)])
	for text: String in lines(message):
		all.append(ElectricUi.fit(ElectricUi.small_font(), text, ROW_SIZE, ROW_ROOM, 0.6))
	return all


func _process(delta: float) -> void:
	super(delta)
	var names: Array[StringName] = _names()
	var top: float = TOP
	for who: StringName in names:
		_ages[who] = _ages.get(who, 0.0) + delta
		_tops[who] = lerpf(_tops.get(who, top), top, minf(delta * 14.0, 1.0))
		top += tall(_message(who)) + GAP
	for who: StringName in _tops.keys():
		if not names.has(who):
			_tops.erase(who)
			_ages.erase(who)


func _draw() -> void:
	for who: StringName in _names():
		var message: HudMessage = _message(who)
		var alpha: float = minf(_ages.get(who, 0.0) / FADE_SECONDS, 1.0)
		var slide: float = SLIDE * pow(1.0 - alpha, 2.0)
		if who == TURN:
			alpha = minf(alpha, clampf((_limit() - _elapsed) / FADE_SECONDS, 0.0, 1.0))
		_draw_card(message, Vector2(size.x - RIGHT - CARD.x + slide, _tops.get(who, TOP)), alpha)


func _draw_card(message: HudMessage, at: Vector2, alpha: float) -> void:
	var tint: Color = ElectricUi.vivid(message.color)
	var rect: Rect2 = Rect2(at, Vector2(CARD.x, tall(message)))
	plate(self, rect, tint, SKEW, 10.0, alpha)
	if message.danger:
		# Un pericolo batte: si deve vedere senza guardarlo.
		var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		draw_colored_polygon(ElectricUi.shape(rect, SKEW), Color(tint, 0.26 * beat * alpha))
	var fonts: PackedInt32Array = sizes(message)
	var x: float = at.x + TEXT_LEFT
	if message.symbol.is_valid():
		message.symbol.call(self, Vector2(x + 14.0, at.y + 27.0), 30.0, alpha)
		x += SYMBOL_ROOM
	ink(self, ElectricUi.title_font(), Vector2(x, at.y + 37.0), message.title, fonts[0], Color(ElectricUi.style().white, alpha))
	if message.seconds >= 0.0:
		ink(self, ElectricUi.title_font(), Vector2(rect.end.x - TEXT_RIGHT, at.y + 37.0), "%d s" % ceili(message.seconds), TITLE_SIZE, Color(tint.lightened(0.2), alpha), 1.0)
	var rows: PackedStringArray = lines(message)
	for k: int in rows.size():
		ink(self, ElectricUi.small_font(), at + Vector2(TEXT_LEFT - 4.0, 64.0 + k * MORE_TALL), rows[k], fonts[k + 1], Color(message.line_color, alpha))
	if message.share >= 0.0:
		draw_rect(Rect2(at.x - SKEW, rect.end.y - 6.0, CARD.x * clampf(message.share, 0.0, 1.0), 6.0), Color(tint.lightened(0.3), alpha))

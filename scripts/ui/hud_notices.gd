class_name HudNotices
extends HudPiece
## A destra, sotto il radar: gli avvisi, al massimo due insieme. Quelli senza nome stanno in fila e
## restano qualche secondo; quelli con un nome (un conto alla rovescia, cosa fare adesso)
## restano finché chi li ha mandati non li toglie. Se c'è qualcuno in fila ha sempre il suo posto, anche
## con due conti alla rovescia aperti. I pericoli non passano di qui: hanno HudAlert. Un conto alla rovescia
## dice cosa fare quando arriva, poi si stringe in una riga (passo S2b); Tab lo riapre.
## Il tempo passa solo con run, che l'Hud chiama quando gli avvisi si vedono.

const TOP: float = 262.0
const GAP: float = 10.0
const MOST: int = 2
## Una risposta a un tasto non aspetta: quello che si sta leggendo le lascia il posto.
const HURRY_SECONDS: float = 0.8
const FADE_SECONDS: float = 0.25
const SLIDE: float = 220.0
## Il nome che prende quello di turno nella fila.
const TURN: StringName = &"_turn"

var _held: Dictionary[StringName, HudMessage] = {}
var _queue: Array[HudMessage] = []
var _now: HudMessage
var _elapsed: float = 0.0
var _hurry: bool = false
# Dove sta ogni avviso e da quanto c'è, per farlo entrare e scivolare.
var _tops: Dictionary[StringName, float] = {}
var _ages: Dictionary[StringName, float] = {}
var _cards: Dictionary[StringName, HudNoticeCard] = {}
var _spare: Array[HudNoticeCard] = []
# Quanto è aperto ogni avviso, 0-1.
var _opens: Dictionary[StringName, float] = {}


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
	if _queue.any(_same.bind(message)) or _queue.any(func(waiting_one: HudMessage) -> bool: return waiting_one.join(message)):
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


# Chi si vede: quello di turno, poi gli ultimi arrivati fra quelli che restano.
func _names() -> Array[StringName]:
	var names: Array[StringName] = []
	for who: StringName in _held:
		names.push_front(who)
	if _now != null:
		names.push_front(TURN)
	return names.slice(0, MOST)


# Quanto è alto adesso.
func _tall(who: StringName) -> float:
	var plan: HudNoticeCard.Layout = HudNoticeCard.layout(_message(who))
	return plan.tall + plan.more * _opens.get(who, 1.0)


## Vero se di quell'avviso si leggono anche le righe. Per le prove.
func is_open(title: String) -> bool:
	return _names().any(func(who: StringName) -> bool: return _message(who).title == title and _opens.get(who, 1.0) >= 1.0)


func frame() -> Rect2:
	var whole: Rect2 = Rect2()
	var top: float = TOP
	for who: StringName in _names():
		var card: Rect2 = Rect2(size.x - HudNoticeCard.WIDE - 14.0, top - 8.0, HudNoticeCard.WIDE + 14.0, _tall(who) + 11.0)
		whole = card if not whole.has_area() else whole.merge(card)
		top += _tall(who) + GAP
	return whole


## Le grandezze delle scritte di un messaggio: titoli, poi le righe. Per le prove (0 = non ci sta).
static func sizes(message: HudMessage) -> PackedInt32Array:
	var plan: HudNoticeCard.Layout = HudNoticeCard.layout(message)
	var all: PackedInt32Array = PackedInt32Array()
	for text: String in plan.titles:
		all.append(plan.title_size if Enamel.wide(text, plan.title_size) <= plan.room + 1.0 else 0)
	for text: String in plan.rows:
		all.append(HudNoticeCard.ROW_SIZE if Enamel.wide(text, HudNoticeCard.ROW_SIZE) <= plan.room + 1.0 else 0)
	return all


func _process(delta: float) -> void:
	var names: Array[StringName] = _names()
	for who: StringName in _tops.keys():
		if not names.has(who):
			_tops.erase(who)
			_ages.erase(who)
			_opens.erase(who)
			_put_away(who)
	for who: StringName in names:
		# Quello di turno se ne va da sé: finché c'è si legge tutto.
		var texts: PackedFloat32Array = news.tell_rows(who, _message(who).rows(), _news_delta(delta), details_held() or who == TURN)
		_opens[who] = Array(texts).max() if not texts.is_empty() else 1.0
	news.forget()
	var top: float = TOP
	for who: StringName in names:
		_ages[who] = _ages.get(who, 0.0) + delta
		_tops[who] = lerpf(_tops.get(who, top), top, minf(delta * 14.0, 1.0))
		top += _tall(who) + GAP
		_place(who)


func _place(who: StringName) -> void:
	if not _cards.has(who):
		var fresh: HudNoticeCard = _spare.pop_back() if not _spare.is_empty() else HudNoticeCard.new()
		if fresh.get_parent() == null:
			add_child(fresh)
		_cards[who] = fresh
	var card: HudNoticeCard = _cards[who]
	var alpha: float = minf(_ages[who] / FADE_SECONDS, 1.0)
	var slide: float = SLIDE * pow(1.0 - alpha, 2.0)
	if who == TURN:
		alpha = minf(alpha, clampf((_limit() - _elapsed) / FADE_SECONDS, 0.0, 1.0))
	card.message = _message(who)
	card.opened = _opens[who]
	card.position = Vector2(size.x - HudNoticeCard.WIDE + slide, _tops[who]).round()
	card.modulate.a = alpha
	card.visible = true


func _put_away(who: StringName) -> void:
	if _cards.has(who):
		_cards[who].visible = false
		_spare.append(_cards[who])
		_cards.erase(who)

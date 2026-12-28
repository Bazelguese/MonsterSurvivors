class_name HudNotices
extends HudPiece
## Le notifiche, sul bordo destro sotto il radar (Davide, 2026-12-28: "un sistema di notifiche laterale così
## da poterli chiudere, aprire, togliere"). Un avviso arriva aperto, poi si richiude in una linguetta col suo
## simbolo e i secondi. N apre il cassetto (tutti gli avvisi, e gli ultimi annunci già passati) e lo richiude;
## tenuto premuto toglie quello in cima. Un avviso tolto non torna finché chi lo manda non ha altro da dire.
## Quelli senza nome stanno in fila: uno alla volta, qualche secondo. Quelli con un nome (un conto alla rovescia)
## restano finché chi li ha mandati non li toglie. Aperti da soli al massimo due. Uno che misura un momento
## (la barra) resta aperto. I pericoli non passano di qui: hanno HudAlert.
## Il tempo passa solo con run, che l'Hud chiama quando gli avvisi si vedono.

const TOP: float = 304.0
const GAP: float = 10.0
const MOST: int = 2
const KEY_ACTION: StringName = &"notices_drawer"
## Una risposta a un tasto non aspetta: quello che si sta leggendo le lascia il posto.
const HURRY_SECONDS: float = 0.8
const FADE_SECONDS: float = 0.25
const LEAVE_SECONDS: float = 0.16
const SLIDE: float = 220.0
## Quanto resta libero sotto il cassetto, per il tasto e per lo schermo.
const FOOT: float = 80.0
## Prima di così il tasto premuto non fa vedere ancora che sta togliendo.
const HOLD_START: float = 0.18
const GEM: float = 16.0
const KEY_SIZE: int = 26
const HINT_SIZE: int = 25
const EMPTY: String = "Nessun avviso"
const EMPTY_SECONDS: float = 1.6
## Il nome che prende quello di turno nella fila, e quelli già passati.
const TURN: StringName = &"_turn"
const PAST: String = "_past_%d"

## Falso: gli avvisi arrivano già chiusi (opzione "Avvisi").
var opens_alone: bool = true

var _held: Dictionary[StringName, HudMessage] = {}
var _queue: Array[HudMessage] = []
var _now: HudMessage
var _elapsed: float = 0.0
var _hurry: bool = false
# Gli annunci già passati, dal più vecchio; e quelli tolti a mano, col titolo che avevano.
var _past: Dictionary[StringName, HudMessage] = {}
var _past_count: int = 0
var _gone: Dictionary[StringName, String] = {}
# Per quanto si legge ancora ognuno, e cosa diceva.
var _left: Dictionary[StringName, float] = {}
var _words: Dictionary[StringName, String] = {}
# Dove sta ogni avviso e da quanto c'è, per farlo entrare e scivolare.
var _tops: Dictionary[StringName, float] = {}
var _ages: Dictionary[StringName, float] = {}
var _cards: Dictionary[StringName, HudNoticeCard] = {}
var _spare: Array[HudNoticeCard] = []
# Quanto è aperto ogni avviso, 0-1.
var _opens: Dictionary[StringName, float] = {}
# Il cassetto, e il tasto premuto.
var _drawer: bool = false
var _pressed: bool = false
var _hold: float = 0.0
var _took: bool = false
var _knows_key: bool = false
var _empty_for: float = 0.0
var _foot: float = TOP


func put(source: StringName, message: HudMessage) -> void:
	if source != &"":
		if message == null:
			_held.erase(source)
			_gone.erase(source)
		elif _gone.get(source, "") == HudNews.words(message.title):
			_held.erase(source)
		else:
			_gone.erase(source)
			_held[source] = message
			# Chi resta dice già tutto: il suo annuncio, con lo stesso titolo, non si legge due volte.
			_queue = _queue.filter(func(waiting_one: HudMessage) -> bool: return waiting_one.title != message.title)
			if _now != null and _now.title == message.title:
				_next()
		return
	if message == null:  # cambia tutto (si scende dal gigante): la fila non serve più
		_queue.clear()
		_past.clear()
		_now = null
		_hurry = false
		return
	if _held.values().any(func(held: HudMessage) -> bool: return held.title == message.title):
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


## Gli avvisi aperti adesso, dall'alto.
func shown() -> Array[HudMessage]:
	var all: Array[HudMessage] = []
	for who: StringName in _open_names():
		all.append(_message(who))
	return all


## I titoli di quelli chiusi in una linguetta. Per le prove.
func tabs() -> PackedStringArray:
	var opened: Array[StringName] = _open_names()
	var all: PackedStringArray = PackedStringArray()
	for who: StringName in _names():
		if not opened.has(who):
			all.append(_message(who).title)
	return all


func is_drawer_open() -> bool:
	return _drawer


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
	_past.clear()
	_gone.clear()
	_now = null
	_hurry = false
	_drawer = false


## Passa il tempo di quello di turno, se si vede.
func run(delta: float) -> void:
	if _now == null:
		return
	_elapsed += delta
	if _elapsed >= _limit():
		_next(true)


## Apre o chiude il cassetto.
func toggle() -> void:
	_drawer = not _drawer
	_knows_key = true
	_empty_for = 0.0
	if not _drawer:
		for who: StringName in _left:
			_left[who] = 0.0  # chiuso a mano: si richiudono tutti, anche i nuovi


## Toglie l'avviso in cima.
func take_away() -> void:
	var names: Array[StringName] = _names()
	if names.is_empty():
		return
	_knows_key = true
	var who: StringName = names[0]
	_leave(who)
	if who == TURN:
		_next()
	elif _past.has(who):
		_past.erase(who)
	else:
		_gone[who] = HudNews.words(_held[who].title)
		_held.erase(who)


func _unhandled_input(event: InputEvent) -> void:
	if not InputMap.has_action(KEY_ACTION) or not event.is_action(KEY_ACTION) or event.is_echo():
		return
	if event.is_pressed():
		_pressed = running and is_visible_in_tree()
		_hold = 0.0
		_took = false
	elif _pressed:
		_pressed = false
		if not _took:
			toggle()


func _limit() -> float:
	if _hurry and not _now.urgent:
		return HURRY_SECONDS
	if _queue.size() >= CONFIG.long_queue:
		return CONFIG.rush_seconds
	return CONFIG.notice_seconds if _queue.is_empty() else CONFIG.busy_seconds


# Il prossimo della fila. keeps = quello di prima è stato letto fino in fondo: si può rileggere nel cassetto.
func _next(keeps: bool = false) -> void:
	if keeps and _now != null and not _now.urgent:
		_past_count += 1
		var who: StringName = StringName(PAST % _past_count)
		_past[who] = _now
		if _drawer and _tops.has(TURN):
			_tops[who] = _tops[TURN]
			_ages[who] = 1.0
			_opens[who] = 1.0
		while _past.size() > CONFIG.drawer_past:
			_past.erase(_past.keys()[0])
	_now = _queue.pop_front() if not _queue.is_empty() else null
	_elapsed = 0.0
	_ages.erase(TURN)
	if _now != null and _now.urgent:
		_hurry = false


static func _same(one: HudMessage, other: HudMessage) -> bool:
	return one.title == other.title and one.line == other.line


func _message(who: StringName) -> HudMessage:
	return _now if who == TURN else _past[who] if _past.has(who) else _held[who]


func _full() -> bool:
	return _drawer or details_held()


# Chi si vede, aperto o chiuso: quello di turno, gli ultimi arrivati fra quelli che restano e, nel cassetto,
# quelli già passati.
func _names() -> Array[StringName]:
	var names: Array[StringName] = []
	for who: StringName in _held:
		names.push_front(who)
	names = names.slice(0, CONFIG.tabs_most)
	if _now != null:
		names.push_front(TURN)
	if _drawer:
		var keys: Array[StringName] = _past.keys()
		keys.reverse()
		var room: float = size.y - TOP - FOOT
		for who: StringName in names:
			room -= _tall_open(who) + GAP
		for who: StringName in keys:
			room -= _tall_open(who) + GAP
			if room < 0.0:
				break
			names.append(who)
	return names


# Chi è aperto adesso: nel cassetto tutti quelli che ci stanno, se no i nuovi, al massimo due.
func _open_names() -> Array[StringName]:
	var names: Array[StringName] = _names()
	if not _full():
		return names.filter(_wants_open).slice(0, MOST)
	var opened: Array[StringName] = []
	var room: float = size.y - TOP - FOOT - names.size() * (HudNoticeCard.TALL + GAP)
	for who: StringName in names:
		room -= _tall_open(who) - HudNoticeCard.TALL
		if room < 0.0:
			break
		opened.append(who)
	return opened


func _wants_open(who: StringName) -> bool:
	var message: HudMessage = _message(who)
	if message.share >= 0.0 or message.urgent:
		return true
	return opens_alone and (who == TURN or _left.get(who, 1.0) > 0.0)


func _tall_open(who: StringName) -> float:
	var plan: HudNoticeCard.Layout = HudNoticeCard.layout(_message(who))
	return plan.tall + plan.more


# Quanto è alto adesso.
func _tall(who: StringName) -> float:
	return lerpf(HudNoticeCard.TALL, _tall_open(who), _opens.get(who, 0.0))


## Vero se quell'avviso si legge tutto. Per le prove.
func is_open(title: String) -> bool:
	return _open_names().any(func(who: StringName) -> bool: return _message(who).title == title and _opens.get(who, 0.0) >= 1.0)


func frame() -> Rect2:
	var whole: Rect2 = Rect2()
	var opened: Array[StringName] = _open_names()
	var top: float = TOP
	for who: StringName in _names():
		var wide: float = (HudNoticeCard.WIDE if opened.has(who) else HudNoticeCard.tab_wide(_message(who))) + 14.0
		var tall: float = _tall_open(who) if opened.has(who) else HudNoticeCard.TALL
		var card: Rect2 = Rect2(size.x - wide, top - 8.0, wide, tall + 11.0)
		whole = card if not whole.has_area() else whole.merge(card)
		top += tall + GAP
	if whole.has_area():
		whole = whole.merge(Rect2(size.x - GEM * 3.0, top - 4.0, GEM * 3.0, GEM * 2.0 + 12.0))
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
	_feel_key(delta)
	var names: Array[StringName] = _names()
	for who: StringName in _tops.keys():
		if not names.has(who):
			_forget(who)
	for who: StringName in names:
		_read(who, _news_delta(delta))
	var opened: Array[StringName] = _open_names()
	var top: float = TOP
	for who: StringName in names:
		_opens[who] = move_toward(_opens.get(who, 1.0 if opened.has(who) else 0.0), 1.0 if opened.has(who) else 0.0, delta / CONFIG.swell_seconds)
		_ages[who] = _ages.get(who, 0.0) + delta
		_tops[who] = lerpf(_tops.get(who, top), top, minf(delta * 14.0, 1.0))
		top += _tall(who) + GAP
		_place(who)
	for who: StringName in _cards:
		_cards[who].going = _going() if who == names[0] else 0.0
	_foot = top
	# Un cassetto vuoto lo dice, e si richiude.
	_empty_for = _empty_for + delta if _drawer and names.is_empty() else 0.0
	if _empty_for >= EMPTY_SECONDS:
		_drawer = false
	super(delta)


# Il tasto tenuto premuto toglie un avviso alla volta.
func _feel_key(delta: float) -> void:
	if not _pressed:
		return
	if not running or not is_visible_in_tree():
		_pressed = false
		return
	_hold += delta
	if _hold >= CONFIG.remove_seconds:
		_hold = HOLD_START
		_took = true
		take_away()


# Quanto manca a togliere quello in cima, 0-1.
func _going() -> float:
	return clampf((_hold - HOLD_START) / (CONFIG.remove_seconds - HOLD_START), 0.0, 1.0) if _pressed else 0.0


# Per quanto si legge ancora: da capo se dice altro (i numeri e i punti cardinali non contano).
func _read(who: StringName, delta: float) -> void:
	var message: HudMessage = _message(who)
	var rows: PackedStringArray = message.rows()
	var said: String = HudNews.words("%s|%s" % [message.title, "|".join(rows)])
	if _words.get(who, "") != said:
		_words[who] = said
		_left[who] = CONFIG.open_seconds + maxi(rows.size() - 1, 0) * CONFIG.open_more_seconds
	_left[who] = maxf(_left[who] - delta, 0.0)


func _forget(who: StringName) -> void:
	for table: Dictionary in [_tops, _ages, _opens, _left, _words]:
		table.erase(who)
	if _cards.has(who):
		_cards[who].visible = false
		_spare.append(_cards[who])
		_cards.erase(who)


# Tolto a mano: esce di lato.
func _leave(who: StringName) -> void:
	var card: HudNoticeCard = _cards.get(who)
	if card == null:
		return
	_cards.erase(who)
	_forget(who)
	card.going = 0.0
	var way: Tween = card.create_tween()
	way.tween_property(card, "position:x", size.x + 40.0, LEAVE_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	way.tween_callback(func() -> void:
		card.visible = false
		_spare.append(card))


func _place(who: StringName) -> void:
	if not _cards.has(who):
		var fresh: HudNoticeCard = _spare.pop_back() if not _spare.is_empty() else HudNoticeCard.new()
		if fresh.get_parent() == null:
			add_child(fresh)
		_cards[who] = fresh
	var card: HudNoticeCard = _cards[who]
	var message: HudMessage = _message(who)
	var alpha: float = minf(_ages[who] / FADE_SECONDS, 1.0)
	var slide: float = SLIDE * pow(1.0 - alpha, 2.0)
	if who == TURN and not _drawer:
		alpha = minf(alpha, clampf((_limit() - _elapsed) / FADE_SECONDS, 0.0, 1.0))
	card.message = message
	card.opened = _opens[who]
	card.is_past = _past.has(who)
	card.position = Vector2(size.x - lerpf(HudNoticeCard.tab_wide(message), HudNoticeCard.WIDE, smoothstep(0.0, 1.0, _opens[who])) + slide, _tops[who]).round()
	card.modulate.a = alpha
	card.visible = true


# --- Il tasto, sotto l'ultimo avviso ---------------------------------------------------------

## Cosa si legge accanto al tasto.
func hint() -> String:
	if _drawer:
		return EMPTY if _names().is_empty() else "Chiudi · tieni premuto: togli"
	return "" if _knows_key else "Avvisi"


func _has_key() -> bool:
	return InputMap.has_action(KEY_ACTION) and (_drawer or not _names().is_empty())


func _key_at() -> Vector2:
	return Vector2(size.x - 34.0, minf(_foot + GEM + 6.0, size.y - GEM - 14.0)).round()


func _signature() -> String:
	return "%s %s %s" % [hint(), _key_at(), _pressed] if _has_key() else ""


func _carve() -> void:
	if _has_key():
		_sheet.gem(_key_at(), GEM, Enamel.CONFIG.charge, 1.0, 5.0 if _pressed else 4.0, true)


func _write() -> void:
	if not _has_key():
		return
	Enamel.write(_ink, _key_at() + Vector2(0.0, KEY_SIZE * 0.33), "N", KEY_SIZE, Enamel.CONFIG.dark_ink, 0.5, 0.0, false)
	Enamel.write(_ink, _key_at() + Vector2(-GEM - 14.0, HINT_SIZE * 0.33), hint(), HINT_SIZE, Enamel.CONFIG.paper, 1.0)

class_name ZonesRelicScreen
extends CanvasLayer
## La scelta di un cimelio dopo un guardiano (prova sulla brughiera), nella veste smalto dal passo S6: i
## medaglioni in riga (ZonesRelicBoard), quello guardato gira e dice cosa cambia nella partita e nel duello.
## Uno si prende sempre. Dal viandante, prima si sceglie quale dare fra quelli che si hanno (Esc: ci si
## ripensa). Si guarda col mouse, A/D o le frecce; clic, numero o Invio prende. Gira a tempo reale; chi lo
## mette in regola è ZonesRelics.

signal relic_picked(index: int)
## Quello che si dà al viandante (-1 = nessuno).
signal relic_given(index: int)
## Al posto dello scambio, un segreto della tana.
signal secret_picked
signal choice_changed(added: bool)

const ACCEPT_DELAY: float = 0.4
const BACK_AT: Vector2 = Vector2(1866.0, 980.0)
const ASK_GAP: float = 34.0

@export var config: ZonesConfig

var _screen: Control
var _board: ZonesRelicBoard
var _view: RelicView
var _back: ChoiceKey
var _ask: ChoiceKey
var _secret: String = ""
var _facts: Array[ChoiceFacts] = []
var _offers: Array[RelicData] = []
var _open_seconds: float = -1.0
var _giving: bool = false


func _ready() -> void:
	layer = 116
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_screen.add_child(ChoiceVeil.new())
	_view = RelicView.new()
	add_child(_view)
	_board = ZonesRelicBoard.new()
	_board.picked.connect(_pick)
	_board.pointed.connect(_look_at)
	_screen.add_child(_board)
	_back = ChoiceKey.new()
	_back.pressed.connect(_leave)
	_screen.add_child(_back)
	_ask = ChoiceKey.new()
	_ask.pressed.connect(_ask_secret)
	_screen.add_child(_ask)
	_screen.visible = false


func _process(delta: float) -> void:
	if is_open():
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	if _giving and event.is_action_pressed(&"ui_cancel"):
		_leave()
		return
	if _ask.visible and event.is_action_pressed(&"ask_secret"):
		_ask_secret()
		return
	if _board.press(event):
		return
	for k: int in _offers.size():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return


func is_open() -> bool:
	return _open_seconds >= 0.0


## Per le prove: quello che dicono i cimeli.
func facts() -> Array:
	return _facts


## Per le prove: il cimelio che gira, i medaglioni, e guardarne uno.
func view() -> RelicView:
	return _view


func board() -> ZonesRelicBoard:
	return _board


func choice_count() -> int:
	return _offers.size() if is_open() else 0


func look_at_choice(k: int) -> void:
	_board.point(k)


func shown_keys() -> Array[ChoiceKey]:
	var out: Array[ChoiceKey] = []
	if _back.visible:
		out.append(_back)
	if _ask.visible:
		out.append(_ask)
	return out


## Da ZonesRelics.
func on_relics_offered(offers: Array[RelicData], from: String) -> void:
	_giving = false
	_show(offers, "Un cimelio", from, "")


## Da ZonesRelics: cosa può dire il viandante invece di scambiare ("" = niente).
func on_secret_offered(what: String) -> void:
	_secret = what


## Da ZonesRelics: quale si dà al viandante.
func on_trade_offered(owned: Array[RelicData]) -> void:
	_giving = true
	_show(owned, "Quale dai?", "Al viandante: poi ne scegli un altro fra tre", "ce l'hai")


## Per le prove: si sta scegliendo quale dare.
func is_giving() -> bool:
	return is_open() and _giving


func _show(offers: Array[RelicData], title: String, line: String, who: String) -> void:
	_offers = offers.duplicate()
	_facts = []
	for relic: RelicData in _offers:
		var what: ChoiceFacts = ChoiceFacts.new()
		what.tag = RelicData.FAMILY_NAMES[relic.family]
		what.who = who
		what.title = relic.display_name
		what.sentence = relic.sentence
		what.duel = "Nel duello: %s" % relic.duel_sentence
		_facts.append(what)
	_back.setup("Esc", "Ci ripenso")
	_back.position = BACK_AT - Vector2(_back.size.x, 0.0)
	_back.visible = _giving
	_ask.visible = _giving and not _secret.is_empty()
	if _ask.visible:
		_ask.setup("F", "Un segreto, invece: %s" % _secret)
		_ask.position = Vector2(_back.position.x - _ask.size.x - ASK_GAP, _back.position.y)
	_open_seconds = 0.0
	_screen.visible = true
	_board.fill(_offers, title, line, who, _view)


# Chi ha il modello gira; gli altri mostrano la loro foto.
func _look_at(index: int) -> void:
	_view.show_relic(_offers[index])


func _pick(index: int) -> void:
	if not is_open() or _open_seconds < ACCEPT_DELAY or index >= _offers.size():
		return
	_open_seconds = -1.0
	_screen.visible = false
	_view.stop()
	choice_changed.emit(true)
	if _giving:
		relic_given.emit(index)
	else:
		relic_picked.emit(index)


func _ask_secret() -> void:
	if not _ask.visible or not is_open() or _open_seconds < ACCEPT_DELAY:
		return
	_open_seconds = -1.0
	_screen.visible = false
	_view.stop()
	choice_changed.emit(true)
	secret_picked.emit()


# Ci si ripensa: niente scambio, il viandante resta lì.
func _leave() -> void:
	if not _giving or not is_open() or _open_seconds < ACCEPT_DELAY:
		return
	_open_seconds = -1.0
	_screen.visible = false
	_view.stop()
	choice_changed.emit(false)
	relic_given.emit(-1)

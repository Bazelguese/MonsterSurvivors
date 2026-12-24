class_name ZonesRelicScreen
extends CanvasLayer
## La scelta di un cimelio dopo un guardiano (prova sulla brughiera), nello stile delle
## altre schermate: a sinistra il poster del cimelio in evidenza, a destra una fascia per
## ognuno dei tre, con cosa cambia nella partita e nel duello. Uno si prende sempre. Gira
## a tempo reale; chi lo mette in regola è ZonesRelics.

signal relic_picked(index: int)
signal choice_changed(added: bool)

const CARDS_AT: Vector2 = Vector2(-230.0, 206.0)
const CARD_WIDTH: float = 1040.0
const CARD_STEP: float = 34.0
const CARD_GAP: float = 14.0
const STAGGER: float = 0.06
const ACCEPT_DELAY: float = 0.4
const VEIL: Color = Color(0.03, 0.04, 0.08, 0.9)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0

@export var config: ZonesConfig

var _screen: Control
var _veil: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _ribbons: Array[ChoiceRibbon] = []
var _offers: Array[RelicData] = []
var _open_seconds: float = -1.0


func _ready() -> void:
	layer = 116
	_screen = _layer_of(Control.new(), self)
	_screen.theme = ElectricUi.theme()
	_veil = _layer_of(Control.new(), _screen)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.draw.connect(_draw_veil)
	_poster = _layer_of(ChoicePoster.new(), _screen)
	_header = _layer_of(ChoiceHeader.new(), _screen)
	_cards = _layer_of(Control.new(), _screen)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.resized.connect(_place)
	_screen.visible = false


func _layer_of(sheet: Control, parent: Node) -> Control:
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sheet)
	return sheet


func _process(delta: float) -> void:
	if is_open():
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	for k: int in _ribbons.size():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return


func is_open() -> bool:
	return _open_seconds >= 0.0


## Per le prove: quello che dicono le fasce.
func facts() -> Array:
	return _ribbons.map(func(ribbon: ChoiceRibbon) -> ChoiceFacts: return ribbon.facts)


## Per le prove: le fasce, dove stanno.
func ribbons() -> Array[ChoiceRibbon]:
	return _ribbons


## Da ZonesRelics.
func on_relics_offered(offers: Array[RelicData], place: String) -> void:
	for ribbon: ChoiceRibbon in _ribbons:
		_cards.remove_child(ribbon)
		ribbon.queue_free()
	_ribbons.clear()
	_offers = offers
	for k: int in offers.size():
		var relic: RelicData = offers[k]
		var what: ChoiceFacts = ChoiceFacts.new()
		what.tag = RelicData.FAMILY_NAMES[relic.family]
		what.who = "Cimelio"
		what.title = relic.display_name
		what.sentence = relic.sentence
		what.duel = "Nel duello: %s" % relic.duel_sentence
		what.wordy = true
		var ribbon: ChoiceRibbon = ChoiceRibbon.new()
		ribbon.ribbon_width = CARD_WIDTH
		ribbon.setup(str(k + 1), relic.color, relic.picture, what, k * STAGGER)
		ribbon.pressed.connect(func() -> void: _pick(k))
		ribbon.mouse_entered.connect(func() -> void: _light(k))
		_cards.add_child(ribbon)
		_ribbons.append(ribbon)
	_header.announce("Un cimelio", "Bottino: %s · clic o tasti 1-%d" % [place, offers.size()], true, ChoiceHeader.NORMAL_SIZE, 190.0)
	_open_seconds = 0.0
	_screen.visible = true
	_place()
	_light(0, true)


func _place() -> void:
	var y: float = CARDS_AT.y
	for k: int in _ribbons.size():
		_ribbons[k].position = Vector2(_cards.size.x * 0.5 + CARDS_AT.x + CARD_STEP * k, y)
		y += _ribbons[k].size.y + CARD_GAP


func _light(index: int, restart: bool = false) -> void:
	for k: int in _ribbons.size():
		_ribbons[k].lit = k == index
	var relic: RelicData = _offers[index]
	_poster.show_choice(relic.color.darkened(0.3), relic.picture, PackedColorArray(), relic.display_name, RelicData.FAMILY_NAMES[relic.family], relic.sentence, restart)


func _pick(index: int) -> void:
	if not is_open() or _open_seconds < ACCEPT_DELAY:
		return
	_open_seconds = -1.0
	_screen.visible = false
	choice_changed.emit(true)
	relic_picked.emit(index)


# Pieno fin sopra la striscia dei mostri, che resta accesa: dice come sta la squadra.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL, VEIL, Color(VEIL, 0.0), Color(VEIL, 0.0)]))

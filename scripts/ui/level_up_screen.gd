class_name LevelUpScreen
extends CanvasLayer
## La scelta delle carte a ogni livello: il gioco è fermo, si sceglie una
## carta con il clic o con i tasti 1, 2, 3; il tasto 4 rimescola.
## Finché è aperta ferma tutti i tasti del gioco.
## Dal 2026-12-22 nello stile "Manifesto" scelto da Davide: a sinistra il
## poster (ChoicePoster) con la creatura grande della carta in evidenza, il
## suo nome e la frase intera; a destra le carte come fasce a scalare
## (ChoiceRibbon) coi numeri "prima ▶ dopo" preparati dalla progressione
## (CardData.facts); in alto a destra "Livello N". La carta in evidenza è
## quella sotto il mouse (all'apertura la prima). Le fasce entrano una alla
## volta; quando si sceglie, quella scelta lampeggia mentre le altre cadono.
## Il velo si ferma sopra la striscia dei mostri, che resta accesa. Comandi e
## segnali sono quelli di prima.

## Il giocatore ha scelto la carta in questa posizione.
signal card_picked(index: int)
## Il giocatore vuole altre carte.
signal reroll_requested

## Il colore della carta, per genere (CardData.Kind): potenziamento di un
## numero preciso (prove), reazione, domatore, livello, esperienza,
## statistica, mossa nuova, potenziamento di una mossa.
const CARD_COLORS: Array[Color] = [Color(1.0, 0.6, 0.2), Color(0.2, 0.75, 1.0), Color(0.15, 0.85, 0.7), Color(1.0, 0.78, 0.15), Color(0.4, 0.9, 0.3), Color(1.0, 0.35, 0.7), Color(0.6, 0.45, 1.0), Color(1.0, 0.55, 0.25)]
## Ritardo fra l'entrata di una carta e la successiva (secondi).
const CARD_STAGGER: float = 0.07
## Il colore del titolo "Livello N".
const BAND_COLOR: Color = Color(1.0, 0.82, 0.29)
## Le fasce: dove comincia la prima (pixel dal centro dello schermo, dall'alto),
## di quanto ogni fascia sta più a destra di quella sopra, lo spazio fra una e l'altra.
const RIBBONS_AT: Vector2 = Vector2(-200.0, 250.0)
const RIBBON_STEP: float = 48.0
const RIBBON_GAP: float = 18.0
## Il titolo: il bordo destro (dal centro), le righe di base, quanto ci mette a entrare.
const HEADER_RIGHT: float = 880.0
const HEADER_BASE: float = 178.0
const HINT_BASE: float = 222.0
const HEADER_SECONDS: float = 0.3
const HINT_TEXT: String = "Scegli una carta: a sinistra vedi a chi va · clic o tasti 1, 2, 3"
## Il pulsante della rimescolata (pixel).
const REROLL_SIZE: Vector2 = Vector2(440.0, 52.0)
## Il velo scuro: colore, fin dove è pieno e dove finisce (pixel dal fondo
## dello schermo): sotto resta accesa la striscia dei mostri.
const VEIL_COLOR: Color = Color(0.03, 0.04, 0.08, 0.84)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0

@onready var _screen: Control = %Screen
@onready var _veil: Control = %Veil
@onready var _poster: ChoicePoster = %Poster
@onready var _header: Control = %Header
@onready var _cards: Control = %Cards
@onready var _reroll: Button = %Reroll
@onready var _ghosts: Control = %Ghosts

var _open: bool = false
var _count: int = 0
var _rerolls_left: int = 0
var _level: int = 0
var _highlight: int = -1
var _header_time: float = 0.0


func _ready() -> void:
	_screen.visible = false
	_reroll.pressed.connect(_ask_reroll)
	_screen.theme = ElectricUi.theme()
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		_reroll.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_reroll.text = ""
	_reroll.draw.connect(_draw_reroll)
	_reroll.mouse_entered.connect(_reroll.queue_redraw)
	_reroll.mouse_exited.connect(_reroll.queue_redraw)
	_veil.draw.connect(_draw_veil)
	_header.draw.connect(_draw_header)
	_cards.resized.connect(_place_cards)


func _process(delta: float) -> void:
	if _open and _header_time < HEADER_SECONDS:
		_header_time += delta
		_header.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	for k: int in _count:
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
	if event.is_action_pressed(&"pick_4"):
		_ask_reroll()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale cards_offered della progressione.
func on_cards_offered(level: int, cards: Array[CardData], targets: PackedStringArray, rerolls_left: int) -> void:
	# Carte rimaste da una proposta di prima (rimescolata fatta da fuori): cadono.
	_dismiss(-1)
	_count = cards.size()
	_rerolls_left = rerolls_left
	var restart: bool = level != _level or not _open
	_level = level
	# Se le fasce alte non stanno sopra la striscia dei mostri (più carte con
	# la frase del duello), diventano tutte basse.
	var tall: float = RIBBON_GAP * maxi(cards.size() - 1, 0)
	for data: CardData in cards:
		tall += ChoiceRibbon.HEIGHT + (ChoiceRibbon.DUEL_HEIGHT if data.facts != null and data.facts.duel != "" else 0.0)
	var compact: bool = RIBBONS_AT.y + tall > get_viewport().get_visible_rect().size.y - VEIL_ENDS_ABOVE - REROLL_SIZE.y
	for k: int in cards.size():
		_cards.add_child(_build_card(k, cards[k], targets[k] if k < targets.size() else "", compact))
	_place_cards()
	_reroll.disabled = rerolls_left <= 0
	_reroll.queue_redraw()
	_open = true
	_screen.visible = true
	if restart:
		_header_time = 0.0
	_header.queue_redraw()
	_highlight = -1
	_show_highlight(0, restart)


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	if not active:
		_open = false
		_screen.visible = false
		_dismiss(-1)


## Le fasce delle carte proposte adesso, nell'ordine. Per le prove.
func shown_cards() -> Array[ChoiceCard]:
	var list: Array[ChoiceCard] = []
	for child: Node in _cards.get_children():
		if child is ChoiceCard and not child.is_queued_for_deletion():
			list.append(child as ChoiceCard)
	return list


## Il titolo, tutto maiuscolo. Per le prove.
func band_text() -> String:
	return "LIVELLO %d" % _level


## La carta in evidenza (quella che il poster mostra). Per le prove.
func highlighted() -> int:
	return _highlight


## Per le prove: il poster.
func poster() -> ChoicePoster:
	return _poster


func _pick(index: int) -> void:
	if not _open or index < 0 or index >= _count:
		return
	_dismiss(index)
	card_picked.emit(index)


func _ask_reroll() -> void:
	if _open and _rerolls_left > 0:
		_dismiss(-1)
		reroll_requested.emit()


# Le fasce a schermo escono di scena: quella scelta lampeggia, le altre
# cadono. Passano su un piano a parte, fuori dalla fila, così le carte dopo
# possono entrare subito e l'uscita si vede anche a schermata chiusa.
func _dismiss(picked: int) -> void:
	var index: int = 0
	for card: ChoiceCard in shown_cards():
		var at: Vector2 = card.global_position
		_cards.remove_child(card)
		_ghosts.add_child(card)
		card.global_position = at
		card.leave(index == picked)
		index += 1


func _build_card(index: int, data: CardData, target: String, compact: bool) -> ChoiceRibbon:
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.compact = compact
	var facts: ChoiceFacts = data.facts
	if facts == null:
		# Una carta arrivata senza i suoi fatti (dalle prove): titolo, a chi va e frase.
		facts = ChoiceFacts.new()
		facts.title = data.display_name
		facts.who = target
		facts.sentence = data.description
	card.setup(str(index + 1), CARD_COLORS[data.kind], data.monster_sprite, facts, index * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(index))
	card.mouse_entered.connect(func() -> void: _show_highlight(index, false))
	return card


# Mette le fasce una sotto l'altra, ognuna un po' più a destra, e sotto il
# pulsante della rimescolata.
func _place_cards() -> void:
	var middle: float = _cards.size.x * 0.5
	var y: float = RIBBONS_AT.y
	var index: int = 0
	var right: float = middle + HEADER_RIGHT
	for card: ChoiceCard in shown_cards():
		card.position = Vector2(middle + RIBBONS_AT.x + RIBBON_STEP * index, y)
		y += card.size.y + RIBBON_GAP
		right = card.position.x + card.size.x
		index += 1
	_reroll.position = Vector2(right - REROLL_SIZE.x - 40.0, y + 2.0)
	_reroll.size = REROLL_SIZE


# Mette in evidenza una carta: la sua fascia resta accesa e il poster mostra
# a chi va (la creatura, o l'emblema), il suo nome e la frase intera.
func _show_highlight(index: int, restart: bool) -> void:
	var cards: Array[ChoiceCard] = shown_cards()
	if index < 0 or index >= cards.size() or (index == _highlight and not restart):
		return
	_highlight = index
	for k: int in cards.size():
		cards[k].lit = k == index
	var card: ChoiceCard = cards[index]
	var facts: ChoiceFacts = card.facts
	var pieces: PackedStringArray = facts.who.split(" · ", false)
	var name_text: String = pieces[0] if not pieces.is_empty() else facts.title
	var news: PackedStringArray = pieces.slice(1)
	if facts.pips_max > 0:
		news.append("%s %d di %d" % [ChoiceRibbon.sentence_case(facts.pips_label) if news.is_empty() else facts.pips_label.to_lower(), facts.pips_have + facts.pips_gain, facts.pips_max])
	_poster.show_choice(card.accent, card.sprite, facts.emblem, name_text, " · ".join(news), facts.sentence, restart)


# Il velo: pieno fin sopra la striscia dei mostri, poi sfuma a niente.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	var clear: Color = Color(VEIL_COLOR, 0.0)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL_COLOR)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL_COLOR, VEIL_COLOR, clear, clear]))


# Il titolo in alto a destra, che entra da destra, e sotto cosa fare.
func _draw_header() -> void:
	var t: float = clampf(_header_time / HEADER_SECONDS, 0.0, 1.0)
	var shift: float = 260.0 * pow(1.0 - t, 3.0)
	var right: float = _header.size.x * 0.5 + HEADER_RIGHT + shift
	var title: String = "Livello %d" % _level
	ElectricUi.letters(_header, ElectricUi.title_font(), Vector2(right + 7.0, HEADER_BASE + 7.0), title, 170, Color(0.04, 0.04, 0.08, 0.8 * t), 4.0, 1.0)
	ElectricUi.letters(_header, ElectricUi.title_font(), Vector2(right, HEADER_BASE), title, 170, Color(BAND_COLOR, t), 4.0, 1.0)
	ElectricUi.write(_header, Vector2(right - 6.0, HINT_BASE), HINT_TEXT, 24, Color(ElectricUi.style().white, 0.85 * t), 1.0, 0.5)


# Il pulsante della rimescolata: il tasto in un tassello bianco e la scritta.
func _draw_reroll() -> void:
	var white: Color = ElectricUi.style().white
	var alpha: float = 0.4 if _reroll.disabled else 1.0
	var text: String = "Rimescola · ne restano %d" % _rerolls_left
	var width: float = ElectricUi.text_width(ElectricUi.small_font(), text, 24, 0.5)
	var x: float = _reroll.size.x - width
	var lit: bool = _reroll.is_hovered() and not _reroll.disabled
	ElectricUi.write(_reroll, Vector2(x, 36.0), text, 24, Color(BAND_COLOR if lit else white, alpha), 0.0, 0.5)
	ElectricUi.key(_reroll, Vector2(x - 40.0, 26.0), "4", ElectricUi.style().steel, 46.0, alpha)

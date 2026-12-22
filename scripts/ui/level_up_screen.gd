class_name LevelUpScreen
extends CanvasLayer
## La scelta delle carte a ogni livello: il gioco è fermo, si sceglie una
## carta con il clic o con i tasti 1, 2, 3; il tasto 4 rimescola.
## Finché è aperta ferma tutti i tasti del gioco.
## Dal 2026-12-22 (schermate di scelta, passo P1, regole decise da Davide): la
## fascia "LIVELLO N" come quella del FOCUS; le carte sono schede comuni
## (ChoiceCard) coi numeri "prima → dopo" preparati dalla progressione
## (CardData.facts); entrano una alla volta, si accendono sotto il mouse, e
## quando si sceglie quella scelta lampeggia mentre le altre cadono. Il velo
## scuro si ferma sopra la striscia dei mostri, che resta accesa. Comandi e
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
## La fascia del titolo: colore, altezza e dov'è il suo centro (pixel
## dall'alto), quanto pende, in quanti secondi entra.
const BAND_COLOR: Color = Color(1.0, 0.88, 0.4)
const BAND_HEIGHT: float = 86.0
const BAND_CENTER: float = 190.0
const BAND_SLOPE: float = 0.02
const BAND_SECONDS: float = 0.22
## Il velo scuro: colore, fin dove è pieno e dove finisce (pixel dal fondo
## dello schermo): sotto resta accesa la striscia dei mostri.
const VEIL_COLOR: Color = Color(0.03, 0.04, 0.08, 0.74)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0

@onready var _screen: Control = %Screen
@onready var _veil: Control = %Veil
@onready var _band: Control = %Band
@onready var _cards: HBoxContainer = %Cards
@onready var _reroll: Button = %Reroll
@onready var _ghosts: Control = %Ghosts

var _open: bool = false
var _count: int = 0
var _rerolls_left: int = 0
var _level: int = 0
var _band_time: float = 0.0


func _ready() -> void:
	_screen.visible = false
	_reroll.pressed.connect(_ask_reroll)
	_screen.theme = ElectricUi.theme()
	ElectricUi.dress_button(_reroll, ElectricUi.style().steel)
	_reroll.add_theme_font_override(&"font", ElectricUi.title_font())
	_reroll.add_theme_font_size_override(&"font_size", 30)
	_veil.draw.connect(_draw_veil)
	_band.draw.connect(_draw_band)


func _process(delta: float) -> void:
	if _open and _band_time < BAND_SECONDS:
		_band_time += delta
		_band.queue_redraw()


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
	if level != _level or not _open:
		_band_time = 0.0
	_level = level
	for k: int in cards.size():
		_cards.add_child(_build_card(k, cards[k], targets[k] if k < targets.size() else ""))
	_reroll.text = "[4]  RIMESCOLA  ·  ne restano %d" % rerolls_left
	_reroll.disabled = rerolls_left <= 0
	_open = true
	_screen.visible = true
	_band.queue_redraw()


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	if not active:
		_open = false
		_screen.visible = false
		_dismiss(-1)


## Le schede delle carte proposte adesso, nell'ordine. Per le prove.
func shown_cards() -> Array[ChoiceCard]:
	var list: Array[ChoiceCard] = []
	for child: Node in _cards.get_children():
		if child is ChoiceCard and not child.is_queued_for_deletion():
			list.append(child as ChoiceCard)
	return list


## Il titolo scritto sulla fascia. Per le prove.
func band_text() -> String:
	return "LIVELLO %d" % _level


func _pick(index: int) -> void:
	if not _open or index < 0 or index >= _count:
		return
	_dismiss(index)
	card_picked.emit(index)


func _ask_reroll() -> void:
	if _open and _rerolls_left > 0:
		_dismiss(-1)
		reroll_requested.emit()


# Le schede a schermo escono di scena: quella scelta lampeggia, le altre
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


func _build_card(index: int, data: CardData, target: String) -> ChoiceCard:
	var card: ChoiceCard = ChoiceCard.new()
	var facts: ChoiceFacts = data.facts
	if facts == null:
		# Una carta arrivata senza i suoi fatti (dalle prove): titolo, a chi va e frase.
		facts = ChoiceFacts.new()
		facts.title = data.display_name
		facts.who = target
		facts.sentence = data.description
	card.setup(str(index + 1), CARD_COLORS[data.kind], data.monster_sprite, facts, index * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(index))
	return card


# Il velo: pieno fin sopra la striscia dei mostri, poi sfuma a niente.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	var clear: Color = Color(VEIL_COLOR, 0.0)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL_COLOR)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL_COLOR, VEIL_COLOR, clear, clear]))


# La fascia col titolo: entra da sinistra, la scritta ci corre dentro.
func _draw_band() -> void:
	var view: Vector2 = _band.size
	var t: float = clampf(_band_time / BAND_SECONDS, 0.0, 1.0)
	var enter: float = 1.0 - pow(1.0 - t, 3.0)
	var reach: float = view.x * enter
	var rise: float = view.x * BAND_SLOPE
	var top: float = BAND_CENTER - BAND_HEIGHT * 0.5
	var left_y: float = top + rise * 0.5
	var right_y: float = top + rise * 0.5 - rise * enter
	var points: PackedVector2Array = PackedVector2Array([Vector2(0.0, left_y), Vector2(reach, right_y), Vector2(reach, right_y + BAND_HEIGHT), Vector2(0.0, left_y + BAND_HEIGHT)])
	ElectricUi.outline(_band, points, Color(BAND_COLOR, 0.14), 26.0)
	ElectricUi.outline(_band, points, Color(BAND_COLOR, 0.3), 10.0)
	_band.draw_colored_polygon(points, Color(BAND_COLOR, 0.94))
	var text: String = band_text()
	var text_size: int = 92
	var at: Vector2 = Vector2(view.x * 0.5 - (1.0 - enter) * 300.0, BAND_CENTER + text_size * 0.32)
	_band.draw_set_transform(at, -BAND_SLOPE, Vector2.ONE)
	ElectricUi.letters(_band, ElectricUi.title_font(), Vector2.ZERO, text, text_size, Color(ElectricUi.style().black, enter), 6.0, 0.5)
	_band.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

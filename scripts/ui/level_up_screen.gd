class_name LevelUpScreen
extends CanvasLayer
## La scelta delle carte a ogni livello: il gioco è fermo, si sceglie una
## carta con il clic o con i tasti 1, 2, 3; il tasto 4 rimescola.
## Finché è aperta ferma tutti i tasti del gioco.
## Dal 2026-12-19 in veste Elettrico (passo U2): carte inclinate del colore del
## loro genere con la luce attorno, scritte coi caratteri della veste.

## Il giocatore ha scelto la carta in questa posizione.
signal card_picked(index: int)
## Il giocatore vuole altre carte.
signal reroll_requested

const CARD_SIZE: Vector2 = Vector2(440.0, 480.0)
## Il colore della riga "a chi va", per genere (CardData.Kind): potenziamento
## di un numero preciso (prove), reazione, domatore, livello, esperienza,
## statistica, mossa nuova, potenziamento di una mossa.
const KIND_COLORS: Array[Color] = [Color(1.0, 0.8, 0.45), Color(0.6, 0.9, 1.0), Color(0.85, 0.85, 0.9), Color(1.0, 0.88, 0.35), Color(0.65, 1.0, 0.6), Color(1.0, 0.6, 0.85), Color(0.75, 0.7, 1.0), Color(1.0, 0.8, 0.45)]
## Veste Elettrico (2026-12-19): gli stessi generi in colori accesi per il
## fondo della carta (quelli sopra sono pallidi: il domatore era grigio).
const CARD_COLORS: Array[Color] = [Color(1.0, 0.6, 0.2), Color(0.2, 0.75, 1.0), Color(0.15, 0.85, 0.7), Color(1.0, 0.78, 0.15), Color(0.4, 0.9, 0.3), Color(1.0, 0.35, 0.7), Color(0.6, 0.45, 1.0), Color(1.0, 0.55, 0.25)]
## Carte di un mostro: quanto è grande il suo sprite in cima alla carta (pixel).
const SPRITE_SIZE: float = 100.0
## Oltre quante lettere il titolo di una carta si scrive più piccolo.
const LONG_TITLE: int = 22

@onready var _screen: Control = %Screen
@onready var _title: Label = %Title
@onready var _cards: HBoxContainer = %Cards
@onready var _reroll: Button = %Reroll

var _open: bool = false
var _count: int = 0
var _rerolls_left: int = 0


func _ready() -> void:
	_screen.visible = false
	_reroll.pressed.connect(_ask_reroll)
	_screen.theme = ElectricUi.theme()
	ElectricUi.dress_label(_title, 64, ElectricUi.style().white, true)
	ElectricUi.dress_button(_reroll, ElectricUi.style().steel)
	_reroll.add_theme_font_size_override(&"font_size", 30)


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	for k: int in _count:
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			card_picked.emit(k)
	if event.is_action_pressed(&"pick_4"):
		_ask_reroll()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale cards_offered della progressione.
func on_cards_offered(level: int, cards: Array[CardData], targets: PackedStringArray, rerolls_left: int) -> void:
	for child: Node in _cards.get_children():
		child.queue_free()
	_count = cards.size()
	_rerolls_left = rerolls_left
	_title.text = "Livello %d: scegli una carta" % level
	for k: int in cards.size():
		_cards.add_child(_build_card(k, cards[k], targets[k]))
	_reroll.text = "[4]  Rimescola (ne restano %d)" % rerolls_left
	_reroll.disabled = rerolls_left <= 0
	_open = true
	_screen.visible = true


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	if not active:
		_open = false
		_screen.visible = false


func _ask_reroll() -> void:
	if _open and _rerolls_left > 0:
		reroll_requested.emit()


func _build_card(index: int, data: CardData, target: String) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE
	ElectricUi.dress_button(button, CARD_COLORS[data.kind])
	button.pressed.connect(func() -> void: card_picked.emit(index))
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	box.add_theme_constant_override(&"separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	var key: Label = _label(str(index + 1), 40, ElectricUi.style().white)
	ElectricUi.dress_label(key, 40, ElectricUi.style().white, true)
	box.add_child(key)
	# Le carte di un mostro mostrano il mostro com'è adesso.
	if data.monster_sprite != null:
		var picture: TextureRect = TextureRect.new()
		picture.texture = data.monster_sprite
		picture.custom_minimum_size = Vector2(SPRITE_SIZE, SPRITE_SIZE)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(picture)
	# Un titolo lungo (le alterazioni: "Quick Charge: più forte da prima") va a
	# capo, un po' più piccolo, per restare nella carta.
	var title: Label = _label(data.display_name.to_upper(), 40 if data.display_name.length() <= LONG_TITLE else 32, Color.WHITE)
	ElectricUi.dress_label(title, 40 if data.display_name.length() <= LONG_TITLE else 32, ElectricUi.style().white, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(_label(target.to_upper(), 22, ElectricUi.style().white))
	var text: Label = _label(data.description, 22, Color(1.0, 1.0, 1.0, 0.85))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return button


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

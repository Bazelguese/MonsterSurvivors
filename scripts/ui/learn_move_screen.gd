class_name LearnMoveScreen
extends CanvasLayer
## La proposta di una mossa da imparare (sistema Mosse, piano delle mosse M6).
## Si apre dentro una pausa (carte del level-up, evoluzione, patto), sopra la
## sua schermata: il gioco è fermo. Due pagine:
## 1. "Scintillo può imparare Hot Breath": la mossa (nome, elemento, cosa fa),
##    le mosse che il mostro ha adesso (le firme col rombo ◆) e tre scelte coi
##    tasti 1, 2, 3 o col clic: Impara (solo con un posto libero), Sostituisci
##    (solo se ha una mossa di catalogo), Rifiuta;
## 2. Sostituisci: le mosse del mostro, una carta per posto (tasti 1-4 o
##    clic); le firme non si possono scegliere (suono del rifiuto). Esc o
##    "Indietro" tornano alla pagina 1. La carta "mossa nuova" coi posti pieni
##    (passo M8) apre subito questa pagina (on_replace_offered).
## Quello che si sceglie lo decide il sistema Mosse: qui si mostra e si
## mandano i segnali. Finché è aperta ferma tutti i tasti del gioco (e delle
## schermate sotto). Gira a tempo reale. Stile degli ornamenti del Focus.

## Impara, in un posto libero.
signal learn_chosen
## Sostituisci: la mossa nuova prende il posto di replaced.
signal replace_chosen(replaced: TechniqueData)
## Rifiuta.
signal refuse_chosen
## Una scelta che non si può fare (una firma, Impara coi posti pieni): per il suono.
signal choice_refused
## Una scelta fatta (per il suono; sempre true).
signal choice_changed(added: bool)

enum Page { NONE, OFFER, REPLACE }

const CHOICE_SIZE: Vector2 = Vector2(420.0, 150.0)
const MOVE_CARD_SIZE: Vector2 = Vector2(380.0, 370.0)
## La frase "Nel duello: ..." delle mosse.
const DUEL_TEXT_COLOR: Color = Color(1.0, 0.86, 0.45)
const SPRITE_SIZE: float = 170.0
## Per tanti secondi dopo ogni proposta (e ogni pagina) i tasti e i clic non
## scelgono: un tasto premuto un attimo prima non sceglie per sbaglio.
const ACCEPT_DELAY: float = 0.3
const HELP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)
const OFF_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)
const WARNING_COLOR: Color = Color(1.0, 0.7, 0.5)
## Il colore d'oro della veste (al posto di quello degli ornamenti di prima).
const GOLD: Color = Color(1.0, 0.8, 0.3)
const SIGNATURE_COLOR: Color = Color(0.85, 0.8, 1.0)

var _page: Page = Page.NONE
var _open_seconds: float = 0.0
# La proposta di adesso.
var _monster: int = -1
var _data: MonsterData
var _stage: int = 0
var _move: TechniqueData
var _moves: Array[TechniqueData] = []
var _signatures: PackedByteArray = PackedByteArray()
var _free_slots: int = 0
var _left: int = 0
var _choice_buttons: Array[Button] = []
var _move_buttons: Array[Button] = []

var _screen: Control
var _offer_page: VBoxContainer
var _picture: TextureRect
var _halo: Control
var _title: Label
var _element: Label
var _description: Label
var _duel_text: Label
var _owned: Label
var _choices: HBoxContainer
var _left_label: Label
var _replace_page: VBoxContainer
var _replace_title: Label
var _move_cards: HBoxContainer
var _back_button: Button


## Il riquadro della veste Elettrico dietro una carta o un bottone (2026-12-19):
## inclinato, del colore dell'elemento, con la luce attorno; si accende col
## bordo bianco quando il mouse ci passa sopra (se la scelta si può fare).
class OrnateBox extends Control:
	var accent: Color = GOLD
	var lit: bool = false
	var dim: bool = false

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(26.0, 8.0), size - Vector2(52.0, 16.0))
		var tint: Color = ElectricUi.vivid(accent)
		var fill: Color = Color(0.35, 0.35, 0.38) if dim else (ElectricUi.dim(tint).darkened(0.1) if lit else ElectricUi.dim(tint).darkened(0.3))
		var points: PackedVector2Array = ElectricUi.panel(self, rect, fill, lit and not dim, 1.0, 12.0)
		if dim:
			draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.35))


func _ready() -> void:
	layer = 120
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if _page != Page.NONE:
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if _page == Page.NONE or not event is InputEventKey:
		return
	if _open_seconds >= ACCEPT_DELAY:
		var count: int = 3 if _page == Page.OFFER else _moves.size()
		var done: bool = false
		for k: int in count:
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and _page == Page.REPLACE and event.is_action_pressed(&"pact_back"):
			_back()
	# Mentre si sceglie, nessun tasto arriva al gioco né alle schermate sotto.
	get_viewport().set_input_as_handled()


## Da collegare al segnale learning_changed del sistema Mosse.
func on_learning_changed(active: bool) -> void:
	if not active:
		_page = Page.NONE
		_screen.visible = false


## Da collegare al segnale move_offered del sistema Mosse: la pagina 1.
func on_move_offered(monster: int, data: MonsterData, stage: int, move: TechniqueData, moves: Array[TechniqueData], signatures: PackedByteArray, free_slots: int, left: int) -> void:
	_monster = monster
	_data = data
	_stage = stage
	_move = move
	_moves = moves.duplicate()
	_signatures = signatures
	_free_slots = free_slots
	_left = left
	var color: Color = _accent()
	_picture.texture = data.sprite_at(stage)
	_halo.queue_redraw()
	_title.text = "%s può imparare %s" % [data.name_at(stage), move.display_name]
	var element: TypeData = move.element_in(data, stage)
	_element.text = element.display_name if element != null else "senza elemento"
	_element.add_theme_color_override(&"font_color", color.lightened(0.3))
	_description.text = TechniqueInfo.describe(move, element)
	_duel_text.text = TechniqueInfo.duel_line(move)
	_duel_text.visible = not _duel_text.text.is_empty()
	var owned: PackedStringArray = PackedStringArray()
	for k: int in moves.size():
		owned.append(("◆ %s" if signatures[k] == 1 else "%s") % moves[k].display_name)
	var slots: String = "posti pieni" if free_slots <= 0 else ("%d posti liberi" % free_slots if free_slots > 1 else "1 posto libero")
	_owned.text = "Ha: %s  (%s)" % [", ".join(owned) if not owned.is_empty() else "nessuna mossa", slots]
	_left_label.text = "Dopo questa: ancora %d mosse da decidere" % left if left > 1 else ("Dopo questa: ancora 1 mossa da decidere" if left == 1 else "")
	_clear(_choices)
	_choice_buttons.clear()
	var can_replace: bool = _catalog_count() > 0
	_choice_buttons.append(_choice(0, "Impara", "Nel posto libero" if free_slots > 0 else "Posti pieni", free_slots > 0))
	_choice_buttons.append(_choice(1, "Sostituisci", "Al posto di una mossa, mai una firma" if can_replace else "Ha solo firme", can_replace))
	_choice_buttons.append(_choice(2, "Rifiuta", "Non torna da sola", true))
	for button: Button in _choice_buttons:
		_choices.add_child(button)
	_show_page(Page.OFFER)


## Da collegare al segnale replace_offered del sistema Mosse: la proposta
## appena arrivata viene da una carta "mossa nuova" coi posti pieni, e si apre
## subito la pagina 2 (Esc o "Indietro" tornano alla pagina 1, dove si può
## anche rifiutare).
func on_replace_offered() -> void:
	if _page == Page.OFFER and _catalog_count() > 0:
		_open_replace()


## Per le prove e la partita automatica: la pagina aperta ("proposta",
## "sostituisci" o "").
func shown_page() -> String:
	match _page:
		Page.OFFER:
			return "proposta"
		Page.REPLACE:
			return "sostituisci"
	return ""


## Per le prove: il titolo della pagina aperta.
func shown_title() -> String:
	return _title.text if _page == Page.OFFER else (_replace_title.text if _page == Page.REPLACE else "")


## Per le prove: le righe della pagina 1 (elemento e cosa fa, mosse che ha,
## quante ne restano), unite da " | ".
func shown_details() -> String:
	return " | ".join([_element.text, _description.text, _owned.text, _left_label.text])


## Per le prove e la partita automatica: quali scelte della pagina 1 si
## possono fare (Impara, Sostituisci, Rifiuta).
func shown_choices() -> Array[bool]:
	var list: Array[bool] = []
	for button: Button in _choice_buttons:
		list.append(not button.has_meta(&"off"))
	return list


## Per le prove e la partita automatica: i posti della pagina 2 che si possono
## scegliere (0 = il primo); le firme no.
func replaceable_positions() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	for k: int in _moves.size():
		if _signatures[k] == 0:
			list.append(k)
	return list


## Per le prove: il testo di ogni carta della pagina 2 (le righe unite).
func shown_move_cards() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for button: Button in _move_buttons:
		var lines: PackedStringArray = PackedStringArray()
		for label: Node in button.find_children("*", "Label", true, false):
			lines.append((label as Label).text)
		texts.append(" | ".join(lines))
	return texts


## Per le prove: dove cliccare la scelta k della pagina aperta (pagina 1:
## 0-2; pagina 2: il posto k, o -1 per "Indietro").
func click_point(k: int) -> Vector2:
	if _page == Page.REPLACE:
		return _back_button.get_global_rect().get_center() if k < 0 else _move_buttons[k].get_global_rect().get_center()
	return _choice_buttons[k].get_global_rect().get_center()


func _pick(index: int) -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFER:
		match index:
			0:
				if _free_slots <= 0:
					choice_refused.emit()
					return
				choice_changed.emit(true)
				learn_chosen.emit()
			1:
				if _catalog_count() <= 0:
					choice_refused.emit()
					return
				_open_replace()
			2:
				choice_changed.emit(true)
				refuse_chosen.emit()
	elif _page == Page.REPLACE:
		if index < 0 or index >= _moves.size() or _signatures[index] == 1:
			choice_refused.emit()
			return
		choice_changed.emit(true)
		replace_chosen.emit(_moves[index])


func _back() -> void:
	if _page == Page.REPLACE and _open_seconds >= ACCEPT_DELAY:
		_show_page(Page.OFFER)


func _open_replace() -> void:
	_replace_title.text = "Quale mossa lascia il posto a %s?" % _move.display_name
	_clear(_move_cards)
	_move_buttons.clear()
	for k: int in _moves.size():
		var button: Button = _move_card(k)
		_move_buttons.append(button)
		_move_cards.add_child(button)
	_show_page(Page.REPLACE)


func _show_page(page: Page) -> void:
	_page = page
	_open_seconds = 0.0
	_offer_page.visible = page == Page.OFFER
	_replace_page.visible = page == Page.REPLACE
	_screen.visible = true


func _catalog_count() -> int:
	return _signatures.count(0)


func _accent() -> Color:
	return _data.primary_type.color if _data != null and _data.primary_type != null else GOLD


# --- Costruzione ----------------------------------------------------------------

func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.theme = ElectricUi.theme()
	add_child(_screen)
	# Lo sfondo prende i clic: le schermate sotto non li ricevono.
	var backdrop: ColorRect = ColorRect.new()
	# Pieno: la schermata della pausa sotto non si legge attraverso.
	backdrop.color = Color(0.03, 0.04, 0.08, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(backdrop)
	_build_offer_page()
	_build_replace_page()


func _build_offer_page() -> void:
	_offer_page = _page_box()
	_offer_page.add_child(_label("Mossa nuova", 30, GOLD))
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(SPRITE_SIZE, SPRITE_SIZE)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.draw.connect(func() -> void: ElectricUi.star(holder, holder.size * 0.5, SPRITE_SIZE * 0.2, ElectricUi.vivid(_accent()), 0.8))
	_picture = _picture_rect(SPRITE_SIZE)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_picture)
	_offer_page.add_child(holder)
	_halo = holder
	_title = _label("", 46, Color.WHITE)
	_offer_page.add_child(_title)
	_element = _label("", 26, Color.WHITE)
	_offer_page.add_child(_element)
	_description = _label("", 24, Color(0.99, 0.98, 0.95))
	_offer_page.add_child(_description)
	_duel_text = _label("", 24, DUEL_TEXT_COLOR)
	_offer_page.add_child(_duel_text)
	_owned = _label("", 22, SIGNATURE_COLOR)
	_offer_page.add_child(_owned)
	_choices = _row()
	_offer_page.add_child(_choices)
	_left_label = _label("", 22, GOLD)
	_offer_page.add_child(_left_label)
	_offer_page.add_child(_label("Clic su una scelta, o tasti 1, 2, 3. Il gioco è fermo finché non scegli. Una mossa rifiutata non torna da sola.", 20, HELP_COLOR))


func _build_replace_page() -> void:
	_replace_page = _page_box()
	_replace_title = _label("", 46, GOLD)
	_replace_page.add_child(_replace_title)
	_move_cards = _row()
	_replace_page.add_child(_move_cards)
	_replace_page.add_child(_label("La mossa che lasci perde ricarica e potenziamenti; se era in coda esce dalla coda e il Focus torna.", 24, WARNING_COLOR))
	_back_button = _plain_button(_back)
	_back_button.custom_minimum_size = Vector2(420.0, 64.0)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ornate_back(_back_button, Color(0.5, 0.5, 0.56), false)
	var back_label: Label = _label("[Esc]  Indietro", 26, Color(0.99, 0.98, 0.95))
	back_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_back_button.add_child(back_label)
	_replace_page.add_child(_back_button)
	_replace_page.add_child(_label("Clic su una mossa, o tasti 1-4. Le firme ◆ non si tolgono.", 20, HELP_COLOR))


# Una scelta della pagina 1: tasto, nome e una riga sotto.
func _choice(index: int, title: String, note: String, enabled: bool) -> Button:
	var button: Button = _plain_button(func() -> void: _pick(index))
	button.custom_minimum_size = CHOICE_SIZE
	_ornate_back(button, _accent() if enabled else Color(0.4, 0.4, 0.45), not enabled)
	if not enabled:
		button.set_meta(&"off", true)
	var box: VBoxContainer = _card_box(button)
	box.add_child(_label("[%d]" % (index + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(title.to_upper(), 34, Color(0.99, 0.98, 0.95) if enabled else OFF_COLOR))
	box.add_child(_label(note, 20, Color(0.99, 0.98, 0.95) if enabled else OFF_COLOR))
	return button


# Una carta della pagina 2: la mossa del posto k.
func _move_card(k: int) -> Button:
	var move: TechniqueData = _moves[k]
	var signature: bool = _signatures[k] == 1
	var element: TypeData = move.element_in(_data, _stage)
	var accent: Color = element.color if element != null else GOLD
	var button: Button = _plain_button(func() -> void: _pick(k))
	button.custom_minimum_size = MOVE_CARD_SIZE
	_ornate_back(button, accent, signature)
	if signature:
		button.set_meta(&"off", true)
	var box: VBoxContainer = _card_box(button)
	box.add_child(_label("[%d]" % (k + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(("◆ %s" if signature else "%s") % move.display_name, 32, SIGNATURE_COLOR if signature else Color.WHITE))
	box.add_child(_label(element.display_name if element != null else "", 22, accent.lightened(0.3)))
	var text: Label = _label(TechniqueInfo.describe(move, element), 18, Color(1.0, 1.0, 1.0, 0.8))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	var duel_text: Label = _label(TechniqueInfo.duel_line(move), 18, DUEL_TEXT_COLOR)
	duel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	duel_text.visible = not duel_text.text.is_empty()
	box.add_child(duel_text)
	box.add_child(_label("Firma: non si toglie" if signature else "Lascia il posto", 22, OFF_COLOR if signature else WARNING_COLOR))
	return button


func _page_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	_screen.add_child(box)
	return box


func _row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _card_box(button: Button) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	box.add_theme_constant_override(&"separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	return box


# Un bottone senza il suo disegno: lo fa il pannello ornato dietro.
func _plain_button(action: Callable) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(action)
	return button


func _ornate_back(button: Button, accent: Color, dim: bool) -> void:
	var back: OrnateBox = OrnateBox.new()
	back.accent = accent
	back.dim = dim
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(back)
	button.mouse_entered.connect(func() -> void:
		back.lit = true
		back.queue_redraw())
	button.mouse_exited.connect(func() -> void:
		back.lit = false
		back.queue_redraw())


func _clear(row: HBoxContainer) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()


func _picture_rect(picture_size: float) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.custom_minimum_size = Vector2(picture_size, picture_size)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return picture


# Le scritte grandi (dalla grandezza 30) col carattere dei titoli, in corsivo.
func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ElectricUi.dress_label(label, font_size + (6 if font_size >= 30 else 0), color, font_size >= 30)
	return label

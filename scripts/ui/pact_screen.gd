class_name PactScreen
extends CanvasLayer
## La schermata del patto di reclutamento (fase 3, passi P2-P3). Il gioco è
## fermo. Due pagine:
## 1. le offerte: la creatura che torna (lo sprite carino dello stadio 1 della
##    sua linea, nome ed elemento) e le offerte pescate, coi tasti 1-3 o col
##    clic; "Rifiuta" col tasto 4, con Esc o col clic;
## 2. chi lasciare: i 3 mostri della squadra (sprite, nome dello stadio,
##    livello, passiva), coi tasti 1-3 o col clic; "Indietro" col tasto 4, con
##    Esc o col clic torna alle offerte.
## Quello che si sceglie lo decide il sistema Patto: qui si mostra e si
## mandano i segnali. La squadra la sa dai segnali della squadra e dei
## livelli dei mostri, senza leggere i loro dati. Finché è aperta ferma tutti
## i tasti del gioco. Gira a tempo reale. Stile degli ornamenti del Focus.

## Il giocatore ha scelto l'offerta in questa posizione.
signal offer_picked(index: int)
## Il giocatore ha scelto il mostro da lasciare (slot della squadra).
signal slot_picked(slot: int)
## Dalla scelta del mostro, torna alle offerte.
signal back_requested
## Il giocatore rifiuta il patto.
signal declined

enum Page { NONE, OFFERS, REPLACEMENT }

const OFFER_CARD_SIZE: Vector2 = Vector2(430.0, 230.0)
const MONSTER_CARD_SIZE: Vector2 = Vector2(430.0, 480.0)
const CREATURE_SPRITE_SIZE: float = 230.0
const MONSTER_SPRITE_SIZE: float = 130.0
## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto un attimo prima non sceglie per sbaglio).
const ACCEPT_DELAY: float = 0.3
const WARNING_TEXT: String = "Chi lasci se ne va per sempre: lo perdi, con livello, passiva e carte."
const WARNING_COLOR: Color = Color(1.0, 0.55, 0.45)
const PASSIVE_COLOR: Color = Color(0.85, 0.8, 1.0)
const HELP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)

var _page: Page = Page.NONE
var _open_seconds: float = 0.0
var _count: int = 0
# La squadra, dai segnali (uno per slot).
var _names: PackedStringArray = PackedStringArray()
var _stages: PackedInt32Array = PackedInt32Array()
var _sprites: Array[Texture2D] = []
var _passives: Array[PassiveData] = []
var _levels: PackedInt32Array = PackedInt32Array()
var _monsters: Array[MonsterData] = []
# Quello che si mostra adesso.
var _kind: EnemyData
var _offer_titles: PackedStringArray = PackedStringArray()
var _card_buttons: Array[Button] = []

var _screen: Control
var _offers_page: VBoxContainer
var _creature_picture: TextureRect
var _creature_name: Label
var _creature_element: Label
var _offer_cards: HBoxContainer
var _decline_button: Button
var _replace_page: VBoxContainer
var _replace_title: Label
var _replace_offer: Label
var _monster_cards: HBoxContainer
var _warning: Label
var _back_button: Button


## Un pannello con gli ornamenti del Focus, dietro una carta o un bottone;
## si illumina quando il mouse ci passa sopra.
class OrnateBox extends Control:
	var accent: Color = OrnateUi.GOLD
	var lit: bool = false

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(6.0, 6.0), size - Vector2(12.0, 12.0))
		OrnateUi.panel(self, rect, accent)
		if lit:
			draw_rect(rect.grow(2.0), Color(OrnateUi.GOLD, 0.9), false, 3.0)


func _ready() -> void:
	layer = 117
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if _page != Page.NONE:
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if _page == Page.NONE or not event is InputEventKey:
		return
	if _open_seconds >= ACCEPT_DELAY:
		var done: bool = false
		for k: int in _count:
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and (event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back")):
			_leave()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale pact_changed del sistema Patto.
func on_pact_changed(active: bool) -> void:
	if active:
		_open_seconds = 0.0
	else:
		_page = Page.NONE
		_screen.visible = false


## Da collegare al segnale offers_shown del sistema Patto: la prima pagina.
func on_offers_shown(_elite_id: int, kind: EnemyData, offers: Array[PactOfferData]) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	var color: Color = _element_color(line)
	_creature_picture.texture = line.sprite_at(0) if line != null else kind.sprite
	_creature_name.text = line.name_at(0) if line != null else kind.display_name
	_creature_name.add_theme_color_override(&"font_color", color.lightened(0.45))
	_creature_element.text = _element_text(line)
	_creature_element.add_theme_color_override(&"font_color", color.lightened(0.25))
	_clear(_offer_cards)
	_offer_titles = PackedStringArray()
	for k: int in offers.size():
		_offer_titles.append(offers[k].display_name)
		_offer_cards.add_child(_offer_card(k, offers[k]))
	_count = offers.size()
	_show_page(Page.OFFERS)


## Da collegare al segnale replacement_asked del sistema Patto: la seconda pagina.
func on_replacement_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	var creature_name: String = line.name_at(0) if line != null else kind.display_name
	_replace_title.text = "Chi lasci per %s?" % creature_name
	_replace_offer.text = "%s · %s" % [offer.display_name, offer.cost_text]
	_clear(_monster_cards)
	_count = _names.size()
	for slot: int in _names.size():
		_monster_cards.add_child(_monster_card(slot, line))
	_show_page(Page.REPLACEMENT)


## Da collegare ai segnali techniques_ready e techniques_changed della squadra:
## quale mostro sta in ogni slot (per il colore e la sua linea).
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		var slot: int = owner_slots[k]
		if slot >= _monsters.size():
			_monsters.resize(slot + 1)
		_monsters[slot] = owners[k]


## Da collegare al segnale monster_names_changed della squadra.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale monster_sprites_changed della squadra.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites


## Da collegare al segnale passives_changed della squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passives = passives.duplicate()


## Da collegare al segnale level_changed dei livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster >= _levels.size():
		var old: int = _levels.size()
		_levels.resize(monster + 1)
		for k: int in range(old, monster + 1):
			_levels[k] = 1
	_levels[monster] = level


## Per le prove: la pagina aperta ("offerte", "mostri" o "").
func shown_page() -> String:
	match _page:
		Page.OFFERS:
			return "offerte"
		Page.REPLACEMENT:
			return "mostri"
	return ""


## Per le prove: i titoli delle offerte mostrate.
func shown_offer_titles() -> PackedStringArray:
	return _offer_titles


## Per le prove: il testo di ogni carta della pagina aperta (le righe unite).
func shown_card_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for button: Button in _card_buttons:
		var lines: PackedStringArray = PackedStringArray()
		for label: Node in button.find_children("*", "Label", true, false):
			lines.append((label as Label).text)
		texts.append(" | ".join(lines))
	return texts


## Per le prove: il testo della creatura che torna (nome · elemento).
func shown_creature() -> String:
	return "%s · %s" % [_creature_name.text, _creature_element.text]


## Per le prove: lo sprite della creatura che torna.
func shown_creature_sprite() -> Texture2D:
	return _creature_picture.texture


## Per le prove: l'avviso della pagina dei mostri ("" se non si vede).
func shown_warning() -> String:
	return _warning.text if _page == Page.REPLACEMENT else ""


## Per le prove: dove cliccare la carta k della pagina aperta, o il bottone
## per uscire (k = -1: Rifiuta o Indietro).
func click_point(k: int) -> Vector2:
	if k < 0:
		var button: Button = _decline_button if _page == Page.OFFERS else _back_button
		return button.get_global_rect().get_center()
	return _card_buttons[k].get_global_rect().get_center()


func _pick(index: int) -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		offer_picked.emit(index)
	elif _page == Page.REPLACEMENT:
		slot_picked.emit(index)


func _leave() -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		declined.emit()
	elif _page == Page.REPLACEMENT:
		back_requested.emit()


func _show_page(page: Page) -> void:
	_page = page
	_offers_page.visible = page == Page.OFFERS
	_replace_page.visible = page == Page.REPLACEMENT
	var cards: HBoxContainer = _offer_cards if page == Page.OFFERS else _monster_cards
	_card_buttons.clear()
	for child: Node in cards.get_children():
		if child is Button and not child.is_queued_for_deletion():
			_card_buttons.append(child as Button)
	_screen.visible = true


func _element_color(line: MonsterData) -> Color:
	return line.primary_type.color if line != null and line.primary_type != null else OrnateUi.GOLD


func _element_text(line: MonsterData) -> String:
	if line == null:
		return ""
	var names: PackedStringArray = PackedStringArray()
	for element: TypeData in line.elements():
		names.append(element.display_name)
	return " / ".join(names)


# --- Costruzione ----------------------------------------------------------------

func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.03, 0.04, 0.08, 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(backdrop)
	_build_offers_page()
	_build_replace_page()


func _build_offers_page() -> void:
	_offers_page = _page_box()
	_offers_page.add_child(_label("Il patto", 54, OrnateUi.GOLD))
	# La creatura che torna, su un alone, con nome ed elemento.
	var creature: Control = _haloed_picture()
	_creature_picture = creature.get_child(0) as TextureRect
	_offers_page.add_child(creature)
	_creature_name = _label("", 42, Color.WHITE)
	_offers_page.add_child(_creature_name)
	_creature_element = _label("", 26, Color.WHITE)
	_offers_page.add_child(_creature_element)
	_offers_page.add_child(_label("Strappala alla corruzione: scegli il prezzo.", 26, OrnateUi.TEXT))
	_offer_cards = _cards_row()
	_offers_page.add_child(_offer_cards)
	_decline_button = _wide_button("[4 / Esc]  Rifiuta", _leave)
	_offers_page.add_child(_decline_button)
	_offers_page.add_child(_label("Clic su un'offerta, o tasti 1, 2, 3. Il gioco è fermo finché non scegli. Se rifiuti, l'élite resta a terra il tempo che gli resta.", 20, HELP_COLOR))


func _build_replace_page() -> void:
	_replace_page = _page_box()
	_replace_title = _label("", 50, OrnateUi.GOLD)
	_replace_page.add_child(_replace_title)
	_replace_offer = _label("", 24, OrnateUi.TEXT)
	_replace_page.add_child(_replace_offer)
	_monster_cards = _cards_row()
	_replace_page.add_child(_monster_cards)
	_warning = _label(WARNING_TEXT, 28, WARNING_COLOR)
	_replace_page.add_child(_warning)
	_back_button = _wide_button("[4 / Esc]  Indietro", _leave)
	_replace_page.add_child(_back_button)
	_replace_page.add_child(_label("Clic su un mostro, o tasti 1, 2, 3. Si può lasciare anche un mostro della stessa linea.", 20, HELP_COLOR))


func _page_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 16)
	box.visible = false
	_screen.add_child(box)
	return box


func _cards_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 28)
	return row


# Lo sprite della creatura su un alone dorato.
func _haloed_picture() -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(CREATURE_SPRITE_SIZE, CREATURE_SPRITE_SIZE)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.draw.connect(func() -> void: OrnateUi.halo(holder, holder.size * 0.5, CREATURE_SPRITE_SIZE * 0.55, Color(OrnateUi.GOLD, 1.0)))
	var picture: TextureRect = _picture(CREATURE_SPRITE_SIZE)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(picture)
	return holder


func _offer_card(index: int, offer: PactOfferData) -> Button:
	var parts: Array = _card(index, OFFER_CARD_SIZE, OrnateUi.GOLD)
	var box: VBoxContainer = parts[1]
	box.add_child(_label("[%d]" % (index + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(offer.display_name, 32, OrnateUi.GOLD))
	var text: Label = _label(offer.cost_text, 24, OrnateUi.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return parts[0]


func _monster_card(slot: int, line: MonsterData) -> Button:
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	var parts: Array = _card(slot, MONSTER_CARD_SIZE, _element_color(monster))
	var box: VBoxContainer = parts[1]
	box.add_child(_label("[%d]" % (slot + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	var picture: TextureRect = _picture(MONSTER_SPRITE_SIZE)
	picture.texture = _sprites[slot] if slot < _sprites.size() else null
	box.add_child(picture)
	box.add_child(_label(_names[slot], 34, Color.WHITE))
	if monster != null and line != null and monster == line:
		box.add_child(_label("◆ Stessa linea della creatura che torna", 18, OrnateUi.GOLD))
	var stage: int = _stages[slot] + 1 if slot < _stages.size() else 1
	var level: int = _levels[slot] if slot < _levels.size() else 1
	box.add_child(_label("Stadio %d · Liv. %d" % [stage, level], 24, OrnateUi.TEXT))
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	box.add_child(_label("Passiva: %s" % (passive.display_name if passive != null else "nessuna"), 22, PASSIVE_COLOR))
	if passive != null:
		var text: Label = _label(passive.description, 18, Color(1.0, 1.0, 1.0, 0.75))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(text)
	return parts[0]


# Una carta: un bottone col pannello ornato dietro e una colonna dentro.
# Restituisce [bottone, colonna].
func _card(index: int, card_size: Vector2, accent: Color) -> Array:
	var button: Button = _plain_button(func() -> void: _pick(index))
	button.custom_minimum_size = card_size
	_ornate_back(button, accent)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	box.add_theme_constant_override(&"separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	return [button, box]


func _wide_button(text: String, action: Callable) -> Button:
	var button: Button = _plain_button(action)
	button.custom_minimum_size = Vector2(420.0, 64.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ornate_back(button, Color(0.5, 0.5, 0.56))
	var label: Label = _label(text, 26, OrnateUi.TEXT)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button


# Un bottone senza il suo disegno: lo fa il pannello ornato dietro.
func _plain_button(action: Callable) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(action)
	return button


func _ornate_back(button: Button, accent: Color) -> OrnateBox:
	var back: OrnateBox = OrnateBox.new()
	back.accent = accent
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(back)
	button.mouse_entered.connect(func() -> void:
		back.lit = true
		back.queue_redraw())
	button.mouse_exited.connect(func() -> void:
		back.lit = false
		back.queue_redraw())
	return back


func _clear(row: HBoxContainer) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()


func _picture(picture_size: float) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.custom_minimum_size = Vector2(picture_size, picture_size)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return picture


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

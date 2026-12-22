class_name PactScreen
extends CanvasLayer
## La schermata del patto di reclutamento (fase 3, passi P2-P3). Il gioco è
## fermo. Tre pagine:
## 1. le offerte: la creatura che torna (lo sprite carino dello stadio 1 della
##    sua linea, nome ed elemento) e le offerte pescate, coi tasti 1-3 o col
##    clic; "Rifiuta" col tasto 4, con Esc o col clic;
## 2. chi lasciare: i mostri della squadra (sprite, nome dello stadio, livello,
##    passiva), coi loro numeri o col clic; "Indietro" col tasto 4 (se i mostri
##    sono meno di 4), con Esc o col clic torna alle offerte;
## 3. le mosse della creatura che arriva (piano delle mosse, M30): le sue firme
##    dello stadio 1 col rombo ◆ (ci sono da sole) e il suo gruppo d'inizio, da
##    cui se ne scelgono 2 come nella scelta della squadra (stessa regola:
##    MonsterData.start_move_pick_count); già scelte le prime 2; clic o tasti
##    Q, E, R, F per prendere o lasciare una mossa (con 2 già prese la terza è
##    rifiutata), Invio o clic su "Stringi il patto" per finire; "Indietro"
##    (tasto 4, Esc o clic) torna alla scelta del mostro.
## Quello che si sceglie lo decide il sistema Patto: qui si mostra e si
## mandano i segnali. La squadra la sa dai segnali della squadra e dei
## livelli dei mostri, senza leggere i loro dati. Finché è aperta ferma tutti
## i tasti del gioco. Gira a tempo reale. Stile degli ornamenti del Focus.

## Il giocatore ha scelto l'offerta in questa posizione.
signal offer_picked(index: int)
## Il giocatore ha scelto il mostro da lasciare (slot della squadra).
signal slot_picked(slot: int)
## Le mosse d'inizio scelte per la creatura che arriva (nell'ordine del suo
## gruppo d'inizio): il patto è fatto.
signal moves_picked(moves: Array[TechniqueData])
## Dalla scelta del mostro torna alle offerte; dalla scelta delle mosse, alla
## scelta del mostro.
signal back_requested
## Il giocatore rifiuta il patto.
signal declined

enum Page { NONE, OFFERS, REPLACEMENT, MOVES }

## Il colore d'oro della veste (al posto di quello degli ornamenti di prima).
const GOLD: Color = Color(1.0, 0.8, 0.3)
const OFFER_CARD_SIZE: Vector2 = Vector2(430.0, 230.0)
const MONSTER_CARD_SIZE: Vector2 = Vector2(430.0, 480.0)
## Quanto spazio hanno in tutto le carte dei mostri (pixel).
const CARDS_WIDTH: float = 1840.0
## Quanto le scritte stanno dentro il bordo delle carte strette (pixel).
const NARROW_MARGIN: float = 42.0
const CREATURE_SPRITE_SIZE: float = 230.0
const MONSTER_SPRITE_SIZE: float = 130.0
const MOVE_CARD_SIZE: Vector2 = Vector2(350.0, 340.0)
## La frase "Nel duello: ..." delle mosse.
const DUEL_TEXT_COLOR: Color = Color(1.0, 0.86, 0.45)
const MOVE_SPRITE_SIZE: float = 150.0
## I tasti delle mosse del gruppo d'inizio (azioni focus_technique_1-4), come
## nella scelta della squadra e nella lista del Focus.
const MOVE_KEYS: PackedStringArray = ["Q", "E", "R", "F"]
const CHOSEN_COLOR: Color = Color(0.55, 1.0, 0.6)
const IDLE_TINT: Color = Color(0.72, 0.72, 0.78)
## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto un attimo prima non sceglie per sbaglio).
const ACCEPT_DELAY: float = 0.3
const WARNING_TEXT: String = "Chi lasci se ne va per sempre: lo perdi, con livello, passiva e carte."
## Con posto in riserva, sotto le offerte.
const ROOM_TEXT: String = "C'è posto in riserva: non lasci nessuno."
const WARNING_COLOR: Color = Color(1.0, 0.55, 0.45)
const PASSIVE_COLOR: Color = Color(0.85, 0.8, 1.0)
const HELP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)

## I posti delle mosse e quante se ne scelgono dal gruppo d'inizio (move_slots,
## start_move_count di squad.tres).
@export var squad_config: SquadConfig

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
# La pagina delle mosse: il gruppo d'inizio della creatura, quante se ne
# scelgono e quelle scelte (indici nel gruppo, in ordine).
var _move_choices: Array[TechniqueData] = []
var _move_count: int = 0
var _picked: PackedInt32Array = PackedInt32Array()
var _refusals: int = 0
# La riserva (R5): posti liberi, chi è in riserva, e quale mostro mostra ogni
# carta di "chi lasci?" (prima il campo, posto per posto, poi la riserva).
var _free: int = 0
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _card_monsters: PackedInt32Array = PackedInt32Array()

var _screen: Control
var _offers_page: VBoxContainer
var _creature_picture: TextureRect
var _creature_name: Label
var _creature_element: Label
var _offer_cards: HBoxContainer
var _room_label: Label
var _decline_button: Button
var _replace_page: VBoxContainer
var _replace_title: Label
var _replace_offer: Label
var _monster_cards: HBoxContainer
var _warning: Label
var _back_button: Button
var _moves_page: VBoxContainer
var _moves_title: Label
var _moves_offer: Label
var _moves_picture: TextureRect
var _moves_signatures: Label
var _moves_head: Label
var _move_cards: HBoxContainer
var _moves_status: Label
var _confirm_button: Button
var _moves_back_button: Button


## Il riquadro della veste Elettrico dietro una carta o un bottone (2026-12-19):
## inclinato, del colore dato, con la luce attorno; si accende col bordo
## bianco quando il mouse ci passa sopra.
class OrnateBox extends Control:
	var accent: Color = GOLD
	var lit: bool = false

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(26.0, 8.0), size - Vector2(52.0, 16.0))
		var tint: Color = ElectricUi.vivid(accent)
		ElectricUi.panel(self, rect, ElectricUi.dim(tint).darkened(0.1 if lit else 0.3), lit, 1.0, 12.0)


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
	if _open_seconds >= ACCEPT_DELAY and _page == Page.MOVES:
		for k: int in MOVE_KEYS.size():
			if event.is_action_pressed(StringName("focus_technique_%d" % (k + 1))):
				_toggle_move(k)
		if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
			_confirm_moves()
		elif event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back"):
			_leave()
	elif _open_seconds >= ACCEPT_DELAY:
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
	_room_label.visible = _free > 0
	_show_page(Page.OFFERS)


## Da collegare al segnale replacement_asked del sistema Patto: la seconda pagina.
func on_replacement_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	var creature_name: String = line.name_at(0) if line != null else kind.display_name
	_replace_title.text = "Chi lasci per %s?" % creature_name
	_replace_offer.text = "%s · %s" % [offer.display_name, offer.cost_text]
	_clear(_monster_cards)
	_card_monsters = _field + _reserve
	if _card_monsters.is_empty():
		_card_monsters = PackedInt32Array(range(_names.size()))
	_count = _card_monsters.size()
	for k: int in _count:
		_monster_cards.add_child(_monster_card(k, line))
	# Con 4 mostri il tasto 4 sceglie il quarto: indietro si torna con Esc.
	_set_wide_text(_back_button, "[4 / Esc]  Indietro" if _count < 4 else "[Esc]  Indietro")
	_show_page(Page.REPLACEMENT)


## Da collegare al segnale room_changed della riserva.
func on_room_changed(free: int, _next_monster: int) -> void:
	_free = free


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


## Da collegare al segnale moves_asked del sistema Patto: la terza pagina, le
## mosse d'inizio della creatura che arriva al posto del mostro dello slot.
func on_moves_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	if line == null:
		return
	var color: Color = _element_color(line)
	_moves_title.text = "Le mosse di %s" % line.name_at(0)
	var goes: String = "va in riserva" if slot >= _names.size() else "al posto di %s" % (_names[slot] if slot >= 0 else "?")
	_moves_offer.text = "%s · %s" % [offer.display_name if offer != null else "", goes]
	_moves_picture.texture = line.sprite_at(0)
	var signatures: PackedStringArray = PackedStringArray()
	for move: TechniqueData in line.signature_moves_at(0):
		signatures.append("◆ %s" % move.display_name)
	_moves_signatures.text = ("Firme: %s" % "   ".join(signatures)) if not signatures.is_empty() else "Nessuna firma allo stadio 1"
	_moves_signatures.add_theme_color_override(&"font_color", color.lightened(0.45))
	_move_choices = line.start_move_choices()
	_move_count = line.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count) if squad_config != null else 0
	_moves_head.text = "Scegli %d mosse d'inizio dal suo gruppo" % _move_count
	# Già scelte le prime, come nella scelta della squadra.
	_picked = PackedInt32Array()
	for k: int in _move_count:
		_picked.append(k)
	_refusals = 0
	_clear(_move_cards)
	for k: int in _move_choices.size():
		_move_cards.add_child(_move_card(k, _move_choices[k], line))
	_count = _move_choices.size()
	_refresh_moves()
	_show_page(Page.MOVES)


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


## Per le prove: la pagina aperta ("offerte", "mostri", "mosse" o "").
func shown_page() -> String:
	match _page:
		Page.OFFERS:
			return "offerte"
		Page.REPLACEMENT:
			return "mostri"
		Page.MOVES:
			return "mosse"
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


## Per le prove e la partita automatica: le mosse scelte adesso nella pagina
## delle mosse (nell'ordine del gruppo d'inizio).
func picked_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in _picked:
		list.append(_move_choices[k])
	return list


## Per le prove e la partita automatica: le mosse fra cui si sceglie nella
## pagina delle mosse (il gruppo d'inizio della creatura, coi tasti Q, E, R, F).
func move_choices() -> Array[TechniqueData]:
	return _move_choices.duplicate()


## Per le prove: quante mosse si scelgono nella pagina delle mosse.
func move_pick_count() -> int:
	return _move_count


## Per le prove: quante volte una scelta di mossa è stata rifiutata (la terza
## con 2 già prese, o "Stringi il patto" con meno di 2) da quando la pagina è aperta.
func move_refusals() -> int:
	return _refusals


## Per le prove: le righe in alto della pagina delle mosse (titolo, offerta,
## firme, richiesta) e la riga dello stato sotto le mosse.
func shown_moves_texts() -> PackedStringArray:
	return PackedStringArray([_moves_title.text, _moves_offer.text, _moves_signatures.text, _moves_head.text, _moves_status.text])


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
## per uscire (k = -1: Rifiuta o Indietro), o "Stringi il patto" (k = -2).
func click_point(k: int) -> Vector2:
	if k == -2:
		return _confirm_button.get_global_rect().get_center()
	if k < 0:
		var button: Button = _back_button
		if _page == Page.OFFERS:
			button = _decline_button
		elif _page == Page.MOVES:
			button = _moves_back_button
		return button.get_global_rect().get_center()
	return _card_buttons[k].get_global_rect().get_center()


func _pick(index: int) -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		offer_picked.emit(index)
	elif _page == Page.REPLACEMENT:
		slot_picked.emit(_card_monsters[index])


func _leave() -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		declined.emit()
	elif _page == Page.REPLACEMENT or _page == Page.MOVES:
		back_requested.emit()


# Clic, o Q, E, R, F: prende o lascia la mossa choice del gruppo d'inizio. Se
# ne sono già prese tante quante se ne scelgono, prima se ne lascia una.
func _toggle_move(choice: int) -> void:
	if _open_seconds < ACCEPT_DELAY or _page != Page.MOVES or choice < 0 or choice >= _move_choices.size():
		return
	var at: int = _picked.find(choice)
	if at != -1:
		_picked.remove_at(at)
	elif _picked.size() >= _move_count:
		_refusals += 1
	else:
		_picked.append(choice)
		_picked.sort()
	_refresh_moves()


# Invio, o clic su "Stringi il patto": con tutte le mosse scelte il patto è
# fatto; con meno, rifiutato (la riga dello stato dice quante mancano).
func _confirm_moves() -> void:
	if _open_seconds < ACCEPT_DELAY or _page != Page.MOVES:
		return
	if _picked.size() < _move_count:
		_refusals += 1
		_refresh_moves()
		return
	moves_picked.emit(picked_moves())


# Le carte delle mosse (accese quelle scelte) e la riga dello stato, senza
# rifare i bottoni (uno di loro può essere quello appena cliccato).
func _refresh_moves() -> void:
	for k: int in _move_cards.get_child_count():
		var button: Button = _move_cards.get_child(k) as Button
		if button == null:
			continue
		var chosen: bool = _picked.has(k)
		button.modulate = Color.WHITE if chosen else IDLE_TINT
		var mark: Label = button.find_child("Mark", true, false) as Label
		if mark != null:
			mark.text = "✓ Scelta" if chosen else " "
	var missing: int = _move_count - _picked.size()
	if missing > 0:
		_moves_status.text = ("Ne manca 1: scegline ancora una." if missing == 1 else "Ne mancano %d: scegline ancora %d." % [missing, missing])
		_moves_status.add_theme_color_override(&"font_color", WARNING_COLOR)
	else:
		var names: PackedStringArray = PackedStringArray()
		for move: TechniqueData in picked_moves():
			names.append(move.display_name)
		_moves_status.text = "Scelte: %s" % ", ".join(names)
		_moves_status.add_theme_color_override(&"font_color", CHOSEN_COLOR)
	_confirm_button.modulate = Color.WHITE if missing <= 0 else Color(1.0, 1.0, 1.0, 0.45)


func _show_page(page: Page) -> void:
	_page = page
	_offers_page.visible = page == Page.OFFERS
	_replace_page.visible = page == Page.REPLACEMENT
	_moves_page.visible = page == Page.MOVES
	var cards: HBoxContainer = _offer_cards if page == Page.OFFERS else _monster_cards
	if page == Page.MOVES:
		cards = _move_cards
	_card_buttons.clear()
	for child: Node in cards.get_children():
		if child is Button and not child.is_queued_for_deletion():
			_card_buttons.append(child as Button)
	_screen.visible = true


func _element_color(line: MonsterData) -> Color:
	return line.primary_type.color if line != null and line.primary_type != null else GOLD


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
	_screen.theme = ElectricUi.theme()
	add_child(_screen)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.03, 0.04, 0.08, 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(backdrop)
	_build_offers_page()
	_build_replace_page()
	_build_moves_page()


func _build_offers_page() -> void:
	_offers_page = _page_box()
	_offers_page.add_child(_label("Il patto", 54, GOLD))
	# La creatura che torna, su un alone, con nome ed elemento.
	var creature: Control = _haloed_picture()
	_creature_picture = creature.get_child(0) as TextureRect
	_offers_page.add_child(creature)
	_creature_name = _label("", 42, Color.WHITE)
	_offers_page.add_child(_creature_name)
	_creature_element = _label("", 26, Color.WHITE)
	_offers_page.add_child(_creature_element)
	_offers_page.add_child(_label("Strappala alla corruzione: scegli il prezzo.", 26, Color(0.99, 0.98, 0.95)))
	_offer_cards = _cards_row()
	_offers_page.add_child(_offer_cards)
	_room_label = _label(ROOM_TEXT, 26, CHOSEN_COLOR)
	_offers_page.add_child(_room_label)
	_decline_button = _wide_button("[4 / Esc]  Rifiuta", _leave)
	_offers_page.add_child(_decline_button)
	_offers_page.add_child(_label("Clic su un'offerta, o tasti 1, 2, 3. Il gioco è fermo finché non scegli. Se rifiuti, l'élite resta a terra il tempo che gli resta.", 20, HELP_COLOR))


func _build_replace_page() -> void:
	_replace_page = _page_box()
	_replace_title = _label("", 50, GOLD)
	_replace_page.add_child(_replace_title)
	_replace_offer = _label("", 24, Color(0.99, 0.98, 0.95))
	_replace_page.add_child(_replace_offer)
	_monster_cards = _cards_row()
	_replace_page.add_child(_monster_cards)
	_warning = _label(WARNING_TEXT, 28, WARNING_COLOR)
	_replace_page.add_child(_warning)
	_back_button = _wide_button("[4 / Esc]  Indietro", _leave)
	_replace_page.add_child(_back_button)
	_replace_page.add_child(_label("Clic su un mostro, o il numero sulla sua carta. Si può lasciare anche un mostro della stessa linea.", 20, HELP_COLOR))


func _build_moves_page() -> void:
	_moves_page = _page_box()
	_moves_title = _label("", 50, GOLD)
	_moves_page.add_child(_moves_title)
	_moves_offer = _label("", 24, Color(0.99, 0.98, 0.95))
	_moves_page.add_child(_moves_offer)
	_moves_picture = _picture(MOVE_SPRITE_SIZE)
	_moves_page.add_child(_moves_picture)
	_moves_signatures = _label("", 28, Color.WHITE)
	_moves_page.add_child(_moves_signatures)
	_moves_head = _label("", 26, Color(0.99, 0.98, 0.95))
	_moves_page.add_child(_moves_head)
	_move_cards = _cards_row()
	_moves_page.add_child(_move_cards)
	_moves_status = _label("", 24, CHOSEN_COLOR)
	_moves_page.add_child(_moves_status)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 28)
	_moves_back_button = _wide_button("[4 / Esc]  Indietro", _leave)
	buttons.add_child(_moves_back_button)
	_confirm_button = _wide_button("[Invio]  Stringi il patto", _confirm_moves)
	buttons.add_child(_confirm_button)
	_moves_page.add_child(buttons)
	_moves_page.add_child(_label("Clic su una mossa, o tasti Q, E, R, F, per prenderla o lasciarla. Le altre le potrà imparare salendo di livello o con le carte.", 20, HELP_COLOR))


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
	holder.draw.connect(func() -> void: ElectricUi.star(holder, holder.size * 0.5, CREATURE_SPRITE_SIZE * 0.2, GOLD, 0.8))
	var picture: TextureRect = _picture(CREATURE_SPRITE_SIZE)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(picture)
	return holder


func _offer_card(index: int, offer: PactOfferData) -> Button:
	var parts: Array = _card(index, OFFER_CARD_SIZE, GOLD)
	var box: VBoxContainer = parts[1]
	box.add_child(_label("[%d]" % (index + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(offer.display_name, 32, GOLD))
	var text: Label = _label(offer.cost_text, 24, Color(0.99, 0.98, 0.95))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return parts[0]


func _monster_card(card: int, line: MonsterData) -> Button:
	var slot: int = _card_monsters[card]
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	# Fino a 4 carte larghe come sempre; con la riserva piena si stringono.
	var width: float = minf(MONSTER_CARD_SIZE.x, (CARDS_WIDTH - 28.0 * (_count - 1)) / _count)
	var parts: Array = _card(card, Vector2(width, MONSTER_CARD_SIZE.y), _element_color(monster))
	var box: VBoxContainer = parts[1]
	box.add_child(_label("[%d]%s" % [card + 1, "  In riserva" if _reserve.has(slot) else ""], 20, Color.WHITE if _reserve.has(slot) else Color(1.0, 1.0, 1.0, 0.55)))
	var picture: TextureRect = _picture(minf(MONSTER_SPRITE_SIZE, width * 0.38))
	picture.texture = _sprites[slot] if slot < _sprites.size() else null
	box.add_child(picture)
	box.add_child(_label(_names[slot], 34, Color.WHITE))
	if monster != null and line != null and monster == line:
		box.add_child(_label("◆ Stessa linea della creatura che torna", 18, GOLD))
	var stage: int = _stages[slot] + 1 if slot < _stages.size() else 1
	var level: int = _levels[slot] if slot < _levels.size() else 1
	box.add_child(_label("Stadio %d · Liv. %d" % [stage, level], 24, Color(0.99, 0.98, 0.95)))
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	box.add_child(_label("Passiva: %s" % (passive.display_name if passive != null else "nessuna"), 22, PASSIVE_COLOR))
	if passive != null:
		var text: Label = _label(passive.description, 18, Color(1.0, 1.0, 1.0, 0.75))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(text)
	if width < MONSTER_CARD_SIZE.x:
		# Carte strette: le scritte vanno a capo dentro il riquadro inclinato.
		box.offset_left = NARROW_MARGIN
		box.offset_right = -NARROW_MARGIN
		for child: Node in box.get_children():
			if child is Label:
				(child as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return parts[0]


# Una mossa del gruppo d'inizio: tasto, nome, elemento, la riga che la
# descrive (come nella lista del Focus) e il segno "✓ Scelta".
func _move_card(choice: int, move: TechniqueData, line: MonsterData) -> Button:
	var element: TypeData = move.element_in(line, 0)
	var color: Color = element.color if element != null else GOLD
	var button: Button = _plain_button(func() -> void: _toggle_move(choice))
	button.custom_minimum_size = MOVE_CARD_SIZE
	_ornate_back(button, color)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	box.add_theme_constant_override(&"separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	var key: String = MOVE_KEYS[choice] if choice < MOVE_KEYS.size() else "-"
	box.add_child(_label("[%s]" % key, 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(move.display_name, 30, color.lightened(0.45)))
	box.add_child(_label(element.display_name if element != null else "", 20, color.lightened(0.25)))
	var text: Label = _label(TechniqueInfo.describe(move, element), 18, Color(1.0, 1.0, 1.0, 0.8))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(MOVE_CARD_SIZE.x - 50.0, 0.0)
	box.add_child(text)
	var duel_text: Label = _label(TechniqueInfo.duel_line(move), 18, DUEL_TEXT_COLOR)
	duel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	duel_text.custom_minimum_size = text.custom_minimum_size
	duel_text.visible = not duel_text.text.is_empty()
	box.add_child(duel_text)
	var mark: Label = _label(" ", 22, CHOSEN_COLOR)
	mark.name = "Mark"
	box.add_child(mark)
	return button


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
	var label: Label = _label(text, 26, Color(0.99, 0.98, 0.95))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button


# Cambia la scritta di un bottone fatto da _wide_button (l'ultima cosa che ha dentro).
func _set_wide_text(button: Button, text: String) -> void:
	(button.get_child(button.get_child_count() - 1) as Label).text = text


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


# Le scritte grandi (dalla grandezza 30) col carattere dei titoli, in corsivo.
func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ElectricUi.dress_label(label, font_size + (6 if font_size >= 30 else 0), color, font_size >= 30)
	return label

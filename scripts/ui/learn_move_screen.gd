class_name LearnMoveScreen
extends CanvasLayer
## La proposta di una mossa da imparare (sistema Mosse, piano delle mosse M6).
## Si apre dentro una pausa (carte del level-up, evoluzione, patto), sopra la
## sua schermata: il gioco è fermo. Due pagine:
## 1. "Scintillo può imparare Hot Breath": la scheda della mossa nuova, le
##    mosse che il mostro ha adesso coi loro numeri (le firme col rombo ◆) e
##    tre scelte coi tasti 1, 2, 3 o col clic: Impara (solo con un posto
##    libero), Sostituisci (solo se ha una mossa di catalogo), Rifiuta;
## 2. Sostituisci: in alto la mossa che entra, poi una scheda per ogni mossa
##    del mostro (tasti 1-4 o clic); le firme non si possono scegliere (suono
##    del rifiuto). Esc o "Indietro" tornano alla pagina 1. La carta "mossa
##    nuova" coi posti pieni (passo M8) apre subito questa pagina
##    (on_replace_offered).
## Quello che si sceglie lo decide il sistema Mosse: qui si mostra e si
## mandano i segnali. Finché è aperta ferma tutti i tasti del gioco (e delle
## schermate sotto). Gira a tempo reale.
## Dal 2026-12-22 (schermate di scelta, passo P2, regole decise da Davide):
## fascia col titolo (ChoiceBand), schede comuni (ChoiceCard) coi numeri di
## danno e ricarica, pulsanti grandi (ChoiceButton), e su ogni mossa che si
## può togliere quante carte si perdono. I numeri sono quelli della mossa coi
## suoi potenziamenti, senza le statistiche del mostro (come sulla carta
## "mossa nuova"): così la mossa nuova e quelle che ha si confrontano alla pari.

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

## Per tanti secondi dopo ogni proposta (e ogni pagina) i tasti e i clic non
## scelgono: un tasto premuto un attimo prima non sceglie per sbaglio.
const ACCEPT_DELAY: float = 0.3
const HELP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)
const WARNING_COLOR: Color = Color(1.0, 0.7, 0.5)
## Il colore d'oro della veste, per chi non ha un elemento.
const GOLD: Color = Color(1.0, 0.8, 0.3)
const SIGNATURE_COLOR: Color = Color(0.85, 0.8, 1.0)
## Colori dei tre pulsanti che non seguono l'elemento: Impara, Rifiuta e Indietro.
const LEARN_COLOR: Color = Color(0.4, 0.9, 0.3)
const REFUSE_COLOR: Color = Color(0.74, 0.84, 0.96)
## Il fondo: colore, e fin dove arriva (pixel dal fondo dello schermo) quando
## sotto c'è la schermata delle carte, che lascia accesa la striscia dei mostri.
const BACK_COLOR: Color = Color(0.03, 0.04, 0.08, 1.0)
const BACK_FULL_ABOVE: float = 330.0
const BACK_ENDS_ABOVE: float = 190.0
## Dove stanno i pezzi (pixel dall'alto): schede, pulsanti, righe sotto.
const CARDS_TOP: float = 290.0
const REPLACE_CARDS_TOP: float = 344.0
const ENTER_ROW_TOP: float = 262.0
const BUTTONS_TOP: float = 646.0
## La lista delle mosse che ha: larghezza, altezza di una riga e spazio fra due.
const OWNED_WIDTH: float = 540.0
const OWNED_ROW: float = 54.0
const OWNED_GAP: float = 10.0
## Ritardo fra l'entrata di una scheda e la successiva (secondi).
const CARD_STAGGER: float = 0.06

## I tipi di potenziamento delle mosse: per contare i numeri di una mossa coi
## suoi potenziamenti. Vuoto: valgono i numeri del file.
@export var move_upgrades: MoveUpgradesConfig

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
var _choice_buttons: Array[ChoiceButton] = []
var _move_buttons: Array[ChoiceCard] = []
# I testi della proposta (per le prove: shown_title, shown_details).
var _title_text: String = ""
var _replace_title_text: String = ""
var _element_text: String = ""
var _description_text: String = ""
var _owned_text: String = ""
var _left_text: String = ""
# I potenziamenti presi da ogni mossa in campo (dalla squadra): file della
# mossa e slot del mostro -> {tipo: volte}.
var _squad_files: Array[TechniqueData] = []
var _squad_owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_upgrades: Array = []
# Sotto c'è la schermata delle carte: la striscia dei mostri resta accesa.
var _over_cards: bool = false

var _screen: Control
var _back: Control
var _band: ChoiceBand
var _offer_page: Control
var _new_card_holder: Control
var _owned_list: Control
var _choices: HBoxContainer
var _left_label: Label
var _replace_page: Control
var _enter_row: Control
var _move_cards: HBoxContainer
var _back_button: ChoiceButton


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
			_go_back()
	# Mentre si sceglie, nessun tasto arriva al gioco né alle schermate sotto.
	get_viewport().set_input_as_handled()


## Da collegare al segnale learning_changed del sistema Mosse.
func on_learning_changed(active: bool) -> void:
	if not active:
		_page = Page.NONE
		_screen.visible = false


## Da collegare al segnale level_up_changed della progressione: se la proposta
## si apre sopra le carte, il fondo si ferma sopra la striscia dei mostri (che
## lì resta accesa); sopra le altre schermate è pieno.
func on_level_up_changed(active: bool) -> void:
	_over_cards = active
	if _back != null:
		_back.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_squad_files.clear()
	for technique: TechniqueData in techniques:
		_squad_files.append(technique.source_file() if technique != null else null)
	_squad_owner_slots = owner_slots.duplicate()


## Da collegare al segnale technique_upgrades_changed della squadra.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_squad_upgrades = upgrades.duplicate(true)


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
	_title_text = "%s può imparare %s" % [data.name_at(stage), move.display_name]
	var element: TypeData = move.element_in(data, stage)
	_element_text = element.display_name if element != null else "senza elemento"
	_description_text = TechniqueInfo.describe(move, element)
	var owned: PackedStringArray = PackedStringArray()
	for k: int in moves.size():
		owned.append(("◆ %s" if signatures[k] == 1 else "%s") % moves[k].display_name)
	var slots: String = "posti pieni" if free_slots <= 0 else ("%d posti liberi" % free_slots if free_slots > 1 else "1 posto libero")
	_owned_text = "Ha: %s  (%s)" % [", ".join(owned) if not owned.is_empty() else "nessuna mossa", slots]
	_left_text = "Dopo questa: ancora %d mosse da decidere" % left if left > 1 else ("Dopo questa: ancora 1 mossa da decidere" if left == 1 else "")
	_left_label.text = _left_text
	# La scheda della mossa nuova (non si sceglie: si legge).
	for child: Node in _new_card_holder.get_children():
		_new_card_holder.remove_child(child)
		child.queue_free()
	var card: ChoiceCard = ChoiceCard.new()
	card.setup("", _accent(), data.sprite_at(stage), _new_move_facts(element))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_card_holder.add_child(card)
	_owned_list.queue_redraw()
	_clear(_choices)
	_choice_buttons.clear()
	var can_replace: bool = _catalog_count() > 0
	_choice_buttons.append(_choice(0, "Impara", "Nel posto libero" if free_slots > 0 else "Posti pieni", LEARN_COLOR, free_slots > 0))
	_choice_buttons.append(_choice(1, "Sostituisci", "Al posto di una mossa, mai una firma ◆" if can_replace else "Ha solo firme ◆", _accent(), can_replace))
	_choice_buttons.append(_choice(2, "Rifiuta", "Non torna da sola", REFUSE_COLOR, true))
	for button: ChoiceButton in _choice_buttons:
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
	return _title_text if _page == Page.OFFER else (_replace_title_text if _page == Page.REPLACE else "")


## Per le prove: le righe della pagina 1 (elemento e cosa fa, mosse che ha,
## quante ne restano), unite da " | ".
func shown_details() -> String:
	return " | ".join([_element_text, _description_text, _owned_text, _left_text])


## Per le prove e la partita automatica: quali scelte della pagina 1 si
## possono fare (Impara, Sostituisci, Rifiuta).
func shown_choices() -> Array[bool]:
	var list: Array[bool] = []
	for button: ChoiceButton in _choice_buttons:
		list.append(button.enabled)
	return list


## Per le prove e la partita automatica: i posti della pagina 2 che si possono
## scegliere (0 = il primo); le firme no.
func replaceable_positions() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	for k: int in _moves.size():
		if _signatures[k] == 0:
			list.append(k)
	return list


## Per le prove: il testo di ogni scheda della pagina 2 (le righe unite).
func shown_move_cards() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for k: int in _move_buttons.size():
		var facts: ChoiceFacts = _move_buttons[k].facts
		var name_text: String = ("◆ %s" if _signatures[k] == 1 else "%s") % facts.title
		texts.append(" | ".join([name_text, facts.summary(), "Firma: non si toglie" if _signatures[k] == 1 else "Lascia il posto"]))
	return texts


## Per le prove: quante carte perde la mossa nel posto k se lascia il posto.
func lost_cards(k: int) -> int:
	return _upgrade_times(_moves[k]) if k >= 0 and k < _moves.size() else 0


## Per le prove: le righe della lista "le mosse che ha adesso" (pagina 1).
func owned_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for k: int in _moves.size():
		lines.append("%s%s | %s" % ["◆ " if _signatures[k] == 1 else "", _moves[k].display_name, _numbers_line(_moves[k])])
	return lines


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


func _go_back() -> void:
	if _page == Page.REPLACE and _open_seconds >= ACCEPT_DELAY:
		_show_page(Page.OFFER)


func _open_replace() -> void:
	_replace_title_text = "Quale mossa lascia il posto a %s?" % _move.display_name
	_clear(_move_cards)
	_move_buttons.clear()
	for k: int in _moves.size():
		var card: ChoiceCard = _move_card(k)
		_move_buttons.append(card)
		_move_cards.add_child(card)
	_enter_row.queue_redraw()
	_show_page(Page.REPLACE)


func _show_page(page: Page) -> void:
	_page = page
	_open_seconds = 0.0
	_offer_page.visible = page == Page.OFFER
	_replace_page.visible = page == Page.REPLACE
	_screen.visible = true
	_band.announce(shown_title(), _accent())


func _catalog_count() -> int:
	return _signatures.count(0)


func _accent() -> Color:
	return _data.primary_type.color if _data != null and _data.primary_type != null else GOLD


# --- I numeri delle mosse ---------------------------------------------------------

# I potenziamenti presi dalla mossa di questo mostro ({tipo: volte}; vuoto se
# la squadra non l'ha detto).
func _taken(move: TechniqueData) -> Dictionary:
	for k: int in _squad_files.size():
		if _squad_files[k] == move and k < _squad_owner_slots.size() and _squad_owner_slots[k] == _monster and k < _squad_upgrades.size():
			return _squad_upgrades[k]
	return {}


# Quante carte ha preso la mossa (potenziamenti e alterazioni).
func _upgrade_times(move: TechniqueData) -> int:
	var total: int = 0
	for times: Variant in _taken(move).values():
		total += int(times)
	return total


# Per quanto è moltiplicato un numero della mossa dai potenziamenti presi.
func _factor(move: TechniqueData, property: String) -> float:
	var factor: float = 1.0
	if move_upgrades == null:
		return factor
	var taken: Dictionary = _taken(move)
	for kind: MoveUpgradeData in move_upgrades.kinds:
		if taken.has(kind.id) and kind.properties.has(property):
			factor *= kind.factor(int(taken[kind.id]))
	return factor


# Danno (o danno al secondo) e ricarica di una mossa: [etichetta, valore].
func _numbers(move: TechniqueData) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if move.damage > 0.0:
		rows.append(PackedStringArray(["DANNO", ChoiceFacts.number(move.damage * _factor(move, "damage"))]))
	elif move.damage_per_second > 0.0:
		rows.append(PackedStringArray(["DANNO AL SECONDO", ChoiceFacts.number(move.damage_per_second * _factor(move, "damage_per_second"))]))
	if move.cooldown > 0.0:
		rows.append(PackedStringArray(["RICARICA", "%s s" % ChoiceFacts.number(move.cooldown * _factor(move, "cooldown"))]))
	return rows


func _numbers_line(move: TechniqueData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in _numbers(move):
		parts.append("%s %s" % [row[0], row[1]])
	return " · ".join(parts)


# I fatti della scheda della mossa nuova.
func _new_move_facts(element: TypeData) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "MOSSA NUOVA · %s" % _element_text.to_upper()
	facts.who = _data.name_at(_stage)
	facts.title = _move.display_name
	for row: PackedStringArray in _numbers(_move):
		facts.add_row(row[0], "", row[1])
	facts.sentence = TechniqueInfo.describe(_move, element)
	var slots: int = _moves.size() + _free_slots
	facts.set_pips("POSTI", _moves.size(), 1 if _free_slots > 0 else 0, slots)
	return facts


# --- Costruzione ----------------------------------------------------------------

func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.theme = ElectricUi.theme()
	add_child(_screen)
	# Il fondo prende i clic: le schermate sotto non li ricevono. È pieno: la
	# schermata della pausa sotto non si legge attraverso.
	_back = Control.new()
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.draw.connect(_draw_back)
	_screen.add_child(_back)
	_band = ChoiceBand.new()
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_band)
	_build_offer_page()
	_build_replace_page()


func _draw_back() -> void:
	var view: Vector2 = _back.size
	if not _over_cards:
		_back.draw_rect(Rect2(Vector2.ZERO, view), BACK_COLOR)
		return
	var full: float = maxf(view.y - BACK_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - BACK_ENDS_ABOVE, full)
	var clear: Color = Color(BACK_COLOR, 0.0)
	_back.draw_rect(Rect2(0.0, 0.0, view.x, full), BACK_COLOR)
	_back.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([BACK_COLOR, BACK_COLOR, clear, clear]))


func _build_offer_page() -> void:
	_offer_page = _page_root()
	# La scheda della mossa nuova a sinistra, la lista delle mosse che ha a destra.
	var total: float = ChoiceCard.CARD_SIZE.x + 44.0 + OWNED_WIDTH
	_new_card_holder = Control.new()
	_new_card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_card_holder.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_new_card_holder.offset_left = -total * 0.5
	_new_card_holder.offset_top = CARDS_TOP
	_offer_page.add_child(_new_card_holder)
	_owned_list = Control.new()
	_owned_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_owned_list.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_owned_list.offset_left = total * 0.5 - OWNED_WIDTH
	_owned_list.offset_right = total * 0.5
	_owned_list.offset_top = CARDS_TOP
	_owned_list.offset_bottom = CARDS_TOP + ChoiceCard.CARD_SIZE.y
	_owned_list.draw.connect(_draw_owned)
	_offer_page.add_child(_owned_list)
	_choices = _row(BUTTONS_TOP, 34)
	_offer_page.add_child(_choices)
	_left_label = _line("", BUTTONS_TOP + 112.0, 22, GOLD)
	_offer_page.add_child(_left_label)
	_offer_page.add_child(_line("Clic su una scelta, o tasti 1, 2, 3 · il gioco è fermo finché non scegli", BUTTONS_TOP + 146.0, 18, HELP_COLOR))


func _build_replace_page() -> void:
	_replace_page = _page_root()
	_enter_row = Control.new()
	_enter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enter_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_enter_row.offset_left = -420.0
	_enter_row.offset_right = 420.0
	_enter_row.offset_top = ENTER_ROW_TOP
	_enter_row.offset_bottom = ENTER_ROW_TOP + 60.0
	_enter_row.draw.connect(_draw_enter_row)
	_replace_page.add_child(_enter_row)
	_move_cards = _row(REPLACE_CARDS_TOP, 22)
	_replace_page.add_child(_move_cards)
	var below: float = REPLACE_CARDS_TOP + ChoiceCard.CARD_SIZE.y
	_replace_page.add_child(_line("La mossa che lasci perde ricarica e potenziamenti; se era in coda esce dalla coda e il Focus torna.", below + 10.0, 20, WARNING_COLOR))
	_back_button = ChoiceButton.new()
	_back_button.setup("Esc", "Indietro", "Torna alla proposta", REFUSE_COLOR)
	_back_button.pressed.connect(_go_back)
	_back_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_back_button.offset_left = -ChoiceButton.BUTTON_SIZE.x * 0.5
	_back_button.offset_right = ChoiceButton.BUTTON_SIZE.x * 0.5
	_back_button.offset_top = below + 48.0
	_back_button.offset_bottom = below + 48.0 + ChoiceButton.BUTTON_SIZE.y
	_replace_page.add_child(_back_button)


# Una scelta della pagina 1: tasto, nome e una riga sotto.
func _choice(index: int, title: String, note: String, color: Color, enabled: bool) -> ChoiceButton:
	var button: ChoiceButton = ChoiceButton.new()
	button.setup(str(index + 1), title, note, color, enabled)
	button.pressed.connect(func() -> void: _pick(index))
	return button


# Una scheda della pagina 2: la mossa del posto k.
func _move_card(k: int) -> ChoiceCard:
	var move: TechniqueData = _moves[k]
	var signature: bool = _signatures[k] == 1
	var element: TypeData = move.element_in(_data, _stage)
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "FIRMA ◆ · NON SI TOGLIE" if signature else "LASCIA IL POSTO"
	facts.who = element.display_name if element != null else ""
	facts.title = move.display_name
	for row: PackedStringArray in _numbers(move):
		facts.add_row(row[0], "", row[1])
	if not signature:
		facts.add_row("CARTE PERSE", "", str(_upgrade_times(move)))
	facts.sentence = TechniqueInfo.describe(move, element)
	var card: ChoiceCard = ChoiceCard.new()
	card.setup(str(k + 1), element.color if element != null else GOLD, null, facts, k * CARD_STAGGER)
	card.enabled = not signature
	# Anche una firma prende il clic: lo rifiuta _pick, col suo suono.
	card.pressed.connect(func() -> void: _pick(k))
	return card


# La lista "le mosse che ha adesso": una riga per mossa coi suoi numeri, le
# firme col rombo, e i posti liberi.
func _draw_owned() -> void:
	if _data == null:
		return
	var white: Color = ElectricUi.style().white
	ElectricUi.write(_owned_list, Vector2(4.0, 16.0), "LE MOSSE CHE HA ADESSO", 17, Color(white, 0.85), 0.0, 4.0)
	var y: float = 30.0
	for k: int in _moves.size() + _free_slots:
		var row: Rect2 = Rect2(8.0, y, OWNED_WIDTH - 16.0, OWNED_ROW)
		var points: PackedVector2Array = ElectricUi.shape(row, 6.0)
		if k >= _moves.size():
			_owned_list.draw_colored_polygon(points, Color(0.04, 0.04, 0.07, 0.5))
			_owned_list.draw_line(points[3], points[0], Color(0.45, 0.45, 0.5, 0.8), 5.0, true)
			ElectricUi.letters(_owned_list, ElectricUi.title_font(), Vector2(row.position.x + 20.0, y + 37.0), "POSTO LIBERO", 28, Color(white, 0.45), 1.0)
			y += OWNED_ROW + OWNED_GAP
			continue
		var move: TechniqueData = _moves[k]
		var element: TypeData = move.element_in(_data, _stage)
		var tint: Color = ElectricUi.vivid(element.color) if element != null else GOLD
		_owned_list.draw_colored_polygon(points, Color(0.04, 0.04, 0.07, 0.78))
		_owned_list.draw_line(points[3], points[0], tint, 5.0, true)
		var numbers: String = _numbers_line(move)
		var numbers_width: float = ElectricUi.write(_owned_list, Vector2(row.end.x - 16.0, y + 34.0), numbers, 17, tint.lightened(0.3), 1.0, 1.0)
		var x: float = row.position.x + 20.0
		if _signatures[k] == 1:
			x += ElectricUi.write(_owned_list, Vector2(x, y + 35.0), "◆", 22, SIGNATURE_COLOR, 0.0, 0.0) + 8.0
		var name_text: Array = ChoiceCard.one_line(ElectricUi.title_font(), move.display_name.to_upper(), 36, 20, row.end.x - 30.0 - numbers_width - x, 1.0)
		ElectricUi.letters(_owned_list, ElectricUi.title_font(), Vector2(x, y + 39.0), name_text[0], name_text[1], Color(0.0, 0.0, 0.0, 0.85), 1.0, 0.0, 5)
		ElectricUi.letters(_owned_list, ElectricUi.title_font(), Vector2(x, y + 39.0), name_text[0], name_text[1], white, 1.0)
		y += OWNED_ROW + OWNED_GAP


# Pagina 2, in alto: la mossa che entra, coi suoi numeri.
func _draw_enter_row() -> void:
	if _move == null or _data == null:
		return
	var white: Color = ElectricUi.style().white
	var element: TypeData = _move.element_in(_data, _stage)
	var tint: Color = ElectricUi.vivid(element.color) if element != null else GOLD
	var rect: Rect2 = Rect2(Vector2.ZERO, _enter_row.size)
	var points: PackedVector2Array = ElectricUi.shape(rect, 7.0)
	_enter_row.draw_colored_polygon(points, Color(0.04, 0.04, 0.07, 0.78))
	_enter_row.draw_line(points[3], points[0], tint, 6.0, true)
	var x: float = 26.0
	x += ElectricUi.write(_enter_row, Vector2(x, 38.0), "ENTRA", 17, Color(white, 0.85), 0.0, 4.0) + 18.0
	var numbers: String = _numbers_line(_move)
	var numbers_width: float = ElectricUi.write(_enter_row, Vector2(rect.end.x - 22.0, 38.0), numbers, 18, tint.lightened(0.3), 1.0, 1.0)
	var name_text: Array = ChoiceCard.one_line(ElectricUi.title_font(), _move.display_name.to_upper(), 42, 22, rect.end.x - 40.0 - numbers_width - x, 1.0)
	ElectricUi.letters(_enter_row, ElectricUi.title_font(), Vector2(x, 44.0), name_text[0], name_text[1], white, 1.0)


func _page_root() -> Control:
	var page: Control = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.visible = false
	_screen.add_child(page)
	return page


# Una fila di schede o pulsanti, al centro, a quell'altezza.
func _row(top: float, gap: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = top
	return row


# Una riga di testo al centro, a quell'altezza.
func _line(text: String, top: float, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = top + font_size + 10.0
	ElectricUi.dress_label(label, font_size, color)
	return label


func _clear(row: HBoxContainer) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()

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
## Dal 2026-12-22 nello stile "Manifesto" scelto da Davide: a sinistra il
## poster del mostro (ChoicePoster); a destra, pagina 1, la fascia della mossa
## nuova (ChoiceRibbon) coi numeri e la frase del duello, la lista delle mosse
## che ha e i tre pulsanti (ChoiceButton); pagina 2, una fascia bassa per
## mossa con danno, ricarica e quante carte si perdono, le firme grigie.
## I numeri sono quelli della mossa coi suoi potenziamenti, senza le
## statistiche del mostro (come sulla carta "mossa nuova"): così la mossa
## nuova e quelle che ha si confrontano alla pari.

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
## Il colore d'oro della veste, per chi non ha un elemento.
const GOLD: Color = Color(1.0, 0.8, 0.3)
## Colori dei tre pulsanti che non seguono l'elemento: Impara, Rifiuta e Indietro.
const LEARN_COLOR: Color = Color(0.4, 0.9, 0.3)
const REFUSE_COLOR: Color = Color(0.74, 0.84, 0.96)
## Il fondo: colore, e fin dove arriva (pixel dal fondo dello schermo) quando
## sotto c'è la schermata delle carte, che lascia accesa la striscia dei mostri.
const BACK_COLOR: Color = Color(0.03, 0.04, 0.08, 1.0)
const BACK_FULL_ABOVE: float = 215.0
const BACK_ENDS_ABOVE: float = 190.0
## Il bordo destro di pulsanti e scritte (pixel dal centro): quello del titolo.
const HEADER_RIGHT: float = ChoiceHeader.RIGHT
## Pagina 1: la fascia della mossa nuova (da dove parte, dal centro e
## dall'alto, e quanto è larga), la lista delle mosse che ha, i pulsanti.
const NEW_RIBBON_AT: Vector2 = Vector2(-250.0, 232.0)
const NEW_RIBBON_WIDTH: float = 1130.0
const OWNED_AT: Vector2 = Vector2(-110.0, 466.0)
const OWNED_WIDTH: float = 980.0
const OWNED_ROW: float = 44.0
const OWNED_STEP: float = 12.0
const BUTTONS_TOP: float = 700.0
const BUTTONS_GAP: int = 16
## Pagina 2: le fasce basse delle mosse (da dove parte la prima, quanto sono
## larghe, di quanto ognuna sta più a destra, lo spazio fra due).
const SLOTS_AT: Vector2 = Vector2(-230.0, 216.0)
const SLOT_WIDTH: float = 1050.0
const SLOT_STEP: float = 30.0
const SLOT_GAP: float = 10.0
const WARNING_TEXT: String = "La mossa che lasci perde ricarica e potenziamenti; se era in coda esce dalla coda e il Focus torna."
## Ritardo fra l'entrata di una fascia e la successiva (secondi).
const CARD_STAGGER: float = 0.06

## I tipi di potenziamento delle mosse: per contare i numeri di una mossa coi
## suoi potenziamenti. Vuoto: valgono i numeri del file.
@export var move_upgrades: MoveUpgradesConfig

## Colpi legati: sulle mosse si legge il carattere. Vuoto: i testi di sempre.
@export var links_config: LinksConfig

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
var _move_buttons: Array[ChoiceRibbon] = []
# I testi della proposta (per le prove: shown_title, shown_details).
var _title_text: String = ""
var _replace_title_text: String = ""
var _element_text: String = ""
var _description_text: String = ""
var _owned_text: String = ""
var _left_text: String = ""
var _poster_info: String = ""
# I potenziamenti presi da ogni mossa in campo (dalla squadra): file della
# mossa e slot del mostro -> {tipo: volte}.
var _squad_files: Array[TechniqueData] = []
var _squad_owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_upgrades: Array = []
var _squad_gems: Array[MoveGemData] = []
# Sotto c'è la schermata delle carte: la striscia dei mostri resta accesa.
var _over_cards: bool = false
var _cards_open: bool = false
var _evolution_open: bool = false

var _screen: Control
var _back: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _offer_page: Control
var _new_card_holder: Control
var _owned_list: Control
var _choices: HBoxContainer
var _left_label: Label
var _replace_page: Control
var _move_cards: Control
var _back_button: ChoiceMini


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
	_cards_open = active
	_refresh_back()


## Da collegare al segnale evolution_changed dell'evoluzione: anche la sua
## schermata lascia accesa la striscia dei mostri.
func on_evolution_changed(active: bool) -> void:
	_evolution_open = active
	_refresh_back()


func _refresh_back() -> void:
	_over_cards = _cards_open or _evolution_open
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


## Da collegare al segnale technique_gems_changed della squadra (solo coi colpi
## legati): la gemma di ogni mossa, nello stesso ordine.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_squad_gems = gems.duplicate()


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
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.ribbon_width = NEW_RIBBON_WIDTH
	card.setup("+", _accent(), data.sprite_at(stage), _new_move_facts(element))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.lit = true
	_new_card_holder.add_child(card)
	_owned_list.queue_redraw()
	_clear(_choices)
	_choice_buttons.clear()
	var can_replace: bool = _leaving_count() > 0
	_choice_buttons.append(_choice(0, "Impara", "Nel posto libero" if free_slots > 0 else "Posti pieni", LEARN_COLOR, free_slots > 0))
	_choice_buttons.append(_choice(1, "Sostituisci", "Al posto di una che ha" if can_replace else "Ha solo firme ◆", _accent(), can_replace))
	_choice_buttons.append(_choice(2, "Rifiuta", "Non torna da sola", REFUSE_COLOR, true))
	for button: ChoiceButton in _choice_buttons:
		_choices.add_child(button)
	var monster_element: String = data.primary_type.display_name if data.primary_type != null else ""
	var places: String = "posti %d di %d" % [moves.size(), moves.size() + free_slots]
	_poster_info = places if monster_element == "" else "%s · %s" % [monster_element, places]
	_show_page(Page.OFFER, _page == Page.NONE)


## Da collegare al segnale replace_offered del sistema Mosse: la proposta
## appena arrivata viene da una carta "mossa nuova" coi posti pieni, e si apre
## subito la pagina 2 (Esc o "Indietro" tornano alla pagina 1, dove si può
## anche rifiutare).
func on_replace_offered() -> void:
	if _page == Page.OFFER and _leaving_count() > 0:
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
## scegliere (0 = il primo); l'ultima firma no.
func replaceable_positions() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	for k: int in _moves.size():
		if _can_leave(k):
			list.append(k)
	return list


## Per le prove: il testo di ogni scheda della pagina 2 (le righe unite).
func shown_move_cards() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for k: int in _move_buttons.size():
		var facts: ChoiceFacts = _move_buttons[k].facts
		var name_text: String = ("◆ %s" if _signatures[k] == 1 else "%s") % facts.title
		texts.append(" | ".join([name_text, facts.summary(), "Lascia il posto" if _can_leave(k) else "Ultima firma: resta"]))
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


## Per le prove: il titolo grande e la riga sotto, come sono scritti in alto.
func header_title() -> String:
	return "Mossa nuova" if _page == Page.OFFER else (_replace_title_text if _page == Page.REPLACE else "")


func header_hint() -> String:
	if _page == Page.OFFER:
		return "%s · %s" % [_title_text, "impararla vuol dire lasciarne una" if _free_slots <= 0 else "clic o tasti 1, 2, 3"]
	if _page == Page.REPLACE and _move != null:
		var numbers: String = _numbers_line(_move).to_lower()
		return "Entra %s%s · una firma ◆ resta sempre" % [_move.display_name, " · " + numbers if numbers != "" else ""]
	return ""


## Per le prove: il poster, e la fascia della mossa nuova (pagina 1).
func poster() -> ChoicePoster:
	return _poster


func new_move_ribbon() -> ChoiceRibbon:
	return _new_card_holder.get_child(_new_card_holder.get_child_count() - 1) as ChoiceRibbon if _new_card_holder.get_child_count() > 0 else null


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
				if _leaving_count() <= 0:
					choice_refused.emit()
					return
				_open_replace()
			2:
				choice_changed.emit(true)
				refuse_chosen.emit()
	elif _page == Page.REPLACE:
		if index < 0 or index >= _moves.size() or not _can_leave(index):
			choice_refused.emit()
			return
		choice_changed.emit(true)
		replace_chosen.emit(_moves[index])


func _go_back() -> void:
	if _page == Page.REPLACE and _open_seconds >= ACCEPT_DELAY:
		_show_page(Page.OFFER)


func _open_replace() -> void:
	_replace_title_text = "Quale mossa lascia il posto a %s?" % _move.display_name
	for child: Node in _move_cards.get_children():
		_move_cards.remove_child(child)
		child.queue_free()
	_move_buttons.clear()
	for k: int in _moves.size():
		var card: ChoiceRibbon = _move_card(k)
		_move_buttons.append(card)
		_move_cards.add_child(card)
	_fit_slots()
	_place_slots()
	_show_page(Page.REPLACE)


func _show_page(page: Page, restart: bool = false) -> void:
	_page = page
	_open_seconds = 0.0
	_offer_page.visible = page == Page.OFFER
	_replace_page.visible = page == Page.REPLACE
	_screen.visible = true
	_header.announce(header_title(), header_hint(), restart, ChoiceHeader.NORMAL_SIZE, _back_button.size.x if page == Page.REPLACE else 0.0)
	_place_header()
	if _data != null:
		# Nella pagina Sostituisci il poster ricorda il carattere di chi entra.
		var detail: String = "%s: %s" % [_move.display_name, _description_text]
		if page == Page.REPLACE:
			var character: String = MoveChoice.character_line(_move, links_config)
			detail = WARNING_TEXT if character == "" else "%s · %s\n%s" % [_move.display_name, character, WARNING_TEXT]
		_poster.show_choice(_accent(), _data.sprite_at(_stage), PackedColorArray(), _data.name_at(_stage), _poster_info, detail, restart)


# Quante mosse possono lasciare il posto a quella nuova: tutte, tranne l'ultima firma.
func _leaving_count() -> int:
	return replaceable_positions().size()


func _can_leave(k: int) -> bool:
	return _signatures[k] == 0 or _data.can_leave(_moves[k], _moves, _move)


func _accent() -> Color:
	return _data.primary_type.color if _data != null and _data.primary_type != null else GOLD


# --- I numeri delle mosse ---------------------------------------------------------

# I potenziamenti presi dalla mossa di questo mostro ({tipo: volte}; vuoto se
# la squadra non l'ha detto).
func _taken(move: TechniqueData) -> Dictionary:
	var k: int = MoveChoice.index_of(move, _monster, _squad_files, _squad_owner_slots)
	return _squad_upgrades[k] if k >= 0 and k < _squad_upgrades.size() else {}


# La gemma della mossa di questo mostro (null se non ne ha, o coi colpi legati
# spenti).
func _gem(move: TechniqueData) -> MoveGemData:
	var k: int = MoveChoice.index_of(move, _monster, _squad_files, _squad_owner_slots)
	return _squad_gems[k] if links_config != null and k >= 0 and k < _squad_gems.size() else null


# Quante carte ha preso la mossa (potenziamenti e alterazioni).
func _upgrade_times(move: TechniqueData) -> int:
	return MoveChoice.card_count(_taken(move))


# Danno (o danno al secondo) e ricarica di una mossa: [etichetta, valore].
func _numbers(move: TechniqueData) -> Array[PackedStringArray]:
	return MoveChoice.numbers(move, _taken(move), move_upgrades, _gem(move))


func _numbers_line(move: TechniqueData) -> String:
	return MoveChoice.numbers_line(move, _taken(move), move_upgrades, _gem(move))


# I fatti della scheda della mossa nuova.
func _new_move_facts(element: TypeData) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "MOSSA NUOVA · %s" % _element_text.to_upper()
	facts.who = _data.name_at(_stage)
	facts.title = _move.display_name
	for row: PackedStringArray in _numbers(_move):
		facts.add_row(row[0], "", row[1])
	facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(_move, element))
	facts.duel = MoveChoice.notes(_move, links_config)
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
	_poster = ChoicePoster.new()
	_poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_poster)
	_header = ChoiceHeader.new()
	_header.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_header.resized.connect(_place_header)
	_screen.add_child(_header)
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


# Il comando "Esc Indietro" sta a destra della riga sotto il titolo.
func _place_header() -> void:
	if _back_button != null:
		_back_button.position = _header.mini_position(_back_button.size)


func _build_offer_page() -> void:
	_offer_page = _page_root()
	# La fascia della mossa nuova, sotto la lista delle mosse che ha, poi i pulsanti.
	_new_card_holder = Control.new()
	_new_card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_card_holder.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_new_card_holder.offset_left = NEW_RIBBON_AT.x
	_new_card_holder.offset_top = NEW_RIBBON_AT.y
	_offer_page.add_child(_new_card_holder)
	_owned_list = Control.new()
	_owned_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_owned_list.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_owned_list.offset_left = OWNED_AT.x
	_owned_list.offset_right = OWNED_AT.x + OWNED_WIDTH
	_owned_list.offset_top = OWNED_AT.y
	_owned_list.offset_bottom = BUTTONS_TOP - 10.0
	_owned_list.draw.connect(_draw_owned)
	_offer_page.add_child(_owned_list)
	_choices = HBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override(&"separation", BUTTONS_GAP)
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_choices.offset_left = HEADER_RIGHT - 1100.0
	_choices.offset_right = HEADER_RIGHT
	_choices.offset_top = BUTTONS_TOP
	_choices.offset_bottom = BUTTONS_TOP + ChoiceButton.BUTTON_SIZE.y
	_offer_page.add_child(_choices)
	_left_label = Label.new()
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_left_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_left_label.offset_left = HEADER_RIGHT - 900.0
	_left_label.offset_right = HEADER_RIGHT - 30.0
	_left_label.offset_top = BUTTONS_TOP + ChoiceButton.BUTTON_SIZE.y + 14.0
	_left_label.offset_bottom = _left_label.offset_top + 32.0
	ElectricUi.dress_label(_left_label, 22, GOLD)
	_offer_page.add_child(_left_label)


func _build_replace_page() -> void:
	_replace_page = _page_root()
	_move_cards = Control.new()
	_move_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_move_cards.resized.connect(_place_slots)
	_replace_page.add_child(_move_cards)
	_back_button = ChoiceMini.new()
	_back_button.setup("Esc", "Indietro")
	_back_button.pressed.connect(_go_back)
	_replace_page.add_child(_back_button)
	_place_header()


# Se col carattere le fasce basse non stanno sopra la striscia dei mostri, si
# rifanno ancora più basse.
func _fit_slots() -> void:
	var bottom: float = SLOTS_AT.y - SLOT_GAP
	for card: ChoiceRibbon in _move_buttons:
		bottom += card.size.y + SLOT_GAP
	if bottom <= _move_cards.size.y - BACK_ENDS_ABOVE:
		return
	for k: int in _move_buttons.size():
		var old: ChoiceRibbon = _move_buttons[k]
		_move_cards.remove_child(old)
		old.queue_free()
		_move_buttons[k] = _move_card(k, true)
		_move_cards.add_child(_move_buttons[k])


# Le fasce della pagina 2: una sotto l'altra, ognuna un po' più a destra.
func _place_slots() -> void:
	var middle: float = _move_cards.size.x * 0.5
	var y: float = SLOTS_AT.y
	for k: int in _move_buttons.size():
		_move_buttons[k].position = Vector2(middle + SLOTS_AT.x + SLOT_STEP * k, y)
		y += _move_buttons[k].size.y + SLOT_GAP


# Una scelta della pagina 1: tasto, nome e una riga sotto.
func _choice(index: int, title: String, note: String, color: Color, enabled: bool) -> ChoiceButton:
	var button: ChoiceButton = ChoiceButton.new()
	button.setup(str(index + 1), title, note, color, enabled)
	button.pressed.connect(func() -> void: _pick(index))
	return button


# Una fascia della pagina 2: la mossa del posto k.
func _move_card(k: int, slim: bool = false) -> ChoiceRibbon:
	var move: TechniqueData = _moves[k]
	var leaves: bool = _can_leave(k)
	var element: TypeData = move.element_in(_data, _stage)
	var facts: ChoiceFacts = MoveChoice.slot_facts(move, element, "" if leaves else MoveChoice.LAST_SIGNATURE, _taken(move), move_upgrades, links_config, _gem(move))
	if leaves and _signatures[k] == 1:
		facts.tag = MoveChoice.LEAVING_SIGNATURE
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.ribbon_width = SLOT_WIDTH
	card.compact = true
	card.slim = slim
	card.setup(str(k + 1), element.color if element != null else GOLD, null, facts, k * CARD_STAGGER)
	card.enabled = leaves
	# Anche l'ultima firma prende il clic: lo rifiuta _pick, col suo suono.
	card.pressed.connect(func() -> void: _pick(k))
	return card


# La lista "le mosse che ha adesso": una riga per mossa coi suoi numeri, le
# firme col rombo, e i posti liberi; ogni riga un po' più a destra.
func _draw_owned() -> void:
	if _data == null:
		return
	var white: Color = ElectricUi.style().white
	ElectricUi.write(_owned_list, Vector2(0.0, 18.0), "Le mosse che ha adesso", 20, Color(white, 0.8), 0.0, 2.0)
	var font: Font = ElectricUi.title_font()
	var y: float = 62.0
	for k: int in _moves.size() + _free_slots:
		var x: float = OWNED_STEP * k
		if k >= _moves.size():
			ElectricUi.letters(_owned_list, font, Vector2(x, y), "Posto libero", 34, Color(white, 0.4), 1.0)
			y += OWNED_ROW
			continue
		var move: TechniqueData = _moves[k]
		var element: TypeData = move.element_in(_data, _stage)
		var tint: Color = ElectricUi.vivid(element.color) if element != null else GOLD
		if _signatures[k] == 1:
			var center: Vector2 = Vector2(x + 9.0, y - 11.0)
			_owned_list.draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -10.0), center + Vector2(10.0, 0.0), center + Vector2(0.0, 10.0), center + Vector2(-10.0, 0.0)]), white)
			x += 30.0
		var name_text: Array = ChoiceCard.one_line(font, move.display_name, 36, 20, 420.0, 1.0)
		ElectricUi.letters(_owned_list, font, Vector2(x + 3.0, y + 3.0), name_text[0], name_text[1], Color(0.0, 0.0, 0.0, 0.7), 1.0)
		x += ElectricUi.letters(_owned_list, font, Vector2(x, y), name_text[0], name_text[1], white, 1.0) + 18.0
		var words: PackedStringArray = PackedStringArray([_numbers_line(move).to_lower(), TechniqueInfo.trains_short(move)])
		var numbers: String = " · ".join(Array(words).filter(func(word: String) -> bool: return word != ""))
		ElectricUi.write(_owned_list, Vector2(x, y - 3.0), numbers, 21, tint.lightened(0.45), 0.0, 0.5)
		y += OWNED_ROW


func _page_root() -> Control:
	var page: Control = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.visible = false
	_screen.add_child(page)
	return page


func _clear(row: HBoxContainer) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()

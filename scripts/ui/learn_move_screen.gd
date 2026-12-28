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
## Dal 2026-12-28 in smalto (passo S4), al contrario delle carte: i raggi
## dell'elemento riempiono lo schermo, il mostro è a destra, e a sinistra un
## grande strappo nero da cui esce la mossa nuova come una lama gigante
## (LearnBoard), con sotto le mosse che ha e le tre scelte. Pagina 2: una
## lastra per mossa (ChoiceSlab); quella guardata si apre e dice cosa si perde.
## Si guarda col mouse, con A/D o W/S o con le frecce; anche Invio prende.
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
## Ritardo fra l'entrata di una lastra e la successiva (secondi).
const CARD_STAGGER: float = 0.06
## Pagina 1: le tre scelte, in riga.
const CHOICES_AT: Vector2 = Vector2(48.0, 836.0)
const CHOICE_WIDE: float = 312.0
const CHOICE_TALL: float = 98.0
const CHOICE_GAP: float = 34.0
## Pagina 2: le mosse che ha, in colonna; fin dove possono arrivare.
const SLOTS_AT: Vector2 = Vector2(58.0, 170.0)
const SLOT_WIDE: float = 968.0
const SLOT_TALL: float = 86.0
const SLOT_GAP: float = 30.0
const SLOT_LINE: int = 26
const SLOT_LINE_STEP: float = 30.0
const SLOTS_END: float = 950.0
const WARNING_TEXT: String = "La mossa che lasci perde ricarica e potenziamenti; se era in coda esce dalla coda e il Focus torna."
## Le righe dei fatti che si leggono come prezzo, in rosso, e non fra i numeri.
const PRICE_ROWS: PackedStringArray = ["CARTE PERSE", "GEMMA PERSA"]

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
var _board: LearnBoard
var _hero: ChoiceHero
var _choices: ChoiceList
var _slots: ChoiceList
var _back_button: ChoiceKey
# I fatti della mossa nuova, e quelli di ogni mossa che ha.
var _facts: ChoiceFacts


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
		elif not done:
			_list().press(event)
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
	if _board != null:
		_board.is_cut = _over_cards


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
	_facts = _new_move_facts(element)
	var can_replace: bool = _leaving_count() > 0
	var buttons: Array[ChoiceSlab] = [
		_choice(0, "Impara", "nel posto libero" if free_slots > 0 else "posti pieni", _tones(), free_slots > 0),
		_choice(1, "Sostituisci", "al posto di una" if can_replace else "ha solo firme", _tones(), can_replace),
		_choice(2, "Rifiuta", "non torna da sola", Enamel.CONFIG.iron, true)]
	_choices.fill(buttons, CHOICES_AT, 0 if free_slots > 0 else 1 if can_replace else 2, CARD_STAGGER)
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
	for button: ChoiceSlab in _choices.slabs():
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
	for k: int in _slots.slabs().size():
		var facts: ChoiceFacts = _slot_facts(k)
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
	return "%s può imparare" % _data.name_at(_stage) if _page == Page.OFFER else (_replace_title_text if _page == Page.REPLACE else "")


func header_hint() -> String:
	if _page == Page.REPLACE and _move != null:
		var numbers: String = _numbers_line(_move).to_lower()
		return "Entra %s%s · una firma resta sempre" % [_move.display_name, " · " + numbers if numbers != "" else ""]
	return ""


## Per le prove: lo sfondo con le scritte, il mostro, e le lastre della pagina aperta.
func board() -> LearnBoard:
	return _board


func hero() -> ChoiceHero:
	return _hero


func slabs() -> Array[ChoiceSlab]:
	return _list().slabs()


func new_move_facts() -> ChoiceFacts:
	return _facts


## Per le prove: guarda la scelta k della pagina aperta.
func look_at_choice(k: int) -> void:
	_list().point(k)


func look() -> int:
	return _list().cursor()


## Per le prove: dove cliccare la scelta k della pagina aperta (pagina 1:
## 0-2; pagina 2: il posto k, o -1 per "Indietro").
func click_point(k: int) -> Vector2:
	if k < 0:
		return _back_button.get_global_rect().get_center()
	return _list().place_of(k) + _list().slabs()[k].size * 0.5


func _list() -> ChoiceList:
	return _slots if _page == Page.REPLACE else _choices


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
	var all: Array[ChoiceSlab] = []
	for k: int in _moves.size():
		all.append(_slot(k))
	var free: PackedInt32Array = replaceable_positions()
	_slots.fill(all, SLOTS_AT, free[0] if not free.is_empty() else 0, CARD_STAGGER)
	_show_page(Page.REPLACE)


func _show_page(page: Page, restart: bool = false) -> void:
	_page = page
	_open_seconds = 0.0
	_choices.visible = page == Page.OFFER
	_slots.visible = page == Page.REPLACE
	_back_button.visible = page == Page.REPLACE
	_screen.visible = true
	_board.tones = _tones()
	if page == Page.OFFER:
		_board.show_offer(_title_text.left(_title_text.length() - _move.display_name.length()).strip_edges(), _facts, _move_tones(_move), _owned(), _free_slots, _left_text, restart)
	else:
		var character: String = MoveChoice.character_line(_move, links_config)
		_board.show_replace(_replace_title_text, header_hint(), "" if character == "" else "%s: %s" % [_move.display_name, character], WARNING_TEXT)
	var tones: Array[EnamelTones] = [_tones()]
	_hero.show_one(tones, _data.sprite_at(_stage), _data.name_at(_stage), _poster_info, restart)


# Le mosse che ha adesso, per la pagina 1.
func _owned() -> Array[LearnBoard.Owned]:
	var out: Array[LearnBoard.Owned] = []
	for k: int in _moves.size():
		var one: LearnBoard.Owned = LearnBoard.Owned.new()
		one.name = _moves[k].display_name
		one.is_signature = _signatures[k] == 1
		one.tones = _move_tones(_moves[k])
		one.trains = TechniqueInfo.trains_short(_moves[k])
		for row: PackedStringArray in _numbers(_moves[k]):
			one.numbers.append("%s %s" % [row[0].to_lower(), row[1]])
		out.append(one)
	return out


# Quante mosse possono lasciare il posto a quella nuova: tutte, tranne l'ultima firma.
func _leaving_count() -> int:
	return replaceable_positions().size()


func _can_leave(k: int) -> bool:
	return _signatures[k] == 0 or _data.can_leave(_moves[k], _moves, _move)


func _tones() -> EnamelTones:
	return Enamel.element(_data.primary_type) if _data != null and _data.primary_type != null else Enamel.CONFIG.charge


func _move_tones(move: TechniqueData) -> EnamelTones:
	var element: TypeData = move.element_in(_data, _stage)
	return Enamel.element(element) if element != null else Enamel.CONFIG.off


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
	add_child(_screen)
	# Prende i clic e copre quello che c'è sotto.
	_board = LearnBoard.new()
	_hero = ChoiceHero.new()
	_hero.room = Rect2(1150.0, 70.0, 740.0, 640.0)
	_hero.middle = LearnBoard.RAYS_FROM
	_hero.name_at = Vector2(1236.0, 760.0)
	_hero.name_room = 600.0
	_hero.side = 1.0
	_choices = ChoiceList.new()
	_choices.across = true
	_choices.gap = CHOICE_GAP
	_slots = ChoiceList.new()
	_slots.gap = SLOT_GAP
	_slots.turns = PackedFloat32Array([-0.006, 0.005, -0.004, 0.006])
	_back_button = ChoiceKey.new()
	_back_button.setup("Esc", "Indietro")
	_back_button.position = Vector2(1884.0 - _back_button.size.x, 24.0)
	_back_button.pressed.connect(_go_back)
	for list: ChoiceList in [_choices, _slots]:
		list.picked.connect(_pick)
	for part: Control in [_board, _hero, _choices, _slots, _back_button]:
		_screen.add_child(part)


# Una scelta della pagina 1: tasto, nome e una riga sotto.
func _choice(index: int, title: String, note: String, tones: EnamelTones, enabled: bool) -> ChoiceSlab:
	var slab: ChoiceSlab = ChoiceSlab.new()
	slab.key_text = str(index + 1)
	slab.facts = ChoiceFacts.new()
	slab.facts.title = title
	slab.brief = note
	slab.tones = tones
	slab.enabled = enabled
	slab.is_plain = true
	slab.wide = CHOICE_WIDE
	slab.short_tall = CHOICE_TALL
	slab.side = -1.0
	return slab


# I fatti della mossa nel posto k, col prezzo di lasciarla.
func _slot_facts(k: int) -> ChoiceFacts:
	var leaves: bool = _can_leave(k)
	var facts: ChoiceFacts = MoveChoice.slot_facts(_moves[k], _moves[k].element_in(_data, _stage), "" if leaves else MoveChoice.LAST_SIGNATURE, _taken(_moves[k]), move_upgrades, links_config, _gem(_moves[k]))
	if leaves and _signatures[k] == 1:
		facts.tag = MoveChoice.LEAVING_SIGNATURE
	return facts


# Una lastra della pagina 2: la mossa del posto k. Il prezzo non sta fra i numeri: è scritto in rosso.
func _slot(k: int) -> ChoiceSlab:
	var slab: ChoiceSlab = ChoiceSlab.new()
	slab.facts = _slot_facts(k)
	slab.enabled = _can_leave(k)
	var gem: String = ""
	var rows: Array[PackedStringArray] = []
	for row: PackedStringArray in slab.facts.rows:
		if row[0] == PRICE_ROWS[1]:
			gem = row[2]
		elif row[0] != PRICE_ROWS[0]:
			rows.append(row)
	slab.facts.rows = rows
	# Il rombo delle firme non è nel carattere dell'interfaccia: lo dice la parola.
	slab.facts.tag = slab.facts.tag.replace(" ◆", "").replace("◆ ", "")
	var lost: int = _upgrade_times(_moves[k])
	var price: PackedStringArray = PackedStringArray()
	if lost > 0:
		price.append("1 carta" if lost == 1 else "%d carte" % lost)
	if gem != "":
		price.append("la gemma %s" % gem)
	var kind: String = "Firma" if _signatures[k] == 1 else slab.facts.who
	if not slab.enabled:
		slab.brief = "Ultima firma, resta"
	else:
		slab.brief = kind if price.is_empty() else "%s  ·  perde %s" % [kind, " e ".join(price)]
		slab.warning = "" if price.is_empty() else "Perde %s" % " e ".join(price)
	slab.key_text = str(k + 1)
	slab.tones = _move_tones(_moves[k])
	slab.wide = SLOT_WIDE
	slab.short_tall = SLOT_TALL
	slab.line = SLOT_LINE
	slab.line_step = SLOT_LINE_STEP
	slab.side = -1.0
	return slab

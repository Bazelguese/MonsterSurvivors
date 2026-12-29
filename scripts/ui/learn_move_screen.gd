class_name LearnMoveScreen
extends CanvasLayer
## La proposta di una mossa da imparare (sistema Mosse). Si apre dentro una pausa (carte del level-up, evoluzione,
## patto, un premio): il gioco è fermo. Sopra resta il campo, dove il mostro la mossa la prova (CardScene con
## MoveTrial, a cui si dice quale con move_watched); sotto, lo strappo nero con le scritte (LearnBoard). Due pagine:
## 1. "Scintillo può imparare Hot Breath": la lama della mossa nuova, cosa fa, le mosse che ha adesso coi loro numeri
##    (le firme con la gemma) e tre scelte coi tasti 1, 2, 3 o col clic: Impara (solo con un posto libero),
##    Sostituisci (solo se ha una mossa che può lasciare il posto), Rifiuta;
## 2. Sostituisci: le mosse che ha, in fila (tasti 1-4 o clic); quella guardata la prova, e di lei si legge cosa fa, i
##    numeri prima e dopo, cosa si perde. L'ultima firma non si può scegliere (suono del rifiuto). Esc o "Indietro"
##    tornano alla pagina 1. La carta "mossa nuova" coi posti pieni apre subito questa pagina (on_replace_offered).
## Quello che si sceglie lo decide il sistema Mosse: qui si mostra e si mandano i segnali. Finché è aperta ferma tutti
## i tasti del gioco (e delle schermate sotto). Gira a tempo reale.
## Se il mostro non è in campo (è in riserva), o senza CardScene, dietro ci sono i raggi del suo elemento con lui
## grande. I numeri sono quelli della mossa coi suoi potenziamenti, senza le statistiche del mostro: così la mossa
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
## A chi gira la scena: il mostro prova questa mossa.
signal move_watched(monster: int, data: MonsterData, stage: int, move: TechniqueData)

enum Page { NONE, OFFER, REPLACE }

## Per tanti secondi dopo ogni proposta (e ogni pagina) i tasti e i clic non
## scelgono: un tasto premuto un attimo prima non sceglie per sbaglio.
const ACCEPT_DELAY: float = 0.3
const WARNING_TEXT: String = "La mossa che lasci perde ricarica e potenziamenti; se era in coda esce dalla coda e il Focus torna."
## Dove sta il mostro quando non c'è il campo.
const HERO_ROOM: Rect2 = Rect2(560.0, 110.0, 800.0, 540.0)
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
# I potenziamenti presi da ogni mossa in campo (dalla squadra): file della
# mossa e slot del mostro -> {tipo: volte}.
var _squad_files: Array[TechniqueData] = []
var _squad_owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_upgrades: Array = []
var _squad_gems: Array[MoveGemData] = []
var _filmed: bool = false

var _screen: Control
var _board: LearnBoard
var _hero: ChoiceHero
var _back_button: ChoiceKey
# I fatti della mossa nuova, e quelli di ogni mossa che ha.
var _facts: ChoiceFacts
# Presa: di che colore è il lampo.
var _took: bool = false
var _flash_color: Color = Color.WHITE


func _ready() -> void:
	layer = 120
	_build()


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
			_board.press(event)
	# Mentre si sceglie, nessun tasto arriva al gioco né alle schermate sotto.
	get_viewport().set_input_as_handled()


## Da collegare al segnale learning_changed del sistema Mosse.
func on_learning_changed(active: bool) -> void:
	if active or _page == Page.NONE:
		return
	_page = Page.NONE
	_back_button.visible = false
	_hero.visible = false
	if _filmed:
		_board.leave(_flash_color, _took)
	else:
		_board.visible = false


## Da collegare al segnale trial_changed di CardScene: il mostro la sta provando sul campo, che si deve vedere.
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	_filmed = active
	if _page == Page.NONE:
		return  # se ne sta già andando
	_board.is_filmed = active
	_hero.visible = not active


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
	# Un'altra dopo questa: il lampo di quella presa.
	if _page != Page.NONE and _took:
		_board.flash(_flash_color)
	_took = false
	var opens: bool = _page == Page.NONE
	_show_hero(opens)
	_show_offer(opens)
	move_watched.emit(monster, data, stage, move)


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
	return [_free_slots > 0, _leaving_count() > 0, true]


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
	for k: int in _moves.size() if _page == Page.REPLACE else 0:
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


## Per le prove: le scritte e i pezzi, e il mostro quando non c'è il campo.
func board() -> LearnBoard:
	return _board


func hero() -> ChoiceHero:
	return _hero


func is_filmed() -> bool:
	return _filmed


func new_move_facts() -> ChoiceFacts:
	return _facts


## Per le prove: guarda la scelta k della pagina aperta, e quale si guarda.
func look_at_choice(k: int) -> void:
	_board.point(k)


func look() -> int:
	return _board.cursor()


## Per le prove: dove cliccare la scelta k della pagina aperta (pagina 1:
## 0-2; pagina 2: il posto k, o -1 per "Indietro").
func click_point(k: int) -> Vector2:
	if k < 0:
		return _back_button.get_global_rect().get_center()
	return _board.rect_of(k, true).get_center()


func _pick(index: int) -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFER:
		match index:
			0:
				if _free_slots <= 0:
					choice_refused.emit()
					return
				_take(_move)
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
		_take(_move)
		replace_chosen.emit(_moves[index])


# Presa: il lampo è del suo colore.
func _take(move: TechniqueData) -> void:
	_took = true
	_flash_color = _move_tones(move).tones[3]
	choice_changed.emit(true)


func _go_back() -> void:
	if _page == Page.REPLACE and _open_seconds >= ACCEPT_DELAY:
		_show_offer(false)
		move_watched.emit(_monster, _data, _stage, _move)


func _show_offer(restart: bool) -> void:
	_show_page(Page.OFFER)
	var start: int = 0 if _free_slots > 0 else (1 if _leaving_count() > 0 else 2)
	_board.show_offer(header_title(), _left_text, _facts, _move_tones(_move), _owned(), _free_slots, shown_choices(), start, restart)


func _open_replace() -> void:
	_replace_title_text = "Quale mossa lascia il posto a %s?" % _move.display_name
	_show_page(Page.REPLACE)
	var owned: Array[LearnBoard.Owned] = _owned()
	for k: int in owned.size():
		_compare(owned[k], k)
	var free: PackedInt32Array = replaceable_positions()
	_board.show_replace(_replace_title_text, owned, WARNING_TEXT, free[0] if not free.is_empty() else 0)


func _show_page(page: Page) -> void:
	_page = page
	_open_seconds = 0.0
	_back_button.visible = page == Page.REPLACE


# Un'altra scelta guardata: nella pagina 2 prova quella.
func _on_pointed(index: int) -> void:
	if _page == Page.REPLACE and index >= 0 and index < _moves.size():
		move_watched.emit(_monster, _data, _stage, _moves[index])


# Senza il campo: i raggi del suo elemento, e lui.
func _show_hero(opens: bool) -> void:
	if opens:
		_filmed = false
	_board.tones = _tones()
	_board.is_filmed = _filmed
	_hero.visible = not _filmed
	var tones: Array[EnamelTones] = [_tones()]
	_hero.show_one(tones, _data.sprite_at(_stage), "", "", opens)


# Le mosse che ha adesso.
func _owned() -> Array[LearnBoard.Owned]:
	var out: Array[LearnBoard.Owned] = []
	for k: int in _moves.size():
		var one: LearnBoard.Owned = LearnBoard.Owned.new()
		one.name = _moves[k].display_name
		one.is_signature = _signatures[k] == 1
		one.tones = _move_tones(_moves[k])
		one.leaves = _can_leave(k)
		for row: PackedStringArray in _numbers(_moves[k]):
			one.numbers.append("%s %s" % [row[0].to_lower(), row[1]])
		out.append(one)
	return out


# Pagina 2: cosa fa la mossa nel posto k, i numeri prima e dopo, cosa si perde.
func _compare(one: LearnBoard.Owned, k: int) -> void:
	one.facts = _slot_facts(k)
	one.facts.tag = one.facts.tag.replace(" ◆", "").replace("◆ ", "")
	var was: Array[PackedStringArray] = _numbers(_moves[k])
	var now: Array[PackedStringArray] = _numbers(_move)
	for pair: Array in [[now, was, 2], [was, now, 1]]:
		for row: PackedStringArray in pair[0]:
			if one.compare.any(func(told: PackedStringArray) -> bool: return told[0] == row[0]):
				continue
			var other: String = "—"
			for found: PackedStringArray in pair[1]:
				if found[0] == row[0]:
					other = found[1]
			one.compare.append(PackedStringArray([row[0], other, row[1]] if pair[2] == 2 else [row[0], row[1], other]))
	# Prima il danno, in fondo la ricarica.
	for n: int in one.compare.size():
		if one.compare[n][0] == "RICARICA":
			one.compare.append(one.compare.pop_at(n))
			break
	var price: PackedStringArray = PackedStringArray()
	var cards: int = _upgrade_times(_moves[k])
	if cards > 0:
		price.append("1 carta" if cards == 1 else "%d carte" % cards)
	if _gem(_moves[k]) != null:
		price.append("la gemma %s" % _gem(_moves[k]).display_name)
	if not one.leaves:
		one.price = "È la sua ultima firma: resta."
	elif not price.is_empty():
		one.price = "Perde %s." % " e ".join(price)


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
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	# Prende i clic e copre quello che c'è sotto.
	_board = LearnBoard.new()
	_board.visible = false
	_board.picked.connect(_pick)
	_board.pointed.connect(_on_pointed)
	_hero = ChoiceHero.new()
	_hero.room = HERO_ROOM
	_hero.visible = false
	_back_button = ChoiceKey.new()
	_back_button.setup("Esc", "Indietro")
	_back_button.position = Vector2(1896.0 - _back_button.size.x, 4.0)
	_back_button.visible = false
	_back_button.pressed.connect(_go_back)
	_screen.add_child(_board)
	_board.add_child(_hero)
	_board.move_child(_hero, 1)
	_screen.add_child(_back_button)


# I fatti della mossa nel posto k, col prezzo di lasciarla.
func _slot_facts(k: int) -> ChoiceFacts:
	var leaves: bool = _can_leave(k)
	var facts: ChoiceFacts = MoveChoice.slot_facts(_moves[k], _moves[k].element_in(_data, _stage), "" if leaves else MoveChoice.LAST_SIGNATURE, _taken(_moves[k]), move_upgrades, links_config, _gem(_moves[k]))
	if leaves and _signatures[k] == 1:
		facts.tag = MoveChoice.LEAVING_SIGNATURE
	return facts

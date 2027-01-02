class_name ZonesPrizeScreen
extends CanvasLayer
## La scelta di un premio delle roccaforti (prova sulla brughiera). Dal 2027-01-02 si gira accanto alla sua luce
## (docs/superpowers/specs/2027-01-02-premi-dove-si-gioca-design.md): la schermata dice al regista cosa si guarda
## (watched, PrizeFilm) e quando la scena è pronta mostra le scritte, le stesse del patto (PactBoard): una lama per
## mostro; per le Mosse scordate, poi, una lama per mossa, che il mostro prova lì. Chi preme prima le fa solo comparire.
## Scelto, si aspetta che la luce gli entri addosso (on_given) e solo allora il premio è suo. Senza la scena (un
## passaggio, dove non c'è nessuna luce) dietro restano i raggi. Esc torna indietro, o lascia il premio acceso. Si guarda
## col mouse, A/D, W/S o le frecce; clic, numero o Invio prende. Tempo reale; chi applica la scelta è ZonesPrizes.

signal monster_picked(monster: int)
signal move_picked(monster: int, move: TechniqueData)
signal place_picked(in_field: bool)
signal left
signal choice_changed(added: bool)
signal choice_refused
## Al regista: cosa si guarda adesso; non si vuole aspettare; questo è scelto.
signal watched(look: PrizeLook)
signal hurried
signal accepted

@export var config: ZonesConfig
@export var stats_config: MonsterStatsConfig
@export var links_config: LinksConfig

enum Page { CLOSED, WHO, MOVE, PLACE }

const ACCEPT_DELAY: float = 0.3
const KEY_RIGHT: float = 1890.0
const KEY_HIGH: float = 6.0
const KEY_GAP: float = 14.0
const KEYS_SECONDS: float = 0.2
const LATER_TEXT: String = "Più tardi: la luce resta"
const FULL_TEXT: String = "Coi posti pieni scegli poi quale lascia."

var _page: Page = Page.CLOSED
var _open_seconds: float = 0.0
var _prize: ZonesPrizeData
# Dov'è la luce (INF = non ce n'è una).
var _at: Vector2 = Vector2.INF
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _blocked: PackedStringArray = PackedStringArray()
var _levels: int = 0
var _forgotten: Array = []
var _coming: Array = []
var _monster: int = 0
var _moves: Array[TechniqueData] = []
# Chi entrerebbe in campo (null = nessuno) e il suo numero in squadra.
var _entering: MonsterData
var _entering_slot: int = -1
var _reserve: PackedInt32Array = PackedInt32Array()
var _facts: Array[ChoiceFacts] = []
var _items: Array[PactBoard.Item] = []
var _looked: int = 0
# La scena si gira; le scritte si possono leggere; cosa aprire quando si potrà; cosa dare quando la luce è arrivata.
var _filmed: bool = false
var _ready_to_read: bool = true
var _opening: Callable = Callable()
var _giving: Callable = Callable()
var _screen: Control
var _board: PactBoard
var _back: ChoiceKey


func _ready() -> void:
	layer = 117
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_board = PactBoard.new()
	_board.picked.connect(_pick)
	_board.pointed.connect(_on_pointed)
	_screen.add_child(_board)
	_back = ChoiceKey.new()
	_back.pressed.connect(_go_back)
	_back.visible = false
	_screen.add_child(_back)
	_screen.visible = false


func _process(delta: float) -> void:
	_open_seconds += delta
	if _page == Page.CLOSED:
		return
	_back.modulate.a = move_toward(_back.modulate.a, 1.0 if _ready_to_read else 0.0, delta / KEYS_SECONDS)


func _input(event: InputEvent) -> void:
	var waits: bool = not _ready_to_read or _giving.is_valid()
	if not (event is InputEventKey or event is InputEventMouseButton) or (_page == Page.CLOSED and not _giving.is_valid()):
		return
	if waits:
		# La scena non ha ancora finito: il primo tasto la fa solo finire.
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and _open_seconds >= ACCEPT_DELAY:
			hurried.emit()
		return
	if not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	for k: int in choice_count():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return
	if event.is_action_pressed(&"pact_back"):
		_go_back()
	else:
		_board.press(event)


# --- Collegamenti -----------------------------------------------------------------------

## Da collegare al segnale spot_told dei premi, prima di ogni offerta.
func on_spot_told(at: Vector2) -> void:
	_at = at


func on_field_changed(_field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_reserve = reserve


func on_stages_offered(prize: ZonesPrizeData, squad: Array[MonsterData], stages: PackedInt32Array, blocked: PackedStringArray, levels: int) -> void:
	_prize = prize
	_squad = squad
	_stages = stages
	_blocked = blocked
	_levels = levels
	_show_who(true)


func on_moves_offered(prize: ZonesPrizeData, squad: Array[MonsterData], stages: PackedInt32Array, blocked: PackedStringArray, forgotten: Array, coming: Array) -> void:
	_prize = prize
	_squad = squad
	_stages = stages
	_blocked = blocked
	_levels = 0
	_forgotten = forgotten
	_coming = coming
	_show_who(true)


## Un posto in più: in campo o in riserva.
func on_places_offered(prize: ZonesPrizeData, entering: MonsterData, stage: int, field_places: int, reserve_places: int, more_field: bool, more_reserve: bool) -> void:
	_prize = prize
	_entering = entering
	_entering_slot = _reserve[0] if entering != null and not _reserve.is_empty() else -1
	_stages = PackedInt32Array([stage, stage])
	_blocked = PackedStringArray(["" if more_field else "Già al massimo", "" if more_reserve else "Già al massimo"])
	_begin_page(Page.PLACE)
	for k: int in 2:
		var have: int = [field_places, reserve_places][k]
		var is_free: bool = _blocked[k].is_empty()
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = _blocked[k] if not is_free else ("Combatte" if k == 0 else "Aspetta")
		facts.title = ["In campo", "In riserva"][k]
		if is_free:
			facts.add_row("Posti", str(have), str(have + 1))
			facts.sentence = "Per il prossimo patto." if k == 1 else ("Entra subito %s." % entering.name_at(stage) if entering != null else "Resta vuoto fino al prossimo patto.")
		else:
			facts.add_row("Posti", "", str(have))
			facts.sentence = "Qui di posti non se ne possono più aggiungere."
		var joins: bool = k == 0 and entering != null and is_free
		_add(facts, entering.sprite_at(stage) if joins else null, Enamel.tinted(prize.color if k == 0 else prize.color.darkened(0.35)), is_free)
	_show_page("Un posto in più: dove?", 0 if more_field else 1, true)


## Da collegare al segnale prize_filmed_changed di CardScene: la scena si gira, o non si gira più.
func on_filmed_changed(active: bool) -> void:
	_filmed = active
	if _page == Page.CLOSED:
		return  # se ne sta già andando
	_board.is_filmed = active
	if not active:
		on_ready_changed(true)


## Da collegare al segnale prize_ready_changed di CardScene: adesso si può leggere, o si sta ancora guardando.
func on_ready_changed(active: bool) -> void:
	_ready_to_read = active
	if active and _opening.is_valid():
		var opens: Callable = _opening
		_opening = Callable()
		opens.call()


## Da collegare al segnale prize_given di CardScene: la luce è arrivata.
func on_given() -> void:
	if _giving.is_valid():
		var gives: Callable = _giving
		_giving = Callable()
		gives.call()


## Per le prove e la partita automatica: la pagina aperta, le scelte, chi si può prendere.
func page() -> Page:
	return _page


func facts() -> Array[ChoiceFacts]:
	return _facts


func items() -> Array[PactBoard.Item]:
	return _items


func choice_count() -> int:
	return _items.size() if _page != Page.CLOSED else 0


func look() -> int:
	return _looked


func look_at_choice(k: int) -> void:
	_board.point(k)


## Le scritte ci sono, e un tasto sceglie.
func is_ready_to_pick() -> bool:
	return _page != Page.CLOSED and _ready_to_read and _open_seconds >= ACCEPT_DELAY


## Scelto: la luce sta andando da lui.
func is_giving() -> bool:
	return _giving.is_valid()


func board() -> PactBoard:
	return _board


func shown_keys() -> Array[ChoiceKey]:
	return [_back]


func moves() -> Array[TechniqueData]:
	return _moves


func can_pick(index: int) -> bool:
	return _page == Page.MOVE or _blocked[index].is_empty()


# --- Pagine -----------------------------------------------------------------------------

func _show_who(restart: bool) -> void:
	_begin_page(Page.WHO)
	for k: int in _squad.size():
		var is_free: bool = _blocked[k].is_empty()
		var grows: bool = _levels == 0 and _prize.kind == ZonesPrizeData.Kind.EVOLUTION and _stages[k] + 1 < _squad[k].stages.size()
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "In campo" if is_free else _blocked[k]
		facts.who = "Stadio %d" % (_stages[k] + 1)
		facts.title = _squad[k].name_at(_stages[k])
		if _prize.kind == ZonesPrizeData.Kind.MOVES:
			facts.add_row("Scordate", "", str((_forgotten[k] as Array).size()))
			facts.add_row("Da imparare", "", str((_coming[k] as Array).size()))
			facts.sentence = "Impara una mossa adesso." if is_free else ""
		elif _levels > 0:
			facts.add_row("Livelli", "", "+%d" % _levels)
			facts.sentence = "Sale di %d livelli." % _levels
		elif grows:
			facts.add_row("Stadio", str(_stages[k] + 1), str(_stages[k] + 2))
			facts.add_row("Statistiche", "", stats_config.evolution_text(1))
			facts.sentence = "Diventa %s." % _squad[k].name_at(_stages[k] + 1)
		else:
			facts.sentence = "Non può crescere ancora."
		_add(facts, _squad[k].sprite_at(_stages[k] + 1 if grows and is_free else _stages[k]), Enamel.element(_squad[k].primary_type), is_free)
		if is_free and grows:
			_items[k].lines.append(["Cresce senza aspettare. La strada la scegli subito dopo.", Enamel.CONFIG.paper])
		elif is_free and _prize.kind == ZonesPrizeData.Kind.MOVES:
			_items[k].lines.append([FULL_TEXT, Enamel.CONFIG.paper])
	var first: int = maxi(_blocked.find(""), 0)
	_show_page(_question(), _monster if not restart and _blocked[_monster].is_empty() else first, restart)


func _question() -> String:
	if _prize.kind == ZonesPrizeData.Kind.MOVES:
		return "Chi impara una mossa?"
	return "Chi sale di %d livelli?" % _levels if _levels > 0 else "Chi evolve subito?"


func _show_moves(monster: int) -> void:
	_monster = monster
	_begin_page(Page.MOVE)
	_moves.clear()
	_moves.append_array(_forgotten[monster])
	var lost: int = _moves.size()
	_moves.append_array(_coming[monster])
	_moves.resize(mini(_moves.size(), config.prize_moves))
	for k: int in _moves.size():
		var move: TechniqueData = _moves[k]
		var element: TypeData = move.element_in(_squad[monster], _stages[monster])
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "Scordata" if k < lost else "Non ancora arrivata"
		facts.who = element.display_name if element != null else ""
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		facts.sentence = (facts.who + " · " if facts.who != "" else "") + TechniqueInfo.describe(move, element)
		facts.duel = MoveChoice.notes(move, links_config)
		_add(facts, _squad[monster].sprite_at(_stages[monster]), Enamel.element(element) if element != null else Enamel.CONFIG.iron, true)
		var item: PactBoard.Item = _items[k]
		var notes: PackedStringArray = ChoiceSlab.split_notes(facts.duel)
		for n: int in 2:
			if notes[n] != "":
				item.lines.append([notes[n].replace("\n", " · "), [item.tones.tones[4], Enamel.CONFIG.bright][n]])
		item.spare = FULL_TEXT
	_show_page("Quale mossa impara %s?" % _squad[monster].name_at(_stages[monster]), 0, false)


func _begin_page(page_now: Page) -> void:
	_page = page_now
	_facts = []
	_items = []


# Una scelta: i suoi fatti, e una lama. Chi non si può scegliere è spento, e dice perché.
func _add(facts: ChoiceFacts, picture: Texture2D, tones: EnamelTones, enabled: bool) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var item: PactBoard.Item = PactBoard.Item.new()
	item.key = str(_items.size() + 1)
	item.name = facts.title
	item.tones = tones if enabled else colors.off
	item.picture = picture
	if not enabled:
		item.lines.append([facts.tag, colors.bright])
	if facts.sentence != "" and not (_page == Page.WHO and not enabled):
		item.lines.append([facts.sentence, colors.paper if _page != Page.WHO else colors.bright])
	if enabled:
		for row: PackedStringArray in facts.rows:
			item.numbers.append(PackedStringArray([row[0].to_lower(), row[1], row[2]]))
	elif _page == Page.PLACE:
		item.numbers.append(PackedStringArray(["posti", "", facts.rows[0][2]]))
	var about: PackedStringArray = PackedStringArray()
	if _page == Page.WHO:
		about.append(facts.who.to_lower())
	if enabled:
		about.append(facts.tag.to_lower())
	if not about.is_empty():
		item.aside.append([" · ".join(about), ChoiceSlab.DIM])
	if _page != Page.MOVE:
		item.spare = _prize.sentence
	_facts.append(facts)
	_items.append(item)


# Chiede la scena al regista; quando si può leggere (subito, se non c'è) arrivano le scritte.
func _show_page(title: String, start: int, restart: bool) -> void:
	_looked = start
	_open_seconds = 0.0 if restart else ACCEPT_DELAY * 0.5
	_screen.visible = true
	_back.visible = true
	_back.setup("Esc", "Indietro" if _page == Page.MOVE else (LATER_TEXT if _at.is_finite() else "Lascia stare"))
	_back.position = Vector2(KEY_RIGHT - _back.size.x, KEY_HIGH)
	_board.title_room = _back.position.x - FieldBoard.TITLE_AT.x - KEY_GAP * 2.0
	var items_now: Array[PactBoard.Item] = _items
	_opening = func() -> void: _board.open(title, items_now, start, restart or _filmed, false)
	if restart:
		_ready_to_read = true
		_back.modulate.a = 0.0
	_tell_look()
	_board.is_filmed = _filmed
	if _ready_to_read:
		on_ready_changed(true)
	else:
		_board.leave(_prize.color, not restart)


# Cosa si guarda: lo sente il regista.
func _tell_look() -> void:
	var look_now: PrizeLook = PrizeLook.new()
	look_now.page = {Page.WHO: PrizeLook.Page.WHO, Page.MOVE: PrizeLook.Page.MOVES, Page.PLACE: PrizeLook.Page.PLACE}[_page]
	look_now.at = _at
	look_now.tint = _prize.color
	look_now.index = _looked
	look_now.count = _items.size()
	look_now.can = can_pick(_looked)
	if _page == Page.PLACE:
		look_now.in_field = _looked == 0
		if look_now.in_field and look_now.can:
			look_now.monster = _entering_slot
			look_now.line = _entering
			look_now.stage = _stages[0]
	else:
		look_now.monster = _monster if _page == Page.MOVE else _looked
		look_now.line = _squad[look_now.monster]
		look_now.stage = _stages[look_now.monster]
	if _page == Page.MOVE:
		look_now.move = _moves[_looked]
	elif _page == Page.WHO and look_now.can:
		if _prize.kind == ZonesPrizeData.Kind.MOVES:
			look_now.ghost_stage = look_now.stage
			look_now.gestures.append_array(_forgotten[_looked])
			look_now.gestures.append_array(_coming[_looked])
		elif _levels == 0:
			look_now.ghost_stage = look_now.stage + 1
	watched.emit(look_now)


func _on_pointed(k: int) -> void:
	if k == _looked or _page == Page.CLOSED or k < 0 or k >= _items.size():
		return
	_looked = k
	_tell_look()


func _pick(index: int) -> void:
	if not is_ready_to_pick() or index < 0 or index >= choice_count():
		return
	_board.point(index)
	if not can_pick(index):
		choice_refused.emit()
		return
	choice_changed.emit(true)
	if _page == Page.MOVE:
		var monster: int = _monster
		var move: TechniqueData = _moves[index]
		_give(func() -> void: move_picked.emit(monster, move))
	elif _page == Page.PLACE:
		_give(func() -> void: place_picked.emit(index == 0))
	elif _prize.kind == ZonesPrizeData.Kind.MOVES:
		_show_moves(index)
	else:
		_give(func() -> void: monster_picked.emit(index))


# Scelto: le scritte se ne vanno, e il premio si dà quando la luce è arrivata da lui.
func _give(gives: Callable) -> void:
	_shut(true)
	if not _filmed:
		gives.call()
		return
	_giving = gives
	_open_seconds = 0.0
	accepted.emit()


func _shut(flashes: bool) -> void:
	_page = Page.CLOSED
	_opening = Callable()
	_back.visible = false
	if _filmed:
		_board.leave(_prize.color, flashes)
	else:
		_screen.visible = false


func _go_back() -> void:
	if not is_ready_to_pick():
		return
	choice_changed.emit(false)
	if _page == Page.MOVE:
		_show_who(false)
	else:
		_shut(false)
		left.emit()

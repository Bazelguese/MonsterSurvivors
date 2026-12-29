class_name ZonesPrizeScreen
extends CanvasLayer
## La scelta di un premio delle roccaforti (prova sulla brughiera), nella veste smalto dal passo S6: una
## figurina per mostro (ZonesPrizeBoard); per le Mosse scordate, poi, la figurina scelta resta a sinistra e
## accanto c'è una lastra per mossa. Esc torna indietro, o lascia il premio acceso. Si guarda col mouse, A/D,
## W/S o le frecce; clic, numero o Invio prende. Gira a tempo reale; chi applica la scelta è ZonesPrizes.

signal monster_picked(monster: int)
signal move_picked(monster: int, move: TechniqueData)
signal place_picked(in_field: bool)
signal left
signal choice_changed(added: bool)
signal choice_refused

@export var config: ZonesConfig
@export var stats_config: MonsterStatsConfig
@export var links_config: LinksConfig

enum Page { CLOSED, WHO, MOVE, PLACE }

const MOVES_AT: Vector2 = Vector2(716.0, 164.0)
const MOVE_WIDE: float = 1140.0
const MOVE_TALL: float = 88.0
const MOVE_GAP: float = 22.0
const MOVE_LINE: int = 26
const MOVE_STEP: float = 30.0
const STAGGER: float = 0.06
const ACCEPT_DELAY: float = 0.3
const BACK_AT: Vector2 = Vector2(1866.0, 970.0)

var _page: Page = Page.CLOSED
var _open_seconds: float = 0.0
var _prize: ZonesPrizeData
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _blocked: PackedStringArray = PackedStringArray()
var _levels: int = 0
var _forgotten: Array = []
var _coming: Array = []
var _monster: int = 0
var _moves: Array[TechniqueData] = []
# Chi entrerebbe in campo (null = nessuno) e il suo stadio.
var _entering: MonsterData
var _facts: Array[ChoiceFacts] = []
var _entries: Array[ZonesPrizeBoard.Entry] = []
var _screen: Control
var _board: ZonesPrizeBoard
var _list: ChoiceList
var _back: ChoiceKey


func _ready() -> void:
	layer = 116
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_screen.add_child(ChoiceVeil.new())
	_board = ZonesPrizeBoard.new()
	_board.picked.connect(_pick)
	_screen.add_child(_board)
	_list = ChoiceList.new()
	_list.gap = MOVE_GAP
	_list.turns = MoveSlab.TURNS
	_list.picked.connect(_pick)
	_screen.add_child(_list)
	_back = ChoiceKey.new()
	_back.pressed.connect(_go_back)
	_screen.add_child(_back)
	_screen.visible = false


func _process(delta: float) -> void:
	if _page != Page.CLOSED:
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if _page == Page.CLOSED or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	if _list.press(event) if _page == Page.MOVE else _board.press(event):
		return
	for k: int in choice_count():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return
	if event.is_action_pressed(&"pact_back"):
		_go_back()


# --- Collegamenti -----------------------------------------------------------------------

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
	_monster = 0
	_stages = PackedInt32Array([stage, stage])
	_blocked = PackedStringArray(["" if more_field else "Già al massimo", "" if more_reserve else "Già al massimo"])
	_page = Page.PLACE
	_facts = []
	_entries = []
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
		var joins: bool = k == 0 and entering != null and is_free
		_add(facts, entering.sprite_at(stage) if joins else null, Enamel.element(entering.primary_type) if joins else Enamel.tinted(prize.color), is_free)
		_entries[k].full.append(["posti %d › %d" % [have, have + 1] if is_free else "posti %d" % have, Enamel.CONFIG.bright])
	_board.fill(_entries, "Dove?", prize.display_name, prize.sentence, 0 if more_field else 1, true)
	_back.setup("Esc", "Dopo")
	_open(true)


## Per le prove e la partita automatica: la pagina aperta, le fasce, chi si può scegliere.
func page() -> Page:
	return _page


func facts() -> Array[ChoiceFacts]:
	return _facts


func choice_count() -> int:
	return _facts.size() if _page != Page.CLOSED else 0


func look_at_choice(k: int) -> void:
	if _page == Page.MOVE:
		_list.point(k)
	else:
		_board.point(k)


func board() -> ZonesPrizeBoard:
	return _board


func slabs() -> Array[ChoiceSlab]:
	return _list.slabs()


func slab_place(k: int) -> Vector2:
	return _list.place_of(k)


func shown_keys() -> Array[ChoiceKey]:
	return [_back]


func moves() -> Array[TechniqueData]:
	return _moves


func can_pick(index: int) -> bool:
	return _page == Page.MOVE or _blocked[index].is_empty()


# --- Pagine -----------------------------------------------------------------------------

func _show_who(restart: bool) -> void:
	_page = Page.WHO
	_facts = []
	_entries = []
	for k: int in _squad.size():
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "In campo" if _blocked[k].is_empty() else _blocked[k]
		facts.who = "Stadio %d" % (_stages[k] + 1)
		facts.title = _squad[k].name_at(_stages[k])
		if _prize.kind == ZonesPrizeData.Kind.MOVES:
			facts.add_row("Scordate", "", str((_forgotten[k] as Array).size()))
			facts.add_row("Da imparare", "", str((_coming[k] as Array).size()))
			facts.sentence = "Impara una mossa adesso."
		elif _levels > 0:
			facts.add_row("Livelli", "", "+%d" % _levels)
			facts.sentence = "Sale di %d livelli." % _levels
		elif _stages[k] + 1 < _squad[k].stages.size():
			facts.add_row("Stadio", str(_stages[k] + 1), str(_stages[k] + 2))
			facts.add_row("Statistiche", "", stats_config.evolution_text(1))
			facts.sentence = "Diventa %s." % _squad[k].name_at(_stages[k] + 1)
		else:
			facts.sentence = "Non può crescere ancora."
		var grows: bool = _prize.kind == ZonesPrizeData.Kind.EVOLUTION and _levels == 0 and _stages[k] + 1 < _squad[k].stages.size() and _blocked[k].is_empty()
		_add(facts, _squad[k].sprite_at(_stages[k]), Enamel.element(_squad[k].primary_type), _blocked[k].is_empty())
		if grows:
			_entries[k].after = _squad[k].sprite_at(_stages[k] + 1)
			_entries[k].after_name = _squad[k].name_at(_stages[k] + 1)
			_entries[k].full.push_front(["era %s" % _squad[k].name_at(_stages[k]), Enamel.CONFIG.bright])
	var first: int = maxi(_blocked.find(""), 0)
	_board.fill(_entries, _question(), _prize.display_name, _prize.sentence, _monster if not restart and _blocked[_monster].is_empty() else first, restart)
	_back.setup("Esc", "Dopo")
	_open(restart)


func _question() -> String:
	if _prize.kind == ZonesPrizeData.Kind.MOVES:
		return "Chi impara una mossa?"
	return "Chi sale di %d livelli?" % _levels if _levels > 0 else "Chi evolve subito?"


func _show_moves(monster: int) -> void:
	_monster = monster
	_page = Page.MOVE
	_facts = []
	_moves.clear()
	_moves.append_array(_forgotten[monster])
	var lost: int = _moves.size()
	_moves.append_array(_coming[monster])
	_moves.resize(mini(_moves.size(), config.prize_moves))
	var all: Array[ChoiceSlab] = []
	for k: int in _moves.size():
		var move: TechniqueData = _moves[k]
		var element: TypeData = move.element_in(_squad[monster], _stages[monster])
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "Scordata" if k < lost else "Non ancora arrivata"
		facts.who = element.display_name if element != null else ""
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))
		facts.duel = MoveChoice.notes(move, links_config)
		_facts.append(facts)
		var slab: ChoiceSlab = ChoiceSlab.new()
		slab.key_text = str(k + 1)
		slab.tones = Enamel.element(element) if element != null else Enamel.CONFIG.iron
		slab.facts = facts
		slab.brief = "%s  ·  %s" % [facts.who, facts.tag.to_lower()] if facts.who != "" else facts.tag
		slab.wide = MOVE_WIDE
		slab.short_tall = MOVE_TALL
		slab.line = MOVE_LINE
		slab.line_step = MOVE_STEP
		all.append(slab)
	var name_now: String = _squad[monster].name_at(_stages[monster])
	var one: ZonesPrizeBoard.Entry = _entries[monster]
	one.full = [["impara una mossa", Enamel.CONFIG.paper]]
	_board.fill([one] as Array[ZonesPrizeBoard.Entry], "Quale mossa?", _prize.display_name, "%s la impara subito; coi posti pieni scegli poi quale lascia." % name_now, 0, false, true)
	_list.fill(all, MOVES_AT, 0, STAGGER)
	_back.setup("Esc", "Indietro")
	_open(false)


func _open(restart: bool) -> void:
	_open_seconds = 0.0 if restart else ACCEPT_DELAY * 0.5
	_screen.visible = true
	_list.visible = _page == Page.MOVE
	if _page != Page.MOVE:
		_list.clear()
	_back.position = BACK_AT - Vector2(_back.size.x, 0.0)


func _shut() -> void:
	_page = Page.CLOSED
	_screen.visible = false


func _pick(index: int) -> void:
	if _page == Page.CLOSED or _open_seconds < ACCEPT_DELAY or index < 0 or index >= choice_count():
		return
	if not can_pick(index):
		choice_refused.emit()
		return
	choice_changed.emit(true)
	if _page == Page.MOVE:
		_shut()
		move_picked.emit(_monster, _moves[index])
	elif _page == Page.PLACE:
		_shut()
		place_picked.emit(index == 0)
	elif _prize.kind == ZonesPrizeData.Kind.MOVES:
		_show_moves(index)
	else:
		_shut()
		monster_picked.emit(index)


func _go_back() -> void:
	if _page == Page.CLOSED or _open_seconds < ACCEPT_DELAY:
		return
	choice_changed.emit(false)
	if _page == Page.MOVE:
		_show_who(false)
	else:
		_shut()
		left.emit()


# --- Pezzi ------------------------------------------------------------------------------

# Una figurina: i suoi fatti, detti in breve sotto la lama; quella guardata li dice tutti.
func _add(facts: ChoiceFacts, picture: Texture2D, tones: EnamelTones, enabled: bool) -> void:
	_facts.append(facts)
	var colors: EnamelConfig = Enamel.CONFIG
	var one: ZonesPrizeBoard.Entry = ZonesPrizeBoard.Entry.new()
	one.name = facts.title
	one.picture = picture
	one.tones = tones
	one.enabled = enabled
	var numbers: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in facts.rows:
		if _page == Page.WHO:
			numbers.append("%s %s%s" % [row[0].to_lower(), row[1] + " › " if row[1] != "" else "", row[2]])
	if not enabled:
		one.short.append([facts.tag, colors.bright])
		one.full.append([facts.tag, colors.bright])
		if facts.who != "":
			one.full.append([facts.who.to_lower(), colors.paper])
	else:
		one.short.append([facts.sentence.trim_suffix("."), Color(0.9, 0.88, 0.94)])
		if facts.who != "" and not facts.rows.any(func(row: PackedStringArray) -> bool: return row[0] == "Stadio"):
			numbers.insert(0, facts.who.to_lower())
		# "Diventa X" lo dice già il nome sulla lama; per i posti la frase serve.
		if _page == Page.PLACE:
			one.full.append([facts.sentence, colors.paper])
	if not numbers.is_empty() and enabled:
		one.full.append([" · ".join(numbers), colors.paper])
	_entries.append(one)

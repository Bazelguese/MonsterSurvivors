class_name ZonesPrizeScreen
extends CanvasLayer
## La scelta di un premio delle roccaforti (prova sulla brughiera), nello stile delle
## altre schermate: a sinistra il poster del mostro in evidenza, a destra una fascia per
## mostro; per le Mosse scordate, poi, una fascia per mossa. Esc torna indietro, o
## lascia il premio acceso. Gira a tempo reale; chi applica la scelta è ZonesPrizes.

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

const CARDS_AT: Vector2 = Vector2(-230.0, 216.0)
const CARD_WIDTH: float = 1040.0
const CARD_STEP: float = 26.0
const CARD_GAP: float = 8.0
const SLIM_FROM: int = 5
const STAGGER: float = 0.06
const ACCEPT_DELAY: float = 0.3
const VEIL: Color = Color(0.03, 0.04, 0.08, 0.9)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0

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
var _screen: Control
var _veil: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _back: ChoiceMini
var _ribbons: Array[ChoiceRibbon] = []


func _ready() -> void:
	layer = 116
	_screen = _layer_of(Control.new(), self)
	_screen.theme = ElectricUi.theme()
	_veil = _layer_of(Control.new(), _screen)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.draw.connect(_draw_veil)
	_poster = _layer_of(ChoicePoster.new(), _screen)
	_header = _layer_of(ChoiceHeader.new(), _screen)
	_cards = _layer_of(Control.new(), _screen)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.resized.connect(_place)
	_back = ChoiceMini.new()
	_back.pressed.connect(_go_back)
	_screen.add_child(_back)
	_screen.visible = false


func _layer_of(sheet: Control, parent: Node) -> Control:
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sheet)
	return sheet


func _process(delta: float) -> void:
	if _page != Page.CLOSED:
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if _page == Page.CLOSED or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	for k: int in _ribbons.size():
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
	_clear()
	for k: int in 2:
		var have: int = [field_places, reserve_places][k]
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = _blocked[k] if not _blocked[k].is_empty() else ("Combatte" if k == 0 else "Aspetta")
		facts.title = ["In campo", "In riserva"][k]
		if _blocked[k].is_empty():
			facts.add_row("Posti", str(have), str(have + 1))
		else:
			facts.add_row("Posti", "", str(have))
		if _blocked[k].is_empty():
			facts.sentence = "Per il prossimo patto." if k == 1 else ("Entra subito %s." % entering.name_at(stage) if entering != null else "Resta vuoto fino al prossimo patto.")
		_add(k, prize.color, facts, false, _blocked[k].is_empty())
	_place()
	_header.announce(prize.display_name, "Dove? · clic o tasti 1-2", true, ChoiceHeader.NORMAL_SIZE, 190.0)
	_back.setup("Esc", "Dopo")
	_open(true)
	_light(0 if more_field else 1)


## Per le prove e la partita automatica: la pagina aperta, le fasce, chi si può scegliere.
func page() -> Page:
	return _page


func ribbons() -> Array[ChoiceRibbon]:
	return _ribbons


func moves() -> Array[TechniqueData]:
	return _moves


func can_pick(index: int) -> bool:
	return _page == Page.MOVE or _blocked[index].is_empty()


# --- Pagine -----------------------------------------------------------------------------

func _show_who(restart: bool) -> void:
	_page = Page.WHO
	_clear()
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
			facts.add_row("Statistiche", "", "+%d%%" % roundi(stats_config.evolution_jump * 100.0))
			facts.sentence = "Diventa %s." % _squad[k].name_at(_stages[k] + 1)
		else:
			facts.sentence = "Non può crescere ancora."
		_add(k, _squad[k].primary_type.color, facts, _squad.size() >= SLIM_FROM, _blocked[k].is_empty())
	_place()
	_header.announce(_prize.display_name, "%s · clic o tasti 1-%d" % [_question(), _squad.size()], restart, ChoiceHeader.NORMAL_SIZE, 190.0)
	_back.setup("Esc", "Dopo")
	_open(restart)
	var first: int = maxi(_blocked.find(""), 0)
	_light(_monster if not restart and _blocked[_monster].is_empty() else first)


func _question() -> String:
	if _prize.kind == ZonesPrizeData.Kind.MOVES:
		return "Chi impara una mossa?"
	return "Chi sale di %d livelli?" % _levels if _levels > 0 else "Chi evolve subito?"


func _show_moves(monster: int) -> void:
	_monster = monster
	_page = Page.MOVE
	_clear()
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
		facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))
		facts.duel = MoveChoice.notes(move, links_config)
		_add(k, element.color if element != null else _prize.color, facts, true, true)
	_place()
	_header.announce("Quale mossa?", "%s la impara subito; coi posti pieni scegli poi quale lascia" % _squad[monster].name_at(_stages[monster]), false, ChoiceHeader.NORMAL_SIZE, 190.0)
	_back.setup("Esc", "Indietro")
	_open(false)
	_light(0)


func _open(restart: bool) -> void:
	_open_seconds = 0.0 if restart else ACCEPT_DELAY * 0.5
	_screen.visible = true
	_place()


func _shut() -> void:
	_page = Page.CLOSED
	_screen.visible = false


func _pick(index: int) -> void:
	if _page == Page.CLOSED or _open_seconds < ACCEPT_DELAY or index >= _ribbons.size():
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

func _add(index: int, color: Color, facts: ChoiceFacts, slim: bool, enabled: bool) -> void:
	var ribbon: ChoiceRibbon = ChoiceRibbon.new()
	ribbon.ribbon_width = CARD_WIDTH
	ribbon.compact = true
	ribbon.slim = slim
	ribbon.setup(str(index + 1), color, null, facts, index * STAGGER)
	ribbon.enabled = enabled
	ribbon.pressed.connect(func() -> void: _pick(index))
	ribbon.mouse_entered.connect(func() -> void: _light(index))
	_cards.add_child(ribbon)
	_ribbons.append(ribbon)


func _clear() -> void:
	for ribbon: ChoiceRibbon in _ribbons:
		_cards.remove_child(ribbon)
		ribbon.queue_free()
	_ribbons.clear()


func _place() -> void:
	var y: float = CARDS_AT.y
	for k: int in _ribbons.size():
		_ribbons[k].position = Vector2(_cards.size.x * 0.5 + CARDS_AT.x + CARD_STEP * k, y)
		y += _ribbons[k].size.y + CARD_GAP
	if _back != null:
		_back.position = _header.mini_position(_back.size)


# Il poster mostra il mostro in evidenza; per l'Evoluzione, com'è adesso e come diventa.
func _light(index: int) -> void:
	for k: int in _ribbons.size():
		_ribbons[k].lit = k == index
	if _page == Page.PLACE:
		_poster.show_before(null, "")
		var joins: bool = index == 0 and _entering != null
		_poster.show_choice(_entering.primary_type.color if joins else _prize.color.darkened(0.3), _entering.sprite_at(_stages[0]) if joins else null, PackedColorArray() if joins else PackedColorArray([Color.WHITE]),
				_entering.name_at(_stages[0]) if joins else "Un posto vuoto", "%s · stadio %d" % [_entering.primary_type.display_name, _stages[0] + 1] if joins else "", _prize.sentence)
		return
	var shown: int = _monster if _page == Page.MOVE else index
	var data: MonsterData = _squad[shown]
	var stage: int = _stages[shown]
	var grows: bool = _prize.kind == ZonesPrizeData.Kind.EVOLUTION and _levels == 0 and stage + 1 < data.stages.size()
	_poster.show_before(data.sprite_at(stage) if grows else null, data.name_at(stage) if grows else "")
	var detail: String = _prize.sentence
	if _page == Page.MOVE:
		detail = "%s: %s" % [_moves[index].display_name, TechniqueInfo.describe(_moves[index], _moves[index].element_in(data, stage))]
	_poster.show_choice(data.primary_type.color, data.sprite_at(stage + 1 if grows else stage), PackedColorArray(), data.name_at(stage + 1 if grows else stage),
			"%s · stadio %d" % [data.primary_type.display_name, stage + (2 if grows else 1)], detail)


# Pieno fin sopra la striscia dei mostri, che resta accesa.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL, VEIL, Color(VEIL, 0.0), Color(VEIL, 0.0)]))

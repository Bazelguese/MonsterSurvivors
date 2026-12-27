class_name ZonesOfferScreen
extends CanvasLayer
## Chi ti segue nella brughiera: tre creature, se ne prende una; poi le sue mosse d'inizio,
## come nel patto. A sinistra il poster di quella in evidenza, a destra le fasce, in basso
## i posti della squadra. Le regole stanno in ZonesOffers.

signal offer_picked(index: int)
signal reroll_asked
signal moves_picked(moves: Array[TechniqueData])
signal back_asked
signal choice_changed(added: bool)
signal choice_refused

enum Page { CLOSED, OFFERS, MOVES }

const GOLD: Color = Color(1.0, 0.8, 0.3)
const BACK_COLOR: Color = Color(0.04, 0.045, 0.08)
const IDLE_TINT: Color = Color(0.62, 0.62, 0.68)
const TITLE_SIZE: int = 110
const CARDS_AT: Vector2 = Vector2(-240.0, 212.0)
const CARD_WIDTH: float = 1040.0
const CARD_STEP: float = 34.0
const CARD_GAP: float = 14.0
const MOVE_STEP: float = 26.0
const MOVE_GAP: float = 8.0
const STAGGER: float = 0.06
const ACCEPT_DELAY: float = 0.3
## I posti della squadra, in basso: dove, misura, spazio.
const TEAM_TOP: float = 962.0
const TEAM_TILE: Vector2 = Vector2(236.0, 84.0)
const TEAM_GAP: float = 8.0
const TEAM_MARGIN: float = 26.0

@export var chart: TypeChart
@export var squad_config: SquadConfig
@export var links_config: LinksConfig

var _page: Page = Page.CLOSED
var _open_seconds: float = 0.0
var _monsters: Array[MonsterData] = []
var _keys: Dictionary[TypeData, String] = {}
var _passives: Array[PassiveData] = []
var _monster: MonsterData
var _choices: Array[TechniqueData] = []
# Passiva e firma di quella presa: sul poster, sopra la mossa guardata.
var _moves_text: String = ""
var _picked: PackedInt32Array = PackedInt32Array()
var _count: int = 0
var _can_reroll: bool = false
var _can_leave: bool = false

var _screen: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _ribbons: Array[ChoiceRibbon] = []
var _team: Array[ChoiceTile] = []
var _back: ChoiceMini
var _reroll: ChoiceMini
var _go: ChoiceButton


func _ready() -> void:
	layer = 118
	_screen = _sheet(Control.new(), self)
	_screen.theme = ElectricUi.theme()
	var back: ColorRect = _sheet(ColorRect.new(), _screen)
	back.color = BACK_COLOR
	_poster = _sheet(ChoicePoster.new(), _screen)
	_poster.fade_bottom = false
	_poster.detail_height = 190.0
	_header = _sheet(ChoiceHeader.new(), _screen)
	_cards = _sheet(Control.new(), _screen)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.resized.connect(_place)
	_back = ChoiceMini.new()
	_back.pressed.connect(_leave)
	_screen.add_child(_back)
	_reroll = ChoiceMini.new()
	_reroll.pressed.connect(_ask_reroll)
	_screen.add_child(_reroll)
	_go = ChoiceButton.new()
	_go.pressed.connect(_confirm)
	_screen.add_child(_go)
	_screen.visible = false


func _sheet(sheet: Control, parent: Node) -> Control:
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
	if event.is_action_pressed(&"pact_back"):
		_leave()
	elif _page == Page.OFFERS:
		for k: int in _ribbons.size():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				return
		if event.is_action_pressed(&"pick_4"):
			_ask_reroll()
	else:
		var key: int = MoveChoice.start_key(event, _ribbons.size())
		if key != -1:
			_toggle(key)
			return
		if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
			_confirm()


## Da ZonesOffers: le tre creature.
func on_offered(monsters: Array[MonsterData], passives: Array[PassiveData], team: Array[MonsterData], places: int, can_reroll: bool, can_leave: bool) -> void:
	var opening: bool = _page == Page.CLOSED
	_monsters = monsters
	_passives = passives
	_can_reroll = can_reroll
	_can_leave = can_leave
	_open(Page.OFFERS)
	for k: int in monsters.size():
		var line: MonsterData = monsters[k]
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = SquadSelect.ZONE_NAMES[line.zone]
		facts.who = line.primary_type.display_name
		facts.title = line.name_at(0)
		facts.sentence = "Passiva · %s: %s" % [passives[k].display_name, passives[k].description] if passives[k] != null else ""
		facts.wordy = true
		var ribbon: ChoiceRibbon = _ribbon(str(k + 1), line.primary_type.color, line.sprite_at(0), facts)
		ribbon.pressed.connect(func() -> void: _pick(k))
		ribbon.mouse_entered.connect(func() -> void: _light(k))
	_back.setup("Esc", "Cambia il primo")
	_header.announce("Chi ti segue?", "Posto %d di %d · clic o tasti 1-%d" % [team.size() + 1, places, monsters.size()], opening, TITLE_SIZE, _back.size.x if can_leave else 0.0)
	_reroll.setup("4", "Cambia tutte e tre" if can_reroll else "Già cambiate", can_reroll)
	_show_team(team, places)
	_place()
	_light(0, opening)


## Da ZonesDraw: cosa rompe ogni elemento, e quanti ostacoli così ci saranno sulla mappa.
func on_keys_changed(notes: Dictionary[TypeData, String]) -> void:
	_keys = notes


## Da ZonesOffers: le mosse d'inizio di quella presa.
func on_moves_asked(monster: MonsterData, passive: PassiveData, team: Array[MonsterData], places: int) -> void:
	_monster = monster
	_choices = monster.start_move_choices()
	_count = monster.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count)
	_picked = PackedInt32Array(range(_count))
	_open(Page.MOVES)
	for k: int in _choices.size():
		var move: TechniqueData = _choices[k]
		var element: TypeData = move.element_in(monster, 0)
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.who = MoveChoice.who_line(move, element, links_config, _choices.size())
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))
		facts.duel = MoveChoice.notes(move, links_config) if _choices.size() <= MoveChoice.FULL_RIBBONS else ""
		var ribbon: ChoiceRibbon = _ribbon(MoveChoice.start_key_name(k), element.color if element != null else GOLD, null, facts, true)
		ribbon.pressed.connect(func() -> void: _toggle(k))
		ribbon.mouse_entered.connect(func() -> void: _look_at_move(k))
	_back.setup("Esc", "Indietro")
	_header.announce("Le mosse di %s" % monster.name_at(0), "Scegline %d · %s le prendono o le lasciano" % [_count, MoveChoice.start_keys(_choices.size())], false, TITLE_SIZE, _back.size.x)
	team.append(monster)
	_show_team(team, places)
	_refresh()
	_place()
	var signatures: PackedStringArray = PackedStringArray(monster.signature_moves_at(0).map(func(move: TechniqueData) -> String: return move.display_name))
	_moves_text = "%s%s" % ["Passiva · %s: %s\n" % [passive.display_name, passive.description] if passive != null else "", "Firma, già sua: %s" % ", ".join(signatures) if not signatures.is_empty() else ""]
	_show(monster, _moves_text, false)


# Con tante mosse le fasce non hanno la frase del duello: si legge sul poster, di
# quella sotto il mouse o presa coi tasti.
func _look_at_move(index: int) -> void:
	if _page == Page.MOVES and _choices.size() > MoveChoice.FULL_RIBBONS and index < _choices.size():
		_show(_monster, "%s\n%s" % [_moves_text, MoveChoice.poster_note(_choices[index], links_config)], false)


## Per le prove e la partita automatica: la pagina aperta, le offerte, cosa dicono le
## fasce, quante mosse si scelgono e se si può andare avanti.
func page() -> Page:
	return _page


func monsters() -> Array[MonsterData]:
	return _monsters


func ribbons() -> Array[ChoiceRibbon]:
	return _ribbons


func team_tiles() -> Array[ChoiceTile]:
	return _team


func picked_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in _picked:
		list.append(_choices[k])
	return list


func is_ready_to_pick() -> bool:
	return _page != Page.CLOSED and _open_seconds >= ACCEPT_DELAY


# --- Dentro ---------------------------------------------------------------------------

func _open(page_now: Page) -> void:
	_page = page_now
	_open_seconds = 0.0
	for ribbon: ChoiceRibbon in _ribbons:
		_cards.remove_child(ribbon)
		ribbon.queue_free()
	_ribbons.clear()
	_back.visible = page_now == Page.MOVES or _can_leave
	_reroll.visible = page_now == Page.OFFERS
	_go.visible = page_now == Page.MOVES
	_screen.visible = true


func _shut() -> void:
	_page = Page.CLOSED
	_screen.visible = false


func _ribbon(key: String, color: Color, picture: Texture2D, facts: ChoiceFacts, low: bool = false) -> ChoiceRibbon:
	var ribbon: ChoiceRibbon = ChoiceRibbon.new()
	ribbon.ribbon_width = CARD_WIDTH
	ribbon.compact = low
	ribbon.slim = low
	if low:
		MoveChoice.crowd(ribbon, _choices.size(), MOVE_STEP)
	ribbon.setup(key, color, picture, facts, _ribbons.size() * STAGGER)
	_cards.add_child(ribbon)
	_ribbons.append(ribbon)
	return ribbon


# I posti della squadra: chi c'è, e quelli ancora vuoti.
func _show_team(team: Array[MonsterData], places: int) -> void:
	for tile: ChoiceTile in _team:
		_screen.remove_child(tile)
		tile.queue_free()
	_team.clear()
	for k: int in places:
		var tile: ChoiceTile = ChoiceTile.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if k < team.size():
			tile.setup(TEAM_TILE, "", team[k].name_at(0), team[k].primary_type.display_name, team[k].primary_type.color, team[k].sprite_at(0))
			tile.set_chosen(true)
		else:
			tile.setup(TEAM_TILE, "", "Posto %d" % (k + 1), "Da riempire", ChoiceTile.GREY)
			tile.modulate = Color(1.0, 1.0, 1.0, 0.6)
		_screen.add_child(tile)
		_team.append(tile)


func _place() -> void:
	var middle: float = _cards.size.x * 0.5
	var low: bool = _page == Page.MOVES
	var y: float = CARDS_AT.y
	for k: int in _ribbons.size():
		_ribbons[k].position = Vector2(middle + CARDS_AT.x + (MOVE_STEP if low else CARD_STEP) * k, y)
		y += _ribbons[k].size.y + (MOVE_GAP if low else CARD_GAP)
	var right: float = middle + ChoiceHeader.RIGHT
	_back.position = _header.mini_position(_back.size)
	_reroll.position = Vector2(right - _reroll.size.x, y + 6.0)
	_go.position = Vector2(right - ChoiceButton.BUTTON_SIZE.x, y + 2.0)
	for k: int in _team.size():
		_team[k].position = Vector2(ChoicePoster.edge_at(_cards.size.x, TEAM_TOP + TEAM_TILE.y) + TEAM_MARGIN + k * (TEAM_TILE.x + TEAM_GAP), TEAM_TOP)


func _light(index: int, restart: bool = false) -> void:
	for k: int in _ribbons.size():
		_ribbons[k].lit = k == index
	var line: MonsterData = _monsters[index]
	var names: PackedStringArray = PackedStringArray(line.start_move_choices().map(func(move: TechniqueData) -> String: return move.display_name))
	var signatures: PackedStringArray = PackedStringArray(line.signature_moves_at(0).map(func(move: TechniqueData) -> String: return move.display_name))
	var note: String = "\n".join(Array([ZonesObstacleData.note_for(_keys, line), TechniqueInfo.nature_line(line)]).filter(func(text: String) -> bool: return text != ""))
	_show(line, "%s%s\n%sPoi scegli %d mosse fra: %s." % [note + "\n" if note != "" else "", _matchups(line), "Firma: %s. " % ", ".join(signatures) if not signatures.is_empty() else "",
			line.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count), ", ".join(names)], restart)


func _show(line: MonsterData, detail: String, restart: bool) -> void:
	_poster.show_choice(line.primary_type.color, line.sprite_at(0), PackedColorArray(), line.name_at(0), "%s · %s" % [line.primary_type.display_name, SquadSelect.ZONE_NAMES[line.zone]], detail, restart)


# "Forte contro ... Debole a ...", dalla tabella degli elementi.
func _matchups(line: MonsterData) -> String:
	var strong: PackedStringArray = PackedStringArray()
	var weak: PackedStringArray = PackedStringArray()
	for element: TypeData in chart.elements():
		if chart.hits_weakness(line.primary_type, [element]):
			strong.append(element.display_name)
		if chart.hits_weakness(element, line.elements()):
			weak.append(element.display_name)
	return "Forte contro %s. Debole a %s." % [", ".join(strong), ", ".join(weak)]


func _pick(index: int) -> void:
	if _page == Page.OFFERS and is_ready_to_pick():
		choice_changed.emit(true)
		offer_picked.emit(index)


func _ask_reroll() -> void:
	if _page != Page.OFFERS or not is_ready_to_pick():
		return
	if not _can_reroll:
		choice_refused.emit()
		return
	choice_changed.emit(true)
	reroll_asked.emit()


func _toggle(index: int) -> void:
	if _page != Page.MOVES or not is_ready_to_pick():
		return
	var at: int = _picked.find(index)
	if at != -1:
		_picked.remove_at(at)
		choice_changed.emit(false)
	elif _picked.size() >= _count:
		choice_refused.emit()
	else:
		_picked.append(index)
		_picked.sort()
		choice_changed.emit(true)
	_look_at_move(index)
	_refresh()


func _refresh() -> void:
	for k: int in _ribbons.size():
		var chosen: bool = _picked.has(k)
		_ribbons[k].lit = chosen
		_ribbons[k].self_modulate = Color.WHITE if chosen else IDLE_TINT
		_ribbons[k].facts.tag = "✓ Scelta" if chosen else "Mossa d'inizio"
		_ribbons[k].queue_redraw()
	_go.setup("Invio", "Entra", "Scelte %d di %d" % [_picked.size(), _count], GOLD, _picked.size() >= _count)


func _confirm() -> void:
	if _page != Page.MOVES or not is_ready_to_pick():
		return
	if _picked.size() < _count:
		choice_refused.emit()
		return
	choice_changed.emit(true)
	var chosen: Array[TechniqueData] = picked_moves()
	# Prima si chiude: se manca ancora qualcuno, la risposta la riapre.
	_shut()
	moves_picked.emit(chosen)


func _leave() -> void:
	if not is_ready_to_pick() or not _back.visible:
		return
	choice_changed.emit(false)
	_shut()
	back_asked.emit()

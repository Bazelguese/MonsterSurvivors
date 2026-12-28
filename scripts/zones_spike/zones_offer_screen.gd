class_name ZonesOfferScreen
extends CanvasLayer
## Chi ti segue nella brughiera: tre creature, se ne prende una; poi le sue mosse d'inizio, come nel patto.
## Dal 2026-12-28 è una scena vera nella conca della cabina, di notte (OfferStage; scelto da Davide: "un taglio molto
## più cinematografico"), con le scritte sopra (ZonesOfferBoard) e le mosse a destra, una lastra ciascuna. La scena
## nasce quando serve e si butta appena si gioca. Si guarda col mouse, A/D, W/S o le frecce; clic, numero o Invio
## prende (nelle mosse Invio conferma). Mentre la telecamera arriva il primo tasto fa solo comparire le scritte. Le
## regole stanno in ZonesOffers.

signal offer_picked(index: int)
signal reroll_asked
signal moves_picked(moves: Array[TechniqueData])
signal back_asked
signal choice_changed(added: bool)
signal choice_refused
## Il vento e la cascata, da tenere a un livello (SoundSystem.hold).
signal level_wanted(sound: SoundData, level: float)

enum Page { CLOSED, OFFERS, MOVES }

const MOVES_AT: Vector2 = Vector2(752.0, 116.0)
const MOVE_WIDE: float = 1090.0
const MOVE_TALL: float = 80.0
const MOVE_GAP: float = 20.0
const STAGGER: float = 0.05
const ACCEPT_DELAY: float = 0.3
## I comandi, in fondo a destra: dove finisce l'ultimo, e lo spazio fra uno e l'altro.
const KEYS_AT: Vector2 = Vector2(1880.0, 986.0)
const KEYS_GAP: float = 14.0
## Chiusa da tanto, la scena si butta (fra un posto e l'altro della squadra si chiude e si riapre subito).
const LET_GO_SECONDS: float = 0.4
const SOUND_SECONDS: float = 1.2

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
var _picked: PackedInt32Array = PackedInt32Array()
var _count: int = 0
var _can_reroll: bool = false
var _can_leave: bool = false

var _stage: OfferStage
var _closed_for: float = 0.0
var _loud: float = 0.0
var _look: TamerLook = TamerLook.new()
var _class: ClassData
var _screen: Control
var _board: ZonesOfferBoard
var _list: ChoiceList
var _back: ChoiceKey
var _reroll: ChoiceKey
var _go: ChoiceKey


func _ready() -> void:
	layer = 118
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_board = ZonesOfferBoard.new()
	_board.picked.connect(_pick)
	_board.pointed.connect(_look_at_offer)
	_board.came_out.connect(func(_on: bool) -> void: _show_parts())
	_screen.add_child(_board)
	_list = ChoiceList.new()
	_list.across = true
	_list.columns = 1
	_list.row_gap = MOVE_GAP
	_list.turns = MoveSlab.TURNS
	_list.picked.connect(_toggle)
	_list.pointed.connect(_look_at_move)
	_screen.add_child(_list)
	_back = ChoiceKey.new()
	_back.pressed.connect(_leave)
	_reroll = ChoiceKey.new()
	_reroll.pressed.connect(_ask_reroll)
	_go = ChoiceKey.new()
	_go.pressed.connect(_confirm)
	for key: ChoiceKey in [_back, _reroll, _go]:
		_screen.add_child(key)
	_screen.visible = false


func _process(delta: float) -> void:
	var is_open: bool = _page != Page.CLOSED
	_loud = move_toward(_loud, 1.0 if is_open else 0.0, delta / SOUND_SECONDS)
	if _stage == null and _loud <= 0.0:
		return
	level_wanted.emit(OfferStage.CONFIG.wind, OfferStage.CONFIG.wind_level * _loud)
	level_wanted.emit(OfferStage.CONFIG.fall, OfferStage.CONFIG.fall_level * _loud)
	if is_open:
		_open_seconds += delta
		_closed_for = 0.0
		if _page == Page.OFFERS:
			_board.follow(_stage.across_all())
		return
	_closed_for += delta
	if _stage != null and _closed_for > LET_GO_SECONDS:
		_let_go()


## Da ZonesSquadSelect, prima del primo mostro: chi è, e com'è vestito.
func on_leader_told(look: TamerLook, tamer_class: ClassData) -> void:
	_look = look.copy()
	_class = tamer_class
	if _stage != null:
		_stage.dress(_look, _class)


func _input(event: InputEvent) -> void:
	if _page == Page.CLOSED or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and not _board.is_out():
		_board.hurry()
		return
	if event.is_action_pressed(&"pact_back"):
		_leave()
	elif _page == Page.OFFERS:
		if _board.press(event):
			return
		for k: int in _monsters.size():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				return
		if event.is_action_pressed(&"pick_4"):
			_ask_reroll()
	else:
		var key: int = MoveChoice.start_key(event, _choices.size())
		if key != -1:
			_toggle(key)
			return
		if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
			_confirm()
			return
		_list.press(event)


## Da ZonesOffers: le tre creature.
func on_offered(monsters: Array[MonsterData], passives: Array[PassiveData], team: Array[MonsterData], places: int, can_reroll: bool, can_leave: bool) -> void:
	var opening: bool = _page == Page.CLOSED
	_monsters = monsters
	_passives = passives
	_can_reroll = can_reroll
	_can_leave = can_leave
	_open(Page.OFFERS)
	var all: Array[ZonesOfferBoard.Entry] = []
	for k: int in monsters.size():
		all.append(_entry(monsters[k], passives[k]))
	_back.setup("Esc", "Cambia il primo")
	_reroll.setup("4", "Cambia tutte e tre" if can_reroll else "Già cambiate", can_reroll)
	_call_stage()
	_stage.offer(monsters, team)
	_board.show_offers(all, _seats(team, places), "Chi ti segue?", "Posto %d di %d" % [team.size() + 1, places], opening)
	_place_keys()
	_board.wait_for(_stage.words_after())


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
	var all: Array[ChoiceSlab] = []
	for k: int in _choices.size():
		var move: TechniqueData = _choices[k]
		var element: TypeData = move.element_in(monster, 0)
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		var slab: ChoiceSlab = ChoiceSlab.new()
		slab.key_text = MoveChoice.start_key_name(k)
		slab.tones = Enamel.element(element) if element != null else Enamel.CONFIG.iron
		slab.facts = facts
		slab.is_plain = true
		slab.wide = MOVE_WIDE
		slab.short_tall = MOVE_TALL
		all.append(slab)
	var one: ZonesOfferBoard.Entry = _entry(monster, passive)
	var colors: EnamelConfig = Enamel.CONFIG
	one.left = []
	if passive != null:
		one.left.append(["%s: %s" % [passive.display_name, passive.full_text()], colors.paper])
	var signatures: PackedStringArray = _signatures(monster)
	if not signatures.is_empty():
		one.left.append(["Firma, già sua: %s" % ", ".join(signatures), colors.bright])
	_call_stage()
	_stage.take(monster, team)
	team.append(monster)
	_back.setup("Esc", "Indietro")
	_board.show_taken(one, _seats(team, places), "Le mosse di %s" % monster.name_at(0), "Scegline %d" % _count)
	_refresh(all)
	_list.fill(all, MOVES_AT, 0, STAGGER)
	_board.hurry()


func _look_at_offer(index: int) -> void:
	if _page == Page.OFFERS and _stage != null:
		_stage.look_at_offer(index)


# La mossa guardata: cosa fa, carattere e duello, in basso.
func _look_at_move(index: int) -> void:
	if _page != Page.MOVES or index < 0 or index >= _choices.size():
		return
	_board.set_notes(MoveSlab.told(_choices[index], _choices[index].element_in(_monster, 0), links_config, Enamel.element(_monster.primary_type)))


## Per le prove e la partita automatica: la pagina aperta, le offerte, cosa dicono le
## fasce, quante mosse si scelgono e se si può andare avanti.
func page() -> Page:
	return _page


func monsters() -> Array[MonsterData]:
	return _monsters


func board() -> ZonesOfferBoard:
	return _board


## La conca dietro (null = non c'è, si sta giocando).
func stage() -> OfferStage:
	return _stage


func slabs() -> Array[ChoiceSlab]:
	return _list.slabs()


func slab_place(k: int) -> Vector2:
	return _list.place_of(k)


func choice_count() -> int:
	return 0 if _page == Page.CLOSED else _monsters.size() if _page == Page.OFFERS else _choices.size()


func look_at_choice(k: int) -> void:
	if _page == Page.OFFERS:
		_board.point(k)
	else:
		_list.point(k)


func shown_keys() -> Array[ChoiceKey]:
	var out: Array[ChoiceKey] = []
	for key: ChoiceKey in [_back, _reroll, _go]:
		if key.visible:
			out.append(key)
	return out


func picked_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in _picked:
		list.append(_choices[k])
	return list


func is_ready_to_pick() -> bool:
	return _page != Page.CLOSED and _open_seconds >= ACCEPT_DELAY and _board.is_out()


# --- Dentro ---------------------------------------------------------------------------

func _open(page_now: Page) -> void:
	_page = page_now
	_open_seconds = 0.0
	_list.clear()
	_screen.visible = true
	_show_parts()


# I comandi e le mosse ci sono quando ci sono le scritte.
func _show_parts() -> void:
	var is_out: bool = _board.is_out()
	_list.visible = _page == Page.MOVES
	_back.visible = is_out and (_page == Page.MOVES or _can_leave)
	_reroll.visible = is_out and _page == Page.OFFERS
	_go.visible = is_out and _page == Page.MOVES
	_place_keys()


# La conca, se non c'è già.
func _call_stage() -> void:
	_closed_for = 0.0
	if _stage != null:
		return
	_stage = OfferStage.new()
	_screen.add_child(_stage)
	_screen.move_child(_stage, 0)
	_stage.dress(_look, _class)


# Si gioca (o si è tornati al primo mostro): la conca non serve più.
func _let_go() -> void:
	_stage.stop()
	_stage.queue_free()
	_stage = null


func _shut() -> void:
	_page = Page.CLOSED
	_screen.visible = false


# I posti della squadra: chi c'è, e quelli ancora vuoti.
func _seats(team: Array[MonsterData], places: int) -> Array[ZonesOfferBoard.Seat]:
	var out: Array[ZonesOfferBoard.Seat] = []
	for k: int in places:
		var seat: ZonesOfferBoard.Seat = ZonesOfferBoard.Seat.new()
		if k < team.size():
			seat.name = team[k].name_at(0)
			seat.picture = team[k].sprite_at(0)
			seat.tones = Enamel.element(team[k].primary_type)
		out.append(seat)
	return out


# I comandi in fila, l'ultimo contro il bordo.
func _place_keys() -> void:
	var x: float = KEYS_AT.x
	for key: ChoiceKey in [_back, _reroll, _go]:
		if key.visible:
			x -= key.size.x
			key.position = Vector2(x, KEYS_AT.y)
			x -= KEYS_GAP


func _signatures(line: MonsterData) -> PackedStringArray:
	return PackedStringArray(line.signature_moves_at(0).map(func(move: TechniqueData) -> String: return move.display_name))


# Tutto quello che si sa di una creatura: a sinistra passiva, firma e mosse; a destra contro chi va bene, i
# segreti della mappa e l'indole.
func _entry(line: MonsterData, passive: PassiveData) -> ZonesOfferBoard.Entry:
	var colors: EnamelConfig = Enamel.CONFIG
	var one: ZonesOfferBoard.Entry = ZonesOfferBoard.Entry.new()
	one.name = line.name_at(0)
	one.about = "%s, %s" % [line.primary_type.display_name, SquadSelect.ZONE_NAMES[line.zone].to_lower()]
	one.picture = line.sprite_at(0)
	one.tones = Enamel.element(line.primary_type)
	if passive != null:
		one.left.append(["Passiva · %s: %s" % [passive.display_name, passive.description], colors.paper])
	if not _signatures(line).is_empty():
		one.left.append(["Firma: %s" % ", ".join(_signatures(line)), colors.bright])
	var names: PackedStringArray = PackedStringArray(line.start_move_choices().map(func(move: TechniqueData) -> String: return move.display_name))
	one.left.append(["Poi scegli %d mosse fra: %s." % [line.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count), ", ".join(names)], colors.paper])
	one.right.append([_matchups(line), colors.paper])
	one.right.append([ZonesObstacleData.note_for(_keys, line), colors.bright])
	one.right.append([TechniqueInfo.nature_line(line), colors.paper])
	return one


# "Forte contro ... Debole a ...", dalla tabella degli elementi.
func _matchups(line: MonsterData) -> String:
	var strong: PackedStringArray = PackedStringArray()
	var weak: PackedStringArray = PackedStringArray()
	for element: TypeData in chart.elements():
		if chart.hits_weakness(line.primary_type, [element]):
			strong.append(element.display_name)
		if chart.hits_weakness(element, line.elements()):
			weak.append(element.display_name)
	# La Corruzione non batte nessuno.
	return "%s Debole a %s." % ["Forte contro %s." % ", ".join(strong) if not strong.is_empty() else "Non è forte su nessuno.", ", ".join(weak)]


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
	_list.point(index)
	_refresh(_list.slabs())


# Le lastre prese sono accese; il comando dice quante ne mancano.
func _refresh(all: Array[ChoiceSlab]) -> void:
	for k: int in all.size():
		var slab: ChoiceSlab = all[k]
		var chosen: bool = _picked.has(k)
		slab.picked = 1 if chosen else 0
		slab.brief = MoveSlab.brief_of(_choices[k], chosen, links_config)
		if slab.is_inside_tree():
			slab.settle(_list.place_of(k), slab.short_tall, slab.lit)
	var missing: int = _count - _picked.size()
	_go.setup("Invio", "Entra" if missing <= 0 else "Ne manca 1" if missing == 1 else "Ne mancano %d" % missing, missing <= 0)
	_place_keys()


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

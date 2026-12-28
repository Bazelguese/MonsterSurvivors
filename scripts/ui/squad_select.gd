class_name SquadSelect
extends CanvasLayer
## La prima schermata, prima della partita (progetto "interfaccia", passo I6): gli otto mostri in
## fila al tramonto e tre passi, chi viene con te, la sua passiva e le mosse, la tua classe. Qui
## stanno le regole, la memoria, i tasti e il mouse; le scritte sono di FirstPage, la scena di
## SunsetStage, e tutte e due disegnano quello che trovano in FirstState.
##
## Si scelgono tanti mostri quanti ne porta la classe del domatore (senza classe scelta, quanti ne
## dice il roster); nella brughiera uno solo (ZonesSquadSelect). Per ognuno una passiva fra le 2
## del suo stadio 1 e le mosse d'inizio (squad.tres, start_move_count): le firme ci sono da sole.
## Già scelte le prime, o quelle dell'ultima volta.
##
## Invio va al passo dopo a cui manca qualcosa e, se non manca niente, parte; Esc torna indietro.
## Un tasto diretto porta al suo passo, così non cambia mai una cosa che non si vede: 1-8 i mostri,
## Q E R F T Y le mosse, Z X C le classi. Finché è aperta nessun tasto arriva al gioco.
##
## Ricorda la scelta tra una run e l'altra: R ricomincia con la stessa squadra, la stessa classe,
## le stesse passive e le stesse mosse, C riporta qui.

## La classe del domatore è stata scelta. Parte subito prima di squad_chosen.
signal class_chosen(tamer_class: ClassData)
## Cosa indossa il domatore (guardaroba): sempre subito prima della classe.
signal look_chosen(look: TamerLook)
## Le passive scelte, una per mostro nell'ordine della squadra. Parte subito
## prima di squad_chosen.
signal passives_chosen(passives: Array[PassiveData])
## Le mosse d'inizio scelte: un Array[TechniqueData] per mostro, nell'ordine
## della squadra (le firme no: ci sono da sole). Parte subito prima di
## passives_chosen.
signal start_moves_chosen(moves: Array)
## La squadra è stata scelta: la run può partire.
signal squad_chosen(monsters: Array[MonsterData])
## Un mostro, una classe, una passiva o una mossa scelti (true), o un mostro o
## una mossa tolti (false), per i suoni.
signal choice_changed(added: bool)
## Una scelta rifiutata (la squadra o le mosse sono già piene), per i suoni.
signal choice_refused
## C con asks_first: la pausa chiede conferma e risponde con change_confirmed.
signal change_asked
## Si guarda un altro mostro, un'altra classe o un altro passo, per i suoni.
signal moved

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
## La grandezza del titolo nel guardaroba, che si apre da qui.
const HEADER_SIZE: int = 120
## Le azioni delle mosse del gruppo d'inizio (Q, E, R, F) e quelle delle prove, coi loro tasti.
const TRIALS: Array[Array] = [["open_boss_duel", "B", "il duello col boss"], ["open_map_view", "M", "guarda il canyon"], ["open_canyon_game", "N", "gioca nel canyon"], ["open_other_game", "V", ""], ["open_solo_game", "O", "parti da un mostro solo"], ["open_hub", "H", "visita l'hub"], ["open_wilds", "J", "attraversa la Terra intatta"]]
## Il secondo di un doppio clic non conta.
const CLICK_WAIT: float = 0.3

@export var roster: RosterData
## I posti delle mosse: quante mosse ha un mostro e quante se ne scelgono dal
## gruppo d'inizio (move_slots, start_move_count).
@export var squad_config: SquadConfig
## La scena del duello col boss, che si apre da qui col comando o col tasto B
## (per provarlo: non è ancora la fine della partita). Vuoto = niente comando.
@export_file("*.tscn") var boss_duel_scene: String = ""
## La vetrina della mappa (il canyon, solo da guardare finché non entra nella
## partita), che si apre da qui col comando o col tasto M. Vuoto = niente comando.
@export_file("*.tscn") var map_view_scene: String = ""
## La partita di prova sul terreno del canyon (passo K2), che si apre da qui col
## comando o col tasto N: è un'altra scena, con la sua schermata della squadra.
## Vuoto = niente comando.
@export_file("*.tscn") var canyon_game_scene: String = ""
## L'altra partita, col tasto V: dalla brughiera l'arena da 10 minuti, dall'arena e dal
## canyon la brughiera. Vuoto = niente comando.
@export_file("*.tscn") var other_game_scene: String = ""
@export var other_game_text: String = ""
## La prova "partire da soli" nella brughiera, col tasto O. Vuoto = niente comando.
@export_file("*.tscn") var solo_game_scene: String = ""
## L'hub da visitare (HubVisit). Vuoto = il comando non c'è.
@export_file("*.tscn") var hub_scene: String = ""
## Le due regioni da attraversare (tasto J), una prova a parte. Vuoto = niente comando.
@export_file("*.tscn") var wilds_scene: String = ""
## Se C mentre si gioca chiede prima conferma alla pausa (nella partita vera).
@export var asks_first: bool = false

## Colpi legati: di una mossa si legge anche il carattere. Vuoto: senza.
@export var links_config: LinksConfig
## I set del domatore da scegliere nel guardaroba (G). Vuoto: niente guardaroba.
@export var wardrobe: TamerWardrobeData

@onready var _screen: Control = %Screen
@onready var _stage: SunsetStage = %Stage
@onready var _page: FirstPage = %Page

# Ricaricare la scena azzera tutto: la scelta fatta si tiene qui, fuori dalla scena.
static var _remembered: PackedInt32Array = PackedInt32Array()
static var _remembered_class: int = -1
# La passiva scelta per ogni mostro: indice nel roster -> indice della passiva
# fra quelle del suo stadio 1. Chi non c'è ha la prima.
static var _remembered_passives: Dictionary = {}
# Le mosse d'inizio scelte per ogni mostro: indice nel roster -> indici (in
# ordine) fra le mosse del suo gruppo d'inizio. Chi non c'è ha le prime.
static var _remembered_moves: Dictionary = {}
static var _ask_again: bool = true
# Quello che il domatore indossa: resta finché il gioco è aperto.
static var _look: TamerLook = TamerLook.new()

var _open: bool = false
var _step: FirstState.Step = FirstState.Step.WHO
# Chi è in luce, i mostri scelti dal primo all'ultimo (indici nel roster) e la classe (-1 = nessuna).
# I scelti possono essere più dei posti della classe: contano i primi (_selected).
var _looked: int = 0
var _order: PackedInt32Array = PackedInt32Array()
var _class: int = -1
# La mossa di cui si legge tutto, chi è sotto il mouse, se le prove sono aperte.
var _told: int = 0
var _pointed: int = -1
var _trials_open: bool = false
var _wardrobe: WardrobeScreen
var _clicked_at: int = -1000


func _ready() -> void:
	_screen.theme = ElectricUi.theme()
	_page.setup(_stage)
	if wardrobe != null:
		_wardrobe = WardrobeScreen.new()
		_wardrobe.setup(wardrobe)
		_wardrobe.look_changed.connect(_on_look_changed)
		_wardrobe.closed.connect(_refresh)
		_wardrobe.choice_changed.connect(func(added: bool) -> void: choice_changed.emit(added))
		_screen.add_child(_wardrobe)
	var class_known: bool = roster.classes.is_empty() or (_remembered_class >= 0 and _remembered_class < roster.classes.size())
	if class_known and _remembered.size() == _picks_for(_remembered_class) and not _ask_again:
		# Run ricominciata con R: stessa squadra, niente schermata. Si aspetta
		# un attimo, così tutti i sistemi della scena sono pronti a sentirlo.
		_screen.visible = false
		_emit_choice.call_deferred(_remembered, _remembered_class)
		return
	_show_again()


# Si apre dal primo passo, con la scelta dell'ultima volta (se adesso se ne scelgono meno, i primi).
func _show_again() -> void:
	if _remembered_class >= 0 and _remembered_class < roster.classes.size():
		_class = _remembered_class
	_order = _remembered.slice(0, _field_size())
	_looked = _order[0] if not _order.is_empty() else 0
	_step = FirstState.Step.WHO
	_told = 0
	_trials_open = false
	_clicked_at = Time.get_ticks_msec()
	_open = true
	_screen.visible = true
	_refresh(true)


# --- Tasti e mouse -------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _open:
		return
	# Col guardaroba aperto tasti e mouse sono suoi.
	if _wardrobe != null and _wardrobe.is_open():
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			_wardrobe.take(event)
		return
	if event is InputEventMouseMotion:
		_point((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		_click(event as InputEventMouseButton)
	elif event is InputEventKey:
		# Mentre si sceglie, nessun tasto arriva al gioco. Prima di agire: se si cambia scena
		# questa schermata non c'è più.
		get_viewport().set_input_as_handled()
		_key(event)


func _key(event: InputEvent) -> void:
	for k: int in _trials().size():
		if event.is_action_pressed(StringName(_trials()[k][0])):
			_open_trial(k)
			return
	for k: int in roster.monsters.size():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
	for k: int in roster.classes.size():
		if event.is_action_pressed(StringName("class_%d" % (k + 1))):
			_pick_class(k)
	var move_key: int = MoveChoice.start_key(event, MoveChoice.START_KEYS.size())
	if move_key != -1:
		_press_move(move_key)
	if event.is_action_pressed(&"open_wardrobe"):
		_open_wardrobe()
	elif event.is_action_pressed(&"open_trials"):
		_toggle_trials()
	elif event.is_action_pressed(&"wheel_previous", true) or event.is_action_pressed(&"ui_left", true):
		_turn(-1)
	elif event.is_action_pressed(&"wheel_next", true) or event.is_action_pressed(&"ui_right", true):
		_turn(1)
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down") or event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down"):
		if _step == FirstState.Step.MOVES:
			_pick_passive(_other_passive())
	elif event.is_action_pressed(&"pause_menu"):
		_back()
	elif event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_go()


func _unhandled_input(event: InputEvent) -> void:
	if not _open and event.is_action_pressed(&"change_squad"):
		if asks_first:
			change_asked.emit()
		else:
			change_squad()


# Il mouse accende, e di una mossa fa leggere tutto; per scegliere ci vuole un clic.
func _point(place: Vector2) -> void:
	var changed: bool = _page.point_at(place)
	var spot: FirstPage.Spot = _page.spot_at(place)
	var figure: int = spot.which if spot != null and spot.what == &"figure" else -1
	if spot != null and spot.what == &"move" and spot.which != _told:
		_told = spot.which
		changed = true
	if figure != _pointed:
		_pointed = figure
		changed = true
	if changed:
		_refresh()


func _click(click: InputEventMouseButton) -> void:
	if not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		_back()
		return
	var now: int = Time.get_ticks_msec()
	if click.button_index != MOUSE_BUTTON_LEFT or click.double_click or now - _clicked_at < CLICK_WAIT * 1000.0:
		return
	var spot: FirstPage.Spot = _page.spot_at(click.position)
	if spot == null:
		return
	_clicked_at = now
	match spot.what:
		&"figure":
			_click_figure(spot.which)
		&"mate":
			_look_at(spot.which)
		&"step":
			_to_step(spot.which as FirstState.Step)
		&"passive":
			_pick_passive(spot.which)
		&"other":
			_pick_passive(_other_passive())
		&"move":
			_press_move(spot.which)
		&"wardrobe":
			_open_wardrobe()
		&"next":
			_turn(1)
		&"go":
			_go()
		&"back":
			_back()
		&"trials":
			_toggle_trials()
		&"trial":
			_open_trial(spot.which)


# Chi è indietro viene in luce (e in squadra, se c'è posto); chi è già davanti: avanti, o fuori.
func _click_figure(index: int) -> void:
	if _step == FirstState.Step.CLASS:
		if index == _class:
			_go()
		else:
			_pick_class(index)
	elif _is_single() and index == _looked:
		_go()
	elif index != _looked and not _is_single() and (_selected().has(index) or _is_full()):
		_look_at(index)
	else:
		_pick(index)


# --- I tre passi ---------------------------------------------------------------------------

# Invio.
func _go() -> void:
	if _refuses():
		return
	if _step == FirstState.Step.WHO and not _is_single() and not _is_full():
		if _selected().has(_looked):
			choice_refused.emit()
		else:
			_pick(_looked)
		return
	if _step == FirstState.Step.MOVES and not _missing_moves(_selected()).is_empty():
		# A chi manca una mossa: se è un altro, si va da lui.
		if _missing_moves(_selected()).has(_looked):
			choice_refused.emit()
		else:
			_look_at(_missing_moves(_selected())[0])
		return
	if _step != FirstState.Step.CLASS and not roster.classes.is_empty():
		_to_step((_step + 1) as FirstState.Step)
	elif not _is_full():
		_to_step(FirstState.Step.WHO)
	elif not _missing_moves(_selected()).is_empty():
		_to_step(FirstState.Step.MOVES)
	else:
		_start()


# Esc.
func _back() -> void:
	if _trials_open:
		_toggle_trials()
	elif _step != FirstState.Step.WHO:
		_to_step((_step - 1) as FirstState.Step)
	elif not _is_single() and not _order.is_empty():
		_trim()
		_look_at(_order[-1])
		_order.remove_at(_order.size() - 1)
		choice_changed.emit(false)
		_refresh()


func _to_step(step: FirstState.Step) -> void:
	if step == _step or _refuses():
		return
	# Senza nessuno in squadra le mosse sono di chi è in luce: prima bisogna sceglierlo.
	if step == FirstState.Step.MOVES and _selected().is_empty():
		choice_refused.emit()
		return
	moved.emit()
	_enter(step)


func _enter(step: FirstState.Step) -> void:
	_step = step
	_pointed = -1
	_clicked_at = Time.get_ticks_msec()
	if step == FirstState.Step.CLASS and _class == -1:
		_class = 0
	elif step != FirstState.Step.CLASS:
		# Si torna ai mostri: chi con questa classe non ci sta è fuori.
		_trim()
	if step == FirstState.Step.MOVES and not _selected().has(_looked):
		_looked = _selected()[0]
		_told = 0
	_refresh()


# A e D: chi si guarda adesso, o la classe.
func _turn(way: int) -> void:
	match _step:
		FirstState.Step.WHO:
			_look_at(posmod(_looked + way, roster.monsters.size()))
		FirstState.Step.MOVES:
			var picked: PackedInt32Array = _selected()
			_look_at(picked[posmod(picked.find(_looked) + way, picked.size())])
		FirstState.Step.CLASS:
			_class = posmod(_class + way, roster.classes.size())
			moved.emit()
			_refresh()


func _look_at(index: int) -> void:
	if index == _looked:
		return
	_looked = index
	_told = 0
	moved.emit()
	_refresh()


# Il tasto di un mostro, o il clic: viene in luce, ed entra in squadra o ne esce.
func _pick(index: int) -> void:
	if _step != FirstState.Step.WHO:
		_enter(FirstState.Step.WHO)
	_told = 0 if index != _looked else _told
	_looked = index
	if _refuses():
		_refresh()
		return
	if _is_single():
		choice_changed.emit(true)
		_refresh()
		return
	_trim()
	var at: int = _order.find(index)
	if at != -1:
		_order.remove_at(at)
		choice_changed.emit(false)
	elif _is_full():
		# Squadra già piena: prima se ne toglie uno.
		choice_refused.emit()
	else:
		_order.append(index)
		choice_changed.emit(true)
	_refresh()


func _pick_class(index: int) -> void:
	if _refuses():
		return
	_class = index
	choice_changed.emit(true)
	if _step != FirstState.Step.CLASS:
		_enter(FirstState.Step.CLASS)
	else:
		_refresh()


# Q, E, R, F o il clic: la mossa di chi si guarda. Da un altro passo prima ci si va, e basta.
func _press_move(choice: int) -> void:
	if _step != FirstState.Step.MOVES:
		_to_step(FirstState.Step.MOVES)
	elif choice < roster.monsters[_looked].start_move_choices().size():
		_toggle_move(_looked, choice)


func _other_passive() -> int:
	return posmod(_passive_index(_looked) + 1, maxi(roster.monsters[_looked].passives.size(), 1))


func _pick_passive(choice: int) -> void:
	_remembered_passives[_looked] = choice
	choice_changed.emit(true)
	_refresh()


# Chi non ci sta con la classe scelta esce davvero dalla squadra.
func _trim() -> void:
	_order = _order.slice(0, _field_size())


func _start() -> void:
	var picked: PackedInt32Array = _selected()
	_remembered = picked
	_remembered_class = _class
	_ask_again = false
	_open = false
	_screen.visible = false
	_stage.close()
	_emit_choice(picked, _class)


# --- Le altre scene ------------------------------------------------------------------------

# Le prove che si aprono da qui: [azione, tasto, cosa apre]; quelle senza scena non ci sono.
func _trials() -> Array[PackedStringArray]:
	var found: Array[PackedStringArray] = []
	for k: int in TRIALS.size():
		if _trial_scenes()[k] != "":
			found.append(PackedStringArray([TRIALS[k][0], TRIALS[k][1], TRIALS[k][2] if TRIALS[k][2] != "" else _low(other_game_text)]))
	return found + _own_trials()


# Comandi di prova che non aprono un'altra scena, con la stessa forma.
func _own_trials() -> Array[PackedStringArray]:
	return []


func _do_own_trial(_action: String) -> void:
	pass


func _trial_scenes() -> PackedStringArray:
	return [boss_duel_scene, map_view_scene, canyon_game_scene, other_game_scene, solo_game_scene, hub_scene, wilds_scene]


static func _low(words: String) -> String:
	return words.left(1).to_lower() + words.substr(1)


func _toggle_trials() -> void:
	_trials_open = not _trials_open
	moved.emit()
	_refresh()


func _open_trial(which: int) -> void:
	match _trials()[which][0]:
		"open_boss_duel":
			_open_boss_duel()
		"open_map_view":
			_leave_for(map_view_scene)
		"open_canyon_game":
			_leave_for(canyon_game_scene)
		"open_other_game":
			_leave_for(other_game_scene)
		"open_solo_game":
			_leave_for(solo_game_scene)
		"open_hub":
			_open_hub()
		"open_wilds":
			_open_wilds()
		_:
			_do_own_trial(_trials()[which][0])


## La prossima partita chiede di nuovo la squadra (per chi torna qui da un'altra scena).
static func ask_next() -> void:
	_ask_again = true


## La partita da capo, ripartendo da questa schermata. Da collegare al segnale
## change_confirmed della pausa.
func change_squad() -> void:
	_ask_again = true
	get_tree().reload_current_scene()


# Lascia la partita e apre la scena del duello col boss.
func _open_boss_duel() -> void:
	if boss_duel_scene.is_empty():
		return
	_open = false
	DuelGate.practice_class = roster.classes[_class] if _class >= 0 else null
	DuelGate.practice_look = _look
	get_tree().change_scene_to_file(boss_duel_scene)


# L'hub da visitare, col domatore vestito com'è adesso.
func _open_hub() -> void:
	HubVisit.tamer_class = roster.classes[_class] if _class >= 0 else null
	HubVisit.tamer_look = _look
	_leave_for(hub_scene)


# Le due regioni della Terra intatta, coi mostri scelti finora (o quello in luce) e gli abiti di adesso.
func _open_wilds() -> void:
	WildsVisit.team.assign(Array(_order if not _order.is_empty() else PackedInt32Array([_looked])).map(func(index: int) -> MonsterData: return roster.monsters[index]))
	WildsVisit.tamer_class = roster.classes[_class] if _class >= 0 else null
	WildsVisit.tamer_look = _look
	_leave_for(wilds_scene)


# Il guardaroba, sopra questa schermata, con gli abiti della classe scelta (o della prima).
func _open_wardrobe() -> void:
	if _wardrobe == null or roster.classes.is_empty() or _refuses():
		return
	if _step != FirstState.Step.CLASS:
		_enter(FirstState.Step.CLASS)
	_stage.rest()
	_wardrobe.open(_look, roster.classes[_class])


func _on_look_changed(look: TamerLook) -> void:
	_look = look


# Dove si arriva (o al ritorno) la squadra si sceglie di nuovo.
func _leave_for(scene: String) -> void:
	if scene.is_empty():
		return
	_open = false
	_ask_again = true
	get_tree().change_scene_to_file(scene)


# --- Regole --------------------------------------------------------------------------------

# Se il mostro index si può portare: nella collezione può mancare (ZonesSquadSelect).
func _may_pick(_index: int) -> bool:
	return true


# Chi è in luce non si può portare: da qui non si va avanti.
func _refuses() -> bool:
	if _may_pick(_looked):
		return false
	choice_refused.emit()
	return true


# Si sceglie un mostro solo, quello in luce (ZonesSquadSelect).
func _is_single() -> bool:
	return false


# Quanti mostri si scelgono adesso, con la classe di adesso.
func _field_size() -> int:
	return _picks_for(_class)


# Quanti mostri si scelgono con la classe class_index (-1 = nessuna).
func _picks_for(class_index: int) -> int:
	return roster.field_size(class_index)


# Cosa succede con Invio quando è tutto pronto.
func _go_text() -> String:
	return "inizia la partita"


# Una riga in più ("" = niente): dove la mappa ha cose che solo certi elementi aprono.
func _note_for(_data: MonsterData) -> String:
	return ""


# Chi va in campo, nell'ordine del roster.
func _selected() -> PackedInt32Array:
	if _is_single():
		return PackedInt32Array([_looked])
	var picked: PackedInt32Array = _order.slice(0, _field_size())
	picked.sort()
	return picked


func _is_full() -> bool:
	return _selected().size() == _field_size()


# La squadra va sempre nell'ordine del roster, così i tasti 1, 2, 3 del Focus
# non dipendono dall'ordine dei clic.
func _emit_choice(picked: PackedInt32Array, picked_class: int) -> void:
	if picked_class >= 0 and picked_class < roster.classes.size():
		_announce_class(roster.classes[picked_class])
	var chosen: Array[MonsterData] = []
	var passives: Array[PassiveData] = []
	var moves: Array = []
	for index: int in picked:
		chosen.append(roster.monsters[index])
		passives.append(_picked_passive(index))
		moves.append(moves_for(index))
	_send(chosen, passives, moves)


# Prima cosa indossa, poi la classe: chi veste il domatore lo fa una volta sola.
func _announce_class(tamer_class: ClassData) -> void:
	look_chosen.emit(_look)
	class_chosen.emit(tamer_class)


# La squadra è fatta: lo dice a tutti.
func _send(chosen: Array[MonsterData], passives: Array[PassiveData], moves: Array) -> void:
	start_moves_chosen.emit(moves)
	passives_chosen.emit(passives)
	squad_chosen.emit(chosen)


## Il mostro (indice nel roster) in luce: quello di cui Q, E, R, F scelgono le mosse. Per la
## partita automatica e le prove.
func current_monster() -> int:
	return _looked


## Le mosse d'inizio scelte ora per il mostro index del roster, nell'ordine del
## suo gruppo d'inizio (senza le firme).
func moves_for(index: int) -> Array[TechniqueData]:
	var choices: Array[TechniqueData] = roster.monsters[index].start_move_choices()
	var list: Array[TechniqueData] = []
	for choice: int in _picked_moves(index):
		list.append(choices[choice])
	return list


# Quante mosse del gruppo d'inizio si scelgono per il mostro index: quelle di
# squad.tres, se ce ne sono abbastanza e se stanno nei posti lasciati dalle firme.
func _move_count(index: int) -> int:
	if squad_config == null:
		return 0
	return roster.monsters[index].start_move_pick_count(squad_config.move_slots, squad_config.start_move_count)


# Le mosse scelte per il mostro index (indici nel gruppo d'inizio, in ordine):
# quelle dell'ultima volta, o le prime.
func _picked_moves(index: int) -> PackedInt32Array:
	var size: int = roster.monsters[index].start_move_choices().size()
	var limit: int = _move_count(index)
	var picked: PackedInt32Array = PackedInt32Array()
	if _remembered_moves.has(index):
		for choice: int in _remembered_moves[index]:
			if choice >= 0 and choice < size and not picked.has(choice) and picked.size() < limit:
				picked.append(choice)
		picked.sort()
		return picked
	for choice: int in limit:
		picked.append(choice)
	return picked


# Prende o lascia la mossa choice del gruppo d'inizio del mostro index. Se ne ha già tante quante
# se ne scelgono, prima se ne lascia una.
func _toggle_move(index: int, choice: int) -> void:
	_told = choice
	var picked: PackedInt32Array = _picked_moves(index)
	var at: int = picked.find(choice)
	if at != -1:
		picked.remove_at(at)
		choice_changed.emit(false)
	elif picked.size() >= _move_count(index):
		choice_refused.emit()
	else:
		picked.append(choice)
		picked.sort()
		choice_changed.emit(true)
	_remembered_moves[index] = picked
	_refresh()


# I mostri scelti che non hanno ancora tutte le loro mosse.
func _missing_moves(picked: PackedInt32Array) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index: int in picked:
		if _picked_moves(index).size() < _move_count(index):
			found.append(index)
	return found


func _passive_index(index: int) -> int:
	return clampi(_remembered_passives.get(index, 0), 0, maxi(roster.monsters[index].passives.size() - 1, 0))


# La passiva scelta per il mostro index del roster (null se non ne ha).
func _picked_passive(index: int) -> PassiveData:
	var options: Array[PassiveData] = roster.monsters[index].passives
	return options[_passive_index(index)] if not options.is_empty() else null


# --- Cosa si vede --------------------------------------------------------------------------

func _refresh(at_once: bool = false) -> void:
	if not _open:
		return
	var state: FirstState = _state()
	_stage.show_state(state, at_once)
	_page.show_state(state)


func _state() -> FirstState:
	var state: FirstState = FirstState.new()
	state.step = _step
	state.single = _is_single()
	state.monsters = roster.monsters
	state.looked = _looked
	state.pointed = _pointed
	state.team = _selected()
	state.places = _field_size()
	if not _is_single():
		state.left_out = _order.slice(_field_size())
	var data: MonsterData = roster.monsters[_looked]
	state.note = _note_for(data)
	state.passives = data.passives
	state.passive = _passive_index(_looked)
	state.moves = data.start_move_choices()
	state.picked = _picked_moves(_looked)
	state.move_count = _move_count(_looked)
	state.told = _told
	state.has_characters = links_config != null
	state.classes = roster.classes
	state.class_index = _class
	for k: int in roster.classes.size():
		state.class_sizes.append(roster.field_size(k))
	state.look = _look
	state.worn = _worn_words() if wardrobe != null else ""
	state.missing = status_text() if not can_start() else ""
	state.go = _enter_text()
	state.trials = _trials()
	state.trials_open = _trials_open
	return state


# Cosa fa Invio adesso.
func _enter_text() -> String:
	var name_now: String = roster.monsters[_looked].name_at(0)
	match _step:
		FirstState.Step.WHO:
			if _is_single():
				return "parti con %s" % name_now
			if _is_full():
				return "avanti"
			return "porta %s" % name_now if not _selected().has(_looked) else _missing_monsters()
		FirstState.Step.MOVES:
			var short: PackedInt32Array = _missing_moves(_selected())
			if short.is_empty():
				return "avanti"
			return "scegli ancora una mossa" if short.has(_looked) else "manca una mossa a %s" % roster.monsters[short[0]].name_at(0)
	if not _is_full():
		return _missing_monsters()
	var without: PackedInt32Array = _missing_moves(_selected())
	return _go_text() if without.is_empty() else "manca una mossa a %s" % roster.monsters[without[0]].name_at(0)


func _missing_monsters() -> String:
	var count: int = _field_size() - _selected().size()
	return "scegli ancora %d mostr%s" % [count, "o" if count == 1 else "i"]


# Cosa indossa il domatore: gli abiti della classe, un set, o pezzi di set diversi.
func _worn_words() -> String:
	if _look.wears_class():
		return "gli abiti di classe"
	return _look.sets[0].title if _look.is_whole() else "un po' di tutto"


# --- Per le prove e la partita automatica --------------------------------------------------

## Se da qui si può partire, e cosa manca.
func can_start() -> bool:
	return _is_full() and _may_pick(_looked) and (_class >= 0 or roster.classes.is_empty()) and _missing_moves(_selected()).is_empty()


func status_text() -> String:
	if not _is_full():
		return "Mostri scelti: %d di %d." % [_selected().size(), _field_size()]
	if not _missing_moves(_selected()).is_empty():
		return "Manca una mossa a %s." % roster.monsters[_missing_moves(_selected())[0]].name_at(0)
	return "Manca la classe." if not can_start() else "Tutto pronto."


## Fa guardare il mostro index, come un clic sul suo nome.
func look_at(index: int) -> void:
	_look_at(index)


func step_now() -> FirstState.Step:
	return _step


func page() -> FirstPage:
	return _page


func stage() -> SunsetStage:
	return _stage


func wardrobe_screen() -> WardrobeScreen:
	return _wardrobe


## Dal tasto di debug (BonesKey): coi mostri a ossa o coi disegni interi.
func on_bones_toggled() -> void:
	_stage.on_bones_toggled()


## Le scene che si aprono da qui, coi loro tasti.
func trials() -> Array[PackedStringArray]:
	return _trials()

class_name ZonesSquadSelect
extends SquadSelect
## La scelta della squadra nella brughiera: solo il primo mostro (passiva e mosse) e la
## classe; gli altri li offre ZonesOffers. R ricomincia con lo stesso primo mostro e la
## stessa classe, ma con offerte nuove.

## Prima della schermata ci sono le domande (QuestionsScreen).
signal questions_wanted
## Comando di prova "rifai le domande", già confermato: la collezione si svuota.
signal start_over_wanted
## Subito prima del primo mostro: chi parte e com'è vestito (la classe a tutti gli altri si dice a squadra fatta).
signal leader_told(look: TamerLook, tamer_class: ClassData)
signal first_chosen(monster: MonsterData, passive: PassiveData, moves: Array[TechniqueData], places: int)

## Spento: si sceglie tutta la squadra, come nella partita normale (le prove che parlano
## d'altro e la partita automatica).
@export var offers: bool = true
## La prova "partire da soli": si sceglie il primo e si parte, senza offerte.
@export var solo: bool = false
## La collezione (CollectionSystem): la prima volta si risponde alle domande, che danno la sciarpa e il primo
## mostro; poi si sceglie fra quelli che si hanno, e chi manca è una sagoma nera. Spento: si hanno tutti.
@export var questions_first: bool = false

const SURE_TEXT: String = "Cancello i mostri presi e la sciarpa, e torniamo al lago?"

# Comando di prova "tutti i mostri": vale finché il gioco è aperto, la collezione non lo sa.
static var _sees_all: bool = false
# Quello nuovo che si è già messo in luce: lo si fa una volta sola, poi in luce torna l'ultimo usato.
static var _lit: MonsterData
# Mostri e classe dell'ultima volta: questa prova ha i suoi, la partita di sempre ritrova i propri.
static var _in_trial: bool = false
static var _aside: Array = []

var _picked_class: int = -1
var _keys: Dictionary[TypeData, String] = {}
# Quello che dice la collezione, e se la schermata sta aspettando che parli.
var _kept: Array[MonsterData] = []
var _newest: MonsterData
var _scarf: Texture2D
var _is_told: bool = false
var _is_waiting: bool = false
# La partita ricominciata con R, finché la collezione non ha parlato: la creatura vicina dipende da lei.
var _restart: Callable = Callable()
# Si è chiesto di rifare le domande: si risponde sì o no.
var _is_sure: bool = false


func _ready() -> void:
	_change_side(questions_first)
	super._ready()


static func _change_side(trial: bool) -> void:
	if trial == _in_trial:
		return
	_in_trial = trial
	var here: Array = [_remembered, _remembered_class]
	if not _aside.is_empty():
		_remembered = _aside[0]
		_remembered_class = _aside[1]
	_aside = here


## Da ZonesDraw: cosa rompe ogni elemento, e quanti ostacoli così ci saranno sulla mappa.
func on_keys_changed(notes: Dictionary[TypeData, String]) -> void:
	_keys = notes
	if is_node_ready() and _open:
		_refresh()


func _show_again() -> void:
	if not questions_first:
		super._show_again()
		return
	_is_waiting = not _is_told
	if _is_told and _scarf != null:
		_look.own_scarf = _scarf
		_remember_kept()
		super._show_again()
		return
	_open = false
	_screen.visible = false
	_stage.rest()
	if _is_told:
		questions_wanted.emit()


## Da CollectionSystem: chi si ha, chi è nuovo, e la sciarpa (null = le domande sono da fare).
func on_collection_told(kept: Array[MonsterData], newest: MonsterData, scarf: Texture2D) -> void:
	_kept = kept
	_newest = newest
	_scarf = scarf
	_is_told = true
	if not questions_first:
		return
	if _restart.is_valid():
		# Dopo, così la collezione l'hanno sentita tutti.
		_restart.call_deferred()
		_restart = Callable()
	elif _is_waiting or _open and scarf == null:
		_show_again()
	elif _open:
		_refresh()


# In luce chi è appena arrivato, o quello dell'ultima volta se si ha, o il primo che si ha.
func _remember_kept() -> void:
	if _newest != null and _newest != _lit:
		_remembered = PackedInt32Array([roster.monsters.find(_newest)])
	elif _remembered.is_empty() or not _may_pick(_remembered[0]):
		_remembered = PackedInt32Array([roster.monsters.find(_kept[0])])
	_lit = _newest


## Da QuestionsScreen: il primo mostro e la sciarpa. Passiva e mosse sono già scelte, quindi si arriva
## alla classe; tornando indietro si cambia tutto.
func on_questions_answered(first: MonsterData, scarf: Texture2D) -> void:
	_look.own_scarf = scarf
	_remembered = PackedInt32Array([roster.monsters.find(first)])
	super._show_again()
	_enter(FirstState.Step.CLASS)
	_refresh(true)


## Da QuestionsScreen (Esc).
func on_leave_wanted() -> void:
	to_title()


func to_title() -> void:
	super.to_title()
	if not title_scene.is_empty():
		leave_trial()


## Si esce dalla prova "da soli": la sciarpa delle domande è solo sua (fuori torna quella della classe), e
## così mostri e classe dell'ultima volta.
static func leave_trial() -> void:
	_look = _look.copy()
	_look.own_scarf = null
	_change_side(false)


# --- Chi manca, e i comandi di prova ---------------------------------------------------------

func _may_pick(index: int) -> bool:
	return not questions_first or _sees_all or _kept.has(roster.monsters[index])


func _state() -> FirstState:
	var state: FirstState = super._state()
	for index: int in roster.monsters.size():
		if not _may_pick(index):
			state.missing_lines.append(index)
	if questions_first and _newest != null:
		state.newest = roster.monsters.find(_newest)
	state.sure = SURE_TEXT if _is_sure else ""
	return state


func _enter_text() -> String:
	return super._enter_text() if _may_pick(_looked) else "non è ancora con te"


func status_text() -> String:
	return super.status_text() if _may_pick(_looked) else "Questa creatura non è ancora con te."


func _trials() -> Array[PackedStringArray]:
	if not questions_first:
		return []
	return [PackedStringArray(["start_over", "K", "rifai le domande"]), PackedStringArray(["all_monsters", "U", "solo chi hai" if _sees_all else "tutti i mostri"])]


func _do_trial(action: String) -> void:
	moved.emit()
	if action == "start_over":
		_is_sure = true
		_clicked_at = Time.get_ticks_msec()
	else:
		_sees_all = not _sees_all
		if not _may_pick(_looked):
			_enter(FirstState.Step.WHO)
	_refresh()


# Alla conferma si risponde sì o no: il resto aspetta.
func _key(event: InputEvent) -> void:
	if not _is_sure:
		super._key(event)
	elif event.is_action_pressed(&"pause_menu"):
		_answer_sure(false)
	elif event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_answer_sure(true)


func _click(click: InputEventMouseButton) -> void:
	if not _is_sure:
		super._click(click)
		return
	if not click.pressed or click.double_click or Time.get_ticks_msec() - _clicked_at < CLICK_WAIT * 1000.0:
		return
	var spot: FirstPage.Spot = _page.spot_at(click.position)
	if click.button_index == MOUSE_BUTTON_RIGHT:
		_answer_sure(false)
	elif click.button_index == MOUSE_BUTTON_LEFT and spot != null and spot.what in [&"yes", &"no"]:
		_answer_sure(spot.what == &"yes")


func _answer_sure(yes: bool) -> void:
	_is_sure = false
	_clicked_at = Time.get_ticks_msec()
	if yes:
		_sees_all = false
		_trials_open = false
		start_over_wanted.emit()
	else:
		_refresh()


func _note_for(data: MonsterData) -> String:
	return ZonesObstacleData.note_for(_keys, data)


func _is_single() -> bool:
	return offers or solo


func _picks_for(class_index: int) -> int:
	return 1 if _is_single() else super._picks_for(class_index)


func _go_text() -> String:
	return "vedi chi ti segue" if offers and not solo else super._go_text()


func _emit_choice(picked: PackedInt32Array, picked_class: int) -> void:
	if questions_first and not _is_told:
		_restart = _emit_choice.bind(picked, picked_class)
		return
	if solo or not offers:
		super._emit_choice(picked, picked_class)
		return
	# La classe si dice a tutti solo quando la squadra è fatta: fin lì si può tornare indietro.
	_picked_class = picked_class
	var first: int = picked[0]
	leader_told.emit(_look, roster.classes[picked_class])
	first_chosen.emit(roster.monsters[first], _picked_passive(first), moves_for(first), roster.field_size(picked_class))


## Da ZonesOffers: la squadra è al completo, nell'ordine in cui è arrivata.
func on_squad_ready(monsters: Array[MonsterData], passives: Array[PassiveData], moves: Array) -> void:
	_announce_class(roster.classes[_picked_class])
	_send(monsters, passives, moves)


## Da ZonesOffers: si torna a scegliere il primo.
func on_first_reopened() -> void:
	_show_again()

class_name ZonesSquadSelect
extends SquadSelect
## La scelta della squadra nella brughiera: solo il primo mostro (passiva e mosse) e la
## classe; gli altri li offre ZonesOffers. R ricomincia con lo stesso primo mostro e la
## stessa classe, ma con offerte nuove.

## Prima della schermata ci sono le domande (QuestionsScreen).
signal questions_wanted
signal first_chosen(monster: MonsterData, passive: PassiveData, moves: Array[TechniqueData], places: int)

## Spento: si sceglie tutta la squadra, come nella partita normale (le prove che parlano
## d'altro e la partita automatica).
@export var offers: bool = true
## La prova "partire da soli": si sceglie il primo e si parte, senza offerte.
@export var solo: bool = false
## Prima di scegliere si risponde alle domande: danno la sciarpa e il primo mostro. Si fanno una volta
## per ogni volta che si entra in questa prova.
@export var questions_first: bool = false

# Le risposte restano ricominciando con R o tornando qui con C.
static var _is_answered: bool = false

var _picked_class: int = -1
var _keys: Dictionary[TypeData, String] = {}


## Da ZonesDraw: cosa rompe ogni elemento, e quanti ostacoli così ci saranno sulla mappa.
func on_keys_changed(notes: Dictionary[TypeData, String]) -> void:
	_keys = notes
	if is_node_ready() and _open:
		_refresh()


func _show_again() -> void:
	if not questions_first or _is_answered:
		super._show_again()
		return
	_screen.visible = false
	_stage.rest()
	# Nella scena c'è ancora chi si sta preparando.
	questions_wanted.emit.call_deferred()


## Da QuestionsScreen: il primo mostro e la sciarpa. Passiva e mosse sono già scelte, quindi si arriva
## alla classe; tornando indietro si cambia tutto.
func on_questions_answered(first: MonsterData, scarf: Texture2D) -> void:
	_is_answered = true
	_look.own_scarf = scarf
	_remembered = PackedInt32Array([roster.monsters.find(first)])
	super._show_again()
	_enter(FirstState.Step.CLASS)
	_refresh(true)


## Da QuestionsScreen (V).
func on_leave_wanted() -> void:
	_leave_for(other_game_scene)


# La sciarpa delle domande è solo di questa prova: fuori di qui torna quella della classe.
func _leave_for(scene: String) -> void:
	if questions_first and not scene.is_empty():
		_is_answered = false
		_look.own_scarf = null
	super._leave_for(scene)


func _open_boss_duel() -> void:
	super._open_boss_duel()
	if questions_first:
		_is_answered = false
		_look = _look.copy()
		_look.own_scarf = null


func _note_for(data: MonsterData) -> String:
	return ZonesObstacleData.note_for(_keys, data)


func _is_single() -> bool:
	return offers or solo


func _picks_for(class_index: int) -> int:
	return 1 if _is_single() else super._picks_for(class_index)


func _go_text() -> String:
	return "vedi chi ti segue" if offers and not solo else super._go_text()


func _emit_choice(picked: PackedInt32Array, picked_class: int) -> void:
	if solo or not offers:
		super._emit_choice(picked, picked_class)
		return
	# La classe si dice a tutti solo quando la squadra è fatta: fin lì si può tornare indietro.
	_picked_class = picked_class
	var first: int = picked[0]
	first_chosen.emit(roster.monsters[first], _picked_passive(first), moves_for(first), roster.field_size(picked_class))


## Da ZonesOffers: la squadra è al completo, nell'ordine in cui è arrivata.
func on_squad_ready(monsters: Array[MonsterData], passives: Array[PassiveData], moves: Array) -> void:
	_announce_class(roster.classes[_picked_class])
	_send(monsters, passives, moves)


## Da ZonesOffers: si torna a scegliere il primo.
func on_first_reopened() -> void:
	_show_again()

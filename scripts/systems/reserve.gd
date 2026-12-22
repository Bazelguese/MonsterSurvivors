class_name ReserveSystem
extends Node
## La riserva (docs/PIANO_RISERVA.md; DESIGN.md, "La riserva"): dice chi dei
## mostri posseduti è in campo, e in quale posto, e chi è in riserva. Un mostro
## tiene sempre il suo numero (quello degli elenchi della Squadra): cambiare
## posto non sposta livelli, mosse, carte o vita. Ogni sistema ascolta
## field_changed e salta chi è fuori (is_out).
##
## Debug: F8 aggiunge un mostro alla riserva finché c'è posto, poi scambia il
## mostro del primo posto col primo della riserva (gratis, senza ricarica).

## Chi è in campo (field[posto] = mostro) e chi è in riserva, nell'ordine in
## cui ci è entrato. Parte con la squadra e a ogni cambio.
signal field_changed(field: PackedInt32Array, reserve: PackedInt32Array)
## Debug: la squadra deve aggiungere questo mostro alla riserva.
signal recruit_requested(data: MonsterData)
## Quanti posti liberi ha la riserva, e il numero che avrebbe un mostro in più.
signal room_changed(free: int, next_monster: int)
## Un cambio fatto dal giocatore: quanto Focus costa, e chi esce ed entra.
signal swap_paid(cost: float)
signal swap_made(leaving: int, entering: int)
## Secondi di gioco che mancano al prossimo cambio (0 = si può), e quanti sono
## in tutto.
signal swap_recharge_changed(left: float, total: float)

@export var config: ReserveConfig

## Da qui il tasto di debug prende i mostri da aggiungere.
@export var roster: RosterData

var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _places: int = 0
var _swap_left: float = 0.0
var _sim_speed: float = 1.0
var _focus: float = 0.0
var _squad: Array[MonsterData] = []  # per numero del mostro


## Se il mostro è fuori dal campo. Con field vuoto (scene senza riserva) sono
## tutti in campo; un mostro appena aggiunto, che field non conosce, è fuori.
static func is_out(in_field: PackedInt32Array, monster: int) -> bool:
	return not in_field.is_empty() and not in_field.has(monster)


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_reserve") and not _field.is_empty():
		_debug_step()


## Da collegare al segnale class_chosen della schermata di scelta: quanti
## posti ha la riserva.
func on_class_chosen(tamer_class: ClassData) -> void:
	_places = tamer_class.reserve_monsters


## Da collegare al segnale squad_chosen della schermata di scelta: in campo
## tutti quelli scelti, riserva vuota.
func on_squad_chosen(chosen: Array[MonsterData]) -> void:
	_squad = chosen.duplicate()
	_field.clear()
	_reserve.clear()
	for monster: int in chosen.size():
		_field.append(monster)
	_announce()


## Da collegare al segnale monster_replaced della Squadra: un mostro che non
## c'era va in riserva; uno che prende il posto di un altro resta dov'era quello.
func on_monster_replaced(monster: int, data: MonsterData, _level: int, _passive: PassiveData) -> void:
	if _field.is_empty() or monster < 0:
		return
	while _squad.size() <= monster:
		_squad.append(null)
	_squad[monster] = data
	if not _field.has(monster) and not _reserve.has(monster):
		_reserve.append(monster)
		_announce()


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount


## Fa passare la ricarica del cambio (secondi di gioco).
func advance(sim_delta: float) -> void:
	if _swap_left <= 0.0 or sim_delta <= 0.0:
		return
	_swap_left = maxf(_swap_left - sim_delta, 0.0)
	swap_recharge_changed.emit(_swap_left, config.swap_recharge_seconds)


## Da collegare al segnale swap_requested della lista del Focus: il cambio del
## giocatore, se la ricarica è finita e il Focus basta.
func on_swap_requested(leaving: int, entering: int) -> void:
	if _swap_left > 0.0 or _focus < config.swap_focus_cost or not _field.has(leaving) or not _reserve.has(entering):
		return
	swap_paid.emit(config.swap_focus_cost)
	swap(leaving, entering)
	_swap_left = config.swap_recharge_seconds
	swap_recharge_changed.emit(_swap_left, config.swap_recharge_seconds)
	swap_made.emit(leaving, entering)


## Quanti secondi di gioco mancano al prossimo cambio (per le prove).
func swap_left() -> float:
	return _swap_left


## Mette entering (dalla riserva) nel posto di leaving (in campo). Falso, e non
## succede niente, se non sono dove dovrebbero.
func swap(leaving: int, entering: int) -> bool:
	var place: int = _field.find(leaving)
	var seat: int = _reserve.find(entering)
	if place == -1 or seat == -1:
		return false
	_field[place] = entering
	_reserve[seat] = leaving
	_announce()
	return true


## Chi è in campo e chi in riserva (per le prove).
func field() -> PackedInt32Array:
	return _field.duplicate()


func reserve() -> PackedInt32Array:
	return _reserve.duplicate()


func _announce() -> void:
	field_changed.emit(_field.duplicate(), _reserve.duplicate())
	room_changed.emit(maxi(_places - _reserve.size(), 0), _squad.size())


func _debug_step() -> void:
	if _reserve.size() >= _places:
		if not _reserve.is_empty():
			swap(_field[0], _reserve[0])
		return
	if roster == null:
		return
	for data: MonsterData in roster.monsters:
		if not _squad.has(data):
			recruit_requested.emit(data)
			return

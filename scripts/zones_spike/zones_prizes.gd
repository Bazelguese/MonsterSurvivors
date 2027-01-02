class_name ZonesPrizes
extends Node
## I premi delle roccaforti (prova sulla brughiera, docs/PIANO_ZONE.md): deciso il patto
## col guardiano, in mezzo al luogo si accende il premio. Si prende con E quando si
## vuole, una volta sola: un premio che adesso non serve, o una scelta lasciata a metà,
## non lo consuma. Chi cura, evolve e insegna sono i sistemi del gioco.

enum State { DARK, LIT, TAKEN }

signal states_changed(states: PackedByteArray)
## Il premio che si può prendere adesso (-1 = nessuno).
signal prompt_changed(index: int)
signal told(what: String, more: String, color: Color)
## La schermata è aperta: il gioco si ferma.
signal choice_changed(active: bool)
## Per la schermata: quali mostri, e perché uno non si può scegliere ("" = si può);
## levels: quanti livelli dà, se non evolve nessuno (0 = evolve). E per le mosse.
signal stages_offered(prize: ZonesPrizeData, squad: Array[MonsterData], stages: PackedInt32Array, blocked: PackedStringArray, levels: int)
signal moves_offered(prize: ZonesPrizeData, squad: Array[MonsterData], stages: PackedInt32Array, blocked: PackedStringArray, forgotten: Array, coming: Array)
## Un posto in più: chi entrerebbe subito in campo (null = nessuno), quanti posti ci sono
## di qua e di là, e dove se ne può aggiungere uno.
signal places_offered(prize: ZonesPrizeData, entering: MonsterData, stage: int, field_places: int, reserve_places: int, more_field: bool, more_reserve: bool)
signal place_gifted(in_field: bool)
signal moves_wanted
## Prima di ogni offerta, alla schermata: dov'è la luce (Vector2.INF = chiusa).
signal spot_told(at: Vector2)
signal prize_taken(index: int, prize: ZonesPrizeData)
signal prize_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx)
signal tamer_healed(fraction: float)
signal squad_healed
signal stage_gifted(monster: int)
signal levels_gifted(monster: int, count: int)
signal move_gifted(monster: int, move: TechniqueData)
signal focus_gifted(amount: float)

@export var config: ZonesConfig

const BURST_RADIUS: float = 6.0

var _states: PackedByteArray = PackedByteArray()
var _tamer: Vector2 = Vector2.ZERO
var _prompt: int = -1
var _pact_near: bool = false  # E adesso serve al patto
var _choosing: bool = false  # il gioco è fermo per una scelta, o è aperto il Focus
var _scene: bool = false
var _open: int = -1  # il premio di cui si sta scegliendo
var _levels: int = 0
# La mossa scelta, finché il mostro non l'ha imparata: [premio, mostro, mossa].
var _teaching: Array = []
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
# Posti in campo, posti in riserva, e se ne può crescere uno di qua o di là.
var _places: Array = [0, 0, false, false]
var _hurt: Dictionary[int, bool] = {}
var _tamer_hurt: bool = false

var _over: bool = false


func _process(_delta: float) -> void:
	var now: int = -1
	if not _over and not _choosing and not _scene and not _pact_near and _open < 0 and _teaching.is_empty():
		for k: int in _states.size():
			if _states[k] == State.LIT and _tamer.distance_to(spot(k)) <= config.prize_reach:
				now = k
	if now != _prompt:
		_prompt = now
		prompt_changed.emit(now)


func _unhandled_input(event: InputEvent) -> void:
	if _prompt >= 0 and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_use(_prompt)


## Da ZonesGiant: è sbucato lui, i premi rimasti restano indietro.
func on_giant_surfaced(_center: Vector2) -> void:
	_over = true


## Dove si accende il premio di una roccaforte.
func spot(index: int) -> Vector2:
	return config.strongholds[index].center + config.strongholds[index].prize_spot


func state_of(index: int) -> State:
	return _states[index] as State


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_states.resize(config.strongholds.size())


func on_guardian_settled(index: int) -> void:
	if _states[index] != State.DARK:
		return  # ripresa al Colosso: il premio è rimasto com'era
	_set_state(index, State.LIT)
	told.emit("Il premio è acceso: %s" % config.strongholds[index].prize.display_name, "Prendilo con E quando vuoi: resta lì", config.strongholds[index].prize.color)


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_scene_changed(active: bool) -> void:
	_scene = active


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


func on_places_changed(field_places: int, reserve_places: int, more_field: bool, more_reserve: bool) -> void:
	_places = [field_places, reserve_places, more_field, more_reserve]


func on_life_changed(monster: int, life: float, max_life: float) -> void:
	_hurt[monster] = life < max_life - 0.5


func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hurt = hp < max_hp


## Dalla schermata: il mostro scelto, la mossa scelta, o "ci penso dopo".
func on_monster_picked(monster: int) -> void:
	var index: int = _close()
	if _levels > 0:
		levels_gifted.emit(monster, _levels)
	else:
		stage_gifted.emit(monster)
	_take(index)


func on_move_picked(monster: int, move: TechniqueData) -> void:
	if _open < 0:
		return  # era per un passaggio (ZonesPassages)
	_teaching = [_close(), monster, move]
	move_gifted.emit(monster, move)


func on_place_picked(in_field: bool) -> void:
	var index: int = _close()
	# Il nome adesso: dopo, in riserva c'è qualcun altro.
	var entering: MonsterData = _entering()
	var entering_name: String = entering.name_at(_stages[_reserve[0]]) if entering != null else ""
	place_gifted.emit(in_field)
	_take(index)
	if not in_field:
		told.emit("Un posto in più in riserva", "Per il prossimo patto", config.strongholds[index].prize.color)
	elif entering_name.is_empty():
		told.emit("Un posto in più in campo", "È vuoto: lo riempie il prossimo patto", config.strongholds[index].prize.color)
	else:
		told.emit("Un posto in più in campo", "Entra %s" % entering_name, config.strongholds[index].prize.color)


func on_choice_left() -> void:
	if _open >= 0:
		_close()


## Da MovesSystem: l'elenco per la schermata; imparata, il premio è preso; se si chiude
## senza impararla, il premio resta.
func on_gift_moves_listed(forgotten: Array, coming: Array) -> void:
	if _open < 0:
		return
	var blocked: PackedStringArray = PackedStringArray()
	var free: int = 0
	for monster: int in _squad.size():
		blocked.append("In riserva" if ReserveSystem.is_out(_field, monster) else ("Le sa già tutte" if (forgotten[monster] as Array).is_empty() and (coming[monster] as Array).is_empty() else ""))
		free += 1 if blocked[monster].is_empty() else 0
	if free == 0:
		_close()
		told.emit("In campo sanno già tutte le mosse", "Il premio resta acceso", Color.WHITE)
		return
	moves_offered.emit(config.strongholds[_open].prize, _squad, _stages, blocked, forgotten, coming)


func on_move_learned(monster: int, move: TechniqueData, _replaced: TechniqueData) -> void:
	if not _teaching.is_empty() and _teaching[1] == monster and _teaching[2] == move:
		var index: int = _teaching[0]
		_teaching = []
		_take(index)


func on_learning_changed(active: bool) -> void:
	if not active and not _teaching.is_empty():
		_teaching = []
		told.emit("Mossa rifiutata", "Il premio resta acceso", Color.WHITE)


# --- I premi --------------------------------------------------------------------------------

func _use(index: int) -> void:
	var prize: ZonesPrizeData = config.strongholds[index].prize
	match prize.kind:
		ZonesPrizeData.Kind.CURE:
			if not _tamer_hurt and not _hurt.values().has(true):
				told.emit("State già tutti bene", "La Cura resta accesa: torna quando serve", prize.color)
				return
			tamer_healed.emit(1.0)
			squad_healed.emit()
			_take(index)
		ZonesPrizeData.Kind.EVOLUTION:
			_begin(index)
			_offer_stages(prize)
		ZonesPrizeData.Kind.MOVES:
			_begin(index)
			moves_wanted.emit()
		ZonesPrizeData.Kind.LEVELS:
			for monster: int in _squad.size():
				levels_gifted.emit(monster, config.squad_levels)
			_take(index)
		ZonesPrizeData.Kind.FOCUS:
			focus_gifted.emit(config.focus_gift)
			_take(index)
		ZonesPrizeData.Kind.PLACE:
			if not _places[2] and not _places[3]:
				told.emit("La squadra è già al completo", "Il premio resta acceso", prize.color)
				return
			_begin(index)
			var entering: MonsterData = _entering()
			places_offered.emit(prize, entering, _stages[_reserve[0]] if entering != null else 0, _places[0], _places[1], _places[2], _places[3])


# Chi prende subito un posto nuovo in campo: il primo della riserva.
func _entering() -> MonsterData:
	return _squad[_reserve[0]] if not _reserve.is_empty() else null


func _offer_stages(prize: ZonesPrizeData) -> void:
	var blocked: PackedStringArray = PackedStringArray()
	var grown: int = 0
	for monster: int in _squad.size():
		var last: bool = _stages[monster] >= _squad[monster].stages.size() - 1
		grown += 1 if last else 0
		blocked.append("Già all'ultimo stadio" if last else ("In riserva" if ReserveSystem.is_out(_field, monster) else ""))
	_levels = 0
	if grown == _squad.size():
		_levels = config.spare_levels
		for monster: int in _squad.size():
			blocked[monster] = "In riserva" if ReserveSystem.is_out(_field, monster) else ""
	if not blocked.has(""):
		_close()
		told.emit("In campo sono già tutti all'ultimo stadio", "Porta in campo chi può crescere: il premio resta acceso", prize.color)
		return
	stages_offered.emit(prize, _squad, _stages, blocked, _levels)


func _begin(index: int) -> void:
	_open = index
	choice_changed.emit(true)
	spot_told.emit(spot(index))


func _close() -> int:
	var index: int = _open
	_open = -1
	choice_changed.emit(false)
	spot_told.emit(Vector2.INF)
	return index


func _take(index: int) -> void:
	var prize: ZonesPrizeData = config.strongholds[index].prize
	_set_state(index, State.TAKEN)
	prize_shown.emit(TechniqueData.Shape.CIRCLE, spot(index), spot(index), BURST_RADIUS, prize.color, TechniqueData.Vfx.SHOCKWAVE)
	prize_taken.emit(index, prize)
	if prize.kind == ZonesPrizeData.Kind.CURE:
		told.emit("Siete tutti sani!", "Anche chi è in riserva", prize.color)
	elif prize.kind == ZonesPrizeData.Kind.LEVELS:
		told.emit("Due livelli a tutti!", "Anche a chi è in riserva", prize.color)
	elif prize.kind == ZonesPrizeData.Kind.FOCUS:
		told.emit("Focus massimo +%d" % roundi(config.focus_gift), "Vale anche nel duello col boss", prize.color)


func _set_state(index: int, state: State) -> void:
	_states[index] = state
	states_changed.emit(_states.duplicate())

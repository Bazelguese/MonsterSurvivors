class_name DuelRiddles
extends RefCounted
## Gli enigmi della sfinge nel duello (docs/DESIGN.md, "La sfinge"): uno all'inizio di ogni
## giro, vale fino al prossimo, difesa compresa. Chiede solo cose che la squadra può fare in
## quel giro; il premio sono tacche della sua linea. È un pezzo del sistema Duello: i segnali
## sono i suoi. Gli stessi enigmi dell'orda (RiddleConfig, campo riddles di GaugeData).

const Kind := RiddleData.Kind

var duel: DuelSystem
# Cosa chiede ogni mostro adesso, e cosa ha chiesto l'ultima volta [facile, difficile].
var _asks: Dictionary[int, Array] = {}
var _last: Dictionary[int, Array] = {}


func _init(system: DuelSystem) -> void:
	duel = system


func _config(fighter: int) -> RiddleConfig:
	var monster: MonsterData = duel._setup.fighters[fighter].monster
	return monster.gauge.riddles if monster != null and monster.gauge != null and duel._lines.line(fighter) != null else null


## Quello che chiede adesso il mostro (vuoto = niente).
func asked(fighter: int) -> Array[RiddleAsk]:
	var out: Array[RiddleAsk] = []
	out.assign(_asks.get(fighter, []))
	return out


## Il giro comincia: ogni sfinge in piedi ne fa uno (due con Domanda doppia).
func begin_round() -> void:
	for i: int in duel._setup.fighters.size():
		var config: RiddleConfig = _config(i)
		if config == null:
			continue
		_asks.erase(i)
		if not duel.is_fighter_down(i):
			_ask(i, config)
		_tell(i)


## Chi era nel posto esce (il cambio), o va a terra: la sua domanda se ne va con lui.
func fighter_left(fighter: int) -> void:
	_last.erase(fighter)
	drop(fighter)


func drop(fighter: int) -> void:
	if _asks.has(fighter):
		_asks.erase(fighter)
		_tell(fighter)


func _tell(fighter: int) -> void:
	duel.riddles_changed.emit(fighter, asked(fighter))


# --- Cosa chiede ---

func _ask(fighter: int, config: RiddleConfig) -> void:
	var twice: bool = duel._passives.has(fighter, PassiveData.Effect.TWO_ANSWERS)
	var able: Array[RiddleData] = config.list.filter(func(one: RiddleData) -> bool: return one.in_duel and _can(one))
	var last: Array = _last.get(fighter, [null, null])
	var asks: Array[RiddleAsk] = []
	for hard: int in (2 if twice else 1):
		var fit: Array[RiddleData] = able if not twice else able.filter(func(one: RiddleData) -> bool: return one.is_hard == (hard == 1))
		var one: RiddleData = RiddleConfig.pick(fit, last[hard])
		if one == null:
			continue
		last[hard] = one
		asks.append(RiddleAsk.new(one, config.hard_seals if hard == 1 else config.seals, _elements().pick_random() if one.kind == Kind.ELEMENT else null))
	_last[fighter] = last
	_asks[fighter] = asks


# Le mosse che si possono fare in questo giro: [chi, voce, mossa, versione].
func _moves() -> Array[Array]:
	var out: Array[Array] = []
	for i: int in duel._setup.fighters.size():
		if duel.is_fighter_down(i) or duel._passives.sleeps(i):
			continue
		var moves: Array[TechniqueData] = duel._setup.fighters[i].moves
		for k: int in moves.size():
			var data: DuelMoveData = duel._moves.version_of(moves[k])
			if data != null and not duel.is_resting(i, k + 1) and duel._moves.wasted_reason(i, data) == "" and duel.full_cost(data) <= duel._focus:
				out.append([i, k + 1, moves[k], data])
	return out


func _elements() -> Array[TypeData]:
	var out: Array[TypeData] = []
	for row: Array in _moves():
		var type: TypeData = row[2].type
		if type != null and type.element_state != TypeData.ElementState.NONE and not out.has(type):
			out.append(type)
	return out


func _can(one: RiddleData) -> bool:
	var moves: Array[Array] = _moves()
	match one.kind:
		Kind.REACTION:
			return moves.any(func(row: Array) -> bool: return row[2].can_start_reactions() and _touches(row[3]) and _marked_for(row))
		Kind.ELEMENT:
			return not _elements().is_empty()
		Kind.HARMLESS:
			return moves.any(func(row: Array) -> bool: return row[2].is_harmless())
		Kind.INTERLOCK:
			return duel.config.interlocks != null and moves.any(func(row: Array) -> bool: return _locks_with(row, moves))
		Kind.COMBO:
			return duel.config.preparations and moves.any(func(row: Array) -> bool: return _closes_with(row, moves))
		Kind.REST:
			return duel.config.counts_actions() and _standing() >= 2
		Kind.STAGGER:
			return not duel._down and duel._stagger_max > 0 and moves.any(func(row: Array) -> bool: return _pushes(row[2].type, row[3]))
	return false


func _touches(data: DuelMoveData) -> bool:
	return data.strikes() or data.leaves_mark


# Il boss ha già un segno di un altro elemento, o un altro può lasciarlo.
func _marked_for(row: Array) -> bool:
	var type: TypeData = row[2].type
	if duel._mark != null and duel._mark != type:
		return true
	for i: int in duel._setup.fighters.size():
		if i != row[0] and not duel.is_fighter_down(i) and duel._setup.fighters[i].monster.primary_type != type:
			return true
	return false


# Il boss ha lo stato con cui la mossa si incastra, o un'altra lo lascia.
func _locks_with(row: Array, moves: Array[Array]) -> bool:
	for lock: InterlockData in duel.config.interlocks.of_move(row[2]):
		if duel._states.has(lock.state) or moves.any(func(other: Array) -> bool: return other[0] != row[0] and other[3].strikes() and other[2].element_state() == lock.state):
			return true
	return false


# La mossa chiude, e un compagno può preparare quello che le serve.
func _closes_with(row: Array, moves: Array[Array]) -> bool:
	if not duel._moves.waits_companion(row[3]) or row[3].opening == null:
		return false
	return moves.any(func(other: Array) -> bool: return other[0] != row[0] and other[3].role == DuelMoveData.Role.PREPARE and other[3].opening == row[3].opening)


# La mossa riempie lo Squilibrio: il boss è debole, o lo spinge.
func _pushes(type: TypeData, data: DuelMoveData) -> bool:
	return data.strikes() and (duel._matchup(type) > 0 or data.push > 0 and duel._matchup(type) >= 0) or data.effect_of(DuelMoveEffect.Kind.SHOVE) != null


func _standing() -> int:
	var count: int = 0
	for i: int in duel._setup.fighters.size():
		count += 0 if duel.is_fighter_down(i) else 1
	return count


# --- Le risposte ---

func _heard(kind: Kind, element: TypeData = null) -> void:
	for i: int in _asks.keys():
		for ask: RiddleAsk in asked(i):
			if ask.data.kind == kind and (kind != Kind.ELEMENT or ask.element == element):
				_solve(i, ask)
				break


func reacted() -> void:
	_heard(Kind.REACTION)


func locked() -> void:
	_heard(Kind.INTERLOCK)


func staggered() -> void:
	_heard(Kind.STAGGER)


## Una mossa chiusa da un mostro dopo che un altro aveva preparato.
func combined() -> void:
	_heard(Kind.COMBO)


## Una mossa è stata fatta (nel turno del giocatore).
func move_done(move: TechniqueData, element: TypeData) -> void:
	_heard(Kind.ELEMENT, element)
	if move.is_harmless():
		_heard(Kind.HARMLESS)


## Il turno del giocatore è finito: acted = chi ha agito.
func end_player_turn(acted: PackedByteArray) -> void:
	if _standing() < 2:
		return
	for i: int in acted.size():
		if acted[i] == 0 and not duel.is_fighter_down(i):
			_heard(Kind.REST)
			return


func _solve(fighter: int, ask: RiddleAsk) -> void:
	_asks.erase(fighter)
	duel._lines.gain(fighter, ask.seals)
	_tell(fighter)
	duel.riddle_solved.emit(fighter, ask.seals)


# --- Cosa si legge ---

## La carta di una mossa che risponde ("" = no). reacts: farebbe una reazione adesso.
func boost_text(fighter: int, choice: int, data: DuelMoveData, element: TypeData, reacts: bool) -> String:
	if data == null or _asks.is_empty():
		return ""
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	for i: int in _asks.keys():
		for ask: RiddleAsk in asked(i):
			var right: bool = false
			match ask.data.kind:
				Kind.REACTION:
					right = reacts
				Kind.ELEMENT:
					right = ask.element == element
				Kind.HARMLESS:
					right = move.is_harmless()
				Kind.INTERLOCK:
					right = not duel._moves.launch_now(fighter, data).locks.is_empty()
				Kind.COMBO:
					right = combines(fighter, data)
				Kind.STAGGER:
					right = not duel._down and _pushes(element, data)
			if right:
				return "risponde a %s: +%d" % [duel.fighter_title(i), ask.seals]
	return ""


## Vero se la mossa chiude quello che un compagno ha preparato.
func combines(fighter: int, data: DuelMoveData) -> bool:
	return data != null and duel._moves.is_opened(fighter, data) and not duel._moves.is_open_alone(data)

class_name SquadRiddles
extends RefCounted
## Gli enigmi della sfinge nell'orda (docs/DESIGN.md, "La sfinge"): quando li fa, cosa chiede
## alla squadra che c'è adesso, se la risposta è arrivata. Il premio va nella sua riserva
## (GaugeData, RIDDLES). È un pezzo della Squadra: i segnali sono i suoi.

const Kind := RiddleData.Kind
## Ogni quanto si dice quanto tempo resta.
const TELL_EVERY: float = 0.2


## L'enigma di un mostro.
class Turn:
	## Secondi di gioco al prossimo, e quanti ne restano per questo.
	var wait: float = 0.0
	var left: float = 0.0
	var asks: Array[RiddleAsk] = []
	## Le ultime richieste, facile e difficile: non si ripetono subito.
	var last: Array[RiddleData] = [null, null]
	var told: float = 0.0


var _squad: Squad
var _turns: Dictionary[int, Turn] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func _config(m: int) -> RiddleConfig:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge.riddles if gauge != null and gauge.fill == GaugeData.Fill.RIDDLES else null


## La squadra è nuova, o nel posto monster c'è un altro (-1 = tutti).
func reset(monster: int = -1) -> void:
	for m: int in _turns.keys():
		if monster == -1 or m == monster:
			_drop(m)
			_turns.erase(m)


## Quello che chiede adesso il mostro m.
func asked(m: int) -> Array[RiddleAsk]:
	return _turns[m].asks if _turns.has(m) else ([] as Array[RiddleAsk])


func advance(sim_delta: float) -> void:
	# Chi risponde dal Focus non ha fretta: il tempo riparte finita la raffica.
	if sim_delta <= 0.0 or _squad._focus_active or not _squad._queue_slots.is_empty():
		return
	for m: int in _squad.monsters.size():
		var config: RiddleConfig = _config(m)
		if config == null:
			continue
		if _squad._is_out(m) or _squad._is_down(m) or _squad._arriving[m] == 1:
			_drop(m)
			_turns.erase(m)
			continue
		if not _turns.has(m):
			_turns[m] = Turn.new()
			_turns[m].wait = config.first
		var turn: Turn = _turns[m]
		turn.wait = maxf(turn.wait - sim_delta, 0.0)
		if turn.asks.is_empty():
			if turn.wait <= 0.0 and _near() >= config.enemies:
				_ask(m, turn, config)
			continue
		turn.left -= sim_delta
		for ask: RiddleAsk in turn.asks.duplicate():
			if ask.data.kind == Kind.UNTOUCHED:
				ask.done += sim_delta
				if ask.done >= ask.data.count:
					_solve(m, ask)
					break
		if turn.asks.is_empty():
			continue
		if turn.left <= 0.0:
			_drop(m)
		elif absf(turn.told - turn.left) >= TELL_EVERY:
			_tell(m)


func _near() -> int:
	var count: int = 0
	for side: int in _squad._side_counts:
		count += side
	return count


# --- Cosa chiede --------------------------------------------------------------

func _ask(m: int, turn: Turn, config: RiddleConfig) -> void:
	var twice: bool = _squad._inborn.with(m, PassiveData.Effect.TWO_ANSWERS) != null
	var able: Array[RiddleData] = config.list.filter(func(one: RiddleData) -> bool: return one.in_horde and _can(one, config))
	for hard: int in (2 if twice else 1):
		var fit: Array[RiddleData] = able if not twice else able.filter(func(one: RiddleData) -> bool: return one.is_hard == (hard == 1))
		var one: RiddleData = RiddleConfig.pick(fit, turn.last[hard])
		if one == null:
			continue
		turn.last[hard] = one
		turn.asks.append(RiddleAsk.new(one, config.hard_seals if hard == 1 else config.seals, _elements().pick_random() if one.kind == Kind.ELEMENT else null))
	turn.wait = config.every
	turn.left = config.seconds
	if not turn.asks.is_empty():
		_tell(m)


# Le mosse che si possono lanciare prima che scada.
func _moves() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for slot: int in _squad._techniques.size():
		var m: int = _squad._technique_owner[slot]
		if not _squad._is_out(m) and not _squad._is_down(m) and _squad._cooldown_left[slot] <= _READY_IN and _squad._gauges.refusal(m, _squad._techniques[slot], _squad._gauges.value(m)) == "":
			out.append(_squad._techniques[slot])
	return out

## Una mossa in ricarica conta se torna in tempo, con un po' di margine.
const _READY_IN: float = 8.0


func _elements() -> Array[TypeData]:
	var out: Array[TypeData] = []
	for move: TechniqueData in _moves():
		if move.type != null and move.type.element_state != TypeData.ElementState.NONE and not out.has(move.type):
			out.append(move.type)
	return out


# Se la squadra di adesso lo sa fare.
func _can(one: RiddleData, config: RiddleConfig) -> bool:
	var moves: Array[TechniqueData] = _moves()
	match one.kind:
		Kind.REACTION:
			return moves.any(func(move: TechniqueData) -> bool: return move.can_start_reactions() and _marked_by_other(move, moves))
		Kind.ELEMENT:
			return not _elements().is_empty()
		Kind.HARMLESS:
			return moves.any(func(move: TechniqueData) -> bool: return move.is_harmless())
		Kind.INTERLOCK:
			return _squad.interlocks_config != null and moves.any(func(move: TechniqueData) -> bool: return _locks_with(move, moves))
		Kind.FALLS:
			return _near() >= config.falls_enemies and moves.any(func(move: TechniqueData) -> bool: return move.hurts())
		Kind.CROWD:
			return _near() >= config.crowd_enemies and moves.any(func(move: TechniqueData) -> bool: return move.strikes_at_launch() and not move.single_target)
		Kind.UNTOUCHED:
			return true
	return false


# Qualcuno può lasciare il segno di un altro elemento: con una mossa o con l'attacco base.
func _marked_by_other(move: TechniqueData, moves: Array[TechniqueData]) -> bool:
	for m: int in _squad.monsters.size():
		if not _squad._is_out(m) and not _squad._is_down(m) and _squad.monsters[m].primary_type != move.type:
			return true
	return moves.any(func(other: TechniqueData) -> bool: return other.can_start_reactions() and other.type != move.type)


# Un'altra mossa lascia lo stato con cui questa si incastra.
func _locks_with(move: TechniqueData, moves: Array[TechniqueData]) -> bool:
	for lock: InterlockData in _squad.interlocks_config.of_move(move):
		if moves.any(func(other: TechniqueData) -> bool: return other != move and other.element_state() == lock.state):
			return true
	return false


# --- Le risposte --------------------------------------------------------------

# Chi aspetta una risposta di questo genere: count è quanto se ne è fatto.
func _heard(kind: Kind, count: float = 1.0, element: TypeData = null) -> void:
	for m: int in _turns.keys():
		for ask: RiddleAsk in _turns[m].asks.duplicate():
			if ask.data.kind != kind or kind == Kind.ELEMENT and ask.element != element:
				continue
			ask.done = ask.done + count if kind == Kind.FALLS else count
			if ask.done >= ask.data.count:
				_solve(m, ask)
				break
			if kind == Kind.FALLS:
				_tell(m)


func reacted() -> void:
	_heard(Kind.REACTION)


func locked() -> void:
	_heard(Kind.INTERLOCK)


func fell(count: int) -> void:
	_heard(Kind.FALLS, count)


## La mossa technique ha preso count nemici con un colpo.
func struck(count: int) -> void:
	_heard(Kind.CROWD, count)


func launched(technique: TechniqueData) -> void:
	_heard(Kind.ELEMENT, 1.0, technique.type)
	if technique.is_harmless():
		_heard(Kind.HARMLESS)


## Il domatore ha perso vita: si ricomincia da capo.
func tamer_hurt() -> void:
	for m: int in _turns:
		for ask: RiddleAsk in _turns[m].asks:
			if ask.data.kind == Kind.UNTOUCHED:
				ask.done = 0.0


func _solve(m: int, ask: RiddleAsk) -> void:
	_turns[m].asks = []
	_squad._gauges.gain(m, ask.seals)
	_squad.riddles_changed.emit(m, [] as Array[RiddleAsk], 0.0, 0.0)
	_squad.riddle_solved.emit(m, ask.seals)


# Il tempo è finito, o chi chiede non c'è più: non si perde niente.
func _drop(m: int) -> void:
	if _turns.has(m) and not _turns[m].asks.is_empty():
		_turns[m].asks = []
		_squad.riddles_changed.emit(m, [] as Array[RiddleAsk], 0.0, 0.0)


func _tell(m: int) -> void:
	var turn: Turn = _turns[m]
	turn.told = turn.left
	_squad.riddles_changed.emit(m, turn.asks, turn.left, _config(m).seconds)

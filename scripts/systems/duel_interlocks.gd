class_name DuelInterlocks
extends RefCounted
## Gli incastri nel duello (docs/DESIGN.md, "Gli incastri"): cosa succede in più quando una
## mossa del tipo giusto trova il boss con lo stato giusto, in attacco e in difesa. È un pezzo
## del sistema Duello, come DuelPassives: chi può farli, le parole e i numeri stanno qui, e la
## carta e il colpo chiedono la stessa cosa. Senza DuelConfig.interlocks tutto è come prima.
## Ognuno vale una volta per giro; sbilanciato e carico quante volte capita, come sempre.

const State := TypeData.ElementState
const Skeleton := TechniqueData.Skeleton
const Kind := DuelMoveEffect.Kind
const Part := DuelInterventionPart.Kind
## Quello che resta in campo per qualche giro, e quello che scatta e si riapre.
const LASTING: PackedInt32Array = [Kind.LINGER, Kind.RETURN, Kind.CREATURES, Kind.HEAL_LATER, Kind.FLOOD]
const TRAPS: PackedInt32Array = [Kind.TRAP, Kind.HIT_TOLL]
const HEALING: PackedInt32Array = [Kind.HEAL, Kind.HEAL_LATER, Kind.HEAL_THINGS, Kind.FEED, Kind.DRAIN, Kind.REWIND, Kind.TAKE_CHARGES, Kind.HEAL_ALL]
const PROTECTING: PackedInt32Array = [Kind.BARRIER, Kind.SOAK, Kind.GUARD, Kind.SHIELD, Kind.TAUNT, Kind.STEP_IN, Kind.BONES]
## I potenziamenti che durano a giri, e quelli che valgono per una mossa.
const BOOSTS_ROUNDS: PackedInt32Array = [Kind.BOOST, Kind.DISCOUNT, Kind.SECOND_WIND]
const BOOSTS_MOVES: PackedInt32Array = [Kind.CHEER, Kind.HONE, Kind.PASS_STATE, Kind.KEEP_NOTCHES, Kind.NEXT_MATE]

var duel: DuelSystem
var _config: InterlockConfig
## Per stato, il giro in cui il suo incastro è già scattato.
var _used: Dictionary[int, int] = {}
## C'è una protezione messa mentre il boss era confuso: se ferma un colpo, lui lo resta.
var _guarding: bool = false


func _init(system: DuelSystem) -> void:
	duel = system
	_config = duel.config.interlocks


# --- Chi può ---

# Quanti ne ha il boss, se l'incastro non è già scattato in questo giro.
func _ready_for(state: State) -> bool:
	return duel._states.has(state) and _used.get(state, 0) != duel._states.round


## Gli incastri che la mossa farebbe adesso.
func of_move(fighter: int, move: TechniqueData, data: DuelMoveData) -> Array[InterlockData]:
	var out: Array[InterlockData] = []
	if _config == null or data == null:
		return out
	for lock: InterlockData in _config.of_move(move):
		if _ready_for(lock.state) and _serves(lock.state, fighter, move, data):
			out.append(lock)
	return out


func _serves(state: State, fighter: int, move: TechniqueData, data: DuelMoveData) -> bool:
	var element: TypeData = duel._orders.element_of(move, data)
	var own: int = element.element_state if element != null else State.NONE
	match state:
		State.BURN:
			return duel._states.burn_stacks < maxi(duel.config.burn_state_max_stacks, 1)
		State.SLOW:
			return _leaves(fighter, data, LASTING) or _leaves(fighter, data, TRAPS)
		State.UNBALANCED:
			# Con la debolezza lo riempie già, e lo sbilanciato resta.
			return data.strikes() and own != State.CORRUPTED and duel._matchup(element) <= 0 and _can_topple()
		State.WEAKENED:
			return _leaves(fighter, data, HEALING)
		State.CONFUSED:
			return _leaves(fighter, data, PROTECTING)
		State.CHARGED:
			# Chi il carico lo usa già a modo suo lo racconta da sé.
			return data.strikes() and not data.bonuses.any(func(bonus: DuelMoveBonus) -> bool: return bonus.when == DuelMoveBonus.When.CHARGED)
		State.ARMOR_BROKEN:
			if data.strikes() and data.leaves_state and own != State.NONE and own != state:
				return true
			for effect: DuelMoveEffect in data.effects:
				if effect.kind == Kind.STATE and duel.fighter_stage(fighter) >= effect.from_stage and (effect.tick_state if effect.tick_state != State.NONE else own) not in [State.NONE, state]:
					return true
			return false
		State.CORRUPTED:
			return _leaves(fighter, data, BOOSTS_ROUNDS) or _leaves(fighter, data, BOOSTS_MOVES)
	return false


func _leaves(fighter: int, data: DuelMoveData, kinds: PackedInt32Array) -> bool:
	return data.effects.any(func(effect: DuelMoveEffect) -> bool: return kinds.has(effect.kind) and duel._moves.effect_holds(effect, fighter))


func _can_topple() -> bool:
	return duel._stagger_max > 0 and not duel._down and duel._states.is_waiting(State.UNBALANCED)


## Quelli che farebbe l'intervento made.
func of_plan(made: DuelInterventions.Plan) -> Array[InterlockData]:
	var out: Array[InterlockData] = []
	if _config == null or made.move == null:
		return out
	for lock: InterlockData in _config.of_move(made.move):
		if _ready_for(lock.state) and _serves_plan(lock.state, made):
			out.append(lock)
	return out


func _serves_plan(state: State, made: DuelInterventions.Plan) -> bool:
	var own: int = made.element.element_state if made.element != null else State.NONE
	var strikes: bool = made.damage + made.hit_damage + made.gives_back > 0
	match state:
		State.BURN:
			return duel._states.burn_stacks < maxi(duel.config.burn_state_max_stacks, 1)
		State.UNBALANCED:
			return strikes and own != State.CORRUPTED and duel._matchup(made.element) <= 0 and not duel._help.pushed and _can_topple() and not _has_part(made, Part.PUSH)
		State.WEAKENED:
			return _has_part(made, Part.HEAL) or _has_part(made, Part.TURN_BACK)
		State.CONFUSED:
			return true
		State.CHARGED:
			return strikes
		State.ARMOR_BROKEN:
			return made.parts.any(func(part: DuelInterventionPart) -> bool: return part.kind == Part.STATE and (part.state if part.state != State.NONE else own) not in [State.NONE, state])
		State.CORRUPTED:
			return duel._help.aimed > 0 and _has_part(made, Part.STRONGER)
	return false


func _has_part(made: DuelInterventions.Plan, kind: Part) -> bool:
	return made.parts.any(func(part: DuelInterventionPart) -> bool: return part.kind == kind)


## Vero se il prossimo attacco fa scattare due trappole invece di una (il boss è lento).
func springs_two() -> bool:
	return _config != null and _config.of(State.SLOW) != null and _ready_for(State.SLOW)


# --- Quanto valgono ---

## Quanto vale una cura (1 = come sempre).
func heal_times(locks: Array[InterlockData]) -> float:
	return 1.0 + _config.duel_heal if find(locks, State.WEAKENED) else 1.0


## Vero se fra questi c'è quello dello stato.
static func find(locks: Array[InterlockData], state: State) -> bool:
	return locks.any(func(lock: InterlockData) -> bool: return lock.state == state)


## "Incastro: la cura vale il 50% in più", per la carta della mossa.
func text_of(lock: InterlockData, fighter: int, data: DuelMoveData) -> String:
	var other: bool = false
	if lock.state == State.SLOW:
		other = not _leaves(fighter, data, LASTING) and not data.effects.any(func(effect: DuelMoveEffect) -> bool: return effect.each_turn or (effect.kind == Kind.TRAP and effect.turns > 0))
	elif lock.state == State.CORRUPTED:
		other = not _leaves(fighter, data, BOOSTS_ROUNDS)
	return _say(lock, lock.duel_other_text if other else lock.duel_text)


## Lo stesso per un intervento.
func help_text_of(lock: InterlockData) -> String:
	return _say(lock, lock.help_text)


func _say(lock: InterlockData, text: String) -> String:
	var number: int = duel._moves.next_discharge() if lock.state == State.CHARGED else roundi(_config.duel_heal * 100.0)
	return "Incastro: %s" % text.format({"n": number})


# --- Quando scattano ---

## La mossa o l'intervento parte: i suoi incastri di questo giro sono spesi.
func start(locks: Array[InterlockData]) -> void:
	for lock: InterlockData in locks:
		if lock.state == State.UNBALANCED or lock.state == State.CHARGED:
			# Questi due li raccontano la caduta e la scarica; per l'enigma valgono.
			duel._riddles.locked()
			continue
		_used[lock.state] = duel._states.round
		if lock.state == State.CONFUSED:
			_guarding = true
		else:
			_tell(lock)


func _tell(lock: InterlockData) -> void:
	duel.interlock_worked.emit(lock)
	duel._riddles.locked()


## Bruciatura e Movimento: uno strato in più, se dopo la mossa brucia ancora.
func fan_fire(locks: Array[InterlockData]) -> void:
	if find(locks, State.BURN) and duel._states.has(State.BURN) and not duel.is_over():
		duel._states.apply(State.BURN, _config.duel_burn, false, 0, 0.0, duel._states.power_of(State.BURN))
		duel._emit_states()


## Rallentato e Campo: le cose appena messe restano di più, le trappole si riaprono.
func keep_things(locks: Array[InterlockData], before: Array[DuelMoves.Placed]) -> void:
	if not find(locks, State.SLOW):
		return
	for item: DuelMoves.Placed in duel._moves.placed:
		if before.has(item):
			continue
		if LASTING.has(item.kind) or (item.kind == Kind.TRAP and item.effect.turns > 0):
			item.turns += 1
		elif item.kind == Kind.TRAP and item.effect.each_turn:
			item.count += 1
		elif TRAPS.has(item.kind):
			item.reopens = true


## Una trappola che si riapre: vale una parte, e non ferma più.
func reopen(item: DuelMoves.Placed) -> void:
	item.reopens = false
	item.part = _config.duel_trap_share
	item.damage *= item.part
	item.stops = false
	item.count = 1
	item.ticks = 0
	item.armed_from = duel._states.round + 1


## Due trappole stanno scattando insieme.
func sprang_two() -> void:
	start([_config.of(State.SLOW)] as Array[InterlockData])


## Una protezione ha fermato un colpo del boss: se era confuso lo resta.
func stopped() -> void:
	if _guarding:
		stay_confused()


## L'intervento di Difesa è finito: il boss resta confuso, se in questo giro non è già successo.
func held_off(locks: Array[InterlockData]) -> void:
	if find(locks, State.CONFUSED) and _used.get(State.CONFUSED, 0) != duel._states.round:
		stay_confused()


## Il boss resta confuso per un attacco in più.
func stay_confused() -> void:
	_guarding = false
	_used[State.CONFUSED] = duel._states.round
	duel._states.act_again(State.CONFUSED)
	duel._emit_states()
	_tell(_config.of(State.CONFUSED))


## Il boss ha finito il suo turno (attacked: ha attaccato).
func end_boss_turn(attacked: bool) -> void:
	if attacked:
		_guarding = false

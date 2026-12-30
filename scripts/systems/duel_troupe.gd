class_name DuelTroupe
extends RefCounted
## Il decimo gruppo di mostri nuovi nel duello (vespa, planaria, fregata, ragno palombaro): il foro nel boss, i
## pezzi pronti, gli stati in gola, la campana, e le dodici passive. È un pezzo del duello: i segnali sono i suoi.
## Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect
const NOBODY: int = -1
## Un attacco del turno che non c'è: la passiva è ancora da usare.
const UNUSED: int = -1

var duel: DuelSystem
var _passives: DuelPassives
## Ago lasciato: di chi è fuori, la prossima mossa che entra nel foro non lo consuma.
var _left_open: Dictionary[DuelFighter, bool] = {}
## A catena: chi ha già punto in questo giro.
var _stung: Dictionary[DuelFighter, bool] = {}
## Lead by the Nose: il primo attacco normale del suo prossimo turno va su chi ha più vita.
var _leads: bool = false
var _first_done: bool = false
## Joined at the Hip: che parte di quello che toglie ai mostri torna al boss, chi lo ha legato, e quanto ha tolto
## finora con l'attacco in corso.
var tied: float = 0.0
var _tied_by: DuelFighter
var _wounded: float = 0.0
## Quale sono io? e Aria buona: in quale attacco di questo turno sono servite (UNUSED = non ancora).
var _swapped: Dictionary[DuelFighter, int] = {}
var _aired: Dictionary[DuelFighter, int] = {}
var _told: Dictionary[DuelFighter, int] = {}
## Innesto: chi è caduto, in ordine, e chi l'ha già fatto in questo duello.
var _fallen: Array[DuelFighter] = []
var _grafted: Dictionary[DuelFighter, bool] = {}
## Gli stati che il boss aveva l'ultima volta che si è guardato, e quelli che ha perso (l'ultimo in fondo).
var _worn: Array[int] = []
var _lost: Array[int] = []
## Quando è cominciata l'azione in corso: quanti stati aveva il boss, e se aveva il segno d'Acqua.
var _seen: int = 0
var _was_wet: bool = false
## Passamano: chi ha appena usato una mossa che ha lasciato uno stato, e se quella in corso l'ha fatto.
var _handed_by: DuelFighter
var _leaves: bool = false


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return i >= 0 and _passives.has(i, effect)


func _slot_of(who: DuelFighter) -> int:
	return duel._setup.fighters.find(who) if who != null else NOBODY


# Anche da fuori, o da a terra: vale per quello che è rimasto sul boss.
func _brings(who: DuelFighter, effect: Effect) -> bool:
	return duel.config.passives and who.passive != null and who.passive.effect == effect


# --- Il giro ------------------------------------------------------------------

## Comincia un giro nuovo, dopo il turno del boss.
func turn_over() -> void:
	_stung.clear()
	_swapped.clear()
	_aired.clear()
	_told.clear()
	_first_done = false
	_handed_by = null


## Il mostro sta per agire (choice = la voce).
func act_begins(fighter: int, choice: int) -> void:
	_seen = duel._states.distinct()
	_was_wet = duel._wiles.is_wet()
	_leaves = false
	var hand: int = handed(fighter)
	if hand > 0 and _is_move(fighter, choice):
		var from: String = duel.fighter_title(_slot_of(_handed_by)) if _slot_of(_handed_by) >= 0 else "un compagno"
		_handed_by = null
		duel._lines.gain(fighter, hand)
		_passives._tell(fighter, "lo prende da %s" % from)
	_handed_by = null


func _is_move(fighter: int, choice: int) -> bool:
	return choice > 0 and choice <= _who(fighter).moves.size()


## Il mostro ha finito la sua azione; spent = ha speso delle tacche.
func action_done(fighter: int, choice: int, spent: bool) -> void:
	var data: DuelMoveData = duel._moves.version_of(_who(fighter).moves[choice - 1]) if _is_move(fighter, choice) else null
	if not spent:
		duel._lines.gain(fighter, states_gain(fighter, data, _seen))
	_handed_by = _who(fighter) if data != null and _leaves else null
	_was_wet = false
	duel._moves.emit_waiting()


func end_turn() -> void:
	_handed_by = null


## Quante tacche dà un'azione a chi se le riempie con gli stati del boss (seen = quanti ne ha).
func states_gain(fighter: int, data: DuelMoveData, seen: int) -> int:
	var line: DuelLineData = duel._lines.line(fighter)
	if line == null or line.gain_states_most <= 0:
		return 0
	return seen if data != null and data.robs_states else mini(seen, line.gain_states_most)


## Le tacche del mostro sono cambiate.
func line_changed(fighter: int) -> void:
	if _has(fighter, Effect.UNDER_THE_SKIN):
		_sink_in()
	if _has(fighter, Effect.GOOD_AIR) or _has(fighter, Effect.WHICH_ONE):
		_passives.tell_tags()


## Il mostro del posto slot sta per uscire: quello che ha lasciato sul boss si perde, se una passiva non lo tiene.
func leaving(slot: int) -> void:
	var line: DuelLineData = duel._lines.line(slot)
	if line == null or not line.lost_leaving or duel._lines.value(slot) == 0:
		return
	if _has(slot, Effect.NEEDLE_LEFT):
		_left_open[_who(slot)] = true
		_passives._tell(slot, "lascia lì l'ago")
	elif _has(slot, Effect.HIS_HOUSE):
		_passives._tell(slot, "la campana resta")
	else:
		duel._lines.take(slot, duel._lines.value(slot))


func entered(slot: int) -> void:
	_left_open.erase(_who(slot))
	duel._moves.emit_waiting()


## Il turno del boss è finito; attacked = ha tirato almeno un attacco.
func end_boss_turn(attacked: bool) -> void:
	if attacked:
		_leads = false
		tied = 0.0
		_tied_by = null
	_graft()


# --- Il foro della vespa ------------------------------------------------------

# Il foro in cui entrerebbe adesso la mossa del mostro fighter (null = nessuno).
func _hole_for(fighter: int) -> DuelKin.Holder:
	if duel._down or duel._stagger_max <= 0:
		return null
	for one: DuelKin.Holder in duel._kin._holders(func(line: DuelLineData) -> bool: return line.hole_from > 0):
		if one.count >= one.line.hole_from and one.who != _who(fighter):
			return one
	return null


## La mossa del mostro ha ferito il boss: se c'è un foro abbastanza profondo ci entra.
func struck(fighter: int, damage: int) -> void:
	var hole: DuelKin.Holder = _hole_for(fighter) if damage > 0 else null
	if hole == null:
		return
	var stings: int = sting_of(hole)
	if _left_open.has(hole.who):
		_left_open.erase(hole.who)
	else:
		duel._kin._change(hole, -hole.line.hole_cost)
	duel.trap_told.emit("%s entra nel foro" % duel.fighter_title(fighter))
	duel._add_stagger()
	if stings > 0 and not duel.is_over():
		_stung[hole.who] = true
		_passives._tell(hole.slot, "punge subito dopo")
		duel._kin._shock(stings, hole.slot, "a catena")


# A catena: quanto pungerebbe adesso chi ha fatto il foro (0 = niente).
func sting_of(hole: DuelKin.Holder) -> int:
	if hole.slot < 0 or not _has(hole.slot, Effect.HOLE_LEADS_ON) or _stung.has(hole.who):
		return 0
	return duel._moves.damage_now(_passives.of(hole.slot).duel_amount, hole.who.power_multiplier, hole.who.monster.primary_type, false, false, 0.0, true, duel._stats.reach(hole.slot))


## Lead by the Nose.
func lead() -> void:
	_leads = true


## Su chi andrà il primo attacco normale del turno (-1 = nessuno lo guida): chi ha più vita fra chi è in piedi.
func led() -> int:
	if not _leads or _first_done:
		return NOBODY
	var best: int = NOBODY
	for i: int in duel._life.size():
		if duel._targetable(i) and (best < 0 or duel._life[i] > duel._life[best]):
			best = i
	return best


# Sottopelle: gli stati del boss durano un giro in più (una volta sola finché restano).
func _sink_in() -> void:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.UNDER_THE_SKIN) and duel._lines.value(i) >= _passives.of(i).duel_count and duel._states.can_extend() > 0:
			duel._states.extend_all()
			_passives._tell(i, "gli stati durano di più")


# --- I pezzi della planaria ---------------------------------------------------

## Il mostro ha pagato amount di vita: un prezzo, non un colpo del boss.
func paid(i: int, amount: float) -> void:
	if amount > 0.0 and duel._lines.line(i) != null and not duel.is_fighter_down(i):
		duel._lines.gain(i, duel._lines.line(i).gain_paying)


## Quanta vita pagherebbe adesso il mostro per la mossa (mai l'ultimo punto).
func price_of(fighter: int, data: DuelMoveData) -> int:
	if data == null or data.life_price + data.life_paid <= 0.0:
		return 0
	return maxi(mini(roundi(duel._max_life[fighter] * data.life_price + duel._life[fighter] * data.life_paid), ceili(duel._life[fighter]) - 1), 0)


## Quanto fa in più la mossa per quella vita.
func price_worth(fighter: int, data: DuelMoveData) -> float:
	return data.life_bonus * price_of(fighter, data) / maxf(duel._max_life[fighter], 1.0)


## Vero se i pezzi terrebbero in piedi il mostro che sta per cadere.
func stands_up(i: int) -> bool:
	var line: DuelLineData = duel._lines.line(i)
	return line != null and line.stands_from > 0 and duel._lines.value(i) >= line.stands_from and not duel.is_fighter_down(i)


## Con quanta vita.
func piece_life(i: int) -> float:
	return maxf(roundf(duel._max_life[i] * duel._lines.line(i).stands_share), 1.0)


func use_pieces(i: int) -> void:
	duel._lines.spend(i)
	duel.trap_told.emit("%s: i pezzi la tengono in piedi" % duel.fighter_title(i))


## Joined at the Hip.
func tie(share: float, by: DuelFighter) -> void:
	tied = maxf(tied, share)
	_tied_by = by


## Un mostro ha perso amount di vita per un colpo del boss.
func wounded(amount: float) -> void:
	_wounded += maxf(amount, 0.0)


## Quanto torna al boss se toglie amount ai mostri.
func tied_back(amount: float) -> int:
	return roundi(amount * tied) if duel._reactions.passes() > 0.0 else 0


## Si ricordano tutto: 1 se quello che si dà al bersaglio (i+1 = mostro i) dura un turno, o una mossa, in più.
func remembers(target: int) -> int:
	return 1 if target > 0 and _has(target - 1, Effect.PIECES_REMEMBER) and duel._lines.value(target - 1) >= _passives.of(target - 1).duel_count else 0


## Quale sono io?: vero se l'attacco in corso, sul mostro i, va su un pezzo.
func swaps(i: int) -> bool:
	if not _has(i, Effect.WHICH_ONE) or duel._attack == null or not duel._help.is_boss_turn():
		return false
	var used: int = _swapped.get(_who(i), UNUSED)
	return used == duel._attack_index if used != UNUSED else duel._lines.value(i) >= _passives.of(i).duel_count


## Il colpo è andato sul pezzo: costa una tacca, una volta per attacco.
func swapped(i: int) -> void:
	if not swaps(i) or _swapped.has(_who(i)):
		return
	_swapped[_who(i)] = duel._attack_index
	duel._lines.take(i, _passives.of(i).duel_count)
	_passives._tell(i, "ha preso un pezzo")


## Il mostro i è andato a terra.
func fell(i: int) -> void:
	_fallen.erase(_who(i))
	_fallen.append(_who(i))


# Innesto: chi rialzerebbe un compagno a fine turno, se resta in piedi (-1 = nessuno). out = chi cade adesso.
func grafter(out: PackedInt32Array = PackedInt32Array()) -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.PIECE_FOR_YOU) and not _grafted.has(_who(i)) and not out.has(i + 1):
			return i
	return NOBODY


# Chi si rialzerebbe a fine turno fra chi è già a terra (-1 = nessuno).
func _next_grafted() -> int:
	if grafter() < 0:
		return NOBODY
	for who: DuelFighter in _fallen:
		var slot: int = _slot_of(who)
		if slot >= 0 and duel.is_fighter_down(slot):
			return slot
	return NOBODY


## Chi si rialzerebbe se cadessero falls (0 = domatore, i+1): il primo che cade (-1 = nessuno).
func would_graft(falls: PackedInt32Array) -> int:
	if falls.has(0) or grafter(falls) < 0 or _next_grafted() >= 0:
		return NOBODY
	for who: int in falls:
		if who > 0:
			return who - 1
	return NOBODY


# Fine del turno del boss: il pezzo ha attecchito.
func _graft() -> void:
	var slot: int = _next_grafted()
	var giver: int = grafter()
	_fallen = _fallen.filter(func(who: DuelFighter) -> bool: return _slot_of(who) < 0 or duel.is_fighter_down(_slot_of(who)))
	if slot < 0 or duel.is_over():
		return
	_grafted[_who(giver)] = true
	_fallen.erase(_who(slot))
	var life: float = maxf(roundf(duel._max_life[slot] * _passives.of(giver).duel_amount), 1.0)
	_passives._tell(giver, "un pezzo per %s" % duel.fighter_title(slot))
	duel.turn_back(slot + 1, life)
	duel.pay_fighter_life(giver, life)


# --- La gola della fregata ----------------------------------------------------

## Gli stati del boss possono essere cambiati: chi li tiene d'occhio se ne accorge.
func look_at_states() -> void:
	_sink_in()
	var now: Array[int] = []
	for state: int in DuelStates.NAMES:
		if duel._states.has(state):
			now.append(state)
	var ended: Array[int] = _worn.filter(func(state: int) -> bool: return not now.has(state))
	_worn = now
	for state: int in ended:
		if state != DuelStates.STUNNED:
			_lost.erase(state)
			_lost.append(state)
	if ended.is_empty() or duel.is_over():
		return
	for i: int in duel._setup.fighters.size():
		var line: DuelLineData = duel._lines.line(i)
		if line != null and line.gain_state_ended > 0 and not duel.is_fighter_down(i):
			duel._lines.gain(i, line.gain_state_ended * ended.size())


## L'ultimo stato che il boss ha perso e che non ha (0 = nessuno).
func last_lost() -> int:
	for k: int in range(_lost.size() - 1, -1, -1):
		if not duel._states.has(_lost[k]):
			return _lost[k]
	return 0


## Trabocca: le tacche oltre il massimo fanno bruciare il boss.
func spilled(fighter: int, amount: int) -> void:
	if not _has(fighter, Effect.OVERFLOWS) or duel.is_over():
		return
	_passives._tell(fighter, "trabocca: brucia")
	duel._states.apply(TypeData.ElementState.BURN, amount * _passives.of(fighter).duel_count, false, 0, 0.0, duel._stats.affinity(fighter))
	duel._emit_states()


## Passamano: quante tacche prende il mostro se usa una mossa adesso, subito dopo quella di un compagno.
func handed(fighter: int) -> int:
	if _handed_by == null or _handed_by == _who(fighter) or not _has(fighter, Effect.PASS_ALONG):
		return 0
	return mini(_passives.of(fighter).duel_count, duel._lines.missing(fighter))


## Il mostro ha lasciato uno stato al boss.
func left_by(fighter: int, state: int) -> void:
	_leaves = true
	var spider: int = _passives.find(Effect.CONDUCTOR)
	if spider < 0 or spider == fighter or not (_was_wet or duel._wiles.is_wet()) or not duel._states.has(state) or not duel._states._extendable(state):
		return
	duel._states.extend(state)
	_passives._tell(spider, "%s dura di più" % DuelStates.NAMES[state])


# --- La campana del ragno -----------------------------------------------------

## who ha lasciato al boss il segno di element.
func marked(element: TypeData, who: int) -> void:
	if who < 0:
		return
	for i: int in duel._setup.fighters.size():
		var line: DuelLineData = duel._lines.line(i)
		if i != who and line != null and line.gain_mate_mark > 0 and line.mark_element == element and not duel.is_fighter_down(i):
			duel._lines.gain(i, line.gain_mate_mark)


# Le campane chiuse del tutto, anche di chi è fuori o a terra.
func _shut() -> Array[DuelKin.Holder]:
	return duel._kin._holders(func(line: DuelLineData) -> bool: return line.full_loses_attack).filter(func(one: DuelKin.Holder) -> bool: return one.count >= one.line.maximum)


## Resta senz'aria: perde il primo attacco del turno, se può, e la campana si rompe.
func loses_first() -> bool:
	for bell: DuelKin.Holder in _shut():
		if duel.lose_attack():
			duel._kin._change(bell, -bell.count)
			duel.trap_told.emit("resta senz'aria: perde un attacco")
			return true
	return false


# Aria buona: chi ripara il domatore dall'attacco in corso (-1 = nessuno).
func _airer() -> int:
	if duel._special_now or not duel._help.is_boss_turn():
		return NOBODY
	for i: int in duel._setup.fighters.size():
		if not _has(i, Effect.GOOD_AIR):
			continue
		var used: int = _aired.get(_who(i), UNUSED)
		if used == duel._attack_index or (used == UNUSED and duel._lines.value(i) >= _passives.of(i).duel_count):
			return i
	return NOBODY


## Che parte del colpo arriva al domatore.
func air_share() -> float:
	var spider: int = _airer()
	return 1.0 - _passives.of(spider).duel_amount if spider >= 0 else 1.0


## Un colpo è arrivato sul domatore.
func air_used() -> void:
	var spider: int = _airer()
	if spider < 0 or _aired.has(_who(spider)):
		return
	_aired[_who(spider)] = duel._attack_index
	duel._lines.take(spider, _passives.of(spider).duel_count)
	_passives._tell(spider, "il colpo passa nella campana")


# --- Il turno del boss --------------------------------------------------------

## Il boss sta per attaccare, e il bersaglio è scelto.
func attack_begins() -> void:
	_wounded = 0.0
	if not duel._special_now:
		_first_done = true


## L'attacco è finito: quello che ha tolto ai mostri torna a lui.
func attack_over() -> void:
	var back: int = tied_back(_wounded)
	_wounded = 0.0
	if back > 0 and not duel.is_over():
		duel._kin._shock(back, _slot_of(_tied_by), "legato")
	duel._moves.emit_waiting()


# --- Parole -------------------------------------------------------------------

## Quello che aggiunge a una mossa che colpisce.
func extras(fighter: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var hole: DuelKin.Holder = _hole_for(fighter)
	if hole != null:
		out.append("entra nel foro: +1 Squilibrio")
		if sting_of(hole) > 0:
			out.append("poi punge anche %s: +%d" % [duel.fighter_title(hole.slot), sting_of(hole)])
	return out


## Quello che le passive cambiano alla voce choice (data = la mossa, null se non lo è).
func text(fighter: int, choice: int, data: DuelMoveData) -> String:
	var out: PackedStringArray = PackedStringArray()
	if data != null and handed(fighter) > 0:
		out.append("+%s da %s" % [duel._lines.line(fighter).counted(handed(fighter)), duel.fighter_title(_slot_of(_handed_by)) if _slot_of(_handed_by) >= 0 else "un compagno"])
	var spider: int = _passives.find(Effect.CONDUCTOR)
	if data != null and spider >= 0 and spider != fighter and duel._wiles.is_wet() and leaves_state(fighter, choice, data):
		out.append("lo stato dura un giro in più")
	return ", ".join(out)


## Vero se la mossa lascia uno stato appena parte.
func leaves_state(fighter: int, choice: int, data: DuelMoveData) -> bool:
	if data.delayed:
		return false
	var element: TypeData = _who(fighter).moves[choice - 1].type
	return (data.strikes() and data.leaves_state and element != null and element.element_state != TypeData.ElementState.NONE) or data.effects.any(func(effect: DuelMoveEffect) -> bool: return effect.kind in [DuelMoveEffect.Kind.STATE, DuelMoveEffect.Kind.CAST, DuelMoveEffect.Kind.REGAIN])


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	if _next_grafted() == i:
		return "si rialza a fine turno"
	if _has(i, Effect.WHICH_ONE) and not _swapped.has(_who(i)) and duel._lines.value(i) >= _passives.of(i).duel_count:
		return "un pezzo davanti"
	return "ripara il domatore" if _has(i, Effect.GOOD_AIR) and not _aired.has(_who(i)) and duel._lines.value(i) >= _passives.of(i).duel_count else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for hole: DuelKin.Holder in duel._kin._holders(func(line: DuelLineData) -> bool: return line.hole_from > 0):
		if hole.count >= hole.line.hole_from:
			out.append("foro %d: la prossima mossa di un compagno entra%s" % [hole.count, ", e resta com'è" if _left_open.has(hole.who) else ""])
		elif hole.slot < 0 and hole.count > 0:
			out.append("foro %d: da %d ci si entra" % [hole.count, hole.line.hole_from])
	for bell: DuelKin.Holder in duel._kin._holders(func(line: DuelLineData) -> bool: return line.full_loses_attack):
		if bell.count >= bell.line.maximum:
			out.append("senz'aria: perde un attacco%s" % (" appena può" if duel.on_guard() else ""))
		elif bell.slot < 0 and bell.count > 0:
			out.append("campana chiusa a %d" % bell.count)
	if led() >= 0:
		out.append("menato per il naso: il primo attacco su %s" % duel.fighter_title(led()))
	if tied > 0.0:
		out.append("legato: il %d%% di quello che toglie ai mostri torna a lui" % roundi(tied * 100.0))
	if _throats() and last_lost() != 0:
		out.append("ultimo stato perso: %s" % DuelStates.NAMES[last_lost()])
	return out


# Vero se in campo c'è chi può ridargli lo stato che ha perso.
func _throats() -> bool:
	return duel._setup.fighters.any(func(fighter: DuelFighter) -> bool:
		return fighter.moves.any(func(move: TechniqueData) -> bool:
			var data: DuelMoveData = duel._moves.version_of(move)
			return data != null and data.effect_of(DuelMoveEffect.Kind.REGAIN) != null))

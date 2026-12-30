class_name DuelQuartet
extends RefCounted
## Il settimo gruppo di mostri nuovi nel duello (ghepardo, rana che medita, gipeto, bruco di ferro): le ossa di
## Bare Bones, la calma che non si dimezza, e le dodici passive. È un pezzo del duello: i segnali sono i
## suoi. Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect

## Quello che chi esce lascia a chi entra (Testimone).
class Baton:
	var cheer: float = 0.0
	var honed: bool = false
	var shield: bool = false
	var soak: float = 0.0
	var guards: Array[DuelMoves.Placed] = []
	var free: bool = false

var duel: DuelSystem
var _passives: DuelPassives
## Gli rubano il pranzo: chi ha appena inseguito (la prossima mossa di un altro è gratis; null = nessuno).
var _lunch: DuelFighter
## Esce diverso: chi è appena entrato, con la passiva che lo cambia.
var _fresh: Dictionary[DuelFighter, PassiveData] = {}
## Acqua cheta e Inciampo: già fatti, in questo giro o turno.
var _still_used: bool = false
var _tripped: bool = false
## Chi ha difeso il domatore girandogli attorno: in questo attacco la sua calma non si dimezza.
var _kept_calm: DuelFighter
## Panchinaro: a quale posto deve entrare, e chi è già entrato così in questo duello.
var _empty_slot: int = -1
var _stood_in: Dictionary[DuelFighter, bool] = {}
var _baton: Baton


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return _passives.has(i, effect)


func start() -> void:
	for i: int in duel._setup.fighters.size():
		dress(i)


# --- Il giro ------------------------------------------------------------------

func begin_round() -> void:
	_still_used = false
	_lunch = null


func end_turn() -> void:
	_lunch = null
	_tripped = false


## Il mostro ha finito la sua azione.
func action_done(fighter: int, choice: int) -> void:
	var who: DuelFighter = _who(fighter)
	if choice <= 0 or choice > who.moves.size():
		return
	_fresh.erase(who)
	if who.moves[choice - 1].effect == TechniqueData.Effect.CHASE and _has(fighter, Effect.STOLEN_LUNCH):
		_lunch = who
		_passives._tell(fighter, "la prossima mossa di un compagno è gratis")


## Gli rubano il pranzo: la mossa del mostro non costa Focus.
func is_free(fighter: int) -> bool:
	return _lunch != null and _lunch != _who(fighter)


func ate_lunch(fighter: int) -> void:
	_lunch = null
	_passives._tell(fighter, "gratis")


# --- Il ghepardo --------------------------------------------------------------

## Sgambetto: il boss si è rialzato, con le sue tacche già date. Quante in più.
func trips(notches: int, most: int) -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.TRIP_UP) and not duel.is_fighter_down(i) and duel._lines.value(i) > 0 and notches < most - 1:
			duel._lines.take(i, 1)
			_passives._tell(i, "sgambetto")
			return _passives.of(i).duel_count
	return 0


## Il mostro del posto slot sta per uscire: Testimone si segna cosa lascia. ordered = per un ordine.
func leaving(slot: int, ordered: bool) -> void:
	_baton = null
	if not _has(slot, Effect.HANDOVER):
		return
	_baton = Baton.new()
	_baton.cheer = duel._moves.cheers[slot]
	_baton.honed = duel._moves.honed[slot] > 0
	_baton.shield = duel._fighter_shield[slot] == 1
	_baton.soak = duel._help.soak[slot + 1]
	for item: DuelMoves.Placed in duel._moves.placed:
		if item.kind == DuelMoveEffect.Kind.GUARD and item.count == slot or item.kind == DuelMoveEffect.Kind.SOAK and item.count == slot + 1:
			_baton.guards.append(item)
	_baton.free = ordered and duel._lines.value(slot) >= _passives.of(slot).duel_count
	_passives._tell(slot, "passa il testimone")


## Chi è entrato nel posto slot è pronto.
func entered(slot: int) -> void:
	dress(slot)
	if _baton != null:
		if _baton.cheer > 0.0:
			duel._moves.set_cheer(slot, _baton.cheer)
		if _baton.honed:
			duel._moves.set_honed(slot, true)
		if _baton.shield:
			duel._fighter_shield[slot] = 1
			duel.fighter_shield_changed.emit(slot, true)
		if _baton.soak > 0.0:
			duel._help.soak[slot + 1] = _baton.soak
			duel.soak_changed.emit(slot + 1, roundi(_baton.soak))
		duel._moves.placed.append_array(_baton.guards)
		duel._moves.emit_waiting()
	for i: int in duel._setup.fighters.size():
		if i != slot and _has(i, Effect.CAME_OUT_DIFFERENT) and not duel.is_fighter_down(i):
			_fresh[_who(slot)] = _passives.of(i)
			_passives._tell(slot, "esce diverso")


## Vero se il cambio appena fatto non costa un'azione.
func swaps_free() -> bool:
	var free: bool = _baton != null and _baton.free
	_baton = null
	return free


## Se il mostro del posto slot uscisse adesso per un ordine, non costerebbe niente.
func would_swap_free(slot: int) -> bool:
	return _has(slot, Effect.HANDOVER) and duel._lines.value(slot) >= _passives.of(slot).duel_count


# --- La rana ------------------------------------------------------------------

## Ninna nanna: il boss lento si appisola, e perde il primo attacco.
func loses_first() -> bool:
	if not duel._states.has(TypeData.ElementState.SLOW):
		return false
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.LULLABY) and duel._lines.is_full(i) and not duel.is_fighter_down(i) and duel.lose_attack():
			duel._lines.take(i, _passives.of(i).duel_count)
			_passives._tell(i, "si appisola")
			return true
	return false


## Acqua cheta: il segno mark, che ha appena reagito, resta com'è.
func keeps_water(mark: TypeData) -> bool:
	if _still_used or mark == null or mark.element_state != TypeData.ElementState.SLOW:
		return false
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.STILL_WATER) and duel._lines.is_full(i) and not duel.is_fighter_down(i):
			_still_used = true
			_passives._tell(i, "il segno resta")
			return true
	return false


## Lascia correre: chi può far passare il primo colpo sul domatore (-1 = nessuno).
func passer() -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.LET_IT_PASS) and duel._lines.is_full(i) and not duel.is_fighter_down(i):
			return i
	return -1


## Che parte ne arriva: niente, o metà di quello speciale.
func passes_share(who: int) -> float:
	return _passives.of(who).duel_amount if duel._special_now else 0.0


func let_pass(who: int) -> void:
	duel._lines.take(who, duel._lines.value(who))
	_passives._tell(who, "lascia correre")


## Eye of the Storm in difesa del domatore: in questo attacco la calma non si dimezza.
func helped(fighter: int, move: TechniqueData, on_tamer: bool) -> void:
	_kept_calm = _who(fighter) if on_tamer and move != null and move.whirl_speed > 0.0 else null


func keeps_calm(fighter: int) -> bool:
	return _kept_calm != null and _kept_calm == _who(fighter)


# --- Il gipeto ----------------------------------------------------------------

## Le mosse del mostro sanno quali elementi hanno le sue ossa, se ha Souvenir.
func dress(i: int) -> void:
	var fighter: DuelFighter = _who(i)
	for move: TechniqueData in fighter.moves:
		if move.marks_trophy:
			var elements: Array[TypeData] = []
			if _has(i, Effect.SOUVENIR):
				for element: TypeData in fighter.trophies + [move.type] as Array[TypeData]:
					if not elements.has(element):
						elements.append(element)
			move.souvenirs = elements


## Souvenir: fra gli elementi delle sue ossa, quello che al boss fa più male.
func souvenir(move: TechniqueData) -> TypeData:
	var best: TypeData = move.type
	for element: TypeData in move.souvenirs:
		if duel._matchup(element) > duel._matchup(best):
			best = element
	return best


## Ultimo a tavola: agisce per ultimo, e gli va bene qualunque preparazione.
func eats_last(fighter: int, data: DuelMoveData) -> bool:
	if not _has(fighter, Effect.LAST_AT_TABLE) or duel._moves.version_of(_bone_of(fighter)) != data:
		return false
	var others: bool = range(duel._setup.fighters.size()).any(func(i: int) -> bool: return i != fighter and duel._can_act(i))
	return (not duel.has_actions(2) or not others) and range(duel._setup.fighters.size()).any(func(i: int) -> bool: return i != fighter and duel._moves.has_prepared(i))


func _bone_of(fighter: int) -> TechniqueData:
	for move: TechniqueData in _who(fighter).moves:
		if move.marks_trophy:
			return move
	return null


## Bare Bones: un osso a target, gli altri uno a testa: il domatore, poi i più feriti, e lui per ultimo.
func give_bones(effect: DuelMoveEffect, fighter: int, choice: int, target: int) -> void:
	var order: Array[int] = [target]
	var mates: Array = range(duel._setup.fighters.size()).filter(func(i: int) -> bool: return i != fighter)
	mates.sort_custom(func(x: int, y: int) -> bool: return duel._life[x] / maxf(duel._max_life[x], 1.0) < duel._life[y] / maxf(duel._max_life[y], 1.0))
	for other: int in [0] + mates.map(func(i: int) -> int: return i + 1) + [fighter + 1]:
		if not order.has(other):
			order.append(other)
	var left: int = duel._lines.value(fighter)
	for other: int in order:
		if left <= 0:
			break
		if other > 0 and duel.is_fighter_down(other - 1) or duel._moves.guard_share(other - 1) < 1.0:
			continue
		var bone: DuelMoves.Placed = duel._moves._place(effect, fighter, choice)
		bone.kind = DuelMoveEffect.Kind.GUARD
		bone.count = other - 1
		duel._moves.placed.append(bone)
		left -= 1


## Panchinaro: il mostro del posto slot è appena andato a terra.
func mate_fell(slot: int) -> void:
	if _empty_slot < 0 and _entrant() >= 0:
		_empty_slot = slot


func _entrant() -> int:
	if not duel.config.passives or not duel.config.swaps:
		return -1
	for k: int in duel._bench.ready():
		var seat: DuelBench.Seat = duel._bench.seats[k]
		if seat.fighter.passive != null and seat.fighter.passive.effect == Effect.SUBSTITUTE and seat.stage >= seat.fighter.passive.works_from_stage and not _stood_in.has(seat.fighter):
			return k
	return -1


## Vero se qualcuno sta per entrare al posto di chi è a terra: non è ancora finita.
func has_substitute() -> bool:
	return _empty_slot >= 0 and _entrant() >= 0


## È il momento di entrare: [il posto, chi in riserva]; vuoto = nessuno.
func take_substitute() -> PackedInt32Array:
	var slot: int = _empty_slot
	_empty_slot = -1
	var entrant: int = _entrant()
	if slot < 0 or entrant < 0 or not duel.is_fighter_down(slot):
		return PackedInt32Array()
	_stood_in[duel._bench.seats[entrant].fighter] = true
	return PackedInt32Array([slot, entrant])


# --- Il bruco -----------------------------------------------------------------

## Vero se la prossima mossa del mostro non sente le resistenze.
func is_fresh(fighter: int) -> bool:
	return _fresh.has(_who(fighter))


## La mossa ha colpito: chi è uscito diverso rompe l'armatura.
func struck(fighter: int, affinity: float) -> void:
	if is_fresh(fighter):
		duel._states.apply(TypeData.ElementState.ARMOR_BROKEN, 1, false, 0, 0.0, affinity)


## A doppio filo: il mostro fighter ha lasciato uno stato, e il filo di un compagno lo tiene di più.
func left_by(fighter: int, state: int) -> void:
	for i: int in duel._setup.fighters.size():
		if i != fighter and _has(i, Effect.DOUBLE_THREAD) and duel._lines.value(i) > 0 and not duel.is_fighter_down(i) and duel._states.has(state):
			duel._lines.take(i, 1)
			duel._states.deepen(state)
			_passives._tell(i, "dura un giro in più")
			return


## L'attacco del boss è finito: Inciampo.
func attack_over() -> void:
	_kept_calm = null
	if _tripped or duel._down or duel.is_over():
		return
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.STUMBLE) and duel._lines.value(i) >= _passives.of(i).duel_count and not duel.is_fighter_down(i):
			_tripped = true
			_passives._tell(i, "inciampa nei fili")
			duel._add_stagger()
			return


# --- Parole -------------------------------------------------------------------

## Quello che cambiano alla voce ("" = niente).
func text(fighter: int, data: DuelMoveData, hits: bool, cost: float) -> String:
	var out: PackedStringArray = PackedStringArray()
	if data == null:
		return ""
	if is_free(fighter) and cost <= 0.0:
		out.append("gratis")
	if is_fresh(fighter) and hits:
		out.append("esce diverso: niente resistenze, e rompe l'armatura")
	if eats_last(fighter, data):
		out.append("ultimo a tavola: va bene qualunque preparazione")
	var bone: TechniqueData = _bone_of(fighter)
	if bone != null and duel._moves.version_of(bone) == data and not bone.souvenirs.is_empty():
		out.append("osso di %s" % souvenir(bone).display_name)
	return ", ".join(out)

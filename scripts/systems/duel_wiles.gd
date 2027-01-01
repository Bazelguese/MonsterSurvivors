class_name DuelWiles
extends RefCounted
## Il sesto gruppo di mostri nuovi nel duello (cuculo, martin pescatore, istrice, lucciola): gli specchi di
## Hall of Mirrors, il lampo che dura tutto il turno, e le dodici passive. È un pezzo del duello: i segnali
## sono i suoi. Quello che ricorda è legato al mostro, non al posto.

const Effect := PassiveData.Effect

var duel: DuelSystem
var _passives: DuelPassives
## In questo giro: chi ha usato una mossa, chi una sua firma, chi ha già dato il passo o la tacca in più.
var _moved: Dictionary[DuelFighter, bool] = {}
var _signed: Dictionary[DuelFighter, bool] = {}
var _smashed: Dictionary[DuelFighter, bool] = {}
var _skewered: Dictionary[DuelFighter, bool] = {}
## Le uova lasciate da chi è uscito, e chi col boss ha perso un attacco sulla luce finta.
var _eggs: Array[DuelFighter] = []
var _faked: Dictionary[DuelFighter, bool] = {}
## Genitori premurosi: chi in questo attacco è difeso.
var _parents: Dictionary[DuelFighter, bool] = {}
## Luce amara: fino a che giro il boss non lo sceglie.
var _shunned: Dictionary[DuelFighter, int] = {}
## Quanto fanno in meno tutti gli attacchi del prossimo turno del boss (Spotlight a luce accesa).
var turn_cut: float = 0.0


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return _passives.has(i, effect)


# --- Il giro ------------------------------------------------------------------

## Comincia un giro, e la luce si è già rovesciata.
func begin_round() -> void:
	_moved.clear()
	_signed.clear()
	_smashed.clear()
	_skewered.clear()
	_faked.clear()


## La luce del mostro i resta com'era, invece di rovesciarsi.
func keeps_light(i: int) -> bool:
	return _has(i, Effect.SWITCH) and _moved.has(_who(i)) or _faked.has(_who(i))


## Il mostro ha finito la sua azione.
func action_done(fighter: int, choice: int) -> void:
	var who: DuelFighter = _who(fighter)
	if choice <= 0 or choice > who.moves.size():
		return
	_moved[who] = true
	if who.monster.is_signature(who.moves[choice - 1]):
		_signed[who] = true
	if _has(fighter, Effect.LARK_MIRROR) and duel.config.preparations and not _passives.leaves_open(fighter):
		_passives._open(fighter)


## Il turno del giocatore finisce: Rapace per finta.
func end_turn() -> void:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.FAKE_RAPTOR) and _signed.has(_who(i)) and duel._targetable(i):
			duel._moves.next_cut = maxf(duel._moves.next_cut, 1.0 - _passives.of(i).duel_amount)
			duel._moves.emit_waiting()
			_passives._tell(i, "il boss vede un rapace")


## Il mostro del posto slot esce: L'uovo nel nido.
func leaving(slot: int) -> void:
	if _has(slot, Effect.EGG_IN_NEST) and not _eggs.has(_who(slot)):
		_eggs.append(_who(slot))
		_passives._tell(slot, "lascia l'uovo")


# --- Il turno del boss --------------------------------------------------------

## Il boss perde il primo attacco del turno, se può: va sulla luce finta, o sull'uovo.
func loses_first() -> bool:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.FALSE_LIGHT) and duel._lines.value(i) == 0 and not duel.is_fighter_down(i) and duel.lose_attack():
			_faked[_who(i)] = true
			_passives._tell(i, "va sulla luce finta")
			return true
	if not _eggs.is_empty() and duel.lose_attack():
		_eggs.pop_front()
		return true
	return false


func attack_begins() -> void:
	_parents.clear()
	if duel._special_now:
		return
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.DOTING_PARENTS) and duel._lines.value(i) >= _passives.of(i).duel_count:
			_parents[_who(i)] = true


## Che parte del colpo arriva al mostro i.
func parents_share(i: int) -> float:
	return _passives.of(i).duel_amount if _parents.has(_who(i)) and _has(i, Effect.DOTING_PARENTS) else 1.0


## L'attacco è finito.
func attack_over() -> void:
	for i: int in duel._setup.fighters.size():
		if duel.is_over() or not _passives.was_struck(i):
			continue
		if _parents.has(_who(i)) and _has(i, Effect.DOTING_PARENTS):
			duel._lines.spend(i, _passives.of(i).duel_count)
			_passives._tell(i, "lo difendono loro")
			if duel.config.preparations:
				duel._moves.leave_guarded(i, _passives.of(i).duel_opening)
		if _has(i, Effect.BITTER_LIGHT) and duel._lines.value(i) > 0:
			_shunned[_who(i)] = duel._round + _passives.of(i).duel_count
			_passives._tell(i, "il boss non la guarda più")
	_parents.clear()


func end_boss_turn(attacked: bool) -> void:
	if attacked:
		turn_cut = 0.0


## Il boss non sceglie il mostro i.
func shuns(i: int) -> bool:
	return _has(i, Effect.BITTER_LIGHT) and duel._round <= _shunned.get(_who(i), 0)


## Contropiede: come resta il boss il giro dopo, se l'intervento ferma qualcosa (null = niente).
func opening_after(made: DuelInterventions.Plan) -> DuelOpeningData:
	if not duel.config.preparations or not _has(made.fighter, Effect.COUNTERFOOT):
		return null
	var stops: bool = made.cut > 0.0 or made.takes or made.shell > 0.0 or made.lost_first + made.lost_last > 0
	return _passives.of(made.fighter).duel_opening if stops else null


# --- Le mosse sul boss --------------------------------------------------------

## Gli specchi in campo che valgono per il mostro fighter (0 = nessuno).
func mirror_share(fighter: int) -> float:
	var most: float = 0.0
	for item: DuelMoves.Placed in duel._moves.placed:
		if item.kind == DuelMoveEffect.Kind.MIRRORS and item.author != _who(fighter):
			most = maxf(most, item.life)
	return most


## La mossa del mostro fighter ha ferito il boss di damage: gli specchi la rimandano, e un fulmine ne
## chiama un altro.
func move_struck(fighter: int, element: TypeData, damage: int) -> void:
	var share: float = mirror_share(fighter)
	if share > 0.0 and damage > 0:
		var again: int = roundi(damage * share)
		duel.hurt_boss(again, fighter)
		duel.boss_state_damage.emit("specchi", again)
		duel.emit_boss_hp()
		if duel.is_over():
			return
	if element == null or element.element_state != TypeData.ElementState.CHARGED or damage <= 0:
		return
	for i: int in duel._setup.fighters.size():
		if i == fighter or not _has(i, Effect.LIGHTNING_ROD) or duel._lines.value(i) <= 0 or duel.is_fighter_down(i):
			continue
		duel._lines.spend(i, 1)
		var bolt: int = rod_damage(i, element)
		duel.hurt_boss(bolt, i)
		duel.boss_state_damage.emit("aculeo", bolt)
		duel.emit_boss_hp()
		if duel.is_over():
			return


func rod_damage(i: int, element: TypeData) -> int:
	return duel._moves.damage_now(_passives.of(i).duel_amount, _who(i).power_multiplier * duel._lines.move_multiplier(i), element, false, false, 0.0, true, duel._stats.reach(i))


## Contro il ramo: il colpo del mostro fighter non era su una debolezza, ma il boss sbatte contro una
## cosa della squadra.
func smash(fighter: int, matchup: int) -> void:
	if smashes(fighter) and matchup <= 0:
		_smashed[_who(fighter)] = true
		_passives._tell(fighter, "sbatte contro il ramo")
		duel._add_stagger()


func smashes(fighter: int) -> bool:
	return _has(fighter, Effect.AGAINST_BRANCH) and not _smashed.has(_who(fighter)) and duel._moves.distinct_things() > 0


## Infilzati: la mossa di fighter ha spostato il boss, e un aculeo in più ci resta.
func pushed(fighter: int) -> void:
	for i: int in duel._setup.fighters.size():
		if i != fighter and _has(i, Effect.SKEWERED) and not _skewered.has(_who(i)) and not duel.is_fighter_down(i):
			_skewered[_who(i)] = true
			duel._lines.gain(i, 1)
			_passives._tell(i, "un aculeo in più")


## Acqua vera: quante tacche tiene chi ne ha spese spent con questa mossa. was_wet = il segno d'Acqua c'era
## già quando è partita.
func water_kept(fighter: int, data: DuelMoveData, spent: int, was_wet: bool) -> int:
	return ceili(spent * _passives.of(fighter).duel_amount) if was_wet and spent > 0 and data.notch_damage > 0.0 and _has(fighter, Effect.REAL_WATER) else 0


func is_wet() -> bool:
	return [duel._mark, duel._second_mark].any(func(mark: TypeData) -> bool: return mark != null and mark.element_state == TypeData.ElementState.SLOW)


# --- Parole -------------------------------------------------------------------

## Quello che i compagni aggiungono a una mossa che ferisce, per la sua carta.
func extras(fighter: int, element: TypeData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if mirror_share(fighter) > 0.0:
		out.append("specchi: colpisce ancora al %d%%" % roundi(mirror_share(fighter) * 100.0))
	if element != null and element.element_state == TypeData.ElementState.CHARGED:
		for i: int in duel._setup.fighters.size():
			if i != fighter and _has(i, Effect.LIGHTNING_ROD) and duel._lines.value(i) > 0 and not duel.is_fighter_down(i):
				out.append("un aculeo chiama il fulmine: +%d" % rod_damage(i, element))
	return out


## Quello che cambiano alla voce ("" = niente).
func text(fighter: int, data: DuelMoveData, hits: bool) -> String:
	var out: PackedStringArray = PackedStringArray()
	if hits and smashes(fighter):
		out.append("un passo di Squilibrio")
	if data != null and _has(fighter, Effect.LARK_MIRROR):
		out.append("lo lascia anche %s" % _passives.of(fighter).duel_opening.display_name)
	if data != null and water_kept(fighter, data, duel._moves.notches_spent(fighter, data, duel._moves.is_opened(fighter, data)), is_wet()) > 0:
		out.append("tiene metà delle tacche")
	if data != null and _has(fighter, Effect.SWITCH):
		out.append("la luce resta com'è")
	return ", ".join(out)


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	return "il boss non la guarda" if shuns(i) else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if turn_cut > 0.0:
		out.append("abbagliato: nel suo turno −%d%%" % roundi(turn_cut * 100.0))
	for who: DuelFighter in _eggs:
		out.append("uovo nel nido: il prossimo attacco va lì")
	return out

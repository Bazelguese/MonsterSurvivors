class_name DuelDuet
extends RefCounted
## Il dodicesimo gruppo di mostri nuovi nel duello (geco elettrostatico, stella canestro): la carica fra i palmi, le
## bocche coi loro regali e la fame, e le sei passive. È un pezzo del duello: i segnali sono i suoi. Quello che ricorda
## è legato al mostro, non al posto.

const Effect := PassiveData.Effect
const Kind := DuelMoveEffect.Kind
const State := TypeData.ElementState
const NOBODY: int = -1
## I regali della stella, a turno.
enum Gift { LIFE, FOCUS, SHIELD }

var duel: DuelSystem
var _passives: DuelPassives
## Il boss era carico quando è partita l'azione in corso, e se ce n'è una.
var _was_charged: bool = false
var _acting: bool = false
## Quanti regali ha già lasciato ogni stella.
var _given: Dictionary[DuelFighter, int] = {}
## Chi ha già perso la coda, e chi ha già morso prima dello speciale, in questo duello.
var _tailless: Dictionary[DuelFighter, bool] = {}
var _bitten: Dictionary[DuelFighter, bool] = {}
## Quanto il morso ha tolto all'attacco speciale in arrivo.
var _muzzle: float = 0.0
## Stesso segno: quanto toglie all'attacco in corso se va sul domatore, e se in questo turno è già servito.
var _sign_now: float = 0.0
var _sign_used: bool = false


func _init(system: DuelSystem) -> void:
	duel = system
	_passives = system._passives


func _who(i: int) -> DuelFighter:
	return duel._setup.fighters[i]


func _has(i: int, effect: Effect) -> bool:
	return i >= 0 and _passives.has(i, effect)


func _is_charged() -> bool:
	return duel._states.has(State.CHARGED)


# --- Il giro ------------------------------------------------------------------

## Comincia un giro nuovo, dopo il turno del boss.
func turn_over() -> void:
	_sign_used = false


## Il mostro sta per agire.
func act_begins() -> void:
	_acting = true
	_was_charged = _is_charged()


func action_done() -> void:
	_acting = false
	duel._moves.emit_waiting()


## Le tacche di qualcuno sono cambiate.
func line_changed(i: int) -> void:
	if _eats(i):
		duel._moves.emit_waiting()


## Chi è entrato o uscito può cambiare chi verrebbe morso.
func entered() -> void:
	duel._moves.emit_waiting()


# --- Il geco ------------------------------------------------------------------

## Appiccicoso: fighter ha lasciato uno stato al boss carico.
func left_by(fighter: int, state: int) -> void:
	var gecko: int = _sticker_for(fighter)
	if gecko < 0 or not (_was_charged if _acting else _is_charged()) or not duel._states.has(state) or not duel._states._extendable(state):
		return
	duel._states.extend(state)
	_passives._tell(gecko, "%s: resta attaccato" % DuelStates.NAMES[state])


# Chi fa durare di più gli stati lasciati da fighter (-1 = nessuno).
func _sticker_for(fighter: int) -> int:
	for i: int in duel._setup.fighters.size():
		if i != fighter and _has(i, Effect.STUCK_TOGETHER):
			return i
	return NOBODY


## Lascia la coda: vero se il colpo che sta per mandarlo a terra la prende al posto suo. Chi è protetto dalla medusa
## viene salvato prima da lei.
func drops_tail(i: int) -> bool:
	return _has(i, Effect.DROPS_TAIL) and not _tailless.has(_who(i)) and _passives.guarded() != i + 1


func tail_dropped(i: int) -> void:
	_tailless[_who(i)] = true
	_passives._tell(i, "lascia la coda")
	_passives.tell_tags()


## Stesso segno: che parte del colpo arriva al domatore.
func sign_share() -> float:
	return 1.0 - _sign_now


## Un colpo è arrivato sul domatore.
func sign_hit() -> void:
	if _sign_now > 0.0 and not _sign_used:
		_sign_used = true
		_passives._tell(_passives.find(Effect.SAME_SIGN), "stesso segno: lo respinge")


# Quanto toglierebbe adesso al primo attacco sul domatore.
func _sign_cut() -> float:
	var gecko: int = _passives.find(Effect.SAME_SIGN)
	return _passives.of(gecko).duel_amount if gecko >= 0 and not _sign_used and _is_charged() else 0.0


## Il boss sta per attaccare, e il bersaglio è scelto.
func attack_begins() -> void:
	_sign_now = 0.0 if duel._special_now else _sign_cut()


## L'attacco è finito.
func attack_over() -> void:
	_sign_now = 0.0
	duel._moves.emit_waiting()


# --- Le bocche della stella ---------------------------------------------------

# Vero se il mostro ha le bocche.
func _eats(i: int) -> bool:
	var line: DuelLineData = duel._lines.line(i)
	return line != null and line.meal_bite > 0.0


## Il turno del boss è finito: ogni stella in piedi mangia un boccone e lascia un regalo, o morde un compagno. Prima che
## finiscano gli stati del boss.
func end_boss_turn() -> void:
	for i: int in duel._setup.fighters.size():
		if duel.is_over():
			return
		if not _eats(i) or duel.is_fighter_down(i):
			continue
		if duel._lines.value(i) > 0:
			_leave_gift(i)
			duel._lines.take(i, 1)
		else:
			_bite(i)


func _next_gift(i: int) -> Gift:
	return (_given.get(_who(i), 0) % Gift.size()) as Gift


# Quanto vale il prossimo regalo: una parte della vita, o Focus. Con Buongustaia è più grande se il boss ha uno stato.
func _gift_size(i: int) -> float:
	var line: DuelLineData = duel._lines.line(i)
	var more: float = 1.0 + _passives.of(i).duel_amount if _has(i, Effect.GOURMET) and duel._states.distinct() > 0 else 1.0
	match _next_gift(i):
		Gift.LIFE:
			return minf(line.meal_heal * duel._stats.affinity(i) * more, 1.0)
		Gift.FOCUS:
			return line.meal_focus * more
	return minf(line.meal_shield * duel._stats.affinity(i) * more, duel.config.soak_max_share)


func _leave_gift(i: int) -> void:
	var size: float = _gift_size(i)
	var needy: int = maxi(duel._moves._worst_off(), 0)
	duel.trap_told.emit("%s: %s" % ["regalo scelto" if _has(i, Effect.GOURMET) and duel._states.distinct() > 0 else "regalo", _gift_text(i)])
	match _next_gift(i):
		Gift.LIFE:
			duel.heal_target(needy, size, false, i)
		Gift.FOCUS:
			duel._add_focus(size)
		Gift.SHIELD:
			duel._help.give_brief_soak(needy, size)
	_given[_who(i)] = _given.get(_who(i), 0) + 1


func _gift_text(i: int) -> String:
	match _next_gift(i):
		Gift.LIFE:
			return "cura del %d%%" % roundi(_gift_size(i) * 100.0)
		Gift.FOCUS:
			return "+%d Focus" % roundi(_gift_size(i))
	return "scudo del %d%%" % roundi(_gift_size(i) * 100.0)


# Chi morde la stella i quando ha fame: il compagno in piedi che sta meglio; da sola, sé stessa.
func _bite_of(i: int) -> int:
	var best: int = i
	for mate: int in duel._setup.fighters.size():
		if mate == i or duel.is_fighter_down(mate):
			continue
		if best == i or duel._life[mate] / maxf(duel._max_life[mate], 1.0) > duel._life[best] / maxf(duel._max_life[best], 1.0):
			best = mate
	return best


# Un graffio: non manda mai a terra.
func _bite(i: int) -> void:
	var mate: int = _bite_of(i)
	duel.trap_told.emit("ha fame: morde %s" % (duel.fighter_title(mate) if mate != i else "sé stessa"))
	duel.pay_fighter_life(mate, maxf(roundf(duel._max_life[mate] * duel._lines.line(i).meal_bite), 1.0))
	if mate != i and _has(i, Effect.JUST_A_NIBBLE):
		duel._moves.set_cheer(mate, maxf(duel._moves.cheers[mate], _passives.of(i).duel_amount))
		_passives._tell(i, "%s si arrabbia" % duel.fighter_title(mate))


## Il boss si carica per l'attacco speciale: la quarta bocca morde prima lei, una volta per duello.
func boss_charged() -> void:
	_muzzle = 0.0
	var star: int = _fourth()
	if star < 0:
		return
	_bitten[_who(star)] = true
	_muzzle = _passives.of(star).bonus
	_passives._tell(star, "morde prima lei")
	duel._kin._shock(mouth_damage(star), star, "quarta bocca")


# Chi ha ancora il morso da dare (-1 = nessuno).
func _fourth() -> int:
	for i: int in duel._setup.fighters.size():
		if _has(i, Effect.FOURTH_MOUTH) and not _bitten.has(_who(i)):
			return i
	return NOBODY


func mouth_damage(i: int) -> int:
	return duel._moves.damage_now(_passives.of(i).duel_amount, _who(i).power_multiplier, _who(i).monster.primary_type, false, false, 0.0, true, duel._stats.reach(i))


## Che parte dell'attacco in corso resta dopo il morso: conta solo per lo speciale.
func muzzle_share() -> float:
	return 1.0 - _muzzle if duel._special_now else 1.0


# --- Parole -------------------------------------------------------------------

## Quello che le passive cambiano alla voce choice (data = la mossa, null se non lo è).
func text(fighter: int, choice: int, data: DuelMoveData) -> String:
	if data == null or _sticker_for(fighter) < 0 or not _is_charged() or not duel._troupe.leaves_state(fighter, choice, data):
		return ""
	# Il ragno promette già la stessa cosa, e due volte non vale.
	const LONGER: String = "lo stato dura un giro in più"
	return "" if duel._troupe.text(fighter, choice, data).contains(LONGER) else LONGER


## Il cartellino sulla casella del mostro i ("" = niente).
func tag(i: int) -> String:
	return "ha ancora la coda" if _has(i, Effect.DROPS_TAIL) and not _tailless.has(_who(i)) else ""


## Le cose che aspettano, per i foglietti del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for i: int in duel._setup.fighters.size():
		if not _eats(i) or duel.is_fighter_down(i):
			continue
		if duel._lines.value(i) > 0:
			out.append("a fine giro un regalo: %s" % _gift_text(i))
		else:
			var mate: int = _bite_of(i)
			out.append("ha fame: a fine giro morde %s" % (duel.fighter_title(mate) if mate != i else "sé stessa"))
	if _sign_cut() > 0.0:
		out.append("stesso segno: primo attacco al domatore −%d%%" % roundi(_sign_cut() * 100.0))
	if _muzzle > 0.0 and duel._special_warned:
		out.append("morso: attacco speciale −%d%%" % roundi(_muzzle * 100.0))
	elif _fourth() >= 0 and not duel._special_warned and duel._special_round > duel._round:
		out.append("quarta bocca: morderà prima dello speciale")
	return out

class_name DuelPassives
extends RefCounted
## Le passive dei mostri nel duello (docs/PIANO_PASSIVE.md): una a testa, dai dati
## (DuelFighter.passive). È un pezzo del sistema Duello, come DuelClass: conti,
## previsioni e parole stanno qui, e carta e colpo chiedono la stessa cosa.
## Vale solo per chi è in campo e in piedi, tranne quelle che parlano della riserva.
## Quello che va ricordato di un mostro lo segue anche in riserva (Memory).

const Effect = PassiveData.Effect
## La tabella che dice quali mosse si fanno correndo addosso al boss.
const ACTS_PATH: String = "res://data/config/duel_stage.tres"
## Le cose in campo che si possono tenere vive (Custode). Lo scudo che restituisce no:
## colpirebbe due volte.
const KEPT: PackedInt32Array = [DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN, DuelMoveEffect.Kind.CREATURES, DuelMoveEffect.Kind.HEAL_LATER, DuelMoveEffect.Kind.BARRIER, DuelMoveEffect.Kind.HIT_TOLL, DuelMoveEffect.Kind.GUARD, DuelMoveEffect.Kind.PARRY_FOCUS, DuelMoveEffect.Kind.PARRY_SHOCK, DuelMoveEffect.Kind.TAMER_RIPOSTE, DuelMoveEffect.Kind.FLOOD]


## Quello che le passive ricordano di un mostro.
class Memory:
	## Quante volte ha agito in questo giro, e l'ultimo giro in cui l'ha fatto.
	var actions: int = 0
	var last_round: int = -1
	## L'hanno colpito mentre dormiva.
	var woken: bool = false
	## I colpi dati in questo giro, e se hanno già logorato il boss.
	var hits: int = 0
	var worn: bool = false
	## È nascosto: la prossima chiusura trova il boss già preparato.
	var hidden: bool = false
	## Ha già seguito un compagno in questo giro.
	var followed: bool = false
	## Ha già mangiato, da quando il boss è a terra.
	var fed: bool = false
	## Ha già lanciato la mossa senza danno che in questo giro non costa (Lesto).
	var hurried: bool = false
	## È sottoterra perché ce l'ha portato un altro.
	var carried: bool = false


## Uno stato comune lasciato da una passiva, e da chi.
class Opening:
	var data: DuelOpeningData
	var author: DuelFighter


var duel: DuelSystem
var _memory: Dictionary[DuelFighter, Memory] = {}
## Per chi agisce subito dopo (Battistrada), e fino a fine giro (Puntiglio).
var _next: Opening
var _openings: Array[Opening] = []
## Chi ha agito in questo giro, in ordine, e con che elemento.
var _acted: Array[DuelFighter] = []
var _elements: Array[TypeData] = []
## Chi in questo giro ha già lanciato una mossa.
var _movers: Array[DuelFighter] = []
## Le cose in campo sono custodite, da adesso alla fine del prossimo turno del giocatore.
var _keeping: bool = false
## Chi protegge la medusa (null = il domatore).
var _guarded: DuelFighter
## Il Focus dell'attacco in corso è già arrivato.
var _eaten: bool = false
var _acts: DuelStageConfig


func _init(system: DuelSystem) -> void:
	duel = system
	if duel._setup.fighters.any(func(fighter: DuelFighter) -> bool: return fighter.passive != null) or duel._setup.reserve.any(func(fighter: DuelFighter) -> bool: return fighter != null and fighter.passive != null):
		_acts = load(ACTS_PATH) as DuelStageConfig


# --- Chi ce l'ha ---

## La passiva del mostro, se è già abbastanza cresciuto (null = niente).
func of(fighter: int) -> PassiveData:
	if not duel.config.passives or fighter < 0 or fighter >= duel._setup.fighters.size():
		return null
	var passive: PassiveData = duel._setup.fighters[fighter].passive
	return passive if passive != null and duel.fighter_stage(fighter) >= passive.works_from_stage else null


## Vero se il mostro ha questa passiva ed è in piedi.
func has(fighter: int, effect: Effect) -> bool:
	var passive: PassiveData = of(fighter)
	return passive != null and passive.effect == effect and not duel.is_fighter_down(fighter)


## Il primo in campo che ce l'ha (-1 = nessuno).
func find(effect: Effect) -> int:
	for i: int in duel._setup.fighters.size():
		if has(i, effect):
			return i
	return -1


## Vero se qualcuno, in campo o in riserva, la porta: anche se non è ancora il momento.
func is_brought(effect: Effect) -> bool:
	if not duel.config.passives:
		return false
	var all: Array[DuelFighter] = duel._setup.fighters.duplicate()
	all.append_array(duel._setup.reserve)
	return all.any(func(fighter: DuelFighter) -> bool: return fighter != null and fighter.passive != null and fighter.passive.effect == effect)


func _of(fighter: int) -> Memory:
	return _about(duel._setup.fighters[fighter])


func _about(fighter: DuelFighter) -> Memory:
	if not _memory.has(fighter):
		_memory[fighter] = Memory.new()
	return _memory[fighter]


func _tell(fighter: int, text: String) -> void:
	duel.passive_worked.emit(fighter, of(fighter), text)


# --- Il giro ---

## Il duello comincia: chi atterra pesante è già in campo.
func start() -> void:
	if is_brought(Effect.GUARDIAN_ANGEL):
		duel._orders.add_free(duel.config.protect_order)
	for i: int in duel._setup.fighters.size():
		_land(i)
	tell_tags()


func begin_turn() -> void:
	for fighter: DuelFighter in _memory:
		var about: Memory = _memory[fighter]
		about.actions = 0
		about.hits = 0
		about.worn = false
		about.followed = false
		about.hurried = false
	_acted.clear()
	_elements.clear()
	_movers.clear()
	_keeping = _keeping and duel._round > 1
	# Chi era sceso con la talpa torna su.
	for i: int in duel._setup.fighters.size():
		if _of(i).carried:
			_of(i).carried = false
			if duel._under[i] == 1:
				duel._under[i] = 0
				duel.fighter_dug.emit(i, false)
	if duel._round > 1:
		_rest_outside()
	tell_tags()


## Il turno del giocatore finisce: chi è rimasto fermo custodisce, o si nasconde.
func end_turn() -> void:
	_next = null
	_openings.clear()
	_keeping = false
	for i: int in duel._setup.fighters.size():
		if duel._acted[i] == 1 or _of(i).actions > 0:
			continue
		if has(i, Effect.KEEPER) and duel._moves.placed.any(can_keep):
			_keeping = true
			_tell(i, "le cose in campo durano")
		elif has(i, Effect.AMBUSH) and _has_cover():
			_of(i).hidden = true
			if duel._under[i] == 0:
				duel._under[i] = 1
				duel.fighter_dug.emit(i, true)
			_tell(i, "si nasconde")
	tell_tags()


# In riserva: vita (Fuori tiro) e tacche (Valigia pronta), ogni giro.
func _rest_outside() -> void:
	if not duel.config.passives:
		return
	var bench: DuelBench = duel._bench
	var changed: bool = false
	for k: int in bench.seats.size():
		var seat: DuelBench.Seat = bench.seats[k]
		var passive: PassiveData = seat.fighter.passive
		if passive == null or seat.down or seat.stage < passive.works_from_stage:
			continue
		var next: DuelBench.Seat = null
		if passive.effect == Effect.OUT_OF_SIGHT and seat.life < seat.max_life:
			next = seat.copy()
			next.life = minf(seat.life + seat.max_life * passive.duel_amount, seat.max_life)
		elif passive.effect == Effect.PACKED_BAG and seat.line[0] != null:
			var line: DuelLineData = seat.line[0]
			# Chi si svuota da solo a tacche piene si ferma un attimo prima.
			var most: int = line.maximum - (1 if line.full_focus > 0.0 else 0)
			if (seat.line[1] as int) < most:
				next = seat.copy()
				next.line = [line, mini((seat.line[1] as int) + passive.duel_count, most), seat.line[2]]
		if next != null:
			var seats: Array[DuelBench.Seat] = bench.seats.duplicate()
			seats[k] = next
			bench.seats = seats
			changed = true
	if changed:
		duel.bench_changed.emit(bench.seats)


## Il mostro è appena entrato dalla riserva: è sveglio, e se atterra pesante si sente.
func entered(fighter: int) -> void:
	_memory.erase(duel._setup.fighters[fighter])
	_land(fighter)
	tell_tags()


## Il mostro è stato rialzato da un ordine: può agire subito.
func rescued(fighter: int) -> void:
	_of(fighter).last_round = -1
	_of(fighter).actions = 0
	tell_tags()


## Il mostro sta uscendo: se era lui il protetto, si torna al domatore.
func leaving(fighter: int) -> void:
	if _guarded == duel._setup.fighters[fighter]:
		_guarded = null


func _land(fighter: int) -> void:
	if not has(fighter, Effect.HEAVY_LANDING):
		return
	duel._states.apply(TypeData.ElementState.UNBALANCED, 1, false, 0, 0.0, duel._stats.affinity(fighter))
	duel._emit_states()
	_tell(fighter, "il boss è sbilanciato")


# --- Chi può agire ---

## Vero se il mostro può agire ancora anche se in questo giro l'ha già fatto.
func acts_again(fighter: int) -> bool:
	if not duel.config.counts_actions():
		return false
	if has(fighter, Effect.REBOUND):
		return duel._down and _of(fighter).actions == 1
	if has(fighter, Effect.SOLO):
		return not duel._acted_and_left and range(duel._acted.size()).all(func(i: int) -> bool: return i == fighter or duel._acted[i] == 0)
	return false


## Vero se il mostro dorme, o se un altro si è preso tutto il giro.
func is_stuck(fighter: int) -> bool:
	return sleeps(fighter) or is_shut_out(fighter)


## Dormiglione: il giro dopo aver agito dorme, se non l'hanno svegliato.
func sleeps(fighter: int) -> bool:
	return has(fighter, Effect.SLEEPER) and _of(fighter).last_round == duel._round - 1 and not _of(fighter).woken


## Assolo: ha agito due volte, quindi in questo giro agisce solo lui.
func is_shut_out(fighter: int) -> bool:
	for i: int in duel._setup.fighters.size():
		if i != fighter and has(i, Effect.SOLO) and _of(i).actions > 1:
			return true
	return false


## Il mostro ha finito la sua azione (choice = la voce).
func action_done(fighter: int, choice: int, element: TypeData) -> void:
	var who: DuelFighter = duel._setup.fighters[fighter]
	var about: Memory = _of(fighter)
	about.actions += 1
	if about.actions > 1:
		_tell(fighter, "agisce ancora")
	about.last_round = duel._round
	about.woken = false
	about.hidden = false
	_acted.append(who)
	_elements.append(element)
	if _next != null and _next.author != who:
		_next = null
	if has(fighter, Effect.FORERUNNER) and is_close(who, choice):
		_next = Opening.new()
		_next.author = who
		_next.data = of(fighter).duel_opening
		_tell(fighter, "%s per chi lo segue" % _next.data.display_name)
	duel._moves._tell_preparations()
	tell_tags()


## Vero se per questa voce il mostro corre addosso al boss (l'attacco base sì).
func is_close(fighter: DuelFighter, choice: int) -> bool:
	if choice > fighter.moves.size() or _acts == null:
		return false
	var move: TechniqueData = fighter.moves[choice - 1] if choice > 0 else null
	var data: DuelMoveData = duel._moves.version_of(move)
	if move != null and (data == null or not data.strikes() or data.delayed):
		return false
	return _acts.act_of(move) in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]


## Chi aggiunge un attacco base a quello che leader ha appena fatto (-1 = nessuno).
func follower(leader: int, choice: int) -> int:
	if not is_close(duel._setup.fighters[leader], choice):
		return -1
	for i: int in duel._setup.fighters.size():
		if i != leader and has(i, Effect.FORMATION) and duel._under[i] == 0 and not _of(i).followed:
			return i
	return -1


func follows(fighter: int) -> void:
	_of(fighter).followed = true
	_tell(fighter, "attacca anche lui")


# --- Il prezzo ---

## Vero se la mossa del mostro la paga la batteria piena di un compagno.
func pays(fighter: int) -> bool:
	return _payer(fighter) >= 0


func _payer(fighter: int) -> int:
	for i: int in duel._setup.fighters.size():
		if i != fighter and has(i, Effect.STORM_EYE) and duel._lines.is_full(i) and _movers.all(func(who: DuelFighter) -> bool: return who == duel._setup.fighters[i]):
			return i
	return -1


## Una mossa parte: chi la lancia, e se l'ha pagata la batteria (free).
func move_launched(fighter: int, free: bool) -> void:
	if free:
		_tell(_payer(fighter), "mossa gratis")
	_movers.append(duel._setup.fighters[fighter])


## Lesto: vero se la mossa choice del mostro, senza danno, è la prima del giro e non costa
## un'azione.
func is_quick(fighter: int, choice: int) -> bool:
	var moves: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	return duel.config.counts_actions() and has(fighter, Effect.QUICK) and choice > 0 and choice <= moves.size() \
			and moves[choice - 1].is_harmless() and not _of(fighter).hurried


func hurry(fighter: int) -> void:
	_of(fighter).hurried = true
	_tell(fighter, "non costa un'azione")


## Passaparola: vero se dopo una reazione del mostro resta il segno della sua mossa.
func keeps_mark(fighter: int) -> bool:
	return has(fighter, Effect.WORD_OF_MOUTH)


## Presagio contagioso: quante tacche restano a chi ne ha appena spese count.
func omens_left(fighter: int, count: int) -> int:
	if count <= 0 or not has(fighter, Effect.OMEN_PASSES):
		return 0
	_tell(fighter, "resta un presagio")
	return of(fighter).duel_count


## Vero se la batteria piena del mostro resta piena.
func stays_full(fighter: int) -> bool:
	return has(fighter, Effect.STORM_EYE)


## La vita del domatore che serve per una mossa che costa cost, se il Focus non basta (0 =
## non serve, o non può pagarla così).
func debt(fighter: int, cost: float) -> int:
	var missing: float = cost - duel.purse()
	if missing <= 0.0 or not has(fighter, Effect.BLOOD_DEBT):
		return 0
	var price: int = maxi(ceili(missing * of(fighter).duel_amount * duel._tamer_max_hp), 1)
	return price if price < duel._tamer_hp else 0


func pay_debt(fighter: int, price: int) -> void:
	duel._tamer_hp -= price
	duel.tamer_hp_changed.emit(duel._tamer_hp, duel._tamer_max_hp)
	_tell(fighter, "−%d vita al domatore" % price)


# --- Il colpo ---

## Vero se la mossa del mostro parte due volte.
func doubles(fighter: int) -> bool:
	return has(fighter, Effect.SLEEPER) and _of(fighter).last_round != duel._round - 1


## Vero se un colpo del mostro lascia la bruciatura.
func burns(fighter: int) -> bool:
	return has(fighter, Effect.HOT_BLADE) and duel._lines.is_full(fighter)


func leave_burn(fighter: int, power: float) -> void:
	duel._states.apply(TypeData.ElementState.BURN, 1, false, 0, 0.0, power)
	duel._emit_states()
	_tell(fighter, "bruciatura")


## Il mostro ha dato count colpi al boss.
func struck(fighter: int, count: int) -> void:
	if duel.is_over():
		return
	_wear_out(fighter, count)
	_scavenge(fighter)


# Puntiglio: tanti colpi nello stesso giro lasciano il boss logorato.
func _wear_out(fighter: int, count: int) -> void:
	if not has(fighter, Effect.STUBBORN) or not duel.config.preparations:
		return
	var about: Memory = _of(fighter)
	about.hits += count
	if about.worn or about.hits < of(fighter).duel_count:
		return
	about.worn = true
	var opening: Opening = Opening.new()
	opening.author = duel._setup.fighters[fighter]
	opening.data = of(fighter).duel_opening
	_openings.append(opening)
	duel._moves._tell_preparations()
	_tell(fighter, "il boss è %s" % opening.data.display_name)


# Mangia tutto: gli stati del boss a terra ripartono da capo.
func _scavenge(fighter: int) -> void:
	if not duel._down or not has(fighter, Effect.SCAVENGER) or _of(fighter).fed or duel._states.distinct() == 0:
		return
	_of(fighter).fed = true
	duel._states.start_over()
	duel._emit_states()
	_tell(fighter, "gli stati ripartono")


## Il boss si è rialzato.
func rose() -> void:
	for fighter: DuelFighter in _memory:
		_memory[fighter].fed = false


## Il mostro ha spinto il boss: coi rovi cresciuti di un compagno resta impigliato.
func pushed(fighter: int) -> void:
	for i: int in duel._setup.fighters.size():
		if i == fighter or not has(i, Effect.DEEP_ROOTS) or duel._lines.value(i) < of(i).duel_count or duel._moves.next_cut >= of(i).duel_amount:
			continue
		duel._moves.next_cut = of(i).duel_amount
		duel._moves.emit_waiting()
		_tell(i, "impigliato: attacco −%d%%" % roundi(of(i).duel_amount * 100.0))


# --- Preparazioni ---

## Vero se una passiva di un altro (o il nascondiglio di chi la lancia) apre la chiusura.
func opens_for(fighter: int, data: DuelMoveData) -> bool:
	if has(fighter, Effect.AMBUSH) and _of(fighter).hidden:
		return true
	var who: DuelFighter = duel._setup.fighters[fighter]
	if _next != null and _next.author != who and _next.data == data.opening:
		return true
	return _openings.any(func(opening: Opening) -> bool: return opening.author != who and opening.data == data.opening)


## Gli stati comuni lasciati dalle passive, da mostrare accanto al boss.
func openings() -> Array[DuelOpeningData]:
	var out: Array[DuelOpeningData] = []
	for opening: Opening in _openings:
		out.append(opening.data)
	if _next != null:
		out.append(_next.data)
	return out


# --- Cose in campo ---

# Qualcosa dietro cui nascondersi: una cosa della squadra in campo, o i rovi.
func _has_cover() -> bool:
	return duel._moves.things_on_boss() > 0 or duel._moves.placed.any(func(item: DuelMoves.Placed) -> bool: return item.kind == DuelMoveEffect.Kind.BARRIER)


## Vero se la cosa può durare di più di quanto è già durata.
func can_keep(item: DuelMoves.Placed) -> bool:
	if item.effect == null or item.effect.kind == DuelMoveEffect.Kind.SOAK or item.effect.one_attack:
		return false
	if not KEPT.has(item.kind) and not (item.kind == DuelMoveEffect.Kind.TRAP and item.effect.turns > 0):
		return false
	var keeper: int = find(Effect.KEEPER)
	return keeper >= 0 and item.kept < roundi(maxi(item.effect.turns, 1) * (of(keeper).multiplier - 1.0))


## Un turno della cosa sta per consumarsi: vero se resta com'è.
func keeps(item: DuelMoves.Placed) -> bool:
	if not _keeping or not can_keep(item):
		return false
	item.kept += 1
	return true


## I rovi del mostro hanno punto il boss: ci lasciano il segno dell'ultimo compagno.
func roots_stung(fighter: int) -> void:
	if not has(fighter, Effect.FERTILE_GROUND):
		return
	for k: int in range(_acted.size() - 1, -1, -1):
		if _acted[k] != duel._setup.fighters[fighter] and _elements[k] != null:
			duel._set_mark(_elements[k], fighter)
			_tell(fighter, "segno: %s" % _elements[k].display_name)
			return


## Vero se le trappole scattano tutte insieme: il boss è all'amo, ed è il suo primo attacco.
func springs_all() -> bool:
	return duel._attacks_done == 0 and duel._moves.is_hooked() and find(Effect.TRAWL) >= 0


## Le trappole stanno per scattare, count insieme: se è merito della passiva lo dice.
func trawled(count: int) -> void:
	if count > 1 and springs_all():
		_tell(find(Effect.TRAWL), "%d trappole insieme" % count)


# --- Il turno del boss ---

## Chi si prende il primo attacco del turno (-1 = nessuno): l'ultima ad agire.
func provoker() -> int:
	if _acted.is_empty():
		return -1
	var last: int = duel._setup.fighters.find(_acted[-1])
	return last if has(last, Effect.TAUNTER) and duel._targetable(last) else -1


## Vero se l'attacco in corso al mostro non fa niente.
func eats(fighter: int) -> bool:
	return has(fighter, Effect.GLUTTON) and duel._attack != null and duel.chart.matchup(duel._attack.type, duel._setup.fighters[fighter].monster.elements()) < 0


func attack_begins() -> void:
	_eaten = false


## Un colpo dell'attacco è arrivato su chi lo mangia: il Focus arriva una volta sola.
func ate(fighter: int) -> void:
	if _eaten or not eats(fighter):
		return
	_eaten = true
	duel._add_focus(of(fighter).duel_amount)
	_tell(fighter, "+%d Focus" % roundi(of(fighter).duel_amount))


## Il mostro ha perso vita: se dormiva si sveglia.
func was_hurt(fighter: int) -> void:
	if has(fighter, Effect.SLEEPER) and _of(fighter).last_round == duel._round and not _of(fighter).woken:
		_of(fighter).woken = true
		_tell(fighter, "si sveglia")
		tell_tags()


## La cura del mostro healer ne ha data amount in più a chi era già pieno: diventa scudo.
func overflowed(healer: int, target: int, share: float) -> void:
	if share <= 0.0 or not wastes_nothing(healer):
		return
	var before: float = duel._help.soak[target]
	duel._help.give_soak(target, share)
	if duel._help.soak[target] > before:
		_tell(healer, "scudo %d" % roundi(duel._help.soak[target] - before))


func wastes_nothing(fighter: int) -> bool:
	return duel.config.interventions and has(fighter, Effect.NO_WASTE)


# --- Chi protegge la medusa ---

## La medusa pronta a salvare che può scegliere chi (-1 = nessuna).
func angel() -> int:
	var rescuer: int = duel._rescuer()
	return rescuer if has(rescuer, Effect.GUARDIAN_ANGEL) else -1


## Chi salva, oltre a sé stessa (0 = il domatore, i+1 = il mostro i).
func guarded() -> int:
	return duel._setup.fighters.find(_guarded) + 1 if angel() >= 0 and _guarded != null else 0


func guard(target: int) -> void:
	_guarded = duel._setup.fighters[target - 1] if target > 0 else null
	tell_tags()


## Chi si può scegliere: non lei, non chi è a terra, non chi protegge già.
func guardable() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if angel() < 0:
		return out
	for target: int in duel._setup.fighters.size() + 1:
		if target != guarded() and target != angel() + 1 and not (target > 0 and duel.is_fighter_down(target - 1)):
			out[target] = duel._tamer_hp if target == 0 else roundi(duel._life[target - 1])
	return out


# --- Tana comune ---

## Vero se la talpa può portare giù qualcuno adesso.
func can_carry(fighter: int) -> bool:
	return has(fighter, Effect.SHARED_BURROW) and range(duel._setup.fighters.size()).any(func(i: int) -> bool: return i != fighter and is_carriable(i))


## Vero se il mostro può scendere: deve ancora agire, perché è quello a cui rinuncia.
func is_carriable(fighter: int) -> bool:
	return duel._is_waiting(fighter) and duel._acted[fighter] == 0 and duel._under[fighter] == 0


## La talpa porta giù il mostro, che in questo giro non agisce più.
func carry(digger: int, fighter: int) -> void:
	duel._acted[fighter] = 1
	duel._under[fighter] = 1
	_of(fighter).carried = true
	duel.fighter_dug.emit(fighter, true)
	_tell(digger, "%s è al riparo" % _name(fighter))


# --- Parole ---

func _name(fighter: int) -> String:
	return duel._setup.fighters[fighter].monster.name_at(duel.fighter_stage(fighter) - 1)


## Quello che le passive cambiano alla voce choice del mostro ("" = niente).
func boost_text(fighter: int, choice: int, data: DuelMoveData, cost: float) -> String:
	var out: PackedStringArray = PackedStringArray()
	var hits: bool = choice == 0 or (data != null and data.strikes())
	var who: DuelFighter = duel._setup.fighters[fighter]
	var is_move: bool = choice > 0 and choice <= who.moves.size()
	if is_move and pays(fighter):
		out.append("gratis")
	if debt(fighter, cost) > 0:
		out.append("paghi %d vita" % debt(fighter, cost))
	if is_quick(fighter, choice):
		out.append("non costa un'azione")
	if data != null and data.effect_of(DuelMoveEffect.Kind.KINDLE) != null and has(fighter, Effect.OMEN_PASSES) and duel._moves.is_opened(fighter, data):
		out.append("resta un presagio")
	if is_move and doubles(fighter):
		out.append("parte due volte")
	if hits and burns(fighter) and not (data != null and data.delayed):
		out.append("lascia la bruciatura")
	if has(fighter, Effect.FORERUNNER) and is_close(who, choice):
		out.append("%s per chi lo segue" % of(fighter).duel_opening.display_name)
	if hits and duel._down and has(fighter, Effect.SCAVENGER) and not _of(fighter).fed and duel._states.distinct() > 0 and not (data != null and data.delayed):
		out.append("gli stati ripartono")
	if choice > who.moves.size() and can_carry(fighter):
		out.append("porta giù chi scegli")
	return "passiva: %s" % ", ".join(out) if not out.is_empty() else ""


## I cartellini da mettere sulle caselle: bersaglio (0 = il domatore) -> parola.
func tell_tags() -> void:
	var out: Dictionary[int, String] = {}
	if angel() >= 0:
		out[guarded()] = "protetto"
	for i: int in duel._setup.fighters.size():
		if _is_asleep(i):
			out[i + 1] = "dorme"
		elif has(i, Effect.AMBUSH) and _of(i).hidden:
			out[i + 1] = "in agguato"
		elif has(i, Effect.STUBBORN) and _of(i).hits > 0 and not _of(i).worn and duel._stats._player_turn:
			out[i + 1] = "%d colpi su %d" % [_of(i).hits, of(i).duel_count]
	duel.passive_tags_changed.emit(out)


# Dorme già dal turno del boss dopo aver agito.
func _is_asleep(fighter: int) -> bool:
	return sleeps(fighter) or (has(fighter, Effect.SLEEPER) and not duel._stats._player_turn and _of(fighter).last_round == duel._round and not _of(fighter).woken)

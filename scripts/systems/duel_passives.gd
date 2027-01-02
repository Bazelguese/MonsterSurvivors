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
	## Ha già mangiato uno stato in questo giro, e quello che sta per mangiare (Goloso).
	var ate: bool = false
	var meal: int = 0
	## Si è già preso il colpo di un compagno in questo turno (Ci penso io).
	var covered: bool = false
	## Il boss l'ha colpito mentre scottava, in questo attacco (Corazza rovente).
	var touched: bool = false
	## Ha finito le tacche in questo giro, e ha già tirato il colpo in più (Ultimo colpo).
	var emptied: bool = false
	var shot: bool = false
	## La mossa su cui si è fissato (null = nessuna).
	var fixed: TechniqueData
	## Ha già risposto al boss in questo turno (Braccio destro).
	var answered: bool = false
	## Ha già fatto scattare una trappola in questo giro (Attaccaticcio).
	var sprang: bool = false
	## Le mosse che hanno preso il boss nel duello (Testardo).
	var blows: int = 0
	## In questo giro ha già battuto il boss trattenuto (Sull'incudine).
	var hammered: bool = false
	## Ha già diviso un colpo in questo turno del boss (Mal comune).
	var shared: bool = false
	## Ha già imitato un compagno in questo giro (Anch'io).
	var mimicked: bool = false
	## È intervenuto due volte: nel giro dopo questo non agisce (Straordinari).
	var overtime: int = 0
	## Adesso basta: il giro in cui può agire due volte, e per chi l'ha già fatto.
	var fury: int = 0
	var mourned: Array[DuelFighter] = []
	## Merce avariata: le schegge che ha, e gli stati che il boss aveva quando le ha strappate.
	var shards: int = 0
	var stolen: Dictionary[int, int] = {}
	## È sottoterra perché ce l'ha portato un altro.
	var carried: bool = false
	## Dopo l'All-Out può agire un'altra volta (Secondo tempo).
	var encore: bool = false
	## Gli stati che il suo vento ha già fatto ricominciare (Porta in giro).
	var renewed: Array[int] = []
	## Terracotta: è cotto.
	var baked: bool = false
	## In questo attacco un colpo del boss è arrivato su di lui.
	var struck: bool = false
	## Fino a scoppiare: aveva già tutte le tacche, e in questo turno è già partito.
	var was_full: bool = false
	var burst: bool = false
	## Boccone indigesto: quando il boss l'ha colpito aveva abbastanza tacche.
	var is_sour: bool = false
	## Permaloso: una sua protezione ha preso il colpo.
	var bristled: bool = false


## Le corna cadute (Corna in regalo): chi le ha lasciate, quanti fulmini, e la loro forza.
class Antlers:
	var author: DuelFighter
	var bolts: int = 0
	var element: TypeData
	var power: float = 1.0
	var reach: float = 1.0


## Uno stato comune lasciato da una passiva, e da chi.
class Opening:
	var data: DuelOpeningData
	var author: DuelFighter


## Gli stati che una scheggia può ricordare.
const SPILLED: PackedInt32Array = [TypeData.ElementState.BURN, TypeData.ElementState.SLOW, TypeData.ElementState.UNBALANCED, TypeData.ElementState.WEAKENED, TypeData.ElementState.CONFUSED, TypeData.ElementState.CHARGED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CORRUPTED]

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
## Il colpo che parte adesso l'ha regalato una passiva.
var is_extra: bool = false
## Collezionista: i tre stati hanno già contato.
var _collected: bool = false
## Risparmiatore: al giro dopo c'è un'azione in più, e in questo giro c'è già.
var _saved: bool = false
var _spare: bool = false
## Curioso: le reazioni già viste nel duello, e il giro in cui l'azione è tornata.
var _reactions_seen: Array[ReactionData] = []
var _curious_round: int = 0
## Testardo: gli elementi a cui il boss non resiste più.
var stripped: Array[TypeData] = []
## Contagioso: stato del boss -> chi l'ha lasciato, finché ce l'ha.
var _infected: Dictionary[int, DuelFighter] = {}
## Le corna a terra (null = nessuna).
var _antlers: Antlers
## Chi deve ancora dare il suo attacco base al boss appena caduto (Fischio d'inizio).
var _called: Array[DuelFighter] = []
## Le mosse con un elemento fatte finora, le ultime: chi (null = il boss) e di che elemento (l'elefante).
var _prints: Array[Array] = []
const PRINTS_KEPT: int = 8
## Breccia: chi l'ha aperta in questo giro (null = nessuno), e se qualcuno l'ha già usata.
var _breacher: DuelFighter
var _breach_done: bool = false
## Chi ha dato lo scudo che ha ognuno (bersaglio -> mostro).
var _covers: Dictionary[int, DuelFighter] = {}
## Nessuno resta indietro: l'ha già fatto.
var _brought_home: bool = false
## Il domatore è stato colpito in questo attacco.
var _tamer_struck: bool = false
## Il domatore è stato colpito nell'ultimo turno del boss (il sorriso del coniglio).
var tamer_was_struck: bool = false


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
		turn_face(i)
		_dye(i)
	duel._quartet.start()
	tell_tags()


func begin_turn() -> void:
	for fighter: DuelFighter in _memory:
		var about: Memory = _memory[fighter]
		about.actions = 0
		about.hits = 0
		about.worn = false
		about.followed = false
		about.hurried = false
		about.ate = false
		about.meal = 0
		about.covered = false
		about.emptied = false
		about.shot = false
		about.answered = false
		about.hammered = false
		about.sprang = false
		about.shared = false
		about.mimicked = false
		about.encore = false
	settle_states()
	_startle()
	if _spare:
		_spare = false
		_tell(find(Effect.SAVER), "un'azione in più")
	_acted.clear()
	_elements.clear()
	_movers.clear()
	_breacher = null
	_breach_done = false
	_dye_all()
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
	tamer_was_struck = false
	_breacher = null
	for about: Memory in _memory.values():
		about.burst = false
	_blow_ash()
	_next = null
	_antlers = null
	_called.clear()
	_openings.clear()
	_keeping = false
	_saved = duel.config.counts_actions() and duel._actions_left > 0 and find(Effect.SAVER) >= 0
	for i: int in duel._setup.fighters.size():
		if duel._acted[i] == 1 or _of(i).actions > 0:
			continue
		# Un giro fermo, e pensa a un'altra cosa.
		_of(i).fixed = null
		if has(i, Effect.KEEPER) and duel._moves.placed.any(can_keep):
			_keeping = true
			_tell(i, "le cose in campo durano")
		elif has(i, Effect.AMBUSH) and _has_cover():
			_of(i).hidden = true
			if duel._under[i] == 0:
				duel._under[i] = 1
				duel.fighter_dug.emit(i, true)
			_tell(i, "si nasconde")
		elif has(i, Effect.NO_ONE_LEFT) and not _brought_home:
			_bring_home(i)
	tell_tags()


# In riserva: vita (Fuori tiro) e tacche (Valigia pronta, Dorme in volo), ogni giro.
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
		elif passive.effect in [Effect.PACKED_BAG, Effect.SLEEPS_ON_WING] and seat.line[0] != null:
			var line: DuelLineData = seat.line[0]
			# Chi si svuota da solo a tacche piene si ferma un attimo prima.
			var most: int = line.maximum - (1 if line.full_focus > 0.0 else 0)
			if (seat.line[1] as int) < most:
				next = seat.copy()
				next.line = [line, mini((seat.line[1] as int) + passive.duel_count, most)] + seat.line.slice(2)
		if next != null:
			var seats: Array[DuelBench.Seat] = bench.seats.duplicate()
			seats[k] = next
			bench.seats = seats
			changed = true
	if changed:
		duel.bench_changed.emit(bench.seats)


## Il mostro è appena entrato dalla riserva: è sveglio, e se atterra pesante si sente.
func entered(fighter: int) -> void:
	_covers.erase(fighter + 1)
	_memory.erase(duel._setup.fighters[fighter])
	_land(fighter)
	turn_face(fighter)
	_dye(fighter)
	tell_tags()


## Il mostro è stato rialzato da un ordine: può agire subito.
func rescued(fighter: int) -> void:
	_of(fighter).last_round = -1
	_of(fighter).actions = 0
	tell_tags()


## Il mostro sta uscendo: se era lui il protetto, si torna al domatore.
func leaving(fighter: int) -> void:
	duel._wiles.leaving(fighter)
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
	if has(fighter, Effect.ENOUGH):
		return _of(fighter).fury == duel._round and _of(fighter).actions == 1
	if has(fighter, Effect.SECOND_HALF):
		return _of(fighter).encore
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
	about.encore = false
	about.last_round = duel._round
	about.woken = false
	about.hidden = false
	_acted.append(who)
	_elements.append(element)
	if choice > 0 and choice <= who.moves.size():
		_move_made(fighter, element)
	duel._wiles.action_done(fighter, choice)
	duel._quartet.action_done(fighter, choice)
	duel._bouts.action_done(fighter, choice)
	duel._kin.action_done(fighter, choice)
	_dye_all()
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


## Vero se la mossa non costa Focus: è quella su cui si è fissato (Idea fissa), o mangia uno
## stato del boss (Goloso).
func is_free(fighter: int, choice: int, data: DuelMoveData) -> bool:
	return data != null and (duel._quartet.is_free(fighter) or _is_fixed(fighter, choice) or is_warm(fighter) or meal_of(fighter, data) != 0)


## Sangue caldo: con l'All-Out carico non paga.
func is_warm(fighter: int) -> bool:
	return has(fighter, Effect.WARM_BLOOD) and duel.is_all_out_full()


func _is_fixed(fighter: int, choice: int) -> bool:
	return has(fighter, Effect.FIXATION) and _of(fighter).fixed != null and choice > 0 and choice <= duel._setup.fighters[fighter].moves.size() \
			and duel._setup.fighters[fighter].moves[choice - 1].source_file() == _of(fighter).fixed


## Perché il mostro non può usare la mossa ("" = può): pensa solo a un'altra.
func blocks(fighter: int, choice: int) -> String:
	if not has(fighter, Effect.FIXATION) or _of(fighter).fixed == null or _is_fixed(fighter, choice):
		return ""
	return "pensa solo a %s: fallo saltare un giro" % _of(fighter).fixed.display_name


## Lo stato del boss che la mossa mangerebbe (0 = niente). Prima uno che alla mossa non
## serve, e il fuoco per ultimo; mai lo stordito.
func meal_of(fighter: int, data: DuelMoveData) -> int:
	if not has(fighter, Effect.DEVOURER) or _of(fighter).ate or not data.strikes() or data.delayed:
		return 0
	var wanted: Array[int] = [data.opened_by]
	for bonus: DuelMoveBonus in data.bonuses:
		wanted.append(DuelMoves.STATE_OF.get(bonus.when, 0))
	var found: Array = DuelStates.NAMES.keys().filter(func(state: int) -> bool: return state != DuelStates.STUNNED and duel._states.has(state))
	for picky: Array in [wanted + [TypeData.ElementState.BURN], wanted, []]:
		for state: int in found:
			if not picky.has(state):
				return state
	return 0


## Il mostro ha scelto la mossa choice; gifted = non costa Focus grazie a lui.
func move_chosen(fighter: int, choice: int, gifted: bool) -> void:
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	var about: Memory = _of(fighter)
	if gifted and duel._quartet.is_free(fighter):
		duel._quartet.ate_lunch(fighter)
	elif gifted and _is_fixed(fighter, choice):
		_tell(fighter, "gratis")
	elif gifted and is_warm(fighter):
		_tell(fighter, "gratis")
	elif gifted:
		about.meal = meal_of(fighter, duel._moves.version_of(move))
		about.ate = true
	if has(fighter, Effect.FIXATION):
		about.fixed = move.source_file()


## La mossa è finita: Goloso manda giù lo stato.
func swallow(fighter: int) -> void:
	var about: Memory = _of(fighter)
	var state: int = about.meal
	about.meal = 0
	if state == 0 or duel.is_over():
		return
	duel._states.consume(state)
	duel._emit_states()
	_tell(fighter, "si è mangiato: %s" % DuelStates.NAMES[state])


## Il mostro ha speso l'ultima tacca.
func emptied(fighter: int) -> void:
	if duel._stats._player_turn:
		_of(fighter).emptied = true


## Ultimo colpo: la voce della mossa che parte da sola adesso (0 = nessuna).
func last_shot(fighter: int) -> int:
	if duel.is_over() or not has(fighter, Effect.LAST_RING) or not _of(fighter).emptied or _of(fighter).shot:
		return 0
	var choice: int = _gift_of(fighter)
	if choice > 0:
		_of(fighter).shot = true
		_tell(fighter, "ancora un colpo")
	return choice


# Dove tiene la mossa che la passiva regala (0 = non ce l'ha più).
func _gift_of(fighter: int) -> int:
	var moves: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	for k: int in moves.size():
		if moves[k].source_file() == of(fighter).move:
			return k + 1
	return 0


## Risparmiatore: l'azione avanzata il giro prima (0 o 1).
func saved_action() -> int:
	_spare = _saved and find(Effect.SAVER) >= 0
	_saved = false
	return 1 if _spare else 0


## È scattata una reazione: la prima volta nel duello, Curioso ridà l'azione.
func reacted(reaction: ReactionData) -> void:
	if _reactions_seen.has(reaction):
		return
	_reactions_seen.append(reaction)
	var curious: int = find(Effect.CURIOUS)
	if curious < 0 or not duel._stats._player_turn or not duel.config.counts_actions() or _curious_round == duel._round or duel._action_back:
		return
	_curious_round = duel._round
	duel.return_action()
	_tell(curious, "%s è nuova: torna un'azione" % reaction.display_name)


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
	_carry_around(fighter)
	_gnaw(fighter)


## Testardo: la mossa di element del mostro sta per prendere il boss. Dalla seconda in poi il boss
## non resiste più a quell'elemento.
func will_strip(fighter: int, element: TypeData) -> bool:
	return has(fighter, Effect.HARD_HEADED) and _of(fighter).blows > 0 and element != null and not stripped.has(element) and duel._matchup(element) < 0


func hits_again(fighter: int, element: TypeData) -> void:
	if will_strip(fighter, element):
		stripped.append(element)
		_tell(fighter, "il boss non resiste più: %s" % element.display_name)


## Una mossa del mostro ha preso il boss: dalla prossima Testardo vale.
func blow_counted(fighter: int) -> void:
	_of(fighter).blows += 1


## Sull'incudine: una mossa a tacche piene ha preso il boss.
func hammered(fighter: int, element: TypeData) -> void:
	if can_hammer(fighter, element) and not duel.is_over():
		_of(fighter).hammered = true
		_tell(fighter, "lo avvicina alla caduta")
		duel._add_stagger()


func can_hammer(fighter: int, element: TypeData) -> bool:
	var line: DuelLineData = duel._lines.line(fighter)
	return has(fighter, Effect.ANVIL) and line != null and element == line.spending_element and not _of(fighter).hammered and not duel._down \
			and (duel._states.has(TypeData.ElementState.SLOW) or duel._states.has(DuelStates.STUNNED) or duel._moves.is_hooked())


## Stesso tubo: la mossa di fighter riempie anche i compagni che ce l'hanno.
func shared(fighter: int, move: TechniqueData) -> void:
	for i: int in duel._setup.fighters.size():
		var line: DuelLineData = duel._lines.line(i)
		if i != fighter and has(i, Effect.SAME_PIPE) and line != null and line.feeding_element == move.type and duel._lines.value(i) < duel._lines.maximum(i):
			duel._lines.gain(i, of(i).duel_count)
			_tell(i, "+%s" % line.counted(of(i).duel_count))


# Puntiglio: tanti colpi nello stesso giro lasciano il boss logorato.
func _wear_out(fighter: int, count: int) -> void:
	if not has(fighter, Effect.STUBBORN) or not duel.config.preparations:
		return
	var about: Memory = _of(fighter)
	about.hits += count
	if about.worn or about.hits < of(fighter).duel_count:
		return
	about.worn = true
	_open(fighter)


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
	duel._bouts.rose()


## Il mostro ha spinto il boss: coi rovi cresciuti di un compagno resta impigliato.
func pushed(fighter: int) -> void:
	duel._wiles.pushed(fighter)
	for i: int in duel._setup.fighters.size():
		if i == fighter or not has(i, Effect.DEEP_ROOTS) or duel._lines.value(i) < of(i).duel_count or duel._moves.next_cut >= of(i).duel_amount:
			continue
		duel._moves.next_cut = of(i).duel_amount
		duel._moves.emit_waiting()
		_tell(i, "impigliato: attacco −%d%%" % roundi(of(i).duel_amount * 100.0))
	# Attrazione: chi è a zavorra piena lo tira a sé, e il boss resta spiazzato.
	for i: int in duel._setup.fighters.size():
		if i == fighter or not has(i, Effect.ATTRACTION) or duel.is_fighter_down(i) or duel._lines.value(i) < of(i).duel_count or not duel.config.preparations \
				or _openings.any(func(opening: Opening) -> bool: return opening.author == duel._setup.fighters[i] and opening.data == of(i).duel_opening):
			continue
		_open(i)


## La passiva di fighter lo tiene già aperto in questo giro.
func leaves_open(fighter: int) -> bool:
	return _openings.any(func(opening: Opening) -> bool: return opening.author == duel._setup.fighters[fighter] and opening.data == of(fighter).duel_opening)


## In questo attacco un colpo del boss è arrivato sul mostro.
func was_struck(fighter: int) -> bool:
	return _of(fighter).struck


# Il boss resta nello stato comune della passiva di fighter fino a fine giro.
func _open(fighter: int) -> void:
	var opening: Opening = Opening.new()
	opening.author = duel._setup.fighters[fighter]
	opening.data = of(fighter).duel_opening
	_openings.append(opening)
	duel._moves._tell_preparations()
	_tell(fighter, "il boss è %s" % opening.data.display_name)


# --- Lo scorpione ---

## Attaccaticcio: la prima mossa del giro porta al boss una trappola che c'era già (before = le
## cose in campo prima della mossa).
func sprang(fighter: int, before: Array[DuelMoves.Placed]) -> void:
	var trap: DuelMoves.Placed = _trap_for(fighter, before)
	_of(fighter).sprang = true
	if trap == null:
		return
	_tell(fighter, "gliela porta lui: %s" % trap.move.display_name)
	duel._moves.spring_now(trap)
	duel._moves.emit_waiting()


func _trap_for(fighter: int, before: Array[DuelMoves.Placed]) -> DuelMoves.Placed:
	if not has(fighter, Effect.STICKY) or _of(fighter).sprang:
		return null
	for trap: DuelMoves.Placed in duel._moves.every_trap():
		if before.has(trap):
			return trap
	return null


## Duro a cadere: vero se la zavorra gli salverebbe la pelle.
func is_tough(fighter: int) -> bool:
	return has(fighter, Effect.TOUGH) and duel._lines.value(fighter) >= of(fighter).duel_count


## Con quanta vita resta in piedi.
func scrap_life(fighter: int) -> float:
	return maxf(roundf(duel._max_life[fighter] * of(fighter).multiplier), 1.0)


func shed(fighter: int) -> void:
	duel._lines.spend(fighter)
	_tell(fighter, "si rompe la corazza")


# --- Il pipistrello ---

## Merce avariata: il Graffio parte. La scheggia ricorda gli stati di adesso, anche quelli che il
## colpo consuma.
func base_starts(fighter: int) -> void:
	if has(fighter, Effect.SPOILED) and duel._lines.value(fighter) < duel._lines.maximum(fighter):
		_remember(fighter)


func _remember(fighter: int) -> void:
	for state: int in SPILLED:
		var count: int = duel._moves.states.count(state)
		if count > 0:
			_of(fighter).stolen[state] = maxi(_of(fighter).stolen.get(state, 0), count)


## Una scheggia in più ricorda gli stati di adesso; finite, non ricorda niente.
func shard_taken(fighter: int) -> void:
	if not has(fighter, Effect.SPOILED):
		return
	var memory: Memory = _of(fighter)
	var now: int = duel._lines.value(fighter)
	if now > memory.shards:
		_remember(fighter)
	elif now == 0:
		memory.stolen.clear()
	memory.shards = now


## "gli ridà: bruciatura, carico": quello che le schegge ricordano e il boss adesso non ha.
func spilling(fighter: int, data: DuelMoveData, spent: int) -> String:
	if spent <= 0 or not _is_drop(fighter, data) or not has(fighter, Effect.SPOILED):
		return ""
	var names: PackedStringArray = PackedStringArray()
	for state: int in _of(fighter).stolen:
		if _of(fighter).stolen[state] > duel._moves.states.count(state):
			names.append(DuelStates.NAMES[state])
	return "gli ridà: %s" % ", ".join(names) if not names.is_empty() else ""


func spill(fighter: int, data: DuelMoveData, launch: DuelMoves.Launch) -> void:
	if spilling(fighter, data, launch.spent).is_empty():
		return
	_tell(fighter, spilling(fighter, data, launch.spent))
	for state: int in _of(fighter).stolen:
		var missing: int = _of(fighter).stolen[state] - duel._moves.states.count(state)
		if missing > 0:
			duel._moves.states.apply(state, missing, false, 0, 0.0, launch.affinity)


## Preda grossa: col boss a terra la picchiata vale come con tante schegge, e non le spende.
func is_big_game(fighter: int, data: DuelMoveData) -> bool:
	return has(fighter, Effect.BIG_GAME) and duel._down and _is_drop(fighter, data)


func _is_drop(fighter: int, data: DuelMoveData) -> bool:
	return duel._setup.fighters[fighter].moves.any(func(move: TechniqueData) -> bool: return move.duel == data and move.prey_damage > 0.0)


## Salta su!: il compagno messo peggio, finché chi lo tiene in volo non ha agito (-1 = nessuno).
func in_flight() -> int:
	for i: int in duel._setup.fighters.size():
		if not has(i, Effect.HOP_ON) or duel._acted[i] == 1 or not duel._targetable(i):
			continue
		var worst: int = -1
		for mate: int in duel._setup.fighters.size():
			if mate != i and duel._targetable(mate) and (worst < 0 or duel._life[mate] / duel._max_life[mate] < duel._life[worst] / duel._max_life[worst]):
				worst = mate
		return worst
	return -1


# --- L'axolotl ---

## Trapianto: staccato un ciuffo (Spare Gill), la prossima mossa di un compagno lascia il suo stato.
func detached(fighter: int, choice: int) -> void:
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	if move.graft_seconds <= 0.0 or not has(fighter, Effect.GRAFT):
		return
	var tuft: DuelMoveEffect = DuelMoveEffect.new()
	tuft.kind = DuelMoveEffect.Kind.PASS_STATE
	tuft.tick_state = move.type.element_state
	duel._moves.graft = duel._moves._place(tuft, fighter, choice)
	_tell(fighter, "un ciuffo a chi lo segue")


## Compagnone: chi altri riceve quello che giver dà a target (-1 = nessuno): il compagno messo
## peggio. lives = la vita da guardare (vuota = quella di adesso).
func shares_help(target: int, giver: int, kind: DuelMoveEffect.Kind = DuelMoveEffect.Kind.HEAL, lives: PackedFloat32Array = duel._life) -> int:
	if target <= 0 or giver < 0 or giver == target - 1 or not has(target - 1, Effect.GOOD_MATE) or not duel._targetable(target - 1):
		return -1
	var worst: int = -1
	for mate: int in duel._setup.fighters.size():
		if mate == target - 1 or not duel._targetable(mate) or (mate == giver and kind in [DuelMoveEffect.Kind.CHEER, DuelMoveEffect.Kind.HONE, DuelMoveEffect.Kind.TAUNT]):
			continue
		if worst < 0 or lives[mate] / duel._max_life[mate] < lives[worst] / duel._max_life[worst]:
			worst = mate
	if worst < 0 or kind == DuelMoveEffect.Kind.TAUNT:
		return -1
	return worst + 1


func tell_shared(target: int, mate: int) -> void:
	_tell(target - 1, "anche a %s" % _name(mate - 1))


## Come nuovo: dopo Gill Tide i compagni non riposano più.
func renewed(fighter: int) -> void:
	if not has(fighter, Effect.LIKE_NEW):
		return
	for mate: int in duel._setup.fighters.size():
		if mate != fighter:
			duel.clear_rest_of(mate)
	_tell(fighter, "nessuno riposa")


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
	return has(fighter, Effect.GLUTTON) and duel._attack != null and duel.chart.matchup(duel._attack.type, duel._setup.fighters[fighter].elements()) < 0


# --- Il lombrico ---

## Sente tremare: il boss ha preso count tacche di Squilibrio, o è caduto (falls = anelli tutti accesi).
func trembled(count: int, falls: bool = false) -> void:
	for i: int in duel._setup.fighters.size():
		if not has(i, Effect.FEELS_TREMORS) or duel._lines.is_full(i):
			continue
		duel._lines.gain(i, duel._lines.maximum(i) if falls else count)
		_tell(i, "si accendono tutti" if falls else "la terra trema")


## Mal comune: chi dividerebbe adesso col mostro un colpo di damage che lo manda a terra (-1 = nessuno).
## left = quanta vita ha ognuno, per la previsione (0 = domatore, i+1; vuoto = quella di adesso).
func sharer_of(fighter: int, damage: float, left: Dictionary[int, float] = {}) -> int:
	var life: float = left.get(fighter + 1, duel._life[fighter])
	if damage < life or life <= 0.0:
		return -1
	for i: int in duel._setup.fighters.size():
		if i != fighter and has(i, Effect.SHARED_PAIN) and not _of(i).shared and (left.get(i + 1, duel._life[i]) as float) > 1.0 and damage - roundf(damage * of(i).bonus) < life:
			return i
	return -1


## Quanto resta del colpo al mostro: l'altra metà la prende chi la divide con lui.
func shared_pain(fighter: int, damage: int, stands: bool) -> int:
	var sharer: int = -1 if stands or duel.is_fighter_down(fighter) else sharer_of(fighter, damage)
	if sharer < 0:
		return damage
	var half: int = roundi(damage * of(sharer).bonus)
	_of(sharer).shared = true
	_tell(sharer, "metà la prende lui")
	duel._troupe.wounded(minf(half, duel._life[sharer] - 1.0))
	duel.pay_fighter_life(sharer, half)
	return damage - half


## Straordinari: può intervenire una seconda volta in questo turno del boss.
func helps_twice(fighter: int) -> bool:
	return has(fighter, Effect.OVERTIME) and duel._help.done.count(fighter) == 1


## L'ha fatto: al giro dopo riposa.
func helped_twice(fighter: int) -> void:
	_of(fighter).overtime = duel._round + 1
	_tell(fighter, "al prossimo giro riposa")


func is_worn_out(fighter: int) -> bool:
	return fighter >= 0 and fighter < duel._setup.fighters.size() and _of(fighter).overtime == duel._round


# --- Il coniglio ---

## Una faccia sola: le mosse del mostro, tranne le firme, sono dell'elemento che cala con le
## tacche, o da duel_count in su di quello che cresce. Senza la passiva sono com'erano.
func turn_face(fighter: int) -> void:
	var who: DuelFighter = duel._setup.fighters[fighter]
	var line: DuelLineData = duel._lines.line(fighter)
	var on: bool = has(fighter, Effect.ONE_FACE) and line != null
	for k: int in who.moves.size():
		var move: TechniqueData = who.moves[k]
		if move == null or move.move_kind == TechniqueData.MoveKind.SIGNATURE:
			continue
		var element: TypeData = move.source_file().element_in(who.monster, duel.fighter_stage(fighter))
		if on:
			element = line.rising_element if duel._lines.value(fighter) >= of(fighter).duel_count else line.falling_element
		if move.type == element or not on and who.passive == null:
			continue
		var turned: TechniqueData = move.duplicate() as TechniqueData
		turned.origin = move.source_file()
		turned.type = element
		who.moves[k] = turned


## Anch'io: chi rifà la mossa choice che fighter ha appena usato, e la sua voce ([] = nessuno).
func mimic(fighter: int, choice: int) -> PackedInt32Array:
	var moves: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	if duel.is_over() or choice <= 0 or choice > moves.size():
		return []
	for i: int in duel._setup.fighters.size():
		var common: CommonMovesData = duel._setup.fighters[i].monster.common_moves
		if i == fighter or not has(i, Effect.ME_TOO) or _of(i).mimicked or common == null or not common.has(moves[choice - 1]):
			continue
		var own: Array[TechniqueData] = duel._setup.fighters[i].moves
		for k: int in own.size():
			if own[k].source_file() == moves[choice - 1].source_file():
				_of(i).mimicked = true
				_tell(i, "anch'io!")
				return [i, k + 1]
	return []


## Contagioso: il mostro ha lasciato questo stato al boss.
func left_by(fighter: int, state: int) -> void:
	duel._quartet.left_by(fighter, state)
	duel._troupe.left_by(fighter, state)
	duel._duet.left_by(fighter, state)
	if has(fighter, Effect.CONTAGIOUS) and duel._states.has(state):
		_infected[state] = duel._setup.fighters[fighter]
	else:
		_infected.erase(state)


# --- Il leone ---

## Basta un soffio: la mossa di fighter è d'Aria o spinge il boss, e i semi di un compagno
## germogliano subito.
func fanned(fighter: int, move: TechniqueData, data: DuelMoveData) -> void:
	for item: DuelMoves.Placed in duel._moves.seeds():
		var who: int = duel._setup.fighters.find(item.author)
		if who < 0 or who == fighter or not has(who, Effect.ONE_BREATH):
			continue
		var line: DuelLineData = duel._lines.line(who)
		var airy: bool = line != null and move.type == line.sowing_element and (data.strikes() or data.leaves_mark or data.effect_of(DuelMoveEffect.Kind.STATE) != null)
		if not airy and data.push <= 0 and data.effect_of(DuelMoveEffect.Kind.SHOVE) == null:
			continue
		_tell(who, "i semi germogliano")
		duel._moves.sprout(item)
		if duel.is_over():
			return


## Entrata di scena: la voce che il mostro appena entrato fa gratis (0 = nessuna).
func entrance(fighter: int) -> int:
	if not has(fighter, Effect.STAGE_ENTRY) or duel._setup.fighters[fighter].moves.is_empty():
		return 0
	var data: DuelMoveData = duel._moves.version_of(duel._setup.fighters[fighter].moves[0])
	return 1 if data != null else 0


## Collezionista: il terzo stato diverso avvicina il boss alla caduta, una volta finché non cade.
func _collect() -> void:
	if duel._down:
		_collected = false
		return
	var who: int = find(Effect.COLLECTOR)
	if who < 0 or _collected or duel.is_over() or duel._states.distinct() < of(who).duel_count:
		return
	_collected = true
	_tell(who, "%d stati: verso la caduta" % of(who).duel_count)
	duel._add_stagger()


## Gli stati che sono finiti lasciano il segno, se il boss non ne ha già uno.
func settle_states() -> void:
	_collect()
	for fighter: DuelFighter in _memory:
		_memory[fighter].renewed.assign(_memory[fighter].renewed.filter(func(state: int) -> bool: return duel._states.has(state)))
	for state: int in _infected.keys():
		if duel._states.has(state):
			continue
		var who: int = duel._setup.fighters.find(_infected[state])
		_infected.erase(state)
		if duel.is_over() or duel._mark != null or not has(who, Effect.CONTAGIOUS):
			continue
		for element: TypeData in duel._setup.fighters[who].elements():
			if element.element_state == state:
				duel._set_mark(element, who)
				_tell(who, "resta il segno")


# --- Il montone ---

## I mostri che il boss ha ferito con l'attacco in corso.
var _hurt: PackedInt32Array = PackedInt32Array()


func hurt_now() -> PackedInt32Array:
	return _hurt


## Una tira l'altra: vero se la mossa dà una testata per tacca.
func butts(fighter: int, move: TechniqueData) -> bool:
	return has(fighter, Effect.ONE_AFTER_ANOTHER) and move.source_file() == of(fighter).move


## Il mostro ha caricato spendendo tante tacche. Vede le stelle: il boss resta confuso.
func charged(fighter: int, move: TechniqueData, spent: int, affinity: float) -> void:
	if duel.is_over() or not has(fighter, Effect.SEES_STARS) or move.source_file() != of(fighter).move or spent < of(fighter).duel_count:
		return
	duel._states.apply(TypeData.ElementState.CONFUSED, 1, false, 0, 0.0, affinity)
	duel._emit_states()
	_tell(fighter, "il boss vede le stelle")


## Adesso basta: un compagno è andato a terra, e nel giro dopo agisce due volte. Una volta sola
## per compagno.
func mate_fell(who: int) -> void:
	for i: int in duel._setup.fighters.size():
		if i == who or not has(i, Effect.ENOUGH) or _of(i).mourned.has(duel._setup.fighters[who]):
			continue
		_of(i).mourned.append(duel._setup.fighters[who])
		_of(i).fury = duel._round + 1
		_tell(i, "adesso basta!")


func attack_begins() -> void:
	duel._wiles.attack_begins()
	_hurt = PackedInt32Array()
	_eaten = false
	_tamer_struck = false
	for i: int in duel._setup.fighters.size():
		var about: Memory = _of(i)
		about.struck = false
		about.bristled = false
		about.was_full = duel._lines.is_full(i)


## Ci penso io: chi si prende l'attacco diretto a target (il compagno stesso, se nessuno).
func steps_in(target: int, only_look: bool) -> int:
	var attack: BossAttackData = duel._rule.coming(duel._attack_cursor) if only_look else duel._attack
	if target < 0 or attack == null or DuelBlows.spread_of(duel.boss, attack) != DuelBlows.Spread.ONE:
		return target
	for i: int in duel._setup.fighters.size():
		if i == target or not has(i, Effect.COVERS) or _of(i).covered or not duel._targetable(i) or duel.chart.matchup(attack.type, duel._setup.fighters[i].elements()) >= 0:
			continue
		if not only_look:
			_of(i).covered = true
			_tell(i, "lo prende lui")
		return i
	return target


## Un colpo del boss è arrivato su target (0 = domatore, i+1 = mostro i).
func was_touched(target: int) -> void:
	if target > 0:
		_of(target - 1).struck = true
	if has(target - 1, Effect.HOT_ARMOR) and duel._lines.value(target - 1) >= of(target - 1).duel_count:
		_of(target - 1).touched = true


func tamer_struck() -> void:
	_tamer_struck = true
	tamer_was_struck = true


## L'attacco è finito, intervento compreso: chi scottava lo lascia bruciare, e chi difende il
## domatore risponde.
func attack_over() -> void:
	settle_states()
	for i: int in duel._setup.fighters.size():
		if duel.is_over():
			return
		var about: Memory = _of(i)
		if about.touched and has(i, Effect.HOT_ARMOR):
			leave_burn(i, duel._stats.affinity(i))
		about.touched = false
		if _tamer_struck and has(i, Effect.RIGHT_HAND) and not about.answered:
			about.answered = true
			_answer(i)
	_tamer_struck = false
	_group_five_after()


# Braccio destro: una scheggia, che lascia il segno se il boss non ne ha.
func _answer(fighter: int) -> void:
	var who: DuelFighter = duel._setup.fighters[fighter]
	var element: TypeData = who.monster.primary_type
	var damage: int = duel._damage(duel.config.base_attack_damage * duel._stats.base_damage(fighter) * of(fighter).duel_amount, who.power_multiplier * duel._lines.base_multiplier(fighter), element, duel._stats.reach(fighter))
	_tell(fighter, "risponde")
	duel.hurt_boss(damage, fighter)
	duel.boss_state_damage.emit(of(fighter).display_name, damage)
	if duel._mark == null:
		duel._set_mark(element, fighter)
	duel.emit_boss_hp()


## Un colpo dell'attacco è arrivato su chi lo mangia: il Focus arriva una volta sola.
func ate(fighter: int) -> void:
	if _eaten or not eats(fighter):
		return
	_eaten = true
	duel._add_focus(of(fighter).duel_amount)
	_tell(fighter, "+%d Focus" % roundi(of(fighter).duel_amount))


## Il mostro ha perso vita: se dormiva si sveglia.
func was_hurt(fighter: int) -> void:
	if not _hurt.has(fighter):
		_hurt.append(fighter)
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


# --- Il cavalluccio ---

## Un occhio di guardia: ha già agito, ma difende a forza piena lo stesso.
func guards_whole(fighter: int) -> bool:
	return has(fighter, Effect.GUARD_EYE)


## Rincaro: il suo attacco base ha preso il boss, che aveva già uno stato: lo rallenta.
func raise_stakes(fighter: int) -> void:
	if duel.is_over() or not has(fighter, Effect.RAISE_STAKES):
		return
	duel._states.apply(TypeData.ElementState.SLOW, 1, false, 0, 0.0, duel._stats.affinity(fighter))
	duel._emit_states()
	_tell(fighter, "rallentato")


## Occhi ubbidienti: vero se per questa voce si sceglie dove guarda il secondo occhio. Il posto
## di chi la lancia vuol dire il boss.
func picks_eye(fighter: int, choice: int) -> bool:
	var moves: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	return choice > 0 and choice <= moves.size() and moves[choice - 1].second_eye and has(fighter, Effect.OBEDIENT_EYES)


## Il secondo occhio: sul boss lo ferisce, su un compagno (o il domatore) lo copre dal
## prossimo colpo.
func second_eye(fighter: int, choice: int, target: int) -> void:
	if target < 0 or not picks_eye(fighter, choice):
		return
	if target == fighter + 1:
		_lone_blow(fighter, "secondo occhio", _eye_damage(fighter, choice))
		return
	var cover: DuelMoveEffect = DuelMoveEffect.new()
	cover.kind = DuelMoveEffect.Kind.GUARD
	cover.amount = 1.0 - of(fighter).duel_amount
	cover.turns = 1
	cover.one_attack = true
	duel._moves._apply(cover, fighter, choice, target)
	_tell(fighter, "copre %s" % ("il domatore" if target == 0 else _name(target - 1)))


func _eye_damage(fighter: int, choice: int) -> int:
	return duel._moves.damage_now(of(fighter).bonus, duel._moves.launch_power(fighter, choice), duel._setup.fighters[fighter].moves[choice - 1].type, false, false, 0.0, true, duel._stats.reach(fighter))


# Un colpo in più di una passiva: danno e parola, senza segno né Squilibrio.
func _lone_blow(fighter: int, title: String, damage: int) -> void:
	duel.hurt_boss(damage, fighter)
	duel.boss_state_damage.emit(title, damage)
	duel.emit_boss_hp()


# --- Il cervo ---

## Corna in regalo: la mossa ha speso spent punte, e le corna restano lì per chi viene dopo.
func antlers_fall(fighter: int, move: TechniqueData, spent: int) -> void:
	if spent <= 0 or not move.gauge_jumps or not has(fighter, Effect.GIFT_ANTLERS):
		return
	var bolts: int = spent / maxi(of(fighter).count, 1)
	if bolts <= 0:
		return
	_antlers = Antlers.new()
	_antlers.author = duel._setup.fighters[fighter]
	_antlers.bolts = bolts
	_antlers.element = move.type
	_antlers.power = duel._moves.launch_power(fighter, duel._setup.fighters[fighter].moves.find(move) + 1) * of(fighter).bonus
	_antlers.reach = duel._stats.reach(fighter)
	_tell(fighter, "le corna restano a terra")


func _antlers_damage() -> int:
	return duel._moves.damage_now(1.0, _antlers.power, _antlers.element, false, false, 0.0, true, _antlers.reach) * _antlers.bolts


# Un compagno ha ferito il boss: si mangia le corna.
func _gnaw(fighter: int) -> void:
	if _antlers == null or _antlers.author == duel._setup.fighters[fighter] or duel.is_over():
		return
	var damage: int = _antlers_damage()
	var bolts: int = _antlers.bolts
	_antlers = null
	_lone_blow(fighter, "corna ×%d" % bolts if bolts > 1 else "corna", damage)


## Capobanda: l'elemento dell'All-Out (null = nessuno).
func leads() -> TypeData:
	var who: int = find(Effect.RINGLEADER)
	return duel._setup.fighters[who].monster.primary_type if who >= 0 else null


## L'All-Out è arrivato: Capobanda lo lascia indebolito e può sbilanciarlo; Secondo tempo
## rimette in piedi chi aveva già agito.
func all_out_landed() -> void:
	var who: int = find(Effect.RINGLEADER)
	if who >= 0:
		_tell(who, "partono tutti come lui")
		duel._states.apply(leads().element_state, 1, false, 0, 0.0, duel._stats.affinity(who))
		duel._emit_states()
		if duel._matchup(leads()) > 0:
			duel._add_stagger()
	for i: int in duel._setup.fighters.size():
		if has(i, Effect.SECOND_HALF) and _of(i).actions > 0 and not duel.is_over():
			_of(i).encore = true
			_tell(i, "ha ancora voglia di correre")
	tell_tags()


## Il boss è andato a terra per mano di fighter (-1 = nessuno di loro). Fischio d'inizio: ogni
## compagno gli dà un attacco base. Nel turno del boss, dopo un intervento, arrivano subito.
func felled(fighter: int) -> void:
	if fighter < 0 or duel.is_over() or not has(fighter, Effect.KICKOFF):
		return
	_tell(fighter, "tutti addosso!")
	for i: int in duel._setup.fighters.size():
		if i == fighter or not duel._targetable(i):
			continue
		if duel._stats._player_turn:
			_called.append(duel._setup.fighters[i])
		elif not duel.is_over():
			_lone_blow(i, _name(i), duel.base_strike(i))


## Il prossimo compagno chiamato (-1 = nessuno).
func next_called() -> int:
	while not _called.is_empty():
		var slot: int = duel._setup.fighters.find(_called.pop_front())
		if slot >= 0 and duel._targetable(slot):
			return slot
	return -1


# --- Lo scoiattolo ---

## Strofina tutto: quante tacche in più prende agendo, se la squadra ha qualcosa in campo. La
## prima cosa su cui non si è ancora strofinato, colpendo, lascerà il boss carico.
func rubs(fighter: int) -> int:
	if not has(fighter, Effect.RUBS_ALL) or duel._moves.things_on_boss() <= 0:
		return 0
	for item: DuelMoves.Placed in duel._moves.placed:
		if item.rubbed == 0 and item.effect != null and _can_shock(item):
			item.rubbed = 1
			_tell(fighter, "si strofina su %s" % item.move.display_name)
			break
	return 1


static func _can_shock(item: DuelMoves.Placed) -> bool:
	return item.kind in [DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN, DuelMoveEffect.Kind.TRAP, DuelMoveEffect.Kind.HIT_TOLL, DuelMoveEffect.Kind.CREATURES]


## Grilletto facile: vero se il suo attacco base può fare una reazione.
func triggers(fighter: int) -> bool:
	return has(fighter, Effect.EASY_TRIGGER)


# --- Il clamidosauro ---

# Porta in giro: a collare aperto, ferendo il boss, i suoi stati ricominciano. Una volta per
# ognuno, finché ce l'ha.
func _carry_around(fighter: int) -> void:
	if not has(fighter, Effect.CARRIES_AROUND) or not duel._lines.holds_help(fighter):
		return
	var fresh: Array[int] = _to_renew(fighter)
	if fresh.is_empty():
		return
	_of(fighter).renewed.append_array(fresh)
	duel._states.start_over(fresh)
	duel._emit_states()
	_tell(fighter, "%s da capo" % ", ".join(fresh.map(func(state: int) -> String: return DuelStates.NAMES[state])))


func _to_renew(fighter: int) -> Array[int]:
	var out: Array[int] = []
	for state: int in DuelStates.NAMES:
		if state != DuelStates.STUNNED and state != TypeData.ElementState.CHARGED and duel._states.has(state) and not _of(fighter).renewed.has(state):
			out.append(state)
	return out


# Risveglio brusco: il boss ha saltato un attacco, e comincia il giro barcollando.
func _startle() -> void:
	var who: int = find(Effect.RUDE_AWAKENING)
	if who < 0 or not duel._lost_last_turn or duel._down or duel.is_over():
		return
	duel._states.apply(TypeData.ElementState.UNBALANCED, 1, false, 0, 0.0, duel._stats.affinity(who))
	duel._emit_states()
	_tell(who, "il boss barcolla")


func _dye_all() -> void:
	for i: int in duel._setup.fighters.size():
		_dye(i)


# Camaleonte: le sue mosse prendono l'elemento di chi ha agito subito prima in questo giro.
func _dye(fighter: int) -> void:
	var who: DuelFighter = duel._setup.fighters[fighter]
	if who.passive == null or who.passive.effect != Effect.CHAMELEON:
		return
	var borrowed: TypeData = _elements[-1] if has(fighter, Effect.CHAMELEON) and not _elements.is_empty() and _acted[-1] != who else null
	for k: int in who.moves.size():
		var move: TechniqueData = who.moves[k]
		var element: TypeData = borrowed if borrowed != null else move.source_file().element_in(who.monster, duel.fighter_stage(fighter))
		if move.type == element:
			continue
		var turned: TechniqueData = move.duplicate() as TechniqueData
		turned.origin = move.source_file()
		turned.type = element
		who.moves[k] = turned


# Quello che le passive dei quattro cambiano alla voce ("" = niente).
func _group_four_text(fighter: int, choice: int, data: DuelMoveData, hits: bool) -> String:
	var out: PackedStringArray = PackedStringArray()
	var now: bool = hits and not (data != null and data.delayed)
	if choice == 0 and has(fighter, Effect.RAISE_STAKES) and duel._states.distinct() > 0:
		out.append("lo rallenta")
	if choice == 0 and triggers(fighter):
		out.append("può fare una reazione")
	if picks_eye(fighter, choice):
		out.append("scegli il secondo occhio: %d al boss, o copri qualcuno" % _eye_damage(fighter, choice))
	if now and _antlers != null and _antlers.author != duel._setup.fighters[fighter]:
		out.append("+%d con le corna" % _antlers_damage())
	if now and has(fighter, Effect.CARRIES_AROUND) and duel._lines.holds_help(fighter) and not _to_renew(fighter).is_empty():
		out.append("gli stati ripartono")
	if has(fighter, Effect.RUBS_ALL) and duel._moves.things_on_boss() > 0 and duel._moves.launch_free(fighter, data):
		out.append("+1 %s in più" % duel._lines.line(fighter).display_name)
	if choice > 0 and choice <= duel._setup.fighters[fighter].moves.size() and has(fighter, Effect.CHAMELEON) and not _elements.is_empty() and _elements[-1] != null and _acted[-1] != duel._setup.fighters[fighter]:
		out.append("è di %s" % _elements[-1].display_name)
	return ", ".join(out)


# --- L'elefante d'argilla ---

# Il mostro fighter ha usato una mossa di element.
func _move_made(fighter: int, element: TypeData) -> void:
	for i: int in duel._setup.fighters.size():
		if i != fighter and has(i, Effect.BAKED) and not _of(i).baked and element != null and element.element_state == TypeData.ElementState.BURN:
			_of(i).baked = true
			_tell(i, "si indurisce")
	duel._lines.moved(fighter, element, duel.standing(), is_baked)
	_print(duel._setup.fighters[fighter], element)


func _print(who: DuelFighter, element: TypeData) -> void:
	if element == null or element.element_state == TypeData.ElementState.NONE:
		return
	_prints.append([who, element])
	while _prints.size() > PRINTS_KEPT:
		_prints.pop_front()


## Terracotta: finché è cotto non prende impronte, e il prossimo attacco gli fa meno.
func is_baked(fighter: int) -> bool:
	return has(fighter, Effect.BAKED) and _of(fighter).baked


func crust_share(fighter: int) -> float:
	return of(fighter).duel_amount if is_baked(fighter) else 1.0


## Gli stati che lascerebbe adesso la sua Clay Cast: quello dell'ultima mossa di un compagno (o
## dell'attacco che il boss gli ha dato), delle ultime due con Due manate.
func casts(fighter: int, effect: DuelMoveEffect) -> Array[int]:
	var out: Array[int] = []
	var most: int = 2 if has(fighter, Effect.TWO_HANDFULS) else 1
	for k: int in range(_prints.size() - 1, -1, -1):
		if _prints[k][0] == duel._setup.fighters[fighter] or _prints[k][0] == null and not has(fighter, Effect.REMEMBERS):
			continue
		var state: int = (_prints[k][1] as TypeData).element_state
		if not out.has(state):
			out.append(state)
		if out.size() >= most:
			break
	if out.is_empty():
		out.append(effect.tick_state)
	return out


## Clay Cast è partita: con Due manate costa due tacche.
func casted(fighter: int) -> void:
	if has(fighter, Effect.TWO_HANDFULS):
		duel._lines.spend(fighter, 2)


# --- Il pesce palla ---

## Il mostro fighter ha dato uno scudo a target.
func gave_cover(fighter: int, target: int) -> void:
	_covers[target] = duel._setup.fighters[fighter]


## Un colpo del boss arriva su target: Permaloso guarda se lo prende una sua protezione.
func cover_touched(target: int) -> void:
	for i: int in duel._setup.fighters.size():
		if has(i, Effect.TOUCHY) and not _of(i).bristled and _covers_now(i, target):
			_of(i).bristled = true


func _covers_now(fighter: int, target: int) -> bool:
	var who: DuelFighter = duel._setup.fighters[fighter]
	if _covers.get(target) == who and (duel.has_shield(target) or duel._help.soak[target] > 0.0):
		return true
	var plan: DuelInterventions.Plan = duel._help.plan
	if plan.fighter == fighter and plan.parts.any(func(part: DuelInterventionPart) -> bool: return part.kind in [DuelInterventionPart.Kind.CUT, DuelInterventionPart.Kind.TAKE, DuelInterventionPart.Kind.SHIELD]):
		return true
	if duel._taunt_now != null and duel._taunter == fighter and target == fighter + 1:
		return true
	if duel._moves.stepped != null and duel._moves.stepped.owner == fighter:
		return true
	return duel._moves.placed.any(func(item: DuelMoves.Placed) -> bool:
		return item.owner == fighter and (item.kind == DuelMoveEffect.Kind.BARRIER or item.kind == DuelMoveEffect.Kind.GUARD and item.count == target - 1))


## Il domatore è stato colpito in questo attacco.
func is_tamer_struck() -> bool:
	return _tamer_struck


# L'attacco è finito: quello che le passive dei quattro lasciano al boss.
func _group_five_after() -> void:
	duel._wiles.attack_over()
	for i: int in duel._setup.fighters.size():
		var about: Memory = _of(i)
		if duel.is_over():
			return
		about.is_sour = has(i, Effect.INDIGESTIBLE) and _hurt.has(i) and duel._lines.value(i) >= of(i).duel_count
		if about.bristled and has(i, Effect.TOUCHY):
			duel._states.apply(of(i).element.element_state, 1, false, 0, 0.0, duel._stats.affinity(i))
			duel._emit_states()
			_tell(i, "il boss rallenta")
		about.bristled = false
		if has(i, Effect.REMEMBERS) and duel._attack != null and (about.struck or duel._help.plan.fighter == i):
			_print(null, duel._attack.type)
			# Difendendo la prende già: non due volte.
			if duel._help.plan.fighter != i:
				duel._lines.gain(i, 1)
			_tell(i, "ricorda: %s" % duel._attack.type.display_name)
		if about.struck and is_baked(i):
			about.baked = false
			_tell(i, "la crosta si rompe")


## Le tacche dell'attacco sono arrivate. hurt = il boss ha ferito qualcuno.
func settled(hurt: bool) -> void:
	for i: int in duel._setup.fighters.size():
		if duel.is_over():
			return
		if _of(i).is_sour and not duel._states.is_waiting(DuelStates.STUNNED) and _loses_one():
			duel._lines.spend(i)
			_tell(i, "indigesto: il boss perde un attacco")
		if has(i, Effect.BURSTING) and hurt and _of(i).was_full and not _of(i).burst and duel._targetable(i):
			_of(i).burst = true
			_burst(i)
	tell_tags()


# Il boss perde l'attacco dopo: in questo turno se ne ha ancora, se no nel prossimo. Falso = è in guardia.
func _loses_one() -> bool:
	if not duel.lose_attack():
		return false
	if duel._attacks_left > 0:
		duel._attacks_left -= 1
		duel.boss_attack_skipped.emit()
	else:
		duel._lost_now = false
		duel._states.apply(DuelStates.STUNNED, 1)
		duel._emit_states()
	return true


# Fino a scoppiare: un Hot Air gratis, con tutte le tacche.
func _burst(fighter: int) -> void:
	var move: TechniqueData = of(fighter).move
	var data: DuelMoveData = duel._moves.version_of(move)
	var hits: int = maxi(duel._lines.value(fighter), 1)
	var who: DuelFighter = duel._setup.fighters[fighter]
	var each: int = duel._moves.damage_now(data.damage, who.power_multiplier * duel._lines.move_multiplier(fighter), move.type, false, false, 0.0, true, duel._stats.reach(fighter))
	duel._lines.spend(fighter)
	_tell(fighter, "scoppia!")
	duel.move_struck.emit(move)
	duel.hurt_boss(each * hits, fighter)
	duel.boss_state_damage.emit("%s ×%d" % [move.display_name, hits], each * hits)
	duel._states.apply(move.type.element_state, hits, false, 0, 0.0, duel._stats.affinity(fighter))
	duel._emit_states()
	duel.emit_boss_hp()


# --- L'upupa ---

## Tutto fa cenere: a inizio giro una tacca per ogni stato diverso; quella della bruciatura c'è già.
func gather_ash() -> void:
	for i: int in duel._setup.fighters.size():
		if has(i, Effect.ALL_ASH):
			duel._lines.gain(i, duel._states.distinct() - int(duel._states.has(TypeData.ElementState.BURN)))


# Cenere negli occhi: il giro finisce con abbastanza cenere, e il boss comincia confuso.
func _blow_ash() -> void:
	for i: int in duel._setup.fighters.size():
		if has(i, Effect.ASH_IN_EYES) and duel._lines.value(i) >= of(i).duel_count and not duel._down and not duel._states.has(TypeData.ElementState.CONFUSED):
			duel._states.apply(TypeData.ElementState.CONFUSED, 1, false, 0, 0.0, duel._stats.affinity(i))
			duel._emit_states()
			duel._lines.spend(i, 1)
			_tell(i, "cenere negli occhi")


# --- La formica corazzata ---

## Il mostro fighter ha colpito il boss: se era una debolezza, chi ha Breccia la apre per gli altri.
func found_weak(fighter: int, matchup: int) -> void:
	if matchup > 0 and has(fighter, Effect.BREACH) and not _breach_done and _breacher == null and not duel._help.is_boss_turn():
		_breacher = duel._setup.fighters[fighter]
		_tell(fighter, "breccia per chi viene dopo")


## La mossa del mostro varrebbe come su una debolezza?
func breaches(fighter: int, data: DuelMoveData) -> bool:
	return duel._bouts.is_tagged(fighter, data) or _breacher != null and data.strikes() and not data.delayed and _breacher != duel._setup.fighters[fighter]


func breach_used(fighter: int) -> void:
	if duel._bouts.tag_used(fighter):
		return
	_breacher = null
	_breach_done = true


# Nessuno resta indietro: è rimasta ferma, e rialza il primo che trova a terra.
func _bring_home(fighter: int) -> void:
	for mate: int in duel._setup.fighters.size():
		if mate != fighter and duel.is_fighter_down(mate):
			_brought_home = true
			_tell(fighter, "riporta %s" % _name(mate))
			duel.heal_target(mate + 1, of(fighter).duel_amount, true, fighter)
			return


## Uno di noi: a tacche piene il boss si morde da solo, se può perdere un attacco.
func turns_on_itself() -> bool:
	for i: int in duel._setup.fighters.size():
		if has(i, Effect.ONE_OF_US) and duel._lines.value(i) >= of(i).duel_count and duel.lose_attack():
			duel._lines.spend(i)
			_tell(i, "il boss si morde da solo")
			return true
	return false


# Quello che le passive dei quattro cambiano alla voce ("" = niente).
func _group_five_text(fighter: int, choice: int, data: DuelMoveData) -> String:
	var out: PackedStringArray = PackedStringArray()
	if choice > 0 and data != null and is_warm(fighter) and not pays(fighter) and not _is_fixed(fighter, choice):
		out.append("gratis")
	if data != null and data.effect_of(DuelMoveEffect.Kind.CAST) != null and has(fighter, Effect.TWO_HANDFULS):
		out.append("perde due tacche")
	return ", ".join(out)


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
	if is_move and not pays(fighter) and _is_fixed(fighter, choice):
		out.append("gratis")
	elif is_move and data != null and cost <= 0.0 and not is_warm(fighter) and not duel._quartet.is_free(fighter) and meal_of(fighter, data) != 0 and not pays(fighter):
		out.append("gratis, si mangia: %s" % DuelStates.NAMES[meal_of(fighter, data)])
	if is_move and has(fighter, Effect.GRAFT) and who.moves[choice - 1].graft_seconds > 0.0:
		out.append("un ciuffo anche a chi lo segue")
	if data != null and data.refills and has(fighter, Effect.LIKE_NEW):
		out.append("i compagni non riposano più")
	if data != null and has(fighter, Effect.LAST_RING) and not _of(fighter).shot and _gift_of(fighter) > 0 and _empties(fighter, data):
		out.append("poi %s gratis" % who.moves[_gift_of(fighter) - 1].display_name)
	if data != null and data.effect_of(DuelMoveEffect.Kind.KINDLE) != null and has(fighter, Effect.OMEN_PASSES) and duel._moves.is_opened(fighter, data):
		out.append("resta un presagio")
	if is_move and doubles(fighter):
		out.append("parte due volte")
	if is_move and data != null and data.strikes() and not data.delayed and will_strip(fighter, who.moves[choice - 1].type):
		out.append("il boss non resiste più")
	if is_move and data != null and data.strikes() and not data.delayed and duel._lines.is_full(fighter) and can_hammer(fighter, who.moves[choice - 1].type):
		out.append("lo avvicina alla caduta")
	if choice > 0 and _trap_for(fighter, duel._moves.placed) != null:
		out.append("fa scattare %s" % _trap_for(fighter, duel._moves.placed).move.display_name)
	var extra: String = _group_four_text(fighter, choice, data, hits)
	if not extra.is_empty():
		out.append(extra)
	var more: String = _group_five_text(fighter, choice, data if is_move else null)
	if not more.is_empty():
		out.append(more)
	var wily: String = duel._wiles.text(fighter, data if is_move else null, hits)
	if not wily.is_empty():
		out.append(wily)
	var four: String = duel._quartet.text(fighter, data if is_move else null, hits, cost)
	if not four.is_empty():
		out.append(four)
	var eighth: String = duel._bouts.text(fighter, data if is_move else null)
	if not eighth.is_empty():
		out.append(eighth)
	var ninth: String = duel._kin.text(fighter, choice, data if is_move else null)
	if not ninth.is_empty():
		out.append(ninth)
	var tenth: String = duel._troupe.text(fighter, choice, data if is_move else null)
	if not tenth.is_empty():
		out.append(tenth)
	var eleventh: String = duel._shore.text(fighter, choice, data if is_move else null)
	if not eleventh.is_empty():
		out.append(eleventh)
	var twelfth: String = duel._duet.text(fighter, choice, data if is_move else null)
	if not twelfth.is_empty():
		out.append(twelfth)
	if hits and burns(fighter) and not (data != null and data.delayed):
		out.append("lascia la bruciatura")
	if has(fighter, Effect.FORERUNNER) and is_close(who, choice):
		out.append("%s per chi lo segue" % of(fighter).duel_opening.display_name)
	if hits and duel._down and has(fighter, Effect.SCAVENGER) and not _of(fighter).fed and duel._states.distinct() > 0 and not (data != null and data.delayed):
		out.append("gli stati ripartono")
	if choice > who.moves.size() and can_carry(fighter):
		out.append("porta giù chi scegli")
	return "passiva: %s" % ", ".join(out) if not out.is_empty() else ""


# Vero se la mossa spenderebbe le ultime tacche.
func _empties(fighter: int, data: DuelMoveData) -> bool:
	var spent: int = duel._moves.notches_spent(fighter, data, duel._moves.is_opened(fighter, data))
	return spent > 0 and not data.notch_keeps and spent == duel._lines.value(fighter)


## I cartellini da mettere sulle caselle: bersaglio (0 = il domatore) -> parola.
func tell_tags() -> void:
	var out: Dictionary[int, String] = {}
	if angel() >= 0:
		out[guarded()] = "protetto"
	if in_flight() >= 0:
		out[in_flight() + 1] = "in volo"
	for i: int in duel._setup.fighters.size():
		if _is_asleep(i):
			out[i + 1] = "dorme"
		elif has(i, Effect.AMBUSH) and _of(i).hidden:
			out[i + 1] = "in agguato"
		elif is_baked(i):
			out[i + 1] = "cotto"
		elif duel._wiles.tag(i) != "":
			out[i + 1] = duel._wiles.tag(i)
		elif duel._bouts.tag(i) != "":
			out[i + 1] = duel._bouts.tag(i)
		elif duel._lines.holds_help(i):
			out[i + 1] = "collare aperto"
		elif _of(i).encore and has(i, Effect.SECOND_HALF):
			out[i + 1] = "può riagire"
		elif duel._stats._player_turn and duel._moves.will_burst_out(i):
			out[i + 1] = "sta per partire"
		elif has(i, Effect.ENOUGH) and _of(i).fury == duel._round and _of(i).actions < 2:
			out[i + 1] = "agisce due volte"
		elif has(i, Effect.STUBBORN) and _of(i).hits > 0 and not _of(i).worn and duel._stats._player_turn:
			out[i + 1] = "%d colpi su %d" % [_of(i).hits, of(i).duel_count]
		elif duel._kin.tag(i) != "":
			out[i + 1] = duel._kin.tag(i)
		elif duel._troupe.tag(i) != "":
			out[i + 1] = duel._troupe.tag(i)
		elif duel._shore.tag(i) != "":
			out[i + 1] = duel._shore.tag(i)
		elif duel._duet.tag(i) != "":
			out[i + 1] = duel._duet.tag(i)
	duel.passive_tags_changed.emit(out)


# Dorme già dal turno del boss dopo aver agito.
func _is_asleep(fighter: int) -> bool:
	return sleeps(fighter) or (has(fighter, Effect.SLEEPER) and not duel._stats._player_turn and _of(fighter).last_round == duel._round and not _of(fighter).woken)

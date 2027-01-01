class_name DuelMoves
extends RefCounted
## Le mosse con la loro versione da duello (docs/MOSSE_DUELLO.md): i conti
## (forecast), cosa succede al lancio (run) e tutto quello che resta in campo
## dopo (mosse che restano, trappole, creature, barriere, scoppi in attesa).
## È un pezzo del sistema Duello, non un sistema a parte: lo crea DuelSystem,
## che tiene turni, orologio e segnali, e ne usa le parti interne.
## Nessuna regola guarda il nome di una mossa: cosa fa sta nei dati
## (DuelMoveData, DuelMoveBonus, DuelMoveEffect).

const Kind = DuelMoveEffect.Kind
const When = DuelMoveBonus.When
## Gli effetti che crescono con l'Affinità di chi li fa.
const LIFTED: PackedInt32Array = [Kind.SHIELD, Kind.HEAL, Kind.HEAL_LATER, Kind.GUARD, Kind.BARRIER, Kind.BOOST, Kind.TAUNT, Kind.STATE, Kind.STUN, Kind.EXPOSED, Kind.SOAK, Kind.CHEER, Kind.WEAKEN, Kind.LATCH, Kind.FEED, Kind.PASS_STATE, Kind.HEAL_THINGS, Kind.DRAIN, Kind.NEXT_MATE, Kind.TAKE_CHARGES, Kind.KINDLE, Kind.STEP_IN, Kind.CAST, Kind.RALLY, Kind.MIRRORS, Kind.BONES, Kind.HEAL_ALL]
## Lo stato del boss di cui parla una condizione (solo quelli che si consumano).
const STATE_OF: Dictionary = {
	When.BURN: TypeData.ElementState.BURN,
	When.CONFUSED: TypeData.ElementState.CONFUSED,
	When.CORRUPTED: TypeData.ElementState.CORRUPTED,
	When.SLOWED: TypeData.ElementState.SLOW,
	When.CHARGED: TypeData.ElementState.CHARGED,
	When.ARMOR_BROKEN: TypeData.ElementState.ARMOR_BROKEN,
	When.WEAKENED: TypeData.ElementState.WEAKENED,
}


## Una cosa in campo lasciata da una mossa.
class Placed:
	var kind: DuelMoveEffect.Kind
	var effect: DuelMoveEffect
	var move: TechniqueData
	var owner: int = -1
	## Chi l'ha lasciata, anche se intanto è uscito (allora owner è -1), e da che posto.
	var author: DuelFighter
	var seat: int = -1
	var choice: int = 0
	var element: TypeData
	## Potenza, potenziamenti e tacche al momento del lancio.
	var power: float = 1.0
	## L'Affinità di chi l'ha lasciata: la forza degli stati che mette.
	var affinity: float = 1.0
	## Quanto sfrutta le aperture chi l'ha lasciata.
	var reach: float = 1.0
	var turns: int = 0
	var count: int = 0
	## Quante volte ha già agito.
	var ticks: int = 0
	## Trappole: danno e se ferma l'attacco (cambiano dopo lo scatto), e da che giro è armata.
	var damage: float = 0.0
	var stops: bool = false
	var armed_from: int = 0
	## Lo scudo che restituisce: quanto danno fermato vale il colpo intero, e quanto finora.
	var full: float = 0.0
	var held: float = 0.0
	## Barriere: vita che resta. Cure in ritardo: la parte di vita che ridanno.
	var life: float = 0.0
	## Strofina tutto: 1 = la prossima volta che colpisce lascia il boss carico, 2 = l'ha già fatto.
	var rubbed: int = 0
	## Protezioni: che parte del danno passa.
	var share: float = 1.0
	## Mosse in ritardo: com'era il lancio.
	var launch: Launch
	## Una mossa che torna per Risacca: ha già colpito una volta.
	var returned: bool = false
	## Quanti turni gli sono stati risparmiati (Custode).
	var kept: int = 0
	## Protezioni di un attacco solo: è arrivato.
	var struck: bool = false
	## Trappole: dopo lo scatto si riapre per il turno dopo (incastro), e quanto vale adesso.
	var reopens: bool = false
	var part: float = 1.0
	## Turni in più prima di finire, per le cose che ne durano uno (Relitti).
	var spare: int = 0
	## Semi del leone: germogliando lascia dei fiori.
	var grows: bool = false


	## Vero se per questo turno non finisce.
	func spared() -> bool:
		spare -= 1
		return spare >= 0


	## Di quanti gradi è cresciuta finora (0 = non cresce, o non ancora).
	func growth() -> int:
		return ticks if kind == Kind.LINGER and effect.step > 0.0 else 0


## Quello che una mossa si porta dal momento del lancio, anche se colpisce dopo.
class Launch:
	## Un compagno l'ha aperta, e quanti altri hanno preparato (li conta la classe).
	var opened: bool = false
	var partners: int = 0
	## Chi la lancia rientra: danno in più (0.4 = +40%).
	var returning: float = 0.0
	## Le statistiche di chi la lancia: quanto vale il lancio (apre il giro, pesante rifatta),
	## la forza di quello che lascia, quanto sfrutta le aperture, quante tacche fa.
	var times: float = 1.0
	var affinity: float = 1.0
	var reach: float = 1.0
	var notches: float = 1.0
	## Un compagno l'ha incoraggiato: danno in più (0.4 = +40%).
	var cheer: float = 0.0
	## Ogni colpo lascia la bruciatura (Lama rovente).
	var burns: bool = false
	## Un compagno gli ha affilato le armi: la resistenza del boss non conta.
	var honed: bool = false
	## Lo stato che un compagno gli ha passato (Pass the Torch; null = nessuno).
	var torch: Placed
	## Il ciuffo che un axolotl gli ha dato (Trapianto; null = nessuno).
	var graft: Placed
	## La forza che un compagno ha rubato al boss (0.3 = +30%).
	var nectar: float = 0.0
	## Un frutto di un compagno (Concedro): danno in più.
	var fruit: float = 0.0
	## Follow the Leader di un compagno: quante volte vale (1 = niente).
	var rally: float = 1.0
	## Il segno d'Acqua c'era già (Acqua vera).
	var wet: bool = false
	## Quanto fanno in più il primo colpo (hanno già agito due elementi) e l'ultimo (il boss aveva lo stato).
	var first_more: float = 0.0
	var last_more: float = 0.0
	## La vita che paga chi la lancia, e quanto fa in più per quella.
	var price: int = 0
	var life_more: float = 0.0
	## La breccia di un compagno: il colpo vale come su una debolezza.
	var breach: bool = false
	## Gli effetti che ci sono: quelli con una condizione solo se era vera al lancio.
	var met: Array[DuelMoveEffect] = []
	## Gli incastri con gli stati che il boss aveva prima, e quanto valgono le cure.
	var locks: Array[InterlockData] = []
	var heal: float = 1.0
	## Le tacche che spende; se le aveva tutte; quanto vale il danno per quelle che ha.
	var spent: int = 0
	## Contano ma restano: il boss è a terra, e vale tutto intero (Preda grossa).
	var big_game: bool = false
	var full: bool = false
	var swing: float = 1.0
	## La mossa sta colpendo: le sue parole dicono cosa fa, non cosa potrebbe.
	var landing: bool = false


## Quello che una voce farebbe adesso.
class Cast:
	var hits: int = 0
	var each: int = 0
	var damage: int = 0
	var push: int = 0
	var extra_state: int = 0
	var focus_back: float = 0.0
	var strikes: bool = false
	## La sua condizione è vera: la riga si accende.
	var closes: bool = false
	var active: Array[DuelMoveBonus] = []
	var note: String = ""
	## Il colpo, o quello che lascia, cresce coi bonus della classe.
	var gains: bool = false
	## L'elemento di ogni colpo, se non è quello della mossa (le bolle).
	var elements: Array[TypeData] = []
	## Non ferisce, ma quello che fa cresce con l'Affinità.
	var lifts: bool = false


var duel: DuelSystem
var states: DuelStates
var lines: DuelLines
# Le scariche già fatte in questo giro (ognuna è più forte di quella prima).
var _discharged: int = 0
var _discharge_round: int = -1
# Se il boss era a terra quando la mossa è partita.
var _was_down: bool = false
## Chi ha appena preso l'attacco al posto del domatore, finché dura (Bodyguard).
var stepped: Placed
var placed: Array[Placed] = []
## Le mosse in ritardo: scoppiano all'inizio del turno del giocatore.
var bursts: Array[Placed] = []
## Scoperto: chi l'ha messo, per quante mosse di altri.
var exposed_by: int = -1
var exposed_uses: int = 0
var exposed_power: float = 1.0
## Provoca: chi, quanta parte del danno prende, cura se nessun colpo va a segno.
var taunt: DuelMoveEffect
var taunt_move: TechniqueData
# La mossa in corso ha dato tacche mangiando uno stato.
var _fed: bool = false
var taunt_by: int = -1
var taunt_power: float = 1.0
## All'amo: chi l'ha agganciato, fino alla fine di questo giro (0 = no).
var hooked_by: int = -1
var hooked_until: int = 0
## Sconti: sulle mosse di tutti fino a questo giro, e sulla prossima azione.
var discount: float = 0.0
var discount_until: int = 0
var next_discount: float = 0.0
var second_wind_until: int = 0
var repeat_ready: bool = false
## Quanto vale la seconda volta: secondo l'Affinità di chi l'ha resa doppia.
var repeat_share: float = 1.0
var drop_hit: bool = false
## Chi prepara non chiude (docs/PIANO_CLASSI.md, sezione 2): come ogni mostro ha
## lasciato il boss in questo round (null = non ha preparato).
var prepared: Array[DuelOpeningData] = []
## Come l'ha lasciato chi ha difeso, nel turno del boss di prima, essendo rimasto fermo.
var guarded: Array[DuelOpeningData] = []
## Come l'ha lasciato chi in questo round è uscito per un cambio.
var prepared_gone: Array[DuelOpeningData] = []
## Il domatore prende di più (prezzo di un potenziamento), fino a questo giro.
var tamer_price: float = 0.0
var tamer_price_until: int = 0
## Incoraggia: quanto farà in più la prossima mossa che colpisce di ogni mostro.
var cheers: PackedFloat32Array = PackedFloat32Array()
## Spallata: l'ultimo giro in cui il boss è già stato spinto.
var shoved_round: int = 0
## Buca: quanto fa di meno l'attacco in corso, perché il boss ci è caduto.
var attack_cut: float = 0.0
## Quanto farà in meno il prossimo attacco (Tangle).
var next_cut: float = 0.0
## Follow the Leader: chi l'ha lanciata (null = nessuno), quanto fanno di più gli altri, fino a che giro.
var rally: Placed
var rally_until: int = 0
## Chi è attaccato al boss (Latch On), e quanto gli toglie finché ci resta.
var latched: Dictionary[int, float] = {}
## Chi alla prossima mossa che spende le sue tacche le tiene (Wing Frenzy): 1 = sì.
var keeps: PackedByteArray = PackedByteArray()
## Per quante altre mosse vale ancora chi è incoraggiato (incastro).
var _more_cheers: PackedByteArray = PackedByteArray()
## Whetstone: la prossima mossa che colpisce di chi è affilato non sente la resistenza (1 = sì).
var honed: PackedByteArray = PackedByteArray()
## Pass the Torch: lo stato che aspetta la mossa di un compagno (null = nessuno), e per quante.
var torch: Placed
## Nectar Theft: la forza che aspetta la mossa di un compagno (null = nessuna).
var nectar: Placed
## Trapianto: il ciuffo che aspetta la prossima mossa di un compagno (null = nessuno).
var graft: Placed
## I denti di leone a terra: tutti insieme sono una cosa sola.
var flowers: int = 0
## Stampede: in questa caduta l'azione è già tornata.
var action_given: bool = false


func _init(system: DuelSystem, boss_states: DuelStates, counters: DuelLines) -> void:
	duel = system
	states = boss_states
	lines = counters
	prepared.resize(system._setup.fighters.size())
	guarded.resize(system._setup.fighters.size())
	cheers.resize(system._setup.fighters.size())
	keeps.resize(system._setup.fighters.size())
	_more_cheers.resize(system._setup.fighters.size())
	honed.resize(system._setup.fighters.size())


# --- Preparazioni ---

## Il round finisce: quello che si era preparato non vale più.
func clear_preparations() -> void:
	prepared.fill(null)
	guarded.fill(null)
	prepared_gone.clear()
	_tell_preparations()


# Le voci dopo l'ultimo mostro sono di chi è uscito.
func _tell_preparations() -> void:
	var told: Array[DuelOpeningData] = prepared.duplicate()
	for i: int in guarded.size():
		if told[i] == null:
			told[i] = guarded[i]
		elif guarded[i] != null:
			told.append(guarded[i])
	told.append_array(prepared_gone)
	told.append_array(duel._passives.openings())
	told.append_array(duel._fruits.openings())
	duel.preparations_changed.emit(told)


## Chi ha difeso lascia il boss così fino alla fine del turno del giocatore.
func leave_guarded(fighter: int, opening: DuelOpeningData) -> void:
	guarded[fighter] = opening
	_tell_preparations()


## Vero se il mostro ha preparato, con una mossa o difendendo.
func has_prepared(fighter: int) -> bool:
	return prepared[fighter] != null or guarded[fighter] != null


## Vero se la mossa chiude solo grazie a un compagno.
func waits_companion(data: DuelMoveData) -> bool:
	return duel.config.preparations and data.closes_with_companion()


## Vero se un altro mostro ha già lasciato il boss come lo vuole questa mossa.
func is_opened(fighter: int, data: DuelMoveData) -> bool:
	if not waits_companion(data) or data.opening == null:
		return false
	if is_open_alone(data):
		return true
	for i: int in prepared.size():
		if i != fighter and (prepared[i] == data.opening or guarded[i] == data.opening):
			return true
	return prepared_gone.has(data.opening) or duel._quartet.eats_last(fighter, data) or duel._passives.opens_for(fighter, data) or duel._fruits.opens_for(fighter, data)


## Vero se il boss ha addosso lo stato che per questa mossa vale una preparazione.
func is_open_alone(data: DuelMoveData) -> bool:
	return data.opened_by != TypeData.ElementState.NONE and states.has(data.opened_by)


## Vero se l'effetto c'è: chi lo fa è abbastanza cresciuto, e la sua condizione è vera.
func effect_holds(effect: DuelMoveEffect, fighter: int) -> bool:
	return _reaches_stage(effect, fighter) and (effect.needs == null or count_of(effect.needs, fighter, null) >= effect.needs.at_least)


## Com'è il lancio della mossa adesso.
func launch_now(fighter: int, data: DuelMoveData) -> Launch:
	var launch: Launch = Launch.new()
	launch.opened = is_opened(fighter, data)
	launch.returning = duel._class.return_bonus(fighter)
	launch.burns = duel._passives.burns(fighter)
	var choice: int = _choice_of(fighter, data)
	launch.times = duel._stats.times(fighter, choice)
	launch.affinity = duel._stats.effect_power(fighter, choice, data.strikes())
	launch.reach = duel._stats.reach(fighter)
	launch.notches = duel._stats.notches(fighter)
	launch.cheer = cheers[fighter] if takes_boosts(data) else 0.0
	launch.honed = honed[fighter] > 0 and takes_boosts(data)
	launch.torch = torch if torch != null and data.strikes() and torch.author != duel._setup.fighters[fighter] else null
	launch.graft = graft if graft != null and data.strikes() and graft.author != duel._setup.fighters[fighter] else null
	launch.nectar = nectar.life if nectar != null and takes_boosts(data) and nectar.author != duel._setup.fighters[fighter] else 0.0
	launch.fruit = duel._fruits.move_bonus(fighter) if takes_boosts(data) else 0.0
	launch.rally = rally_bonus(fighter) if takes_boosts(data) else 1.0
	launch.breach = duel._passives.breaches(fighter, data)
	launch.wet = duel._wiles.is_wet()
	launch.first_more = duel._kin.first_more(data, launch.opened or not waits_companion(data))
	launch.last_more = duel._kin.last_more(data, launch.opened or not waits_companion(data))
	launch.price = duel._troupe.price_of(fighter, data) if not duel._stats.is_second_time() else 0
	launch.life_more = duel._troupe.price_worth(fighter, data)
	launch.met = data.effects.filter(effect_holds.bind(fighter))
	launch.spent = notches_spent(fighter, data, launch.opened)
	launch.big_game = launch.spent > 0 and duel._passives.is_big_game(fighter, data)
	launch.full = lines.is_full(fighter)
	launch.swing = lines.line(fighter).element_multiplier(_element_of(fighter, data), lines.value(fighter)) if lines.line(fighter) != null else 1.0
	if launch.opened and duel._class.partner_step() > 0.0:
		launch.partners = duel._class.extra_preparations(fighter)
	if choice > 0:
		launch.locks = duel._interlocks.of_move(fighter, duel._setup.fighters[fighter].moves[choice - 1], data)
		launch.heal = duel._interlocks.heal_times(launch.locks)
	return launch


## Chi ha lanciato Follow the Leader in questo giro (-1 = nessuno).
func rally_leader() -> int:
	return duel._setup.fighters.find(rally.author) if rally != null and states.round <= rally_until else -1


## Quante volte valgono i colpi del mostro fighter grazie a Follow the Leader di un compagno.
func rally_bonus(fighter: int) -> float:
	return 1.0 + rally.life if rally != null and states.round <= rally_until and rally.author != duel._setup.fighters[fighter] else 1.0


## Quante volte vale il colpo per la breccia: come se il boss fosse debole a quell'elemento.
func _breach_worth(launch: Launch, element: TypeData, pierces: bool) -> float:
	return maxf(duel.chart.weakness_multiplier / type_multiplier(element, pierces), 1.0) if launch.breach else 1.0


func _move_at(fighter: int, choice: int) -> TechniqueData:
	return duel._setup.fighters[fighter].moves[choice - 1]


## Quante tacche spenderebbe la mossa: una che chiude, solo se è preparata.
func notches_spent(fighter: int, data: DuelMoveData, opened: bool) -> int:
	if waits_companion(data) and not opened:
		return 0
	if data.notch_spend == 0:
		return ceili(lines.value(fighter) * (1.0 if lines.is_over(fighter) else lines.line(fighter).spending_share)) if _spends_by_element(fighter, data) else 0
	if duel._passives.is_big_game(fighter, data):
		return maxi(duel._passives.of(fighter).duel_count, lines.value(fighter))
	# Compresa quella che un compagno gli sta per passare.
	var held: int = lines.value(fighter) + (duel._troupe.handed(fighter) if duel._actor == fighter else 0)
	return held if data.notch_spend < 0 else mini(data.notch_spend, held)


# Una mossa qualunque dell'elemento che spende le tacche di chi la usa (squalo: il Metallo).
func _spends_by_element(fighter: int, data: DuelMoveData) -> bool:
	var line: DuelLineData = lines.line(fighter)
	return line != null and line.spending_element != null and data.notch_spend == 0 and data.strikes() and _element_of(fighter, data) == line.spending_element


func _element_of(fighter: int, data: DuelMoveData) -> TypeData:
	var choice: int = _choice_of(fighter, data)
	return duel._setup.fighters[fighter].moves[choice - 1].type if choice > 0 else null


# Vero se il boss non resiste più al colpo per una passiva: Testardo, Esce diverso.
func _strips(fighter: int, element: TypeData) -> bool:
	return duel._passives.will_strip(fighter, element) or duel._quartet.is_fresh(fighter)


# Quanto danno in più dà ogni tacca spesa.
func _notch_worth(fighter: int, data: DuelMoveData) -> float:
	return lines.line(fighter).spending_damage if _spends_by_element(fighter, data) else data.notch_damage


# Quanto cresce la trappola di una mossa che spende spent tacche (Corona Dash col collare aperto).
func _notch_growth(data: DuelMoveData, spent: int) -> float:
	return 1.0 + data.notch_damage * spent if data != null and not data.strikes() else 1.0


## Vero se la voce (null = attacco base) non spenderebbe tacche.
func launch_free(fighter: int, data: DuelMoveData) -> bool:
	return data == null or notches_spent(fighter, data, is_opened(fighter, data)) == 0


# Spende le tacche della mossa appena data, a meno che non le tenga.
func _spend_notches(fighter: int, data: DuelMoveData, launch: Launch) -> void:
	if launch.spent <= 0 or launch.big_game:
		return
	if keeps[fighter] > 0:
		keeps[fighter] -= 1
		return
	if data.notch_keeps:
		return
	lines.spend(fighter, launch.spent - duel._wiles.water_kept(fighter, data, launch.spent, launch.wet))
	lines.end_over(fighter)
	if lines.value(fighter) == 0:
		duel._passives.emptied(fighter)


# "spende 3 calore: +36%", o cosa spenderebbe se qualcuno la preparasse.
func _notches_text(fighter: int, data: DuelMoveData, launch: Launch) -> String:
	var line: DuelLineData = lines.line(fighter)
	if line != null and launch.swing != 1.0:
		return "%s: %s" % [line.counted(lines.value(fighter)), ClassData.percent(launch.swing - 1.0)]
	if line == null or data.notch_spend == 0 and not _spends_by_element(fighter, data):
		return "pianta un seme" if seeds_of(fighter, data, launch) > 0 else _fed_text(fighter, data)
	var waits: bool = waits_companion(data) and not launch.opened
	var number: int = notches_spent(fighter, data, true) if waits else launch.spent
	if number <= 0:
		return "" if data.notch_damage <= 0.0 else line.none_text if line.none_text != "" else "senza %s" % line.display_name
	var worth: float = _notch_worth(fighter, data)
	var text: String = "vale %s" % line.counted(number) if duel._passives.is_big_game(fighter, data) else "%s %s" % ["usa" if keeps[fighter] > 0 or data.notch_keeps else "spende", line.counted(number)]
	if worth > 0.0:
		text += ": %s" % ClassData.percent(worth * number)
	return "preparata %s" % text if waits else text


# "+2 pressione": una mossa dell'elemento che riempie le tacche di chi la usa.
func _fed_text(fighter: int, data: DuelMoveData) -> String:
	var line: DuelLineData = lines.line(fighter)
	if line == null or line.feeding_element == null or _element_of(fighter, data) != line.feeding_element:
		return ""
	var more: int = mini(line.gain_of(duel._setup.fighters[fighter].moves[_choice_of(fighter, data) - 1]), lines.maximum(fighter) - lines.value(fighter))
	return "+%s" % line.counted(more) if more > 0 else ""


## Una mossa che toglie una parte fissa della vita non guadagna da chi la rinforza.
func takes_boosts(data: DuelMoveData) -> bool:
	return data.strikes() and data.boss_life_share <= 0.0


# La voce di questa mossa per il mostro.
func _choice_of(fighter: int, data: DuelMoveData) -> int:
	var moves: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	for k: int in moves.size():
		if version_of(moves[k]) == data:
			return k + 1
	return 0


## Le mosse dei compagni che questa aprirebbe adesso: di chi può ancora agire
## dopo, che non riposano e non sono già aperte. Per ogni nome, il Focus che
## costerebbe dopo questa mossa (il Focus che c'è non conta). already = quelle
## già aperte, che una classe rinforza.
func opens(fighter: int, data: DuelMoveData, already: bool = false) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	if not duel.config.preparations or data.role != DuelMoveData.Role.PREPARE or data.opening == null or not duel.has_actions(2):
		return out
	for i: int in duel._setup.fighters.size():
		if i == fighter or not duel._can_act(i):
			continue
		var moves: Array[TechniqueData] = duel._setup.fighters[i].moves
		for k: int in moves.size():
			var other: DuelMoveData = version_of(moves[k])
			if other != null and waits_companion(other) and (already or other.opening == data.opening) and is_opened(i, other) == already and not duel.is_resting(i, k + 1):
				var title: String = moves[k].display_name
				out[title] = minf(out.get(title, INF), duel.cost_with(i, other, _discount_after(fighter, data)))
	return out


# Lo sconto che trova chi agisce dopo questa mossa.
func _discount_after(fighter: int, data: DuelMoveData) -> float:
	var lasting: float = discount if discount_until >= states.round else 0.0
	var next: float = 0.0
	for effect: DuelMoveEffect in data.effects:
		if effect_holds(effect, fighter):
			if effect.kind == Kind.DISCOUNT:
				lasting = effect.amount
			elif effect.kind == Kind.NEXT_DISCOUNT:
				next = effect.amount
	return lasting + next + duel._reactions.discount() + duel._kin.leaves_wind(fighter)


# "apre Flèche", "apre Flèche e Railshot", "apre Flèche e altre 2" ("" = niente).
# Nomina quelle che si potranno pagare; se nessuna, dice quanto Focus mancherà.
# Se non ne apre, con lo Stratega dice quali già aperte rinforza.
func _opens_text(fighter: int, data: DuelMoveData, focus_left: float) -> String:
	var costs: Dictionary[String, float] = opens(fighter, data)
	var verb: String = "apre"
	if costs.is_empty() and duel._class.partner_step() > 0.0 and not has_prepared(fighter):
		costs = opens(fighter, data, true)
		verb = "rinforza"
	if costs.is_empty():
		return ""
	var names: Array = costs.keys().filter(func(title: String) -> bool: return costs[title] <= focus_left)
	var short: int = 0
	if names.is_empty():
		names = costs.keys()
		short = ceili((costs.values().min() as float) - focus_left)
	var text: String = "%s %s" % [verb, names[0]]
	if names.size() > 1:
		text += " e %s" % (names[1] if names.size() == 2 else "altre %d" % (names.size() - 1))
	if short > 0:
		text += ", ma poi %s Focus" % ("manca 1" if short == 1 else "mancano %d" % short)
	return text


# Vero se in questo giro un compagno può ancora agire prima di fighter.
func _can_be_helped(fighter: int) -> bool:
	if not duel.has_actions(2):
		return false
	for i: int in duel._setup.fighters.size():
		if i != fighter and duel._can_act(i):
			return true
	return false


# Vero se prima di fighter un altro compagno può ancora preparare (con le azioni
# che restano, e una mossa che non riposa).
func _can_grow(fighter: int) -> bool:
	if not duel.has_actions(2):
		return false
	for i: int in duel._setup.fighters.size():
		if i == fighter or prepared[i] != null or not duel._can_act(i):
			continue
		var moves: Array[TechniqueData] = duel._setup.fighters[i].moves
		for k: int in moves.size():
			var other: DuelMoveData = version_of(moves[k])
			if other != null and other.role == DuelMoveData.Role.PREPARE and other.opening != null and not duel.is_resting(i, k + 1):
				return true
	return false


# Una chiusura che aspetta un compagno: il bonus uguale per tutte al posto delle
# sue condizioni, che dicono solo cosa consuma. Non preparata non consuma niente
# (Davide, 2026-12-25).
func _forecast_opened(cast: Cast, data: DuelMoveData, fighter: int, element: TypeData, launch: Launch, parts: PackedStringArray) -> void:
	var opened: bool = launch.opened
	var step: float = duel._class.partner_step()
	var bonus_now: float = duel.config.closing_bonus * launch.reach + step * launch.partners
	var gain: String = ClassData.percent(bonus_now)
	cast.closes = opened
	# Chi ha già preparato in un altro modo conterà, quando arriva la giusta.
	if not opened:
		gain = ClassData.percent(duel.config.closing_bonus * launch.reach + step * duel._class.preparations(fighter))
	if opened:
		var how: String = DuelStates.NAMES[data.opened_by] if is_open_alone(data) else data.opening.display_name
		var text: String = "%s: è %s" % [gain, how] if launch.partners == 0 else "%s: %d preparazioni" % [gain, launch.partners + 1]
		if step > 0.0 and not launch.landing and data.boss_life_share <= 0.0 and _can_grow(fighter):
			text += ", %s se prepara un altro" % ClassData.percent(bonus_now + step)
		parts.append(text)
	elif data.opening != null and not _can_be_helped(fighter):
		parts.append("nessun compagno può più lasciarlo %s" % data.opening.display_name)
	elif data.opening != null:
		parts.append("%s se un compagno lo lascia %s" % [gain, data.opening.display_name])
	if not opened and data.opened_by != TypeData.ElementState.NONE:
		parts.append("%s se è %s" % [gain, DuelStates.NAMES[data.opened_by]])
	for bonus: DuelMoveBonus in data.bonuses:
		if bonus.always:
			continue
		var number: int = count_of(bonus, fighter, element)
		if bonus.only_tells():
			parts.append(bonus.text_on.format({"n": number}) if number >= bonus.at_least else bonus.text_off)
		elif opened and bonus.consumes and number >= bonus.at_least:
			cast.active.append(bonus)
			parts.append(_spending_text(bonus, fighter, number, element))


func _spending_text(bonus: DuelMoveBonus, fighter: int, number: int, element: TypeData) -> String:
	match bonus.when:
		When.LINE:
			return "%s %s%s" % ["usa" if keeps[fighter] > 0 else "spende", lines.line(fighter).counted(number), ", senza spenderlo" if keeps[fighter] > 0 else ""]
		When.HOOKED:
			return "lo sgancia"
	if bonus.gain_each and not bonus.text_on.is_empty():
		return bonus.text_on.format({"n": number * bonus.line_gain})
	var state: int = _state_of(bonus, element.element_state if element != null else 0)
	var text: String = "consuma: %s" % (DuelStates.NAMES[state] if state != 0 else "quello che ha contato")
	if bonus.line_gain > 0 and lines.line(fighter) != null:
		text += ", +%d %s" % [bonus.line_gain, lines.line(fighter).display_name]
	return text


# Lo stato di cui parla una condizione, quando si consuma (own = quello della mossa).
static func _state_of(bonus: DuelMoveBonus, own: int) -> int:
	return own if bonus.when == When.OWN_STATE else STATE_OF.get(bonus.when, 0)


# --- Conti ---

## La versione da duello della mossa, o null (allora vale la famiglia).
func version_of(move: TechniqueData) -> DuelMoveData:
	if move == null or not duel.config.move_versions:
		return null
	return move.duel if move.duel != null else move.source_file().duel


## Quanto conta adesso la condizione di un bonus.
func count_of(bonus: DuelMoveBonus, fighter: int, element: TypeData) -> int:
	var number: int = 0
	match bonus.when:
		When.BURN:
			number = states.count(TypeData.ElementState.BURN)
		When.SLOWED:
			number = states.count(TypeData.ElementState.SLOW)
		When.UNBALANCED:
			number = states.count(TypeData.ElementState.UNBALANCED)
		When.WEAKENED:
			number = states.count(TypeData.ElementState.WEAKENED)
		When.CONFUSED:
			number = states.count(TypeData.ElementState.CONFUSED)
		When.CHARGED:
			number = states.count(TypeData.ElementState.CHARGED)
		When.ARMOR_BROKEN:
			number = states.count(TypeData.ElementState.ARMOR_BROKEN)
		When.CORRUPTED:
			number = states.count(TypeData.ElementState.CORRUPTED)
		When.CONFUSED_OR_STUNNED:
			number = maxi(states.count(TypeData.ElementState.CONFUSED), states.count(DuelStates.STUNNED))
		When.OWN_STATE:
			number = states.count(element.element_state) if element != null else 0
		When.DISTINCT_STATES:
			number = states.distinct()
		When.THINGS:
			number = things_on_boss()
		When.BURN_OR_LINGER:
			number = states.count(TypeData.ElementState.BURN) + _of_kind(Kind.LINGER).size() + duel._lingers.size()
		When.STAGGER:
			number = duel._stagger
		When.BOSS_DOWN:
			number = 1 if duel._down else 0
		When.BOSS_LOW:
			number = 1 if duel._boss_hp < duel._boss_max_hp * bonus.share else 0
		When.LIFE_HIGH:
			number = 1 if duel.fighter_life(fighter) > duel.fighter_max_life(fighter) * bonus.share else 0
		When.FIRST_ACTION:
			number = 1 if duel.is_first_action() else 0
		When.LAST_ACTION:
			number = 1 if duel.is_last_action(fighter) else 0
		When.PARRIED:
			number = duel._parries
		When.LIFE_LOST:
			number = roundi(duel.life_lost_total())
		When.LINE:
			number = lines.value(fighter)
		When.HOOKED:
			number = 1 if is_hooked() else 0
		When.LINE_MISSING:
			number = lines.missing(fighter)
	return mini(number, bonus.maximum) if bonus.maximum > 0 else number


## Cosa farebbe adesso la mossa move (voce choice) del mostro fighter. launch =
## com'era il lancio, se è già partita.
func forecast(fighter: int, choice: int, data: DuelMoveData, launch: Launch = launch_now(fighter, data)) -> Cast:
	var cast: Cast = Cast.new()
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	var element: TypeData = duel._orders.element_of(move, data)
	var base: float = data.damage
	var multiplier: float = 1.0
	var life_share: float = data.boss_life_share
	var parts: PackedStringArray = PackedStringArray()
	cast.strikes = data.strikes()
	cast.hits = data.hits
	if data.chain:
		cast.hits = clampi(states.distinct(), duel.config.chain_min_hits, duel.config.chain_max_hits)
	cast.push = data.push
	var own_conditions: Array[DuelMoveBonus] = data.bonuses
	if waits_companion(data):
		if data.closing_damage > 0.0:
			base = data.closing_damage
		if launch.opened:
			multiplier += duel.config.closing_bonus * launch.reach + duel._class.partner_step() * launch.partners
		_forecast_opened(cast, data, fighter, element, launch, parts)
		own_conditions = data.bonuses.filter(func(bonus: DuelMoveBonus) -> bool: return bonus.always)
	var before: int = parts.size()
	for bonus: DuelMoveBonus in own_conditions:
		var number: int = count_of(bonus, fighter, element)
		if number < bonus.at_least:
			if not bonus.text_off.is_empty():
				parts.append(bonus.text_off)
			continue
		cast.active.append(bonus)
		base += bonus.per_count * number
		multiplier *= 1.0 + bonus.multiply
		cast.hits += bonus.hits_per_count * number + bonus.extra_hits
		cast.push += bonus.extra_push
		cast.extra_state += bonus.extra_state
		cast.focus_back += bonus.focus_back
		life_share += bonus.extra_life_share
		if data.role == DuelMoveData.Role.CLOSE and bonus.closes_from > 0 and number >= bonus.closes_from:
			cast.closes = true
		if bonus.when == When.LINE and bonus.consumes and keeps[fighter] > 0:
			parts.append(_spending_text(bonus, fighter, number, element))
		elif not bonus.text_on.is_empty():
			parts.append(bonus.text_on.format({"n": number}))
	if data.notch_hits:
		cast.hits = data.hits + floori(float(launch.spent) / data.notch_every) if data.notch_adds else maxi(launch.spent, 1)
	elif data.missing_hits:
		# Burnout: una scossa per ogni tacca che gli manca; senza preparazione una sola.
		cast.hits = clampi(lines.missing(fighter), 1, maxi(duel.config.hits_max, 1)) if launch.opened or not waits_companion(data) else 1
		if cast.hits > 1:
			parts.append("gli manca %s: %d scosse" % [lines.line(fighter).counted(cast.hits), cast.hits])
	elif launch.spent > 1 and duel._passives.butts(fighter, _move_at(fighter, choice)):
		# Una tira l'altra: una testata per tacca, ognuna più leggera.
		cast.hits = launch.spent
		multiplier *= duel._passives.of(fighter).duel_amount
	if data.flower_hits:
		# Un dente di leone solo, se nessuno l'ha preparata: gli altri aspettano.
		cast.hits = maxi(flowers, 1) if launch.opened else 1
		parts.append("%s %s" % ["mordono in" if launch.opened and flowers > 1 else "morde", str(flowers) if launch.opened and flowers > 1 else "uno solo"])
	multiplier *= (1.0 + _notch_worth(fighter, data) * launch.spent) * launch.swing
	multiplier *= 1.0 + launch.life_more
	if launch.price > 0:
		parts.append("paga %d vita%s" % [launch.price, ": %s" % ClassData.percent(launch.life_more) if launch.life_more > 0.0 else ""])
	var banks: float = duel._bouts.bank_times(fighter, _move_at(fighter, choice))
	if banks > 1.0:
		multiplier *= banks
		parts.append("di sponda: ogni sasso colpisce ancora, al %d%%" % roundi((banks - 1.0) * 100.0))
	var notches_text: String = _notches_text(fighter, data, launch)
	if not notches_text.is_empty():
		parts.append(notches_text)
	if data.notch_focus > 0.0 and launch.spent > 0:
		cast.focus_back += data.notch_focus * launch.spent
		parts.append("+%d Focus" % roundi(minf(data.notch_focus * launch.spent, maxf(duel.full_cost(data) - 1.0, 0.0))))
	var returned: String = duel._passives.spilling(fighter, data, launch.spent)
	if not returned.is_empty():
		parts.append(returned)
	# Una mossa ridà sempre meno Focus di quello che costa.
	cast.focus_back = minf(cast.focus_back, maxf(duel.full_cost(data) - 1.0, 0.0))
	# Dopo le condizioni, che possono ridare Focus.
	var opens_text: String = _opens_text(fighter, data, duel.purse() - duel._choice_cost(duel._setup.fighters[fighter], choice) + cast.focus_back)
	if not opens_text.is_empty():
		parts.insert(before, opens_text)
	if data.boss_life_share > 0.0:
		cast.hits = 1
		cast.each = roundi(duel._boss_max_hp * life_share * duel._relics.share() * launch.times * duel._reactions.passes())
	elif cast.strikes:
		cast.hits = clampi(cast.hits, 1, maxi(duel.config.hits_max, 1))
		var pierces: bool = data.pierces or launch.honed or _strips(fighter, element)
		var power: float = power_of(fighter, choice) * (1.0 + launch.returning) * (1.0 + launch.cheer) * (1.0 + launch.nectar) * (1.0 + launch.fruit) * launch.rally * launch.times
		var ordered: float = duel._orders.bonus_for(fighter, data) + duel._relics.bonus_for(data)
		var blow: Callable = func(kind: TypeData, times: float) -> int:
			return damage_now(base * multiplier * times * duel._relics.share(), power * _breach_worth(launch, kind, pierces), kind, pierces, _uses_exposed(fighter, data), ordered, true, launch.reach)
		cast.each = blow.call(element, 1.0)
		cast.damage = cast.each * cast.hits
		cast.elements = duel._bouts.hit_elements(fighter, data, launch)
		if not cast.elements.is_empty():
			cast.damage = 0
			for kind: TypeData in cast.elements:
				cast.damage += blow.call(kind, 1.0) as int
		elif data.later_missing > 0.0 and (launch.opened or not waits_companion(data)):
			var later: float = data.later_missing * lines.missing(fighter)
			cast.damage = cast.each + blow.call(element, 1.0 + later) as int * (cast.hits - 1)
			if later > 0.0:
				parts.append("il secondo %s" % ClassData.percent(later))
		elif launch.first_more + launch.last_more > 0.0:
			if cast.hits == 1:
				cast.damage = blow.call(element, 1.0 + launch.first_more + launch.last_more)
			else:
				cast.damage = blow.call(element, 1.0 + launch.first_more) as int + cast.each * (cast.hits - 2) + blow.call(element, 1.0 + launch.last_more) as int
			if launch.first_more > 0.0:
				parts.append("due elementi hanno già agito: il primo %s" % ClassData.percent(launch.first_more))
			if launch.last_more > 0.0:
				parts.append("il boss è %s: l'ultimo %s" % [DuelStates.NAMES[data.last_state], ClassData.percent(launch.last_more)])
		cast.each = roundi(float(cast.damage) / cast.hits)
	else:
		cast.hits = 0
	if data.boss_life_share > 0.0 or not cast.strikes:
		cast.damage = cast.each * cast.hits
	cast.gains = cast.strikes and data.boss_life_share <= 0.0 or data.effects.any(func(effect: DuelMoveEffect) -> bool: return effect.damage > 0.0 and _reaches_stage(effect, fighter))
	cast.lifts = not cast.gains and (data.boss_life_share > 0.0 or data.effects.any(func(effect: DuelMoveEffect) -> bool: return LIFTED.has(effect.kind) and _reaches_stage(effect, fighter)))
	if cast.strikes and duel._reactions.passes() <= 0.0:
		parts.insert(0, "è fermo: non lo ferisce niente")
	if launch.cheer > 0.0:
		parts.append("incoraggiato: %s" % ClassData.percent(launch.cheer))
	if launch.nectar > 0.0:
		parts.append("%s: %s" % [nectar.move.display_name if nectar != null else "forza rubata", ClassData.percent(launch.nectar)])
	if launch.rally > 1.0:
		parts.append("%s: %s" % [rally.move.display_name if rally != null else "tutti addosso", ClassData.percent(launch.rally - 1.0)])
	if launch.breach and cast.strikes:
		parts.append("breccia: come su una debolezza")
	if cast.strikes and not data.delayed:
		parts.append_array(duel._wiles.extras(fighter, element))
		parts.append_array(duel._bouts.extras(fighter, element))
		parts.append_array(duel._kin.extras(fighter))
		parts.append_array(duel._troupe.extras(fighter))
		parts.append_array(duel._shore.extras(data))
	if launch.honed:
		parts.append("affilato: la resistenza non conta")
	if launch.torch != null:
		parts.append("%s: anche %s" % [launch.torch.move.display_name, DuelStates.NAMES[launch.torch.effect.tick_state]])
	if launch.graft != null:
		parts.append("ciuffo: anche %s" % DuelStates.NAMES[launch.graft.effect.tick_state])
	for lock: InterlockData in launch.locks:
		parts.append(duel._interlocks.text_of(lock, fighter, data))
	var own_note: String = _format_note(data, fighter, choice, move.type, launch.affinity, launch.heal)
	if not own_note.is_empty():
		parts.append(own_note)
	var alone: bool = not _has_partner(fighter)
	var warned: bool = false
	for effect: DuelMoveEffect in data.effects:
		if effect.needs != null and _reaches_stage(effect, fighter) and not launch.met.has(effect):
			if not effect.needs.text_off.is_empty():
				parts.append(effect.needs.text_off)
			continue
		if effect.note.is_empty() or not _reaches_stage(effect, fighter):
			continue
		if effect.kind == Kind.TRAP and cast.strikes and _traps_full() and _own_trap(fighter, effect) == null:
			parts.append("già %d trappole in campo" % traps_armed())
			continue
		if effect.kind == Kind.EXPOSED and alone:
			if not warned:
				parts.append("scoperto inutile: nessun altro in piedi")
			warned = true
			continue
		parts.append(effect.note.format(_effect_values(data, fighter, choice, launch.affinity, launch.heal)))
	if cast.hits > 1 and not data.delayed:
		parts.insert(0, "%d colpi" % cast.hits)
	if cast.closes:
		parts.insert(0, "CHIUDE!")
	cast.note = " · ".join(parts)
	if cast.closes:
		cast.note = cast.note.replace("CHIUDE! · ", "CHIUDE! ")
	return cast


# I numeri di quello che la mossa lascia: arriva quando il boss, se adesso è a
# terra, si è rialzato (solo il primo colpo di chi resta può trovarcelo ancora).
func _format_note(data: DuelMoveData, fighter: int, choice: int, element: TypeData, affinity: float, heal: float) -> String:
	var values: Dictionary = _effect_values(data, fighter, choice, affinity, heal)
	var burn: int = states.count(TypeData.ElementState.BURN)
	values["burn"] = burn
	values["burn2"] = mini(burn + _state_amount(data, 0), maxi(duel.config.burn_state_max_stacks, 1))
	var keys: PackedStringArray = PackedStringArray(["a", "b"])
	for effect: DuelMoveEffect in data.effects:
		if effect.damage > 0.0 and not keys.is_empty() and _reaches_stage(effect, fighter):
			values[keys[0]] = damage_now(effect.damage, launch_power(fighter, choice), element, false, false, 0.0, false)
			keys.remove_at(0)
	var text: String = data.guard_note if duel.on_guard() and not data.guard_note.is_empty() else data.note
	return text.format(values)


# I numeri che crescono con l'Affinità, per le note: {heal} e {later} (cure adesso e dopo),
# {wall} (barriera), {boost} (squadra), {guard} (danno tolto a chi è protetto), {exposed}, {weak} (danno che
# fa il boss), {burning} (strati di bruciatura), {turns} e {lasts} (turni di una protezione e di uno stato, con le tacche che spende), {back} (quello che uno scudo restituisce al massimo), {feed}, {armor}, {corrupt}, {times} (quanto dura uno sbilanciato o un confuso).
func _effect_values(data: DuelMoveData, fighter: int, choice: int, affinity: float, heal: float = 1.0) -> Dictionary:
	var longest: float = duel.config.wide_stats.affinity_time_max if duel.config.wide_stats != null else 1.0
	var out: Dictionary = {
		"exposed": roundi(duel.config.exposed_bonus * affinity * 100.0),
		"weak": roundi((1.0 - DuelStats.firm(1.0 - (data.state_strength if data.state_strength > 0.0 else duel.config.weakened_multiplier), affinity)) * 100.0),
		"armor": roundi((data.state_strength if data.state_strength > 0.0 else duel.config.armor_broken_multiplier - 1.0) * affinity * 100.0),
		"corrupt": roundi((duel.config.corrupted_taken_multiplier - 1.0) * affinity * 100.0),
		"times": DuelStats.lasting(data.state_amount, affinity, longest),
		"burning": _state_amount(data, 0),
		"robbed": states.distinct(),
		"acted": duel._shore.acted_mates(fighter),
	}
	var spent: int = notches_spent(fighter, data, is_opened(fighter, data))
	for effect: DuelMoveEffect in data.effects:
		if not _reaches_stage(effect, fighter):
			continue
		match effect.kind:
			Kind.REGAIN:
				out["regain"] = DuelStates.NAMES.get(duel._troupe.last_lost(), "niente")
			Kind.HEAL:
				out["heal"] = roundi(minf(heal_share(effect, fighter, spent) * affinity * heal, 1.0) * 100.0)
			Kind.HEAL_ALL:
				out["heal"] = roundi(minf(effect.amount * affinity * heal, 1.0) * 100.0)
			Kind.RALLY:
				out["rally"] = roundi(effect.amount * affinity * 100.0)
			Kind.CAST:
				out["cast"] = " e ".join(duel._passives.casts(fighter, effect).map(func(left: int) -> String: return DuelStates.NAMES[left]))
			Kind.HEAL_LATER:
				out["later"] = roundi(minf(effect.amount * affinity * heal, 1.0) * 100.0)
			Kind.BARRIER:
				out["wall"] = roundi(effect.amount * affinity)
			Kind.BOOST:
				out["boost"] = roundi(effect.amount * affinity * 100.0)
			Kind.SOAK:
				out["soak"] = roundi(minf(effect.amount * affinity, duel.config.soak_max_share) * 100.0)
				out["back"] = damage_now(effect.damage, launch_power(fighter, choice), duel._setup.fighters[fighter].moves[choice - 1].type, false, false, 0.0, true, duel._stats.reach(fighter))
			Kind.FEED:
				out["feed"] = roundi(minf(effect.amount * affinity * heal, 1.0) * 100.0)
			Kind.HEAL_THINGS:
				out["things"] = roundi(things_share(effect, affinity) * heal * 100.0)
			Kind.DRAIN:
				out["drain"] = roundi(minf(effect.amount * affinity * heal, 1.0) * 100.0)
			Kind.CHEER:
				out["cheer"] = roundi(effect.amount * affinity * 100.0)
			Kind.TRAP:
				out["cut"] = roundi(DuelStats.firm(effect.weakens, affinity) * 100.0)
				out["sting"] = damage_now(effect.damage * _notch_growth(data, spent), launch_power(fighter, choice), duel._setup.fighters[fighter].moves[choice - 1].type, false, false, 0.0, true, duel._stats.reach(fighter))
			Kind.TAKE_CHARGES:
				out["heal"] = roundi(charges_share(effect, affinity * heal) * 100.0)
				out["charges"] = states.count(TypeData.ElementState.CHARGED)
			Kind.NEXT_MATE:
				out["nectar"] = roundi(effect.amount * affinity * 100.0)
			Kind.WEAKEN, Kind.LATCH:
				out["cut"] = roundi(DuelStats.firm(effect.amount, affinity) * 100.0)
				out["weaken"] = out["cut"]
			Kind.RETURN:
				out["again"] = damage_now(effect.damage, launch_power(fighter, choice), duel._setup.fighters[fighter].moves[choice - 1].type, false, false, 0.0, false)
			Kind.MIRRORS:
				out["mirror"] = roundi(effect.amount * affinity * 100.0)
			Kind.KINDLE:
				out["layers"] = kindled(fighter, data)
				out["omens"] = lines.value(fighter)
			Kind.REPEAT:
				out["second"] = roundi(duel._stats.second_share(fighter) * 100.0)
			Kind.STATE:
				var left: int = effect.tick_state if effect.tick_state != TypeData.ElementState.NONE else duel._setup.fighters[fighter].moves[choice - 1].type.element_state if choice > 0 else TypeData.ElementState.NONE
				# Quelli che durano a giri non si allungano con l'Affinità: prendono i turni del boss.
				out["lasts"] = 2 + effect.per_notch * spent if DuelStates.lasts_rounds(left) else DuelStats.lasting(effect.tick_amount + effect.per_notch * spent, affinity, longest)
			Kind.GUARD, Kind.TAUNT, Kind.STEP_IN, Kind.BONES:
				out["turns"] = effect.turns + effect.per_notch * spent
				out["guard"] = roundi(DuelStats.firm(1.0 - effect.amount, affinity) * 100.0)
	return out


## Quanti strati di bruciatura accenderebbe adesso una mossa che brucia le tacche: tutte se
## un compagno l'ha preparata, se no uno.
func kindled(fighter: int, data: DuelMoveData) -> int:
	return maxi(lines.value(fighter), 1) if is_opened(fighter, data) or not waits_companion(data) else 1


# Le tacche di chi la lancia diventano fuoco (Doomlight). Aperta le spende, e il fuoco è più
# forte di quanto vale una chiusura; contro chi è debole conta come un colpo.
func _kindle(fighter: int, choice: int, launch: Launch, power: float) -> void:
	var opened: bool = launch.opened or not duel.config.preparations
	var layers: int = lines.value(fighter) if opened else 1
	var element: TypeData = duel._setup.fighters[fighter].moves[choice - 1].type
	if opened:
		if keeps[fighter] > 0:
			keeps[fighter] -= 1
		else:
			lines.spend(fighter)
			lines.gain(fighter, duel._passives.omens_left(fighter, layers))
	if launch.opened:
		power *= 1.0 + duel.config.closing_bonus * launch.reach + duel._class.partner_step() * launch.partners
	states.apply(TypeData.ElementState.BURN, maxi(layers, 1), false, 0, 0.0, power)
	if _deep(launch, TypeData.ElementState.BURN):
		states.deepen(TypeData.ElementState.BURN)
	duel._emit_states()
	if duel._matchup(element) > 0:
		_stagger(1, 0, false, launch.notches)


## La forza dei colpi che la mossa lascia, com'è adesso.
func launch_power(fighter: int, choice: int) -> float:
	return power_of(fighter, choice) * (1.0 + duel._class.return_bonus(fighter)) * duel._stats.times(fighter, choice)


## Il danno sul boss com'è adesso: debolezza (e resistenza, se non trapassa)
## e bonus aperti sommati; a parte, quello che dà la classe col boss a terra.
## ordered = quello che dà l'ordine del domatore; downed = conta il boss a terra; reach =
## quanto sfrutta le aperture chi colpisce (la sua Portata).
func damage_now(base: float, power: float, element: TypeData, pierces: bool = false, exposed: bool = false, ordered: float = 0.0, downed: bool = true, reach: float = 1.0) -> int:
	return roundi(base * power * type_multiplier(element, pierces) * (1.0 + open_bonus(exposed, true, downed, ordered) + reach_bonus(reach)) * (duel._class.downed_multiplier() if downed else 1.0) * duel._reactions.passes())


func type_multiplier(element: TypeData, pierces: bool = false) -> float:
	var score: int = duel._matchup(element)
	if score > 0:
		return duel.chart.weakness_multiplier
	return duel.chart.resistance_multiplier if score < 0 and not pierces else 1.0


# Il colpo di qualcosa che resta in campo, coi numeri di chi l'ha lasciata.
func _damage_of(item: Placed, base: float, pierces: bool = false) -> int:
	return damage_now(base, item.power, item.element, pierces, false, 0.0, true, item.reach)


## Quello che chi ha tanta Portata prende in più dalle aperture: boss a terra, armatura
## rotta, corrotto. Si aggiunge oltre il tetto dei bonus aperti.
func reach_bonus(reach: float) -> float:
	if reach <= 1.0:
		return 0.0
	var openings: float = duel._downed_multiplier() - 1.0 + _state_bonus()
	return (reach - 1.0) * minf(openings, duel.config.open_bonus_cap)


# Armatura rotta e corrotto.
func _state_bonus() -> float:
	var bonus: float = states.armor_bonus if states.has(TypeData.ElementState.ARMOR_BROKEN) else 0.0
	if states.has(TypeData.ElementState.CORRUPTED):
		bonus += (duel.config.corrupted_taken_multiplier - 1.0) * states.power_of(TypeData.ElementState.CORRUPTED)
	return bonus


## I bonus aperti a tutti: si sommano, fino al tetto. exposed = conta anche lo
## scoperto; team = conta anche la squadra potenziata (no per bruciatura e scariche);
## downed = conta il boss a terra (l'All-Out ha il suo); more = da aggiungere.
func open_bonus(exposed: bool = false, team: bool = true, downed: bool = true, more: float = 0.0) -> float:
	var bonus: float = more + _state_bonus()
	bonus += duel._vulnerable_multiplier() - 1.0
	if downed:
		bonus += duel._downed_multiplier() - 1.0
	if team:
		bonus += duel._boost_multiplier() - 1.0 + duel._relics.squad_bonus()
	if exposed:
		bonus += duel.config.exposed_bonus * exposed_power
	return minf(bonus, duel.config.open_bonus_cap) if duel.config.move_versions else bonus


## Potenza, potenziamenti presi in partita e tacche della linea.
func power_of(fighter: int, choice: int) -> float:
	var data: DuelFighter = duel._setup.fighters[fighter]
	return data.power_multiplier * duel._move_factor(data, choice) * lines.move_multiplier(fighter) * duel._help.turn_multiplier(fighter)


## Vero se lo scoperto vale per le mosse di questo mostro.
func exposes(fighter: int) -> bool:
	return exposed_uses > 0 and exposed_by != fighter


# Vero se questa mossa si prende lo scoperto. No quelle che tolgono una parte
# fissa della vita (non ci guadagnano) e gli scoppi in ritardo (partono da soli:
# lo scoperto lo spende chi gioca).
func _uses_exposed(fighter: int, data: DuelMoveData) -> bool:
	return exposes(fighter) and data.boss_life_share <= 0.0 and not data.delayed


# Vero se c'è un altro mostro in piedi, che può sfruttare lo scoperto.
func _has_partner(fighter: int) -> bool:
	for i: int in duel._setup.fighters.size():
		if i != fighter and not duel.is_fighter_down(i):
			return true
	return false


func is_hooked() -> bool:
	return hooked_until >= states.round


## Le cose che restano sul boss: mosse che restano, trappole armate, gruppi di
## creature, e i rovi (tutti insieme valgono uno).
func things_on_boss() -> int:
	var total: int = duel._lingers.size()
	for item: Placed in placed:
		if item.kind == Kind.LINGER or item.kind == Kind.TRAP or item.kind == Kind.HIT_TOLL or item.kind == Kind.CREATURES or item.kind == Kind.FLOOD or item.kind == Kind.MIRRORS:
			total += 1
	return total + int(flowers > 0) + duel._bouts.cacti.size() + _line_ticks().size() + duel._reactions.things.size()


## Quante cose diverse ha la squadra in campo: due uguali valgono una.
func distinct_things() -> int:
	var seen: Dictionary[String, bool] = {}
	for item: Placed in placed:
		if item.kind in [Kind.LINGER, Kind.TRAP, Kind.HIT_TOLL, Kind.CREATURES, Kind.BARRIER, Kind.FLOOD, Kind.MIRRORS]:
			seen[item.move.display_name] = true
	return seen.size() + int(flowers > 0) + int(not duel._bouts.cacti.is_empty()) + _line_ticks().size() + duel._reactions.things.size()


## Quanta vita ridà adesso Taproot.
func things_share(effect: DuelMoveEffect, affinity: float) -> float:
	return minf(effect.amount * mini(distinct_things(), effect.maximum) * affinity, 1.0)


## Quanta vita ridà adesso Jump Start, con le cariche che toglie al boss.
func charges_share(effect: DuelMoveEffect, power: float) -> float:
	return minf((effect.amount + effect.step * states.count(TypeData.ElementState.CHARGED)) * power, 1.0)


## Vero se la mossa del mostro adesso non sente la resistenza del boss.
func pierces_now(fighter: int, data: DuelMoveData) -> bool:
	return data.pierces or (honed[fighter] > 0 and takes_boosts(data)) or data.strikes() and _strips(fighter, _element_of(fighter, data))


## Le trappole armate in campo.
func traps_armed() -> int:
	return _of_kind(Kind.TRAP).size() + _of_kind(Kind.HIT_TOLL).size()


func _traps_full() -> bool:
	return duel.config.traps_max > 0 and traps_armed() >= duel.config.traps_max


func _sets_trap(data: DuelMoveData) -> bool:
	return data.effect_of(Kind.TRAP) != null or data.effect_of(Kind.HIT_TOLL) != null


## Quanto si pagano di meno le mosse adesso.
func discount_now() -> float:
	return (discount if discount_until >= states.round else 0.0) + next_discount + duel._reactions.discount() + duel._kin.tailwind(duel._actor)


## Perché la mossa sarebbe sprecata adesso (vuoto = non lo è).
func wasted_reason(fighter: int, data: DuelMoveData) -> String:
	if data.notch_needs > lines.value(fighter) and lines.line(fighter) != null:
		return "serve %s" % lines.line(fighter).counted(data.notch_needs)
	if data.needs_target():
		# Una mossa che colpisce serve anche senza nessuno da aiutare.
		if data.strikes() or has_target(data):
			return ""
		if data.effect_of(Kind.TAUNT) != null:
			return "nessun compagno in piedi"
		if data.effect_of(Kind.HEAL) != null or data.effect_of(Kind.TAKE_CHARGES) != null:
			# La cura può servire anche dopo, ma adesso non c'è nessuno da curare.
			return "nessuno da curare"
		if data.effect_of(Kind.CHEER) != null:
			return "nessun compagno da incoraggiare"
		return "scudi già attivi" if data.effect_of(Kind.SHIELD) != null or data.effect_of(Kind.SOAK) != null else "tutti già protetti"
	if data.flower_hits and flowers == 0:
		return "nessun dente di leone"
	if data.effect_of(Kind.STEP_IN) != null and _of_kind(Kind.STEP_IN).any(func(item: Placed) -> bool: return item.owner == fighter):
		return "è già davanti al domatore"
	if data.effect_of(Kind.REWIND) != null and duel.life_lost_total() <= 0.0:
		return "nessuna vita da riprendere"
	if data.effect_of(Kind.REPEAT) != null and repeat_ready:
		return "la prossima mossa è già doppia"
	if data.state_doubles and not data.strikes() and not states.has(TypeData.ElementState.BURN):
		return "il boss non brucia"
	if not data.strikes() and _sets_trap(data) and _traps_full() and _own_trap(fighter, data.effect_of(Kind.TRAP)) == null:
		return "già %d trappole in campo" % traps_armed()
	if data.effect_of(Kind.KINDLE) != null and lines.value(fighter) == 0:
		var own: DuelLineData = lines.line(fighter)
		return "nessun %s" % (own.display_name if own != null else "segno")
	# Una mossa che serve solo a riempire la meccanica, già piena.
	if not data.strikes() and data.is_own_only() and (data.effects.is_empty() or keeps[fighter] > 0) and lines.is_full(fighter):
		return "%s già al massimo" % lines.line(fighter).display_name
	return ""


## Vero se scudo, cura o protezione servono a qualcuno.
func has_target(data: DuelMoveData) -> bool:
	for target: int in duel._setup.fighters.size() + 1:
		if target_usable(data, target):
			return true
	return false


## Se scudo, cura o protezione servono sul bersaglio (0 = domatore, i+1 = mostro i). Di una
## mossa che ne fa due basta che ne serva una.
func target_usable(data: DuelMoveData, target: int) -> bool:
	var i: int = target - 1
	if i >= duel._life.size():
		return false
	var down: bool = i >= 0 and duel.is_fighter_down(i)
	# Gill Tide serve anche solo a farsi ricrescere le branchie.
	if data.refills and not down and lines.missing(duel._actor) > 0:
		return true
	return data.effects.any(func(effect: DuelMoveEffect) -> bool: return _serves_target(effect, i, down))


func _serves_target(effect: DuelMoveEffect, i: int, down: bool) -> bool:
	match effect.kind:
		Kind.HEAL, Kind.TAKE_CHARGES:
			var hurt: bool = duel._tamer_hp < duel._tamer_max_hp if i < 0 else duel._life[i] < duel._max_life[i]
			if down:
				return effect.revives
			return hurt or _shields_full(i + 1, effect) or (effect.kind == Kind.TAKE_CHARGES and i >= 0 and _wakes(effect) and duel.is_tired(i))
		Kind.SHIELD:
			return not duel._shield if i < 0 else not down and duel._fighter_shield[i] == 0
		Kind.GUARD, Kind.BONES:
			return not down and guard_share(i) >= 1.0
		Kind.SOAK:
			return not down and duel._help.takes_soak(i + 1, effect.amount)
		Kind.CHEER:
			return i >= 0 and i != duel._actor and not down and cheers[i] <= 0.0
		Kind.HONE:
			return i >= 0 and i != duel._actor and not down and honed[i] == 0
		Kind.TAUNT:
			return effect.on_mate and i >= 0 and i != duel._actor and duel._targetable(i) and taunt_by != i
	return false


# Vero se le cariche del boss bastano a far smettere di riposare chi si cura.
func _wakes(effect: DuelMoveEffect) -> bool:
	return effect.count > 0 and states.count(TypeData.ElementState.CHARGED) >= effect.count


# Vero se la cura su chi è già pieno diventa uno scudo più grande di quello che ha.
func _shields_full(target: int, effect: DuelMoveEffect) -> bool:
	return duel._passives.wastes_nothing(duel._actor) and duel._help.takes_soak(target, effect.amount * duel._stats.affinity(duel._actor))


# --- Lancio ---

## Lancia la mossa choice del mostro fighter. target: per scudi, cure e
## protezioni (0 = domatore, i+1 = mostro i), altrimenti -1.
func run(fighter: int, choice: int, target: int) -> void:
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	var data: DuelMoveData = version_of(move)
	_was_down = duel._down
	# Un colpo in più, regalato da una passiva, non cambia come l'aveva già lasciato.
	if duel.config.preparations and data.role == DuelMoveData.Role.PREPARE and data.opening != null and not (duel._passives.is_extra and prepared[fighter] != null):
		prepared[fighter] = data.opening
		_tell_preparations()
	var launch: Launch = launch_now(fighter, data)
	duel._interlocks.start(launch.locks)
	if launch.price > 0:
		duel.pay_fighter_life(fighter, launch.price)
	var before: Array[Placed] = placed.duplicate()
	if launch.cheer > 0.0:
		_spend_cheer(fighter)
	if launch.fruit > 0.0:
		duel._fruits.spend_promise(fighter)
	if launch.honed:
		_spend_hone(fighter)
	if launch.torch != null and not duel._stats.is_second_time():
		torch.count -= 1
		if torch.count <= 0:
			torch = null
	if launch.graft != null and not duel._stats.is_second_time():
		graft = null
	if launch.nectar > 0.0 and not duel._stats.is_second_time():
		nectar.count -= 1
		if nectar.count <= 0:
			nectar = null
	if data.delayed:
		var burst: Placed = _place(null, fighter, choice)
		burst.move = move
		burst.launch = launch
		bursts.append(burst)
		duel.support_resolved.emit(fighter, choice, DuelConfig.Family.LINGER)
	elif data.strikes():
		strike(fighter, choice, data, launch)
	else:
		_announce_close(fighter, choice, forecast(fighter, choice, data))
		duel.support_resolved.emit(fighter, choice, _support_family(data))
		if data.leaves_mark:
			# Con "Stesso elemento" non scatta la reazione.
			duel._reactions.casting(fighter, choice, launch, false)
			duel._mark_or_react(duel._orders.element_of(move, data), not duel._orders.changes_element(data), 1, fighter)
			duel._reactions.move_over(launch.affinity)
			duel.emit_boss_hp()
	if duel.is_over():
		return
	_grow_lingers(move.type)
	for effect: DuelMoveEffect in data.effects:
		if launch.met.has(effect):
			# Compagnone: lo riceve anche il compagno messo peggio.
			var mate: int = duel._passives.shares_help(target, fighter, effect.kind) if effect.needs_target() else -1
			_apply(effect, fighter, choice, target, launch)
			if mate >= 0:
				duel._passives.tell_shared(target, mate)
				_apply(effect, fighter, choice, mate, launch)
			if duel.is_over():
				return
	if data.notch_focus > 0.0 and launch.spent > 0 and not data.strikes() and not duel._stats.is_second_time():
		duel._add_focus(minf(data.notch_focus * launch.spent, maxf(duel.full_cost(data) - 1.0, 0.0)))
	duel._passives.second_eye(fighter, choice, target)
	if duel.is_over():
		return
	duel._passives.antlers_fall(fighter, move, launch.spent)
	duel._passives.spill(fighter, data, launch)
	duel._passives.detached(fighter, choice)
	_spend_notches(fighter, data, launch)
	duel._passives.charged(fighter, move, launch.spent, launch.affinity)
	if data.flower_hits and launch.opened:
		_set_flowers(0)
	if data.full_heal > 0.0 and launch.full:
		duel.heal_target(0, data.full_heal * launch.heal, false, fighter)
	_sow(fighter, choice, data, launch)
	duel._passives.fanned(fighter, move, data)
	if not duel.is_over():
		duel._passives.sprang(fighter, before)
	if duel.is_over():
		return
	duel._interlocks.keep_things(launch.locks, before)
	duel._shore.floated(before)
	duel._interlocks.fan_fire(launch.locks)
	duel._passives.swallow(fighter)
	var gained: int = lines.line(fighter).gain_of(move) if lines.line(fighter) != null else 0
	# Chomp che ha mangiato lo stato: le tacche le prende e basta.
	lines.gain(fighter, maxi(gained, 0) if _fed else gained)
	_fed = false
	if data.refills:
		lines.gain(fighter, lines.missing(fighter))
		duel._passives.renewed(fighter)
	duel._passives.shared(fighter, move)
	emit_waiting()


# La mossa pianta i semi del leone: uno, spendendo una tacca, o quelli che ha già speso.
func _sow(fighter: int, choice: int, data: DuelMoveData, launch: Launch) -> void:
	var number: int = seeds_of(fighter, data, launch)
	if number <= 0:
		return
	if not data.plants_seeds:
		lines.spend(fighter, 1)
	var line: DuelLineData = lines.line(fighter)
	for item: Placed in _of_kind(Kind.RETURN):
		if item.grows and item.author == duel._setup.fighters[fighter]:
			item.count += number
			return
	var seed_: Placed = _place(line.seed_effect, fighter, choice)
	seed_.move = line.seed_move
	seed_.element = line.seed_move.type
	seed_.count = number
	seed_.grows = true
	placed.append(seed_)


## Quanti semi pianterebbe la mossa adesso.
func seeds_of(fighter: int, data: DuelMoveData, launch: Launch) -> int:
	var line: DuelLineData = lines.line(fighter)
	if line == null or line.seed_effect == null:
		return 0
	if data.plants_seeds:
		return launch.spent
	var touches: bool = data.strikes() or data.leaves_mark or data.effect_of(Kind.STATE) != null
	return 1 if touches and lines.value(fighter) > 0 and _element_of(fighter, data) == line.sowing_element else 0


func _set_flowers(number: int) -> void:
	flowers = number
	emit_waiting()


## I semi sono germogliati: feriscono, e lasciano i fiori.
func sprout(item: Placed) -> void:
	duel.move_struck.emit(item.move)
	play_return(item)


## I semi che aspettano di germogliare.
func seeds() -> Array[Placed]:
	return _of_kind(Kind.RETURN).filter(func(item: Placed) -> bool: return item.grows)


## Il colpo di una mossa: danno, scariche, bonus consumati, segno e reazione,
## Squilibrio, stato. Vale anche per gli scoppi in ritardo.
func strike(fighter: int, choice: int, data: DuelMoveData, launch: Launch, returned: bool = false) -> void:
	var move: TechniqueData = duel._setup.fighters[fighter].moves[choice - 1]
	var element: TypeData = duel._orders.element_of(move, data)
	launch.landing = true
	if not returned:
		duel._passives.hits_again(fighter, element)
	var cast: Cast = forecast(fighter, choice, data, launch)
	if not returned:
		duel._passives.blow_counted(fighter)
	var state: int = element.element_state if element != null else 0
	var corrupts: bool = state == TypeData.ElementState.CORRUPTED
	if not move.souvenirs.is_empty() and not duel._orders.changes_element(data):
		# Souvenir cambia l'elemento del colpo, non quello che lascia.
		state = move.type.element_state
	var matchup: int = duel._matchup(element) if cast.elements.is_empty() else duel._bouts.best_matchup(cast.elements)
	if data.pierces or launch.honed or duel._quartet.is_fresh(fighter):
		matchup = maxi(matchup, 0)
	if launch.breach:
		matchup = 1
		duel._passives.breach_used(fighter)
	else:
		duel._passives.found_weak(fighter, matchup)
	# Rend: le ferite aperte pagano subito, prima dello stato della mossa.
	if data.effect_of(Kind.TICK_NOW) != null:
		tick_now()
		if duel.is_over():
			return
	var state_up: int = _state_amount(data, cast.extra_state) * (cast.hits if data.state_per_hit else 1)
	if _uses_exposed(fighter, data):
		exposed_uses -= 1
	duel._relics.struck(data)
	duel.hurt_boss(cast.damage, fighter)
	duel.action_resolved.emit(fighter, choice, element, cast.damage, matchup)
	if cast.hits > 1:
		duel.flurry_resolved.emit(cast.hits, cast.each)
	_announce_close(fighter, choice, cast)
	duel._passives.struck(fighter, cast.hits)
	if cast.damage > 0 and not returned:
		lines.mate_hit(fighter, duel.standing(), rally_leader())
	duel._fruits.companion_struck(fighter)
	if launch.full:
		duel._passives.hammered(fighter, element)
	discharge(cast.hits)
	duel._reactions.flayed(cast.hits)
	# Il Focus torna una volta sola per lancio.
	if cast.focus_back > 0.0 and not duel._stats.is_second_time():
		duel._add_focus(cast.focus_back)
	var ate_state: bool = false
	for bonus: DuelMoveBonus in cast.active:
		if bonus.consumes:
			ate_state = _consume(bonus, fighter, state, element) or ate_state
	# Con "Stesso elemento" non scatta la reazione.
	duel._reactions.casting(fighter, choice, launch, returned)
	duel._mark_or_react(element, not duel._orders.changes_element(data), data.mark_uses, fighter)
	duel.emit_boss_hp()
	if duel.is_over():
		return
	_stagger(matchup, cast.push, corrupts, launch.notches)
	if duel.is_over():
		return
	if cast.damage > 0:
		duel._wiles.smash(fighter, matchup)
	if not returned:
		duel._wiles.move_struck(fighter, element, cast.damage)
		if not duel.is_over():
			duel._bouts.move_struck(fighter, element, cast.damage)
		if not duel.is_over():
			duel._kin.struck(fighter, true, cast.damage)
		if not duel.is_over():
			duel._troupe.struck(fighter, cast.damage)
		if not duel.is_over():
			duel._shore.struck(data, cast.damage)
	if duel.is_over():
		return
	if cast.push > 0 and matchup >= 0:
		duel._passives.pushed(fighter)
	if launch.burns and not (data.leaves_state and state == TypeData.ElementState.BURN):
		duel._passives.leave_burn(fighter, launch.affinity)
	if data.leaves_state and not ate_state and state != TypeData.ElementState.NONE:
		if data.state_resets:
			states.reset_duration(state)
		states.apply(state, state_up, data.state_longer, data.state_extra_rounds, data.state_strength, launch.affinity)
		if _deep(launch, state):
			states.deepen(state)
		if data.state_endless:
			states.make_endless(state)
		duel._passives.left_by(fighter, state)
	duel._quartet.struck(fighter, launch.affinity)
	if launch.torch != null:
		var passed: DuelMoveEffect = launch.torch.effect
		states.apply(passed.tick_state, passed.tick_amount, false, 0, 0.0, launch.torch.affinity)
	if launch.graft != null:
		states.apply(launch.graft.effect.tick_state, 1, false, 0, 0.0, launch.graft.affinity)
	duel._reactions.move_over(launch.affinity)
	duel._emit_states()
	duel._bouts.popped(fighter, data, launch)


# La Corruzione non riempie lo Squilibrio e non usa lo sbilanciato.
# each = quante tacche fa ogni volta chi colpisce (la sua Area).
func _stagger(matchup: int, push: int, corrupts: bool, each: float) -> void:
	if corrupts:
		return
	var hits: int = push if matchup >= 0 else 0
	if matchup > 0:
		hits += 1
	elif states.use_one(TypeData.ElementState.UNBALANCED):
		hits += 1
	for k: int in hits:
		duel._add_stagger(each)
	if matchup > 0:
		for k: int in duel._orders.take_notches():
			duel._add_stagger()


# Quanti strati, cariche o turni mette la mossa adesso.
func _state_amount(data: DuelMoveData, extra: int) -> int:
	var amount: int = data.state_amount + extra
	if data.state_doubles:
		amount = maxi(states.count(TypeData.ElementState.BURN), amount)
	return amount


# Vero se ha consumato lo stato che la mossa stessa lascerebbe.
func _consume(bonus: DuelMoveBonus, fighter: int, own_state: int, element: TypeData) -> bool:
	var number: int = count_of(bonus, fighter, element) if bonus.gain_each else 1
	match bonus.when:
		When.LINE:
			if keeps[fighter] > 0:
				keeps[fighter] -= 1
			else:
				lines.spend(fighter)
		When.HOOKED:
			hooked_until = 0
	if bonus.line_gain > 0:
		_fed = true
		lines.gain(fighter, bonus.line_gain * number)
	var state: int = _state_of(bonus, own_state)
	if state == 0:
		return false
	states.consume(state)
	return state == own_state


## Quanto farebbe adesso la prossima scarica: nello stesso giro ognuna è più forte di
## quella prima.
func next_discharge() -> int:
	return roundi(duel.config.charged_discharge_damage * discharge_step() * states.power_of(TypeData.ElementState.CHARGED) * (1.0 + open_bonus(false, false)) * duel._reactions.passes())


## Quante volte vale la prossima scarica (1 = la prima del giro).
func discharge_step() -> float:
	var before: int = _discharged if _discharge_round == states.round else 0
	return minf(1.0 + duel.config.discharge_growth * before, maxf(duel.config.discharge_most, 1.0))


func _note_discharge() -> void:
	if _discharge_round != states.round:
		_discharge_round = states.round
		_discharged = 0
	_discharged += 1


## Le scariche del carico: una per colpo, finché ci sono cariche.
func discharge(hits: int) -> void:
	for k: int in hits:
		if not states.use_one(TypeData.ElementState.CHARGED):
			return
		var damage: int = next_discharge()
		_note_discharge()
		duel.hurt_boss(damage)
		duel.boss_state_damage.emit("scarica", damage)


func _announce_close(fighter: int, choice: int, cast: Cast) -> void:
	if cast.closes:
		duel.move_closed.emit(fighter, choice, cast.note)


func _support_family(data: DuelMoveData) -> int:
	return DuelConfig.Family.DEFENSE if data.needs_target() or data.effect_of(Kind.BARRIER) != null or data.effect_of(Kind.REWIND) != null else DuelConfig.Family.BOOST


func _reaches_stage(effect: DuelMoveEffect, fighter: int) -> bool:
	return duel.fighter_stage(fighter) >= effect.from_stage


func _place(effect: DuelMoveEffect, fighter: int, choice: int) -> Placed:
	var item: Placed = Placed.new()
	item.owner = fighter
	item.author = duel._setup.fighters[fighter]
	item.seat = fighter
	item.choice = choice
	item.move = duel._setup.fighters[fighter].moves[choice - 1]
	item.element = item.move.type
	item.power = launch_power(fighter, choice)
	item.reach = duel._stats.reach(fighter)
	var data: DuelMoveData = version_of(item.move)
	item.affinity = duel._stats.effect_power(fighter, choice, data != null and data.strikes())
	if effect != null:
		item.effect = effect
		item.kind = effect.kind
		item.turns = effect.turns
		item.count = effect.count
		item.damage = effect.damage
		item.stops = effect.stops
		item.armed_from = states.round
		item.life = effect.amount * item.affinity
		item.share = 1.0 - DuelStats.firm(1.0 - effect.amount, item.affinity)
	return item


# Un effetto della mossa, al lancio.
func _apply(effect: DuelMoveEffect, fighter: int, choice: int, target: int, launch: Launch = Launch.new()) -> void:
	var data: DuelMoveData = version_of(duel._setup.fighters[fighter].moves[choice - 1])
	var power: float = duel._stats.effect_power(fighter, choice, data != null and data.strikes())
	match effect.kind:
		Kind.TRAP, Kind.HIT_TOLL:
			var old: Placed = _own_trap(fighter, effect)
			if old != null:
				placed.erase(old)
			if not _traps_full():
				var trap: Placed = _place(effect, fighter, choice)
				trap.damage *= _notch_growth(data, launch.spent)
				placed.append(trap)
		Kind.LINGER, Kind.RETURN, Kind.CREATURES, Kind.CRYSTALS, Kind.HEAL_LATER, Kind.PARRY_FOCUS, Kind.PARRY_SHOCK, Kind.TAMER_RIPOSTE:
			var item: Placed = _place(effect, fighter, choice)
			if effect.kind == Kind.HEAL_LATER:
				item.life *= launch.heal
			if effect.kind == Kind.RETURN and effect.per_notch > 0:
				# Un colpo per tacca spesa (Cutting Edge).
				item.count = effect.count + effect.per_notch * launch.spent
				if item.count <= 0:
					return
			placed.append(item)
			if effect.at_once:
				duel.heal_all(minf(effect.amount * power * launch.heal, 1.0), fighter)
		Kind.BARRIER:
			placed.append(_place(effect, fighter, choice))
			duel.barrier_changed.emit(barrier_life())
		Kind.EXPOSED:
			exposed_power = maxf(exposed_power, power) if exposed_uses > 0 else power
			exposed_by = fighter
			# Uno nuovo non accorcia quello che c'era.
			exposed_uses = maxi(exposed_uses, effect.count)
		Kind.TAUNT:
			taunt = effect
			taunt_move = duel._setup.fighters[fighter].moves[choice - 1]
			taunt_by = target - 1 if effect.on_mate else fighter
			taunt_power = power
		Kind.STUN:
			# In guardia lo stordimento lo lascia solo rallentato.
			states.apply(TypeData.ElementState.SLOW if duel.on_guard() else DuelStates.STUNNED, 1, false, 0, 0.0, power)
			duel._emit_states()
		Kind.KINDLE:
			_kindle(fighter, choice, launch, power)
		Kind.STATE:
			var own: TypeData = duel._orders.element_of(duel._setup.fighters[fighter].moves[choice - 1], data)
			var state: int = effect.tick_state if effect.tick_state != TypeData.ElementState.NONE else own.element_state
			if state != TypeData.ElementState.NONE:
				states.apply(state, _state_amount(data, 0) if data.state_doubles else effect.tick_amount + effect.per_notch * launch.spent, effect.longer, effect.per_notch * launch.spent, 0.0, power)
				if _deep(launch, state):
					states.deepen(state)
				duel._passives.left_by(fighter, state)
			duel._emit_states()
		Kind.SOAK:
			duel._passives.gave_cover(fighter, target)
			duel._help.give_brief_soak(target, effect.amount * power)
			if effect.damage > 0.0:
				var shell: Placed = _place(effect, fighter, choice)
				shell.count = target
				shell.full = duel._help.soak_measure(target, effect.amount * power)
				placed.append(shell)
		Kind.CHEER:
			if target > 0:
				set_cheer(target - 1, effect.amount * power)
				_more_cheers[target - 1] = _more_moves(launch) + duel._troupe.remembers(target)
		Kind.SHOVE:
			_shove(fighter, maxi(effect.count, 1))
		Kind.KEEP_NOTCHES:
			keeps[fighter] = 1 + _more_moves(launch)
		Kind.OVERFILL:
			lines.overfill(fighter, effect.maximum, effect.turns)
			lines.gain(fighter, effect.count)
		Kind.FEED:
			_feed(fighter, minf(effect.amount * power * launch.heal, 1.0))
		Kind.PASS_STATE:
			torch = _place(effect, fighter, choice)
			torch.count += _more_moves(launch)
		Kind.HONE:
			# Senza un compagno in piedi il colpo parte lo stesso, e nessuno si affila.
			if target > 0:
				set_honed(target - 1, true)
				honed[target - 1] = 1 + _more_moves(launch) + duel._troupe.remembers(target)
		Kind.GIVE_ACTION:
			if _was_down and not action_given and duel.config.counts_actions():
				action_given = true
				duel.return_action()
		Kind.HEAL_THINGS:
			var share: float = things_share(effect, power) * launch.heal
			var worst: int = _worst_off()
			if share > 0.0 and worst >= 0:
				duel.heal_target(worst, share, false, fighter)
		Kind.DRAIN:
			if states.has(TypeData.ElementState.CORRUPTED):
				states.consume(TypeData.ElementState.CORRUPTED)
				duel._emit_states()
				duel.heal_target(0, minf(effect.amount * power * launch.heal, 1.0), false, fighter)
		Kind.SPRING_TRAPS:
			spring_all()
		Kind.FLOOD:
			for old: Placed in _of_kind(Kind.FLOOD):
				placed.erase(old)
			placed.append(_place(effect, fighter, choice))
			duel.refill_mark(false)
		Kind.NEXT_MATE:
			nectar = _place(effect, fighter, choice)
			nectar.life = effect.amount * power
			nectar.count = 1 + _more_moves(launch)
		Kind.TAKE_CHARGES:
			var given: float = charges_share(effect, power * launch.heal)
			var wakes: bool = _wakes(effect)
			if states.has(TypeData.ElementState.CHARGED):
				duel.move_struck.emit(duel._setup.fighters[fighter].moves[choice - 1])
			states.consume(TypeData.ElementState.CHARGED)
			duel._emit_states()
			if wakes and target > 0:
				duel.clear_rest_of(target - 1)
			duel.heal_target(target, given, false, fighter)
		Kind.LATCH:
			latched[fighter] = DuelStats.firm(effect.amount, power)
		Kind.STEP_IN:
			placed = placed.filter(func(item: Placed) -> bool: return item.kind != Kind.STEP_IN or item.owner != fighter)
			placed.append(_place(effect, fighter, choice))
		Kind.MIRRORS:
			for old: Placed in _of_kind(Kind.MIRRORS):
				if old.author == duel._setup.fighters[fighter]:
					placed.erase(old)
			var hall: Placed = _place(effect, fighter, choice)
			hall.life = effect.amount * power
			placed.append(hall)
		Kind.WEAKEN when effect.turns > 0:
			# Vale per tutto il suo turno, non per un attacco solo.
			duel._wiles.turn_cut = maxf(duel._wiles.turn_cut, DuelStats.firm(effect.amount, power))
		Kind.WEAKEN:
			next_cut = maxf(next_cut, DuelStats.firm(effect.amount, power))
		Kind.SHIELD:
			duel._passives.gave_cover(fighter, target)
			duel.give_shield(target, maxf(power - 1.0, 0.0) * duel.config.affinity_shield)
		Kind.HEAL:
			duel.heal_target(target, minf(heal_share(effect, fighter, launch.spent) * power * launch.heal, 1.0), effect.revives, fighter)
		Kind.SNAG:
			duel._kin.set_snag(_place(effect, fighter, choice))
		Kind.LEAD:
			duel._troupe.lead()
		Kind.TIE:
			duel._troupe.tie(effect.amount, duel._setup.fighters[fighter], duel._setup.fighters[fighter].moves[choice - 1])
		Kind.TURN_TIDE:
			duel._shore.turn_tide(fighter)
		Kind.HEAL_ALL:
			duel.heal_all(minf(effect.amount * power * launch.heal, 1.0), fighter)
		Kind.REGAIN:
			var lost: int = duel._troupe.last_lost()
			if lost != 0:
				states.apply(lost, 1, false, 0, 0.0, power)
				if _deep(launch, lost):
					states.deepen(lost)
				duel._passives.left_by(fighter, lost)
				duel._emit_states()
		Kind.CAST:
			for left: int in duel._passives.casts(fighter, effect):
				states.apply(left, effect.tick_amount, false, 0, 0.0, power)
				if _deep(launch, left):
					states.deepen(left)
				duel._passives.left_by(fighter, left)
			duel._passives.casted(fighter)
			duel._emit_states()
		Kind.RALLY:
			rally = _place(effect, fighter, choice)
			rally.life = effect.amount * power
			rally_until = states.round + _more_moves(launch)
		Kind.GUARD:
			var guard: Placed = _place(effect, fighter, choice)
			guard.turns += effect.per_notch * launch.spent
			guard.count = -1 if effect.on_tamer else target - 1
			if not effect.one_attack:
				guard.turns += duel._troupe.remembers(guard.count + 1)
			placed.append(guard)
		Kind.REWIND:
			duel.rewind_life(launch.heal)
		Kind.BOOST:
			duel.boost_team(effect.amount * power, effect.turns + _more_moves(launch))
			tamer_price = effect.price
			tamer_price_until = states.round + effect.turns + _more_moves(launch) - 1
		Kind.DISCOUNT:
			discount = effect.amount
			discount_until = states.round + effect.turns + _more_moves(launch) - 1
		Kind.CLEAR_REST:
			if effect.all_from <= 0 or lines.value(fighter) >= effect.all_from:
				duel.clear_rest()
			else:
				var tired: int = tired_mate(fighter)
				if tired >= 0:
					duel.clear_rest_of(tired)
		Kind.BONES:
			duel._quartet.give_bones(effect, fighter, choice, target)
		Kind.NEXT_DISCOUNT:
			next_discount = effect.amount
		Kind.SECOND_WIND:
			second_wind_until = states.round + effect.turns + _more_moves(launch) - 1
		Kind.REPEAT:
			repeat_ready = true
			repeat_share = duel._stats.second_share(fighter)
		Kind.DROP_HIT:
			drop_hit = true
		Kind.EXTEND_STATES:
			states.extend_all()
			duel._emit_states()
		Kind.TAMER_PRICE:
			duel.pay_tamer_life(effect.amount)
		Kind.UNHOOK:
			hooked_until = 0


# Incastro (corrotto e Potenziamento): un giro o una mossa in più.
static func _more_moves(launch: Launch) -> int:
	return 1 if DuelInterlocks.find(launch.locks, TypeData.ElementState.CORRUPTED) else 0


# Incastro (armatura rotta e Disturbo): lo stato lasciato dura di più.
static func _deep(launch: Launch, state: int) -> bool:
	return state != TypeData.ElementState.ARMOR_BROKEN and DuelInterlocks.find(launch.locks, TypeData.ElementState.ARMOR_BROKEN)


## Il compagno che riposa di più, da svegliare (-1 = nessuno riposa): il più forte fra quelli stanchi.
func tired_mate(fighter: int) -> int:
	var best: int = -1
	for i: int in duel._setup.fighters.size():
		if i != fighter and not duel.is_fighter_down(i) and duel.is_tired(i) and (best < 0 or duel._setup.fighters[i].power_multiplier > duel._setup.fighters[best].power_multiplier):
			best = i
	return best


func _spend_cheer(fighter: int) -> void:
	if _more_cheers[fighter] > 0:
		_more_cheers[fighter] -= 1
	else:
		set_cheer(fighter, 0.0)


func _spend_hone(fighter: int) -> void:
	if honed[fighter] > 1:
		honed[fighter] -= 1
	else:
		set_honed(fighter, false)


# Chi ha meno vita, in proporzione, fra il domatore (0) e chi è in piedi (i+1); -1 = nessuno
# è ferito.
func _worst_off() -> int:
	var worst: int = -1
	var least: float = 1.0
	for target: int in duel._life.size() + 1:
		if target > 0 and duel.is_fighter_down(target - 1):
			continue
		var share: float = duel._tamer_hp / maxf(duel._tamer_max_hp, 1.0) if target == 0 else duel._life[target - 1] / maxf(duel._max_life[target - 1], 1.0)
		if share < least:
			least = share
			worst = target
	return worst


## Che parte di vita ridà la cura: di più per ogni tacca che manca (Gill Tide).
## spent = le tacche che la mossa spende (Full Bloom).
func heal_share(effect: DuelMoveEffect, fighter: int, spent: int = 0) -> float:
	return effect.amount + effect.per_missing * lines.missing(fighter) + effect.amount_per_notch * spent


# Feast: col boss a terra si mangia, e la vita va a chi sta peggio fra i due.
func _feed(fighter: int, share: float) -> void:
	if not _was_down:
		return
	var own: float = duel._life[fighter] / maxf(duel._max_life[fighter], 1.0)
	var tamer: float = duel._tamer_hp / maxf(duel._tamer_max_hp, 1.0)
	if minf(own, tamer) < 1.0:
		duel.heal_target(fighter + 1 if own < tamer else 0, share, false, fighter)


## Lo scudo ha fermato taken danni su target (0 = domatore, i+1 = mostro i): se li
## segna il primo scudo che restituisce e non è già pieno.
func soaked(target: int, taken: float) -> void:
	for item: Placed in _of_kind(Kind.SOAK):
		if item.count == target and item.held < item.full:
			item.held = minf(item.held + taken, item.full)
			return


# Finito il turno del boss, quello che questi scudi hanno fermato torna indietro
# all'inizio del turno dopo, in un colpo solo.
func _ready_shells() -> void:
	for item: Placed in _of_kind(Kind.SOAK):
		if item.held <= 0.0:
			placed.erase(item)
			continue
		item.kind = Kind.RETURN
		item.turns = 1
		item.count = 1
		item.damage *= item.held / item.full


# --- Il cambio con la riserva (DuelBench) ---

## Il mostro sta per uscire: finiscono le sue pose, e quello che proteggeva o
## potenziava lui.
func fighter_left(fighter: int) -> void:
	set_cheer(fighter, 0.0)
	set_honed(fighter, false)
	keeps[fighter] = 0
	latched.erase(fighter)
	if has_prepared(fighter):
		for left: Array[DuelOpeningData] in [prepared, guarded]:
			if left[fighter] != null and not prepared_gone.has(left[fighter]):
				prepared_gone.append(left[fighter])
			left[fighter] = null
		_tell_preparations()
	if taunt_by == fighter:
		taunt = null
		taunt_by = -1
	if exposed_by == fighter:
		exposed_by = -1
	# Il boss resta agganciato, ma non a lui.
	if hooked_by == fighter:
		hooked_by = -1
	placed = placed.filter(func(item: Placed) -> bool:
		match item.kind:
			Kind.GUARD:
				return item.count != fighter
			Kind.SOAK:
				return item.count != fighter + 1
			Kind.TAMER_RIPOSTE, Kind.STEP_IN:
				return item.owner != fighter
		return true)


## Le cose in campo di chi è uscito restano senza padrone; quelle di chi rientra tornano sue.
func move_owners(slot: int, leaver: DuelFighter, comer: DuelFighter) -> void:
	for item: Placed in placed + bursts:
		if item.owner == slot and item.author == leaver:
			item.owner = -1
		elif item.owner < 0 and item.author == comer:
			item.owner = slot
			item.seat = slot
	emit_waiting()


func set_cheer(fighter: int, bonus: float) -> void:
	if fighter >= 0 and fighter < cheers.size() and cheers[fighter] != bonus:
		cheers[fighter] = bonus
		_more_cheers[fighter] = 0
		duel.cheer_changed.emit(fighter, bonus)


func set_honed(fighter: int, on: bool) -> void:
	if fighter >= 0 and fighter < honed.size() and (honed[fighter] > 0) != on:
		honed[fighter] = 1 if on else 0
		duel.honed_changed.emit(fighter, on)


# La trappola di questo mostro che quella nuova sostituisce (null = nessuna).
func _own_trap(fighter: int, effect: DuelMoveEffect) -> Placed:
	if effect != null and effect.one_each:
		for item: Placed in _of_kind(Kind.TRAP):
			if item.owner == fighter and item.effect == effect:
				return item
	return null


# Una spinta che non ferisce: una tacca, una volta per giro, e una in più se c'è
# una buca in cui farlo cadere.
func _shove(fighter: int, steps: int = 1) -> void:
	if shoved_round != states.round:
		shoved_round = states.round
		duel._add_stagger(duel._stats.notches(fighter) * steps)
	if duel.is_over():
		return
	duel._passives.pushed(fighter)
	for item: Placed in _of_kind(Kind.TRAP):
		if item.effect.falls_on_shove:
			placed.erase(item)
			duel.move_struck.emit(item.move)
			duel.trap_told.emit("%s: ci cade dentro" % item.move.display_name)
			duel._add_stagger()
			return


## La pozza che rimette il segno (null = nessuna, o già tre volte).
func pool() -> Placed:
	for item: Placed in _of_kind(Kind.FLOOD):
		if item.count > 0:
			return item
	return null


## Un colpo del boss è arrivato su target (0 = domatore, i+1): chi aveva una protezione di
## un attacco solo l'ha usata.
func guard_struck(target: int) -> void:
	for item: Placed in _of_kind(Kind.GUARD):
		if item.count == target - 1 and item.effect.one_attack and not _is_idle_bone(item):
			item.struck = true


## Il boss sta per colpire il domatore: chi gli sta davanti lo prende lui (-1 = nessuno).
## only_look: senza consumare niente.
func stands_before(only_look: bool) -> int:
	for item: Placed in _of_kind(Kind.STEP_IN):
		if duel._targetable(item.owner):
			if not only_look:
				placed.erase(item)
				stepped = item
				duel.move_struck.emit(item.move)
			return item.owner
	return -1


## L'attacco è finito: le protezioni usate si rompono, e il boss resta com'è scritto lì.
func attack_over() -> void:
	stepped = null
	for item: Placed in _of_kind(Kind.GUARD):
		if item.struck:
			placed.erase(item)
			if item.effect.tick_state != TypeData.ElementState.NONE:
				duel.move_struck.emit(item.move)
			_tick_state(item)
	emit_waiting()


# Le mosse che restano di questo elemento e "crescono" si allungano di un turno.
func _grow_lingers(element: TypeData) -> void:
	for item: Placed in _of_kind(Kind.LINGER):
		if item.effect.grows_with_element and item.element == element:
			item.turns = mini(item.turns + 1, item.effect.maximum)


# --- Inizio del turno del giocatore ---

## I colpi che tornano o continuano, in ordine di lancio.
func returns() -> Array[Placed]:
	return _of_kind(Kind.RETURN)


func heals() -> Array[Placed]:
	return _of_kind(Kind.HEAL_LATER)


## Uno scoppio in ritardo: vale come una mossa.
func burst(item: Placed) -> void:
	as_author(item, func(owner: int) -> void: strike(owner, item.choice, version_of(item.move), item.launch, item.returned))


## Risacca: la mossa del mostro colpirà ancora all'inizio del prossimo turno, com'è in launch.
func send_back(fighter: int, choice: int, launch: Launch) -> void:
	var item: Placed = _place(null, fighter, choice)
	item.launch = launch
	item.returned = true
	bursts.append(item)


## Rigoglio: le cose in campo ricominciano con la durata piena, le trappole tornano intere.
func renew_things() -> void:
	for item: Placed in placed:
		match item.kind:
			Kind.LINGER, Kind.CREATURES, Kind.HEAL_LATER, Kind.FLOOD:
				item.turns = maxi(item.turns, item.effect.turns)
			Kind.RETURN:
				# Quello che uno scudo restituisce è un colpo solo.
				if item.effect.kind == Kind.RETURN:
					item.turns = maxi(item.turns, item.effect.turns)
			Kind.TRAP, Kind.HIT_TOLL:
				item.count = maxi(item.count, item.effect.count)
				item.turns = maxi(item.turns, item.effect.turns)
				item.damage = maxf(item.damage, item.effect.damage)
				item.stops = item.effect.stops
				item.part = 1.0
				if item.kind == Kind.TRAP:
					item.ticks = 0
			Kind.BARRIER:
				item.life = maxf(item.life, item.effect.amount * item.affinity)
	duel.barrier_changed.emit(barrier_life())


## Fa then(posto) coi numeri di chi ha lasciato item: se intanto è uscito, li si prende in
## prestito dalla riserva per un attimo.
func as_author(item: Placed, then: Callable) -> void:
	if item.owner >= 0:
		then.call(item.owner)
	else:
		duel._bench.lend(item.author, item.seat, then.bind(item.seat))


## Un colpo che torna. Vero se si è visto qualcosa (allora serve una pausa).
func play_return(item: Placed) -> bool:
	_spend_turn(item)
	if item.grows and item.author.monster.duel_line != null:
		flowers = mini(flowers + item.count, item.author.monster.duel_line.flowers_max)
	var damage: int = _damage_of(item, _returns_with(item), version_of(item.move).pierces) * item.count
	if damage > 0:
		duel.hurt_boss(damage, item.owner)
		duel.boss_state_damage.emit(item.move.display_name, damage)
		if item.effect.discharges:
			discharge(item.count)
		_shocks(item)
		duel.emit_boss_hp()
	if duel.is_over():
		return true
	# Backlash è un colpo intero: lascia il segno e conta per lo Squilibrio.
	if damage > 0 and item.effect.kind == Kind.SOAK:
		duel._set_mark(item.element, item.owner)
		_stagger(duel._matchup(item.element), false, item.element.element_state == TypeData.ElementState.CORRUPTED, 1.0)
		if duel.is_over():
			return true
	# Senza danno si vede lo stesso, se lascia uno stato (la scia di Blaze Trail).
	var marks: bool = item.effect.tick_state != TypeData.ElementState.NONE
	if damage <= 0 and marks:
		duel.move_struck.emit(item.move)
	_tick_state(item)
	lines.gain(item.owner, item.effect.line_gain)
	return damage > 0 or marks


func play_heal(item: Placed) -> void:
	_spend_turn(item)
	if item.effect.one_target:
		duel.heal_target(item.count, item.life, false, item.owner)
	else:
		duel.heal_all(minf(item.life, 1.0), item.owner)


## Quanto danno in più prende il boss a terra per la voragine che c'è (Sinkhole; 0 = nessuna).
func pit_bonus() -> float:
	var most: float = 0.0
	for item: Placed in _of_kind(Kind.LINGER):
		most = maxf(most, item.effect.pit_bonus)
	return most


## Gli stati che le mosse che restano rimettono a ogni turno del giocatore.
func renew_states() -> void:
	for item: Placed in _of_kind(Kind.LINGER):
		if item.effect.turn_state != TypeData.ElementState.NONE:
			states.apply(item.effect.turn_state, 1, false, 0, 0.0, item.affinity)


# --- Inizio del turno del boss: le creature ---

## Vero se qualcosa colpirà da solo all'inizio del turno del boss.
func has_lone_effects() -> bool:
	if not _of_kind(Kind.CREATURES).is_empty() or not _of_kind(Kind.LINGER).is_empty() or not _outbursts.is_empty():
		return true
	return not _line_ticks().is_empty() or duel._bouts.will_pop()


## Le cose in campo che colpiranno all'inizio del turno del boss: creature e
## mosse che restano.
func boss_turn_strikes() -> Array[Placed]:
	return _of_kind(Kind.CREATURES) + wounds() + _outbursts


## Le mosse che restano e fanno danno: quelle che Rend fa scattare subito.
func wounds() -> Array[Placed]:
	return _harmful(_of_kind(Kind.LINGER))


# Con quanto torna: quello scritto nell'effetto, o quello che lo scudo ha fermato.
func _returns_with(item: Placed) -> float:
	return item.damage if item.effect.kind == Kind.SOAK else item.effect.damage


## Quelle che colpiranno all'inizio del turno del giocatore.
func player_turn_strikes() -> Array[Placed]:
	return returns().filter(func(item: Placed) -> bool: return _returns_with(item) > 0.0 or item.effect.tick_state != TypeData.ElementState.NONE)


func _harmful(items: Array[Placed]) -> Array[Placed]:
	return items.filter(func(item: Placed) -> bool: return item.effect.damage > 0.0)


## Chi in questo turno del boss è partito da solo: non interviene (montone).
var raging: Dictionary[int, bool] = {}
var _outbursts: Array[Placed] = []


## Vero se il mostro, a tacche piene, partirebbe da solo passando al boss.
func will_burst_out(fighter: int) -> bool:
	var line: DuelLineData = lines.line(fighter)
	return line != null and line.outburst != null and lines.is_full(fighter) and duel._targetable(fighter) and taunt_by != fighter


## Si passa al boss: chi è al limite carica da solo.
func ready_outbursts() -> void:
	raging.clear()
	_outbursts.clear()
	for i: int in duel._setup.fighters.size():
		if not will_burst_out(i) or duel._setup.fighters[i].moves.is_empty():
			continue
		var line: DuelLineData = lines.line(i)
		var item: Placed = _place(null, i, 1)
		item.move = line.outburst
		item.element = line.outburst.type
		item.kind = Kind.RETURN
		item.effect = DuelMoveEffect.new()
		item.count = lines.value(i)
		var data: DuelMoveData = version_of(line.outburst)
		item.damage = data.damage * (1.0 + data.notch_damage * item.count) * line.outburst_share
		raging[i] = true
		_outbursts.append(item)


func play_outbursts() -> void:
	var now: Array[Placed] = _outbursts
	_outbursts = []
	for item: Placed in now:
		var damage: int = _damage_of(item, item.damage)
		duel.hurt_boss(damage, item.owner)
		duel.boss_state_damage.emit("%s da solo" % duel.fighter_title(item.owner), damage)
		lines.spend(item.owner)
		duel._passives.charged(item.owner, item.move, item.count, item.affinity)
		duel.emit_boss_hp()
		if duel.is_over():
			return


func play_creatures() -> void:
	for item: Placed in _of_kind(Kind.CREATURES):
		var damage: int = _damage_of(item, item.effect.damage) * item.count
		duel.hurt_boss(damage, item.owner)
		duel.boss_state_damage.emit("%s ×%d" % [item.move.display_name, item.count], damage)
		_shocks(item)
		duel.emit_boss_hp()
		if duel.is_over():
			return
		item.count = mini(item.count + roundi(item.effect.step), maxi(item.effect.maximum, item.count))
		_spend_turn(item)


# --- Turno del boss ---

## Vero se qualcosa tiene accesa la bruciatura.
func holds_burn() -> bool:
	for item: Placed in placed:
		if item.effect.holds_burn:
			return true
	for item: Placed in bursts:
		if not item.returned and version_of(item.move).bonuses.any(func(bonus: DuelMoveBonus) -> bool: return bonus.when == When.BURN):
			return true
	return false


## Le mosse che restano fanno danno all'inizio del turno del boss.
func tick_lingers() -> void:
	for item: Placed in _of_kind(Kind.LINGER):
		_linger_damage(item)
		if duel.is_over():
			return
		_tick_state(item)
		_spend_turn(item)
	for tick: Array in _line_ticks():
		var line: DuelLineData = tick[0]
		var fighter: DuelFighter = tick[2]
		var damage: int = damage_now(line.tick_damage * tick[1], fighter.power_multiplier, fighter.monster.primary_type, false, false, 0.0, true, duel._stats.reach_of(tick[4]))
		duel.hurt_boss(damage, tick[3])
		duel.boss_state_damage.emit(line.display_name, damage)
		duel.emit_boss_hp()
		if duel.is_over():
			return
		duel._passives.roots_stung(tick[3])
	duel._bouts.pop_oldest()


# Le tacche che pungono il boss da sole (i rovi): sono addosso a lui, quindi restano anche
# se chi le ha messe è uscito. Ognuna: [linea, tacche, mostro, posto (-1 = fuori), statistiche].
func _line_ticks() -> Array[Array]:
	var all: Array[Array] = []
	for i: int in duel._setup.fighters.size():
		all.append([lines.line(i), lines.value(i), duel._setup.fighters[i], i, duel._stats._values[i]])
	for seat: DuelBench.Seat in duel._bench.seats:
		all.append([seat.line[0], seat.line[1], seat.fighter, -1, seat.values])
	return all.filter(func(tick: Array) -> bool: return tick[0] != null and (tick[0] as DuelLineData).tick_damage > 0.0 and tick[1] > 0)


func _linger_damage(item: Placed) -> void:
	var damage: int = _damage_of(item, item.effect.damage + item.effect.step * item.ticks)
	duel.hurt_boss(damage, item.owner)
	duel.linger_ticked.emit(damage, item.element, item.move)
	_shocks(item)
	duel.emit_boss_hp()


# Lo scoiattolo ci si è strofinato: colpendo lascia il boss carico, una volta.
func _shocks(item: Placed) -> void:
	if item.rubbed != 1 or duel.is_over():
		return
	item.rubbed = 2
	states.apply(TypeData.ElementState.CHARGED, 1, false, 0, 0.0, item.affinity)
	duel._emit_states()


## Rend: bruciatura e mosse che restano fanno subito un turno di danno.
func tick_now() -> void:
	# Le scritte una dopo l'altra, come negli altri momenti di gruppo.
	if duel._states.has(TypeData.ElementState.BURN) or not wounds().is_empty():
		duel.lone_moment_started.emit()
	duel.scorch()
	for item: Placed in _of_kind(Kind.LINGER):
		if duel.is_over():
			return
		_linger_damage(item)


## Quanto durano gli anelli adesso (1 = come sempre).
func ring_multiplier() -> float:
	var multiplier: float = 1.0
	for item: Placed in _of_kind(Kind.LINGER):
		multiplier *= item.effect.ring_multiplier
	return multiplier


# Quelle che scattano al prossimo attacco: una sola, più quelle che scattano sempre.
func _springing() -> Array[Placed]:
	var ready: Array[Placed] = []
	# Quante possono ancora scattare: una, due se il boss è lento, o tutte.
	var left: int = 1 << 30 if duel._passives.springs_all() else 2 if duel._interlocks.springs_two() else 1
	for item: Placed in _of_kind(Kind.TRAP):
		if item.armed_from > states.round or (left <= 0 and not item.effect.always):
			continue
		if not item.effect.always:
			left -= 1
		ready.append(item)
	return ready


## Le mosse delle trappole che scattano al prossimo attacco.
func traps_ready() -> Array[TechniqueData]:
	var moves: Array[TechniqueData] = []
	for item: Placed in _springing():
		moves.append(item.move)
	return moves


## Il boss sta per attaccare con questi colpi: scattano le trappole. Vero se
## una ferma l'attacco (stoppable falso: lo speciale non si ferma).
func spring_traps(attack_hits: int, stoppable: bool = true) -> bool:
	var stopped: bool = false
	var ready: Array[Placed] = _springing()
	if not duel._passives.springs_all() and ready.filter(func(item: Placed) -> bool: return not item.effect.always).size() > 1:
		duel._interlocks.sprang_two()
	for item: Placed in ready:
		if _spring(item, attack_hits, false):
			if stoppable and duel.lose_attack():
				stopped = true
		if duel.is_over():
			return true
	emit_waiting()
	return stopped


## Flotsam: le trappole in campo scattano subito, anche quelle appena messe.
func spring_all() -> void:
	for item: Placed in every_trap():
		spring_now(item)
		if duel.is_over():
			return
	emit_waiting()


## Una trappola in campo scatta subito, fuori da un attacco.
func spring_now(item: Placed) -> void:
	if item.kind == Kind.HIT_TOLL:
		_prick(item)
	elif _spring(item, 1, true):
		# Non c'è un attacco da fermare: resta stordito (in guardia solo rallentato).
		states.apply(TypeData.ElementState.SLOW if duel.on_guard() else DuelStates.STUNNED, 1, false, 0, 0.0, item.affinity)
		duel._emit_states()


## Tutte le trappole in campo.
func every_trap() -> Array[Placed]:
	return _of_kind(Kind.TRAP) + _of_kind(Kind.HIT_TOLL)


# La trappola item morde. Vero se è di quelle che fermano. early = fuori da un attacco del
# boss: quello che toglierebbe all'attacco lo toglie al prossimo.
func _spring(item: Placed, attack_hits: int, early: bool) -> bool:
	var stops: bool = item.stops
	var base: float = item.damage + item.effect.step * item.part * attack_hits
	if item.effect.hooks and is_hooked():
		base *= item.effect.hooked_multiplier
	var damage: int = _damage_of(item, base)
	if damage > 0:
		duel.hurt_boss(damage, item.owner)
		duel.boss_state_damage.emit(item.move.display_name, damage)
		duel.emit_boss_hp()
		if duel.is_over():
			return false
	_shocks(item)
	if item.effect.weakens > 0.0:
		var cut: float = DuelStats.firm(item.effect.weakens, item.affinity) * item.part
		if early:
			next_cut = maxf(next_cut, cut)
		else:
			attack_cut = maxf(attack_cut, cut)
		duel.trap_told.emit("%s: attacco −%d%%" % [item.move.display_name, roundi(cut * 100.0)])
	elif damage <= 0 and item.effect.tick_state != TypeData.ElementState.NONE:
		duel.trap_told.emit("%s: %s" % [item.move.display_name, DuelStates.NAMES[item.effect.tick_state]])
	_tick_state(item)
	if item.effect.staggers > 0:
		duel.trap_told.emit("%s: la passa, e vacilla" % item.move.display_name)
		duel._shore.stumble(item.effect.staggers, early)
	if item.effect.hooks:
		hooked_by = item.owner
		hooked_until = states.round + 1
		duel._emit_states()
	# Quella che dura a turni (le schegge) non si consuma scattando.
	if item.effect.turns > 0:
		return stops
	item.count -= 1
	if item.count > 0:
		if item.effect.each_turn and not early:
			item.armed_from = states.round + 1
	elif item.effect.second_damage > 0.0 and item.ticks == 0:
		# Si riapre: al turno dopo scatta ancora, senza fermarlo.
		item.ticks = 1
		item.count = 1
		item.damage = item.effect.second_damage
		item.stops = false
		item.armed_from = states.round + 1
	elif item.reopens:
		duel._interlocks.reopen(item)
	else:
		placed.erase(item)
	return stops


## Il boss ha tirato un colpo: i triboli lo pungono (il primo gli mette lo stato).
func toll_hit() -> void:
	if duel.is_over():
		return
	for item: Placed in _of_kind(Kind.HIT_TOLL):
		if item.armed_from > states.round:
			continue
		_prick(item)
		if duel.is_over():
			return


# I triboli pungono una volta (la prima gli mette lo stato).
func _prick(item: Placed) -> void:
	if item.ticks == 0:
		_tick_state(item)
	item.ticks += 1
	var damage: int = _damage_of(item, item.effect.damage * item.part)
	duel.hurt_boss(damage, item.owner)
	duel.move_struck.emit(item.move)
	duel.boss_state_damage.emit(item.move.display_name, damage)
	_shocks(item)
	duel.emit_boss_hp()


# --- Quello che lasciano gli interventi (DuelInterventions) ---

func expose(fighter: int, uses: int) -> void:
	exposed_power = maxf(exposed_power, duel._stats.affinity(fighter)) if exposed_uses > 0 else duel._stats.affinity(fighter)
	exposed_by = fighter
	exposed_uses = maxi(exposed_uses, uses)


func hook(fighter: int) -> void:
	hooked_by = fighter
	hooked_until = states.round + 1


## Un effetto lasciato da un intervento per il bersaglio target (0 = domatore,
## i+1 = mostro i), che vale factor volte.
func place_from(effect: DuelMoveEffect, fighter: int, choice: int, target: int, factor: float) -> void:
	match effect.kind:
		Kind.TICK_NOW:
			tick_now()
		Kind.EXTEND_STATES:
			states.extend_all()
		_:
			var item: Placed = _place(effect, fighter, choice)
			item.power *= factor
			if effect.kind == Kind.HEAL_LATER:
				item.count = target
				item.life *= factor
			placed.append(item)


## Creature in campo.
func creatures() -> int:
	var total: int = 0
	for item: Placed in _of_kind(Kind.CREATURES):
		total += item.count
	return total


## La scossa che ogni intervento dà al boss, adesso.
func intervention_shock() -> int:
	var total: int = 0
	for item: Placed in _of_kind(Kind.PARRY_SHOCK):
		total += _damage_of(item, item.effect.damage)
	return total


## Una parata riuscita, o un intervento: Focus in più e scosse.
func parried() -> void:
	for item: Placed in placed.duplicate():
		if item.kind == Kind.PARRY_FOCUS:
			duel._add_focus(item.effect.amount)
		elif item.kind == Kind.PARRY_SHOCK:
			_answer(item)
			if duel.is_over():
				return


## Il domatore (con gli interventi: chiunque della squadra) è stato colpito: chi
## fa la guardia risponde, una volta.
func tamer_was_hit() -> void:
	for item: Placed in _of_kind(Kind.TAMER_RIPOSTE):
		if duel.is_fighter_down(item.owner):
			continue
		placed.erase(item)
		_answer(item)
		if duel.is_over():
			return


func _answer(item: Placed) -> void:
	var damage: int = _damage_of(item, item.effect.damage)
	duel.hurt_boss(damage, item.owner)
	duel.move_struck.emit(item.move)
	duel.boss_state_damage.emit(item.move.display_name, damage)
	duel.emit_boss_hp()


## Quanto danno prende il bersaglio protetto (1 = tutto; -1 = il domatore).
## Le protezioni non si sommano: conta la più forte.
func guard_share(fighter: int) -> float:
	var share: float = 1.0
	for item: Placed in _of_kind(Kind.GUARD):
		if item.count == fighter and not _is_idle_bone(item):
			share = minf(share, item.share)
	if stepped != null and stepped.owner == fighter:
		share = minf(share, stepped.share)
	return share


# Le ossa di Bare Bones non fermano l'attacco speciale, e non si rompono.
func _is_idle_bone(item: Placed) -> bool:
	return item.effect.kind == Kind.BONES and duel._special_now


## Chi provoca il boss: che parte del danno prende, e quanta vita ridà a tutti se regge.
func taunt_share() -> float:
	return 1.0 - DuelStats.firm(1.0 - duel._taunt_now.amount, taunt_power)


func taunt_heal() -> float:
	return minf(duel._taunt_now.heal * taunt_power, 1.0)


## Quanto danno in più prende il domatore (prezzi, fame al massimo).
func tamer_taken_multiplier() -> float:
	var extra: float = tamer_price if tamer_price_until >= states.round else 0.0
	for i: int in duel._setup.fighters.size():
		if lines.is_full(i) and not duel.is_fighter_down(i):
			extra += lines.line(i).full_tamer_taken
	return 1.0 + extra


func barrier_life() -> int:
	var total: float = 0.0
	for item: Placed in _of_kind(Kind.BARRIER):
		total += item.life
	return roundi(total)


## Le barriere assorbono il danno; dice quanto ne passa.
func absorb(damage: int) -> int:
	var left: int = damage
	for item: Placed in _of_kind(Kind.BARRIER):
		if left <= 0:
			break
		var taken: int = mini(left, ceili(item.life))
		item.life -= taken
		left -= taken
		if taken > 0:
			duel._interlocks.stopped()
		if item.life <= 0.0:
			placed.erase(item)
		_tick_state(item)
		if item.effect.damage > 0.0:
			_answer(item)
		if duel.is_over():
			return left
	duel.barrier_changed.emit(barrier_life())
	return left


## Il boss è andato a terra: i cristalli conficcati scoppiano.
func boss_fell() -> void:
	for item: Placed in _of_kind(Kind.CRYSTALS):
		placed.erase(item)
		var damage: int = _damage_of(item, item.effect.damage) * item.count
		duel.hurt_boss(damage, item.owner)
		duel.boss_state_damage.emit("%s ×%d" % [item.move.display_name, item.count], damage)
		duel.emit_boss_hp()
		if duel.is_over():
			return


## Fine del turno del boss. attacked: ha tirato almeno un attacco (se ha
## saltato il turno, quello che aspettava un suo turno aspetta ancora).
func end_boss_turn(attacked: bool) -> void:
	raging.clear()
	attack_cut = 0.0
	duel._interlocks.end_boss_turn(attacked)
	duel._wiles.end_boss_turn(attacked)
	if attacked:
		latched.clear()
		duel._help.end_brief_soaks()
		_ready_shells()
	for item: Placed in placed.duplicate():
		match item.kind:
			Kind.BARRIER:
				if attacked and not duel._passives.keeps(item) and not item.spared():
					placed.erase(item)
			Kind.PARRY_FOCUS, Kind.PARRY_SHOCK, Kind.TAMER_RIPOSTE, Kind.GUARD:
				if attacked and not item.effect.one_attack:
					_spend_turn(item)
			Kind.FLOOD, Kind.MIRRORS:
				_spend_turn(item)
			Kind.TRAP:
				if item.effect.turns > 0:
					_spend_turn(item)
			Kind.HIT_TOLL:
				if item.ticks > 0:
					if duel._passives.keeps(item) or item.spared():
						item.ticks = 0
					elif item.reopens:
						duel._interlocks.reopen(item)
					else:
						placed.erase(item)
	duel.barrier_changed.emit(barrier_life())


# --- Interfaccia ---

## Le cose in attesa, in parole, per il riquadro del boss.
func waiting() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for item: Placed in bursts:
		out.append("%s: %s al prossimo turno" % [item.move.display_name, "torna" if item.returned else "scoppia"])
	for item: Placed in placed:
		var title: String = item.move.display_name
		match item.kind:
			Kind.GUARD:
				if item.effect.one_attack:
					out.append("%s su %s: prossimo attacco −%d%%" % [title, duel.fighter_title(item.count) if item.count >= 0 else "domatore", roundi((1.0 - item.share) * 100.0)])
			Kind.STEP_IN when duel._targetable(item.owner):
				out.append("%s: %s davanti al domatore" % [title, duel.fighter_title(item.owner)])
			Kind.FLOOD:
				out.append(("%s: il segno torna ×%d (%d)" % [title, item.count, item.turns]) if item.count > 0 else "%s (%d)" % [title, item.turns])
			Kind.RETURN when item.grows:
				out.append("%s ×%d: germogliano al prossimo turno" % [title, item.count])
			Kind.MIRRORS:
				out.append("%s: le mosse dei compagni rimbalzano al %d%% (%d)" % [title, roundi(item.life * 100.0), item.turns])
			Kind.LINGER, Kind.RETURN, Kind.HEAL_LATER:
				out.append("%s (%d)" % [title, item.turns])
			Kind.CREATURES:
				out.append("%s ×%d (%d)" % [title, item.count, item.turns])
			Kind.CRYSTALS:
				out.append("%s ×%d" % [title, item.count])
			Kind.SOAK:
				if item.held > 0.0:
					out.append("%s: torneranno %d" % [title, _damage_of(item, item.damage * item.held / item.full)])
			Kind.TRAP, Kind.HIT_TOLL:
				if item.effect.turns > 0:
					out.append("%s (%d)" % [title, item.turns])
					continue
				out.append("%s: armata" % title + (" ×%d" % item.count if item.count > 1 else ""))
	if flowers > 0:
		out.append("denti di leone ×%d" % flowers)
	out.append_array(duel._reactions.notes())
	if torch != null:
		out.append("%s: la prossima mossa di un compagno lascia %s" % [torch.move.display_name, DuelStates.NAMES[torch.effect.tick_state]])
	if graft != null:
		out.append("Ciuffo: la prossima mossa di un compagno lascia %s" % DuelStates.NAMES[graft.effect.tick_state])
	if nectar != null:
		out.append("%s: la prossima mossa di un compagno %s" % [nectar.move.display_name, ClassData.percent(nectar.life)])
	if is_hooked():
		out.append("all'amo")
	out.append_array(duel._fruits.waiting())
	out.append_array(duel._wiles.waiting())
	out.append_array(duel._bouts.waiting())
	out.append_array(duel._kin.waiting())
	out.append_array(duel._troupe.waiting())
	out.append_array(duel._shore.waiting())
	out.append_array(duel._duet.waiting())
	if next_cut > 0.0:
		out.append("prossimo attacco: −%d%%" % roundi(next_cut * 100.0))
	if latch_cut() > 0.0:
		out.append("gli stanno attaccati: −%d%%" % roundi(latch_cut() * 100.0))
	if exposed_uses > 0:
		out.append("scoperto" + (" ×%d" % exposed_uses if exposed_uses > 1 else ""))
	return out


# Quanto tolgono agli attacchi del boss quelli che gli stanno attaccati e sono in piedi.
func latch_cut() -> float:
	var left: float = 1.0
	for fighter: int in latched:
		if not duel.is_fighter_down(fighter):
			left *= 1.0 - latched[fighter]
	return 1.0 - left


func emit_waiting() -> void:
	duel.waiting_changed.emit(waiting())


# --- Attrezzi ---

# Una copia dell'elenco: chi la scorre può togliere cose da "placed".
func _of_kind(kind: DuelMoveEffect.Kind) -> Array[Placed]:
	var out: Array[Placed] = []
	for item: Placed in placed:
		if item.kind == kind:
			out.append(item)
	return out


func _tick_state(item: Placed) -> void:
	if item.effect.tick_state != TypeData.ElementState.NONE:
		states.apply(item.effect.tick_state, item.effect.tick_amount, false, 0, 0.0, item.affinity)
		duel._passives.left_by(item.owner, item.effect.tick_state)
		duel._emit_states()


func _spend_turn(item: Placed) -> void:
	item.ticks += 1
	if duel._passives.keeps(item):
		return
	item.turns -= 1
	if item.turns <= 0:
		placed.erase(item)

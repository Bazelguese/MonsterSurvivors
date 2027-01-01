class_name DuelInterventions
extends RefCounted
## Gli interventi nel turno del boss (docs/PIANO_INTERVENTI.md): il boss annuncia
## un attacco, e un mostro lo aiuta a finire meglio con una sua mossa. Qui
## stanno i conti (plan_of, predict), cosa succede quando un mostro interviene
## (commit), a ogni colpo (hit_thrown, hit_taken) e a fine attacco (settle), e
## quello che resta per gli attacchi dopo.
## È un pezzo del sistema Duello, come DuelMoves: lo crea DuelSystem, che tiene
## turni e segnali, e ne usa le parti interne. Nessuna regola guarda il nome di
## una mossa: cosa fa sta nei dati (DuelIntervention, DuelInterventionPart).

const Kind = DuelInterventionPart.Kind
const Span = DuelInterventionPart.Span
const Who = DuelInterventionPart.Who
const When = DuelMoveBonus.When
## NOTCHES con questo count: le toglie tutte, quante che siano, e non ne chiede.
const ALL_NOTCHES: int = -99


## Un intervento coi numeri di adesso. Senza mossa (fighter -1) è "incassa".
class Plan:
	var fighter: int = -1
	var choice: int = 0
	var move: TechniqueData
	## La vita dei mostri quando si sceglie (Compagnone: chi è messo peggio).
	var lives: PackedFloat32Array = PackedFloat32Array()
	var element: TypeData
	var data: DuelIntervention
	## Quanto vale (1.5 = una volta e mezza).
	var factor: float = 1.0
	## L'Affinità di chi interviene: protegge, cura e lascia stati più forti.
	var affinity: float = 1.0
	## Le riduzioni sommate di questo attacco.
	var cut: float = 0.0
	## Quelle che valgono solo per questo attacco: con tanta Area ne resta un pezzo.
	var fading: float = 0.0
	## Chi interviene prende il colpo al posto del bersaglio.
	var takes: bool = false
	var lost_last: int = 0
	var lost_first: int = 0
	var holds: bool = false
	## La riduzione che vale solo per il domatore, quando l'attacco prende tutti.
	var tamer_cut: float = 0.0
	var split: float = 0.0
	var thorns: float = 0.0
	## Danno al boss a fine attacco, e a ogni colpo che tira.
	var damage: int = 0
	var hit_damage: int = 0
	## Lo scudo che restituisce: il danno a scudo finito, quanto scudo è (parte della vita
	## di chi copre), e quanta parte ne è stata usata (la somma di chi copre, fino a 1).
	var gives_back: int = 0
	var shell: float = 0.0
	var held: float = 0.0
	## I pezzi che valgono (quelli con la condizione falsa non ci sono).
	var parts: Array[DuelInterventionPart] = []
	## Gli incastri con gli stati del boss, e quanto valgono le cure.
	var locks: Array[InterlockData] = []
	var heal: float = 1.0
	## Vita in più oltre a quella scritta, per quello che la cura si prende (le cariche).
	var heal_more: float = 0.0
	## Come lascia il boss per il turno dopo (null = niente).
	var opening: DuelOpeningData


	func locked(state: TypeData.ElementState) -> bool:
		return DuelInterlocks.find(locks, state)


## Come finirà un attacco.
class Outcome:
	## Vita persa e scudo ricevuto, per bersaglio (0 = domatore, i+1 = mostro i).
	var losses: Dictionary[int, int] = {}
	var shields: Dictionary[int, int] = {}
	var heals: Dictionary[int, int] = {}
	## Chi cade (0 = il domatore).
	var falls: PackedInt32Array = PackedInt32Array()
	## Chi resterebbe in piedi perdendo la corazza (Duro a cadere), i pezzi pronti (la planaria) o la coda (il geco).
	var shed: Array[int] = []
	var boss_damage: int = 0
	## La medusa che si salva, o salva il domatore, tornando piccola (-1 = no).
	var rescuer: int = -1
	## L'ultima salvezza: il domatore resterebbe in piedi con 1 di vita.
	var stands: bool = false
	## Il boss andrà a terra.
	var topples: bool = false
	## Chi divide il colpo con un compagno che cadrebbe (Mal comune; -1 = nessuno).
	var sharer: int = -1
	## Chi cadrebbe, ma si rialza a fine turno (Innesto; -1 = nessuno).
	var regrows: int = -1
	## Vita tolta ai mostri dai colpi del boss (Joined at the Hip gliene rende una parte).
	var wounds: float = 0.0
	## Almeno un colpo arriva sul domatore, scudi a parte: butta giù un piano del castello.
	var reaches_tamer: bool = false
	## Il colpo arriva sul boss, quindi lascia il segno o fa reazione.
	var touches: bool = false
	## Quanti colpi arrivano davvero.
	var hits: int = 0
	## Al buio: come finirebbe per ognuno che può essere puntato, se si copre lui. In losses e falls c'è
	## il peggio di ognuno.
	var cases: Dictionary[int, Outcome] = {}


	func total() -> int:
		var out: int = 0
		for who: int in losses:
			out += losses[who]
		return out


## Una voce della scelta: "incassa" o una mossa.
class Row:
	const NOT_ASKED: int = -1
	const GO_BACK: int = -2
	var title: String = ""
	var element: TypeData
	## DuelIntervention.Style, o -1 per "incassa".
	var style: int = -1
	var text: String = ""
	## Se colpisce il boss: 1 sulla debolezza, -1 se resiste.
	var matchup: int = 0
	var usable: bool = true
	## Perché non si può usare.
	var reason: String = ""
	## Chi interviene ha già agito nel round: vale di meno (force = quanto).
	var halved: bool = false
	var force: float = 1.0
	var outcome: Outcome
	## Al buio, nella seconda scelta: chi si copre (0 = domatore, i+1), GO_BACK = indietro.
	var cover: int = NOT_ASKED
	## Al buio: scelta questa, si dice anche chi coprire.
	var asks: bool = false
	## La reazione che farebbe: [nome, cosa succede, prezzo], una dopo l'altra (vuoto = nessuna).
	var reaction: PackedStringArray = PackedStringArray()
	## Come lascerebbe il boss per il turno dopo (null = niente), e chi può approfittarne.
	var opening: DuelOpeningData
	var opening_text: String = ""


var duel: DuelSystem
var moves: DuelMoves
## L'intervento sull'attacco in corso ("incassa" se nessuno).
var plan: Plan = Plan.new()
## Chi il boss ha puntato, anche se il colpo lo prende un altro (0 = domatore, i+1).
var aimed: int = 0
## Chi è intervenuto in questo turno del boss, in ordine.
var done: PackedInt32Array = PackedInt32Array()
## Quanti possono intervenire una seconda volta.
var again: int = 0
## Chi l'ha permesso (lui no).
var _again_by: int = -1
var _in_boss_turn: bool = false
## Il prossimo intervento vale tante volte.
var next_factor: float = 1.0
## Riduzioni: dell'attacco dopo, di questo attacco (da quello prima), del turno.
var next_cut: float = 0.0
var carried_cut: float = 0.0
var turn_cut: float = 0.0
## Chi prende anche gli attacchi che restano, e quanto meno.
var taker: int = -1
var taker_cut: float = 0.0
## Danni che tornano a ogni attacco che resta: {plan, damage}.
var turn_damages: Array[Dictionary] = []
## Un colpo di Squilibrio è già arrivato dagli interventi in questo turno.
var pushed: bool = false
## Scudi che assorbono, per bersaglio (0 = domatore, i+1 = mostro i).
var soak: PackedFloat32Array = PackedFloat32Array()
# Scudi che finiscono col turno del boss: bersaglio -> quanto ne aveva prima.
var _brief: Dictionary[int, float] = {}
## Quelli che durano un turno in più (Si ricordano tutto).
var _longer: Dictionary[int, bool] = {}
## Per il turno del giocatore dopo, per mostro: sconto e danno in più.
var cheaper: PackedFloat32Array = PackedFloat32Array()
var stronger: PackedFloat32Array = PackedFloat32Array()
## Per quanti altri turni resta più forte (incastro).
var _stronger_more: PackedByteArray = PackedByteArray()
## La vita di ognuno all'inizio dell'attacco.
var _lives_at_start: PackedFloat32Array = PackedFloat32Array()
## Chi riceve scudi e cure di questo attacco: anche chi nel frattempo cade.
var _helped: PackedInt32Array = PackedInt32Array()
## Quanti colpi veri aveva l'attacco, e quali sono persi.
var _lost_hits: Dictionary = {}


## Chi sta finendo il suo intervento adesso (-1 = nessuno).
var settler: int = -1


func _init(system: DuelSystem, duel_moves: DuelMoves, fighters: int) -> void:
	duel = system
	moves = duel_moves
	soak.resize(fighters + 1)
	cheaper.resize(fighters)
	stronger.resize(fighters)
	_stronger_more.resize(fighters)


# --- I turni ---

func begin_boss_turn() -> void:
	_in_boss_turn = true
	done.clear()
	again = 0
	_again_by = -1
	turn_cut = 0.0
	taker = -1
	turn_damages.clear()
	pushed = false
	cheaper.fill(0.0)
	for i: int in stronger.size():
		if _stronger_more[i] > 0:
			_stronger_more[i] -= 1
		else:
			stronger[i] = 0.0


## Comincia un attacco su target (0 = domatore, i+1 = mostro i).
func begin_attack(target: int) -> void:
	plan = Plan.new()
	aimed = target
	carried_cut = next_cut
	next_cut = 0.0
	_helped = duel._blows.standing() if duel._blows.shields_all() else PackedInt32Array([target])
	_lives_at_start.clear()
	for each: int in soak.size():
		_lives_at_start.append(_life_of(each))
	_lost_hits.clear()


func end_boss_turn() -> void:
	_in_boss_turn = false
	turn_cut = 0.0
	taker = -1
	turn_damages.clear()


func in_boss_turn() -> bool:
	return _in_boss_turn


## Quanto fa di più il mostro nel turno del giocatore (Bloodlust).
func turn_multiplier(fighter: int) -> float:
	return 1.0 if _in_boss_turn else 1.0 + stronger[fighter]


# --- Chi può, e cosa farebbe ---

## Il mostro esce per il cambio: il suo scudo e quello che gli avevano dato finiscono.
func fighter_left(fighter: int) -> void:
	drop_soak(fighter + 1)
	cheaper[fighter] = 0.0
	stronger[fighter] = 0.0
	_stronger_more[fighter] = 0


## Vero se il mostro può intervenire su questo attacco.
func can(fighter: int) -> bool:
	return is_able(fighter) and not duel._reactions.outruns(fighter) and not duel._fruits.is_tired(fighter) and (not done.has(fighter) or (again > 0 and fighter != _again_by) or duel._passives.helps_twice(fighter))


## Vero se il mostro è in campo e ha una mossa con cui intervenire.
func is_able(fighter: int) -> bool:
	return duel._targetable(fighter) and not moves.lines.holds_help(fighter) and not moves.latched.has(fighter) and not moves.raging.has(fighter) and duel._setup.fighters[fighter].moves.any(func(move: TechniqueData) -> bool: return not _is_attack_only(move))


# Vero se la mossa serve solo ad attaccare: nel turno del boss resta spenta.
func _is_attack_only(move: TechniqueData) -> bool:
	var version: DuelMoveData = moves.version_of(move)
	return version != null and version.attack_only


func of_move(move: TechniqueData) -> DuelIntervention:
	var version: DuelMoveData = moves.version_of(move)
	return version.intervention if version != null and version.intervention != null else duel.config.default_intervention


## Le voci del mostro: "incassa", poi una per mossa (gli stessi numeri del turno
## del giocatore).
func rows(fighter: int) -> Array[Row]:
	if duel._blows.spread != DuelBlows.Spread.HIDDEN:
		return _rows_now(fighter)
	# Le frasi non devono tradire chi sta puntando: si scrivono come se fosse il domatore.
	return _as_if(0, 0, _rows_now.bind(fighter))


func _rows_now(fighter: int) -> Array[Row]:
	var out: Array[Row] = []
	var none: Row = Row.new()
	none.title = "Incassa"
	none.text = "Nessuno interviene: chi non è ancora intervenuto resta libero per i prossimi attacchi."
	var hidden: bool = duel._blows.spread == DuelBlows.Spread.HIDDEN
	if hidden:
		none.text = "Nessuno interviene: il colpo arriva intero, su chiunque sia."
	var grazed: float = duel._stats.graze(aimed) if not hidden else 0.0
	if grazed > 0.0:
		var quick: DuelFighter = duel._setup.fighters[aimed - 1]
		none.text = "%s è veloce e lo prende di striscio: −%d%%. Nessuno interviene." % [quick.monster.name_at(duel.fighter_stage(aimed - 1) - 1), roundi(grazed * 100.0)]
	none.outcome = _outcome_of(fighter, 0)
	out.append(none)
	var list: Array[TechniqueData] = duel._setup.fighters[fighter].moves
	for k: int in list.size():
		var made: Plan = plan_of(fighter, k + 1)
		var row: Row = Row.new()
		row.title = list[k].display_name
		row.element = made.element
		if _is_attack_only(list[k]):
			row.text = "Serve ad attaccare: nel turno del boss non si usa."
			row.reason = blocked(made)
			row.outcome = _outcome_of(fighter, 0)
			row.usable = false
			out.append(row)
			continue
		row.style = made.data.style
		row.text = made.data.text
		row.halved = duel.help_factor(fighter) < 1.0 and _has_numbers(made)
		row.force = duel.help_factor(fighter)
		row.text = _own_text(row.text, made)
		var stays: int = roundi(made.fading * duel._stats.cover(fighter) * 100.0)
		if stays > 0:
			row.text += " All'attacco dopo resta −%d%%." % stays
		for lock: InterlockData in made.locks:
			row.text += " %s." % duel._interlocks.help_text_of(lock)
		row.reason = blocked(made)
		row.usable = row.reason.is_empty()
		row.outcome = _outcome_of(fighter, k + 1)
		row.asks = hidden and needs_cover(made)
		row.opening = made.opening
		if made.opening != null:
			row.opening_text = _who_closes(made)
		if row.outcome.touches and _reacts():
			_ready_blow(made)
			row.reaction = duel.reaction_cards(made.element, fighter)
		row.matchup = duel._matchup(made.element) if row.outcome.boss_damage > 0 and made.damage + made.hit_damage + made.gives_back > 0 else 0
		out.append(row)
	return out


# --- Al buio ---

# Fa un conto come se si coprisse covered e il boss puntasse truth, poi rimette tutto com'era.
func _as_if(covered: int, truth: int, what: Callable) -> Variant:
	var was: Array = [aimed, duel._blows.drawn[0]]
	aimed = covered
	duel._blows.drawn.fill(truth)
	var out: Variant = what.call()
	aimed = was[0]
	duel._blows.drawn.fill(was[1])
	return out


# Come finirebbe con la mossa choice di fighter (0 = nessuno interviene). Al buio c'è un caso per ognuno
# che può essere puntato, se si copre quello giusto.
func _outcome_of(fighter: int, choice: int) -> Outcome:
	if duel._blows.spread != DuelBlows.Spread.HIDDEN:
		return predict(plan_of(fighter, choice) if choice > 0 else Plan.new())
	var out: Outcome = Outcome.new()
	for who: int in duel._blows.in_sight():
		var one: Outcome = guess(fighter, choice, who, who)
		out.cases[who] = one
		out.hits = maxi(out.hits, one.hits)
		out.boss_damage = maxi(out.boss_damage, one.boss_damage)
		out.topples = out.topples or one.topples
		out.stands = out.stands or one.stands
		for hurt: int in one.losses:
			out.losses[hurt] = maxi(out.losses.get(hurt, 0), one.losses[hurt])
		for fallen: int in one.falls:
			if not out.falls.has(fallen):
				out.falls.append(fallen)
	return out


## Come finisce se si copre covered e il boss puntava truth.
func guess(fighter: int, choice: int, covered: int, truth: int) -> Outcome:
	return _as_if(covered, truth, func() -> Outcome: return predict(plan_of(fighter, choice) if choice > 0 else Plan.new())) as Outcome


## Vero se serve dire chi si copre: protegge, cura o rinforza il bersaglio.
func needs_cover(made: Plan) -> bool:
	return made.parts.any(func(part: DuelInterventionPart) -> bool:
		match part.kind:
			Kind.CUT:
				return part.span != Span.NEXT
			Kind.TAKE, Kind.LOSE_HITS, Kind.HOLD, Kind.SPLIT, Kind.SHIELD, Kind.STRONGER, Kind.CHEAPER:
				return true
			Kind.HEAL, Kind.TURN_BACK:
				return part.who == Who.TARGET
			Kind.EFFECT:
				return part.effect.kind == DuelMoveEffect.Kind.HEAL_LATER
		return false)


## La seconda scelta al buio: chi coprire con la mossa choice di fighter. L'ultima voce torna indietro.
func covers(fighter: int, choice: int) -> Array[Row]:
	var out: Array[Row] = []
	var made: Plan = plan_of(fighter, choice)
	var able: PackedInt32Array = duel._blows.in_sight()
	for who: int in able:
		var row: Row = Row.new()
		row.cover = who
		if who == 0:
			row.title = "Domatore"
		else:
			var monster: MonsterData = duel._setup.fighters[who - 1].monster
			row.title = monster.name_at(duel.fighter_stage(who - 1) - 1)
			row.element = monster.primary_type
		row.outcome = guess(fighter, choice, who, who)
		var worst: int = 0
		for truth: int in able:
			if truth != who:
				worst = maxi(worst, guess(fighter, choice, who, truth).total())
		row.text = "Vale solo se il boss punta %s. Se no va a vuoto, e si perde fino a −%d." % ["il domatore" if who == 0 else row.title, worst]
		out.append(row)
	var back: Row = Row.new()
	back.title = "Indietro"
	back.text = "Torna a scegliere chi interviene, e come."
	back.cover = Row.GO_BACK
	back.outcome = Outcome.new()
	out.append(back)
	return out


func is_boss_turn() -> bool:
	return _in_boss_turn


## Vero se qualcuno prende tutti gli attacchi che restano nel turno.
func has_taker() -> bool:
	return taker >= 0 and not duel.is_fighter_down(taker)


# Vero se l'intervento ha qualcosa che la forza di chi lo fa cambia: danno tolto
# o fatto, cure, scudi.
func _has_numbers(made: Plan) -> bool:
	for part: DuelInterventionPart in made.parts:
		match part.kind:
			Kind.CUT, Kind.TAKE, Kind.DAMAGE, Kind.BOSS_LIFE, Kind.SHIELD, Kind.HEAL, Kind.TURN_BACK:
				return true
			Kind.HOLD:
				if aimed == 0:
					return true
			Kind.EFFECT:
				if part.effect.damage > 0.0 or part.effect.kind == DuelMoveEffect.Kind.HEAL_LATER:
					return true
	return false


## Perché l'intervento non si può usare (vuoto = si può).
func blocked(made: Plan) -> String:
	if _is_attack_only(made.move):
		return "non in difesa"
	for part: DuelInterventionPart in made.parts:
		if part.kind == Kind.TAMER_COST and duel._tamer_hp <= roundi(duel._tamer_max_hp * part.amount):
			return "il domatore non può pagare il prezzo"
		if part.kind == Kind.NOTCHES and part.count > ALL_NOTCHES and moves.lines.line(made.fighter) != null and moves.lines.value(made.fighter) < -part.count:
			return "serve %s" % moves.lines.line(made.fighter).counted(-part.count)
	return ""


## L'intervento del mostro fighter con la mossa choice, coi numeri di adesso.
func plan_of(fighter: int, choice: int) -> Plan:
	var made: Plan = Plan.new()
	made.fighter = fighter
	made.choice = choice
	made.lives = duel._life.duplicate()
	made.move = duel._setup.fighters[fighter].moves[choice - 1]
	made.element = made.move.type if made.move.type != null else duel._setup.fighters[fighter].monster.primary_type
	made.data = of_move(made.move)
	made.factor = next_factor * duel.help_factor(fighter)
	made.affinity = duel._stats.affinity(fighter)
	var special: bool = duel.is_special()
	for part: DuelInterventionPart in made.data.parts:
		if duel.fighter_stage(fighter) < part.from_stage:
			continue
		var number: int = count_of(part.bonus, made) if part.bonus != null else 0
		var holds: bool = part.bonus != null and number >= part.bonus.at_least
		if part.only_if and not holds:
			continue
		made.parts.append(part)
		var amount: float = part.amount
		if holds and not part.only_if:
			amount = (amount + part.bonus.per_count * number) * (1.0 + part.bonus.multiply)
		match part.kind:
			Kind.CUT:
				if part.span != Span.NEXT:
					made.cut += _firm(amount, made)
					made.fading += _firm(amount, made) if part.span == Span.NOW else 0.0
			Kind.TAKE:
				# L'attacco speciale non si prende al posto del domatore.
				# Una spazzata nemmeno: chi si mette davanti a tutti la frena per tutti.
				made.takes = not special and not duel._blows.shields_all()
				made.cut += _firm(amount, made)
				made.fading += _firm(amount, made) if part.span != Span.REST else 0.0
			Kind.LOSE_HITS:
				if part.from_first:
					made.lost_first += part.count
				else:
					made.lost_last += part.count
			Kind.HOLD:
				if duel._blows.shields_all():
					made.holds = true
					made.tamer_cut += _firm(duel.config.hold_on_tamer_cut, made)
				elif aimed == 0:
					made.cut += _firm(duel.config.hold_on_tamer_cut, made)
					made.fading += _firm(duel.config.hold_on_tamer_cut, made)
				else:
					made.holds = true
			Kind.HEAL:
				made.heal_more += amount - part.amount
			Kind.SPLIT:
				made.split = 0.0 if special or duel._blows.shields_all() else amount
			Kind.THORNS:
				made.thorns = amount
			Kind.GIVE_BACK:
				made.gives_back = moves.damage_now(amount * made.factor, moves.power_of(fighter, choice), made.element)
			Kind.REFLECT:
				# Un pezzo di quello che l'attacco farebbe al bersaglio, se nessuno lo fermasse.
				made.damage += roundi(duel.hit_size(aimed, 1.0) * guarded_hits().size() * amount * made.factor)
			Kind.SHIELD:
				made.shell = amount * made.affinity * made.factor * _spread()
			Kind.BOSS_LIFE:
				made.damage += roundi(duel._boss_max_hp * amount * made.factor)
			Kind.DAMAGE:
				var each: int = moves.damage_now(amount * made.factor, moves.power_of(fighter, choice), made.element)
				if part.span == Span.EACH_HIT:
					made.hit_damage += each
				else:
					made.damage += each * _strikes(part, number if holds else 0)
	made.opening = _opening_of(made)
	made.locks = duel._interlocks.of_plan(made)
	made.heal = duel._interlocks.heal_times(made.locks)
	return made


# Difese che preparano (docs/DESIGN.md): chi è rimasto fermo, difendendo, lascia il boss
# aperto per il turno dopo, secondo l'etichetta.
func _opening_of(made: Plan) -> DuelOpeningData:
	var config: DuelConfig = duel.config
	var foot: DuelOpeningData = duel._wiles.opening_after(made)
	if foot != null:
		return foot
	if not config.preparations or not config.guard_on() or duel._acted[made.fighter] == 1 or made.data.style >= config.help_openings.size():
		return null
	return config.help_openings[made.data.style]


# Chi, nel turno dopo, ha una chiusura che vuole il boss proprio così.
func _who_closes(made: Plan) -> String:
	var found: PackedStringArray = PackedStringArray()
	for i: int in duel._setup.fighters.size():
		if i == made.fighter or duel.is_fighter_down(i):
			continue
		for move: TechniqueData in duel._setup.fighters[i].moves:
			var version: DuelMoveData = moves.version_of(move)
			if version != null and version.role == DuelMoveData.Role.CLOSE and version.opening == made.opening:
				found.append("%s di %s (%s)" % [move.display_name, duel.fighter_title(i), ClassData.percent(duel.config.closing_bonus * duel._stats.reach(i))])
	if found.is_empty():
		return "Resta così per tutto il tuo turno, ma nessun compagno in campo ha una mossa che chiude su questo."
	return "Resta così per tutto il tuo turno: può chiudere %s." % " o ".join(found.slice(0, 2))


# Vero se un colpo dato in difesa fa reazione.
func _reacts() -> bool:
	return duel.config.help_reacts and duel._reactions.is_on()


# Le reazioni sanno chi sta colpendo, e con che mossa.
func _ready_blow(made: Plan) -> void:
	var version: DuelMoveData = moves.version_of(made.move)
	var strikes: bool = version != null and version.strikes()
	duel._reactions.casting(made.fighter, made.choice, moves.launch_now(made.fighter, version) if strikes else null, false, strikes)


# La frase dell'intervento coi numeri di chi lo fa: con più Affinità "−50%" diventa "−65%".
# Restano quelli a forza piena: se ha già agito lo dice la schermata.
func _own_text(text: String, made: Plan) -> String:
	if is_equal_approx(made.affinity, 1.0) and is_equal_approx(made.heal, 1.0):
		return text
	var from: int = 0
	for part: DuelInterventionPart in made.parts:
		var share: float = part.amount
		match part.kind:
			Kind.CUT, Kind.TAKE:
				share = DuelStats.firm(part.amount, made.affinity)
			Kind.SHIELD, Kind.STRONGER:
				share = part.amount * made.affinity
			Kind.HEAL:
				share = part.amount * made.affinity * made.heal
			Kind.TURN_BACK:
				share = minf(part.amount * made.affinity * made.heal, 1.0)
			_:
				continue
		var old: String = "%d%%" % roundi(part.amount * 100.0)
		var at: int = text.find(old, from)
		if at < 0:
			at = text.find(old)
		if at < 0:
			continue
		var now: String = "%d%%" % roundi(share * 100.0)
		text = text.substr(0, at) + now + text.substr(at + old.length())
		from = at + now.length()
		if part.kind == Kind.HEAL and part.bonus != null and part.bonus.per_count > 0.0:
			# Anche il pezzo in più per ogni cosa contata.
			var step: String = "%d%%" % roundi(part.bonus.per_count * 100.0)
			at = text.find(step, from)
			if at >= 0:
				text = text.substr(0, at) + "%d%%" % roundi(part.bonus.per_count * made.affinity * made.heal * 100.0) + text.substr(at + step.length())
	return text


# Una riduzione coi numeri di chi interviene: con più Affinità ferma di più, senza
# arrivare a tutto; chi ha già agito ne fa solo una parte.
func _firm(amount: float, made: Plan) -> float:
	return DuelStats.firm(amount, made.affinity) * made.factor


# In quanti colpi si divide il danno del pezzo.
func _strikes(part: DuelInterventionPart, number: int) -> int:
	var strikes: int = part.count
	if part.chain:
		return clampi(moves.states.distinct(), duel.config.chain_min_hits, duel.config.chain_max_hits)
	if part.bonus != null and number > 0:
		strikes += part.bonus.hits_per_count * number + part.bonus.extra_hits
	return clampi(strikes, 0, maxi(duel.config.hits_max, 1))


## Quanto conta adesso la condizione di un pezzo.
func count_of(bonus: DuelMoveBonus, made: Plan) -> int:
	var number: int = 0
	match bonus.when:
		When.SINGLE_HIT:
			number = 1 if guarded_hits().size() == 1 else 0
		When.MANY_HITS:
			number = guarded_hits().size() if guarded_hits().size() > 1 else 0
		When.FIRST_INTERVENTION:
			number = 1 if done.is_empty() else 0
		When.INTERVENED:
			number = done.size()
		When.LAST_ATTACK:
			number = 1 if duel._attacks_left <= 0 else 0
		When.CREATURES:
			number = moves.creatures()
		_:
			return moves.count_of(bonus, made.fighter, made.element)
	return mini(number, bonus.maximum) if bonus.maximum > 0 else number


## I colpi dell'attacco che il boss non si dà da solo.
func real_hits() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for hit: int in duel._impacts.size():
		if not duel.hits_itself(hit) and not duel._reactions.misses(hit):
			out.append(hit)
	return out


## Quelli che un intervento può fermare: nei pugni a caso solo quelli sul bersaglio, al buio solo se è quello coperto.
func guarded_hits() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for hit: int in real_hits():
		if duel._blows.is_guarded(hit):
			out.append(hit)
	return out


## Chi riceve quello che un intervento dà al bersaglio (scudi, cure): tutti, se l'attacco prende tutti.
func helped() -> PackedInt32Array:
	return _helped if duel._blows.shields_all() else PackedInt32Array([aimed])


## Lo stesso, col compagno che Compagnone fa aiutare insieme al bersaglio.
func helped_by(made: Plan) -> PackedInt32Array:
	var out: PackedInt32Array = helped()
	var mate: int = duel._passives.shares_help(aimed, made.fighter, DuelMoveEffect.Kind.HEAL, made.lives) if not duel._blows.shields_all() else -1
	if mate >= 0:
		out.append(mate)
	return out


# Quanto ne riceve ognuno.
func _spread() -> float:
	return duel.config.spread_help if duel._blows.shields_all() else 1.0


func _lost_of(made: Plan) -> Dictionary:
	var hits: PackedInt32Array = guarded_hits()
	var out: Dictionary = {}
	for k: int in mini(made.lost_first, hits.size()):
		out[hits[k]] = true
	for k: int in mini(made.lost_last, hits.size()):
		out[hits[hits.size() - 1 - k]] = true
	return out


## Che parte del colpo passa con l'intervento made: le riduzioni dello stesso
## attacco si sommano, fino al tetto. who = chi prende il colpo (-1 = il bersaglio).
func share_of(made: Plan, who: int = -1) -> float:
	var total: float = carried_cut + turn_cut
	if who < 0 or duel._blows.covers(who, hit_by(made)):
		total = made.cut + carried_cut + turn_cut
		if _taker_steps_in(made):
			total += taker_cut
	if who == 0:
		total += made.tamer_cut
	if duel.attack_index() == 0 and duel.boss_is_slow():
		total += duel.slow_cut()
	var passes: float = 1.0 - clampf(total, 0.0, duel.config.special_cut_max if duel.is_special() else duel.config.cut_max)
	# Chi è svelto prende di striscio il primo attacco del turno contro di lui.
	return passes * (1.0 - duel._stats.graze(who if who >= 0 else hit_by(made)))


# Vero se a prendere i colpi è chi si è messo in mezzo per tutto il turno.
func _taker_steps_in(made: Plan) -> bool:
	return not made.takes and taker >= 0 and not duel.is_special() and not duel._blows.shields_all() and not duel.is_fighter_down(taker)


## Chi prende i colpi (0 = domatore, i+1 = mostro i).
func hit_by(made: Plan) -> int:
	if made.takes:
		return made.fighter + 1
	return taker + 1 if _taker_steps_in(made) else aimed


## Come finirebbe l'attacco con l'intervento made, senza toccare niente.
func predict(made: Plan) -> Outcome:
	var out: Outcome = Outcome.new()
	var taking: int = hit_by(made)
	var lost_hits: Dictionary = _lost_of(made)
	var left: Dictionary[int, float] = {taking: _life_of(taking)}
	var walls: float = moves.barrier_life()
	var soaks: PackedFloat32Array = soak.duplicate()
	# Chi ha lo scudo intero: ferma il primo colpo che gli arriva.
	var covered: Dictionary[int, bool] = {}
	for each: int in soak.size():
		covered[each] = duel.has_shield(each)
	var cushion: float = duel._relics.cushion()
	# L'ultima salvezza viene dopo la medusa.
	var stand: bool = duel.can_stand() and (duel._rescuer() < 0 or duel._passives.guarded() != 0)
	var guards: PackedFloat32Array = duel._fruits.cushions()
	# Lascia correre: il primo colpo sul domatore.
	var passer: int = duel._quartet.passer()
	# Quanta parte dello scudo di chi interviene finisce usata.
	var held: float = 0.0
	for part: DuelInterventionPart in made.parts:
		if part.kind == Kind.SHIELD:
			for target: int in helped_by(made):
				var added: float = _shield_size(target, part.amount * made.affinity * made.factor * _spread())
				out.shields[target] = roundi(added)
				if part.before:
					soaks[target] += added
		elif part.kind == Kind.SELF_COST:
			_lose(out, left, made.fighter + 1, part.amount, true)
		elif part.kind == Kind.TAMER_COST:
			_lose(out, left, 0, roundi(duel._tamer_max_hp * part.amount), true)
	# Il prezzo di chi interviene non è un colpo del boss.
	out.wounds = 0.0
	for hit: int in real_hits():
		if lost_hits.has(hit):
			continue
		out.hits += 1
		var victims: PackedInt32Array = duel._blows.victims(hit, taking)
		# In piedi con 1: il resto dell'attacco non gli fa niente.
		if out.stands and victims[-1] == 0:
			continue
		# L'attacco caricato prende anche gli altri.
		for other: int in duel._rule.swept(victims[-1]):
			if covered[other]:
				covered[other] = false
				continue
			var blow: float = _before_guard(other, soaks[other], duel._rule.swept_damage(other))
			var kept: float = minf(soaks[other], blow) if blow > 0.0 else 0.0
			blow = absf(blow)
			soaks[other] -= kept
			held += _shell_part(made, other, kept)
			_lose(out, left, other, blow - kept, false)
		for who: int in victims:
			# Nel vapore il domatore non lo trova.
			if who == 0 and duel._reactions.hides_tamer():
				continue
			# Chi è già caduto non lo prende più.
			if who > 0 and left.get(who, _life_of(who)) <= 0.0 and victims.size() == 1 and duel._blows.spread != DuelBlows.Spread.ONE:
				continue
			var damage: float = duel.hit_size(who, share_of(made, who))
			out.reaches_tamer = out.reaches_tamer or (who == 0 and damage > 0.0)
			if who == 0 and cushion < 1.0 and not covered[who]:
				damage = roundf(damage * cushion)
				cushion = 1.0
			if who == 0 and damage > 0.0 and not covered[who] and not guards.is_empty():
				damage = roundf(damage * guards[0])
				guards.remove_at(0)
			var full: float = damage
			# Prima si consuma il muro, poi gli scudi.
			var walled: float = minf(walls, damage)
			walls -= walled
			damage -= walled
			if covered[who] and damage > 0.0:
				covered[who] = false
				continue
			damage = _before_guard(who, soaks[who], damage)
			var soaked: float = minf(soaks[who], damage) if damage > 0.0 else 0.0
			damage = absf(damage)
			soaks[who] -= soaked
			held += _shell_part(made, who, soaked)
			damage -= soaked
			if who == 0 and damage > 0.0 and passer >= 0:
				damage = roundf(damage * duel._quartet.passes_share(passer))
				passer = -1
			if who == 0 and stand and damage > 0.0 and damage >= left.get(0, _life_of(0)):
				out.stands = true
				stand = false
			# Messa a terra: ne prende una parte uguale ognuno.
			var others: PackedInt32Array = PackedInt32Array(Array(duel._kin.splits(who - 1)).filter(func(mate: int) -> bool: return left.get(mate + 1, _life_of(mate + 1)) > 0.0)) if damage > 0.0 else PackedInt32Array()
			damage = roundf(roundf(damage) / (others.size() + 1)) if not others.is_empty() else damage
			for mate: int in others:
				_lose(out, left, mate + 1, damage, false)
			_lose(out, left, who, damage, (who == 0 and out.stands) or (made.holds and (who == aimed or (who > 0 and duel._blows.shields_all()))))
			if made.split > 0.0 and made.fighter + 1 != who and duel._blows.covers(who, taking):
				_lose(out, left, made.fighter + 1, _split_size(made), false)
			if (made.takes or duel._blows.shields_all()) and made.thorns > 0.0 and who == made.fighter + 1:
				out.boss_damage += roundi(full * made.thorns)
	for part: DuelInterventionPart in made.parts:
		if part.kind == Kind.HEAL or part.kind == Kind.TURN_BACK:
			for target: int in _healed(part, made):
				var amount: float = _max_of(target) * (part.amount + made.heal_more) * made.affinity * made.heal * (_spread() if part.who == Who.TARGET else 1.0) if part.kind == Kind.HEAL else float(out.losses.get(target, 0)) * minf(part.amount * made.affinity * made.heal, 1.0)
				var revived: bool = part.kind == Kind.TURN_BACK and out.falls.has(target) and target > 0 and _others_stand(target - 1)
				if revived:
					out.falls.remove_at(out.falls.find(target))
				if part.kind == Kind.HEAL and left.get(target, _life_of(target)) <= 0.0:
					continue
				var room: float = _max_of(target) - left.get(target, _life_of(target))
				# Niente sprechi: quello che avanza diventa scudo.
				if part.kind == Kind.HEAL and amount * made.factor > room and duel._passives.wastes_nothing(made.fighter):
					var share: float = (amount * made.factor - room) / _max_of(target)
					var more: int = roundi(maxf(_max_of(target) * minf(share, duel.config.soak_max_share) - soaks[target], 0.0))
					if more > 0:
						out.shields[target] = (out.shields.get(target, 0) as int) + more
				amount = minf(amount * made.factor, room)
				if revived:
					amount = maxf(amount, 1.0)
				if amount >= 1.0:
					out.heals[target] = roundi(amount)
	if made.fighter >= 0:
		out.boss_damage += moves.intervention_shock()
	var back: int = roundi(made.gives_back * minf(held, 1.0))
	out.boss_damage += made.damage + made.hit_damage * _thrown(lost_hits) + back
	out.touches = made.damage + made.hit_damage + back > 0
	var lifts: bool = false
	var emptied: bool = false
	if out.touches and _reacts():
		_ready_blow(made)
		for each: Array in duel.reactions_with(made.element, made.fighter):
			var reaction: ReactionData = each[0]
			out.boss_damage += duel.reaction_damage(each[1]) + duel._reactions.at_once(reaction, each[1], made.fighter)
			lifts = lifts or duel._reactions.would_work(reaction, DuelReactionData.Kind.LIFT, made.fighter)
			emptied = emptied or duel._reactions.would_work(reaction, DuelReactionData.Kind.OBLIVION, made.fighter)
			if duel._reactions.would_work(reaction, DuelReactionData.Kind.FLING, made.fighter):
				_lose(out, left, 0, roundi(duel._tamer_max_hp * duel._reactions.of(reaction).price_amount), true)
	if made.locked(TypeData.ElementState.CHARGED) and out.touches and not emptied:
		out.boss_damage += moves.next_discharge()
	for item: Dictionary in turn_damages:
		out.boss_damage += item["damage"]
	# La medusa pronta salva sé stessa, o il domatore.
	var rescuer: int = duel._rescuer()
	if rescuer >= 0:
		for saved: int in [rescuer + 1, duel._passives.guarded()]:
			if out.falls.has(saved):
				out.falls.remove_at(out.falls.find(saved))
				out.rescuer = rescuer
				break
	out.regrows = duel._troupe.would_graft(out.falls)
	out.boss_damage += duel._troupe.tied_back(out.wounds)
	if out.reaches_tamer:
		out.boss_damage += duel._shore.glass()
	out.topples = (lifts or _pushes(made, back)) and not pushed and not duel._down and duel._stagger_max > 0 and duel._stagger + duel._stagger_part + 1.001 >= duel._stagger_max
	if out.topples:
		out.boss_damage += duel._reactions.crack()
	return out


func _others_stand(fighter: int) -> bool:
	for i: int in duel._setup.fighters.size():
		if i != fighter and not duel.is_fighter_down(i):
			return true
	return false


# Quanti colpi tira davvero il boss (anche quelli che si dà da solo).
func _thrown(lost_hits: Dictionary) -> int:
	return duel._impacts.size() - lost_hits.size() - duel._reactions.missed_hits()


func _lose(out: Outcome, left: Dictionary[int, float], who: int, amount: float, stands: bool) -> void:
	var before: float = left.get(who, _life_of(who))
	if before <= 0.0:
		return
	# Mal comune: metà la prende un compagno.
	var sharer: int = duel._passives.sharer_of(who - 1, roundf(amount), left) if who > 0 and not stands and out.sharer < 0 else -1
	if sharer >= 0:
		var half: float = roundf(roundf(amount) * duel._passives.of(sharer).bonus)
		amount = roundf(amount) - half
		out.sharer = sharer
		_lose(out, left, sharer + 1, half, true)
	var after: float = maxf(before - amount, 1.0 if stands else 0.0)
	after = minf(after, before)
	# Duro a cadere: la zavorra lo tiene in piedi, una volta.
	if after <= 0.0 and who > 0 and duel._passives.is_tough(who - 1) and not out.shed.has(who):
		out.shed.append(who)
		after = minf(duel._passives.scrap_life(who - 1), before)
	elif after <= 0.0 and who > 0 and duel._troupe.stands_up(who - 1) and not out.shed.has(who):
		out.shed.append(who)
		after = duel._troupe.piece_life(who - 1)
	elif after <= 0.0 and who > 0 and duel._duet.drops_tail(who - 1) and not out.shed.has(who):
		out.shed.append(who)
		after = before
	left[who] = after
	out.losses[who] = (out.losses.get(who, 0) as int) + roundi(before - after)
	if who > 0:
		out.wounds += maxf(before - after, 0.0)
	if after <= 0.0 and not out.falls.has(who):
		out.falls.append(who)


func _life_of(target: int) -> float:
	return float(duel._tamer_hp) if target == 0 else duel._life[target - 1]


func _max_of(target: int) -> float:
	return float(duel._tamer_max_hp) if target == 0 else duel._max_life[target - 1]


# Quanto cresce lo scudo del bersaglio: fino alla misura di quello nuovo, se è più grande.
func _shield_size(target: int, share: float) -> float:
	return roundf(maxf(_max_of(target) * minf(share, duel.config.soak_max_share) - soak[target], 0.0))


# Che parte dello scudo messo dall'intervento made sono taken danni fermati su target.
func _shell_part(made: Plan, target: int, taken: float) -> float:
	if made.gives_back <= 0 or made.shell <= 0.0 or not helped_by(made).has(target):
		return 0.0
	return taken / soak_measure(target, made.shell)


## Quanti danni ferma uno scudo di share della vita di target.
func soak_measure(target: int, share: float) -> float:
	return maxf(roundf(_max_of(target) * minf(share, duel.config.soak_max_share)), 1.0)


func _split_size(made: Plan) -> float:
	return duel.hit_size(made.fighter + 1, made.split)


func _healed(part: DuelInterventionPart, made: Plan) -> PackedInt32Array:
	match part.who:
		Who.SELF:
			return PackedInt32Array([made.fighter + 1])
		Who.OTHERS:
			var all: PackedInt32Array = PackedInt32Array()
			for target: int in duel._setup.fighters.size() + 1:
				if target != made.fighter + 1 and (target == 0 or not duel.is_fighter_down(target - 1)):
					all.append(target)
			return all
	return helped_by(made)


# Vero se l'intervento riempie lo Squilibrio: sulla debolezza, o perché spinge.
# La Corruzione non lo riempie mai.
func _pushes(made: Plan, back: int = 0) -> bool:
	if made.element != null and made.element.element_state == TypeData.ElementState.CORRUPTED:
		return false
	if made.damage + made.hit_damage + back > 0 and duel._matchup(made.element) > 0:
		return true
	# Incastro: il colpo usa lo sbilanciato.
	if made.damage + made.hit_damage + back > 0 and made.locked(TypeData.ElementState.UNBALANCED):
		return true
	return made.parts.any(func(part: DuelInterventionPart) -> bool: return part.kind == Kind.PUSH)


# --- L'intervento parte ---

## Il mostro interviene: prezzi, Focus, scudi messi prima del colpo.
func commit(made: Plan) -> void:
	plan = made
	duel._reactions.help_chosen(made.fighter)
	if made.fighter < 0:
		return
	if done.has(made.fighter):
		if again > 0 and made.fighter != _again_by:
			again -= 1
		else:
			duel._passives.helped_twice(made.fighter)
	done.append(made.fighter)
	if duel._lines.line(made.fighter) != null:
		duel._lines.gain(made.fighter, duel._lines.line(made.fighter).gain_defending)
	duel._quartet.helped(made.fighter, made.move, aimed == 0 or duel._blows.shields_all())
	next_factor = 1.0
	duel._interlocks.start(made.locks.filter(func(lock: InterlockData) -> bool: return lock.state != TypeData.ElementState.CONFUSED))
	_lost_hits = _lost_of(made)
	duel._add_focus(duel.config.focus_per_intervention)
	for part: DuelInterventionPart in made.parts:
		match part.kind:
			Kind.SELF_COST:
				duel.pay_fighter_life(made.fighter, part.amount)
			Kind.TAMER_COST:
				duel.pay_tamer_life(part.amount)
			Kind.SHIELD:
				if part.before:
					for target: int in helped_by(made):
						give_soak(target, part.amount * made.affinity * made.factor * _spread())
			Kind.TAKE:
				if part.span == Span.REST and (made.takes or duel._blows.shields_all()):
					taker = made.fighter
					taker_cut = _firm(part.amount, made)


## Uno scudo che assorbe: share della vita massima, fino al tetto.
func give_soak(target: int, share: float) -> void:
	if target > 0 and duel.is_fighter_down(target - 1):
		return
	# Due scudi non si sommano: resta il più grande.
	soak[target] += _shield_size(target, share)
	duel.soak_changed.emit(target, roundi(soak[target]))


## Uno scudo che dura fino a fine turno del boss (Riparo). Quello che c'era già
## resta com'era.
func give_brief_soak(target: int, share: float) -> void:
	if not _brief.has(target):
		_brief[target] = soak[target]
	if duel._troupe.remembers(target) > 0:
		_longer[target] = true
	give_soak(target, share)


## Vero se uno scudo così servirebbe a target.
func takes_soak(target: int, share: float) -> bool:
	return _shield_size(target, share) > 0.0


func end_brief_soaks() -> void:
	var longer: Dictionary[int, float] = {}
	for target: int in _brief.keys():
		# Si ricordano tutto: a lei dura un turno in più, una volta sola.
		if _longer.has(target):
			longer[target] = _brief[target]
			_brief.erase(target)
	for target: int in _brief:
		if soak[target] > _brief[target]:
			soak[target] = _brief[target]
			duel.soak_changed.emit(target, roundi(soak[target]))
	_brief.clear()
	_brief.assign(longer)
	_longer.clear()


## Lo scudo assorbe il colpo; dice quanto ne passa.
func absorb(target: int, damage: int) -> int:
	damage = roundi(_before_guard(target, soak[target], damage))
	if soak[target] <= 0.0 or damage < 0:
		return absi(damage)
	var taken: float = minf(soak[target], damage)
	duel._interlocks.stopped()
	soak[target] -= taken
	# Un danno fermato torna indietro una volta sola: prima a chi è intervenuto adesso.
	var part: float = _shell_part(plan, target, taken)
	if part > 0.0:
		plan.held += part
	else:
		moves.soaked(target, taken)
	if soak[target] < 0.5:
		soak[target] = 0.0
	duel.soak_changed.emit(target, roundi(soak[target]))
	return damage - ceili(taken)


# Chi ha anche la protezione che toglie una parte (Ironclad) usa la più forte delle due.
# Dice il colpo da togliere allo scudo: intero, o in negativo se è meglio la protezione, che
# il colpo l'ha già ridotto, e lo scudo resta com'è. left = quanto scudo c'è.
func _before_guard(target: int, left: float, damage: float) -> float:
	var guard: float = moves.guard_share(target - 1)
	if left <= 0.0 or guard >= 1.0 or guard <= 0.0 or damage <= 0.0:
		return damage
	var whole: float = damage / guard
	return -damage if left <= whole - damage else whole


func drop_soak(target: int) -> void:
	if soak[target] > 0.0:
		soak[target] = 0.0
		duel.soak_changed.emit(target, 0)


# --- Colpo per colpo ---

## Vero se il colpo hit non arriva.
func is_lost(hit: int) -> bool:
	return _lost_hits.has(hit) or duel._reactions.misses(hit)


## Il boss ha tirato un colpo (non quelli persi): quello che gli costa.
func hit_thrown() -> void:
	if duel.is_over() or plan.fighter < 0:
		return
	for part: DuelInterventionPart in plan.parts:
		if part.kind == Kind.STATE and part.span == Span.EACH_HIT:
			_leave_state(part)
	if plan.hit_damage > 0:
		duel.hurt_boss(plan.hit_damage, plan.fighter)
		duel.boss_state_damage.emit(plan.move.display_name, plan.hit_damage)
		duel.emit_boss_hp()


## Il colpo è arrivato su target (full = prima di scudi e barriere): chi si è
## messo in mezzo con gli aculei ne rende un pezzo.
func hit_taken(target: int, full: int) -> void:
	if plan.fighter < 0 or duel.is_over():
		return
	if plan.thorns > 0.0 and target == plan.fighter + 1:
		var back: int = roundi(full * plan.thorns)
		if back > 0:
			duel.hurt_boss(back, plan.fighter)
			duel.boss_state_damage.emit(plan.move.display_name, back)
			duel.emit_boss_hp()


## La parte del colpo che prende chi interviene (0 = niente).
func split_now() -> int:
	if plan.split <= 0.0 or plan.fighter + 1 == aimed or not duel._blows.covers(duel._target + 1, hit_by(plan)) or duel.is_fighter_down(plan.fighter):
		return 0
	return roundi(_split_size(plan))


# --- Fine dell'attacco ---

## Vero se c'è qualcosa da mostrare a fine attacco.
func has_ending() -> bool:
	return plan.fighter >= 0 or not turn_damages.is_empty()


## Finiti i colpi: danno al boss, segno, stati, cure e quello che resta.
func settle() -> void:
	settler = plan.fighter
	_settle_now()
	settler = -1


func _settle_now() -> void:
	# I danni che tornano a ogni attacco, lasciati da un intervento di prima.
	for item: Dictionary in turn_damages.duplicate():
		_strike(item["plan"], item["damage"])
		if duel.is_over():
			return
	if plan.fighter < 0:
		return
	var made: Plan = plan
	duel._parries += 1
	moves.parried()
	if duel.is_over():
		return
	var back: int = roundi(made.gives_back * minf(made.held, 1.0))
	if made.damage + back > 0:
		_strike(made, made.damage + back)
		if duel.is_over():
			return
	if made.damage + made.hit_damage + back > 0:
		if _reacts():
			_ready_blow(made)
			duel._mark_or_react(made.element, true, 1, made.fighter)
			duel.emit_boss_hp()
			if duel.is_over():
				return
		if made.locked(TypeData.ElementState.CHARGED):
			moves.discharge(1)
			duel.emit_boss_hp()
			if duel.is_over():
				return
		if not _reacts():
			duel._set_mark(made.element, made.fighter)
	for part: DuelInterventionPart in made.parts:
		_finish(part, made)
		if duel.is_over():
			return
	# Con tanta Area un pezzo della protezione resta per l'attacco dopo.
	next_cut += made.fading * duel._stats.cover(made.fighter)
	if _pushes(made, back) and not pushed:
		pushed = true
		if made.locked(TypeData.ElementState.UNBALANCED):
			moves.states.use_one(TypeData.ElementState.UNBALANCED)
		duel._add_stagger()
	# Chi è caduto difendendo non ha preparato niente.
	if made.opening != null and not duel.is_fighter_down(made.fighter):
		moves.leave_guarded(made.fighter, made.opening)
	duel._interlocks.held_off(made.locks)
	duel._interlocks.fan_fire(made.locks)
	duel._emit_states()
	moves.emit_waiting()


func _strike(made: Plan, damage: int) -> void:
	duel.hurt_boss(damage, made.fighter)
	duel.intervention_struck.emit(made.fighter, made.choice, made.element, damage, duel._matchup(made.element))
	duel.emit_boss_hp()


func _finish(part: DuelInterventionPart, made: Plan) -> void:
	match part.kind:
		Kind.CUT:
			if part.span == Span.NEXT:
				next_cut += _firm(part.amount, made)
			elif part.span == Span.REST:
				turn_cut += _firm(part.amount, made)
		Kind.DAMAGE:
			if part.span == Span.REST:
				turn_damages.append({"plan": made, "damage": made.damage})
		Kind.STATE:
			if part.span != Span.EACH_HIT:
				_leave_state(part)
		Kind.EXPOSED:
			moves.expose(made.fighter, part.count)
		Kind.HOOK:
			moves.hook(made.fighter)
		Kind.SHIELD:
			if not part.before:
				for target: int in helped_by(made):
					give_soak(target, part.amount * made.affinity * made.factor * _spread())
		Kind.HEAL:
			if part.bonus != null and part.bonus.consumes:
				moves.states.consume(DuelMoves.STATE_OF.get(part.bonus.when, 0))
			for target: int in _healed(part, made):
				duel.heal_target(target, (part.amount + made.heal_more) * made.affinity * made.heal * made.factor * (_spread() if part.who == Who.TARGET else 1.0), false, made.fighter)
		Kind.TURN_BACK:
			for target: int in _healed(part, made):
				duel.turn_back(target, (_lives_at_start[target] - _life_of(target)) * minf(minf(part.amount * made.affinity * made.heal, 1.0) * made.factor, 1.0))
		Kind.EFFECT:
			moves.place_from(part.effect, made.fighter, made.choice, aimed, made.factor)
		Kind.FOCUS:
			duel._add_focus(part.amount)
		Kind.NOTCHES:
			if part.count < 0:
				# Le spende come una mossa: chi si riprende fermandosi, in questo giro no.
				moves.lines.spend(made.fighter, mini(-part.count, moves.lines.value(made.fighter)))
			else:
				moves.lines.gain(made.fighter, part.count)
		Kind.NEXT_STRONGER:
			next_factor = maxf(next_factor, part.amount)
		Kind.AGAIN:
			again += 1
			_again_by = made.fighter
		Kind.CHEAPER:
			cheaper[aimed - 1 if aimed > 0 else made.fighter] = part.amount
		Kind.STRONGER:
			if aimed > 0:
				stronger[aimed - 1] = part.amount * made.affinity
				_stronger_more[aimed - 1] = 1 if made.locked(TypeData.ElementState.CORRUPTED) else 0


func _leave_state(part: DuelInterventionPart) -> void:
	var state: int = part.state
	if state == TypeData.ElementState.NONE and plan.element != null:
		state = plan.element.element_state
	if state != TypeData.ElementState.NONE:
		moves.states.apply(state, part.count, false, 0, 0.0, plan.affinity)
		if plan.locked(TypeData.ElementState.ARMOR_BROKEN) and state != TypeData.ElementState.ARMOR_BROKEN:
			moves.states.deepen(state)
		duel._passives.left_by(plan.fighter, state)
		duel._emit_states()

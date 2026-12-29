class_name DuelFruits
extends RefCounted
## I frutti che cambiano l'attacco base, nel duello: un effetto a testa, dai dati (FruitData.duel).
## È un pezzo del sistema Duello, come DuelPassives: la carta e il colpo chiedono la stessa cosa.
## Quello che un mostro ha lasciato è suo anche se esce: per questo si tiene per DuelFighter.

const Duel = FruitData.Duel
## Come comincia la frase sulla carta: chi ha poco posto scrive solo che ci sono.
const WORD: String = "frutti: "
const ALONE: String = "nessun compagno"


## Una cosa lasciata dall'attacco base di un mostro.
class Left:
	var author: DuelFighter
	var fruit: FruitData
	## Quanto danno fa ogni volta, prima di debolezze e aperture; per un ritorno è già il danno.
	var amount: float = 0.0
	var reach: float = 1.0
	## Quante volte ancora, e l'ultimo giro in cui vale.
	var uses: int = 1
	var until_round: int = 0
	## Il colore del colpo che l'ha lasciata (chi brucia lascia cose di fuoco), e il suo numero.
	var element: TypeData
	var id: int = 0
	## La resistenza del boss non conta.
	var pierces: bool = false


## Quello che si conta di un mostro, giro dopo giro.
class Tally:
	## Quanti attacchi base ha fatto; da quanti giri di fila ne fa, e l'ultimo.
	var attacks: int = 0
	var streak: int = 0
	var struck_round: int = -1
	## L'ultimo giro in cui ha agito, e quello in cui è troppo stanco per intervenire.
	var acted_round: int = -1
	var tired_round: int = -1
	## Il giro in cui interviene anche se ha agito, e quanto più forte.
	var ready_round: int = -1
	var ready_more: float = 0.0


## La stessa cosa, detta a chi la disegna.
class Mark:
	## Il posto di chi l'ha lasciata (-1 = è fuori dal campo).
	var slot: int = -1
	var fruit: FruitData
	var shot: BaseShotData
	var element: TypeData
	var uses: int = 1
	## Rifatta è un'altra: cambia numero.
	var id: int = 0
	## Uno scudo: a chi va (0 = domatore, i+1 = mostro i).
	var on: int = -1


## Colpiscono da sole quando il giro ricomincia.
const AT_ROUND: Array[Duel] = [Duel.RETURN, Duel.GHOST, Duel.SEED]
## Non si vedono sul campo: sono solo promesse.
const UNSEEN: Array[Duel] = [Duel.DISTRACT, Duel.MATE_BOOST, Duel.FEWER, Duel.LURE, Duel.UNNOTICED]

## Tutti i frutti che ci sono (load e non preload: vedi HordeFruits).
var _catalogue: FruitConfig = load("res://data/config/fruits.tres")
var duel: DuelSystem
var _left: Array[Left] = []
var _last_id: int = 0
## Chi è stato colpito dall'attacco in corso.
var _hurt: Array[DuelFighter] = []
var _tallies: Dictionary[DuelFighter, Tally] = {}
## Chi ha agito in questo giro, in ordine.
var _order: Array[DuelFighter] = []
## I frutti usciti a caso in questo giro (Macedonia), sorteggiati la prima volta che servono.
var _surprises: Dictionary[DuelFighter, Array] = {}


func _init(system: DuelSystem) -> void:
	duel = system


# --- Chi ne ha ---

# I frutti svegli del mostro, compresi quelli usciti a caso in questo giro.
func _awake(i: int) -> Array[FruitData]:
	var own: Array[FruitData] = _own(i)
	for fruit: FruitData in drawn(i):
		if not own.has(fruit):
			own.append(fruit)
	return own


## I frutti usciti a caso al mostro in questo giro.
func drawn(i: int) -> Array[FruitData]:
	var out: Array[FruitData] = []
	for fruit: FruitData in _own(i):
		if fruit.duel == Duel.SURPRISE:
			var fighter: DuelFighter = duel._setup.fighters[i]
			if not _surprises.has(fighter):
				_surprises[fighter] = _pick(fruit.numbers(fighter.ripe.has(fruit)).duel_count)
			out.assign(_surprises[fighter])
	return out


func _pick(count: int) -> Array[FruitData]:
	var bag: Array[FruitData] = _catalogue.fruits.filter(func(fruit: FruitData) -> bool: return fruit.duel != Duel.SURPRISE)
	var out: Array[FruitData] = []
	for n: int in mini(count, bag.size()):
		out.append(bag.pop_at(randi() % bag.size()))
	return out


# Quelli che ha mangiato: allo stadio di adesso può tenerne meno.
func _own(i: int) -> Array[FruitData]:
	if not duel.config.fruits or i < 0 or i >= duel._setup.fighters.size():
		return []
	var fighter: DuelFighter = duel._setup.fighters[i]
	var slots: PackedInt32Array = fighter.monster.fruit_slots
	if fighter.fruits.is_empty() or slots.is_empty():
		return []
	return fighter.fruits.slice(0, slots[clampi(duel.fighter_stage(i) - 1, 0, slots.size() - 1)])


func _numbers(i: int, fruit: FruitData) -> FruitNumbers:
	return fruit.numbers(_is_ripe(i, fruit))


# Uno che ha già, se esce anche a caso, per questo giro è maturo.
func _is_ripe(i: int, fruit: FruitData) -> bool:
	return duel._setup.fighters[i].ripe.has(fruit) or (_own(i).has(fruit) and drawn(i).has(fruit))


func _is_whole(i: int) -> bool:
	return duel._life[i] >= duel._max_life[i]


# --- L'attacco base ---

## Quanto danno in più, prima di Potenza e debolezze. Lo chiedono la carta e il colpo. luck (0-1):
## quanto è andata bene a chi tira a caso; la carta dice il meno che può fare.
func bonus(i: int, luck: float = 0.0) -> float:
	var sum: float = 0.0
	for fruit: FruitData in _awake(i):
		var amount: float = _numbers(i, fruit).duel_amount
		match fruit.duel:
			Duel.DAMAGE, Duel.TIRED, Duel.PIERCE:
				sum += amount
			Duel.BURST:
				sum += amount if _is_due(i, fruit) else 0.0
			Duel.FULL_LIFE:
				sum += amount if _is_whole(i) else 0.0
			Duel.GAMBLE:
				sum += amount * luck
			Duel.STREAK:
				sum += amount * mini(_streak(i), _numbers(i, fruit).duel_count)
	return sum


## Tira la sorte per il suo attacco; senza un frutto che la chiede non tira niente.
func luck(i: int) -> float:
	return randf() if _awake(i).any(func(fruit: FruitData) -> bool: return fruit.duel == Duel.GAMBLE) else 0.0


## Quante volte vale tutto l'attacco.
func times(i: int) -> float:
	var product: float = 1.0
	for fruit: FruitData in _awake(i):
		var numbers: FruitNumbers = _numbers(i, fruit)
		match fruit.duel:
			Duel.HITS:
				product *= numbers.duel_amount * numbers.duel_count
			Duel.NTH_ROUND:
				product *= numbers.duel_amount if _rounds_left(i, fruit) == 0 else 1.0
			Duel.AMBUSH:
				product *= numbers.duel_amount if _is_rested(i) else 1.0
			Duel.DOWNED:
				product *= 1.0 + (numbers.duel_amount if duel._down else 0.0)
	return product * (1.0 + _promised(i))


## La resistenza del boss non conta, per lui e per quello che lascia.
func pierces(i: int) -> bool:
	return _awake(i).any(func(fruit: FruitData) -> bool: return fruit.duel == Duel.PIERCE)


## In quanti colpi si divide.
func hits(i: int) -> int:
	var count: int = 1
	for fruit: FruitData in _awake(i):
		if fruit.duel == Duel.HITS:
			count *= _numbers(i, fruit).duel_count
	return count


## Il danno che ci mette un compagno: una parte del suo attacco base, il più forte che c'è.
func added(i: int) -> int:
	var share: float = 0.0
	for fruit: FruitData in _awake(i):
		if fruit.duel == Duel.MATE_ADDS:
			share += _numbers(i, fruit).duel_amount
	var best: int = 0
	if share > 0.0:
		for j: int in _mates(i):
			best = maxi(best, duel.base_strike(j))
	return roundi(best * share)


func _mates(i: int) -> PackedInt32Array:
	var others: PackedInt32Array = PackedInt32Array()
	for j: int in duel._setup.fighters.size():
		if j != i and duel._fighter_down[j] == 0:
			others.append(j)
	return others


func _tally(i: int) -> Tally:
	return _tallies.get_or_add(duel._setup.fighters[i], Tally.new())


# Da quanti giri di fila attacca, contando questo attacco.
func _streak(i: int) -> int:
	var tally: Tally = _tally(i)
	if tally.struck_round == duel._round:
		return tally.streak
	return tally.streak + 1 if tally.struck_round == duel._round - 1 else 1


# Nel giro prima è rimasto fermo.
func _is_rested(i: int) -> bool:
	return duel._round > 1 and _tally(i).acted_round < duel._round - 1


## Il mostro ha agito in questo giro.
func acted(i: int) -> void:
	_tally(i).acted_round = duel._round
	moved(i)


## Ha fatto la sua cosa: chi attacca al suo seguito viene dopo di lui.
func moved(i: int) -> void:
	if i >= 0 and i < duel._setup.fighters.size() and (_order.is_empty() or _order[-1] != duel._setup.fighters[i]):
		_order.append(duel._setup.fighters[i])


# --- Il segno di un compagno ---

# L'elemento di chi ha agito prima di lui in questo giro (null = nessuno, o non ha il frutto).
func _borrowed(i: int) -> TypeData:
	var before: DuelFighter = _before(i)
	return before.monster.primary_type if before != null else null


func _before(i: int) -> DuelFighter:
	if not _awake(i).any(func(fruit: FruitData) -> bool: return fruit.duel == Duel.MATE_MARK):
		return null
	for k: int in range(_order.size() - 1, -1, -1):
		if _order[k] != duel._setup.fighters[i]:
			return _order[k]
	return null


## Il segno che lascia il suo attacco base.
func mark_element(i: int) -> TypeData:
	var other: TypeData = _borrowed(i)
	return other if other != null else duel._setup.fighters[i].monster.primary_type


## L'elemento del danno: il suo, o quello del compagno se il frutto è maturo e conviene.
func strike_element(i: int) -> TypeData:
	var own: TypeData = duel._setup.fighters[i].monster.primary_type
	var other: TypeData = _borrowed(i)
	if other == null or not _awake(i).any(func(fruit: FruitData) -> bool: return fruit.duel == Duel.MATE_MARK and _numbers(i, fruit).duel_amount > 0.0):
		return own
	var least: int = 0 if pierces(i) else -10
	return other if maxi(duel._matchup(other), least) > maxi(duel._matchup(own), least) else own


## Troppo stanco per intervenire in questo turno del boss.
func is_tired(i: int) -> bool:
	return not _tallies.is_empty() and _tally(i).tired_round == duel._round


## Con quanta forza interviene chi ha già agito: usual, o tutta e anche di più.
func help_share(i: int, usual: float) -> float:
	if _tallies.is_empty() or _tally(i).ready_round != duel._round:
		return usual
	return 1.0 + _tally(i).ready_more


# --- Cosa succede al boss ---

## Chi attacca per tutto questo turno (il suo posto; -1 = chi vuole lui).
func lured() -> int:
	var lures: Array[Left] = _of(Duel.LURE)
	var slot: int = duel._setup.fighters.find(lures[-1].author) if not lures.is_empty() else -1
	return slot if slot >= 0 and duel._targetable(slot) else -1


## Quanta parte prende dei colpi chi si è tirato addosso il boss.
func lure_share(i: int) -> float:
	return 1.0 - _of(Duel.LURE)[-1].amount if i == lured() else 1.0


## Quanto il boss lo nota questo turno, rispetto a sempre.
func notice(i: int) -> float:
	var share: float = 1.0
	for one: Left in _of(Duel.UNNOTICED):
		share *= one.amount if one.author == duel._setup.fighters[i] else 1.0
	return share


## Quanti colpi perde il suo prossimo attacco.
func lost_hits() -> int:
	var most: int = 0
	for one: Left in _of(Duel.FEWER):
		most = maxi(most, roundi(one.amount))
	return most


## Il suo attacco è cominciato: quei colpi li ha persi.
func hits_lost() -> void:
	if lost_hits() > 0:
		_left = _left.filter(func(one: Left) -> bool: return one.fruit.duel != Duel.FEWER)
		duel._moves.emit_waiting()


## Quello che c'è da sapere sul boss, per i suoi foglietti.
func waiting() -> PackedStringArray:
	var told: PackedStringArray = PackedStringArray()
	if lost_hits() > 0:
		told.append("prossimo attacco: %s in meno" % ("un colpo" if lost_hits() == 1 else "%d colpi" % lost_hits()))
	if lured() >= 0:
		told.append("attacca solo %s" % duel._setup.fighters[lured()].monster.name_at(duel.fighter_stage(lured()) - 1))
	return told


# --- Quello che si promette ai compagni ---

# Quanto in più farà il suo prossimo colpo, per un frutto di qualcun altro.
func _promised(i: int) -> float:
	var sum: float = 0.0
	for one: Left in _left:
		if one.fruit.duel == Duel.MATE_BOOST and one.author != duel._setup.fighters[i]:
			sum += one.amount
	return sum


## Quanto in più farà la sua mossa. Chi la lancia poi chiama spend_promise.
func move_bonus(i: int) -> float:
	return _promised(i)


func spend_promise(i: int) -> void:
	if _promised(i) > 0.0:
		_left = _left.filter(func(one: Left) -> bool: return one.fruit.duel != Duel.MATE_BOOST or one.author == duel._setup.fighters[i])


## Perché la mossa farà di più, per la carta.
func boost_text(i: int) -> String:
	return _promise_text(i) if _promised(i) > 0.0 else ""


func _promise_text(i: int) -> String:
	for one: Left in _left:
		if one.fruit.duel == Duel.MATE_BOOST and one.author != duel._setup.fighters[i]:
			return "%s: %s" % [one.fruit.display_name, ClassData.percent(_promised(i))]
	return ""


## Vero se un altro ha lasciato il boss come lo vuole questa mossa.
func opens_for(i: int, data: DuelMoveData) -> bool:
	return _left.any(func(one: Left) -> bool: return one.fruit.duel == Duel.DISTRACT and one.author != duel._setup.fighters[i] and one.fruit.duel_opening == data.opening)


func openings() -> Array[DuelOpeningData]:
	var out: Array[DuelOpeningData] = []
	for one: Left in _of(Duel.DISTRACT):
		out.append(one.fruit.duel_opening)
	return out


# --- Il colpo che arriva al domatore ---

## Quanta parte prende dei prossimi colpi, uno per frutto in guardia.
func cushions() -> PackedFloat32Array:
	var parts: PackedFloat32Array = PackedFloat32Array()
	for one: Left in _of(Duel.GUARD_TAMER):
		parts.append(1.0 - one.amount)
	return parts


func cushion_used() -> void:
	var guards: Array[Left] = _of(Duel.GUARD_TAMER)
	if not guards.is_empty():
		_left.erase(guards[0])
		duel.fruit_struck.emit(_mark(guards[0]))
		tell()


## Com'è il suo attacco base adesso, per chi lo disegna: la stessa somma dell'orda (null = nessun
## frutto sveglio). Il colpo è enorme solo quando vale di più, cioè a vita piena.
func look(i: int) -> FruitRecipe:
	var eaten: Array[FruitRecipe.Eaten] = []
	for fruit: FruitData in _awake(i):
		if fruit.duel != Duel.FULL_LIFE or _is_whole(i):
			eaten.append(FruitRecipe.Eaten.new(fruit, _is_ripe(i, fruit)))
	if eaten.is_empty():
		return null
	var made: FruitRecipe = FruitRecipe.make(eaten, duel._setup.fighters[i].monster.base_shot)
	var before: DuelFighter = _before(i)
	if before != null and before.monster.base_shot != null:
		made = made.as_form(before.monster.base_shot)
		made.form_tint = before.monster.primary_type
	# Chi fa tanti colpi senza metterli in fila o a ventaglio li ripete.
	for one: FruitRecipe.Eaten in eaten:
		if one.fruit.duel == Duel.HITS and one.fruit.part != FruitData.Part.COUNT:
			made.flurry *= one.fruit.numbers(one.ripe).duel_count
	return made


# Quanto farà amount quando colpirà da solo: lo stesso conto di _hurt_boss.
func _alone(i: int, amount: float) -> int:
	var fighter: DuelFighter = duel._setup.fighters[i]
	return duel._damage(amount, fighter.power_multiplier, fighter.monster.primary_type, duel._stats.reach(i), pierces(i))


## Cosa farà il suo attacco base, per la carta.
func note(i: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var surprises: Array[FruitData] = drawn(i)
	for fruit: FruitData in _awake(i):
		var numbers: FruitNumbers = _numbers(i, fruit)
		var amount: String = str(roundi(numbers.duel_amount))
		var before: int = parts.size()
		match fruit.duel:
			Duel.FULL_LIFE:
				if _is_whole(i):
					parts.append("+%s a vita piena" % amount)
			Duel.RETURN:
				parts.append("torna al %d%%" % roundi(numbers.duel_amount * 100.0))
			Duel.THORNS:
				parts.append("spine %d" % _alone(i, numbers.duel_amount))
			Duel.PIPS:
				parts.append("%d acini" % numbers.duel_count)
			Duel.STATE:
				parts.append("%d%% %s" % [_chance(i, numbers.duel_amount), DuelStates.NAMES[fruit.state.element_state]])
			Duel.FRIGHTEN:
				parts.append("%d%% spavento -%d%%" % [_chance(i, numbers.duel_amount), roundi(numbers.duel_depth * 100.0)])
			Duel.FEWER:
				var fewer: String = "-1 colpo" if numbers.duel_count == 1 else "-%d colpi" % numbers.duel_count
				parts.append(("al boss %s" if _is_due(i, fruit) else "poi %s") % fewer)
			Duel.LURE:
				parts.append("attira il boss")
			Duel.PIERCE:
				if duel._matchup(duel._setup.fighters[i].monster.primary_type) < 0:
					parts.append("passa la resistenza")
			Duel.BURST:
				parts.append(("+%s adesso" if _is_due(i, fruit) else "+%s al prossimo") % amount)
			Duel.BOLT:
				parts.append(("fulmine %d" if _is_due(i, fruit) else "poi fulmine %d") % _alone(i, numbers.duel_amount))
			Duel.DOWNED:
				if duel._down:
					parts.append("a terra %s" % ClassData.percent(numbers.duel_amount))
			Duel.SEED:
				parts.append("seme %d" % _alone(i, numbers.duel_amount))
			Duel.LEECH:
				var drawn: int = _drawn(i, duel.base_strike(i) + added(i), numbers)
				if drawn > 0:
					parts.append("vita +%d" % drawn)
			Duel.LENGTHEN:
				var longer: int = mini(numbers.duel_count, duel._states.can_extend())
				if longer > 0:
					parts.append("%s +1 giro" % ("1 stato" if longer == 1 else "%d stati" % longer))
			Duel.READY:
				parts.append("difende a forza piena" if numbers.duel_amount <= 0.0 else "difesa %s" % ClassData.percent(numbers.duel_amount))
			Duel.SHIELD:
				# Due scudi non si sommano: a chi ce l'ha già non ne arriva un altro.
				if _shield_adds(numbers.duel_amount):
					parts.append("scudo %s" % amount)
			Duel.TOLL:
				parts.append("chiodi %d" % _alone(i, numbers.duel_amount))
			Duel.POOL:
				parts.append("pozza %d" % _alone(i, numbers.duel_amount))
			Duel.HITS:
				# Un numero solo, quello vero, anche se sono più frutti a moltiplicare.
				var told: String = "%d colpi" % duel.base_hits_of(i)
				if not parts.has(told):
					parts.append(told)
			Duel.NTH_ROUND:
				var left: int = _rounds_left(i, fruit)
				parts.append("danno x%s" % amount if left == 0 else "x%s fra %d giri" % [amount, left])
			Duel.MATE_ADDS:
				parts.append("compagno +%d" % added(i) if not _mates(i).is_empty() else ALONE)
			Duel.MATE_BOOST:
				if _has_next(i):
					parts.append("al compagno %s" % ClassData.percent(numbers.duel_amount))
				elif not parts.has(ALONE):
					parts.append(ALONE)
			Duel.GHOST:
				parts.append("fantasma %d" % _alone(i, numbers.duel_amount) if _is_due(i, fruit) else "poi fantasma")
			Duel.GAMBLE:
				parts.append("da %d a %d" % [duel.base_strike(i) + added(i), duel.base_strike(i, 1.0) + added(i)])
			Duel.TIRED:
				parts.append("+%s, non difende" % amount)
			Duel.STREAK:
				parts.append("+%d di fila" % roundi(numbers.duel_amount * mini(_streak(i), numbers.duel_count)))
			Duel.CHARGE:
				parts.append("+%s All-Out" % amount)
			Duel.FOCUS:
				parts.append("+%s Focus" % amount)
			Duel.DISTRACT:
				parts.append("boss %s" % fruit.duel_opening.display_name)
			Duel.STAGGER:
				parts.append("+%s tacche" % String.num(numbers.duel_amount, 2).replace(".", ","))
			Duel.AMBUSH:
				if _is_rested(i):
					parts.append("riposato: x%s" % String.num(numbers.duel_amount, 1).replace(".", ","))
			Duel.GUARD_TAMER:
				parts.append("domatore -%d%%" % roundi(numbers.duel_amount * 100.0))
			Duel.UNNOTICED:
				parts.append("notato al %d%%" % roundi(numbers.duel_amount * 100.0))
			Duel.MATE_MARK:
				if strike_element(i) != duel._setup.fighters[i].monster.primary_type:
					parts.append("colpisce di %s" % strike_element(i).display_name)
				elif _borrowed(i) != null:
					parts.append("segno %s" % _borrowed(i).display_name)
				elif not _mates(i).is_empty():
					parts.append("è il primo: segno suo")
				elif not parts.has(ALONE):
					parts.append(ALONE)
		if surprises.has(fruit):
			# Uscito a caso: prima il suo nome.
			if parts.size() > before:
				parts[-1] = "%s: %s" % [fruit.display_name, parts[-1]]
			else:
				parts.append(fruit.display_name)
	var promise: String = _promise_text(i)
	if not promise.is_empty():
		parts.append(promise)
	return WORD + " · ".join(parts) if not parts.is_empty() else ""


# Quant'è probabile, in centesimi, tirando tutte le volte che tira.
func _chance(i: int, chance: float) -> int:
	return roundi((1.0 - pow(1.0 - chance, _rolls(i))) * 100.0)


# Quanta vita recupera con un attacco da damage.
func _drawn(i: int, damage: int, numbers: FruitNumbers) -> int:
	return roundi(minf(damage * numbers.duel_amount, duel._max_life[i] - duel._life[i]))


# Se c'è, o può entrare, un compagno che colpisca dopo di lui.
func _has_next(i: int) -> bool:
	return not _mates(i).is_empty() or not duel._bench.is_empty()


# Se il suo prossimo attacco è quello buono, di uno che vale ogni tanti: uscito a caso, lo è sempre.
func _is_due(i: int, fruit: FruitData) -> bool:
	var numbers: FruitNumbers = _numbers(i, fruit)
	return drawn(i).has(fruit) or numbers.duel_every <= 1 or (_tally(i).attacks + 1) % numbers.duel_every == 0


# Fra quanti giri è quello buono (0 = questo).
func _rounds_left(i: int, fruit: FruitData) -> int:
	var every: int = _numbers(i, fruit).duel_turns
	return 0 if drawn(i).has(fruit) else (every - duel._round % every) % every


# Quante volte si tirano le sue percentuali.
func _rolls(i: int) -> int:
	var most: int = 1
	for fruit: FruitData in _awake(i):
		most = maxi(most, _numbers(i, fruit).duel_rolls)
	return most


func _happens(i: int, chance: float) -> bool:
	for n: int in _rolls(i):
		if randf() < chance:
			return true
	return false


## Il suo attacco base ha fatto damage: lascia quello che deve lasciare. free: gliel'hanno regalato.
func struck(i: int, damage: int, free: bool) -> void:
	spend_promise(i)
	if _awake(i).is_empty():
		return
	var bolts: Array[Left] = []
	var tally: Tally = _tally(i)
	tally.streak = _streak(i)
	tally.struck_round = duel._round
	for fruit: FruitData in _awake(i):
		var numbers: FruitNumbers = _numbers(i, fruit)
		match fruit.duel:
			Duel.RETURN:
				var back: Left = _leave(i, fruit, damage * numbers.duel_amount)
				back.until_round = duel._round + 1
			Duel.THORNS:
				_leave(i, fruit, numbers.duel_amount).until_round = duel._round
			Duel.PIPS:
				_leave(i, fruit, numbers.duel_amount).uses = numbers.duel_count
			Duel.TOLL:
				_leave(i, fruit, numbers.duel_amount)
			Duel.POOL:
				_leave(i, fruit, numbers.duel_amount).uses = numbers.duel_turns
			Duel.STATE:
				if _happens(i, numbers.duel_amount):
					duel._states.apply(fruit.state.element_state, 1, false, 0, 0.0, duel._stats.affinity(i))
					duel._emit_states()
					duel.fruit_worked.emit(i, fruit, DuelStates.NAMES[fruit.state.element_state])
			Duel.FRIGHTEN:
				if _happens(i, numbers.duel_amount):
					duel._moves.next_cut = maxf(duel._moves.next_cut, numbers.duel_depth)
					duel._moves.emit_waiting()
					duel.fruit_worked.emit(i, fruit, "spaventato")
			Duel.FEWER:
				if _is_due(i, fruit):
					_leave(i, fruit, numbers.duel_count)
					duel._moves.emit_waiting()
			Duel.LURE:
				_left = _left.filter(func(one: Left) -> bool: return one.fruit.duel != Duel.LURE)
				_leave(i, fruit, numbers.duel_amount).until_round = duel._round
				duel._moves.emit_waiting()
				duel._emit_threat()
			Duel.UNNOTICED:
				_leave(i, fruit, numbers.duel_amount).until_round = duel._round
				duel._emit_threat()
			Duel.BURST:
				if _is_due(i, fruit):
					duel.fruit_struck.emit(_mark(_made(i, fruit, 0.0)))
			Duel.BOLT:
				if _is_due(i, fruit):
					bolts.append(_made(i, fruit, numbers.duel_amount))
			Duel.SEED:
				_leave(i, fruit, numbers.duel_amount)
			Duel.LEECH:
				var drawn: int = _drawn(i, damage, numbers)
				if drawn > 0:
					duel.heal_target(i + 1, damage * numbers.duel_amount / duel._max_life[i], false, i)
					duel.fruit_struck.emit(_mark(_made(i, fruit, 0.0)))
			Duel.READY:
				tally.ready_round = duel._round
				tally.ready_more = numbers.duel_amount
			Duel.SHIELD:
				_shield(i, fruit, numbers.duel_amount)
			Duel.GHOST:
				if _is_due(i, fruit):
					_leave(i, fruit, numbers.duel_amount).uses = numbers.duel_turns
			Duel.MATE_BOOST:
				if _has_next(i):
					_leave(i, fruit, numbers.duel_amount)
			Duel.TIRED:
				tally.tired_round = duel._round
			Duel.CHARGE:
				duel._add_charge(numbers.duel_amount)
			Duel.FOCUS:
				if not free:
					duel._add_focus(numbers.duel_amount)
			Duel.DISTRACT:
				if duel.config.preparations:
					_leave(i, fruit, 0.0).until_round = duel._round + numbers.duel_turns - 1
					duel._moves._tell_preparations()
			Duel.STAGGER:
				duel._add_stagger(numbers.duel_amount)
			Duel.GUARD_TAMER:
				_leave(i, fruit, numbers.duel_amount)
	# Alla fine, quando ci sono anche gli stati che ha appena lasciato.
	for fruit: FruitData in _awake(i):
		if fruit.duel == Duel.LENGTHEN and duel._states.extend_some(_numbers(i, fruit).duel_count) > 0:
			duel._emit_states()
			duel.fruit_worked.emit(i, fruit, "un giro in più")
	tally.attacks += 1
	tell()
	for bolt: Left in bolts:
		_hurt_boss(bolt, false)
		duel.emit_boss_hp()
		if duel.is_over():
			return


# Uno scudo a chi ha meno vita, domatore compreso.
func _shield(i: int, fruit: FruitData, amount: float) -> void:
	if not _shield_adds(amount):
		return
	var weakest: int = _weakest()
	duel._help.give_soak(weakest, _shield_share(weakest, amount))
	var mark: Mark = _mark(_made(i, fruit, 0.0))
	mark.on = weakest
	duel.fruit_struck.emit(mark)


func _shield_adds(amount: float) -> bool:
	return duel.config.interventions and duel._help._shield_size(_weakest(), _shield_share(_weakest(), amount)) > 0.0


func _shield_share(target: int, amount: float) -> float:
	return amount / (duel._tamer_max_hp if target == 0 else duel._max_life[target - 1])


# Chi ha meno vita in proporzione: 0 il domatore, i + 1 il mostro i.
func _weakest() -> int:
	var weakest: int = 0
	var least: float = float(duel._tamer_hp) / duel._tamer_max_hp
	for j: int in duel._life.size():
		if duel._fighter_down[j] == 0 and duel._life[j] / duel._max_life[j] < least:
			weakest = j + 1
			least = duel._life[j] / duel._max_life[j]
	return weakest


# Rifarlo lo rinnova: dello stesso mostro e dello stesso frutto ce n'è uno solo.
func _leave(i: int, fruit: FruitData, amount: float) -> Left:
	var author: DuelFighter = duel._setup.fighters[i]
	_left = _left.filter(func(one: Left) -> bool: return one.author != author or one.fruit != fruit)
	var made: Left = _made(i, fruit, amount)
	_left.append(made)
	return made


func _made(i: int, fruit: FruitData, amount: float) -> Left:
	var author: DuelFighter = duel._setup.fighters[i]
	var made: Left = Left.new()
	made.author = author
	made.fruit = fruit
	made.amount = amount
	made.reach = duel._stats.reach(i)
	made.pierces = pierces(i)
	var shown: FruitRecipe = look(i)
	var tint: TypeData = shown.tint(0) if shown != null else null
	made.element = tint if tint != null else author.monster.primary_type
	_last_id += 1
	made.id = _last_id
	return made


# --- Per chi le disegna ---

## Dice cosa resta sul campo adesso. Va chiamata anche quando qualcuno cambia posto.
func tell() -> void:
	duel.fruits_left_changed.emit(_marks(_left.filter(func(one: Left) -> bool: return not one.fruit.duel in UNSEEN)))


## Quelle di questo frutto stanno per colpire da sole.
func announce(kinds: Array[Duel]) -> void:
	var due: Array[Left] = _left.filter(func(one: Left) -> bool: return one.fruit.duel in kinds)
	if not due.is_empty():
		duel.fruit_incoming.emit(_marks(due))


func _marks(left: Array[Left]) -> Array[Mark]:
	var marks: Array[Mark] = []
	for one: Left in left:
		marks.append(_mark(one))
	return marks


func _mark(one: Left) -> Mark:
	var mark: Mark = Mark.new()
	mark.slot = duel._setup.fighters.find(one.author)
	mark.fruit = one.fruit
	mark.shot = one.author.monster.base_shot
	mark.element = one.element
	mark.uses = one.uses
	mark.id = one.id
	return mark


# --- Quando fanno effetto ---

## Un mostro ha colpito il boss: scoppia un acino di ognuno dei suoi compagni.
func companion_struck(i: int) -> void:
	var who: DuelFighter = duel._setup.fighters[i]
	for one: Left in _of(Duel.PIPS):
		if one.author != who:
			_hurt_boss(one)


## Il giro nuovo comincia: le spine di quello prima non girano più.
func turn_began() -> void:
	_order.clear()
	_surprises.clear()
	var before: int = _left.size()
	_left = _left.filter(func(one: Left) -> bool: return not one.fruit.duel in [Duel.THORNS, Duel.DISTRACT, Duel.LURE, Duel.UNNOTICED] or one.until_round >= duel._round)
	if _left.size() != before:
		tell()
		duel._moves._tell_preparations()
		duel._moves.emit_waiting()


## I colpi di Boomerancia tornano, i fantasmi colpiscono, i semi fioriscono. Vero se se n'è visto uno.
func begin_round() -> bool:
	var backs: Array[Left] = _of(Duel.RETURN) + _of(Duel.GHOST) + _of(Duel.SEED)
	for one: Left in backs:
		_hurt_boss(one)
		duel.emit_boss_hp()
		if duel.is_over():
			return true
	return not backs.is_empty()


func has_returns() -> bool:
	return _left.any(func(one: Left) -> bool: return one.fruit.duel in AT_ROUND)


func has_pool() -> bool:
	return not _of(Duel.POOL).is_empty()


## Il turno del boss comincia: le pozze.
func boss_turn_began() -> void:
	for one: Left in _of(Duel.POOL):
		_hurt_boss(one)
		duel.emit_boss_hp()
		if duel.is_over():
			return


func attack_begins() -> void:
	_hurt.clear()


## Il colpo del boss ha fatto male a i.
func was_hurt(i: int) -> void:
	_hurt.append(duel._setup.fighters[i])


## L'attacco del boss è finito: i chiodi (solo il primo del turno), poi le spine di chi ha colpito.
func boss_attacked(first: bool) -> void:
	var due: Array[Left] = _of(Duel.TOLL) if first else ([] as Array[Left])
	due.append_array(_of(Duel.THORNS).filter(func(one: Left) -> bool: return one.until_round == duel._round and _hurt.has(one.author)))
	for one: Left in due:
		# Le spine restano per tutto il turno: pungono a ogni attacco che lo colpisce.
		_hurt_boss(one, one.fruit.duel == Duel.TOLL)
		duel.emit_boss_hp()
		if duel.is_over():
			return


func _of(kind: Duel) -> Array[Left]:
	return _left.filter(func(one: Left) -> bool: return one.fruit.duel == kind)


func _hurt_boss(one: Left, spends: bool = true) -> void:
	# Chi la disegna deve sapere quale, prima che sparisca.
	var mark: Mark = _mark(one)
	if spends:
		one.uses -= 1
		if one.uses <= 0:
			_left.erase(one)
	# Un colpo che torna porta il danno che aveva fatto: debolezze e aperture ci sono già.
	var damage: int = roundi(one.amount) if one.fruit.duel == Duel.RETURN else duel._damage(one.amount, one.author.power_multiplier, one.author.monster.primary_type, one.reach, one.pierces)
	duel.hurt_boss(damage, duel._setup.fighters.find(one.author))
	duel.fruit_struck.emit(mark)
	duel.boss_state_damage.emit(one.fruit.display_name, damage)
	if spends:
		tell()

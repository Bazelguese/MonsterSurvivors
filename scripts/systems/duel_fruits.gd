class_name DuelFruits
extends RefCounted
## I frutti che cambiano l'attacco base, nel duello: un effetto a testa, dai dati (FruitData.duel).
## È un pezzo del sistema Duello, come DuelPassives: la carta e il colpo chiedono la stessa cosa.
## Quello che un mostro ha lasciato è suo anche se esce: per questo si tiene per DuelFighter.

const Duel = FruitData.Duel
## Come comincia la frase sulla carta: chi ha poco posto scrive solo che ci sono.
const WORD: String = "frutti: "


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


var duel: DuelSystem
var _left: Array[Left] = []
var _last_id: int = 0
## Chi è stato colpito dall'attacco in corso.
var _hurt: Array[DuelFighter] = []


func _init(system: DuelSystem) -> void:
	duel = system


# --- Chi ne ha ---

# I frutti svegli del mostro: allo stadio di adesso può tenerne meno di quanti ne ha mangiati.
func _awake(i: int) -> Array[FruitData]:
	if not duel.config.fruits or i < 0 or i >= duel._setup.fighters.size():
		return []
	var fighter: DuelFighter = duel._setup.fighters[i]
	var slots: PackedInt32Array = fighter.monster.fruit_slots
	if fighter.fruits.is_empty() or slots.is_empty():
		return []
	return fighter.fruits.slice(0, slots[clampi(duel.fighter_stage(i) - 1, 0, slots.size() - 1)])


func _numbers(i: int, fruit: FruitData) -> FruitNumbers:
	return fruit.numbers(duel._setup.fighters[i].ripe.has(fruit))


func _is_whole(i: int) -> bool:
	return duel._life[i] >= duel._max_life[i]


# --- L'attacco base ---

## Quanto danno in più, prima di Potenza e debolezze. Lo chiedono la carta e il colpo.
func bonus(i: int) -> float:
	var sum: float = 0.0
	for fruit: FruitData in _awake(i):
		if fruit.duel == Duel.DAMAGE or (fruit.duel == Duel.FULL_LIFE and _is_whole(i)):
			sum += _numbers(i, fruit).duel_amount
	return sum


## Com'è il suo attacco base adesso, per chi lo disegna: la stessa somma dell'orda (null = nessun
## frutto sveglio). Il colpo è enorme solo quando vale di più, cioè a vita piena.
func look(i: int) -> FruitRecipe:
	var eaten: Array[FruitRecipe.Eaten] = []
	for fruit: FruitData in _awake(i):
		if fruit.duel != Duel.FULL_LIFE or _is_whole(i):
			eaten.append(FruitRecipe.Eaten.new(fruit, duel._setup.fighters[i].ripe.has(fruit)))
	return FruitRecipe.make(eaten, duel._setup.fighters[i].monster.base_shot) if not eaten.is_empty() else null


## Cosa farà il suo attacco base, per la carta.
func note(i: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for fruit: FruitData in _awake(i):
		var numbers: FruitNumbers = _numbers(i, fruit)
		var amount: String = str(roundi(numbers.duel_amount))
		match fruit.duel:
			Duel.FULL_LIFE:
				if _is_whole(i):
					parts.append("+%s a vita piena" % amount)
			Duel.RETURN:
				parts.append("torna al %d%%" % roundi(numbers.duel_amount * 100.0))
			Duel.THORNS:
				parts.append("spine %s" % amount)
			Duel.PIPS:
				parts.append("%d acini" % numbers.duel_count)
			Duel.STATE:
				parts.append("%d%% bruciatura" % roundi(numbers.duel_amount * 100.0))
			Duel.TOLL:
				parts.append("chiodi %s" % amount)
			Duel.POOL:
				parts.append("pozza %s" % amount)
	return WORD + " · ".join(parts) if not parts.is_empty() else ""


## Il suo attacco base ha fatto damage: lascia quello che deve lasciare.
func struck(i: int, damage: int) -> void:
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
				if randf() < numbers.duel_amount:
					duel._states.apply(fruit.state.element_state, 1, false, 0, 0.0, duel._stats.affinity(i))
					duel._emit_states()
					duel.fruit_worked.emit(i, fruit, "bruciatura")
	if not _awake(i).is_empty():
		tell()


# Rifarlo lo rinnova: dello stesso mostro e dello stesso frutto ce n'è uno solo.
func _leave(i: int, fruit: FruitData, amount: float) -> Left:
	var author: DuelFighter = duel._setup.fighters[i]
	_left = _left.filter(func(one: Left) -> bool: return one.author != author or one.fruit != fruit)
	var made: Left = Left.new()
	made.author = author
	made.fruit = fruit
	made.amount = amount
	made.reach = duel._stats.reach(i)
	var shown: FruitRecipe = look(i)
	var tint: TypeData = shown.tint(0) if shown != null else null
	made.element = tint if tint != null else author.monster.primary_type
	_last_id += 1
	made.id = _last_id
	_left.append(made)
	return made


# --- Per chi le disegna ---

## Dice cosa resta sul campo adesso. Va chiamata anche quando qualcuno cambia posto.
func tell() -> void:
	duel.fruits_left_changed.emit(_marks(_left))


## Quelle di questo frutto stanno per colpire da sole.
func announce(kind: Duel) -> void:
	var due: Array[Left] = _of(kind)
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
	var before: int = _left.size()
	_left = _left.filter(func(one: Left) -> bool: return one.fruit.duel != Duel.THORNS or one.until_round >= duel._round)
	if _left.size() != before:
		tell()


## I colpi di Boomerancia tornano. Vero se se n'è visto uno.
func begin_round() -> bool:
	var backs: Array[Left] = _of(Duel.RETURN)
	for one: Left in backs:
		_hurt_boss(one)
		duel.emit_boss_hp()
		if duel.is_over():
			return true
	return not backs.is_empty()


func has_returns() -> bool:
	return not _of(Duel.RETURN).is_empty()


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
	var damage: int = roundi(one.amount) if one.fruit.duel == Duel.RETURN else duel._damage(one.amount, one.author.power_multiplier, one.author.monster.primary_type, one.reach)
	duel.hurt_boss(damage, duel._setup.fighters.find(one.author))
	duel.fruit_struck.emit(mark)
	duel.boss_state_damage.emit(one.fruit.display_name, damage)
	if spends:
		tell()

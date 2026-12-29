class_name DuelStates
extends RefCounted
## Gli stati addosso al boss nel duello (docs/MOSSE_DUELLO.md, "Gli stati"):
## quanti strati o cariche, quanto durano, quanto pesano. Li usa DuelSystem.
## Gli stati sono quelli di TypeData.ElementState, più lo stordito.

const STUNNED: int = 9
const NAMES: Dictionary = {
	TypeData.ElementState.BURN: "bruciatura",
	TypeData.ElementState.SLOW: "rallentato",
	TypeData.ElementState.UNBALANCED: "sbilanciato",
	TypeData.ElementState.WEAKENED: "indebolito",
	TypeData.ElementState.CONFUSED: "confuso",
	TypeData.ElementState.CHARGED: "carico",
	TypeData.ElementState.ARMOR_BROKEN: "armatura rotta",
	TypeData.ElementState.CORRUPTED: "corrotto",
	STUNNED: "stordito",
}
const ENDLESS: int = 1 << 30

var config: DuelConfig
## Il giro in corso: lo tiene aggiornato DuelSystem.
var round: int = 1
## Bruciatura: strati e turni del boss che restano.
var burn_stacks: int = 0
var burn_turns: int = 0
## Per rallentato, confuso, stordito: quante volte deve ancora agire (turni o
## attacchi del boss). Per sbilanciato e carico: usi e cariche.
var uses: Dictionary = {}
## Rallentato, confuso, stordito: hanno già agito ma restano segnati sul boss
## fino alla fine del turno del giocatore di questo giro.
var marked_until: Dictionary = {}
## Indebolito, armatura rotta, corrotto: l'ultimo giro in cui valgono.
var until: Dictionary = {}
## Quanto sono forti: parte di danno che fa il boss, danno in più che prende.
var weakened_share: float = 1.0
var armor_bonus: float = 0.0
## L'Affinità di chi li ha lasciati (vale la più alta finché restano): bruciatura, carico,
## rallentato e corrotto sono più forti di tanto.
var _powers: Dictionary[int, float] = {}
## Gli stati già allungati: "un giro in più" vale una volta sola finché restano.
var _extended: Dictionary = {}
## Il meglio che ha avuto in questo giro, per stato: quanto, quanto forte (Ritorno).
var _seen: Dictionary[int, Dictionary] = {}


func _init(duel_config: DuelConfig) -> void:
	config = duel_config


## Mette lo stato: amount strati, cariche, turni o usi. longer = un giro in più.
## power = l'Affinità di chi lo lascia: lo stato è più forte, o dura di più se non può esserlo.
func apply(state: int, amount: int = 1, longer: bool = false, extra_rounds: int = 0, strength: float = 0.0, power: float = 1.0) -> void:
	_powers[state] = maxf(_powers.get(state, power), power) if has(state) else power
	match state:
		TypeData.ElementState.BURN:
			burn_stacks = mini(burn_stacks + amount + (1 if longer else 0), maxi(config.burn_state_max_stacks, 1))
			burn_turns = maxi(burn_turns, config.burn_state_turns)
		TypeData.ElementState.CHARGED:
			uses[state] = mini(count(state) + amount + (1 if longer else 0), maxi(config.charged_max, 1))
		TypeData.ElementState.UNBALANCED, TypeData.ElementState.SLOW, TypeData.ElementState.CONFUSED, STUNNED:
			var times: int = amount if state == TypeData.ElementState.SLOW else DuelStats.lasting(amount, power, _longest())
			uses[state] = maxi(uses.get(state, 0) as int, times)
			if longer:
				extend(state)
		TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CORRUPTED:
			if state == TypeData.ElementState.WEAKENED:
				var share: float = 1.0 - DuelStats.firm(1.0 - (strength if strength > 0.0 else config.weakened_multiplier), power)
				weakened_share = minf(weakened_share, share) if has(state) else share
			elif state == TypeData.ElementState.ARMOR_BROKEN:
				var bonus: float = (strength if strength > 0.0 else config.armor_broken_multiplier - 1.0) * power
				armor_bonus = maxf(armor_bonus, bonus) if has(state) else bonus
			until[state] = maxi(until.get(state, 0) as int, round + 1 + extra_rounds)
			if longer:
				extend(state)
	_note(state)


# --- Gli stati persi in questo giro (Ritorno) ---

## Comincia un giro: da adesso si ricorda quello che ha.
func note_round() -> void:
	_seen.clear()
	for state: int in NAMES:
		_note(state)


func _note(state: int) -> void:
	if state == STUNNED or not has(state):
		return
	var seen: Dictionary = _seen.get_or_add(state, {})
	var now: Dictionary = {"uses": uses.get(state, 0), "marked": marked_until.get(state, 0), "until": until.get(state, 0),
		"stacks": burn_stacks if state == TypeData.ElementState.BURN else 0, "turns": burn_turns if state == TypeData.ElementState.BURN else 0,
		"power": power_of(state), "armor": armor_bonus, "weak": 1.0 - weakened_share}
	for key: String in now:
		seen[key] = maxf(seen.get(key, 0.0), now[key])


# Cosa manca, rispetto al meglio di questo giro.
func _lost(state: int) -> bool:
	var seen: Dictionary = _seen[state]
	if state == TypeData.ElementState.BURN:
		return burn_stacks < seen["stacks"] or burn_turns < seen["turns"]
	return (uses.get(state, 0) as int) < seen["uses"] or (until.get(state, 0) as int) < seen["until"] or not has(state)


## Vero se in questo giro ne ha perso qualcuno, anche solo in parte.
func lost_some() -> bool:
	return _seen.keys().any(_lost)


## Li riprende com'erano.
func take_back() -> void:
	for state: int in _seen:
		if not _lost(state):
			continue
		var seen: Dictionary = _seen[state]
		if state == TypeData.ElementState.BURN:
			burn_stacks = maxi(burn_stacks, int(seen["stacks"]))
			burn_turns = maxi(burn_turns, int(seen["turns"]))
		for held: Array in [[uses, "uses"], [marked_until, "marked"], [until, "until"]]:
			if seen[held[1]] > 0:
				held[0][state] = maxi(held[0].get(state, 0) as int, int(seen[held[1]]))
		_powers[state] = maxf(_powers.get(state, 0.0), seen["power"])
		if state == TypeData.ElementState.ARMOR_BROKEN:
			armor_bonus = maxf(armor_bonus, seen["armor"])
		elif state == TypeData.ElementState.WEAKENED:
			weakened_share = minf(weakened_share, 1.0 - seen["weak"])


## Gli stati che finiscono col giro, non quando agiscono.
static func lasts_rounds(state: int) -> bool:
	return state in [TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CORRUPTED]


## Quanto è forte lo stato, per l'Affinità di chi l'ha lasciato (1 = come sempre).
func power_of(state: int) -> float:
	return _powers.get(state, 1.0)


func _longest() -> float:
	return config.wide_stats.affinity_time_max if config.wide_stats != null else 1.0


## Il corrotto che non finisce più, e quello che torna alla durata normale.
func make_endless(state: int) -> void:
	until[state] = ENDLESS


func reset_duration(state: int) -> void:
	until[state] = round + 1


func is_endless(state: int) -> bool:
	return (until.get(state, 0) as int) >= ENDLESS


## Vero se il boss ha lo stato, anche solo segnato.
func has(state: int) -> bool:
	return count(state) > 0


## Vero se deve ancora agire (rallentato, confuso, stordito).
func is_waiting(state: int) -> bool:
	return (uses.get(state, 0) as int) > 0


## Quanti strati o cariche (1 per gli stati che non si contano).
func count(state: int) -> int:
	match state:
		TypeData.ElementState.BURN:
			return burn_stacks if burn_turns > 0 else 0
		TypeData.ElementState.CHARGED, TypeData.ElementState.UNBALANCED:
			return uses.get(state, 0) as int
		TypeData.ElementState.SLOW, TypeData.ElementState.CONFUSED, STUNNED:
			return 1 if is_waiting(state) or (marked_until.get(state, 0) as int) >= round else 0
		TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CORRUPTED:
			return 1 if (until.get(state, 0) as int) >= round else 0
	return 0


## Quanti stati diversi ha addosso.
func distinct() -> int:
	var total: int = 0
	for state: int in NAMES:
		if has(state):
			total += 1
	return total


## Toglie lo stato, com'è.
func consume(state: int) -> void:
	if state == TypeData.ElementState.BURN:
		burn_stacks = 0
		burn_turns = 0
	uses.erase(state)
	marked_until.erase(state)
	until.erase(state)
	_extended.erase(state)


## Una volta in meno (una carica, uno sbilanciato). Falso se non ce n'erano.
func use_one(state: int) -> bool:
	var left: int = uses.get(state, 0) as int
	if left <= 0:
		return false
	uses[state] = left - 1
	if left == 1:
		_extended.erase(state)
	return true


## Rallentato, confuso, stordito agiscono adesso (turno del boss): una volta in
## meno, e restano segnati fino alla fine del turno dopo del giocatore.
func act(state: int) -> bool:
	if not use_one(state):
		return false
	marked_until[state] = round + 1
	return true


## Agirà una volta di più (il confuso che sbatte contro una protezione).
func act_again(state: int) -> void:
	uses[state] = (uses.get(state, 0) as int) + 1
	_note(state)


## Uno stato appena lasciato entra a fondo: un giro in più, anche se durava già di più.
func deepen(state: int) -> void:
	if not has(state):
		return
	match state:
		TypeData.ElementState.BURN:
			burn_turns += 1
		TypeData.ElementState.CHARGED:
			uses[state] = mini(count(state) + 1, maxi(config.charged_max, 1))
		TypeData.ElementState.UNBALANCED, TypeData.ElementState.SLOW, TypeData.ElementState.CONFUSED:
			act_again(state)
		TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CORRUPTED:
			if not is_endless(state):
				until[state] = (until[state] as int) + 1
	_note(state)


## Un giro in più a uno stato che c'è (una volta sola finché resta; mai allo stordito).
func extend(state: int) -> void:
	if state == STUNNED or not has(state) or _extended.has(state):
		return
	_extended[state] = true
	match state:
		TypeData.ElementState.BURN:
			burn_turns += 1
		TypeData.ElementState.CHARGED:
			uses[state] = mini(count(state) + 1, maxi(config.charged_max, 1))
		TypeData.ElementState.UNBALANCED, TypeData.ElementState.SLOW, TypeData.ElementState.CONFUSED:
			uses[state] = (uses.get(state, 0) as int) + 1
		_:
			if not is_endless(state):
				until[state] = (until[state] as int) + 1
	_note(state)


## Quanti stati si possono ancora allungare.
func can_extend() -> int:
	return NAMES.keys().filter(_extendable).size()


func _extendable(state: int) -> bool:
	if state == TypeData.ElementState.CHARGED and count(state) >= maxi(config.charged_max, 1):
		return false
	return state != STUNNED and has(state) and not _extended.has(state) and not is_endless(state)


## Allunga i primi count che può. Dice quanti.
func extend_some(count: int) -> int:
	var chosen: Array = NAMES.keys().filter(_extendable).slice(0, count)
	for state: int in chosen:
		extend(state)
	return chosen.size()


func extend_all() -> void:
	for state: int in NAMES:
		extend(state)


## Gli stati che ci sono ricominciano da capo: durata intera, e chi aveva già agito agisce
## ancora (Mangia tutto). Lo stordito no.
## only = solo questi (vuoto = tutti).
func start_over(only: Array[int] = []) -> void:
	for state: int in NAMES:
		if state == STUNNED or not has(state) or not only.is_empty() and not only.has(state):
			continue
		_extended.erase(state)
		match state:
			TypeData.ElementState.BURN:
				burn_turns = maxi(burn_turns, config.burn_state_turns)
			TypeData.ElementState.CHARGED:
				pass
			TypeData.ElementState.UNBALANCED, TypeData.ElementState.SLOW, TypeData.ElementState.CONFUSED:
				uses[state] = maxi(uses.get(state, 0) as int, 1)
			_:
				until[state] = maxi(until.get(state, 0) as int, round + 1)


## Un turno di bruciatura è passato (held = qualcosa la tiene accesa).
func burn_passed(held: bool) -> void:
	if held:
		return
	burn_turns -= 1
	if burn_turns <= 0:
		consume(TypeData.ElementState.BURN)


## A fine giro: toglie quello che è finito.
func expire() -> void:
	for state: int in until.keys():
		if round >= (until[state] as int):
			consume(state)


## Fine del turno del giocatore: finiscono i segni di chi ha già agito.
func expire_marks() -> void:
	for state: int in marked_until.keys():
		if round >= (marked_until[state] as int):
			marked_until.erase(state)
			if not is_waiting(state):
				_extended.erase(state)


## Gli stati in parole, coi numeri di quelli che si contano. more dice cosa aggiungere
## a uno stato (stato → testo).
func names(more: Dictionary = {}) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for state: int in NAMES:
		if not has(state):
			continue
		var text: String = NAMES[state]
		var number: int = count(state)
		if state == TypeData.ElementState.BURN or number > 1:
			text += " ×%d" % number
		if is_endless(state):
			text += " ∞"
		out.append(text + (more.get(state, "") as String))
	return out

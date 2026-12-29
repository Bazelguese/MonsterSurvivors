class_name LinkRules
extends RefCounted
## Le regole pure dei colpi legati (progetto del 2026-12-22, parti 2, 3 e 7):
## quale carattere vale in coda, quanto cresce una mossa, quanto costa, cosa le
## si può dare. Senza stato: le usano chi lancia, chi paga e chi disegna.
## "moves" è la coda in ordine, "gems" la gemma di ogni posto (null = nessuna),
## "place" il posto contato da zero.

## I numeri di una mossa che si allargano con la misura.
const GROWN: Array[String] = ["radius", "width", "hit_radius", "burst_radius", "angle_degrees", "attack_range"]
## I soli secondi caratteri utili a una mossa che non colpisce al lancio.
const NEUTRAL_SECONDS: Array[MoveCharacterData.Id] = [MoveCharacterData.Id.HELPER, MoveCharacterData.Id.CLOSER, MoveCharacterData.Id.PIVOT, MoveCharacterData.Id.SAP]
## Cosa fa una mossa alla catena: la comincia (o non ci entra), la spezza, corre
## lungo i fili.
enum Chain { STARTS, BREAKS, RUNS }


static func holds(when: MoveCharacterData.When, place: int, total: int) -> bool:
	match when:
		MoveCharacterData.When.FIRST:
			return place == 0
		MoveCharacterData.When.NOT_LAST:
			return place < total - 1
		MoveCharacterData.When.MIDDLE:
			return place > 0 and place < total - 1
		MoveCharacterData.When.NOT_FIRST:
			return place > 0
		MoveCharacterData.When.LAST:
			return place == total - 1
	return true


## I caratteri che valgono per la mossa al posto place: il suo, poi quello che
## aggiunge la gemma.
static func active_at(moves: Array[TechniqueData], gems: Array[MoveGemData], place: int) -> Array[MoveCharacterData.Id]:
	var active: Array[MoveCharacterData.Id] = []
	var total: int = moves.size()
	var gem: MoveGemData = gems[place]
	# Assolo: se le mosse della coda sono tutte sue, i loro caratteri valgono in ogni posto.
	var alone: bool = moves.all(func(move: TechniqueData) -> bool: return move.keeps_character)
	_add_if_holds(active, moves[place].character, place, total, alone or _is(gem, MoveGemData.Id.STUBBORN))
	if _is(gem, MoveGemData.Id.DOUBLE):
		_add_if_holds(active, gem.second, place, total)
	# Specchio: il carattere fisso della mossa prima, che qui vale comunque.
	if _is(gem, MoveGemData.Id.MIRROR) and place > 0:
		_add_if_holds(active, moves[place - 1].character, place, total, true)
	return active


## Tutti i caratteri della mossa al posto place, da scrivere: [carattere, se vale].
static func shown_at(moves: Array[TechniqueData], gems: Array[MoveGemData], place: int) -> Array[Array]:
	var active: Array[MoveCharacterData.Id] = active_at(moves, gems, place)
	var own: Array[MoveCharacterData] = [moves[place].character]
	if _is(gems[place], MoveGemData.Id.DOUBLE):
		own.append(gems[place].second)
	if _is(gems[place], MoveGemData.Id.MIRROR) and place > 0:
		own.append(moves[place - 1].character)
	var shown: Array[Array] = []
	for k: int in own.size():
		if own[k] != null and own.find(own[k]) == k:
			shown.append([own[k], active.has(own[k].id)])
	return shown


## Quanto è più grande la mossa al posto place, con linked nemici già legati
## quando parte.
static func scale_at(moves: Array[TechniqueData], gems: Array[MoveGemData], place: int, linked: int, config: LinksConfig) -> float:
	var active: Array[MoveCharacterData.Id] = active_at(moves, gems, place)
	var scale: float = config.opener_scale if active.has(MoveCharacterData.Id.OPENER) else 1.0
	if place > 0 and active_at(moves, gems, place - 1).has(MoveCharacterData.Id.HELPER):
		scale *= config.helper_scale
	if active.has(MoveCharacterData.Id.SNOWBALL):
		scale *= minf(1.0 + config.snowball_per_link * linked, config.snowball_max)
	return minf(scale, config.growth_cap)


## Allarga la mossa (linee e coni si allungano solo di length_share) senza superare
## growth_cap volte i valori di fuori dalla raffica (outside, per nome; se
## manca vale quello di adesso). Risponde i valori cambiati, da rimettere dopo.
static func grow(move: TechniqueData, outside: Dictionary, scale: float, config: LinksConfig) -> Dictionary:
	var changed: Dictionary = {}
	var long_shape: bool = move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE
	for property: String in GROWN:
		var now: float = move.get(property)
		var factor: float = scale
		var cap: float = config.growth_cap
		if property == "attack_range":
			# Per cerchi e punti è la gittata della mira: non cambia.
			if not long_shape:
				continue
			factor = 1.0 + (scale - 1.0) * config.length_share
			cap = 1.0 + (config.growth_cap - 1.0) * config.length_share
		if now <= 0.0:
			continue
		var limit: float = float(outside.get(property, now)) * cap
		if property == "angle_degrees":
			limit = minf(limit, 360.0)
		# Un'alterazione che da sola supera il tetto resta com'è.
		var grown: float = maxf(now, minf(now * factor, limit))
		if grown != now:
			changed[property] = now
			move.set(property, grown)
	return changed


## Quante mosse stanno in coda: una in più con Quarta corda.
static func capacity(gems: Array[MoveGemData], base: int) -> int:
	return base + 1 if _has(gems, MoveGemData.Id.FOURTH) else base


## Lesto (falena): un posto in più se fra le mosse della coda (con quella che entra) ce n'è
## una senza danno di chi ha la passiva. passives: per mostro. spare: i posti che la coda ha
## già in più per un'altra passiva (Risparmiatore, Curioso): non si sommano.
static func quick_place(moves: Array[TechniqueData], owners: PackedInt32Array, passives: Array[PassiveData], spare: int = 0) -> int:
	if spare > 0:
		return 1
	for k: int in moves.size():
		var passive: PassiveData = passives[owners[k]] if owners[k] < passives.size() else null
		if passive != null and passive.effect == PassiveData.Effect.QUICK and moves[k].is_harmless():
			return 1
	return 0


## Non costa Focus: Prestito su di lei, o Staffetta sulla mossa prima.
static func is_free(gems: Array[MoveGemData], place: int) -> bool:
	return is_loan(gems, place) or is_gifted(gems, place)


static func is_loan(gems: Array[MoveGemData], place: int) -> bool:
	return _is(gems[place], MoveGemData.Id.LOAN)


static func is_gifted(gems: Array[MoveGemData], place: int) -> bool:
	return place > 0 and _is(gems[place - 1], MoveGemData.Id.RELAY)


## Ripetere un mostro non costa di più: Quarta corda vale per le mosse
## confermate dopo di lei.
static func waives_repeat(gems: Array[MoveGemData], place: int) -> bool:
	return _has(gems.slice(0, place), MoveGemData.Id.FOURTH)


## Il Focus in più della sua gemma.
static func gem_cost(gems: Array[MoveGemData], place: int) -> float:
	return 0.0 if gems[place] == null else gems[place].focus_cost


## Il prezzo di una mossa che non è gratis: di base, ripetizioni, sconto (share)
## e gemma. L'unico posto dove si fa questo conto.
static func price(base: float, repeat_cost: float, share: float, repeat: int, extra: float) -> float:
	return (base + repeat_cost * repeat) * share + extra


## Il Focus della mossa al posto place: repeat = quante mosse dello stesso
## mostro ha già davanti, share = lo sconto sul costo (non sulla gemma).
static func cost(base: float, repeat_cost: float, share: float, repeat: int, gems: Array[MoveGemData], place: int) -> float:
	if is_free(gems, place):
		return 0.0
	return price(base, repeat_cost, share, 0 if waives_repeat(gems, place) else repeat, gem_cost(gems, place))


## Per quanto la gemma moltiplica un numero della mossa: danno e danno al
## secondo, o ricarica. L'unico posto dove si legge questo prezzo: lo usano il
## lancio e chi scrive i numeri.
static func gem_factor(gem: MoveGemData, property: String) -> float:
	if gem == null:
		return 1.0
	match property:
		"damage", "damage_per_second":
			return gem.damage_multiplier
		"cooldown":
			return gem.cooldown_multiplier
	return 1.0


## Le gemme che a questa mossa servono: niente di inutile né di gratis.
static func useful_gems(move: TechniqueData, config: LinksConfig) -> Array[MoveGemData]:
	var harms: bool = move.damage > 0.0 or move.damage_per_second > 0.0
	# Su Gancio, Domino e Spalla (o senza carattere) Testarda non cambia niente.
	var placed: bool = move.character != null and not move.character.id in [MoveCharacterData.Id.HOOK, MoveCharacterData.Id.DOMINO, MoveCharacterData.Id.HELPER]
	var useful: Array[MoveGemData] = []
	for gem: MoveGemData in config.gems:
		match gem.id:
			MoveGemData.Id.LONG_THREAD:
				if not move.strikes_at_launch():
					continue
			MoveGemData.Id.RELAY:
				if not harms:
					continue
			MoveGemData.Id.STUBBORN:
				if not harms or not placed:
					continue
		useful.append(gem)
	return useful


## I secondi caratteri che Doppia natura può proporre a questa mossa.
static func second_characters(move: TechniqueData, config: LinksConfig) -> Array[MoveCharacterData]:
	var seconds: Array[MoveCharacterData] = []
	var strikes: bool = move.strikes_at_launch()
	for character: MoveCharacterData in config.characters:
		if move.character != null and character.id == move.character.id:
			continue
		if strikes or NEUTRAL_SECONDS.has(character.id):
			seconds.append(character)
	return seconds


static func _is(gem: MoveGemData, id: MoveGemData.Id) -> bool:
	return gem != null and gem.id == id


static func _has(gems: Array[MoveGemData], id: MoveGemData.Id) -> bool:
	return gems.any(func(gem: MoveGemData) -> bool: return _is(gem, id))


static func _add_if_holds(active: Array[MoveCharacterData.Id], character: MoveCharacterData, place: int, total: int, anywhere: bool = false) -> void:
	if character == null or active.has(character.id):
		return
	if anywhere or holds(character.when, place, total):
		active.append(character.id)

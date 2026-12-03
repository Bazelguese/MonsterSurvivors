class_name ProgressionSystem
extends Node
## Sistema Progressione: esperienza, livelli e carte di level-up.
## Ogni nemico sconfitto dà esperienza. A ogni livello il gioco si ferma e
## vengono proposte delle carte: se ne sceglie una, che fa crescere una
## tecnica, una reazione o il domatore. Si può rimescolare poche volte per run.
##
## La carta scelta viene solo annunciata con un segnale: a cambiare il numero
## ci pensa il sistema che lo possiede (squadra, orda, domatore, tempo).

## L'esperienza è cambiata: quanta ce n'è, quanta ne serve per il prossimo
## livello, e il livello attuale.
signal xp_changed(xp: float, needed: float, level: int)
## La scelta delle carte è aperta (il gioco deve fermarsi) o si è chiusa.
signal level_up_changed(active: bool)
## Le carte tra cui scegliere, con per ognuna a chi è rivolta (in parole), e
## quante rimescolate restano.
signal cards_offered(level: int, cards: Array[CardData], targets: PackedStringArray, rerolls_left: int)
## Una carta è stata scelta: chi possiede il numero che cambia lo cambia.
signal card_applied(card: CardData)
## Com'è finita una proposta: la carta scelta (vuota se si è rimescolato) e
## quelle scartate. Serve al registro di playtest.
signal cards_resolved(chosen: CardData, discarded: Array[CardData])

@export var config: ProgressionConfig

var level: int = 1
var xp: float = 0.0
var _defeated_seen: int = 0
# Livelli già raggiunti di cui manca ancora la scelta della carta.
var _pending_levels: int = 0
var _choosing: bool = false
var _offer: Array[CardData] = []
var _rerolls_left: int = 0
var _run_over: bool = false
# La squadra: i mostri, i loro elementi e quante carte ha già preso ognuno.
var _squad: Array[MonsterData] = []
var _squad_types: Array[TypeData] = []
var _cards_taken: Dictionary = {}


func _ready() -> void:
	_rerolls_left = config.rerolls_per_run
	xp_changed.emit(xp, _needed(), level)


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug: un livello subito.
	if event.is_action_pressed(&"debug_level_up") and not _run_over:
		_gain(_needed() - xp)


## Da collegare al segnale techniques_ready della squadra: da qui si sa chi
## c'è in squadra, per proporre solo le carte che servono a qualcuno.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	_squad.clear()
	_squad_types.clear()
	for data: MonsterData in owners:
		if _squad.has(data):
			continue
		_squad.append(data)
		for element: TypeData in [data.primary_type, data.secondary_type]:
			if element != null and not _squad_types.has(element):
				_squad_types.append(element)


## Da collegare al segnale enemies_defeated dell'orda.
func on_enemies_defeated(total: int) -> void:
	var gained: int = total - _defeated_seen
	_defeated_seen = total
	if gained > 0 and not _run_over:
		_gain(gained * config.xp_per_enemy)


## Da collegare al segnale card_picked della schermata delle carte.
func on_card_picked(index: int) -> void:
	if not _choosing or index < 0 or index >= _offer.size():
		return
	var chosen: CardData = _offer[index]
	var discarded: Array[CardData] = []
	for k: int in _offer.size():
		if k != index:
			discarded.append(_offer[k])
	var owner_data: MonsterData = _owner_of(chosen)
	if owner_data != null:
		_cards_taken[owner_data] = _cards_taken.get(owner_data, 0) + 1
	card_applied.emit(chosen)
	cards_resolved.emit(chosen, discarded)
	_pending_levels -= 1
	if _pending_levels > 0:
		_offer_cards([])
	else:
		_choosing = false
		_offer.clear()
		level_up_changed.emit(false)


## Da collegare al segnale reroll_requested della schermata delle carte:
## butta le carte proposte e ne pesca altre, se restano rimescolate.
func on_reroll_requested() -> void:
	if not _choosing or _rerolls_left <= 0:
		return
	_rerolls_left -= 1
	var thrown: Array[CardData] = _offer.duplicate()
	cards_resolved.emit(null, thrown)
	_offer_cards(thrown)


## Da collegare al segnale run_ended del sistema Run.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


func _needed() -> float:
	return config.first_level_xp + config.xp_growth_per_level * (level - 1)


func _gain(amount: float) -> void:
	xp += amount
	while xp >= _needed():
		xp -= _needed()
		level += 1
		_pending_levels += 1
	xp_changed.emit(xp, _needed(), level)
	if _pending_levels > 0 and not _choosing:
		_choosing = true
		level_up_changed.emit(true)
		_offer_cards([])


# Pesca le carte da proporre e le annuncia. "avoid": carte appena buttate con
# una rimescolata, da non riproporre se ce ne sono abbastanza altre.
func _offer_cards(avoid: Array[CardData]) -> void:
	_offer = _draw(avoid)
	if _offer.is_empty():
		# Nessuna carta possibile: il livello sale lo stesso, senza scelta.
		_pending_levels = 0
		_choosing = false
		level_up_changed.emit(false)
		return
	var targets: PackedStringArray = PackedStringArray()
	for offered: CardData in _offer:
		targets.append(_target_text(offered))
	# Il livello della proposta: l'ultimo raggiunto meno quelli ancora da scegliere dopo.
	cards_offered.emit(level - _pending_levels + 1, _offer, targets, _rerolls_left)


# Le carte da proporre: per ognuna prima si tira a sorte il genere, con le
# quote dei dati, poi una carta di quel genere tra quelle che hanno senso
# per questa squadra. Niente doppioni nella stessa proposta.
func _draw(avoid: Array[CardData]) -> Array[CardData]:
	var pools: Array = [[], [], []]
	var fallback: Array = [[], [], []]
	for candidate: CardData in config.cards:
		if not _is_available(candidate):
			continue
		if avoid.has(candidate):
			(fallback[candidate.kind] as Array).append(candidate)
		else:
			(pools[candidate.kind] as Array).append(candidate)
	var shares: Array[float] = [config.technique_share, config.reaction_share, config.tamer_share]
	var drawn: Array[CardData] = []
	for n: int in config.cards_offered:
		var total: float = 0.0
		for kind: int in 3:
			if not (pools[kind] as Array).is_empty():
				total += shares[kind]
		if total <= 0.0:
			# Finite le carte nuove: si ripesca tra quelle appena buttate.
			pools = fallback
			fallback = [[], [], []]
			for kind: int in 3:
				if not (pools[kind] as Array).is_empty():
					total += shares[kind]
			if total <= 0.0:
				break
		var roll: float = randf() * total
		for kind: int in 3:
			var pool: Array = pools[kind]
			if pool.is_empty():
				continue
			roll -= shares[kind]
			if roll <= 0.0 or kind == 2:
				drawn.append(pool.pop_at(randi() % pool.size()))
				break
	# Se l'ultimo genere era vuoto il giro sopra può non aver pescato: si riempie con quel che resta.
	for kind: int in 3:
		var rest: Array = pools[kind]
		while drawn.size() < config.cards_offered and not rest.is_empty():
			drawn.append(rest.pop_at(randi() % rest.size()))
	return drawn


# Una carta ha senso per questa squadra?
func _is_available(candidate: CardData) -> bool:
	match candidate.kind:
		CardData.Kind.TECHNIQUE:
			var owner_data: MonsterData = _owner_of(candidate)
			return owner_data != null and _cards_taken.get(owner_data, 0) < config.max_cards_per_monster
		CardData.Kind.REACTION:
			return candidate.reaction != null and _squad_types.has(candidate.reaction.element_a) and _squad_types.has(candidate.reaction.element_b)
	return true


# Il mostro della squadra che ha la tecnica di una carta (vuoto se nessuno).
func _owner_of(candidate: CardData) -> MonsterData:
	if candidate.kind != CardData.Kind.TECHNIQUE or candidate.technique == null:
		return null
	for data: MonsterData in _squad:
		if data.techniques_at(0).has(candidate.technique):
			return data
	return null


# A chi è rivolta una carta, in parole, per la schermata.
func _target_text(candidate: CardData) -> String:
	match candidate.kind:
		CardData.Kind.TECHNIQUE:
			var owner_data: MonsterData = _owner_of(candidate)
			return "%s  ·  %s" % [owner_data.display_name if owner_data != null else "?", candidate.technique.display_name]
		CardData.Kind.REACTION:
			return "Reazione  ·  %s" % candidate.reaction.display_name
	return "Domatore"

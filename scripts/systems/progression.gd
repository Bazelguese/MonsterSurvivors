class_name ProgressionSystem
extends Node
## Sistema Progressione: esperienza, livelli e carte di level-up.
## Ogni nemico sconfitto dà esperienza. A ogni livello il gioco si ferma e
## vengono proposte delle carte: se ne sceglie una. Si può rimescolare poche
## volte per run. Le carte (DESIGN.md, "Level-up"):
## - di un mostro della squadra (le quote di MOSSE.md, sezione 5): una mossa
##   nuova, il potenziamento di una mossa che ha, una sua statistica, +1
##   livello o un po' di esperienza. Le carte generiche (mossa nuova,
##   statistica, livello, esperienza) sono un file solo per genere: il mostro
##   lo sceglie la progressione quando le propone, una carta per mostro, e per
##   livello ed esperienza il mostro più indietro esce più spesso. La mossa
##   nuova (passo M8 del piano delle mosse) è una della lista del mostro che
##   non ha: gruppo d'inizio e lista a livello (anche di livello più alto),
##   mai quelle da obiettivo né le firme; può essere una mossa rifiutata. Esce
##   anche coi posti pieni: a impararla (o a far scegliere chi sostituire) ci
##   pensa il sistema Mosse. Il potenziamento oggi non ha carte (le 32 carte
##   di tecnica sono state tolte; arrivano con M9): la sua quota non esce e
##   gli altri generi escono di più in proporzione;
## - di una reazione coi due elementi in squadra;
## - del domatore.
##
## La carta scelta viene solo annunciata con un segnale: a cambiare il numero
## ci pensa il sistema che lo possiede (squadra, livelli dei mostri, orda,
## domatore, tempo).

## L'esperienza è cambiata: quanta ce n'è, quanta ne serve per il prossimo
## livello, e il livello attuale.
signal xp_changed(xp: float, needed: float, level: int)
## La scelta delle carte è aperta (il gioco deve fermarsi) o si è chiusa.
signal level_up_changed(active: bool)
## Le carte tra cui scegliere, con per ognuna a chi è rivolta (in parole), e
## quante rimescolate restano. Le carte di un mostro sono copie che dicono a
## quale mostro vanno (CardData.monster, nome, sprite e livello).
signal cards_offered(level: int, cards: Array[CardData], targets: PackedStringArray, rerolls_left: int)
## Una carta è stata scelta: chi possiede il numero che cambia lo cambia.
signal card_applied(card: CardData)
## Com'è finita una proposta: la carta scelta (vuota se si è rimescolato) e
## quelle scartate. Serve al registro di playtest.
signal cards_resolved(chosen: CardData, discarded: Array[CardData])
## Patto della rinuncia: al livello level la scelta delle carte è saltata (il
## gioco non si ferma). reason: il nome dell'offerta, per l'avviso a schermo.
signal level_up_skipped(level: int, reason: String)

## Quanti generi di carta ci sono (CardData.Kind).
const KIND_COUNT: int = 7

@export var config: ProgressionConfig
## I posti per le mosse (move_slots), per dire sulla carta "mossa nuova" se
## prenderla vuol dire sostituire una mossa. Vuoto: non lo dice.
@export var squad_config: SquadConfig

var level: int = 1
var xp: float = 0.0
var _defeated_seen: int = 0
# Livelli già raggiunti di cui manca ancora la scelta della carta.
var _pending_levels: int = 0
var _choosing: bool = false
var _offer: Array[CardData] = []
var _rerolls_left: int = 0
var _run_over: bool = false
# La squadra, uno per slot, e gli elementi che ci sono.
var _squad: Array[MonsterData] = []
# Le mosse che ogni slot ha nei suoi posti (i file): i potenziamenti sono per
# queste, le mosse nuove sono quelle che non ci sono. Un Array[TechniqueData] per slot.
var _squad_moves: Array = []
var _squad_types: Array[TypeData] = []
# Le mosse prese con una carta "mossa nuova" in questa pausa, che il mostro
# non ha ancora nei posti (aspetta di scegliere chi sostituire): non si
# ripropongono nella stessa pausa. Array di [slot, mossa].
var _claimed_moves: Array = []
# Come appare ogni mostro adesso (dalla squadra) e il suo livello (dai Livelli
# dei mostri). Senza i Livelli dei mostri non escono carte livello ed esperienza.
var _monster_names: PackedStringArray = PackedStringArray()
var _monster_sprites: Array[Texture2D] = []
var _monster_levels: PackedInt32Array = PackedInt32Array()
var _monster_needed: PackedFloat32Array = PackedFloat32Array()
var _levels_known: bool = false
# Lo stadio di ogni mostro (dalla squadra).
var _monster_stages: PackedInt32Array = PackedInt32Array()
# Mentre si sceglie la passiva di un'evoluzione le carte aspettano: i livelli
# raggiunti intanto restano da scegliere e si aprono appena l'evoluzione finisce.
var _held_by_evolution: bool = false
# Patto della rinuncia: quante prossime scelte di level-up saltare, e perché.
var _skips_left: int = 0
var _skip_reason: String = ""


func _ready() -> void:
	_rerolls_left = config.rerolls_per_run
	xp_changed.emit(xp, _needed(), level)


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug: un livello subito.
	if event.is_action_pressed(&"debug_level_up") and not _run_over:
		_gain(_needed() - xp)


## Da collegare al segnale techniques_ready della squadra: da qui si sa chi
## c'è in squadra (e in che slot), per proporre solo le carte che servono a qualcuno.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_squad.clear()
	_squad_types.clear()
	_squad_moves.clear()
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while _squad.size() <= slot:
			_squad.append(null)
			var none: Array[TechniqueData] = []
			_squad_moves.append(none)
		_squad[slot] = owners[k]
		if k < techniques.size() and techniques[k] != null:
			(_squad_moves[slot] as Array[TechniqueData]).append(techniques[k].source_file())
	for data: MonsterData in _squad:
		if data == null:
			continue
		for element: TypeData in data.elements():
			if not _squad_types.has(element):
				_squad_types.append(element)


## Da collegare al segnale monster_replaced della squadra (patto di
## reclutamento): quello che il vecchio mostro aveva preso con le carte se ne
## va con lui.
func on_monster_replaced(monster: int, _data: MonsterData, _level: int, _passive: PassiveData) -> void:
	_claimed_moves = _claimed_moves.filter(func(entry: Array) -> bool: return entry[0] != monster)


## Da collegare al segnale pact_accepted del sistema Patto: il costo "rinunci
## alla prossima scelta di level-up" (SKIP_LEVEL_UP). Al prossimo livello del
## giocatore niente carte, con un avviso (level_up_skipped).
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, _slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.SKIP_LEVEL_UP:
		return
	_skips_left += maxi(roundi(offer.amount), 0)
	_skip_reason = offer.display_name


## Quante prossime scelte di level-up verranno saltate (per l'HUD e le prove).
func skips_left() -> int:
	return _skips_left


## Da collegare al segnale monster_names_changed della squadra: i nomi dello
## stadio in cui è ogni mostro, per le carte.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_monster_names = names


## Da collegare al segnale monster_stages_changed della squadra: lo stadio di
## ogni mostro.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_monster_stages = stages.duplicate()


## Da collegare al segnale evolution_changed dell'evoluzione: mentre si sceglie
## la passiva di un'evoluzione le carte non si aprono; finita l'evoluzione si
## aprono quelle dei livelli raggiunti intanto. Le due pause vanno una dopo
## l'altra, senza perdere niente.
func on_evolution_changed(active: bool) -> void:
	_held_by_evolution = active
	if not active:
		_open_if_pending()


## Da collegare al segnale monster_sprites_changed della squadra: lo sprite
## dello stadio in cui è ogni mostro, per le carte.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_monster_sprites = sprites


## Da collegare al segnale level_changed dei Livelli dei mostri: il livello di
## ogni mostro, per scriverlo sulle carte e per aiutare chi è indietro.
func on_monster_level_changed(monster: int, monster_level: int, _xp: float, needed: float) -> void:
	if monster < 0:
		return
	if _monster_levels.size() <= monster:
		_monster_levels.resize(monster + 1)
		_monster_needed.resize(monster + 1)
	_monster_levels[monster] = monster_level
	_monster_needed[monster] = needed
	_levels_known = true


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
	if chosen.kind == CardData.Kind.NEW_MOVE and chosen.monster >= 0:
		_claimed_moves.append([chosen.monster, chosen.technique])
	card_applied.emit(chosen)
	cards_resolved.emit(chosen, discarded)
	_pending_levels -= 1
	if _pending_levels > 0:
		_offer_cards([])
	else:
		_choosing = false
		_offer.clear()
		_claimed_moves.clear()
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
	_open_if_pending()


# Apre la scelta delle carte se ci sono livelli da scegliere e niente la blocca.
func _open_if_pending() -> void:
	# Patto della rinuncia: i prossimi livelli passano senza carte.
	while _skips_left > 0 and _pending_levels > 0 and not _choosing and not _run_over:
		_skips_left -= 1
		_pending_levels -= 1
		level_up_skipped.emit(level - _pending_levels, _skip_reason)
	if _pending_levels > 0 and not _choosing and not _held_by_evolution and not _run_over:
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
# quote dei dati, poi una carta di quel genere tra quelle che hanno senso per
# questa squadra (pesate: per livello ed esperienza il mostro più indietro
# pesa di più). Niente doppioni nella stessa proposta: la stessa carta allo
# stesso mostro esce una volta sola (la stessa carta generica può uscire per
# due mostri diversi, così si sceglie chi aiutare).
func _draw(avoid: Array[CardData]) -> Array[CardData]:
	var pools: Array = []
	var fallback: Array = []
	for kind: int in KIND_COUNT:
		pools.append([])
		fallback.append([])
	for candidate: Dictionary in _candidates():
		var thrown: bool = false
		for old: CardData in avoid:
			if old.source() == candidate.card and old.monster == candidate.monster:
				thrown = true
				break
		var target: Array = fallback[candidate.card.kind] if thrown else pools[candidate.card.kind]
		target.append(candidate)
	var shares: PackedFloat32Array = _kind_shares()
	var drawn: Array[CardData] = []
	for n: int in config.cards_offered:
		var total: float = 0.0
		for kind: int in KIND_COUNT:
			if not (pools[kind] as Array).is_empty():
				total += shares[kind]
		if total <= 0.0:
			# Finite le carte nuove: si ripesca tra quelle appena buttate.
			pools = fallback
			fallback = []
			for kind: int in KIND_COUNT:
				fallback.append([])
				if not (pools[kind] as Array).is_empty():
					total += shares[kind]
			if total <= 0.0:
				break
		var roll: float = randf() * total
		var picked_kind: int = -1
		for kind: int in KIND_COUNT:
			if (pools[kind] as Array).is_empty() or shares[kind] <= 0.0:
				continue
			picked_kind = kind
			roll -= shares[kind]
			if roll <= 0.0:
				break
		drawn.append(_make_offer(_pick_weighted(pools[picked_kind])))
	# Se le quote dei generi rimasti erano zero il giro sopra si ferma: si riempie con quel che resta.
	for kind: int in KIND_COUNT:
		var rest: Array = pools[kind]
		while drawn.size() < config.cards_offered and not rest.is_empty():
			drawn.append(_make_offer(_pick_weighted(rest)))
	return drawn


# Quanto spesso esce ogni genere (CardData.Kind), sul totale delle carte.
func _kind_shares() -> PackedFloat32Array:
	var shares: PackedFloat32Array = PackedFloat32Array()
	shares.resize(KIND_COUNT)
	shares[CardData.Kind.TECHNIQUE] = config.monster_share * config.monster_upgrade_share
	shares[CardData.Kind.NEW_MOVE] = config.monster_share * config.monster_new_move_share
	shares[CardData.Kind.REACTION] = config.reaction_share
	shares[CardData.Kind.TAMER] = config.tamer_share
	shares[CardData.Kind.LEVEL] = config.monster_share * config.monster_level_share
	shares[CardData.Kind.EXPERIENCE] = config.monster_share * config.monster_xp_share
	shares[CardData.Kind.STAT] = config.monster_share * config.monster_stat_share
	return shares


# Tutte le carte che hanno senso adesso, ognuna col suo mostro (-1 se non è
# la carta di un mostro) e il suo peso: {card, monster, weight}.
func _candidates() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var top_level: int = 1
	for monster_level: int in _monster_levels:
		top_level = maxi(top_level, monster_level)
	for candidate: CardData in config.cards:
		match candidate.kind:
			CardData.Kind.TECHNIQUE:
				for slot: int in _owners_of(candidate):
					list.append({card = candidate, monster = slot, weight = 1.0})
			CardData.Kind.NEW_MOVE:
				for slot: int in _squad.size():
					if _squad[slot] != null and not new_moves_of(slot).is_empty():
						list.append({card = candidate, monster = slot, weight = 1.0})
			CardData.Kind.REACTION:
				if candidate.reaction != null and _squad_types.has(candidate.reaction.element_a) and _squad_types.has(candidate.reaction.element_b):
					list.append({card = candidate, monster = -1, weight = 1.0})
			CardData.Kind.TAMER:
				list.append({card = candidate, monster = -1, weight = 1.0})
			CardData.Kind.LEVEL, CardData.Kind.EXPERIENCE:
				if not _levels_known:
					continue
				for slot: int in _squad.size():
					if _squad[slot] != null:
						var behind: int = top_level - _level_of(slot)
						list.append({card = candidate, monster = slot, weight = 1.0 + config.behind_weight_per_level * behind})
			CardData.Kind.STAT:
				for slot: int in _squad.size():
					if _squad[slot] != null:
						list.append({card = candidate, monster = slot, weight = 1.0})
	return list


# Toglie da pool una voce a caso, secondo i pesi, e la restituisce.
func _pick_weighted(pool: Array) -> Dictionary:
	var total: float = 0.0
	for entry: Dictionary in pool:
		total += entry.weight
	var roll: float = randf() * total
	for k: int in pool.size():
		roll -= pool[k].weight
		if roll <= 0.0:
			return pool.pop_at(k)
	return pool.pop_back()


# La carta da mostrare: per le carte di un mostro, una copia che dice a chi
# va (e, per la statistica, quale statistica cresce); le altre restano il file.
func _make_offer(entry: Dictionary) -> CardData:
	var card: CardData = entry.card
	var slot: int = entry.monster
	if slot < 0:
		return card
	var offer: CardData = card.make_offer(slot, _name_of(slot), _sprite_of(slot), _level_of(slot))
	if card.kind == CardData.Kind.STAT:
		offer.stat = (randi() % MonsterData.STAT_NAMES.size()) as MonsterData.Stat
		offer.display_name = "%s +%d%%" % [MonsterData.STAT_NAMES[offer.stat], roundi(card.stat_bonus * 100.0)]
		offer.description = MonsterData.STAT_EFFECTS[offer.stat]
	elif card.kind == CardData.Kind.NEW_MOVE:
		var choices: Array[TechniqueData] = new_moves_of(slot)
		var move: TechniqueData = choices[randi() % choices.size()]
		offer.technique = move
		offer.display_name = move.display_name
		var stage: int = _monster_stages[slot] if slot < _monster_stages.size() else 0
		var element: TypeData = move.element_in(_squad[slot], stage)
		offer.description = "%s · %s" % [element.display_name if element != null else "senza elemento", TechniqueInfo.describe(move)]
	return offer


## Le mosse che una carta "mossa nuova" può proporre al mostro dello slot
## slot, in ordine e senza doppioni: quelle del gruppo d'inizio e della lista
## a livello (anche di livello più alto) che hanno un file, meno quelle che ha
## nei posti, le firme e quelle già prese con una carta in questa pausa. Mai
## quelle da obiettivo (risposta 2 di Davide), che restano il premio
## dell'obiettivo. Le rifiutate ci sono (risposta 6).
func new_moves_of(slot: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if slot < 0 or slot >= _squad.size() or _squad[slot] == null:
		return list
	var data: MonsterData = _squad[slot]
	var candidates: Array[TechniqueData] = data.start_move_choices()
	for entry: MoveEntry in data.level_move_entries():
		candidates.append(entry.move)
	var owned: Array[TechniqueData] = []
	if slot < _squad_moves.size():
		owned = _squad_moves[slot]
	for move: TechniqueData in candidates:
		if move == null or list.has(move) or owned.has(move) or data.is_signature(move):
			continue
		var claimed: bool = false
		for entry: Array in _claimed_moves:
			if entry[0] == slot and entry[1] == move:
				claimed = true
		if not claimed:
			list.append(move)
	return list


# Il primo slot che ha la tecnica di una carta (-1 se nessuno).
func _owner_of(candidate: CardData) -> int:
	var slots: PackedInt32Array = _owners_of(candidate)
	return slots[0] if not slots.is_empty() else -1


# Gli slot dei mostri della squadra che hanno la tecnica di una carta (vuoto
# se nessuno): fra le mosse che hanno nei loro posti (techniques_ready e
# techniques_changed della squadra). Più di uno solo con due mostri della
# stessa linea (patto di reclutamento).
func _owners_of(candidate: CardData) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	if candidate.technique == null:
		return slots
	for slot: int in _squad_moves.size():
		if _squad[slot] != null and (_squad_moves[slot] as Array[TechniqueData]).has(candidate.technique):
			slots.append(slot)
	return slots


func _name_of(slot: int) -> String:
	if slot < _monster_names.size():
		return _monster_names[slot]
	return _squad[slot].name_at(0)


func _sprite_of(slot: int) -> Texture2D:
	if slot < _monster_sprites.size():
		return _monster_sprites[slot]
	return _squad[slot].sprite_at(0)


func _level_of(slot: int) -> int:
	return _monster_levels[slot] if slot < _monster_levels.size() else 1


# A chi è rivolta una carta, in parole, per la schermata.
func _target_text(candidate: CardData) -> String:
	var who: String = ""
	if candidate.monster >= 0:
		who = "%s  ·  Liv. %d" % [candidate.monster_name, candidate.monster_level] if _levels_known else candidate.monster_name
	match candidate.kind:
		CardData.Kind.TECHNIQUE:
			return "%s  ·  %s" % [who, candidate.technique.display_name]
		CardData.Kind.LEVEL:
			return "%s  ·  Liv. %d → %d" % [candidate.monster_name, candidate.monster_level, candidate.monster_level + candidate.levels]
		CardData.Kind.EXPERIENCE:
			var amount: float = _monster_needed[candidate.monster] * candidate.level_fraction if candidate.monster < _monster_needed.size() else 0.0
			return "%s  ·  +%d esperienza" % [who, roundi(amount)]
		CardData.Kind.STAT:
			return who
		CardData.Kind.NEW_MOVE:
			var slots_full: bool = squad_config != null and squad_config.move_slots > 0 and candidate.monster < _squad_moves.size() and (_squad_moves[candidate.monster] as Array).size() >= squad_config.move_slots
			return "%s  ·  mossa nuova%s" % [who, "  ·  posti pieni: sostituisce" if slots_full else ""]
		CardData.Kind.REACTION:
			return "Reazione  ·  %s" % candidate.reaction.display_name
	return "Domatore"

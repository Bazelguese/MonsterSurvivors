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
##   pensa il sistema Mosse. Il potenziamento (passo M9) è anche lui un file
##   solo: mostro, mossa e tipo (danno, area, gittata, ricarica, durata) li
##   sceglie la progressione fra quelli che la mossa può ancora prendere
##   (squad_config.move_upgrades: solo i numeri che la mossa ha, al massimo 3
##   tipi per mossa e ogni tipo al massimo 3 volte; il conto lo manda la
##   Squadra con technique_upgrades_changed). Un potenziamento per mostro al
##   massimo in un'offerta, come gli altri generi;
## - di una reazione coi due elementi in squadra;
## - del domatore.
##
## Coi colpi legati (links_config) c'è anche la gemma fra le carte di un mostro,
## e le quote dentro quelle carte sono quelle "con le gemme". La mossa è una a
## caso fra quelle che possono prenderne una, la gemma una a caso fra quelle
## utili (LinkRules), tranne quella che ha. Fino alla prima scelta fatta, una
## delle carte proposte è sempre una gemma.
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
const KIND_COUNT: int = 9

@export var config: ProgressionConfig
## I posti per le mosse (move_slots), per dire sulla carta "mossa nuova" se
## prenderla vuol dire sostituire una mossa, e i potenziamenti delle mosse
## (move_upgrades). Vuoto: non lo dice, e niente carte di potenziamento.
@export var squad_config: SquadConfig
## I numeri di partenza del domatore e del Focus, solo per scrivere sulle
## carte del domatore il valore "prima → dopo" (2026-12-22). Vuoti: quelle
## carte dicono solo la frase.
@export var tamer_data: TamerData
@export var time_config: TimeConfig
## I numeri dei colpi legati (vuoto = spenti: niente carte gemma).
@export var links_config: LinksConfig
## Le statistiche dei mostri: serve alle carte (sistema nuovo). Vuoto: come prima.
@export var stats_config: MonsterStatsConfig

## Il genere di una carta com'è scritto in alto a destra (CardData.Kind).
const KIND_TAGS: PackedStringArray = ["POTENZIAMENTO", "REAZIONE", "DOMATORE", "LIVELLO", "ESPERIENZA", "STATISTICA", "MOSSA NUOVA", "POTENZIAMENTO", "GEMMA"]
## Come si chiama sulla carta ogni numero di una mossa che un potenziamento
## fa crescere (i nomi sono quelli di TechniqueData).
const MOVE_NUMBER_NAMES: Dictionary = {
	"damage": "DANNO", "damage_per_second": "DANNO AL SECONDO", "radius": "RAGGIO", "width": "LARGHEZZA",
	"angle_degrees": "ANGOLO", "hit_radius": "RAGGIO DEL COLPO", "burst_radius": "RAGGIO DELLO SCOPPIO",
	"trap_spread": "APERTURA", "kill_terror_radius": "RAGGIO DEL TERRORE",
	"attack_range": "GITTATA", "chain_range": "SALTO", "cooldown": "RICARICA", "duration": "DURATA",
	"stun_seconds": "STORDIMENTO", "terror_seconds": "TERRORE", "stretch_max": "STATI FINO A", "barrier_life": "VITA DELLA BARRIERA",
}
## Quante righe di numeri al massimo su una carta.
const MAX_FACT_ROWS: int = 2
## Quello che la carta gemma dice del duello, e di una mossa senza gemma.
const GEM_DUEL_TEXT: String = "Nel duello non vale"
const NO_GEM_TEXT: String = "nessuna"

var level: int = 1
var xp: float = 0.0
var _defeated_seen: int = 0
# Livelli già raggiunti di cui manca ancora la scelta della carta.
var _pending_levels: int = 0
# Quante delle scelte che aspettano sono carte regalate, senza un livello.
var _gifted: int = 0
var _choosing: bool = false
var _scene: bool = false  # una scena da guardare è in corso: le carte aspettano
var _offer: Array[CardData] = []
var _rerolls_left: int = 0
var _run_over: bool = false
var _xp_scale: float = 1.0
# La squadra, uno per slot, e gli elementi che ci sono.
var _squad: Array[MonsterData] = []
# Le mosse che ogni slot ha nei suoi posti (i file): i potenziamenti sono per
# queste, le mosse nuove sono quelle che non ci sono. Un Array[TechniqueData] per slot.
var _squad_moves: Array = []
var _squad_types: Array[TypeData] = []
# Le mosse della squadra in fila, come le manda la squadra (i file), con lo
# slot del mostro di ognuna, e il conto dei potenziamenti di ognuna
# (technique_upgrades_changed: un Dictionary per mossa, chiave del tipo ->
# volte). Il conto vuoto o mancante vuol dire "nessun potenziamento".
var _move_files: Array[TechniqueData] = []
var _move_owner_slots: PackedInt32Array = PackedInt32Array()
var _move_upgrades: Array = []
# La gemma di ognuna (stesso ordine; null = nessuna).
var _move_gems: Array[MoveGemData] = []
# Se il giocatore ha già scelto una carta: fino ad allora una è una gemma.
var _any_card_chosen: bool = false
# Mentre una proposta aspetta, la squadra può cambiare (mossa sostituita, mostro
# che se ne va): il controllo è già prenotato, e i posti col mostro nuovo.
var _offer_check_queued: bool = false
var _replaced_slots: PackedInt32Array = PackedInt32Array()
# Le mosse com'è adesso ognuna in campo (stesso ordine di _move_files): da qui
# le carte di potenziamento leggono il valore di prima.
var _move_live: Array[TechniqueData] = []
# Quanto vale adesso ogni numero cambiato dalle carte di reazione e del
# domatore ("reazione o dati/nome del numero" -> valore): la progressione fa
# lo stesso conto di chi applica la carta, per scrivere "prima → dopo".
var _card_values: Dictionary = {}
# Quanto hanno dato finora le carte statistica ("slot/statistica" -> somma).
var _stat_cards: Dictionary = {}
# Vita massima del domatore e Focus massimo veri, se arrivano i loro segnali
# (-1 = non si sa: vale il conto delle carte).
var _tamer_max_hp: float = -1.0
var _focus_max: float = -1.0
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
var _monster_xp: PackedFloat32Array = PackedFloat32Array()
var _levels_known: bool = false
# Lo stadio di ogni mostro (dalla squadra).
var _monster_stages: PackedInt32Array = PackedInt32Array()
# Mentre si sceglie la passiva di un'evoluzione le carte aspettano: i livelli
# raggiunti intanto restano da scegliere e si aprono appena l'evoluzione finisce.
var _held_by_evolution: bool = false
# Patto della rinuncia: quante prossime scelte di level-up saltare, e perché.
var _skips_left: int = 0
var _skip_reason: String = ""

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_rerolls_left = config.rerolls_per_run
	xp_changed.emit(xp, _needed(), level)


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug: un livello subito.
	if event.is_action_pressed(&"debug_level_up") and not (event is InputEventKey and (event as InputEventKey).shift_pressed) and not _run_over:
		_gain(_needed() - xp)
	# Debug (F9): una gemma a caso su una mossa di chi è in campo.
	elif event.is_action_pressed(&"debug_gem") and not (event is InputEventKey and (event as InputEventKey).shift_pressed) and not _run_over and not _choosing:
		_give_debug_gem()


# La stessa carta gemma del level-up, applicata senza sceglierla.
func _give_debug_gem() -> void:
	var options: Array[Dictionary] = _candidates().filter(func(entry: Dictionary) -> bool: return entry.card.kind == CardData.Kind.GEM)
	if options.is_empty():
		return
	var card: CardData = _make_offer(_pick_weighted(options))
	print("F9: %s (%s)" % [card.display_name, card.monster_name])
	card_applied.emit(card)


## Da collegare al segnale techniques_ready della squadra: da qui si sa chi
## c'è in squadra (e in che slot), per proporre solo le carte che servono a qualcuno.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_squad.clear()
	_squad_types.clear()
	_squad_moves.clear()
	_move_files.clear()
	_move_live = techniques.duplicate()
	_move_owner_slots = owner_slots.duplicate()
	# Il conto dei potenziamenti e le gemme arrivano subito dopo
	# (technique_upgrades_changed, technique_gems_changed).
	_move_upgrades.clear()
	_move_gems.clear()
	for k: int in techniques.size():
		_move_files.append(techniques[k].source_file() if techniques[k] != null else null)
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while _squad.size() <= slot:
			_squad.append(null)
			var none: Array[TechniqueData] = []
			_squad_moves.append(none)
		_squad[slot] = owners[k]
		if k < techniques.size() and techniques[k] != null:
			(_squad_moves[slot] as Array[TechniqueData]).append(techniques[k].source_file())
	_refresh_types()
	_queue_offer_check()


## Da collegare al segnale field_changed della riserva: le carte sono solo per
## chi è in campo.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	_refresh_types()


# Gli elementi di chi è in campo, per le carte delle reazioni.
func _refresh_types() -> void:
	_squad_types.clear()
	for slot: int in _squad.size():
		if not _can_get_cards(slot):
			continue
		for element: TypeData in _squad[slot].elements(_monster_stages[slot] if slot < _monster_stages.size() else 0):
			if not _squad_types.has(element):
				_squad_types.append(element)


# Se il mostro dello slot c'è ed è in campo.
func _can_get_cards(slot: int) -> bool:
	return slot >= 0 and slot < _squad.size() and _squad[slot] != null and not ReserveSystem.is_out(_field, slot)


## Da collegare al segnale technique_upgrades_changed della squadra: il conto
## dei potenziamenti di ogni mossa, nello stesso ordine di techniques_changed.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_move_upgrades = upgrades.duplicate(true)


## Da collegare al segnale technique_gems_changed della squadra: la gemma di
## ogni mossa, nello stesso ordine di techniques_changed.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_move_gems = gems.duplicate()


## Da collegare al segnale monster_replaced della squadra (patto di
## reclutamento): quello che il vecchio mostro aveva preso con le carte se ne
## va con lui.
func on_monster_replaced(monster: int, _data: MonsterData, _level: int, _passive: PassiveData) -> void:
	_claimed_moves = _claimed_moves.filter(func(entry: Array) -> bool: return entry[0] != monster)
	for key: String in _stat_cards.keys():
		if key.begins_with("%d/" % monster):
			_stat_cards.erase(key)
	if _choosing:
		_replaced_slots.append(monster)
		_queue_offer_check()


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
	_refresh_types()


## Da collegare al segnale evolution_changed dell'evoluzione: mentre si sceglie
## la passiva di un'evoluzione le carte non si aprono; finita l'evoluzione si
## aprono quelle dei livelli raggiunti intanto. Le due pause vanno una dopo
## l'altra, senza perdere niente.
func on_evolution_changed(active: bool) -> void:
	_held_by_evolution = active
	if not active:
		_open_if_pending()


## Da collegare al segnale scene_changed del sistema Tempo: nel Focus, nella
## raffica e nell'All-Out le carte aspettano (Davide, 2026-12-23); finita la scena
## si aprono quelle dei livelli raggiunti intanto.
func on_scene_changed(active: bool) -> void:
	_scene = active
	if not active:
		_open_if_pending()


## Da collegare al segnale monster_sprites_changed della squadra: lo sprite
## dello stadio in cui è ogni mostro, per le carte.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_monster_sprites = sprites


## Da collegare al segnale level_changed dei Livelli dei mostri: il livello di
## ogni mostro, per scriverlo sulle carte e per aiutare chi è indietro.
func on_monster_level_changed(monster: int, monster_level: int, monster_xp: float, needed: float) -> void:
	if monster < 0:
		return
	if _monster_levels.size() <= monster:
		_monster_levels.resize(monster + 1)
		_monster_needed.resize(monster + 1)
		_monster_xp.resize(monster + 1)
	_monster_levels[monster] = monster_level
	_monster_needed[monster] = needed
	_monster_xp[monster] = monster_xp
	_levels_known = true


## Da collegare al segnale enemies_defeated dell'orda.
func on_enemies_defeated(total: int) -> void:
	var gained: int = total - _defeated_seen
	_defeated_seen = total
	if gained > 0 and not _run_over:
		_gain(gained * config.xp_per_enemy * _xp_scale)


## Da collegare al segnale xp_scaled degli eventi (mappa delle zone).
func on_xp_scaled(factor: float) -> void:
	_xp_scale = factor


## Una carta regalata (i passaggi della brughiera): si sceglie come a un livello, senza salire,
## e il patto della rinuncia non se la prende.
func on_card_gifted() -> void:
	if _run_over:
		return
	_gifted += 1
	_pending_levels += 1
	_open_if_pending()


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
	_any_card_chosen = true
	_remember_card(chosen)
	card_applied.emit(chosen)
	cards_resolved.emit(chosen, discarded)
	_pending_levels -= 1
	_gifted = mini(_gifted, _pending_levels)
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
	while _skips_left > 0 and _pending_levels > _gifted and not _choosing and not _run_over:
		_skips_left -= 1
		_pending_levels -= 1
		level_up_skipped.emit(level - _pending_levels + _gifted, _skip_reason)
	if _pending_levels > 0 and not _choosing and not _held_by_evolution and not _scene and not _run_over:
		_choosing = true
		level_up_changed.emit(true)
		_offer_cards([])


# Pesca le carte da proporre e le annuncia. "avoid": carte appena buttate con
# una rimescolata, da non riproporre se ce ne sono abbastanza altre.
func _offer_cards(avoid: Array[CardData]) -> void:
	_replaced_slots.clear()
	_offer = _draw(avoid)
	_announce_offer()


func _announce_offer() -> void:
	if _offer.is_empty():
		# Nessuna carta possibile: il livello sale lo stesso, senza scelta.
		_pending_levels = 0
		_gifted = 0
		_choosing = false
		level_up_changed.emit(false)
		return
	var targets: PackedStringArray = PackedStringArray()
	for offered: CardData in _offer:
		targets.append(_target_text(offered))
		offered.facts = facts_of(offered)
	# Il livello della proposta: l'ultimo raggiunto meno quelli ancora da scegliere dopo.
	cards_offered.emit(level - maxi(_pending_levels - _gifted, 1) + 1, _offer, targets, _rerolls_left)




# La squadra è cambiata con una proposta aperta: le carte si ricontrollano a
# cambio finito (i potenziamenti e le gemme arrivano dopo le mosse).
func _queue_offer_check() -> void:
	if _choosing and not _offer_check_queued:
		_offer_check_queued = true
		_refresh_offer.call_deferred()


# Le carte che non valgono più si ripescano al loro posto; le altre restano, e
# le rimescolate non calano.
func _refresh_offer() -> void:
	_offer_check_queued = false
	if not _choosing:
		return
	var kept: Array[CardData] = []
	for card: CardData in _offer:
		if not _is_stale(card):
			kept.append(card)
	_replaced_slots.clear()
	if kept.size() == _offer.size():
		return
	var fresh: Array[CardData] = _draw([], kept).slice(kept.size())
	var offer: Array[CardData] = []
	for card: CardData in _offer:
		if kept.has(card):
			offer.append(card)
		elif not fresh.is_empty():
			offer.append(fresh.pop_front())
	_offer = offer
	_announce_offer()


# Se prendere la carta proposta non farebbe più niente, o la darebbe a un altro.
func _is_stale(card: CardData) -> bool:
	if card.monster < 0:
		return false
	if not _can_get_cards(card.monster) or _replaced_slots.has(card.monster):
		return true
	match card.kind:
		CardData.Kind.UPGRADE, CardData.Kind.GEM:
			return _move_index(card.monster, card.technique) < 0
		CardData.Kind.TECHNIQUE:
			return not _owners_of(card).has(card.monster)
		CardData.Kind.NEW_MOVE:
			return (_squad_moves[card.monster] as Array).has(card.technique) or _squad[card.monster].is_signature(card.technique)
	return false


# Le carte da proporre: per ognuna prima si tira a sorte il genere, con le
# quote dei dati, poi una carta di quel genere tra quelle che hanno senso per
# questa squadra (pesate: per livello ed esperienza il mostro più indietro
# pesa di più). Niente doppioni nella stessa proposta: la stessa carta allo
# stesso mostro esce una volta sola (la stessa carta generica può uscire per
# due mostri diversi, così si sceglie chi aiutare).
func _draw(avoid: Array[CardData], kept: Array[CardData] = []) -> Array[CardData]:
	var pools: Array = []
	var fallback: Array = []
	for kind: int in KIND_COUNT:
		pools.append([])
		fallback.append([])
	for candidate: Dictionary in _candidates():
		# Le carte che restano nella proposta non si ripescano.
		if kept.any(func(card: CardData) -> bool: return card.source() == candidate.card and card.monster == candidate.monster):
			continue
		var thrown: bool = false
		for old: CardData in avoid:
			if old.source() == candidate.card and old.monster == candidate.monster:
				thrown = true
				break
		var pool: int = _pool_of(candidate.card.kind)
		var target: Array = fallback[pool] if thrown else pools[pool]
		target.append(candidate)
	var shares: PackedFloat32Array = _kind_shares()
	# Le carte gemma possibili, messe da parte per la gemma assicurata (se le
	# ha tutte buttate una rimescolata, valgono lo stesso).
	var gems: Array = (pools[CardData.Kind.GEM] as Array).duplicate()
	if gems.is_empty():
		gems = (fallback[CardData.Kind.GEM] as Array).duplicate()
	var drawn: Array[CardData] = kept.duplicate()
	for n: int in config.cards_offered - kept.size():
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
	if not _any_card_chosen:
		_ensure_gem(drawn, gems, kept.size())
	return drawn


# Se fra le carte sorteggiate non c'è una gemma, ne mette una al posto di una a
# caso (in coda se le carte sono meno del solito). "gems": le gemme possibili.
func _ensure_gem(drawn: Array[CardData], gems: Array, fixed: int) -> void:
	if gems.is_empty() or drawn.any(func(card: CardData) -> bool: return card.kind == CardData.Kind.GEM):
		return
	var offer: CardData = _make_offer(_pick_weighted(gems))
	if drawn.size() < config.cards_offered:
		drawn.append(offer)
	elif fixed < drawn.size():
		# Mai al posto di una delle prime "fixed" (quelle che restano).
		drawn[fixed + randi() % (drawn.size() - fixed)] = offer


# Il genere con cui una carta si sorteggia: le carte di un numero preciso
# (TECHNIQUE, solo prove) escono nella quota dei potenziamenti (UPGRADE).
func _pool_of(kind: CardData.Kind) -> int:
	return CardData.Kind.UPGRADE if kind == CardData.Kind.TECHNIQUE else kind


# Quanto spesso esce ogni genere (CardData.Kind), sul totale delle carte. Le
# carte TECHNIQUE stanno nel sorteggio di UPGRADE (_pool_of).
func _kind_shares() -> PackedFloat32Array:
	var shares: PackedFloat32Array = PackedFloat32Array()
	shares.resize(KIND_COUNT)
	var gems_on: bool = links_config != null
	shares[CardData.Kind.TECHNIQUE] = 0.0
	shares[CardData.Kind.UPGRADE] = config.monster_share * (config.gem_upgrade_share if gems_on else config.monster_upgrade_share)
	shares[CardData.Kind.NEW_MOVE] = config.monster_share * (config.gem_new_move_share if gems_on else config.monster_new_move_share)
	shares[CardData.Kind.REACTION] = config.reaction_share
	shares[CardData.Kind.TAMER] = config.tamer_share
	shares[CardData.Kind.LEVEL] = config.monster_share * (config.gem_level_share if gems_on else config.monster_level_share)
	shares[CardData.Kind.EXPERIENCE] = config.monster_share * (config.gem_xp_share if gems_on else config.monster_xp_share)
	shares[CardData.Kind.STAT] = config.monster_share * (config.gem_stat_share if gems_on else config.monster_stat_share)
	shares[CardData.Kind.GEM] = config.monster_share * config.monster_gem_share if gems_on else 0.0
	return shares


# Tutte le carte che hanno senso adesso, ognuna col suo mostro (-1 se non è
# la carta di un mostro) e il suo peso: {card, monster, weight}.
func _candidates() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var top_level: int = 1
	for slot: int in _squad.size():
		if _can_get_cards(slot):
			top_level = maxi(top_level, _level_of(slot))
	for candidate: CardData in config.cards:
		match candidate.kind:
			CardData.Kind.TECHNIQUE:
				for slot: int in _owners_of(candidate):
					list.append({card = candidate, monster = slot, weight = 1.0})
			CardData.Kind.NEW_MOVE:
				for slot: int in _squad.size():
					if _can_get_cards(slot) and not new_moves_of(slot).is_empty():
						list.append({card = candidate, monster = slot, weight = 1.0})
			CardData.Kind.UPGRADE:
				for slot: int in _squad.size():
					if _can_get_cards(slot) and not upgrade_options_of(slot).is_empty():
						list.append({card = candidate, monster = slot, weight = 1.0})
			CardData.Kind.GEM:
				for slot: int in _squad.size():
					if _can_get_cards(slot) and not gem_options_of(slot).is_empty():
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
					if _can_get_cards(slot):
						var behind: int = top_level - _level_of(slot)
						list.append({card = candidate, monster = slot, weight = 1.0 + config.behind_weight_per_level * behind})
			CardData.Kind.STAT:
				for slot: int in _squad.size():
					if _can_get_cards(slot):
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


# Le statistiche che una carta può far crescere: l'Affinità c'è solo nel
# sistema nuovo.
func _card_stats() -> PackedInt32Array:
	var stats: PackedInt32Array = PackedInt32Array(range(MonsterData.Stat.LIFE))
	if config.life_stats_in_cards:
		stats.append_array([MonsterData.Stat.LIFE, MonsterData.Stat.DEFENSE, MonsterData.Stat.MAGIC_DEFENSE])
	if stats_config != null and stats_config.wide_scale:
		stats.append(MonsterData.Stat.AFFINITY)
	return stats


# La crescita di una carta: "+10" punti nel sistema nuovo, "+10%" in quello di prima.
func _stat_amount(bonus: float) -> String:
	if stats_config != null and stats_config.wide_scale:
		return "+%d" % roundi(bonus / maxf(stats_config.point_share, 0.0001))
	return "+%d%%" % roundi(bonus * 100.0)


# La carta da mostrare: per le carte di un mostro, una copia che dice a chi
# va (e, per la statistica, quale statistica cresce); le altre restano il file.
func _make_offer(entry: Dictionary) -> CardData:
	var card: CardData = entry.card
	var slot: int = entry.monster
	if slot < 0:
		return card
	var offer: CardData = card.make_offer(slot, _name_of(slot), _sprite_of(slot), _level_of(slot))
	if card.kind == CardData.Kind.STAT:
		var stats: PackedInt32Array = _card_stats()
		offer.stat = stats[randi() % stats.size()] as MonsterData.Stat
		offer.display_name = "%s %s" % [MonsterData.STAT_NAMES[offer.stat], _stat_amount(card.stat_bonus)]
		offer.description = MonsterData.STAT_EFFECTS[offer.stat]
	elif card.kind == CardData.Kind.NEW_MOVE:
		var choices: Array[TechniqueData] = new_moves_of(slot)
		var move: TechniqueData = choices[randi() % choices.size()]
		offer.technique = move
		offer.display_name = move.display_name
		var stage: int = _monster_stages[slot] if slot < _monster_stages.size() else 0
		var element: TypeData = move.element_in(_squad[slot], stage)
		offer.description = "%s · %s" % [element.display_name if element != null else "senza elemento", TechniqueInfo.describe(move, element)]
		offer.description = (offer.description + "\n" + MoveChoice.notes(move, links_config)).strip_edges()
	elif card.kind == CardData.Kind.UPGRADE:
		_fill_upgrade(offer, slot)
	elif card.kind == CardData.Kind.GEM:
		_fill_gem(offer, slot)
	return offer


# La carta gemma proposta al mostro dello slot: prima una sua mossa a caso fra
# quelle che possono prendere una gemma (tutte con lo stesso peso), poi una
# gemma a caso fra le sue; per Doppia natura anche il secondo carattere.
func _fill_gem(offer: CardData, slot: int) -> void:
	var options: Array = gem_options_of(slot)
	if options.is_empty():
		return
	var moves: Array[TechniqueData] = []
	for option: Array in options:
		if not moves.has(option[0]):
			moves.append(option[0])
	offer.technique = moves[randi() % moves.size()]
	var gems: Array = options.filter(func(option: Array) -> bool: return option[0] == offer.technique)
	offer.gem = gems[randi() % gems.size()][1]
	if offer.gem.id == MoveGemData.Id.DOUBLE:
		var seconds: Array[MoveCharacterData] = LinkRules.second_characters(_live_of(slot, offer.technique), links_config)
		# Una copia: il file della gemma non si tocca.
		offer.gem = offer.gem.duplicate() as MoveGemData
		offer.gem.second = seconds[randi() % seconds.size()]
	_describe_gem(offer)


# Nome (per il registro) e frase di una carta gemma, dalla sua mossa e gemma.
func _describe_gem(offer: CardData) -> void:
	var gem: MoveGemData = offer.gem
	var shown: String = gem.display_name
	var text: String = "%s · %s" % [gem.text.left(1).to_upper() + gem.text.substr(1), gem.price_text]
	if gem.second != null:
		shown += " (%s)" % gem.second.display_name
		text += "\n%s, %s: %s" % [gem.second.display_name, gem.second.when_text, gem.second.text]
	offer.display_name = "Gemma %s su %s" % [shown, offer.technique.display_name]
	offer.description = text


## Le gemme che le carte possono dare al mostro dello slot: [mossa, gemma] per
## ogni sua mossa, solo quelle utili (LinkRules) e mai quella che la mossa ha
## già. Vuoto coi colpi legati spenti.
func gem_options_of(slot: int) -> Array:
	var list: Array = []
	if links_config == null:
		return list
	for k: int in _move_files.size():
		if k >= _move_owner_slots.size() or _move_owner_slots[k] != slot or _move_files[k] == null:
			continue
		var live: TechniqueData = _live_of(slot, _move_files[k])
		var has: MoveGemData = _gem_on(slot, _move_files[k])
		for gem: MoveGemData in LinkRules.useful_gems(live, links_config):
			if has != null and has.id == gem.id:
				continue
			if gem.id == MoveGemData.Id.DOUBLE and LinkRules.second_characters(live, links_config).is_empty():
				continue
			list.append([_move_files[k], gem])
	return list


# Il posto della mossa move (il file) del mostro slot fra le mosse della
# squadra (-1 = non ce l'ha).
func _move_index(slot: int, move: TechniqueData) -> int:
	for k: int in _move_files.size():
		if _move_files[k] == move and k < _move_owner_slots.size() and _move_owner_slots[k] == slot:
			return k
	return -1


# La mossa com'è adesso in campo (il file se non si sa).
func _live_of(slot: int, move: TechniqueData) -> TechniqueData:
	var index: int = _move_index(slot, move)
	return _move_live[index] if index >= 0 and index < _move_live.size() and _move_live[index] != null else move


# La gemma che quella mossa ha adesso (null = nessuna).
func _gem_on(slot: int, move: TechniqueData) -> MoveGemData:
	var index: int = _move_index(slot, move)
	return _move_gems[index] if index >= 0 and index < _move_gems.size() else null


# La carta di potenziamento proposta al mostro dello slot: prima una sua
# mossa a caso fra quelle che possono crescere (tutte con lo stesso peso), poi
# un tipo a caso fra quelli che quella mossa può prendere.
func _fill_upgrade(offer: CardData, slot: int) -> void:
	var options: Array = upgrade_options_of(slot)
	var moves: Array[TechniqueData] = []
	for option: Array in options:
		if not moves.has(option[0]):
			moves.append(option[0])
	var move: TechniqueData = moves[randi() % moves.size()]
	var kinds: Array = options.filter(func(option: Array) -> bool: return option[0] == move)
	var picked: Array = kinds[randi() % kinds.size()]
	var times: int = picked[2] + 1
	offer.technique = move
	offer.upgrade_times = times
	var text: String = ""
	if picked[1] is MoveAlterationData:
		# Un'alterazione: la frase intera, con l'elemento della mossa in mano
		# a questo mostro (per le mosse del corpo, quello della sua parte).
		var alteration: MoveAlterationData = picked[1]
		var stage: int = _monster_stages[slot] if slot < _monster_stages.size() else 0
		offer.upgrade = alteration.id
		offer.alteration = alteration
		offer.display_name = "%s: %s" % [move.display_name, alteration.short_name]
		text = alteration.sentence(move.element_in(_squad[slot], stage))
	else:
		var kind: MoveUpgradeData = picked[1]
		offer.upgrade = kind.id
		offer.display_name = "%s: %s" % [move.display_name, kind.card_name]
		text = "%s %s a carta, in tutto %s (volta %d di %d)" % [kind.display_name, kind.percent_text(1), kind.percent_text(times), times, kind.max_times]
	if times == 1 and picked[3] + 1 >= squad_config.move_upgrades.max_kinds_per_move:
		text += "\nTerzo tipo: poi %s cresce solo in questi tre" % move.display_name
	offer.description = text


## I potenziamenti che il mostro dello slot può prendere adesso, uno per mossa
## e tipo: [mossa (il file), tipo (MoveUpgradeData, o MoveAlterationData per
## un'alterazione), volte già prese, tipi già presi su quella mossa]. Solo i
## tipi di cui la mossa ha il numero, finché la mossa ha meno di 3 tipi e quel
## tipo meno di 3 volte (le regole e i numeri sono in
## squad_config.move_upgrades). Poi le alterazioni della mossa (passo M10:
## quelle già nel gioco, mai sulle firme), con lo stesso conto: una volta
## sola, e contano nei 3 tipi. Vuoto senza la configurazione.
func upgrade_options_of(slot: int) -> Array:
	var list: Array = []
	if squad_config == null or squad_config.move_upgrades == null:
		return list
	if slot < 0 or slot >= _squad.size() or _squad[slot] == null:
		return list
	for k: int in _move_files.size():
		if k >= _move_owner_slots.size() or _move_owner_slots[k] != slot or _move_files[k] == null:
			continue
		var taken: Dictionary = _move_upgrades[k] if k < _move_upgrades.size() else {}
		for kind: MoveUpgradeData in squad_config.move_upgrades.options_for(_move_files[k], taken):
			list.append([_move_files[k], kind, int(taken.get(kind.id, 0)), taken.size()])
		for alteration: MoveAlterationData in squad_config.move_upgrades.alteration_options_for(_move_files[k], taken):
			list.append([_move_files[k], alteration, 0, taken.size()])
	return list


## Le mosse che una carta "mossa nuova" può proporre al mostro dello slot
## slot, in ordine e senza doppioni: quelle del gruppo d'inizio e della lista
## a livello (anche di livello più alto) che hanno un file, e le comuni del suo livello,
## meno quelle che ha
## nei posti, le firme e quelle già prese con una carta in questa pausa. Mai
## quelle da obiettivo (risposta 2 di Davide), che restano il premio
## dell'obiettivo. Le rifiutate ci sono (risposta 6).
func new_moves_of(slot: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if slot < 0 or slot >= _squad.size() or _squad[slot] == null:
		return list
	var data: MonsterData = _squad[slot]
	var candidates: Array[TechniqueData] = data.start_move_choices()
	for entry: MoveEntry in data.level_move_entries(_monster_stages[slot] if slot < _monster_stages.size() else 1):
		candidates.append(entry.move)
	for entry: MoveEntry in data.stage_move_entries(_monster_stages[slot] if slot < _monster_stages.size() else 1):
		candidates.append(entry.move)
	candidates.append_array(data.later_common_moves(_level_of(slot)))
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
		if _can_get_cards(slot) and (_squad_moves[slot] as Array[TechniqueData]).has(candidate.technique):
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
		CardData.Kind.UPGRADE:
			if candidate.alteration != null and squad_config != null and squad_config.move_upgrades.alterations != null:
				# Un'alterazione si prende una volta sola: la famiglia basta a dirlo.
				return "%s  ·  alterazione: %s" % [who, squad_config.move_upgrades.alterations.family_name(candidate.alteration.family)]
			return "%s  ·  potenziamento" % who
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
		CardData.Kind.GEM:
			return "%s  ·  gemma" % who
	return "Domatore"


# --- I fatti delle carte (2026-12-22) ----------------------------------------------
# Genere, titolo, righe "prima → dopo" e tacche di ogni carta proposta, per la
# schermata (ChoiceCard). La progressione sa a chi va la carta e fa lo stesso
# conto di chi la applica; i valori veri restano nei sistemi che li possiedono.

## Da collegare al segnale hp_changed del domatore: la sua vita massima vera
## (la cambiano anche i patti), per la carta che la fa crescere.
func on_tamer_hp_changed(_hp: int, max_hp: int) -> void:
	_tamer_max_hp = max_hp


## Da collegare al segnale focus_amount_changed del sistema Tempo: il Focus
## massimo vero, per la carta che lo fa crescere.
func on_focus_amount_changed(_amount: float, maximum: float) -> void:
	_focus_max = maximum


## Quello che la schermata scrive di una carta proposta.
func facts_of(card: CardData) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = KIND_TAGS[card.kind]
	facts.title = card.display_name
	if card.monster >= 0:
		facts.who = "%s · Liv. %d" % [card.monster_name, card.monster_level] if _levels_known else card.monster_name
		if card.monster < _squad.size() and _squad[card.monster] != null:
			facts.element = _squad[card.monster].primary_type
	match card.kind:
		CardData.Kind.UPGRADE:
			_upgrade_facts(card, facts)
		CardData.Kind.TECHNIQUE:
			facts.subtitle = card.technique.display_name if card.technique != null else ""
			facts.sentence = card.description
		CardData.Kind.NEW_MOVE:
			_new_move_facts(card, facts)
		CardData.Kind.LEVEL:
			facts.add_row("LIVELLO", str(card.monster_level), str(card.monster_level + card.levels))
			facts.sentence = card.description
		CardData.Kind.EXPERIENCE:
			_experience_facts(card, facts)
		CardData.Kind.STAT:
			var before: float = _stat_cards.get("%d/%d" % [card.monster, card.stat], 0.0)
			facts.add_row("DALLE CARTE", _stat_amount(before), _stat_amount(before + card.stat_bonus))
			facts.sentence = card.description
		CardData.Kind.GEM:
			_gem_facts(card, facts)
		CardData.Kind.REACTION:
			facts.who = "%s · %s + %s" % [card.reaction.display_name, card.reaction.element_a.display_name, card.reaction.element_b.display_name]
			facts.emblem = PackedColorArray([card.reaction.element_a.color, card.reaction.element_b.color])
			_value_facts(card, facts)
		CardData.Kind.TAMER:
			facts.who = "Domatore"
			facts.emblem = PackedColorArray([Color.WHITE])
			_value_facts(card, facts)
	return facts


# Potenziamento di una mossa: il numero (o i due numeri) che cresce, dal
# valore che la mossa ha adesso in campo (gemma compresa), e le tacche di quel
# tipo; per un'alterazione la sua frase e quanti tipi la mossa ha già.
func _upgrade_facts(card: CardData, facts: ChoiceFacts) -> void:
	var move: TechniqueData = card.technique
	if move == null or squad_config == null or squad_config.move_upgrades == null:
		facts.sentence = card.description
		return
	var rules: MoveUpgradesConfig = squad_config.move_upgrades
	var index: int = _move_index(card.monster, move)
	var taken: Dictionary = _move_upgrades[index] if index >= 0 and index < _move_upgrades.size() else {}
	facts.title = move.display_name
	if card.alteration != null:
		facts.tag = "ALTERAZIONE"
		if rules.alterations != null:
			facts.tag = "ALTERAZIONE · %s" % rules.alterations.family_name(card.alteration.family).to_upper()
		facts.subtitle = card.alteration.short_name.left(1).to_upper() + card.alteration.short_name.substr(1)
		facts.sentence = card.description
		facts.set_pips("TIPI DELLA MOSSA", taken.size(), 1, rules.max_kinds_per_move)
		return
	var kind: MoveUpgradeData = null
	for candidate: MoveUpgradeData in rules.kinds:
		if candidate.id == card.upgrade:
			kind = candidate
			break
	if kind == null:
		facts.sentence = card.description
		return
	var times: int = maxi(card.upgrade_times, 1)
	var ratio: float = kind.factor(times) / kind.factor(times - 1)
	var live: TechniqueData = _live_of(card.monster, move)
	var gem: MoveGemData = _gem_on(card.monster, move) if links_config != null else null
	facts.subtitle = kind.card_name.left(1).to_upper() + kind.card_name.substr(1)
	for property: String in kind.properties:
		if facts.rows.size() >= MAX_FACT_ROWS or not property in live or absf(float(live.get(property))) <= 0.0:
			continue
		var before: float = float(live.get(property)) * LinkRules.gem_factor(gem, property)
		facts.add_row(MOVE_NUMBER_NAMES.get(property, kind.display_name.to_upper()), _move_number(property, before), _move_number(property, before * ratio),
				kind.percent_text(1) if facts.rows.is_empty() else "")
	facts.set_pips("QUESTO TIPO", times - 1, 1, kind.max_times)
	# Le righe in più della descrizione (per esempio "Terzo tipo: poi...").
	var extra: PackedStringArray = card.description.split("\n", false)
	if extra.size() > 1:
		facts.sentence = extra[extra.size() - 1]


# Gemma: la mossa, la gemma nuova, "prima ▶ dopo" (per Doppia natura col
# secondo carattere) e la frase col prezzo.
func _gem_facts(card: CardData, facts: ChoiceFacts) -> void:
	facts.sentence = card.description
	if card.gem == null or card.technique == null:
		return
	facts.title = card.technique.display_name
	facts.subtitle = card.gem.display_name
	var old: MoveGemData = _gem_on(card.monster, card.technique)
	var second: String = "+ %s" % card.gem.second.display_name if card.gem.second != null else ""
	facts.add_row("GEMMA", old.display_name if old != null else NO_GEM_TEXT, card.gem.display_name, second)
	facts.duel = GEM_DUEL_TEXT
	facts.wordy = true


# Un numero di una mossa come lo legge chi gioca: secondi, gradi o unità.
func _move_number(property: String, value: float) -> String:
	if property == "cooldown" or property == "duration" or property.ends_with("_seconds"):
		return "%s s" % ChoiceFacts.number(value)
	if property.ends_with("_degrees"):
		return "%s°" % ChoiceFacts.number(value)
	return ChoiceFacts.number(value)


# Mossa nuova: danno e ricarica della mossa, la sua descrizione e i posti.
func _new_move_facts(card: CardData, facts: ChoiceFacts) -> void:
	var move: TechniqueData = card.technique
	# La descrizione della carta ha in fondo la frase "Nel duello: ..." (coi colpi
	# legati, prima di lei il carattere): sulla scheda stanno a parte, in fondo.
	facts.sentence = card.description
	if move == null:
		return
	facts.duel = MoveChoice.notes(move, links_config)
	if facts.duel != "":
		facts.sentence = card.description.replace(facts.duel, "").strip_edges()
	# Danno e ricarica stanno già nelle righe del foglietto.
	facts.sentence = ChoiceFacts.without_numbers(facts.sentence)
	if move.damage > 0.0:
		facts.add_row("DANNO", "", ChoiceFacts.number(move.damage))
	elif move.damage_per_second > 0.0:
		facts.add_row("DANNO AL SECONDO", "", ChoiceFacts.number(move.damage_per_second))
	if move.cooldown > 0.0:
		facts.add_row("RICARICA", "", "%s s" % ChoiceFacts.number(move.cooldown))
	if squad_config != null and squad_config.move_slots > 0 and card.monster >= 0 and card.monster < _squad_moves.size():
		var have: int = (_squad_moves[card.monster] as Array).size()
		if have >= squad_config.move_slots:
			facts.subtitle = "Posti pieni: sostituisce una mossa"
			facts.set_pips("POSTI", have, 0, squad_config.move_slots)
		else:
			facts.set_pips("POSTI", have, 1, squad_config.move_slots)


# Esperienza: quanta ne ha il mostro e quanta ne avrà (o il livello che prende).
func _experience_facts(card: CardData, facts: ChoiceFacts) -> void:
	facts.sentence = card.description
	if card.monster < 0 or card.monster >= _monster_needed.size():
		return
	var needed: float = _monster_needed[card.monster]
	var have: float = _monster_xp[card.monster]
	var gain: float = needed * card.level_fraction
	var after: String = "%d / %d" % [roundi(have + gain), roundi(needed)]
	if have + gain >= needed:
		after = "Liv. %d" % (card.monster_level + 1)
	facts.add_row("ESPERIENZA", "%d / %d" % [roundi(have), roundi(needed)], after, "+%d" % roundi(gain))


# Carta di una reazione o del domatore: il numero che cambia, prima e dopo.
func _value_facts(card: CardData, facts: ChoiceFacts) -> void:
	facts.sentence = card.description
	var before: float = _card_value(card)
	if is_nan(before):
		return
	var after: float = card.apply_to(before)
	var note: String = ""
	if not is_zero_approx(before) and is_zero_approx(card.add):
		note = "%s%d%%" % ["+" if card.multiplier >= 1.0 else "", roundi((card.multiplier - 1.0) * 100.0)]
	facts.add_row(card.value_label(), card.value_text(before), card.value_text(after), note)


# La chiave del numero che una carta di reazione o del domatore cambia.
func _card_key(card: CardData) -> String:
	if card.kind == CardData.Kind.REACTION:
		return "%d/%s" % [card.reaction.get_instance_id(), card.property] if card.reaction != null else ""
	return "tamer/%s" % card.property


# Quanto vale adesso il numero che la carta cambia (NAN = non si sa).
func _card_value(card: CardData) -> float:
	if card.kind == CardData.Kind.TAMER:
		if card.property == &"max_hp" and _tamer_max_hp >= 0.0:
			return _tamer_max_hp
		if card.property == &"focus_max" and _focus_max >= 0.0:
			return _focus_max
	var key: String = _card_key(card)
	if _card_values.has(key):
		return _card_values[key]
	var holder: Resource = null
	if card.kind == CardData.Kind.REACTION:
		holder = card.reaction
	elif tamer_data != null and card.property in tamer_data:
		holder = tamer_data
	elif time_config != null and card.property in time_config:
		holder = time_config
	if holder == null or not card.property in holder:
		return NAN
	return float(holder.get(card.property))


# Una carta è stata scelta: i conti che servono alle carte dopo.
func _remember_card(card: CardData) -> void:
	match card.kind:
		CardData.Kind.REACTION, CardData.Kind.TAMER:
			var before: float = _card_value(card)
			if not is_nan(before):
				_card_values[_card_key(card)] = card.apply_to(before)
		CardData.Kind.STAT:
			var key: String = "%d/%d" % [card.monster, card.stat]
			_stat_cards[key] = float(_stat_cards.get(key, 0.0)) + card.stat_bonus


# --- Passo M33b: Filone -----------------------------------------------------------

# Le zone del Filone (Terra + Metallo), come le manda il combattimento.
var _xp_zone_centers: PackedVector2Array = PackedVector2Array()
var _xp_zone_radii: PackedFloat32Array = PackedFloat32Array()
var _xp_zone_multipliers: PackedFloat32Array = PackedFloat32Array()


## Da collegare al segnale xp_zones_changed del combattimento.
func on_xp_zones_changed(centers: PackedVector2Array, radii: PackedFloat32Array, multipliers: PackedFloat32Array) -> void:
	_xp_zone_centers = centers
	_xp_zone_radii = radii
	_xp_zone_multipliers = multipliers


## Da collegare al segnale enemies_defeated_by dell'orda: i nemici uccisi
## dentro una zona del Filone danno al giocatore l'esperienza in più (quella
## normale arriva da on_enemies_defeated: con il doppio, un'altra volta).
func on_enemies_defeated_by(_sources: PackedInt32Array, _techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	if _run_over or _xp_zone_centers.is_empty():
		return
	var extra: float = 0.0
	for point: Vector2 in positions:
		extra += ReactionData.xp_multiplier_at(point, _xp_zone_centers, _xp_zone_radii, _xp_zone_multipliers) - 1.0
	if extra > 0.0:
		_gain(extra * config.xp_per_enemy)

class_name PactSystem
extends Node
## Sistema Patto: il patto di reclutamento con un élite sconfitto (fase 3,
## passi P1-P3). Mentre un élite sconfitto è a terra, se il domatore gli arriva
## vicino compare "E · Patto" sopra di lui; premendo il tasto il gioco si
## ferma e si sceglie: prima una fra le offerte pescate a caso (o si rifiuta),
## poi quale mostro della squadra lasciare (o si torna alle offerte), poi le
## mosse d'inizio della creatura che arriva (piano delle mosse, M30: risposta
## 5 di Davide; o si torna alla scelta del mostro). La scelta finale manda
## recruit_moves_chosen e pact_accepted: il reclutamento vero (squadra nuova,
## élite che sparisce, costo dell'offerta) lo fanno gli altri sistemi.
##
## Sa degli élite solo dai segnali dell'orda (elite_defeated, elite_removed,
## defeated_elites_changed) e del domatore dal suo position_changed: nessuna
## domanda all'orda (regola 6).
## Il patto si apre solo a gioco che scorre a velocità normale: non in Focus,
## non mentre si sceglie una carta o un'evoluzione, non a run finita.

## L'élite a cui si può proporre il patto adesso (-1 = nessuno). Le barre
## degli élite ci scrivono sopra "E · Patto".
signal prompt_changed(elite_id: int)
## Il gioco è fermo per il patto (true) o riparte (false).
signal pact_changed(active: bool)
## La schermata mostra la creatura che torna e le offerte pescate.
signal offers_shown(elite_id: int, kind: EnemyData, offers: Array[PactOfferData])
## Offerta scelta: la schermata chiede quale mostro lasciare.
signal replacement_asked(elite_id: int, kind: EnemyData, offer: PactOfferData)
## Mostro da lasciare scelto: la schermata chiede le mosse d'inizio della
## creatura (le sue firme dello stadio 1 ci sono da sole). Non parte se la
## creatura non ha mosse da scegliere.
signal moves_asked(elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int)
## Solo per un élite di cui si sceglie la passiva (on_choice_granted): dopo l'offerta la
## schermata chiede quale, fra tutte quelle della linea; poi quale si è scelta, subito prima di
## pact_accepted.
signal passives_asked(elite_id: int, kind: EnemyData, offer: PactOfferData, passives: Array[PassiveData])
signal recruit_passive_chosen(elite_id: int, slot: int, passive: PassiveData)
## Le mosse d'inizio scelte per la creatura che arriva nello slot (nell'ordine
## del suo gruppo d'inizio). Parte subito prima di pact_accepted, e solo se
## c'era da sceglierle.
signal recruit_moves_chosen(elite_id: int, slot: int, moves: Array[TechniqueData])
## Il patto è fatto: offerta scelta e mostro da lasciare (lo slot; uno in più
## dell'ultimo = la creatura va in riserva e non si lascia nessuno). Parte una
## volta per élite. Il gioco riparte subito dopo (pact_changed false).
signal pact_accepted(elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int)
## Il giocatore ha rifiutato: l'élite resta a terra il tempo che gli resta.
signal pact_declined(elite_id: int)

const NO_GIFT: int = -1

enum Step { CLOSED, OFFERS, REPLACEMENT, MOVES, PASSIVE }

@export var config: PactConfig
## I posti delle mosse e quante se ne scelgono dal gruppo d'inizio (move_slots,
## start_move_count). Senza, il reclutato non sceglie: prende le prime.
@export var squad_config: SquadConfig

var _kinds: Dictionary = {}  # numero dell'élite sconfitto -> EnemyData
var _bodies: Dictionary = {}  # numero -> dove sta il corpo sdraiato (x = X, y = Z)
var _done: Dictionary = {}  # numero -> true: patto già fatto (non si rifà)
var _tamer: Vector2 = Vector2.ZERO
var _sim_speed: float = 1.0
var _focus_active: bool = false
# La camera non è nella vista classica: Focus o raffica (bande nere).
var _cinematic: bool = false
var _prompt_id: int = -1
var _step: Step = Step.CLOSED
var _open_id: int = -1
var _offers: Array[PactOfferData] = []
var _offer: PactOfferData
var _slot: int = -1
# La riserva (R5): posti liberi, e il numero che avrebbe il mostro nuovo.
var _free: int = 0
var _next_monster: int = -1
# Gli élite di cui si sceglie la passiva, e quella scelta.
var _choices: Dictionary[int, bool] = {}
var _passive: PassiveData
# Chi viene senza prezzo (NO_GIFT = nessuno).
var _gift: int = NO_GIFT


func _process(_delta: float) -> void:
	_refresh_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _step == Step.CLOSED and _prompt_id >= 0 and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_open(_prompt_id)


## Da collegare al segnale elite_defeated dell'orda: un élite è a terra, il
## patto diventa possibile.
func on_elite_defeated(id: int, _position: Vector2, kind: EnemyData, _source: int, _seconds: float) -> void:
	# Dov'è lo dice defeated_elites_changed: finché torna piccolo il patto non si apre.
	_kinds[id] = kind


## Da collegare al segnale elite_removed dell'orda: l'élite è sparito, il
## patto non si può più fare.
func on_elite_removed(id: int, _position: Vector2) -> void:
	_kinds.erase(id)
	_bodies.erase(id)
	_done.erase(id)
	_choices.erase(id)
	if _open_id == id:
		_close()
	_refresh_prompt()


## Da collegare al segnale defeated_elites_changed dell'orda: dove stanno i
## corpi degli élite sconfitti.
func on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _heights: PackedFloat32Array, _seconds_left: PackedFloat32Array, _seconds_total: PackedFloat32Array) -> void:
	_bodies.clear()
	for n: int in ids.size():
		_bodies[ids[n]] = positions[n]


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(new_position: Vector3) -> void:
	_tamer = Vector2(new_position.x, new_position.z)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


## Da collegare al segnale view_mode_changed della camera: durante la raffica
## dopo il Focus (cariche, ralenti, bande nere) il patto non si apre; torna
## quando la camera è di nuovo classica.
func on_view_mode_changed(mode: int) -> void:
	_cinematic = mode != CameraRig.Mode.CLASSIC


## Dalla brughiera: di questo élite si sceglie anche la passiva (la creatura rara).
func on_choice_granted(id: int) -> void:
	_choices[id] = true


## Dalla brughiera (i fuochi fatui): una creatura sana viene col domatore senza prezzo. Non ci sono offerte:
## si scelgono le mosse (e chi lasciare, se intanto non c'è più posto). Tornando indietro non si fa niente.
func on_gift_offered(id: int, kind: EnemyData, offer: PactOfferData) -> void:
	if _step != Step.CLOSED:
		return
	_kinds[id] = kind
	_gift = id
	_open_id = id
	_offer = offer
	_set_prompt(-1)
	pact_changed.emit(true)
	_ask_slot()


## Da collegare al segnale room_changed della riserva: con un posto libero il
## mostro nuovo va lì e non si lascia nessuno.
func on_room_changed(free: int, next_monster: int) -> void:
	_free = free
	_next_monster = next_monster


## Da collegare al segnale offer_picked della schermata del patto. Con un posto
## in riserva la domanda "chi lasci?" non c'è: si passa alle mosse.
func on_offer_picked(index: int) -> void:
	if _step != Step.OFFERS or index < 0 or index >= _offers.size():
		return
	_offer = _offers[index]
	if _choices.has(_open_id):
		_ask_passive()
	else:
		_ask_slot()


func _ask_passive() -> void:
	_passive = null
	_step = Step.PASSIVE
	passives_asked.emit(_open_id, _kinds[_open_id], _offer, passive_choices(_kinds[_open_id]))


## Tutte le passive della linea di un élite: le due normali e quella nascosta.
static func passive_choices(kind: EnemyData) -> Array[PassiveData]:
	return kind.monster.all_passives()


## Da collegare al segnale passive_picked della schermata.
func on_passive_picked(index: int) -> void:
	if _step != Step.PASSIVE:
		return
	var choices: Array[PassiveData] = passive_choices(_kinds[_open_id])
	if index < 0 or index >= choices.size():
		return
	_passive = choices[index]
	_ask_slot()


func _ask_slot() -> void:
	if _free > 0:
		_take_slot(_next_monster)
		return
	_step = Step.REPLACEMENT
	replacement_asked.emit(_open_id, _kinds[_open_id], _offer)


## Da collegare al segnale back_requested della schermata: dalla scelta del
## mostro si torna alle stesse offerte; dalla scelta delle mosse, alla scelta
## del mostro (con la stessa offerta) o, se c'era posto in riserva, alle offerte.
func on_back_requested() -> void:
	if _step == Step.MOVES and _free <= 0:
		_slot = -1
		_step = Step.REPLACEMENT
		replacement_asked.emit(_open_id, _kinds[_open_id], _offer)
		return
	if not _step in [Step.REPLACEMENT, Step.MOVES, Step.PASSIVE]:
		return
	_slot = -1
	if _gift == _open_id:
		_close()
		return
	if _step != Step.PASSIVE and _choices.has(_open_id):
		_ask_passive()
		return
	_offer = null
	_step = Step.OFFERS
	offers_shown.emit(_open_id, _kinds[_open_id], _offers)


## Da collegare al segnale declined della schermata: patto rifiutato, si torna
## a giocare e l'élite resta a terra il tempo che gli resta.
func on_declined() -> void:
	if _step != Step.OFFERS:
		return
	var id: int = _open_id
	_close()
	pact_declined.emit(id)


## Da collegare al segnale slot_picked della schermata: il mostro da lasciare.
## Poi si scelgono le mosse d'inizio della creatura; se non ne ha da scegliere,
## il patto è fatto subito.
func on_slot_picked(slot: int) -> void:
	if _step == Step.REPLACEMENT and slot >= 0:
		_take_slot(slot)


# Lo slot della creatura è deciso: si chiedono le mosse, o il patto è fatto.
func _take_slot(slot: int) -> void:
	_slot = slot
	var kind: EnemyData = _kinds[_open_id]
	if move_pick_count(kind) > 0:
		_step = Step.MOVES
		moves_asked.emit(_open_id, kind, _offer, slot)
		return
	var none: Array[TechniqueData] = []
	_accept(none)


## Da collegare al segnale moves_picked della schermata: le mosse d'inizio
## della creatura che arriva. Valgono solo se sono quante se ne scelgono, del
## suo gruppo d'inizio e senza doppioni; se no non succede niente.
func on_moves_picked(moves: Array[TechniqueData]) -> void:
	if _step != Step.MOVES:
		return
	var line: MonsterData = (_kinds[_open_id] as EnemyData).monster
	var choices: Array[TechniqueData] = line.start_move_choices()
	if moves.size() != move_pick_count(_kinds[_open_id]):
		return
	var list: Array[TechniqueData] = []
	for move: TechniqueData in moves:
		if move == null or not choices.has(move) or list.has(move):
			return
		list.append(move)
	_accept(list)


## Quante mosse d'inizio si scelgono per la creatura dell'élite kind (0 = la
## pagina delle mosse non c'è). Stessa regola della scelta della squadra.
func move_pick_count(kind: EnemyData) -> int:
	if squad_config == null or kind == null or kind.monster == null:
		return 0
	return kind.monster.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count)


## Per le prove: l'élite a cui si può proporre il patto adesso (-1 = nessuno).
func prompt_id() -> int:
	return _prompt_id


## Per le prove: se la schermata del patto è aperta.
func is_open() -> bool:
	return _step != Step.CLOSED


## Pesca le offerte: offer_count diverse, a caso dall'elenco dei dati.
func draw_offers() -> Array[PactOfferData]:
	var pool: Array[PactOfferData] = []
	for offer: PactOfferData in config.offers:
		if offer != null and not pool.has(offer):
			pool.append(offer)
	pool.shuffle()
	return pool.slice(0, mini(config.offer_count, pool.size()))


# Il patto è fatto: con questo élite non si rifà (lo fa sparire l'orda).
func _accept(moves: Array[TechniqueData]) -> void:
	var id: int = _open_id
	var kind: EnemyData = _kinds[id]
	var offer: PactOfferData = _offer
	var slot: int = _slot
	_done[id] = true
	if _passive != null:
		recruit_passive_chosen.emit(id, slot, _passive)
	if not moves.is_empty():
		recruit_moves_chosen.emit(id, slot, moves)
	pact_accepted.emit(id, kind, offer, slot)
	_close()


func _open(id: int) -> void:
	_open_id = id
	_offers = draw_offers()
	_offer = null
	_step = Step.OFFERS
	_set_prompt(-1)
	pact_changed.emit(true)
	offers_shown.emit(id, _kinds[id], _offers)


func _close() -> void:
	if _gift != NO_GIFT:
		_kinds.erase(_gift)
		_gift = NO_GIFT
	_step = Step.CLOSED
	_open_id = -1
	_offers = []
	_offer = null
	_slot = -1
	_passive = null
	pact_changed.emit(false)
	_refresh_prompt()


# L'élite sconfitto più vicino al domatore, entro il raggio, se il patto si
# può aprire adesso.
func _refresh_prompt() -> void:
	var best: int = -1
	if _step == Step.CLOSED and _sim_speed > 0.0 and not _focus_active and not _cinematic:
		var best_distance: float = config.radius
		for id: int in _bodies:
			if not _kinds.has(id) or _done.has(id):
				continue
			var distance: float = (_bodies[id] as Vector2).distance_to(_tamer)
			if distance <= best_distance:
				best_distance = distance
				best = id
	_set_prompt(best)


func _set_prompt(id: int) -> void:
	if id != _prompt_id:
		_prompt_id = id
		prompt_changed.emit(id)

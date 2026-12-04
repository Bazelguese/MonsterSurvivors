class_name MovesSystem
extends Node
## Sistema Mosse (piano delle mosse, M6): le mosse che i mostri imparano
## salendo di livello (MOSSE.md, sezione 5; la lista a livello di ogni linea è
## in MonsterData.level_moves).
##
## Sa la squadra, le mosse di ogni mostro e i livelli solo dai segnali della
## Squadra e dei Livelli dei mostri (regola 6). Quando un mostro arriva al
## livello di una riga della sua lista, la mossa "si può imparare" e resta in
## attesa: il gioco non si ferma. Le righe senza file si saltano, e così le
## mosse che il mostro ha già (niente doppioni: una mossa diventa imparabile
## una volta sola).
##
## Alla prossima pausa (carte del level-up, schermata dell'evoluzione o patto:
## Davide, 2026-12-04, "insieme alle carte del level-up") le mosse in attesa
## si propongono, una dopo l'altra nella stessa pausa, prima della schermata
## della pausa (che resta sotto): Impara (se c'è un posto libero), Sostituisci
## (una mossa di catalogo a scelta, mai una firma) o Rifiuta. Una mossa
## rifiutata non torna da sola (la carta "mossa nuova" di M8 potrà
## riproporla: refused_moves).
##
## Il reclutato del patto (risposta 5 di Davide): le mosse a livello che il
## suo livello ha già superato si propongono alle pause successive, una per
## pausa (le mosse arrivate salendo di livello dopo il patto vanno come le
## altre).
##
## Chi impara davvero è la Squadra (move_learned): la mossa tolta se ne va con
## ricarica e carte, e se era in coda esce dalla coda (il Focus torna).

## La proposta è aperta (true) o finita (false). Si apre solo dentro una
## pausa (il gioco è già fermo); il Tempo resta fermo anche se la pausa sotto
## si chiudesse prima.
signal learning_changed(active: bool)
## La proposta di adesso: il mostro dello slot monster (data, allo stadio
## stage) può imparare move. moves: le mosse che ha nei posti (i file, in
## ordine), signatures: 1 = quella è una firma; free_slots: posti liberi;
## left: quante proposte restano dopo questa, in questa pausa.
signal move_offered(monster: int, data: MonsterData, stage: int, move: TechniqueData, moves: Array[TechniqueData], signatures: PackedByteArray, free_slots: int, left: int)
## Il mostro monster impara move: in un posto libero (replaced vuoto) o al
## posto della mossa di catalogo replaced.
signal move_learned(monster: int, move: TechniqueData, replaced: TechniqueData)
## Il mostro monster ha rifiutato move: non gli si ripropone più da sola.
signal move_refused(monster: int, move: TechniqueData)

## I posti per le mosse (move_slots). Vuoto: nessun limite.
@export var squad_config: SquadConfig

# La squadra, uno per slot, dai segnali della Squadra.
var _squad: Array[MonsterData] = []
# Le mosse di ogni slot (i file, nell'ordine dei posti): Array[TechniqueData] per slot.
var _moves: Array = []
var _stages: PackedInt32Array = PackedInt32Array()
var _levels: PackedInt32Array = PackedInt32Array()
# Mosse già diventate imparabili per ogni slot (Dictionary mossa -> true):
# non tornano più dalla lista a livello.
var _seen: Array = []
# Mosse rifiutate per ogni slot (Array[TechniqueData]).
var _refused: Array = []
# Le mosse in attesa della prossima pausa: [slot, mossa, arretrata]. Arretrata
# = del reclutato, già superata quando è arrivato: una per pausa.
var _pending: Array = []
# Le proposte di questa pausa ancora da mostrare, e quella mostrata adesso.
var _batch: Array = []
var _current: Array = []
# Le pause aperte adesso (carte, evoluzione, patto).
var _level_up: bool = false
var _evolution: bool = false
var _pact: bool = false
var _run_over: bool = false


## Da collegare ai segnali techniques_ready e techniques_changed della
## squadra: chi c'è in ogni slot e le mosse che ha nei posti.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	var count: int = _squad.size()
	for slot: int in owner_slots:
		count = maxi(count, slot + 1)
	_ensure_size(count)
	for slot: int in count:
		var none: Array[TechniqueData] = []
		_moves[slot] = none
	for k: int in owner_slots.size():
		var slot: int = owner_slots[k]
		_squad[slot] = owners[k]
		if k < techniques.size() and techniques[k] != null:
			(_moves[slot] as Array[TechniqueData]).append(techniques[k].source_file())


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_ensure_size(stages.size())
	for slot: int in stages.size():
		_stages[slot] = stages[slot]


## Da collegare al segnale level_changed dei Livelli dei mostri: le righe della
## lista a livello fra il livello di prima (escluso) e quello nuovo (compreso)
## vanno in attesa. Se il livello scende non succede niente (le mosse già
## diventate imparabili non tornano).
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster < 0:
		return
	_ensure_size(monster + 1)
	var before: int = _levels[monster]
	_levels[monster] = level
	if level <= before or _squad[monster] == null:
		return
	for entry: MoveEntry in _squad[monster].level_move_entries():
		if entry.level > before and entry.level <= level:
			_add_pending(monster, entry.move, false)


## Da collegare al segnale monster_replaced della squadra (patto): nello slot
## c'è un mostro nuovo, al livello level. Quello che aspettava il vecchio se
## ne va con lui; le mosse a livello già superate dal nuovo vanno in attesa
## come arretrate (una per pausa).
func on_monster_replaced(monster: int, data: MonsterData, level: int, _passive: PassiveData) -> void:
	if monster < 0 or data == null:
		return
	_ensure_size(monster + 1)
	_squad[monster] = data
	_seen[monster] = {}
	var none: Array[TechniqueData] = []
	_refused[monster] = none
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] != monster)
	_batch = _batch.filter(func(entry: Array) -> bool: return entry[0] != monster)
	_levels[monster] = maxi(level, 1)
	for entry: MoveEntry in data.level_move_entries():
		if entry.level <= _levels[monster]:
			_add_pending(monster, entry.move, true)


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	_pause_changed(active, _level_up)
	_level_up = active


## Da collegare al segnale evolution_changed dell'evoluzione.
func on_evolution_changed(active: bool) -> void:
	_pause_changed(active, _evolution)
	_evolution = active


## Da collegare al segnale pact_changed del sistema Patto.
func on_pact_changed(active: bool) -> void:
	_pause_changed(active, _pact)
	_pact = active


## Da collegare al segnale run_ended del sistema Run: a run finita non si propone più niente.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


## Da collegare al segnale learn_chosen della schermata: "Impara", in un posto
## libero. Coi posti pieni non fa niente.
func on_learn_chosen() -> void:
	if _current.is_empty():
		return
	var monster: int = _current[0]
	if _free_slots(monster) <= 0:
		return
	var move: TechniqueData = _current[1]
	_current = []
	move_learned.emit(monster, move, null)
	_offer_next()


## Da collegare al segnale replace_chosen della schermata: la mossa nuova
## prende il posto di replaced, che dev'essere una mossa di catalogo del
## mostro (una firma non si toglie: non fa niente).
func on_replace_chosen(replaced: TechniqueData) -> void:
	if _current.is_empty():
		return
	var monster: int = _current[0]
	if replaced == null or not (_moves[monster] as Array[TechniqueData]).has(replaced) or _squad[monster].is_signature(replaced):
		return
	var move: TechniqueData = _current[1]
	_current = []
	move_learned.emit(monster, move, replaced)
	_offer_next()


## Da collegare al segnale refuse_chosen della schermata: "Rifiuta".
func on_refuse_chosen() -> void:
	if _current.is_empty():
		return
	var monster: int = _current[0]
	var move: TechniqueData = _current[1]
	_current = []
	(_refused[monster] as Array[TechniqueData]).append(move)
	move_refused.emit(monster, move)
	_offer_next()


## Le mosse in attesa del mostro monster, in ordine (per le prove e l'HUD).
func pending_moves(monster: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for entry: Array in _pending:
		if entry[0] == monster:
			list.append(entry[1])
	return list


## Le mosse rifiutate dal mostro monster (la carta "mossa nuova" può riproporle).
func refused_moves(monster: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if monster >= 0 and monster < _refused.size():
		list.assign(_refused[monster])
	return list


## Se una proposta è aperta adesso.
func is_open() -> bool:
	return not _current.is_empty()


# Una pausa si apre o si chiude. All'apertura (una pausa nuova, mentre non c'è
# già una proposta aperta) partono le proposte di questa pausa.
func _pause_changed(active: bool, was_active: bool) -> void:
	if not active or was_active or _run_over or not _current.is_empty():
		return
	_batch = _batch_for_pause()
	if _batch.is_empty():
		return
	learning_changed.emit(true)
	_offer_next()


# Le proposte di questa pausa, slot per slot: tutte le mosse in attesa del
# mostro, più al massimo una arretrata (del reclutato). Escono dall'attesa.
func _batch_for_pause() -> Array:
	var batch: Array = []
	for slot: int in _squad.size():
		var backlog_taken: bool = false
		var k: int = 0
		while k < _pending.size():
			var entry: Array = _pending[k]
			if entry[0] != slot or (entry[2] and backlog_taken):
				k += 1
				continue
			_pending.remove_at(k)
			# Una mossa che intanto il mostro ha già (per esempio da una carta)
			# non si propone più.
			if (_moves[slot] as Array[TechniqueData]).has(entry[1]):
				continue
			if entry[2]:
				backlog_taken = true
			batch.append(entry)
	return batch


# Mostra la prossima proposta di questa pausa (saltando le mosse che il mostro
# intanto ha già); se non ce ne sono più, la proposta si chiude.
func _offer_next() -> void:
	while not _batch.is_empty():
		var entry: Array = _batch.pop_front()
		var monster: int = entry[0]
		var move: TechniqueData = entry[1]
		if monster >= _squad.size() or _squad[monster] == null or (_moves[monster] as Array[TechniqueData]).has(move):
			continue
		_current = entry
		var moves: Array[TechniqueData] = (_moves[monster] as Array[TechniqueData]).duplicate()
		var signatures: PackedByteArray = PackedByteArray()
		for owned: TechniqueData in moves:
			signatures.append(1 if _squad[monster].is_signature(owned) else 0)
		move_offered.emit(monster, _squad[monster], _stages[monster], move, moves, signatures, _free_slots(monster), _batch.size())
		return
	_current = []
	learning_changed.emit(false)


# La mossa move diventa imparabile per il mostro monster (una volta sola).
func _add_pending(monster: int, move: TechniqueData, backlog: bool) -> void:
	var seen: Dictionary = _seen[monster]
	if move == null or seen.has(move):
		return
	seen[move] = true
	if (_moves[monster] as Array[TechniqueData]).has(move):
		return
	_pending.append([monster, move, backlog])


func _free_slots(monster: int) -> int:
	if squad_config == null or squad_config.move_slots <= 0:
		return 1 << 30
	return maxi(squad_config.move_slots - (_moves[monster] as Array).size(), 0)


func _ensure_size(count: int) -> void:
	while _squad.size() < count:
		_squad.append(null)
		var none: Array[TechniqueData] = []
		_moves.append(none)
		_stages.append(0)
		_levels.append(1)
		_seen.append({})
		var refused: Array[TechniqueData] = []
		_refused.append(refused)

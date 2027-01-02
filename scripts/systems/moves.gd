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
##
## La carta "mossa nuova" del level-up (passo M8; la sceglie la progressione):
## con un posto libero il mostro la impara subito; coi posti pieni si apre la
## proposta, già sulla pagina Sostituisci (replace_offered), per scegliere
## quale mossa di catalogo lascia il posto (mai una firma). Da lì si può
## tornare indietro e rifiutare: la carta è persa. La mossa presa con la carta
## non torna più dalla lista a livello.
##
## Le mosse da obiettivo (passo M7; MonsterData.goal_moves): il sistema conta
## gli obiettivi di ogni mostro dai segnali dell'orda e della squadra, come le
## imprese dell'evoluzione, da quando il mostro è in squadra (un reclutato
## riparte da zero: risposta 6 di Davide). Raggiunto un obiettivo, la sua
## mossa va in attesa e si propone alla prossima pausa come quelle a livello;
## se la mossa non ha ancora un file non si propone, ma il conto resta.
## Si contano solo gli obiettivi di COUNTED_GOALS; gli altri arrivano con la
## loro meccanica.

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
## La proposta appena mandata (move_offered) viene da una carta "mossa nuova"
## coi posti pieni: la schermata si apre subito sulla pagina Sostituisci.
signal replace_offered
## A che punto è il prossimo obiettivo del mostro monster, per l'HUD
## ("Rallenta 37/100 → Downpour"); vuoto se non ne ha uno che si conta.
signal goal_progress_changed(monster: int, text: String)
## Il mostro monster ha raggiunto l'obiettivo della riga entry (la sua mossa,
## se ha un file, è andata in attesa). Per il registro di playtest.
signal goal_reached(monster: int, entry: MoveEntry)

## Il premio "Mosse scordate" (mappa delle zone): per ogni mostro, le mosse che ha
## rifiutato o lasciato, e quelle che non gli sono ancora arrivate.
signal gift_moves_listed(forgotten: Array, coming: Array)

## Gli obiettivi che il gioco sa già contare (passo M7). Gli altri si
## aggiungono qui quando arriva la loro meccanica.
const COUNTED_GOALS: Array[MoveEntry.Goal] = [
	MoveEntry.Goal.ENEMIES_SLOWED,
	MoveEntry.Goal.ENEMIES_KNOCKED_DOWN,
	MoveEntry.Goal.KILLS_WHILE_BURNING,
	MoveEntry.Goal.ENEMIES_CORRUPTED,
	MoveEntry.Goal.TRAP_CATCHES,
	MoveEntry.Goal.BATTERY_FULL,
	MoveEntry.Goal.BRAMBLE_KILLS,
	MoveEntry.Goal.BURN_GROWN,
	MoveEntry.Goal.ENEMIES_CONFUSED,
	MoveEntry.Goal.ENEMIES_CHARGED,
	MoveEntry.Goal.ARDOR_MAXED,
	MoveEntry.Goal.HEARTBEAT_MAX_SECONDS,
	MoveEntry.Goal.HOOKED_CLAMP_BITES,
	MoveEntry.Goal.FULL_CHARGE_SURFACING,
	MoveEntry.Goal.BRAMBLES_MAXED,
	MoveEntry.Goal.TAMER_SAVED,
	MoveEntry.Goal.SATED_AT_MAX,
	MoveEntry.Goal.OMENS_FULFILLED,
	MoveEntry.Goal.OMENS_AT_ONCE,
	MoveEntry.Goal.GAUGE_FILLED,
	MoveEntry.Goal.BURNED_NEARBY,
	MoveEntry.Goal.RIDDLES_SOLVED,
	MoveEntry.Goal.GAUGE_FULL_SECONDS,
	MoveEntry.Goal.GAUGE_SPENT_FULL,
	MoveEntry.Goal.KILLS_ARMOR_BROKEN,
	MoveEntry.Goal.STRUCK_AT_ONCE,
	MoveEntry.Goal.ENEMIES_WEAKENED,
	MoveEntry.Goal.KILLS_NEAR_TAMER,
	MoveEntry.Goal.SEEDS_SOWN,
	MoveEntry.Goal.REACTIONS_MADE,
	MoveEntry.Goal.GAUGE_GAINED,
	MoveEntry.Goal.ENEMIES_TERRIFIED,
	MoveEntry.Goal.HEALED_LOW,
	MoveEntry.Goal.BOTH_TUFTS,
	MoveEntry.Goal.LONG_BOLT,
	MoveEntry.Goal.GLIDED,
	MoveEntry.Goal.RING_BURNED,
	MoveEntry.Goal.MEMORIES,
	MoveEntry.Goal.LONG_MEMORY,
	MoveEntry.Goal.BLOOMS_PICKED,
	MoveEntry.Goal.ELITE_HITS,
	MoveEntry.Goal.RALLIES,
	MoveEntry.Goal.FOOLED,
	MoveEntry.Goal.SHOAL_CAUGHT,
	MoveEntry.Goal.QUILLS_PLANTED,
	MoveEntry.Goal.DAZZLED,
	MoveEntry.Goal.BURNED_OUT,
	MoveEntry.Goal.DEEP_CALM,
	MoveEntry.Goal.TROPHIES_HELD,
	MoveEntry.Goal.BUTTERFLIES,
	MoveEntry.Goal.ELITE_RIVALS,
	MoveEntry.Goal.BUBBLES_AT_ONCE,
	MoveEntry.Goal.STONES_RESTING,
	MoveEntry.Goal.HEAD_BITES,
	MoveEntry.Goal.BIG_HAUL,
	MoveEntry.Goal.WHIRLS_AT_ONCE,
	MoveEntry.Goal.WIRE_AT_ONCE,
	MoveEntry.Goal.STRIPPED,
	MoveEntry.Goal.HOLED_ELITES,
	MoveEntry.Goal.PIECES_LOST,
	MoveEntry.Goal.FULL_POUCH,
	MoveEntry.Goal.PLUNGED_AT_ONCE,
	MoveEntry.Goal.BIG_TURNS,
	MoveEntry.Goal.CASTLES_THROWN,
	MoveEntry.Goal.LONG_ROWS,
	MoveEntry.Goal.PEARL_PASSES,
	MoveEntry.Goal.PAIRS_AT_ONCE,
	MoveEntry.Goal.EATEN,
]
## Di questi conta la volta migliore, non la somma.
const BEST_TIME: Array[MoveEntry.Goal] = [MoveEntry.Goal.TROPHIES_HELD, MoveEntry.Goal.BUBBLES_AT_ONCE, MoveEntry.Goal.STONES_RESTING, MoveEntry.Goal.WHIRLS_AT_ONCE, MoveEntry.Goal.WIRE_AT_ONCE, MoveEntry.Goal.PLUNGED_AT_ONCE, MoveEntry.Goal.PAIRS_AT_ONCE]
## Come si chiama ogni obiettivo nell'HUD, in breve.
const GOAL_WORDS: Dictionary = {
	MoveEntry.Goal.ENEMIES_SLOWED: "Rallenta",
	MoveEntry.Goal.ENEMIES_KNOCKED_DOWN: "A terra",
	MoveEntry.Goal.KILLS_WHILE_BURNING: "Morti nel fuoco",
	MoveEntry.Goal.ENEMIES_CORRUPTED: "Corrompi",
	MoveEntry.Goal.TRAP_CATCHES: "Tagliole",
	MoveEntry.Goal.BATTERY_FULL: "Batteria piena",
	MoveEntry.Goal.BRAMBLE_KILLS: "Morti sui rovi",
	MoveEntry.Goal.BURN_GROWN: "Bruciature cresciute",
	MoveEntry.Goal.ENEMIES_CONFUSED: "Confondi",
	MoveEntry.Goal.ENEMIES_CHARGED: "Carica",
	MoveEntry.Goal.ARDOR_MAXED: "Ardore al massimo",
	MoveEntry.Goal.HEARTBEAT_MAX_SECONDS: "Secondi a battito pieno",
	MoveEntry.Goal.HOOKED_CLAMP_BITES: "Morsi all'amo",
	MoveEntry.Goal.FULL_CHARGE_SURFACING: "Uscite a carica piena",
	MoveEntry.Goal.BRAMBLES_MAXED: "Rovi al massimo",
	MoveEntry.Goal.TAMER_SAVED: "Torna polipo",
	MoveEntry.Goal.SATED_AT_MAX: "Sazio dal massimo",
	MoveEntry.Goal.OMENS_FULFILLED: "Presagi avverati",
	MoveEntry.Goal.OMENS_AT_ONCE: "Doomlight su tanti",
	MoveEntry.Goal.GAUGE_FILLED: "Riserva piena",
	MoveEntry.Goal.BURNED_NEARBY: "Caduti nel fuoco vicino",
	MoveEntry.Goal.RIDDLES_SOLVED: "Enigmi risolti",
	MoveEntry.Goal.GAUGE_FULL_SECONDS: "Secondi al massimo",
	MoveEntry.Goal.GAUGE_SPENT_FULL: "Firma da piena",
	MoveEntry.Goal.KILLS_ARMOR_BROKEN: "Battuti senza armatura",
	MoveEntry.Goal.STRUCK_AT_ONCE: "Presi in un colpo",
	MoveEntry.Goal.ENEMIES_WEAKENED: "Indeboliti",
	MoveEntry.Goal.KILLS_NEAR_TAMER: "Battuti vicino a te",
	MoveEntry.Goal.SEEDS_SOWN: "Seminati",
	MoveEntry.Goal.REACTIONS_MADE: "Reazioni",
	MoveEntry.Goal.GAUGE_GAINED: "Prede",
	MoveEntry.Goal.ENEMIES_TERRIFIED: "Terrorizza",
	MoveEntry.Goal.HEALED_LOW: "Gill Tide a corto di branchie",
	MoveEntry.Goal.BOTH_TUFTS: "Due ciuffi pieni",
	MoveEntry.Goal.LONG_BOLT: "Fulmini lunghi",
	MoveEntry.Goal.GLIDED: "Sorvolati",
	MoveEntry.Goal.RING_BURNED: "Accesi dall'anello",
	MoveEntry.Goal.MEMORIES: "Presi con Memory Lane",
	MoveEntry.Goal.LONG_MEMORY: "Memory Lane da 4 in su",
	MoveEntry.Goal.BLOOMS_PICKED: "Fiori colti",
	MoveEntry.Goal.ELITE_HITS: "Colpi dagli élite",
	MoveEntry.Goal.RALLIES: "Follow the Leader",
	MoveEntry.Goal.FOOLED: "Ingannati",
	MoveEntry.Goal.SHOAL_CAUGHT: "Presi nel banco",
	MoveEntry.Goal.QUILLS_PLANTED: "Aculei piantati",
	MoveEntry.Goal.DAZZLED: "Abbagliati",
	MoveEntry.Goal.BURNED_OUT: "Presi con Burnout",
	MoveEntry.Goal.DEEP_CALM: "Respiri a calma piena",
	MoveEntry.Goal.TROPHIES_HELD: "Trofei",
	MoveEntry.Goal.BUTTERFLIES: "Farfalle",
	MoveEntry.Goal.ELITE_RIVALS: "Élite battuti da rivali",
	MoveEntry.Goal.BUBBLES_AT_ONCE: "Bolle scoppiate insieme",
	MoveEntry.Goal.STONES_RESTING: "Sassi fermi in campo",
	MoveEntry.Goal.HEAD_BITES: "Morsi alla testa finta",
	MoveEntry.Goal.BIG_HAUL: "Mucchi trascinati a casa",
	MoveEntry.Goal.WHIRLS_AT_ONCE: "Vortici insieme",
	MoveEntry.Goal.WIRE_AT_ONCE: "Presi da una scossa",
	MoveEntry.Goal.STRIPPED: "Messi a nudo",
	MoveEntry.Goal.HOLED_ELITES: "Élite battuti da forati",
	MoveEntry.Goal.PIECES_LOST: "Pezzi perduti",
	MoveEntry.Goal.FULL_POUCH: "Gola piena",
	MoveEntry.Goal.PLUNGED_AT_ONCE: "Presi con un tuffo",
	MoveEntry.Goal.BIG_TURNS: "Maree girate su tanti",
	MoveEntry.Goal.CASTLES_THROWN: "Castelli tirati",
	MoveEntry.Goal.LONG_ROWS: "File da dodici rimbalzi",
	MoveEntry.Goal.PEARL_PASSES: "Passaggi della perla",
	MoveEntry.Goal.PAIRS_AT_ONCE: "Coppie scontrate insieme",
	MoveEntry.Goal.EATEN: "Nemici mangiati",
}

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
# Mosse di catalogo che hanno lasciato il posto a un'altra (Array[TechniqueData]).
var _left_behind: Array = []
# Le mosse in attesa della prossima pausa: [slot, mossa, arretrata]. Arretrata
# = del reclutato, già superata quando è arrivato: una per pausa. Le proposte
# di una carta "mossa nuova" hanno un quarto valore, true.
var _pending: Array = []
# Le proposte di questa pausa ancora da mostrare, e quella mostrata adesso.
var _batch: Array = []
var _current: Array = []
# Le pause aperte adesso (carte, evoluzione, patto).
var _level_up: bool = false
var _evolution: bool = false
var _pact: bool = false
var _run_over: bool = false
# Obiettivi di ogni slot: quante volte (Dictionary obiettivo -> conto) e
# quelli già raggiunti (Dictionary obiettivo -> true).
var _goal_counts: Array = []
var _goals_done: Array = []
# L'ultimo testo dell'HUD mandato per ogni slot (si manda solo se cambia).
var _goal_texts: Dictionary = {}

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori non fa
## obiettivi, e le sue mosse aspettano che torni.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Da collegare ai segnali techniques_ready e techniques_changed della
## squadra: chi c'è in ogni slot e le mosse che ha nei posti.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	var count: int = _squad.size()
	for slot: int in owner_slots:
		count = maxi(count, slot + 1)
	_ensure_size(count)
	var before: Array = _moves.duplicate()
	var same: Array[MonsterData] = _squad.duplicate()
	for slot: int in count:
		var none: Array[TechniqueData] = []
		_moves[slot] = none
	for k: int in owner_slots.size():
		var slot: int = owner_slots[k]
		# Un mostro nuovo nello slot (inizio della run): i suoi obiettivi da zero.
		if _squad[slot] != owners[k]:
			_reset_goals(slot)
		_squad[slot] = owners[k]
		if k < techniques.size() and techniques[k] != null:
			(_moves[slot] as Array[TechniqueData]).append(techniques[k].source_file())
	for slot: int in count:
		if _squad[slot] != null and _squad[slot] == same[slot]:
			for move: TechniqueData in before[slot]:
				if not (_moves[slot] as Array[TechniqueData]).has(move) and not _squad[slot].is_signature(move) and not (_left_behind[slot] as Array).has(move):
					(_left_behind[slot] as Array).append(move)
		_emit_goal_progress(slot)


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_ensure_size(stages.size())
	for slot: int in stages.size():
		_stages[slot] = stages[slot]
		_offer_stage_moves(slot, false)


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
	for entry: MoveEntry in _squad[monster].level_move_entries(_stages[monster]):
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
	_left_behind[monster] = []
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] != monster)
	_batch = _batch.filter(func(entry: Array) -> bool: return entry[0] != monster)
	_levels[monster] = maxi(level, 1)
	for entry: MoveEntry in data.level_move_entries(_stages[monster]):
		if entry.level <= _levels[monster]:
			_add_pending(monster, entry.move, true)
	_offer_stage_moves(monster, true)
	# Gli obiettivi ripartono da zero (risposta 6 di Davide).
	_reset_goals(monster)
	_emit_goal_progress(monster)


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


## Da collegare al segnale card_applied della progressione: la carta "mossa
## nuova". Con un posto libero il mostro la impara subito; coi posti pieni
## si apre la proposta sulla pagina Sostituisci (si è dentro la pausa delle
## carte: il gioco è fermo, e resta fermo finché la proposta è aperta).
func on_card_applied(card: CardData) -> void:
	if card == null or card.kind != CardData.Kind.NEW_MOVE or _run_over:
		return
	var monster: int = card.monster
	var move: TechniqueData = card.technique
	if move == null or monster < 0 or monster >= _squad.size() or _squad[monster] == null:
		return
	if (_moves[monster] as Array[TechniqueData]).has(move) or _squad[monster].is_signature(move):
		return
	_teach(monster, move)


## Debug (Maiusc+F9): una mossa comune che in campo non ha nessuno, a chi ha più posti
## liberi, come da una carta. Per provarle tutte senza aspettare le carte. Con anche
## Ctrl, una mossa a due scheletri fra quelle che un mostro impara crescendo.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"debug_gem") and (event as InputEventKey).shift_pressed and not _run_over and _current.is_empty():
		if (event as InputEventKey).ctrl_pressed:
			_give_debug_mixed()
		else:
			_give_debug_common()


func _give_debug_mixed() -> void:
	var best: int = -1
	var move: TechniqueData
	for monster: int in _squad.size():
		if _squad[monster] == null or ReserveSystem.is_out(_field, monster) or (best != -1 and _free_slots(monster) <= _free_slots(best)):
			continue
		# Dal livello più alto: prima quelle della seconda serie.
		for entry: MoveEntry in _squad[monster].level_move_entries():
			if entry.move.is_mixed() and not (_moves[monster] as Array).has(entry.move):
				best = monster
				move = entry.move
	if best != -1:
		print("Ctrl+Maiusc+F9: %s a %s" % [move.display_name, _squad[best].name_at(_stages[best])])
		_teach(best, move)


func _give_debug_common() -> void:
	var best: int = -1
	var known: Array = []
	for monster: int in _squad.size():
		if _squad[monster] != null and not ReserveSystem.is_out(_field, monster):
			known.append_array(_moves[monster])
			if best == -1 or _free_slots(monster) > _free_slots(best):
				best = monster
	if best == -1:
		return
	for entry: MoveEntry in _squad[best].common_moves.entries:
		if not known.has(entry.move):
			print("Maiusc+F9: %s a %s" % [entry.move.display_name, _squad[best].name_at(_stages[best])])
			_teach(best, entry.move)
			return


## Il premio "Mosse scordate": si chiede l'elenco (gift_moves_listed), poi arriva la
## mossa scelta, che si impara come da una carta.
func on_gift_moves_wanted() -> void:
	var forgotten: Array = []
	var coming: Array = []
	for monster: int in _squad.size():
		var lost: Array[TechniqueData] = []
		var next: Array[TechniqueData] = []
		if _squad[monster] != null:
			# Anche le firme del suo stadio che ha tolto o non ha voluto.
			for move: TechniqueData in _refused[monster] + _left_behind[monster] + _squad[monster].signature_moves_at(_stages[monster]):
				if not (_moves[monster] as Array).has(move) and not lost.has(move):
					lost.append(move)
			for entry: MoveEntry in _squad[monster].level_move_entries() + _squad[monster].stage_move_entries(_stages[monster]) + _squad[monster].goal_moves:
				if entry != null and entry.move != null and not (_seen[monster] as Dictionary).has(entry.move) and not (_moves[monster] as Array).has(entry.move) and not lost.has(entry.move) and not next.has(entry.move):
					next.append(entry.move)
			for move: TechniqueData in _squad[monster].later_common_moves(_levels[monster]):
				if not (_seen[monster] as Dictionary).has(move) and not (_moves[monster] as Array).has(move) and not lost.has(move) and not next.has(move):
					next.append(move)
		forgotten.append(lost)
		coming.append(next)
	gift_moves_listed.emit(forgotten, coming)


func on_move_gifted(monster: int, move: TechniqueData) -> void:
	if not _run_over and move != null and monster >= 0 and monster < _squad.size() and not (_moves[monster] as Array).has(move):
		_teach(monster, move)


# Il mostro impara la mossa: subito se ha un posto, se no si chiede quale lascia.
func _teach(monster: int, move: TechniqueData) -> void:
	# Presa così: non torna dalla lista a livello e non è più in attesa.
	(_seen[monster] as Dictionary)[move] = true
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] != monster or entry[1] != move)
	if _free_slots(monster) > 0:
		(_refused[monster] as Array[TechniqueData]).erase(move)
		move_learned.emit(monster, move, null)
		return
	_batch.append([monster, move, false, true])
	if _current.is_empty():
		learning_changed.emit(true)
		_offer_next()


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
	(_refused[monster] as Array[TechniqueData]).erase(move)
	move_learned.emit(monster, move, null)
	_offer_next()


## Da collegare al segnale replace_chosen della schermata: la mossa nuova
## prende il posto di replaced, che dev'essere una mossa del mostro (l'ultima
## firma non si toglie: non fa niente).
func on_replace_chosen(replaced: TechniqueData) -> void:
	if _current.is_empty():
		return
	var monster: int = _current[0]
	if replaced == null or not (_moves[monster] as Array[TechniqueData]).has(replaced) or not _squad[monster].can_leave(replaced, _moves[monster], _current[1]):
		return
	var move: TechniqueData = _current[1]
	_current = []
	(_refused[monster] as Array[TechniqueData]).erase(move)
	move_learned.emit(monster, move, replaced)
	_offer_next()


## Da collegare al segnale refuse_chosen della schermata: "Rifiuta".
func on_refuse_chosen() -> void:
	if _current.is_empty():
		return
	var monster: int = _current[0]
	var move: TechniqueData = _current[1]
	_current = []
	if not (_refused[monster] as Array[TechniqueData]).has(move):
		(_refused[monster] as Array[TechniqueData]).append(move)
	move_refused.emit(monster, move)
	_offer_next()


## Obiettivi. Da collegare al segnale enemies_slowed dell'orda.
func on_enemies_slowed(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.ENEMIES_SLOWED, count)


## Da collegare al segnale enemies_knocked_down_by dell'orda.
func on_enemies_knocked_down_by(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.ENEMIES_KNOCKED_DOWN, count)


## Da collegare al segnale enemies_corrupted dell'orda (lo stato corrotto).
func on_enemies_corrupted(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.ENEMIES_CORRUPTED, count)


## Da collegare al segnale enemies_confused dell'orda.
func on_enemies_confused(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.ENEMIES_CONFUSED, count)


## Da collegare al segnale enemies_charged dell'orda.
func on_enemies_charged(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.ENEMIES_CHARGED, count)


## Da collegare al segnale burns_grown dell'orda: ogni volta che una tecnica
## di Fuoco fa crescere una bruciatura.
func on_burns_grown(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.BURN_GROWN, count)


## Da collegare al segnale enemies_trapped dell'orda: nemici presi da una tagliola.
func on_enemies_trapped(count: int, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.TRAP_CATCHES, count)


## Da collegare al segnale battery_filled della squadra (lemure).
func on_battery_filled(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.BATTERY_FULL, 1)


## Da collegare al segnale ardor_maxed della squadra (furetto): ogni volta che
## l'ardore arriva al massimo.
func on_ardor_maxed(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.ARDOR_MAXED, 1)


## Da collegare al segnale brambles_maxed del combattimento (lumaca, passo
## M16): i rovi di un gruppo (un lancio, un tratto di scia) sono arrivati al massimo.
func on_brambles_maxed(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.BRAMBLES_MAXED, 1)


## Da collegare al segnale heartbeat_max_second della squadra (colibrì): un
## altro secondo di gioco col battito al massimo.
func on_heartbeat_max_second(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS, 1)

## Da collegare al segnale hunger_sated_at_max della squadra (tasso, passo
## M17): Ravage ha saziato la fame quando era al massimo.
func on_hunger_sated_at_max(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.SATED_AT_MAX, 1)


## Da collegare al segnale burrow_full_surfaced della squadra (talpa, passo
## M14): è uscita da sotto terra con la carica piena.
func on_burrow_full_surfaced(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.FULL_CHARGE_SURFACING, 1)


## Da collegare al segnale tamer_saved della squadra (medusa, passo M18): è
## tornata polipo per salvare il domatore.
func on_tamer_saved(monster: int, _stage: int, _regrowth: float) -> void:
	_count_goal(monster, MoveEntry.Goal.TAMER_SAVED, 1)


## Da collegare al segnale hooked_struck dell'orda (passo M15): nemici all'amo
## presi da una tecnica. Contano per l'obiettivo della tartaruga solo quelli
## presi dalle mosse della riga (MoveEntry.goal_techniques: Clamp Down).
func on_hooked_struck(count: int, source: int, technique: TechniqueData) -> void:
	if technique == null or source < 0 or source >= _squad.size() or _squad[source] == null:
		return
	var entry: MoveEntry = _goal_entry(source, MoveEntry.Goal.HOOKED_CLAMP_BITES)
	if entry != null and entry.goal_techniques.has(technique.source_file()):
		_count_goal(source, MoveEntry.Goal.HOOKED_CLAMP_BITES, count)


## Da collegare al segnale omens_fulfilled dell'orda (falena): quanti presagi si sono
## avverati, e su quanti nemici in una volta sola (conta la volta migliore).
func on_omens_fulfilled(count: int, spots: PackedVector2Array, source: int) -> void:
	_count_goal(source, MoveEntry.Goal.OMENS_FULFILLED, count)
	_count_goal(source, MoveEntry.Goal.OMENS_AT_ONCE, spots.size() - goal_count(source, MoveEntry.Goal.OMENS_AT_ONCE))


## Da collegare al segnale gauge_filled della squadra (calore, anelli).
func on_gauge_filled(monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.GAUGE_FILLED, 1)


## Da collegare al segnale burned_nearby della squadra (scarabeo).
func on_burned_nearby(count: int, monster: int) -> void:
	_count_goal(monster, MoveEntry.Goal.BURNED_NEARBY, count)


## Da collegare al segnale riddle_solved della squadra (sfinge).
func on_riddle_solved(monster: int, _seals: int) -> void:
	_count_goal(monster, MoveEntry.Goal.RIDDLES_SOLVED, 1)


## Da collegare al segnale deed_done di squadra e orda: quello che non ha un segnale suo. Il
## nome è quello dell'obiettivo; se non è un obiettivo di nessuno non succede niente.
func on_deed_done(deed: StringName, count: int, monster: int) -> void:
	if MoveEntry.Goal.has(String(deed)):
		var goal: MoveEntry.Goal = MoveEntry.Goal[String(deed)]
		# Quanti ne ha adesso, non quanti in più: conta la volta migliore.
		_count_goal(monster, goal, count - goal_count(monster, goal) if goal in BEST_TIME else count)


## Da collegare al segnale enemies_terrified dell'orda.
func on_enemies_terrified(count: int, source: int) -> void:
	if source >= 0 and source < _squad.size() and _squad[source] != null:
		_count_goal(source, MoveEntry.Goal.ENEMIES_TERRIFIED, count)


## Da collegare al segnale enemies_struck dell'orda: quanti ne prende un lancio solo.
func on_enemies_struck(count: int, source: int, technique: TechniqueData) -> void:
	if technique == null or source < 0 or source >= _squad.size() or _squad[source] == null:
		return
	var entry: MoveEntry = _goal_entry(source, MoveEntry.Goal.STRUCK_AT_ONCE)
	if entry != null and entry.goal_techniques.has(technique.source_file()):
		_count_goal(source, MoveEntry.Goal.STRUCK_AT_ONCE, count - goal_count(source, MoveEntry.Goal.STRUCK_AT_ONCE))


## Da collegare al segnale reactions_triggered dell'orda.
func on_reactions_triggered(reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, source: int) -> void:
	if reaction == null or source < 0 or source >= _squad.size() or _squad[source] == null:
		return
	var entry: MoveEntry = _goal_entry(source, MoveEntry.Goal.REACTIONS_MADE)
	if entry != null and entry.goal_reaction == reaction:
		_count_goal(source, MoveEntry.Goal.REACTIONS_MADE, 1)


## Da collegare al segnale burns_ended dell'orda: i nemici morti mentre
## bruciavano contano per chi aveva messo la bruciatura.
func on_burns_ended(_positions: PackedVector2Array, _max_hps: PackedFloat32Array, died: PackedByteArray, sources: PackedInt32Array, _elites: PackedByteArray) -> void:
	for k: int in mini(died.size(), sources.size()):
		if died[k] == 1:
			_count_goal(sources[k], MoveEntry.Goal.KILLS_WHILE_BURNING, 1)


## Da collegare al segnale enemies_defeated_by dell'orda: i nemici morti sui
## rovi del mostro. I rovi sono la scia (il suo attacco base, se è una scia)
## e le mosse della riga (MoveEntry.goal_techniques: Bramble Patch). Contano
## i colpi dei rovi, non le reazioni che hanno fatto scattare.
func on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		var monster: int = sources[k]
		if monster < 0 or monster >= _squad.size() or _squad[monster] == null or causes[k] != Horde.KILL_HIT:
			continue
		var entry: MoveEntry = _goal_entry(monster, MoveEntry.Goal.BRAMBLE_KILLS)
		if entry == null:
			continue
		var technique: TechniqueData = techniques[k].source_file() if techniques[k] != null else null
		var on_trail: bool = technique == null and _squad[monster].base_attack_kind == MonsterData.BaseAttack.TRAIL
		if on_trail or (technique != null and entry.goal_techniques.has(technique)):
			_count_goal(monster, MoveEntry.Goal.BRAMBLE_KILLS, 1)


## Quante volte il mostro monster ha fatto l'obiettivo goal da quando è in
## squadra (per le prove e la partita automatica).
func goal_count(monster: int, goal: MoveEntry.Goal) -> int:
	if monster < 0 or monster >= _goal_counts.size():
		return 0
	return (_goal_counts[monster] as Dictionary).get(goal, 0)


## Il testo dell'HUD del mostro monster adesso (lo stesso di
## goal_progress_changed): il prossimo obiettivo che si conta, quello più
## vicino a finire (a pari merito il primo della lista). Vuoto se non ce n'è.
func goal_text(monster: int) -> String:
	if monster < 0 or monster >= _squad.size() or _squad[monster] == null:
		return ""
	var best: MoveEntry = null
	var best_share: float = -1.0
	for entry: MoveEntry in _squad[monster].goal_moves:
		if entry == null or entry.goal_count <= 0 or not COUNTED_GOALS.has(entry.goal) or (_goals_done[monster] as Dictionary).has(entry.goal):
			continue
		var share: float = float(goal_count(monster, entry.goal)) / entry.goal_count
		if share > best_share:
			best = entry
			best_share = share
	if best == null:
		return ""
	var move_name: String = best.move.display_name if best.move != null else best.planned_name
	return "%s %d/%d → %s" % [GOAL_WORDS.get(best.goal, best.goal_text), goal_count(monster, best.goal), best.goal_count, move_name]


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
		if ReserveSystem.is_out(_field, slot):
			continue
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
		# La carta "mossa nuova" coi posti pieni: subito "chi lascia il posto?".
		if entry.size() > 3 and entry[3] and _free_slots(monster) <= 0:
			replace_offered.emit()
		return
	_current = []
	learning_changed.emit(false)


# La mossa move diventa imparabile per il mostro monster (una volta sola).
# Le mosse che arrivano con lo stadio in cui è il mostro.
func _offer_stage_moves(monster: int, backlog: bool) -> void:
	if _squad[monster] == null:
		return
	for entry: MoveEntry in _squad[monster].stage_move_entries(_stages[monster]):
		_add_pending(monster, entry.move, backlog)
	# Quelle a livello o da obiettivo che aspettavano anche lo stadio.
	for entry: MoveEntry in _squad[monster].level_move_entries(_stages[monster]):
		if entry.stage > 0 and entry.level <= _levels[monster]:
			_add_pending(monster, entry.move, backlog)
	for entry: MoveEntry in _squad[monster].goal_moves:
		if entry != null and entry.stage > 0 and entry.stage <= _stages[monster] and (_goals_done[monster] as Dictionary).has(entry.goal):
			_add_pending(monster, entry.move, backlog)


func _add_pending(monster: int, move: TechniqueData, backlog: bool) -> void:
	var seen: Dictionary = _seen[monster]
	if move == null or seen.has(move):
		return
	seen[move] = true
	if (_moves[monster] as Array[TechniqueData]).has(move):
		return
	_pending.append([monster, move, backlog])


# Il mostro monster ha fatto amount volte l'obiettivo goal: se ce l'ha nella
# sua lista e non l'ha ancora raggiunto, si conta; arrivato al numero della
# riga, la mossa va in attesa (se ha un file) e l'obiettivo è fatto.
func _count_goal(monster: int, goal: MoveEntry.Goal, amount: int) -> void:
	if _run_over or amount <= 0 or monster < 0 or monster >= _squad.size() or _squad[monster] == null or ReserveSystem.is_out(_field, monster):
		return
	var done: Dictionary = _goals_done[monster]
	var entry: MoveEntry = _goal_entry(monster, goal)
	if entry == null or done.has(goal):
		return
	var counts: Dictionary = _goal_counts[monster]
	counts[goal] = mini(int(counts.get(goal, 0)) + amount, entry.goal_count)
	if counts[goal] >= entry.goal_count:
		done[goal] = true
		if entry.stage <= _stages[monster]:
			_add_pending(monster, entry.move, false)
		goal_reached.emit(monster, entry)
	_emit_goal_progress(monster)


# La riga della lista da obiettivo del mostro monster per goal, se c'è e si
# conta (null altrimenti).
func _goal_entry(monster: int, goal: MoveEntry.Goal) -> MoveEntry:
	if not COUNTED_GOALS.has(goal):
		return null
	for entry: MoveEntry in _squad[monster].goal_moves:
		if entry != null and entry.goal == goal and entry.goal_count > 0:
			return entry
	return null


func _reset_goals(monster: int) -> void:
	_goal_counts[monster] = {}
	_goals_done[monster] = {}


func _emit_goal_progress(monster: int) -> void:
	var text: String = goal_text(monster)
	if _goal_texts.get(monster, null) == text:
		return
	_goal_texts[monster] = text
	goal_progress_changed.emit(monster, text)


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
		_left_behind.append([])
		_goal_counts.append({})
		_goals_done.append({})

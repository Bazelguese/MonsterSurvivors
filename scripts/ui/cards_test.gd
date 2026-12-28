extends Node
## Scena di prova delle carte del level-up (scenes/tests/test_cards.tscn),
## riscritta col passo M8 del piano delle mosse: le carte nuove del mostro.
## Squadra: Scintillo (furetto), Gocciolo (medusa), Ciottolo (talpa). Scrive
## ogni controllo nel pannello Output ("[ok]" oppure "[NO]").
##
## 1. Offerte simulate (migliaia, chieste alla progressione senza sceglierle),
##    coi mostri ai livelli 1, 5 e 9:
##    - niente più carte di tecnica: né fra le carte del level-up né nei file
##      di data/cards, né il limite di carte per mostro; una sola carta di
##      potenziamento (passo M9), generica;
##    - i generi escono con le quote dei dati (mossa nuova 15, potenziamento
##      30, statistica 25, +1 livello 15, esperienza 15 dentro il 60% del
##      mostro), entro una tolleranza; con delle carte di un numero preciso di
##      prova (fatte qui) queste escono nella quota del potenziamento;
##    - il potenziamento va a una mossa che il mostro ha, con un tipo che la
##      mossa può prendere, e lo dice (passo M9; il resto in test_upgrades);
##    - la carta "mossa nuova": solo mosse della lista del mostro (gruppo
##      d'inizio non scelto e lista a livello, anche di livello più alto), mai
##      quelle da obiettivo (Downpour della medusa), mai una che ha già o una
##      firma; tutte quelle possibili escono; un mostro senza mosse possibili
##      non la riceve; dice elemento e cosa fa;
##    - niente doppioni, mostri giusti, +1 livello ed esperienza aiutano chi è
##      indietro, tutte le statistiche, la rimescolata non ripropone.
## 2. Carte scelte davvero (level-up col tasto L, scelta come la schermata):
##    +1 livello, esperienza, statistica, potenziamento (vero e di prova) e mossa
##    nuova con un posto libero (imparata subito, in fondo, senza proposta);
##    dopo ogni scelta tutti i numeri in campo tornano.
## 3. Le 6 statistiche: una carta per statistica a ogni mostro, i numeri della
##    squadra e, sulla talpa, gli attacchi base e la velocità misurati.
## 4. La carta "mossa nuova" coi posti pieni (solo carte "mossa nuova" in
##    questa parte): la proposta si apre già sulla pagina Sostituisci, il
##    gioco resta fermo, una firma non si sceglie, Esc torna alla proposta
##    (Impara spento), si sceglie chi lascia il posto (nello stesso posto);
##    poi un'altra carta rifiutata: le mosse non cambiano e la carta "mossa
##    nuova" la ripropone.
## Durante la prova i level-up che arrivano da soli si scelgono da soli e le
## mosse a livello proposte alle pause si rifiutano (tranne nella parte 4).
## Alla fine: "Carte: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola. Pose (niente controlli dopo, la
## scena resta ferma lì): --pose=1 le carte con una "mossa nuova"; --pose=2 la
## scelta di chi lascia il posto, aperta da una carta.

## Per scegliere e rimescolare come farebbe la schermata delle carte.
signal card_picked(index: int)
signal reroll_requested
## Le carte statistica della parte 3, mandate direttamente alla squadra.
signal card_applied(card: CardData)
## Il domatore non deve morire: qui contano le carte.
signal heal_requested(fraction: float)

enum Phase { IDLE, MEASURE_BEFORE, MEASURE_AFTER }

## Offerte simulate nella parte 1.
const SIMULATED_OFFERS: int = 4000
## Scarto ammesso fra frequenza misurata e quota (in quota del totale).
const SHARE_TOLERANCE: float = 0.03
## Quante volte provare ogni genere nella parte 2 (la mossa nuova: una per
## mostro al massimo, finché ha un posto libero), e quante scelte al massimo.
const PICKS_PER_KIND: int = 3
const NEW_MOVE_PICKS: int = 2
const MAX_PICKS: int = 60
## Secondi di gioco di misura prima e dopo le carte statistica della parte 3.
## La misura continua (fino a MEASURE_MAX_SECONDS) finché non ha almeno
## MIN_GAPS pause fra attacchi e MIN_MOVING_FRAMES frame in movimento: la talpa
## a volte resta ferma a lungo sul lato con più nemici.
const MEASURE_SECONDS: float = 15.0
const MEASURE_MAX_SECONDS: float = 60.0
const MIN_GAPS: int = 3
const MIN_MOVING_FRAMES: int = 20
## Scarto relativo ammesso sui numeri, e sulla velocità misurata.
const NUMBER_TOLERANCE: float = 0.0005
const SPEED_TOLERANCE: float = 0.03
## Sotto questa velocità il mostro è fermo (non si misura).
const STILL_SPEED: float = 0.5
## Lo slot della talpa nella squadra di prova (Scintillo, Gocciolo, Ciottolo).
const MEASURED_SLOT: int = 2
## Lo slot della medusa: ha Downpour fra le mosse da obiettivo.
const JELLY_SLOT: int = 1
## Secondi veri di attesa massima per un evento, e per lasciar passare il
## ritardo delle schermate (ACCEPT_DELAY).
const WAIT_LIMIT: float = 10.0
const SETTLE: float = 0.45
## Le carte dei mostri provate nella parte 2.
const MONSTER_KINDS: Array[CardData.Kind] = [CardData.Kind.UPGRADE, CardData.Kind.TECHNIQUE, CardData.Kind.STAT, CardData.Kind.LEVEL, CardData.Kind.EXPERIENCE, CardData.Kind.NEW_MOVE]
const KIND_NAMES: PackedStringArray = ["numero di prova", "reazione", "domatore", "+1 livello", "esperienza", "statistica", "mossa nuova", "potenziamento", "gemma"]
## I numeri delle tecniche che le statistiche cambiano (e la prova confronta).
const NUMBERS: PackedStringArray = ["damage", "damage_per_second", "burn_damage_per_second", "cooldown", "radius", "width", "angle_degrees", "attack_range", "chain_range", "dash_speed"]

@export var progression: ProgressionSystem
@export var monster_levels: MonsterLevels
## Quante statistiche ha un mostro (9 dalla vita dei mostri, 2026-12-19).
const STAT_COUNT: int = 9
@export var stats_config: MonsterStatsConfig
## La carta statistica da cui fare le copie della parte 3.
@export var stat_card: CardData

@onready var _squad: Squad = get_node("../Squad")
@onready var _moves: MovesSystem = get_node("../MovesSystem")
@onready var _screen: LearnMoveScreen = get_node("../LearnMoveScreen")
@onready var _time: TimeSystem = get_node("../TimeSystem")

var _phase: Phase = Phase.IDLE
var _clock: float = 0.0  # secondi di gioco
var _sim_speed: float = 1.0
var _longest_frame: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _finished: bool = false

# La squadra e quello che si sa di lei dai segnali.
var _monsters: Array[MonsterData] = []
var _live: Array[TechniqueData] = []  # le tecniche in campo della squadra (si aggiornano da sole)
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _ready_owners: Array[MonsterData] = []  # come le ha mandate la squadra (per ripristinare)
# I numeri attesi di ogni mossa in campo senza statistiche: copia del file con
# i potenziamenti applicati. Chiave "slot|file": una mossa sostituita perde
# i suoi potenziamenti, una che torna riparte dal file.
var _tech_base: Dictionary = {}
# I potenziamenti presi da ogni mossa in campo (chiave "slot|file" ->
# {tipo: volte}), contati dalla prova.
var _upgrade_counts: Dictionary = {}
var _base_damages: PackedFloat32Array = PackedFloat32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _levels: PackedInt32Array = PackedInt32Array()
var _xp: PackedFloat32Array = PackedFloat32Array()
var _needed: PackedFloat32Array = PackedFloat32Array()
var _card_growth: PackedFloat32Array = PackedFloat32Array()  # mostro * STAT_COUNT + statistica

# Le carte proposte e cosa è successo.
var _pending_offer: Array[CardData] = []
var _pending_targets: PackedStringArray = PackedStringArray()
var _auto_pick: bool = false  # i level-up che arrivano da soli si scelgono da soli
var _auto_refuse: bool = true  # le mosse a livello proposte alle pause si rifiutano
var _learning_opens: int = 0
var _refusals: int = 0
var _learned: Array = []  # [slot, mossa, tolta]
var _refused: Array = []  # [slot, mossa]
# Parte 2.
var _picks: int = 0
var _tested: Dictionary = {}  # genere -> volte provato
var _stats_seen: Dictionary = {}
# Parte 3: pause fra attacchi base (misurata - attesa) e rapporti di velocità.
var _last_attack_time: float = -1.0
var _expected_gap: float = 0.0
var _gap_slack: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _speed_ratio: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _last_positions: PackedVector2Array = PackedVector2Array()
var _measure_start: float = 0.0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_moves.learning_changed.connect(func(active: bool) -> void:
		if active:
			_learning_opens += 1)
	_moves.move_learned.connect(func(monster: int, move: TechniqueData, replaced: TechniqueData) -> void: _learned.append([monster, move, replaced]))
	_moves.move_refused.connect(func(monster: int, move: TechniqueData) -> void: _refused.append([monster, move]))
	_screen.choice_refused.connect(func() -> void: _refusals += 1)
	_run.call_deferred()


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	if _phase != Phase.IDLE:
		_longest_frame = maxf(_longest_frame, sim_delta)
	if _finished:
		return
	# Le mosse a livello proposte alle pause: rifiutate (si prova altro).
	if _auto_refuse and _moves.is_open():
		_moves.on_refuse_chosen()
	if _auto_pick and not _pending_offer.is_empty() and not _moves.is_open():
		_pick_quiet()


func _run() -> void:
	print("Carte: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	await _until(func() -> bool: return _clock > 0.5 and not _levels.is_empty() and not _names.is_empty() and _monsters.size() == 3, 20.0)
	# I mostri a livelli diversi: Scintillo 1, Gocciolo 5, Ciottolo 9.
	monster_levels.add_levels(1, 4)
	monster_levels.add_levels(2, 8)
	_check("squadra", "livelli di partenza 1, 5, 9", _levels[0] == 1 and _levels[1] == 5 and _levels[2] == 9, str(_levels))
	_test_no_technique_cards()
	_simulate_real_data()
	_test_no_candidates()
	if _pose == 1:
		await _show_new_move_card()
		return
	if _pose == 2:
		await _test_full_slots()
		return
	_add_upgrade_cards()
	_simulate_upgrades()
	await _test_picks()
	await _test_all_stats()
	await _test_full_slots()
	_finish()


# --- Segnali ------------------------------------------------------------------

## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_live = techniques
	_owner_slots = owner_slots
	_ready_owners = owners.duplicate()
	var first: bool = _monsters.is_empty()
	_monsters.clear()
	var keep: Dictionary = {}
	var counts: Dictionary = {}
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while _monsters.size() <= slot:
			_monsters.append(null)
		_monsters[slot] = owners[k]
		var key: String = _key_of(k)
		keep[key] = _tech_base[key] if _tech_base.has(key) else techniques[k].source_file().duplicate() as TechniqueData
		counts[key] = _upgrade_counts.get(key, {})
	_tech_base = keep
	_upgrade_counts = counts
	if first:
		_card_growth.resize(_monsters.size() * MonsterData.STAT_NAMES.size())
		_card_growth.fill(0.0)


## Da collegare al segnale base_damages_changed della squadra.
func on_base_damages_changed(damages: PackedFloat32Array) -> void:
	_base_damages = damages


## Da collegare al segnale monster_names_changed della squadra.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_sprites_changed della squadra.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, xp: float, needed: float) -> void:
	if _levels.size() <= monster:
		_levels.resize(monster + 1)
		_xp.resize(monster + 1)
		_needed.resize(monster + 1)
	_levels[monster] = level
	_xp[monster] = xp
	_needed[monster] = needed


## Da collegare al segnale hp_changed del domatore: sotto metà vita lo cura.
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		heal_requested.emit(1.0)


## Da collegare al segnale run_ended del sistema Run: la prova non deve finire prima.
func on_run_ended(survived: bool, elapsed: float) -> void:
	if not _finished:
		_check("partita", "la run non finisce durante la prova", false, "%s a %.0f s" % ["vinta" if survived else "persa", elapsed])


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale cards_offered della progressione: la scelta si fa
## dopo (la progressione sta ancora annunciando).
func on_cards_offered(_level: int, cards: Array[CardData], targets: PackedStringArray, _rerolls_left: int) -> void:
	_pending_offer = cards.duplicate()
	_pending_targets = targets.duplicate()


## Da collegare al segnale card_applied della progressione: la prova tiene il
## suo conto dei potenziamenti e delle statistiche, per sapere i numeri attesi.
func on_card_applied(card: CardData) -> void:
	_track_card(card)


## Da collegare al segnale base_area_attack_fired della squadra: le pause fra
## due attacchi base della talpa, confrontate con quella attesa.
func on_base_area_attack_fired(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
	if attack.source != MEASURED_SLOT or _phase == Phase.IDLE:
		return
	var window: int = 0 if _phase == Phase.MEASURE_BEFORE else 1
	if _last_attack_time >= 0.0:
		_gap_slack[window].append(_clock - _last_attack_time - _expected_gap)
	_last_attack_time = _clock
	_expected_gap = _monsters[MEASURED_SLOT].base_attack_interval / _mult(MEASURED_SLOT, MonsterData.Stat.ATTACK_SPEED)


## Da collegare al segnale monster_positions_changed della squadra: la
## velocità della talpa, confrontata con quella attesa.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	var sim_delta: float = get_process_delta_time() * _sim_speed
	if _phase != Phase.IDLE and _last_positions.size() == positions.size() and sim_delta > 0.0:
		var speed: float = positions[MEASURED_SLOT].distance_to(_last_positions[MEASURED_SLOT]) / sim_delta
		if speed > STILL_SPEED:
			var expected: float = _monsters[MEASURED_SLOT].move_speed * _mult(MEASURED_SLOT, MonsterData.Stat.MOVE_SPEED)
			_speed_ratio[0 if _phase == Phase.MEASURE_BEFORE else 1].append(speed / expected)
	_last_positions = positions.duplicate()


# --- 1. Offerte simulate -----------------------------------------------------------

func _test_no_technique_cards() -> void:
	var group: String = "niente carte di tecnica"
	var in_config: PackedStringArray = PackedStringArray()
	for card: CardData in progression.config.cards:
		if card.kind == CardData.Kind.TECHNIQUE:
			in_config.append(card.display_name)
	_check(group, "nessuna fra le carte del level-up (%d carte)" % progression.config.cards.size(), in_config.is_empty(), ", ".join(in_config))
	var in_files: PackedStringArray = PackedStringArray()
	var new_move_files: int = 0
	var upgrade_files: int = 0
	for file: String in DirAccess.get_files_at("res://data/cards"):
		if not file.ends_with(".tres"):
			continue
		var card: CardData = load("res://data/cards/" + file) as CardData
		if card != null and card.kind == CardData.Kind.TECHNIQUE:
			in_files.append(file)
		if card != null and card.kind == CardData.Kind.NEW_MOVE:
			new_move_files += 1
			_check(group, "la carta \"mossa nuova\" (%s) è fra le carte del level-up" % file, progression.config.cards.has(card), "")
		if card != null and card.kind == CardData.Kind.UPGRADE:
			upgrade_files += 1
			_check(group, "la carta di potenziamento (%s) è fra le carte del level-up, senza mossa né tipo (li sceglie la progressione)" % file, progression.config.cards.has(card) and card.technique == null and card.upgrade == &"", "")
	_check(group, "nessun file di carta di tecnica in data/cards", in_files.is_empty(), ", ".join(in_files))
	_check(group, "una sola carta \"mossa nuova\" (il mostro e la mossa li sceglie la progressione)", new_move_files == 1, "%d" % new_move_files)
	_check(group, "una sola carta di potenziamento (passo M9)", upgrade_files == 1, "%d" % upgrade_files)
	_check(group, "via il limite di carte per mostro", not ("max_cards_per_monster" in progression.config), "")
	var config: ProgressionConfig = progression.config
	var quotas: PackedFloat32Array = [config.monster_new_move_share, config.monster_upgrade_share, config.monster_stat_share, config.monster_level_share, config.monster_xp_share]
	_check("quote", "dentro il 60%% del mostro: mossa nuova 15, potenziamento 30, statistica 25, +1 livello 15, esperienza 15 (%s)" % str(quotas), is_equal_approx(config.monster_share, 0.6) and is_equal_approx(quotas[0], 0.15) and is_equal_approx(quotas[1], 0.3) and is_equal_approx(quotas[2], 0.25) and is_equal_approx(quotas[3], 0.15) and is_equal_approx(quotas[4], 0.15), "")


# Le offerte con le carte vere: quote, mossa nuova, mostri, doppioni.
func _simulate_real_data() -> void:
	var group: String = "offerte"
	var result: Dictionary = _simulate(SIMULATED_OFFERS)
	var counts: PackedInt32Array = result.counts
	var total: int = result.total
	print("Carte: %d offerte simulate (%d carte)." % [SIMULATED_OFFERS, total])
	_check(group, "ogni offerta ha 3 carte", result.bad_size == 0, "%d senza" % result.bad_size)
	_check(group, "niente doppioni nella stessa offerta", result.duplicates == 0, "%d" % result.duplicates)
	_check(group, "carte di un mostro col mostro giusto, le altre senza", result.outsiders == 0, "%d" % result.outsiders)
	_check(group, "nessuna carta di un numero preciso (TECHNIQUE: solo prove)", counts[CardData.Kind.TECHNIQUE] == 0, "%d" % counts[CardData.Kind.TECHNIQUE])
	_check(group, "escono carte di potenziamento (%d)" % counts[CardData.Kind.UPGRADE], counts[CardData.Kind.UPGRADE] > 0, "")
	_check(group, "il potenziamento: a una mossa che il mostro ha, con un tipo che la mossa può prendere, e lo dice", result.bad_upgrades.is_empty(), ", ".join(result.bad_upgrades))
	_check_shares(group, counts, total)
	for which: int in 2:
		var helped: PackedInt32Array = result.helped[which]
		var what: String = ["+1 livello", "esperienza"][which]
		_check(group, "%s aiuta di più chi è indietro (livelli 1, 5, 9: %d, %d, %d)" % [what, helped[0], helped[1], helped[2]], helped[0] > helped[1] and helped[1] > helped[2], "")
	var stats: PackedInt32Array = result.stats
	var all_stats: bool = true
	for n: int in stats:
		all_stats = all_stats and n > 0
	_check(group, "escono tutte e %d le statistiche, Vita e difese comprese (%s)" % [STAT_COUNT, str(stats)], all_stats, "")
	# La mossa nuova.
	var new_group: String = "mossa nuova"
	_check(new_group, "dice a chi va e che è una mossa nuova, l'elemento e cosa fa", result.bad_text.is_empty(), ", ".join(result.bad_text))
	for slot: int in _monsters.size():
		var allowed: Array[TechniqueData] = _allowed_new_moves(slot)
		var seen: Array[TechniqueData] = []
		seen.assign(result.new_moves[slot])
		var wrong: PackedStringArray = PackedStringArray()
		for move: TechniqueData in seen:
			if not allowed.has(move):
				wrong.append(move.display_name)
		var missing: PackedStringArray = PackedStringArray()
		for move: TechniqueData in allowed:
			if not seen.has(move):
				missing.append(move.display_name)
		var who: String = _names[slot]
		_check(new_group, "%s: solo dalla sua lista, senza le mosse che ha né le firme (%s)" % [who, _names_of(seen)], wrong.is_empty() and not seen.is_empty(), "fuori lista: %s" % ", ".join(wrong))
		_check(new_group, "%s: escono tutte quelle possibili (%s)" % [who, _names_of(allowed)], missing.is_empty(), "mai uscite: %s" % ", ".join(missing))
		var goals: PackedStringArray = PackedStringArray()
		for entry: MoveEntry in _monsters[slot].goal_moves:
			if entry != null and entry.move != null and seen.has(entry.move):
				goals.append(entry.move.display_name)
		_check(new_group, "%s: mai le mosse da obiettivo" % who, goals.is_empty(), ", ".join(goals))
		var higher: PackedStringArray = PackedStringArray()
		for entry: MoveEntry in _monsters[slot].level_move_entries():
			if entry.level > _levels[slot] and seen.has(entry.move):
				higher.append("%s (Liv. %d)" % [entry.move.display_name, entry.level])
		if not higher.is_empty():
			print("  %s (Liv. %d) può avere anche mosse di livello più alto: %s" % [who, _levels[slot], ", ".join(higher)])
	# La medusa ha Downpour da obiettivo, con il suo file: non deve uscire.
	var downpour: TechniqueData = null
	for entry: MoveEntry in _monsters[JELLY_SLOT].goal_moves:
		if entry != null and entry.move != null and entry.move.display_name == "Downpour":
			downpour = entry.move
	_check(new_group, "%s ha Downpour fra le mosse da obiettivo (col file) e non esce mai" % _names[JELLY_SLOT], downpour != null and not (result.new_moves[JELLY_SLOT] as Array).has(downpour), "")
	var higher_ferret: bool = false
	for entry: MoveEntry in _monsters[0].level_move_entries():
		if entry.level > _levels[0] and (result.new_moves[0] as Array).has(entry.move):
			higher_ferret = true
	_check(new_group, "%s al Liv. 1 riceve anche mosse a livello più alto (Tail Sweep, Chomp)" % _names[0], higher_ferret, "")
	# Rimescolata: le carte buttate non tornano (ce ne sono abbastanza altre).
	var returned: int = 0
	for n: int in 300:
		var thrown: Array[CardData] = progression._draw([])
		for card: CardData in progression._draw(thrown):
			for old: CardData in thrown:
				if old.source() == card.source() and old.monster == card.monster:
					returned += 1
	_check(group, "la rimescolata non ripropone le carte buttate (300 rimescolate)", returned == 0, "%d riproposte" % returned)


# Un mostro senza mosse possibili non riceve la carta "mossa nuova": la
# progressione crede che la medusa abbia già tutta la sua lista (poi torna come prima).
func _test_no_candidates() -> void:
	var group: String = "mossa nuova"
	var techniques: Array[TechniqueData] = []
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	for k: int in _live.size():
		techniques.append(_live[k])
		owners.append(_ready_owners[k])
		slots.append(_owner_slots[k])
	for move: TechniqueData in _allowed_new_moves(JELLY_SLOT):
		techniques.append(move)
		owners.append(_monsters[JELLY_SLOT])
		slots.append(JELLY_SLOT)
	progression.on_techniques_ready(techniques, owners, slots)
	var empty: bool = progression.new_moves_of(JELLY_SLOT).is_empty()
	var cards: int = 0
	var others: int = 0
	for n: int in 1000:
		for card: CardData in progression._draw([]):
			if card.kind == CardData.Kind.NEW_MOVE:
				if card.monster == JELLY_SLOT:
					cards += 1
				else:
					others += 1
	_check(group, "con tutta la lista già sua, %s non riceve mai la carta (gli altri sì: %d)" % [_names[JELLY_SLOT], others], empty and cards == 0 and others > 0, "%d carte" % cards)
	var real: Array[TechniqueData] = []
	real.assign(_live)
	progression.on_techniques_ready(real, _ready_owners.duplicate(), _owner_slots.duplicate())
	_check(group, "tornato come prima: %s ha di nuovo mosse possibili" % _names[JELLY_SLOT], not progression.new_moves_of(JELLY_SLOT).is_empty(), "")


# Le carte di potenziamento di prova (la strada dei potenziamenti di M9): una
# per ogni mossa che la squadra ha adesso, ricarica -10%.
func _add_upgrade_cards() -> void:
	var config: ProgressionConfig = progression.config.duplicate() as ProgressionConfig
	var cards: Array[CardData] = config.cards.duplicate()
	for k: int in _live.size():
		var move: TechniqueData = _live[k].source_file()
		var already: bool = false
		for card: CardData in cards:
			already = already or (card.kind == CardData.Kind.TECHNIQUE and card.technique == move)
		if not already and move.cooldown > 0.0:
			cards.append(CardData.technique_card(move, &"cooldown", 0.9, 0.0, "Prova: %s più rapida" % move.display_name))
	config.cards = cards
	progression.config = config


func _simulate_upgrades() -> void:
	var group: String = "offerte con potenziamenti di prova"
	var result: Dictionary = _simulate(SIMULATED_OFFERS)
	_check(group, "carte con il mostro giusto (il potenziamento a chi ha la mossa)", result.outsiders == 0 and result.duplicates == 0, "%d, %d" % [result.outsiders, result.duplicates])
	_check_shares(group, result.counts, result.total)


# Chiede count offerte alla progressione e le conta.
func _simulate(count: int) -> Dictionary:
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(CardData.Kind.size())
	counts.fill(0)
	var helped: Array[PackedInt32Array] = [PackedInt32Array([0, 0, 0]), PackedInt32Array([0, 0, 0])]
	var stats: PackedInt32Array = PackedInt32Array()
	stats.resize(STAT_COUNT)
	stats.fill(0)
	var new_moves: Array = [[], [], []]
	var bad_text: PackedStringArray = PackedStringArray()
	var bad_upgrades: PackedStringArray = PackedStringArray()
	var total: int = 0
	var bad_size: int = 0
	var duplicates: int = 0
	var outsiders: int = 0
	for n: int in count:
		var offer: Array[CardData] = progression._draw([])
		if offer.size() != 3:
			bad_size += 1
		for k: int in offer.size():
			var card: CardData = offer[k]
			total += 1
			counts[card.kind] += 1
			for m: int in k:
				if offer[m].source() == card.source() and offer[m].monster == card.monster:
					duplicates += 1
			if card.is_monster_card() and not _is_right_monster(card):
				outsiders += 1
			if not card.is_monster_card() and card.monster != -1:
				outsiders += 1
			match card.kind:
				CardData.Kind.LEVEL:
					helped[0][card.monster] += 1
				CardData.Kind.EXPERIENCE:
					helped[1][card.monster] += 1
				CardData.Kind.STAT:
					stats[card.stat] += 1
				CardData.Kind.NEW_MOVE:
					if card.monster >= 0 and card.monster < 3 and card.technique != null:
						if not (new_moves[card.monster] as Array).has(card.technique):
							(new_moves[card.monster] as Array).append(card.technique)
						if bad_text.size() < 5 and not _new_move_text_ok(card):
							bad_text.append("%s: \"%s\" / \"%s\"" % [card.log_name(), progression._target_text(card), card.description])
				CardData.Kind.UPGRADE:
					if bad_upgrades.size() < 5 and not _upgrade_ok(card):
						bad_upgrades.append("%s: \"%s\" / \"%s\"" % [card.log_name(), progression._target_text(card), card.description])
	return {counts = counts, total = total, helped = helped, stats = stats, new_moves = new_moves, bad_text = bad_text, bad_upgrades = bad_upgrades, bad_size = bad_size, duplicates = duplicates, outsiders = outsiders}


# Le quote dei generi: quelle dei dati, divise fra i generi che hanno carte
# possibili. Le carte di un numero preciso (prove) contano nel potenziamento.
func _check_shares(group: String, kind_counts: PackedInt32Array, total: int) -> void:
	var shares: PackedFloat32Array = progression._kind_shares()
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(CardData.Kind.size())
	counts.fill(0)
	for kind: int in CardData.Kind.size():
		counts[progression._pool_of(kind as CardData.Kind)] += kind_counts[kind]
	var present: Dictionary = {}
	# Quante carte possibili ha ogni genere: un genere con poche carte (per
	# esempio una sola carta di reazione per la squadra) si esaurisce dentro
	# la stessa offerta, e allora esce meno della sua quota (passo M32).
	var sizes: PackedInt32Array = PackedInt32Array()
	sizes.resize(CardData.Kind.size())
	sizes.fill(0)
	for entry: Dictionary in progression._candidates():
		var pool: int = progression._pool_of((entry.card as CardData).kind)
		present[pool] = true
		sizes[pool] += 1
	var offered: int = progression.config.cards_offered
	var expected_counts: PackedFloat32Array = _expected_counts(sizes, shares, offered)
	for kind: int in CardData.Kind.size():
		if kind == CardData.Kind.TECHNIQUE:
			continue
		var expected: float = expected_counts[kind] / offered if present.has(kind) else 0.0
		var measured: float = float(counts[kind]) / total
		_check(group, "%s: quota %.3f, uscita %.3f%s" % [KIND_NAMES[kind], expected, measured, "" if present.has(kind) else " (nessuna carta possibile)"], absf(measured - expected) <= SHARE_TOLERANCE, "")


# Quante carte di ogni genere ci si aspetta in un'offerta di draws carte,
# sorteggiate come fa la progressione (_draw): a ogni carta un genere secondo
# le quote fra quelli che hanno ancora carte, e quella carta non si ripete.
# sizes: quante carte possibili ha ogni genere.
func _expected_counts(sizes: PackedInt32Array, shares: PackedFloat32Array, draws: int) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(sizes.size())
	result.fill(0.0)
	if draws <= 0:
		return result
	var total: float = 0.0
	for kind: int in sizes.size():
		if sizes[kind] > 0 and shares[kind] > 0.0:
			total += shares[kind]
	if total <= 0.0:
		# Quote finite: si riempie con quel che resta, nell'ordine dei generi.
		var left: int = draws
		for kind: int in sizes.size():
			var taken: int = mini(sizes[kind], left)
			result[kind] += taken
			left -= taken
		return result
	for kind: int in sizes.size():
		if sizes[kind] <= 0 or shares[kind] <= 0.0:
			continue
		var chance: float = shares[kind] / total
		var rest: PackedInt32Array = sizes.duplicate()
		rest[kind] -= 1
		var after: PackedFloat32Array = _expected_counts(rest, shares, draws - 1)
		result[kind] += chance
		for other: int in sizes.size():
			result[other] += chance * after[other]
	return result


# La carta "mossa nuova" dice il mostro e "mossa nuova", e sotto l'elemento e
# cosa fa la mossa.
func _new_move_text_ok(card: CardData) -> bool:
	var target: String = progression._target_text(card)
	var stage: int = 0
	var element: TypeData = card.technique.element_in(_monsters[card.monster], stage)
	return target.contains(card.monster_name) and target.contains("mossa nuova") and card.display_name == card.technique.display_name and card.description.contains(TechniqueInfo.describe(card.technique, element)) and (element == null or card.description.contains(element.display_name))


# La carta di potenziamento: una mossa che il mostro ha, un tipo che la mossa
# ha e può ancora prendere, la volta giusta; il titolo dice mossa e tipo, la
# riga del mostro dice "potenziamento", la frase il tipo e le volte.
func _upgrade_ok(card: CardData) -> bool:
	var rules: MoveUpgradesConfig = _squad.config.move_upgrades
	var kind: MoveUpgradeData = rules.kind(card.upgrade)
	if card.technique == null or not _squad.moves_of(card.monster).has(card.technique):
		return false
	var k: int = _live.find(_live_of(card.technique, card.monster))
	var taken: Dictionary = _upgrade_counts.get(_key_of(k), {}) if k != -1 else {}
	var target: String = progression._target_text(card)
	if kind == null:
		# Un'alterazione (passo M10): della mossa, nel gioco, non ancora presa,
		# con posto fra i 3 tipi.
		var alteration: MoveAlterationData = rules.alteration_of(card.technique, card.upgrade)
		return alteration != null and alteration == card.alteration and rules.alterations.is_in_game(alteration, card.technique) and rules.can_take(taken, alteration.id, 1) and card.upgrade_times == 1 \
				and card.display_name == "%s: %s" % [card.technique.display_name, alteration.short_name] and target.contains(card.monster_name) and target.contains("alterazione") \
				and not card.description.is_empty()
	return kind.applies_to(card.technique) and rules.can_take(taken, kind.id, kind.max_times) and card.upgrade_times == int(taken.get(kind.id, 0)) + 1 \
			and card.display_name == "%s: %s" % [card.technique.display_name, kind.card_name] and target.contains(card.monster_name) and target.contains("potenziamento") \
			and card.description.contains(kind.display_name) and card.description.contains("volta %d di %d" % [card.upgrade_times, kind.max_times])


# La carta di un mostro dice uno slot della squadra, col suo nome e sprite di
# adesso; il potenziamento va al mostro che ha la mossa, la mossa nuova a uno
# che non ce l'ha.
func _is_right_monster(card: CardData) -> bool:
	if card.monster < 0 or card.monster >= _monsters.size():
		return false
	if card.monster_name != _names[card.monster] or card.monster_sprite != _sprites[card.monster]:
		return false
	if card.kind == CardData.Kind.TECHNIQUE or card.kind == CardData.Kind.UPGRADE:
		return _squad.moves_of(card.monster).has(card.technique)
	if card.kind == CardData.Kind.NEW_MOVE:
		return card.technique != null and not _squad.moves_of(card.monster).has(card.technique)
	return card.monster_level == _levels[card.monster]


# Le mosse che la carta "mossa nuova" può proporre al mostro dello slot,
# calcolate qui dalla scheda: gruppo d'inizio e lista a livello (con un file),
# meno quelle che ha e le firme.
func _allowed_new_moves(slot: int) -> Array[TechniqueData]:
	var data: MonsterData = _monsters[slot]
	var list: Array[TechniqueData] = []
	var all: Array[TechniqueData] = []
	for entry: MoveEntry in data.start_moves:
		if entry != null and entry.move != null:
			all.append(entry.move)
	for entry: MoveEntry in data.level_moves:
		if entry != null and entry.move != null:
			all.append(entry.move)
	# Le comuni: Assalto e Stuzzica dall'inizio, le altre dal loro livello.
	for entry: MoveEntry in data.common_moves.entries:
		if entry.level <= _levels[slot]:
			all.append(entry.move)
	for move: TechniqueData in all:
		if not list.has(move) and not _squad.moves_of(slot).has(move) and not data.is_signature(move):
			list.append(move)
	return list


# --- 2. Carte scelte davvero -------------------------------------------------------

func _test_picks() -> void:
	print("Carte: parte 2, carte scelte davvero.")
	while not _done_with_picks():
		if _pending_offer.is_empty():
			_press_level_up()
			if not await _until(func() -> bool: return not _pending_offer.is_empty() and not _moves.is_open()):
				_check("scelte", "il tasto L apre le carte", false, "")
				return
		await _until(func() -> bool: return not _moves.is_open())
		_pick_for_test()
		await _frames(2)
	var tried: PackedStringArray = PackedStringArray()
	for kind: CardData.Kind in MONSTER_KINDS:
		tried.append("%s %d" % [KIND_NAMES[kind], _tested.get(kind, 0)])
	print("  %d carte scelte (%s)" % [_picks, ", ".join(tried)])
	for kind: CardData.Kind in MONSTER_KINDS:
		_check("scelte", "scelta almeno una carta %s" % KIND_NAMES[kind], _tested.get(kind, 0) > 0, "")
	# Le mosse a livello rifiutate alle pause (qui tutte) restano fra quelle
	# che la carta "mossa nuova" può proporre (risposta 6 di Davide).
	var refused: PackedStringArray = PackedStringArray()
	var lost: PackedStringArray = PackedStringArray()
	for entry: Array in _refused:
		var move: TechniqueData = entry[1]
		if _squad.moves_of(entry[0]).has(move):
			continue
		refused.append("%s (%s)" % [move.display_name, _names[entry[0]]])
		if not progression.new_moves_of(entry[0]).has(move):
			lost.append(move.display_name)
	_check("scelte", "le mosse a livello rifiutate alle pause si possono riproporre con la carta (%s)" % ", ".join(refused), not refused.is_empty() and lost.is_empty(), "non più: %s" % ", ".join(lost))
	# Finite le scelte, le carte che restano si scelgono da sole.
	_auto_pick = true


func _done_with_picks() -> bool:
	if _picks >= MAX_PICKS:
		return true
	for kind: CardData.Kind in MONSTER_KINDS:
		if _tested.get(kind, 0) < (NEW_MOVE_PICKS if kind == CardData.Kind.NEW_MOVE else PICKS_PER_KIND):
			return false
	return true


func _pick_for_test() -> void:
	var offer: Array[CardData] = _pending_offer
	_pending_offer = []
	# Prima il genere provato meno volte (fra quelli dei mostri). La mossa
	# nuova qui solo con un posto libero (coi posti pieni: parte 4).
	var index: int = 0
	var best: int = 1000
	for k: int in offer.size():
		var card: CardData = offer[k]
		if not card.is_monster_card() or (card.kind == CardData.Kind.NEW_MOVE and (_free_slots(card.monster) <= 0 or _tested.get(card.kind, 0) >= NEW_MOVE_PICKS)):
			continue
		if _tested.get(card.kind, 0) < best:
			best = _tested.get(card.kind, 0)
			index = k
	var chosen: CardData = offer[index]
	if chosen.kind == CardData.Kind.NEW_MOVE and _free_slots(chosen.monster) <= 0:
		# Solo mosse nuove coi posti pieni: si sceglie la prima carta che non lo è.
		for k: int in offer.size():
			if offer[k].kind != CardData.Kind.NEW_MOVE or _free_slots(offer[k].monster) > 0:
				index = k
				break
		chosen = offer[index]
	var before: Dictionary = _snapshot()
	if chosen.kind == CardData.Kind.TECHNIQUE:
		var live: TechniqueData = _live_of(chosen.technique, chosen.monster)
		before.technique_value = float(live.get(chosen.property)) if live != null else 0.0
	elif chosen.kind == CardData.Kind.UPGRADE and chosen.alteration != null:
		var altered: TechniqueData = _live_of(chosen.technique, chosen.monster)
		before.altered_values = {}
		for property: String in chosen.alteration.properties():
			before.altered_values[property] = altered.get(property) if altered != null else null
	elif chosen.kind == CardData.Kind.UPGRADE:
		var live_move: TechniqueData = _live_of(chosen.technique, chosen.monster)
		var property: String = _upgrade_property(chosen)
		before.technique_value = float(live_move.get(property)) if live_move != null else 0.0
		var k: int = _live.find(live_move)
		before.upgrade_times = int((_upgrade_counts.get(_key_of(k), {}) as Dictionary).get(chosen.upgrade, 0)) if k != -1 else 0
	var opens_before: int = _learning_opens
	_picks += 1
	card_picked.emit(index)
	var after: Dictionary = _snapshot()
	_tested[chosen.kind] = _tested.get(chosen.kind, 0) + 1
	_check_pick(chosen, before, after, opens_before)
	_check_consistency("dopo la carta %s" % chosen.log_name())


# Una carta che non cambia niente dei mostri, se c'è (domatore, reazione), o la prima.
func _pick_quiet() -> void:
	var index: int = 0
	for k: int in _pending_offer.size():
		if not _pending_offer[k].is_monster_card():
			index = k
			break
	_pending_offer = []
	card_picked.emit(index)


func _check_pick(card: CardData, before: Dictionary, after: Dictionary, opens_before: int) -> void:
	var slot: int = card.monster
	var group: String = "scelte"
	match card.kind:
		CardData.Kind.LEVEL:
			var ok: bool = after.levels[slot] == before.levels[slot] + card.levels
			for other: int in _levels.size():
				if other != slot and after.levels[other] != before.levels[other]:
					ok = false
			_check(group, "%s: livello %d → %d, gli altri uguali" % [card.log_name(), before.levels[slot], after.levels[slot]], ok, "%s → %s" % [str(before.levels), str(after.levels)])
		CardData.Kind.EXPERIENCE:
			var amount: float = before.needed[slot] * card.level_fraction
			var expected_xp: float = before.xp[slot] + amount
			var expected_level: int = before.levels[slot]
			if expected_xp >= before.needed[slot]:
				expected_xp -= before.needed[slot]
				expected_level += 1
			_check(group, "%s: +%.1f esperienza (liv. %d esp. %.1f → liv. %d esp. %.1f)" % [card.log_name(), amount, before.levels[slot], before.xp[slot], after.levels[slot], after.xp[slot]], after.levels[slot] == expected_level and absf(after.xp[slot] - expected_xp) < 0.01, "attesi liv. %d esp. %.1f" % [expected_level, expected_xp])
		CardData.Kind.STAT:
			_stats_seen[card.stat] = true
			_check_stat_change(card.monster, card.stat, before, after, card.log_name())
		CardData.Kind.TECHNIQUE:
			var live: TechniqueData = _live_of(card.technique, slot)
			var new_value: float = float(live.get(card.property)) if live != null else 0.0
			var old_value: float = before.technique_value
			var ok: bool = is_equal_approx(new_value, old_value * card.multiplier) if card.add == 0.0 else is_equal_approx(new_value, old_value + card.add)
			_check(group, "%s: %s %.2f → %.2f, solo sulla sua mossa" % [card.log_name(), card.property, old_value, new_value], live != null and ok, "")
		CardData.Kind.UPGRADE when card.alteration != null:
			# Un'alterazione: presa una volta; Scambio e Stato più forte cambiano
			# subito i loro numeri (come dice la prova test_alterations), la
			# Raffica no (vale solo al lancio).
			var altered: TechniqueData = _live_of(card.technique, slot)
			var k_alt: int = _live.find(altered)
			var taken_now: Dictionary = (_squad.upgrades_of(slot)[_squad.moves_of(slot).find(card.technique)] as Dictionary) if altered != null else {}
			var changed: bool = false
			for property: String in card.alteration.properties():
				changed = changed or altered.get(property) != (before.altered_values as Dictionary).get(property)
			_check(group, "%s: l'alterazione è presa una volta (%s)" % [card.log_name(), "cambia i suoi numeri" if card.alteration.is_permanent() else "vale solo nella raffica"], altered != null and k_alt != -1 and int(taken_now.get(card.alteration.id, 0)) == 1 and changed == card.alteration.is_permanent(), str(taken_now))
		CardData.Kind.UPGRADE:
			var live_move: TechniqueData = _live_of(card.technique, slot)
			var kind: MoveUpgradeData = _squad.config.move_upgrades.kind(card.upgrade)
			var property: String = _upgrade_property(card)
			var new_value: float = float(live_move.get(property)) if live_move != null else 0.0
			var times: int = before.upgrade_times
			var expected: float = before.technique_value * kind.factor(times + 1) / kind.factor(times)
			_check(group, "%s: %s %.3f → %.3f (%s, volta %d)" % [card.log_name(), property, before.technique_value, new_value, kind.percent_text(times + 1), times + 1], live_move != null and absf(new_value - expected) <= absf(expected) * NUMBER_TOLERANCE and card.upgrade_times == times + 1, "attesa %.3f" % expected)
		CardData.Kind.NEW_MOVE:
			var moves_before: Array = before.moves[slot]
			var moves_after: Array[TechniqueData] = _squad.moves_of(slot)
			var expected: Array = moves_before.duplicate()
			expected.append(card.technique)
			var others_same: bool = true
			for other: int in _monsters.size():
				if other != slot and not _same(before.moves[other], _squad.moves_of(other)):
					others_same = false
			_check(group, "%s con un posto libero: imparata subito, in fondo (%s)" % [card.log_name(), _names_of(moves_after)], _same(moves_after, expected) and others_same, "prima %s" % _names_of(moves_before))
			_check(group, "%s: nessuna proposta da decidere, la squadra la conosce" % card.log_name(), _learning_opens == opens_before and not _moves.is_open() and _live_of(card.technique, slot) != null, "")
		_:
			print("  scelta %s (reazione o domatore)" % card.log_name())


# Una carta statistica: cambiano solo i numeri di quella statistica e di quel
# mostro, del rapporto atteso (crescita di livello e carte si sommano).
func _check_stat_change(slot: int, stat: MonsterData.Stat, before: Dictionary, after: Dictionary, what: String) -> void:
	var changed: PackedStringArray = PackedStringArray()
	for key: String in (before.numbers as Dictionary).keys():
		var a: float = before.numbers[key]
		var b: float = after.numbers.get(key, a)
		if absf(b - a) > absf(a) * NUMBER_TOLERANCE:
			changed.append(key)
	var expected: PackedStringArray = _numbers_of(slot, stat, before.numbers)
	changed.sort()
	expected.sort()
	_check("statistiche", "%s: cambiano solo i %d numeri di %s di %s (molt. %.3f → %.3f)" % [what, expected.size(), MonsterData.STAT_NAMES[stat], _names[slot], before.mult[slot * STAT_COUNT + stat], _mult(slot, stat)], changed == expected, "cambiati %s invece di %s" % [str(changed), str(expected)])


# I numeri della squadra che dipendono dalla statistica stat del mostro slot.
func _numbers_of(slot: int, stat: MonsterData.Stat, numbers: Dictionary) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	var props: PackedStringArray = []
	match stat:
		MonsterData.Stat.POWER:
			props = ["damage", "damage_per_second", "burn_damage_per_second"]
			list.append("base_damage/%d" % slot)
		MonsterData.Stat.COOLDOWN:
			props = ["cooldown"]
		MonsterData.Stat.AREA:
			props = ["radius", "width", "angle_degrees"]
		MonsterData.Stat.REACH:
			props = ["attack_range", "chain_range"]
		MonsterData.Stat.MOVE_SPEED:
			props = ["dash_speed"]
	for k: int in _live.size():
		if _owner_slots[k] != slot:
			continue
		for prop: String in props:
			var key: String = "%d/%s" % [k, prop]
			if numbers.has(key) and absf(numbers[key]) > 0.0:
				# Un cono già a 360 gradi non si allarga più.
				if prop == "angle_degrees" and numbers[key] >= 360.0:
					continue
				list.append(key)
	return list


func _snapshot() -> Dictionary:
	var numbers: Dictionary = {}
	for k: int in _live.size():
		for prop: String in NUMBERS:
			numbers["%d/%s" % [k, prop]] = float(_live[k].get(prop))
	for i: int in _base_damages.size():
		numbers["base_damage/%d" % i] = _base_damages[i]
	var mult: PackedFloat32Array = PackedFloat32Array()
	for i: int in _monsters.size():
		for stat: int in STAT_COUNT:
			mult.append(_mult(i, stat as MonsterData.Stat))
	var moves: Array = []
	for i: int in _monsters.size():
		moves.append(_squad.moves_of(i))
	return {numbers = numbers, levels = _levels.duplicate(), xp = _xp.duplicate(), needed = _needed.duplicate(), mult = mult, moves = moves}


# La tecnica in campo che viene dal file technique, del mostro slot.
func _live_of(technique: TechniqueData, slot: int) -> TechniqueData:
	for k: int in _live.size():
		if _owner_slots[k] == slot and _live[k].source_file() == technique:
			return _live[k]
	return null


func _key_of(k: int) -> String:
	return "%d|%s" % [_owner_slots[k], _live[k].source_file().resource_path]


func _track_card(card: CardData) -> void:
	match card.kind:
		CardData.Kind.STAT:
			_card_growth[card.monster * STAT_COUNT + card.stat] += card.stat_bonus
		CardData.Kind.TECHNIQUE:
			var live: TechniqueData = _live_of(card.technique, card.monster)
			var k: int = _live.find(live)
			if k != -1:
				var base: TechniqueData = _tech_base[_key_of(k)]
				base.set(card.property, card.apply_to(base.get(card.property)))
		CardData.Kind.UPGRADE when card.alteration != null:
			# L'alterazione: nel conto una volta; i numeri attesi cambiano come lei.
			var altered: TechniqueData = _live_of(card.technique, card.monster)
			var k_alt: int = _live.find(altered)
			if k_alt != -1:
				var key_alt: String = _key_of(k_alt)
				var taken_alt: Dictionary = _upgrade_counts.get(key_alt, {})
				if card.alteration.is_permanent():
					card.alteration.apply_to(_tech_base[key_alt])
				taken_alt[card.alteration.id] = 1
				_upgrade_counts[key_alt] = taken_alt
		CardData.Kind.UPGRADE:
			var live_move: TechniqueData = _live_of(card.technique, card.monster)
			var k: int = _live.find(live_move)
			var kind: MoveUpgradeData = _squad.config.move_upgrades.kind(card.upgrade)
			if k != -1 and kind != null:
				var key: String = _key_of(k)
				var taken: Dictionary = _upgrade_counts.get(key, {})
				var times: int = taken.get(kind.id, 0)
				var base: TechniqueData = _tech_base[key]
				for property: String in kind.properties:
					base.set(property, float(base.get(property)) * kind.factor(times + 1) / kind.factor(times))
				taken[kind.id] = times + 1
				_upgrade_counts[key] = taken


# Il primo numero del tipo della carta di potenziamento che la mossa ha.
func _upgrade_property(card: CardData) -> String:
	var kind: MoveUpgradeData = _squad.config.move_upgrades.kind(card.upgrade)
	for property: String in kind.properties:
		if absf(float(card.technique.get(property))) > 0.0:
			return property
	return kind.properties[0]


# Tutti i numeri in campo tornano con quelli attesi: file + potenziamenti, per
# il moltiplicatore della statistica (scala, livello e carte statistica).
func _check_consistency(when: String) -> void:
	var wrong: PackedStringArray = PackedStringArray()
	for k: int in _live.size():
		var slot: int = _owner_slots[k]
		var tb: TechniqueData = _tech_base.get(_key_of(k), null)
		var live: TechniqueData = _live[k]
		if tb == null:
			wrong.append("%s senza numeri attesi" % live.display_name)
			continue
		var power: float = _mult(slot, MonsterData.Stat.POWER)
		var area: float = _mult(slot, MonsterData.Stat.AREA)
		_close(wrong, live.damage, tb.damage * power, "danno di %s" % live.display_name)
		_close(wrong, live.cooldown, tb.cooldown / _mult(slot, MonsterData.Stat.COOLDOWN), "ricarica di %s" % live.display_name)
		_close(wrong, live.attack_range, tb.attack_range * _mult(slot, MonsterData.Stat.REACH), "gittata di %s" % live.display_name)
		_close(wrong, live.radius, tb.radius * area, "raggio di %s" % live.display_name)
		_close(wrong, live.width, tb.width * area, "larghezza di %s" % live.display_name)
		_close(wrong, live.dash_speed, tb.dash_speed * _mult(slot, MonsterData.Stat.MOVE_SPEED), "velocità dello scatto di %s" % live.display_name)
	for i: int in _base_damages.size():
		_close(wrong, _base_damages[i], _monsters[i].base_damage * _mult(i, MonsterData.Stat.POWER), "danno base di %s" % _names[i])
	_check("numeri", "%s: i numeri in campo tornano (file, potenziamenti, statistiche)" % when, wrong.is_empty(), ", ".join(wrong))


func _close(wrong: PackedStringArray, value: float, expected: float, what: String) -> void:
	if absf(value - expected) > maxf(absf(expected) * NUMBER_TOLERANCE, 0.0001):
		wrong.append("%s %.4f invece di %.4f" % [what, value, expected])


# --- 3. Le 6 statistiche -----------------------------------------------------------

func _test_all_stats() -> void:
	print("Carte: parte 3, misura della talpa prima delle carte statistica (almeno %.0f s)." % MEASURE_SECONDS)
	_phase = Phase.MEASURE_BEFORE
	_measure_start = _clock
	await _until(_window_done, MEASURE_MAX_SECONDS * 4.0)
	print("Carte: una carta per ogni statistica a ogni mostro.")
	for slot: int in _monsters.size():
		for stat: int in 6:
			var card: CardData = stat_card.make_offer(slot, _names[slot], _sprites[slot], _levels[slot])
			card.stat = stat as MonsterData.Stat
			var before: Dictionary = _snapshot()
			_track_card(card)
			card_applied.emit(card)
			_check_stat_change(slot, card.stat, before, _snapshot(), "%s +%d%%" % [MonsterData.STAT_NAMES[stat], roundi(card.stat_bonus * 100.0)])
	_check_consistency("dopo le carte statistica")
	_phase = Phase.MEASURE_AFTER
	_measure_start = _clock
	_last_attack_time = -1.0
	await _until(_window_done, MEASURE_MAX_SECONDS * 4.0)
	_phase = Phase.IDLE
	_check_measures()


func _window_done() -> bool:
	var elapsed: float = _clock - _measure_start
	var window: int = 0 if _phase == Phase.MEASURE_BEFORE else 1
	var enough: bool = _gap_slack[window].size() >= MIN_GAPS and _speed_ratio[window].size() >= MIN_MOVING_FRAMES
	return elapsed >= MEASURE_MAX_SECONDS or (elapsed >= MEASURE_SECONDS and enough)


func _check_measures() -> void:
	var group: String = "misure della talpa"
	for window: int in 2:
		var slack: PackedFloat32Array = _gap_slack[window]
		var ratios: PackedFloat32Array = _speed_ratio[window]
		var when: String = ["prima", "dopo"][window]
		var enough: bool = slack.size() >= MIN_GAPS and ratios.size() >= MIN_MOVING_FRAMES
		_check(group, "%s: abbastanza attacchi base e movimento misurati (%d pause, %d frame)" % [when, slack.size(), ratios.size()], enough, "")
		if not enough:
			continue
		var smallest: float = INF
		for value: float in slack:
			smallest = minf(smallest, value)
		var sorted_ratios: PackedFloat32Array = ratios.duplicate()
		sorted_ratios.sort()
		var median: float = sorted_ratios[sorted_ratios.size() / 2]
		_check(group, "%s: la pausa fra attacchi è quella attesa (la più corta la supera di %.3f s, un frame è %.3f s)" % [when, smallest, _longest_frame], smallest >= -0.001 and smallest <= _longest_frame + 0.001, "")
		_check(group, "%s: velocità misurata / attesa %.3f" % [when, median], absf(median - 1.0) <= SPEED_TOLERANCE, "")


# --- 4. La mossa nuova coi posti pieni ------------------------------------------------

func _test_full_slots() -> void:
	var group: String = "posti pieni"
	await _until(func() -> bool: return not _moves.is_open() and _pending_offer.is_empty() and not progression._choosing and _time.sim_speed > 0.0)
	_auto_pick = false
	_auto_refuse = false
	# Solo carte "mossa nuova", e i nemici non danno più esperienza: qui i
	# level-up li apre la prova.
	var config: ProgressionConfig = progression.config.duplicate() as ProgressionConfig
	config.xp_per_enemy = 0.0
	config.monster_share = 1.0
	config.reaction_share = 0.0
	config.tamer_share = 0.0
	config.monster_new_move_share = 1.0
	config.monster_upgrade_share = 0.0
	config.monster_stat_share = 0.0
	config.monster_level_share = 0.0
	config.monster_xp_share = 0.0
	progression.config = config
	# Il mostro con più mosse possibili.
	var target: int = 0
	for slot: int in _monsters.size():
		if progression.new_moves_of(slot).size() > progression.new_moves_of(target).size():
			target = slot
	var who: String = _names[target]
	var slots: int = _squad.config.move_slots
	# I posti liberi si riempiono con le carte: imparate subito.
	while _free_slots(target) > 0:
		var card: CardData = await _offer_for(target)
		if card == null:
			_check(group, "c'è una carta \"mossa nuova\" per %s" % who, false, "")
			return
		var moves_before: Array[TechniqueData] = _squad.moves_of(target)
		_pick_card(card)
		await _frames(2)
		_check(group, "%s ha un posto libero: %s imparata subito" % [who, card.technique.display_name], _squad.moves_of(target).size() == moves_before.size() + 1 and _squad.moves_of(target).back() == card.technique and not _moves.is_open(), _names_of(_squad.moves_of(target)))
	_check(group, "%s ha i %d posti pieni: %s" % [who, slots, _names_of(_squad.moves_of(target))], _squad.moves_of(target).size() == slots, "")
	# Coi posti pieni la carta esce lo stesso, e lo dice.
	var full_card: CardData = await _offer_for(target)
	if full_card == null:
		_check(group, "coi posti pieni %s riceve ancora la carta \"mossa nuova\"" % who, false, "")
		return
	var target_text: String = _pending_targets[_pending_offer.find(full_card)]
	_check(group, "coi posti pieni la carta esce lo stesso: \"%s\" (%s)" % [full_card.display_name, target_text], target_text.contains("posti pieni") and _allowed_new_moves(target).has(full_card.technique), "")
	var moves: Array[TechniqueData] = _squad.moves_of(target)
	var signatures: Array[TechniqueData] = _squad.signatures_of(target)
	var opens_before: int = _learning_opens
	_pick_card(full_card)
	await _frames(2)
	_check(group, "scelta la carta, si apre subito la pagina Sostituisci: \"%s\"" % _screen.shown_title(), _screen.shown_page() == "sostituisci" and _learning_opens == opens_before + 1 and _screen.shown_title() == "Quale mossa lascia il posto a %s?" % full_card.technique.display_name, "pagina '%s'" % _screen.shown_page())
	_check(group, "le carte si chiudono, ma il gioco resta fermo", not progression._choosing and _time.sim_speed == 0.0, "sim_speed %.2f" % _time.sim_speed)
	var cards: PackedStringArray = _screen.shown_move_cards()
	var shown_ok: bool = cards.size() == moves.size()
	for k: int in mini(cards.size(), moves.size()):
		shown_ok = shown_ok and cards[k].contains(moves[k].display_name)
	_check(group, "una carta per ognuna delle %d mosse" % moves.size(), shown_ok, " / ".join(cards))
	var positions: PackedInt32Array = _screen.replaceable_positions()
	var signature_at: int = -1
	for k: int in moves.size():
		if signatures.has(moves[k]) and signature_at == -1:
			signature_at = k
	_check(group, "le firme (%s) non si possono scegliere" % _names_of(signatures), signature_at != -1 and not positions.has(signature_at) and positions.size() == moves.size() - signatures.size(), "%s" % positions)
	if _pose == 2:
		print("Posa: la scelta di chi lascia il posto, aperta da una carta.")
		_finished = true
		return
	await _wait(SETTLE)
	var refusals: int = _refusals
	await _key(KEY_1 + signature_at)
	_check(group, "il tasto della firma %s: rifiutato, niente cambia" % moves[signature_at].display_name, _refusals == refusals + 1 and _screen.shown_page() == "sostituisci" and _same(_squad.moves_of(target), moves), "")
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(group, "Esc torna alla proposta: \"%s\", Impara spento, Sostituisci e Rifiuta sì" % _screen.shown_title(), _screen.shown_page() == "proposta" and _screen.shown_title() == "%s può imparare %s" % [who, full_card.technique.display_name] and _same(_screen.shown_choices(), [false, true, true]), str(_screen.shown_choices()))
	await _wait(SETTLE)
	await _key(KEY_2)
	await _wait(SETTLE)
	var drop_at: int = positions[positions.size() - 1]
	var dropped: TechniqueData = moves[drop_at]
	_learned.clear()
	await _key(KEY_1 + drop_at)
	await _frames(2)
	var expected: Array[TechniqueData] = moves.duplicate()
	expected[drop_at] = full_card.technique
	_check(group, "il tasto %d: %s prende il posto di %s, nello stesso posto (%s)" % [drop_at + 1, full_card.technique.display_name, dropped.display_name, _names_of(_squad.moves_of(target))], _same(_squad.moves_of(target), expected) and _learned.size() == 1 and _learned[0][2] == dropped, "")
	_check(group, "le firme restano", _same(_squad.signatures_of(target), signatures), _names_of(_squad.signatures_of(target)))
	_check(group, "la proposta si chiude e il gioco riparte", not _moves.is_open() and _screen.shown_page() == "" and _time.sim_speed > 0.0, "sim_speed %.2f" % _time.sim_speed)
	_check(group, "%s, uscita, si può riproporre con la carta" % dropped.display_name, progression.new_moves_of(target).has(dropped), _names_of(progression.new_moves_of(target)))
	_check_consistency("dopo la mossa nuova al posto di %s" % dropped.display_name)
	# Un'altra carta coi posti pieni, rifiutata.
	var refused_card: CardData = await _offer_for(target)
	if refused_card == null:
		_check(group, "un'altra carta \"mossa nuova\" per %s" % who, false, "")
		return
	moves = _squad.moves_of(target)
	_pick_card(refused_card)
	await _frames(2)
	await _wait(SETTLE)
	await _key(KEY_ESCAPE)
	await _wait(SETTLE)
	_refused.clear()
	await _key(KEY_3)
	await _frames(2)
	var refused_move: TechniqueData = refused_card.technique
	_check(group, "Esc e Rifiuta: %s rifiutata, le mosse non cambiano, il gioco riparte" % refused_move.display_name, _same(_squad.moves_of(target), moves) and _refused.size() == 1 and _refused[0][1] == refused_move and _moves.refused_moves(target).has(refused_move) and not _moves.is_open() and _time.sim_speed > 0.0, "")
	var again: int = 0
	for n: int in 600:
		for card: CardData in progression._draw([]):
			if card.kind == CardData.Kind.NEW_MOVE and card.monster == target and card.technique == refused_move:
				again += 1
	_check(group, "la carta \"mossa nuova\" ripropone la rifiutata %s (%d volte su 600 offerte)" % [refused_move.display_name, again], progression.new_moves_of(target).has(refused_move) and again > 0, "")


# Apre un level-up e restituisce la carta "mossa nuova" per il mostro dello
# slot (null se non c'è). La carta resta da scegliere (_pick_card).
func _offer_for(slot: int) -> CardData:
	_pending_offer = []
	_press_level_up()
	if not await _until(func() -> bool: return not _pending_offer.is_empty()):
		return null
	# Le mosse a livello proposte all'inizio della pausa: rifiutate (qui si
	# prova la carta).
	while _moves.is_open():
		_moves.on_refuse_chosen()
	for card: CardData in _pending_offer:
		if card.kind == CardData.Kind.NEW_MOVE and card.monster == slot:
			return card
	_pick_card(_pending_offer[0])
	return null


func _pick_card(card: CardData) -> void:
	var index: int = _pending_offer.find(card)
	_pending_offer = []
	card_picked.emit(index)


# --- Pose ---------------------------------------------------------------------------

func _show_new_move_card() -> void:
	for attempt: int in 20:
		_pending_offer = []
		_press_level_up()
		# Le mosse a livello proposte prima delle carte si rifiutano da sole.
		await _until(func() -> bool: return not _pending_offer.is_empty() and not _moves.is_open())
		for card: CardData in _pending_offer:
			if card.kind == CardData.Kind.NEW_MOVE:
				print("Posa: le carte con la mossa nuova %s." % card.log_name())
				_finished = true
				return
		_pick_card(_pending_offer[0])
		await _until(func() -> bool: return not _moves.is_open() and not progression._choosing)


# --- Aiuti ------------------------------------------------------------------------

# Il moltiplicatore atteso della statistica stat del mostro slot: scala da 1 a
# 5, crescita per livello e carte statistica, sommate.
func _mult(slot: int, stat: MonsterData.Stat) -> float:
	var data: MonsterData = _monsters[slot]
	var value: float = stats_config.scale_multipliers[data.stat_value(stat)]
	var growth: float = 0.0
	var level: int = _levels[slot] if slot < _levels.size() else 1
	if level > 1:
		var main: bool = stat == data.growth_main_a or stat == data.growth_main_b
		growth = (stats_config.growth_main_per_level if main else stats_config.growth_other_per_level) * (level - 1)
	return value * (1.0 + growth + _card_growth[slot * STAT_COUNT + stat])


func _free_slots(slot: int) -> int:
	return _squad.config.move_slots - _squad.moves_of(slot).size()


func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if a[k] != b[k]:
			return false
	return true


func _names_of(moves: Array) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		names.append(move.display_name)
	return ", ".join(names)


func _press_level_up() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"debug_level_up"
	event.pressed = true
	Input.parse_input_event(event)


func _until(condition: Callable, limit: float = WAIT_LIMIT) -> bool:
	var start: int = Time.get_ticks_msec()
	while not condition.call():
		if (Time.get_ticks_msec() - start) / 1000.0 > limit:
			return false
		await _frames(1)
	return true


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if ok:
		print("[ok] %s: %s" % [group, what])
	else:
		var line: String = "%s: %s (%s)" % [group, what, detail]
		_failures.append(line)
		print("[NO] %s" % line)


func _finish() -> void:
	_finished = true
	if _failures.is_empty():
		print("Carte: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Carte: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - %s" % line)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)

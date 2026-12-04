extends Node
## Scena di prova del passo M6 del piano delle mosse: le mosse a livello
## (scenes/tests/test_learn_moves.tscn). Apre la scena di gioco vera
## (scenes/main.tscn) e la usa come il giocatore, con tasti e clic veri
## (Input.parse_input_event e push_input). Squadra: furetto, talpa, tartaruga.
## Niente lasciato al caso: solo in questa prova la run non fa nascere nemici,
## i nemici non danno esperienza al giocatore, le carte del level-up sono solo
## del domatore (non toccano i livelli dei mostri) e il patto offre solo patti
## che non toccano livelli e carte. I livelli dei mostri salgono come con la
## carta "+1 livello" (MonsterLevels.add_levels); il level-up del giocatore col
## tasto di debug L.
## Controlla:
## 1. la mossa arrivata al livello resta in attesa e non si propone prima
##    della pausa: il gioco non si ferma;
## 2. alla pausa delle carte (col Focus aperto e Caltrops in coda) le mosse in
##    attesa si propongono una dopo l'altra, sopra le carte: Impara (posto
##    libero); coi posti pieni Impara rifiutato (tasto e clic), Sostituisci
##    con le firme che non si scelgono (tasto e clic), Esc torna indietro,
##    clic su Caltrops: Chomp prende il suo posto, Caltrops esce dalla coda e
##    il Focus torna; i clic non passano alle carte sotto; registro di playtest;
## 3. alla pausa dell'evoluzione: Rifiuta; la pausa dopo non la ripropone;
## 4. più mosse in attesa dello stesso mostro nella stessa pausa
##    (dell'evoluzione), poi la firma che arriva coi posti pieni: nella
##    schermata dell'evoluzione si sceglie chi lascia il posto (le firme no,
##    Esc torna alle passive);
## 5. niente doppioni: livelli persi e ripresi non ripropongono niente;
## 6. alla pausa del patto: la proposta prima delle offerte; il reclutato
##    (talpa al livello 9 al posto della talpa) ha le mosse già superate in
##    attesa, una per pausa; una mossa che ha già non gli si propone.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Mosse a livello: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola. Pose (niente controlli dopo, la
## scena resta ferma lì): --pose=1 la proposta sopra le carte; --pose=2 la
## scelta della mossa da sostituire; --pose=3 la firma coi posti pieni nella
## schermata dell'evoluzione.

const TEAM_FILES: PackedStringArray = ["furetto_mascherato.tres", "talpa_geode.tres", "tartaruga_cyborg.tres"]
const KEYS_MONSTER: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
## Secondi veri di attesa massima per un evento.
const WAIT_LIMIT: float = 10.0
## Secondi veri per lasciar passare il ritardo delle schermate (ACCEPT_DELAY).
const SETTLE: float = 0.45
const KILL_DAMAGE: float = 10000000.0
## Solo qui: i patti che non toccano livelli, carte e level-up.
const SAFE_OFFERS: PackedStringArray = ["patto_della_mente", "patto_della_furia", "patto_del_sangue"]

@onready var _select: SquadSelect = $Main/SquadSelect
@onready var _squad: Squad = $Main/Squad
@onready var _moves: MovesSystem = $Main/MovesSystem
@onready var _screen: LearnMoveScreen = $Main/LearnMoveScreen
@onready var _evolution_screen: EvolutionScreen = $Main/EvolutionScreen
@onready var _level_up_screen: LevelUpScreen = $Main/LevelUpScreen
@onready var _progression: ProgressionSystem = $Main/ProgressionSystem
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _horde: Horde = $Main/Horde
@onready var _run_system: RunSystem = $Main/RunSystem
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _tamer: Tamer = $Main/Tamer
@onready var _log: PlaytestLog = $Main/PlaytestLog

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
# Gli slot della squadra e le loro linee.
var _ferret: int = -1
var _mole: int = -1
var _turtle: int = -1
var _ferret_data: MonsterData
var _mole_data: MonsterData
var _turtle_data: MonsterData
# Quello che i segnali hanno detto.
var _refusals: int = 0
var _learning_opens: int = 0
var _offers: Array = []  # [slot, mossa, quante restano]
var _learned: Array = []  # [slot, mossa, tolta]
var _refused: Array = []  # [slot, mossa]
var _queue: PackedInt32Array = PackedInt32Array()
var _level_up_open: bool = false
var _evolution_open: bool = false
var _pact_open: bool = false
var _prompt: int = -1
var _replaced: Array = []  # [slot, linea, livello]
var _bodies: Dictionary = {}  # élite a terra -> dove sta il corpo
var _pending_at_recruit: Array[TechniqueData] = []
var _refused_at_recruit: Array[TechniqueData] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	# Solo in questa prova: niente nemici dalla run (prima del primo frame).
	_horde.spawn_initial = false
	_run_system.set_process(false)
	# Solo carte del domatore, e i nemici non danno esperienza al giocatore.
	var config: ProgressionConfig = _progression.config.duplicate() as ProgressionConfig
	config.xp_per_enemy = 0.0
	config.monster_share = 0.0
	config.reaction_share = 0.0
	config.tamer_share = 1.0
	_progression.config = config
	var offers: Array[PactOfferData] = []
	for offer: PactOfferData in _pact.config.offers:
		if SAFE_OFFERS.has(offer.resource_path.get_file().get_basename()):
			offers.append(offer)
	_pact.config.offers = offers
	_screen.choice_refused.connect(func() -> void: _refusals += 1)
	_evolution_screen.choice_refused.connect(func() -> void: _refusals += 1)
	_moves.learning_changed.connect(func(active: bool) -> void:
		if active:
			_learning_opens += 1)
	_moves.move_offered.connect(func(monster: int, _d: MonsterData, _s: int, move: TechniqueData, _m: Array[TechniqueData], _g: PackedByteArray, _f: int, left: int) -> void:
		_offers.append([monster, move, left]))
	_moves.move_learned.connect(func(monster: int, move: TechniqueData, replaced: TechniqueData) -> void: _learned.append([monster, move, replaced]))
	_moves.move_refused.connect(func(monster: int, move: TechniqueData) -> void: _refused.append([monster, move]))
	_squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots.duplicate())
	_squad.monster_replaced.connect(func(monster: int, data: MonsterData, level: int, _p: PassiveData) -> void:
		_replaced.append([monster, data, level])
		# Il sistema Mosse l'ha già saputo (è collegato prima).
		_pending_at_recruit = _moves.pending_moves(monster)
		_refused_at_recruit = _moves.refused_moves(monster))
	_progression.level_up_changed.connect(func(active: bool) -> void: _level_up_open = active)
	$Main/EvolutionSystem.evolution_changed.connect(func(active: bool) -> void: _evolution_open = active)
	_pact.pact_changed.connect(func(active: bool) -> void: _pact_open = active)
	_pact.prompt_changed.connect(func(id: int) -> void: _prompt = id)
	_horde.defeated_elites_changed.connect(func(ids: PackedInt32Array, positions: PackedVector2Array, _h: PackedFloat32Array, _l: PackedFloat32Array, _t: PackedFloat32Array) -> void:
		_bodies.clear()
		for n: int in ids.size():
			_bodies[ids[n]] = positions[n])
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	print("Mosse a livello: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	await _choose_team()
	if _ferret < 0 or _mole < 0 or _turtle < 0:
		_check("squadra", "furetto, talpa e tartaruga in squadra", false, "%d %d %d" % [_ferret, _mole, _turtle])
		_finish()
		return
	await _test_not_before_pause()
	if not await _test_level_up_pause():
		return
	await _test_evolution_refuse()
	if not await _test_signature_full():
		return
	await _test_no_duplicates()
	await _test_pact_and_recruit()
	_finish()


# --- La squadra -------------------------------------------------------------------

func _choose_team() -> void:
	var roster: RosterData = _select.roster
	for file: String in TEAM_FILES:
		for k: int in roster.monsters.size():
			if roster.monsters[k].resource_path.get_file() == file:
				await _key(KEYS_MONSTER[k])
	await _key(KEY_X)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return _squad.monsters.size() == 3 and not _select._open)
	await _frames(3)
	for i: int in _squad.monsters.size():
		match _squad.monsters[i].resource_path.get_file():
			"furetto_mascherato.tres":
				_ferret = i
				_ferret_data = _squad.monsters[i]
			"talpa_geode.tres":
				_mole = i
				_mole_data = _squad.monsters[i]
			"tartaruga_cyborg.tres":
				_turtle = i
				_turtle_data = _squad.monsters[i]
	_check("squadra", "la run parte, senza nemici", _squad.monsters.size() == 3 and _horde._count == 0 and _time.sim_speed > 0.0, "%d nemici" % _horde._count)


# --- 1. Non prima della pausa ------------------------------------------------------

func _test_not_before_pause() -> void:
	var group: String = "attesa"
	var mole_before: Array[TechniqueData] = _squad.moves_of(_mole)
	_levels.add_levels(_mole, 2)
	_levels.add_levels(_turtle, 2)
	await _wait(0.6)
	_check(group, "talpa e tartaruga al livello 3", _levels.level_of(_mole) == 3 and _levels.level_of(_turtle) == 3, "%d, %d" % [_levels.level_of(_mole), _levels.level_of(_turtle)])
	_check(group, "Rend in attesa per la talpa, Chomp per la tartaruga", _eq(_moves.pending_moves(_mole), [_move(_mole_data, "Rend")]) and _eq(_moves.pending_moves(_turtle), [_move(_turtle_data, "Chomp")]), "%s; %s" % [_names(_moves.pending_moves(_mole)), _names(_moves.pending_moves(_turtle))])
	_check(group, "il furetto non ha niente in attesa", _moves.pending_moves(_ferret).is_empty(), _names(_moves.pending_moves(_ferret)))
	_check(group, "niente proposta prima della pausa: il gioco va avanti", not _moves.is_open() and _screen.shown_page() == "" and _learning_opens == 0 and _time.sim_speed > 0.0, "pagina '%s', sim_speed %.2f" % [_screen.shown_page(), _time.sim_speed])
	_check(group, "le mosse della talpa non cambiano da sole", _eq(_squad.moves_of(_mole), mole_before), _names(_squad.moves_of(_mole)))


# --- 2. La pausa delle carte ----------------------------------------------------------

func _test_level_up_pause() -> bool:
	var group: String = "carte"
	var turtle_moves: Array[TechniqueData] = _squad.moves_of(_turtle)
	var caltrops: TechniqueData = _move(_turtle_data, "Caltrops")
	var chomp: TechniqueData = _move(_turtle_data, "Chomp")
	var rend: TechniqueData = _move(_mole_data, "Rend")
	_check(group, "la tartaruga parte coi 4 posti pieni: %s" % _names(turtle_moves), turtle_moves.size() == 4 and turtle_moves.has(caltrops), "")
	# Focus aperto (Spazio) e Caltrops della tartaruga in coda (come la conferma della lista).
	await _key(KEY_SPACE)
	var slot: int = _slot_of(_turtle, caltrops)
	var at: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z) + Vector2(1.5, 0.0)
	_squad.on_technique_confirmed(slot, at, at)
	await _frames(2)
	_check(group, "Focus aperto, Caltrops in coda", _time.focus_active and _queue.size() == 1 and _queue[0] == slot, "Focus %s, coda %s" % [_time.focus_active, _queue])
	# La pausa: il level-up del giocatore (tasto di debug L).
	await _key(KEY_L)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	var focus_at_pause: float = _time.focus
	_check(group, "il tasto L apre le carte e sopra la proposta", opened and _level_up_open and _level_up_screen._open and _learning_opens == 1, "carte %s, proposte %d" % [_level_up_open, _learning_opens])
	_check(group, "il gioco è fermo", _time.sim_speed == 0.0, "%.2f" % _time.sim_speed)
	var mole_name: String = _mole_data.name_at(0)
	_check(group, "\"%s può imparare Rend\"" % mole_name, _screen.shown_title() == "%s può imparare Rend" % mole_name, _screen.shown_title())
	var element: TypeData = rend.element_in(_mole_data, 0)
	var details: String = _screen.shown_details()
	_check(group, "elemento, cosa fa, mosse che ha (firma col rombo), 1 posto libero, ancora 1 mossa", details.contains(element.display_name) and details.contains(TechniqueInfo.describe(rend)) and details.contains("Ha: ◆ %s, %s" % [_mole_data.signature_moves_at(0)[0].display_name, _names(_mole_data.first_start_moves(2))]) and details.contains("1 posto libero") and details.contains("ancora 1 mossa"), details)
	_check(group, "Impara, Sostituisci e Rifiuta si possono scegliere", _eq(_screen.shown_choices(), [true, true, true]), str(_screen.shown_choices()))
	if _pose == 1:
		print("Posa: la proposta di Rend sopra le carte.")
		return false
	# Un clic dove sotto c'è una carta non la sceglie.
	var card_point: Vector2 = (_level_up_screen._cards.get_child(0) as Control).get_global_rect().get_center()
	var chosen_before: int = _log._cards_chosen.size()
	await _click_at(card_point)
	await _frames(3)
	_check(group, "un clic sopra una carta non arriva alle carte", _level_up_open and _log._cards_chosen.size() == chosen_before and _screen.shown_title().contains("Rend"), "")
	# Impara (tasto 1): Rend nel posto libero.
	await _key(KEY_1)
	await _frames(3)
	var mole_moves: Array[TechniqueData] = _squad.moves_of(_mole)
	_check(group, "tasto 1: la talpa impara Rend nel posto libero (in fondo)", mole_moves.size() == 4 and mole_moves[3] == rend and _learned.size() == 1 and _learned[0][2] == null, _names(mole_moves))
	# Subito dopo, nella stessa pausa, la tartaruga.
	await _until(func() -> bool: return _screen.shown_title().contains("Chomp"))
	await _wait(SETTLE)
	var turtle_name: String = _turtle_data.name_at(0)
	_check(group, "una dopo l'altra: \"%s può imparare Chomp\", posti pieni" % turtle_name, _screen.shown_title() == "%s può imparare Chomp" % turtle_name and _screen.shown_details().contains("posti pieni") and _eq(_screen.shown_choices(), [false, true, true]), "%s | %s" % [_screen.shown_title(), _screen.shown_details()])
	_check(group, "le carte sono ancora lì, il gioco ancora fermo", _level_up_open and _time.sim_speed == 0.0 and _learning_opens == 1, "")
	var refusals: int = _refusals
	await _key(KEY_1)
	await _click_at(_screen.click_point(0))
	_check(group, "Impara coi posti pieni: rifiutato (tasto e clic)", _refusals == refusals + 2 and _screen.shown_page() == "proposta" and _eq(_squad.moves_of(_turtle), turtle_moves), "rifiuti %d" % (_refusals - refusals))
	# Sostituisci (tasto 2): le mosse della tartaruga, le firme non si scelgono.
	await _key(KEY_2)
	await _wait(SETTLE)
	var cards: PackedStringArray = _screen.shown_move_cards()
	var cards_ok: bool = cards.size() == 4
	for k: int in mini(cards.size(), turtle_moves.size()):
		var signature: bool = _turtle_data.is_signature(turtle_moves[k])
		cards_ok = cards_ok and cards[k].contains(("◆ %s" if signature else "%s") % turtle_moves[k].display_name) and (cards[k].contains("non si toglie") == signature)
	_check(group, "tasto 2: una carta per posto, le firme col rombo", _screen.shown_page() == "sostituisci" and cards_ok and _screen.replaceable_positions() == PackedInt32Array([2, 3]), " / ".join(cards))
	if _pose == 2:
		print("Posa: quale mossa lascia il posto a Chomp.")
		return false
	refusals = _refusals
	await _key(KEY_1)
	await _click_at(_screen.click_point(1))
	_check(group, "una firma non si sceglie (tasto 1 e clic sulla seconda)", _refusals == refusals + 2 and _screen.shown_page() == "sostituisci" and _eq(_squad.moves_of(_turtle), turtle_moves), "rifiuti %d" % (_refusals - refusals))
	await _key(KEY_ESCAPE)
	await _wait(SETTLE)
	_check(group, "Esc torna alla proposta", _screen.shown_page() == "proposta" and _eq(_squad.moves_of(_turtle), turtle_moves), _screen.shown_page())
	await _click_at(_screen.click_point(1))
	await _wait(SETTLE)
	_check(group, "clic su Sostituisci", _screen.shown_page() == "sostituisci", _screen.shown_page())
	await _click_at(_screen.click_point(3))
	await _frames(3)
	var expected: Array[TechniqueData] = turtle_moves.duplicate()
	expected[3] = chomp
	var new_slot: int = _slot_of(_turtle, chomp)
	_check(group, "clic su Caltrops: Chomp prende il suo posto (%s)" % _names(expected), _eq(_squad.moves_of(_turtle), expected) and _learned.size() == 2 and _learned[1][2] == caltrops, _names(_squad.moves_of(_turtle)))
	_check(group, "Caltrops esce dalla coda e il Focus torna", _queue.is_empty() and is_equal_approx(_time.focus, minf(focus_at_pause + _time.config.focus_cost_per_technique, _time.config.focus_max)), "coda %s, Focus %.2f (era %.2f)" % [_queue, _time.focus, focus_at_pause])
	_check(group, "Chomp arriva pronto (senza ricarica)", new_slot >= 0 and _squad._cooldown_left[new_slot] == 0.0, "")
	_check(group, "finite le proposte: si chiude, restano le carte e il gioco fermo", _screen.shown_page() == "" and not _moves.is_open() and _level_up_open and _time.sim_speed == 0.0, _screen.shown_page())
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: imparate e sostituite", report.contains("Mosse imparate: Rend (%s" % mole_name) and report.contains("Mosse sostituite: Chomp al posto di Caltrops (%s" % turtle_name) and report.contains("Mosse rifiutate: nessuna"), report)
	# Le carte: tasto 1, il gioco riparte (in Focus); Spazio chiude il Focus, niente in coda.
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)
	await _key(KEY_SPACE)
	await _wait(0.3)
	_check(group, "carta scelta: il gioco riparte, nessuna proposta in attesa", not _level_up_open and _time.sim_speed > 0.0 and _moves.pending_moves(_mole).is_empty() and _moves.pending_moves(_turtle).is_empty(), "sim_speed %.2f" % _time.sim_speed)
	return true


# --- 3. La pausa dell'evoluzione: Rifiuta -------------------------------------------------

func _test_evolution_refuse() -> void:
	var group: String = "evoluzione"
	var tail_sweep: TechniqueData = _move(_ferret_data, "Tail Sweep")
	var before: Array[TechniqueData] = _squad.moves_of(_ferret)
	var opens: int = _learning_opens
	_levels.add_levels(_ferret, 5)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "furetto al livello 6: alla pausa dell'evoluzione, \"%s può imparare Tail Sweep\"" % _ferret_data.name_at(0), opened and _evolution_open and _learning_opens == opens + 1 and _screen.shown_title() == "%s può imparare Tail Sweep" % _ferret_data.name_at(0), _screen.shown_title())
	_check(group, "sotto c'è la schermata dell'evoluzione", _evolution_screen.shown_page() == "passive", _evolution_screen.shown_page())
	await _key(KEY_3)
	await _frames(3)
	_check(group, "tasto 3: rifiutata, il furetto non la impara", _eq(_squad.moves_of(_ferret), before) and _refused.size() == 1 and _refused[0][1] == tail_sweep and _eq(_moves.refused_moves(_ferret), [tail_sweep]), _names(_squad.moves_of(_ferret)))
	_check(group, "la proposta si chiude, resta l'evoluzione", _screen.shown_page() == "" and _evolution_open, "")
	await _wait(SETTLE)
	await _key(KEY_1)
	await _until(func() -> bool: return not _evolution_open)
	_check(group, "la passiva (tasto 1): il furetto evolve, nessuna firma a questo stadio", not _evolution_open and _eq(_squad.moves_of(_ferret), before), _names(_squad.moves_of(_ferret)))
	# La pausa dopo non la ripropone.
	await _key(KEY_L)
	await _until(func() -> bool: return _level_up_open)
	await _wait(SETTLE)
	_check(group, "la pausa dopo (carte): Tail Sweep non torna da sola", _level_up_open and _screen.shown_page() == "" and _learning_opens == opens + 1, _screen.shown_page())
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: rifiutata", report.contains("Mosse rifiutate: Tail Sweep (%s" % _ferret_data.name_at(0)), report)


# --- 4. Più mosse insieme e firma coi posti pieni -------------------------------------------

func _test_signature_full() -> bool:
	var group: String = "firma"
	var shower: TechniqueData = _move(_mole_data, "Crystal Shower")
	var ram: TechniqueData = _move(_mole_data, "Battering Ram")
	var undermine: TechniqueData = _move(_mole_data, "Undermine")
	var before: Array[TechniqueData] = _squad.moves_of(_mole)
	var tremor: TechniqueData = before[2]
	var rend: TechniqueData = before[3]
	var opens: int = _learning_opens
	var offers: int = _offers.size()
	_levels.add_levels(_mole, 6)
	await _wait(0.1)
	# Il livello 9 mette in attesa Crystal Shower e Battering Ram; il 5 fa evolvere.
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "talpa al livello 9: alla pausa dell'evoluzione, prima Crystal Shower (ancora 1)", opened and _evolution_open and _learning_opens == opens + 1 and _screen.shown_title().ends_with("Crystal Shower") and _screen.shown_details().contains("ancora 1 mossa"), "%s | %s" % [_screen.shown_title(), _screen.shown_details()])
	# Sostituisci Tremor (tasto 2, poi tasto 3).
	await _key(KEY_2)
	await _wait(SETTLE)
	await _key(KEY_3)
	await _frames(3)
	var expected: Array[TechniqueData] = before.duplicate()
	expected[2] = shower
	_check(group, "Crystal Shower al posto di Tremor (tasti 2 e 3)", _eq(_squad.moves_of(_mole), expected), _names(_squad.moves_of(_mole)))
	await _until(func() -> bool: return _screen.shown_title().ends_with("Battering Ram"))
	await _wait(SETTLE)
	_check(group, "poi, nella stessa pausa, Battering Ram (l'ultima)", _screen.shown_title().ends_with("Battering Ram") and _offers.size() == offers + 2 and _offers[offers + 1][2] == 0, _screen.shown_title())
	await _click_at(_screen.click_point(2))
	await _frames(3)
	_check(group, "clic su Rifiuta: Battering Ram rifiutata, la proposta si chiude", _screen.shown_page() == "" and _eq(_moves.refused_moves(_mole), [ram]) and _eq(_squad.moves_of(_mole), expected), _names(_moves.refused_moves(_mole)))
	# La schermata dell'evoluzione: la passiva, poi la firma coi posti pieni.
	await _wait(SETTLE)
	await _key(KEY_1)
	await _wait(SETTLE)
	var cards: PackedStringArray = _evolution_screen.shown_cards()
	_check(group, "dopo la passiva: \"Firma nuova: Undermine\", quale mossa lascia il posto", _evolution_open and _evolution_screen.shown_page() == "firma" and cards[0].contains("Firma nuova: Undermine") and cards.size() == 5, " / ".join(cards))
	_check(group, "una carta per posto, la firma Fault Line col rombo e non si sceglie", cards.size() == 5 and cards[1].contains("◆ Fault Line") and cards[1].contains("non si toglie") and _evolution_screen.signature_choices() == PackedInt32Array([1, 2, 3]), " / ".join(cards))
	if _pose == 3:
		print("Posa: la firma Undermine coi posti pieni.")
		return false
	var refusals: int = _refusals
	await _key(KEY_1)
	await _click_at(_evolution_screen.click_point(0))
	_check(group, "la firma non si sceglie (tasto 1 e clic)", _refusals == refusals + 2 and _evolution_screen.shown_page() == "firma" and _evolution_open, "rifiuti %d" % (_refusals - refusals))
	await _key(KEY_ESCAPE)
	await _wait(SETTLE)
	_check(group, "Esc torna alle passive", _evolution_screen.shown_page() == "passive" and _evolution_open, _evolution_screen.shown_page())
	await _click_at(_evolution_screen.click_point(1))
	await _wait(SETTLE)
	_check(group, "clic sulla seconda passiva: di nuovo la firma", _evolution_screen.shown_page() == "firma", _evolution_screen.shown_page())
	await _click_at(_evolution_screen.click_point(3))
	await _until(func() -> bool: return not _evolution_open)
	await _frames(3)
	expected[3] = undermine
	var passive: PassiveData = _mole_data.passives_at(1)[1]
	_check(group, "clic su Rend: Undermine prende il suo posto, come firma (%s)" % _names(expected), _eq(_squad.moves_of(_mole), expected) and _squad.signatures_of(_mole).has(undermine) and not _squad.moves_of(_mole).has(rend), _names(_squad.moves_of(_mole)))
	_check(group, "la passiva scelta è la seconda", _squad._passives[_mole] == passive, "")
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: la firma al posto di Rend", report.contains("Undermine (firma) al posto di Rend (%s" % _mole_data.name_at(0)), report)
	return true


# --- 5. Niente doppioni ----------------------------------------------------------------------

func _test_no_duplicates() -> void:
	var group: String = "doppioni"
	var chomp: TechniqueData = _move(_ferret_data, "Chomp")
	_levels.add_levels(_ferret, 5)
	await _frames(3)
	_check(group, "furetto al livello 11: Chomp in attesa (Tail Sweep, rifiutata, no)", _levels.level_of(_ferret) == 11 and _eq(_moves.pending_moves(_ferret), [chomp]), _names(_moves.pending_moves(_ferret)))
	_levels.remove_levels(_ferret, 8)
	_levels.add_levels(_ferret, 8)
	await _frames(3)
	_check(group, "livelli persi e ripresi: niente di nuovo, Chomp una volta sola", _levels.level_of(_ferret) == 11 and _eq(_moves.pending_moves(_ferret), [chomp]), _names(_moves.pending_moves(_ferret)))
	_check(group, "la talpa (livello 9) e la tartaruga non hanno niente in attesa", _moves.pending_moves(_mole).is_empty() and _moves.pending_moves(_turtle).is_empty() and _screen.shown_page() == "", "")


# --- 6. Il patto e il reclutato ---------------------------------------------------------------

func _test_pact_and_recruit() -> void:
	var group: String = "patto"
	var chomp: TechniqueData = _move(_ferret_data, "Chomp")
	var ferret_before: Array[TechniqueData] = _squad.moves_of(_ferret)
	# Un élite della linea della talpa, sconfitto accanto al domatore.
	var kind_index: int = -1
	for k: int in _horde.enemy_types.size():
		var kind: EnemyData = _horde.enemy_types[k]
		if kind != null and kind.elite and kind.monster == _mole_data:
			kind_index = k
	if kind_index == -1:
		_check(group, "c'è l'élite della talpa", false, "")
		return
	var tamer_at: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z)
	_horde.on_elite_requested(_horde.enemy_types[kind_index])
	var i: int = _horde._count - 1
	var id: int = _horde._elite_serial - 1
	_horde._pos[i] = tamer_at + Vector2(3.0, 0.0)
	_horde._knock[i] = Vector2.ZERO
	_horde._pin_left[i] = INF
	await _frames(2)
	# Un colpo senza autore (niente esperienza ai mostri) dove ha i piedi.
	var feet: Vector2 = Vector2.INF
	for n: int in _horde._count:
		if _horde._elite_id[n] == id:
			feet = _horde._pos[n]
	var attack: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = -1
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, feet, feet, 0.3, attack)
	await _until(func() -> bool: return _bodies.has(id))
	await _wait(0.6)
	# Il domatore va accanto all'élite a terra (come se ci fosse arrivato camminando).
	var body: Vector2 = _bodies.get(id, feet)
	_tamer.global_position = Vector3(body.x - (_pact.config.radius - 0.4), _tamer.global_position.y, body.y)
	_tamer.position_changed.emit(_tamer.global_position)
	await _until(func() -> bool: return _prompt == id)
	await _frames(5)
	_check(group, "l'élite della talpa a terra, \"E · Patto\"", _prompt == id and _pact._prompt_id == id, "%d" % _prompt)
	var opens: int = _learning_opens
	await _key(KEY_E)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "E apre il patto e sopra la proposta: \"%s può imparare Chomp\"" % _ferret_data.name_at(1), opened and _pact_open and _learning_opens == opens + 1 and _screen.shown_title() == "%s può imparare Chomp" % _ferret_data.name_at(1), _screen.shown_title())
	await _click_at(_screen.click_point(0))
	await _frames(3)
	var expected: Array[TechniqueData] = ferret_before.duplicate()
	expected.append(chomp)
	_check(group, "clic su Impara: il furetto impara Chomp", _eq(_squad.moves_of(_ferret), expected) and _screen.shown_page() == "", _names(_squad.moves_of(_ferret)))
	await _until(func() -> bool: return _pact_screen.shown_page() == "offerte")
	await _wait(SETTLE)
	_check(group, "poi le offerte del patto", _pact_screen.shown_page() == "offerte", _pact_screen.shown_page())
	await _key(KEY_1)
	await _until(func() -> bool: return _pact_screen.shown_page() == "mostri")
	await _wait(SETTLE)
	# Il reclutato prende il posto della talpa (livello 9).
	var level: int = _levels.level_of(_mole)
	opens = _learning_opens
	var offers: int = _offers.size()
	await _key(KEYS_MONSTER[_mole])
	await _until(func() -> bool: return not _replaced.is_empty())
	_check(group, "la talpa lascia il posto a una talpa nuova al livello %d" % level, _replaced.size() == 1 and _replaced[0][0] == _mole and _replaced[0][1] == _mole_data and _replaced[0][2] == level, str(_replaced))
	var rend: TechniqueData = _move(_mole_data, "Rend")
	var shower: TechniqueData = _move(_mole_data, "Crystal Shower")
	var ram: TechniqueData = _move(_mole_data, "Battering Ram")
	_check(group, "appena arrivato, il reclutato ha in attesa le mosse già superate (Rend, Crystal Shower, Battering Ram), niente rifiutate", _eq(_pending_at_recruit, [rend, shower, ram]) and _refused_at_recruit.is_empty(), _names(_pending_at_recruit))
	var recruit_moves: Array[TechniqueData] = _squad.moves_of(_mole)
	# La pausa dopo: l'evoluzione del reclutato (livello 9 > 5). Una sola proposta.
	opened = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "pausa dopo (evoluzione del reclutato): solo Rend", opened and _evolution_open and _screen.shown_title().ends_with("Rend") and _offers.size() == offers + 1 and _offers[offers][2] == 0, "%s | %s" % [_screen.shown_title(), _screen.shown_details()])
	await _key(KEY_1)
	await _frames(3)
	recruit_moves.append(rend)
	_check(group, "impara Rend; Crystal Shower e Battering Ram aspettano", _eq(_squad.moves_of(_mole), recruit_moves) and _eq(_moves.pending_moves(_mole), [shower, ram]) and _screen.shown_page() == "", _names(_squad.moves_of(_mole)))
	# La firma Undermine coi posti pieni: lascia il posto la prima di catalogo.
	await _wait(SETTLE)
	await _key(KEY_1)
	await _wait(SETTLE)
	var choices: PackedInt32Array = _evolution_screen.signature_choices()
	_check(group, "evoluzione del reclutato: posti pieni, si sceglie chi lascia il posto a Undermine", _evolution_screen.shown_page() == "firma" and choices.size() == 3, _evolution_screen.shown_page())
	if not choices.is_empty():
		await _key(KEYS_MONSTER[choices[0]])
	await _until(func() -> bool: return not _evolution_open)
	recruit_moves[choices[0] if not choices.is_empty() else 1] = _move(_mole_data, "Undermine")
	_check(group, "Undermine nel posto di %s" % _names(_squad.moves_of(_mole)), _eq(_squad.moves_of(_mole), recruit_moves), _names(_squad.moves_of(_mole)))
	# La pausa dopo ancora (carte): solo Crystal Shower.
	offers = _offers.size()
	await _key(KEY_L)
	opened = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "pausa dopo (carte): solo Crystal Shower, coi posti pieni", opened and _level_up_open and _screen.shown_title().ends_with("Crystal Shower") and _offers.size() == offers + 1 and _offers[offers][2] == 0 and _eq(_screen.shown_choices(), [false, true, true]), "%s | %s" % [_screen.shown_title(), _screen.shown_details()])
	await _key(KEY_3)
	await _frames(3)
	_check(group, "tasto 3: rifiutata; Battering Ram aspetta ancora", _eq(_moves.refused_moves(_mole), [shower]) and _eq(_moves.pending_moves(_mole), [ram]) and _screen.shown_page() == "", _names(_moves.pending_moves(_mole)))
	await _wait(SETTLE)
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)
	# Il reclutato ha già Battering Ram (come se una carta gliel'avesse data):
	# alla pausa dopo non gli si propone.
	var start: Array[TechniqueData] = [_mole_data.first_start_moves(1)[0], ram]
	_squad.set_start_moves(_mole, start)
	await _frames(2)
	opens = _learning_opens
	await _key(KEY_L)
	await _until(func() -> bool: return _level_up_open)
	await _wait(SETTLE)
	_check(group, "la mossa che ha già non gli si propone: carte senza proposta", _level_up_open and _screen.shown_page() == "" and _learning_opens == opens and _moves.pending_moves(_mole).is_empty() and _squad.moves_of(_mole).has(ram), _names(_squad.moves_of(_mole)))
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)
	_check(group, "fine: il gioco va avanti", _time.sim_speed > 0.0 and not _moves.is_open(), "")


# --- Aiuti --------------------------------------------------------------------------------------

# La mossa della linea data che nei documenti si chiama planned (firme,
# gruppo d'inizio, liste).
func _move(data: MonsterData, planned: String) -> TechniqueData:
	var entries: Array[MoveEntry] = []
	for stage: StageData in data.stages:
		entries.append_array(stage.signatures)
	entries.append_array(data.start_moves)
	entries.append_array(data.level_moves)
	entries.append_array(data.goal_moves)
	for entry: MoveEntry in entries:
		if entry != null and entry.planned_name == planned and entry.move != null:
			return entry.move
	push_error("Mossa %s non trovata" % planned)
	return null


# Il posto (nell'elenco della squadra) della mossa move del mostro monster.
func _slot_of(monster: int, move: TechniqueData) -> int:
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == monster and _squad._technique_sources[slot] == move:
			return slot
	return -1


# Due elenchi con gli stessi elementi nello stesso ordine (tipizzati o no).
func _eq(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if a[k] != b[k]:
			return false
	return true


func _names(moves: Array) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: Variant in moves:
		names.append((move as TechniqueData).display_name if move != null else "?")
	return ", ".join(names)


# Aspetta che condition diventi vera (al massimo limit secondi veri).
func _until(condition: Callable, limit: float = WAIT_LIMIT) -> bool:
	var start: int = Time.get_ticks_msec()
	while not condition.call():
		if (Time.get_ticks_msec() - start) / 1000.0 > limit:
			return false
		await _frames(1)
	return true


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Un clic vero in quel punto dello schermo (mouse sopra, giù, su).
func _click_at(at: Vector2) -> void:
	await _frames(1)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if ok:
		print("[ok] %s: %s" % [group, what])
	else:
		var line: String = "%s: %s (%s)" % [group, what, detail]
		_failures.append(line)
		print("[NO] %s" % line)


func _finish() -> void:
	if _failures.is_empty():
		print("Mosse a livello: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Mosse a livello: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - %s" % line)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)

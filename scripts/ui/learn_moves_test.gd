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
## 2. alla pausa delle carte (chiuso il Focus: con lui aperto aspettano) le mosse in
##    attesa si propongono una dopo l'altra, sopra le carte: Impara (posto
##    libero); coi posti pieni Impara rifiutato (tasto e clic), Sostituisci
##    con le firme che non si scelgono (tasto e clic), Esc torna indietro,
##    clic su Caltrops: Chomp prende il suo posto (una mossa tolta mentre è in
##    coda la prova test_link_gems); i clic non passano alle carte sotto; registro di playtest;
## 3. alla pausa dell'evoluzione: Rifiuta; la pausa dopo non la ripropone;
## 4. più mosse in attesa dello stesso mostro nella stessa pausa
##    (dell'evoluzione), poi la firma che arriva coi posti pieni: nella
##    schermata dell'evoluzione si sceglie chi lascia il posto (le firme no,
##    Esc torna alla strada);
## 5. niente doppioni: livelli persi e ripresi non ripropongono niente;
## 6. alla pausa del patto: la proposta prima delle offerte; il reclutato
##    (talpa al livello 9 al posto della talpa) sceglie le sue 2 mosse d'inizio
##    nella pagina delle mosse del patto (M30) e arriva con quelle e le firme;
##    ha le mosse già superate in attesa, una per pausa (nessuna nella pausa
##    del patto stesso); una mossa che ha già non gli si propone;
## 7. le mosse da obiettivo (passo M7), con le soglie abbassate a GOAL_TEST
##    (solo qui) e nemici messi a mano, fermi e lontani fra loro, la squadra
##    ferma (non attacca da sola): ogni obiettivo che si conta (tagliole,
##    morti mentre bruciano, bruciature cresciute, a terra, rallentati, morti
##    sui rovi, batteria piena, carichi, corrotti, confusi) sale col colpo del
##    mostro giusto e non con quello di un altro; un nemico che ha già lo
##    stato non conta due volte; il reclutato riparte da zero; l'HUD mostra
##    l'obiettivo più vicino a finire; raggiunto l'obiettivo, la mossa (se ha
##    un file: Downpour, Thunderhead, dal passo M27 Tripwire, che la tartaruga
##    rifiuta nella stessa pausa di Downpour) va in attesa e si propone alla pausa;
##    senza file non si propone ma l'obiettivo è fatto (dal passo M27 tutti
##    quelli raggiunti qui hanno un file); registro di playtest.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Mosse a livello e da obiettivo: tutto come previsto (N controlli)."
## oppure cosa non va.
## Con -- --quit-at-end si chiude da sola. Pose (niente controlli dopo, la
## scena resta ferma lì): --pose=1 la proposta sopra le carte; --pose=2 la
## scelta della mossa da sostituire; --pose=3 la firma coi posti pieni nella
## schermata dell'evoluzione; --pose=4 le righe degli obiettivi nell'HUD.

const TEAM_FILES: PackedStringArray = ["furetto_mascherato.tres", "talpa_geode.tres", "tartaruga_cyborg.tres"]
const KEYS_MONSTER: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
## Secondi veri di attesa massima per un evento.
const WAIT_LIMIT: float = 10.0
## Secondi veri per lasciar passare il ritardo delle schermate (ACCEPT_DELAY).
const SETTLE: float = 0.45
const KILL_DAMAGE: float = 10000000.0
## Solo qui: i patti che non toccano livelli, carte e level-up.
const SAFE_OFFERS: PackedStringArray = ["patto_della_mente", "patto_della_furia", "patto_del_sangue"]
## Solo qui: la soglia degli obiettivi che si contano.
const GOAL_TEST: int = 4
## Nemici messi a mano: a questa distanza dal domatore (davanti) e fra loro
## (più del raggio della scarica e della ricerca del confuso).
const ENEMY_AHEAD: float = 8.0
const ENEMY_SPACING: float = 3.6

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
@onready var _hud: Hud = $Main/Hud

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
	# Qui si guardano le mosse: la scena dell'evoluzione e quella delle carte hanno la loro prova.
	($Main/EvolutionScene as EvolutionScene).plays = false
	($Main/CardScene as CardScene).plays = false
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
	await _test_goals()
	_finish()


# --- La squadra -------------------------------------------------------------------

func _choose_team() -> void:
	var roster: RosterData = _select.roster
	for file: String in TEAM_FILES:
		for k: int in roster.monsters.size():
			if roster.monsters[k].resource_path.get_file() == file:
				await _key(KEYS_MONSTER[k])
	await _key(KEY_Z)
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
	# Il level-up del giocatore (tasto di debug L) nel Focus aspetta (Davide, 2026-12-23).
	await _key(KEY_SPACE)
	await _key(KEY_L)
	await _wait(SETTLE)
	_check(group, "col Focus aperto carte e proposta aspettano", _time.focus_active and not _level_up_open and _screen.shown_page() == "", "carte %s, pagina %s" % [_level_up_open, _screen.shown_page()])
	# Chiuso il Focus arriva la pausa.
	await _key(KEY_SPACE)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "chiuso il Focus si aprono le carte e sopra la proposta", opened and _level_up_open and _level_up_screen._open and _learning_opens == 1, "carte %s, proposte %d" % [_level_up_open, _learning_opens])
	_check(group, "il gioco è fermo", _time.sim_speed == 0.0, "%.2f" % _time.sim_speed)
	var mole_name: String = _mole_data.name_at(0)
	_check(group, "\"%s può imparare Rend\"" % mole_name, _screen.shown_title() == "%s può imparare Rend" % mole_name, _screen.shown_title())
	var element: TypeData = rend.element_in(_mole_data, 0)
	var details: String = _screen.shown_details()
	_check(group, "elemento, cosa fa, mosse che ha (firma col rombo), 1 posto libero, ancora 1 mossa", details.contains(element.display_name) and details.contains(TechniqueInfo.describe(rend, element)) and details.contains("Ha: ◆ %s, %s" % [_mole_data.signature_moves_at(0)[0].display_name, _names(_mole_data.first_start_moves(2))]) and details.contains("1 posto libero") and details.contains("ancora 1 mossa"), details)
	_check(group, "Impara, Sostituisci e Rifiuta si possono scegliere", _eq(_screen.shown_choices(), [true, true, true]), str(_screen.shown_choices()))
	if _pose == 1:
		print("Posa: la proposta di Rend sopra le carte.")
		return false
	# Un clic dove sotto c'è una carta non la sceglie.
	var card_point: Vector2 = _level_up_screen.shown_cards()[0].get_global_rect().get_center()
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
		cards_ok = cards_ok and cards[k].contains(("◆ %s" if signature else "%s") % turtle_moves[k].display_name) and cards[k].contains("Lascia il posto")
	_check(group, "tasto 2: una carta per posto, le firme col rombo; con due firme può lasciare il posto anche una di loro", _screen.shown_page() == "sostituisci" and cards_ok and _screen.replaceable_positions() == PackedInt32Array([0, 1, 2, 3]), " / ".join(cards))
	if _pose == 2:
		print("Posa: quale mossa lascia il posto a Chomp.")
		return false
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
	_check(group, "Chomp arriva pronto (senza ricarica)", new_slot >= 0 and _squad._cooldown_left[new_slot] == 0.0, "")
	_check(group, "finite le proposte: si chiude, restano le carte e il gioco fermo", _screen.shown_page() == "" and not _moves.is_open() and _level_up_open and _time.sim_speed == 0.0, _screen.shown_page())
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: imparate e sostituite", report.contains("Mosse imparate: Rend (%s" % mole_name) and report.contains("Mosse sostituite: Chomp al posto di Caltrops (%s" % turtle_name) and report.contains("Mosse rifiutate: nessuna"), report)
	# Le carte: tasto 1, il gioco riparte.
	await _key(KEY_1)
	# Dopo la scelta chi la riceve esulta e la telecamera torna (CardScene).
	await _until(func() -> bool: return not _level_up_open and _time.sim_speed > 0.0)
	_check(group, "carta scelta: il gioco riparte, nessuna proposta in attesa", not _level_up_open and _time.sim_speed > 0.0 and _moves.pending_moves(_mole).is_empty() and _moves.pending_moves(_turtle).is_empty(), "sim_speed %.2f" % _time.sim_speed)
	return true


# --- 3. La pausa dell'evoluzione: Rifiuta -------------------------------------------------

func _test_evolution_refuse() -> void:
	var group: String = "evoluzione"
	var tail_sweep: TechniqueData = _move(_ferret_data, "Tail Sweep")
	var hot_breath: TechniqueData = _move(_ferret_data, "Hot Breath")
	var before: Array[TechniqueData] = _squad.moves_of(_ferret)
	var passive: PassiveData = _squad._passives[_ferret]
	var opens: int = _learning_opens
	_levels.add_levels(_ferret, 5)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	# Dal passo M20 Hot Breath (livello 3) ha il suo file: viene prima.
	_check(group, "furetto al livello 6: alla pausa dell'evoluzione, \"%s può imparare Hot Breath\" (livello 3)" % _ferret_data.name_at(0), opened and _evolution_open and _learning_opens == opens + 1 and _screen.shown_title() == "%s può imparare Hot Breath" % _ferret_data.name_at(0), _screen.shown_title())
	_check(group, "sotto c'è la schermata dell'evoluzione", _evolution_screen.shown_page() == "strada", _evolution_screen.shown_page())
	await _key(KEY_3)
	# In mezzo, dal livello 5, la mossa a due scheletri del furetto: rifiutata anche lei.
	var torch: TechniqueData = _move(_ferret_data, "Pass the Torch")
	await _until(func() -> bool: return _screen.shown_title().ends_with("Pass the Torch"))
	await _wait(SETTLE)
	await _key(KEY_3)
	await _until(func() -> bool: return _screen.shown_title().ends_with("Tail Sweep"))
	await _wait(SETTLE)
	_check(group, "rifiutata Hot Breath, poi \"%s può imparare Tail Sweep\" (livello 6)" % _ferret_data.name_at(0), _screen.shown_title() == "%s può imparare Tail Sweep" % _ferret_data.name_at(0) and _learning_opens == opens + 1, _screen.shown_title())
	await _key(KEY_3)
	await _frames(3)
	_check(group, "tasto 3: rifiutata anche Tail Sweep, il furetto non le impara", _eq(_squad.moves_of(_ferret), before) and _refused.size() == 3 and _refused[0][1] == hot_breath and _refused[1][1] == torch and _refused[2][1] == tail_sweep and _eq(_moves.refused_moves(_ferret), [hot_breath, torch, tail_sweep]), _names(_squad.moves_of(_ferret)))
	_check(group, "la proposta si chiude, resta l'evoluzione", _screen.shown_page() == "" and _evolution_open, "")
	await _wait(SETTLE)
	await _key(KEY_1)
	await _wait(SETTLE)
	_check(group, "scelta la strada (tasto 1): il furetto evolve, nessuna firma a questo stadio", not _evolution_open and _squad._stage[_ferret] == 1 and _eq(_squad.moves_of(_ferret), before), "%s, %s" % [_evolution_screen.shown_page(), _names(_squad.moves_of(_ferret))])
	_check(group, "e tiene la sua passiva", passive != null and _squad._passives[_ferret] == passive, "")
	# La pausa dopo non la ripropone.
	await _key(KEY_L)
	await _until(func() -> bool: return _level_up_open)
	await _wait(SETTLE)
	_check(group, "la pausa dopo (carte): Hot Breath e Tail Sweep non tornano da sole", _level_up_open and _screen.shown_page() == "" and _learning_opens == opens + 1, _screen.shown_page())
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: rifiutate", report.contains("Mosse rifiutate: Hot Breath (%s" % _ferret_data.name_at(0)) and report.contains("Tail Sweep (%s" % _ferret_data.name_at(0)), report)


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
	# La schermata dell'evoluzione: la strada, poi la firma coi posti pieni.
	var passive: PassiveData = _squad._passives[_mole]
	await _wait(SETTLE)
	await _key(KEY_1)
	await _wait(SETTLE)
	var cards: PackedStringArray = _evolution_screen.shown_cards()
	_check(group, "dopo la strada: \"Firma nuova: Undermine\", quale mossa lascia il posto", _evolution_open and _evolution_screen.shown_page() == "firma" and cards[0].contains("Firma nuova: Undermine") and cards.size() == 5, " / ".join(cards))
	_check(group, "una carta per posto, la firma Fault Line col rombo", cards.size() == 5 and cards[1].contains("◆ Fault Line") and cards[1].contains("Lascia il posto") and _evolution_screen.signature_choices() == PackedInt32Array([0, 1, 2, 3]), " / ".join(cards))
	if _pose == 3:
		print("Posa: la firma Undermine coi posti pieni.")
		return false
	await _key(KEY_ESCAPE)
	await _wait(SETTLE)
	_check(group, "Esc torna alla strada", _evolution_screen.shown_page() == "strada" and _evolution_screen.shown_cards().size() == 4 and _evolution_open, _evolution_screen.shown_page())
	await _key(KEY_ESCAPE)
	await _wait(SETTLE)
	_check(group, "Esc ancora: si resta alla strada", _evolution_screen.shown_page() == "strada" and _evolution_open, _evolution_screen.shown_page())
	await _click_at(_evolution_screen.click_point(1))
	await _wait(SETTLE)
	_check(group, "clic sulla seconda strada: di nuovo la firma", _evolution_screen.shown_page() == "firma", _evolution_screen.shown_page())
	await _click_at(_evolution_screen.click_point(3))
	await _until(func() -> bool: return not _evolution_open)
	await _frames(3)
	expected[3] = undermine
	_check(group, "clic su Rend: Undermine prende il suo posto, come firma (%s)" % _names(expected), _eq(_squad.moves_of(_mole), expected) and _squad.signatures_of(_mole).has(undermine) and not _squad.moves_of(_mole).has(rend), _names(_squad.moves_of(_mole)))
	_check(group, "la passiva è rimasta la sua", passive != null and _squad._passives[_mole] == passive, "")
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: la firma al posto di Rend", report.contains("Undermine (firma) al posto di Rend (%s" % _mole_data.name_at(0)), report)
	return true


# --- 5. Niente doppioni ----------------------------------------------------------------------

func _test_no_duplicates() -> void:
	var group: String = "doppioni"
	var fan: TechniqueData = _move(_ferret_data, "Fan the Flames")
	var lava_flow: TechniqueData = _move(_ferret_data, "Lava Flow")
	var run: TechniqueData = _move(_ferret_data, "Hit and Run")
	var draft: TechniqueData = _move(_ferret_data, "Backdraft")
	_levels.add_levels(_ferret, 5)
	await _frames(3)
	_check(group, "furetto al livello 11: Hit and Run (7), Backdraft (8), Lava Flow (9) e Fan the Flames (11) in attesa (Hot Breath e Tail Sweep, rifiutate, no)", _levels.level_of(_ferret) == 11 and _eq(_moves.pending_moves(_ferret), [run, draft, lava_flow, fan]), _names(_moves.pending_moves(_ferret)))
	_levels.remove_levels(_ferret, 8)
	_levels.add_levels(_ferret, 8)
	await _frames(3)
	_check(group, "livelli persi e ripresi: niente di nuovo, ognuna una volta sola", _levels.level_of(_ferret) == 11 and _eq(_moves.pending_moves(_ferret), [run, draft, lava_flow, fan]), _names(_moves.pending_moves(_ferret)))
	_check(group, "la talpa (livello 9) e la tartaruga non hanno niente in attesa", _moves.pending_moves(_mole).is_empty() and _moves.pending_moves(_turtle).is_empty() and _screen.shown_page() == "", "")


# --- 6. Il patto e il reclutato ---------------------------------------------------------------

func _test_pact_and_recruit() -> void:
	var group: String = "patto"
	# Come a riserva piena (R5): il patto chiede chi lasciare e il nuovo prende
	# il suo posto in campo. Il caso col posto libero è in test_reserve_pact.
	var reserve: ReserveSystem = $Main/Reserve
	reserve._places = 0
	reserve._announce()
	var fan: TechniqueData = _move(_ferret_data, "Fan the Flames")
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
	# Prima Hit and Run (livello 7), poi Backdraft (8) e Lava Flow (9): rifiutate.
	_check(group, "E apre il patto e sopra la proposta: \"%s può imparare Hit and Run\"" % _ferret_data.name_at(1), _screen.shown_title() == "%s può imparare Hit and Run" % _ferret_data.name_at(1), _screen.shown_title())
	await _key(KEY_3)
	await _until(func() -> bool: return _screen.shown_title().ends_with("Backdraft"))
	await _wait(SETTLE)
	_check(group, "rifiutata, poi \"%s può imparare Backdraft\"" % _ferret_data.name_at(1), _screen.shown_title() == "%s può imparare Backdraft" % _ferret_data.name_at(1), _screen.shown_title())
	await _key(KEY_3)
	await _until(func() -> bool: return _screen.shown_title().ends_with("Lava Flow"))
	await _wait(SETTLE)
	_check(group, "rifiutata, poi \"%s può imparare Lava Flow\"" % _ferret_data.name_at(1), opened and _pact_open and _learning_opens == opens + 1 and _screen.shown_title() == "%s può imparare Lava Flow" % _ferret_data.name_at(1), _screen.shown_title())
	await _key(KEY_3)
	await _until(func() -> bool: return _screen.shown_title().ends_with("Fan the Flames"))
	await _wait(SETTLE)
	_check(group, "rifiutata Lava Flow, poi \"%s può imparare Fan the Flames\"" % _ferret_data.name_at(1), _screen.shown_title() == "%s può imparare Fan the Flames" % _ferret_data.name_at(1) and _learning_opens == opens + 1, _screen.shown_title())
	await _click_at(_screen.click_point(0))
	await _frames(3)
	var expected: Array[TechniqueData] = ferret_before.duplicate()
	expected.append(fan)
	_check(group, "clic su Impara: il furetto impara Fan the Flames", _eq(_squad.moves_of(_ferret), expected) and _screen.shown_page() == "", _names(_squad.moves_of(_ferret)))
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
	# La pagina delle mosse del reclutato (M30): lascia la prima, prende la terza.
	var on_moves: bool = await _until(func() -> bool: return _pact_screen.shown_page() == "mosse")
	var start_choices: Array[TechniqueData] = _mole_data.start_move_choices()
	_check(group, "poi la pagina delle mosse del reclutato, già scelte le prime 2, nessuna proposta sopra", on_moves and _replaced.is_empty() and _eq(_pact_screen.picked_moves(), [start_choices[0], start_choices[1]]) and _screen.shown_page() == "" and _learning_opens == opens, _names(_pact_screen.picked_moves()))
	await _key(KEY_Q)
	await _key(KEY_R)
	var chosen: Array[TechniqueData] = [start_choices[1], start_choices[2]]
	_check(group, "Q e R: %s" % _names(chosen), _eq(_pact_screen.picked_moves(), chosen), _names(_pact_screen.picked_moves()))
	await _key(KEY_ENTER)
	await _until(func() -> bool: return not _replaced.is_empty())
	_check(group, "la talpa lascia il posto a una talpa nuova al livello %d" % level, _replaced.size() == 1 and _replaced[0][0] == _mole and _replaced[0][1] == _mole_data and _replaced[0][2] == level, str(_replaced))
	var arrived_with: Array[TechniqueData] = _mole_data.signature_moves_at(0)
	arrived_with.append_array(chosen)
	_check(group, "il reclutato arriva con la firma e le mosse scelte: %s" % _names(arrived_with), _eq(_squad.moves_of(_mole), arrived_with), _names(_squad.moves_of(_mole)))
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
	# La strada, poi la firma Undermine coi posti pieni: lascia il posto la prima di catalogo.
	await _wait(SETTLE)
	await _key(KEY_1)
	await _wait(SETTLE)
	var choices: PackedInt32Array = _evolution_screen.signature_choices()
	_check(group, "evoluzione del reclutato: posti pieni, si sceglie chi lascia il posto a Undermine", _evolution_screen.shown_page() == "firma" and choices.size() == 4, _evolution_screen.shown_page())
	choices = choices.slice(1)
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
	await _until(func() -> bool: return not _level_up_open and _time.sim_speed > 0.0)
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
	await _until(func() -> bool: return not _level_up_open and _time.sim_speed > 0.0)
	_check(group, "fine: il gioco va avanti", _time.sim_speed > 0.0 and not _moves.is_open(), "")


# --- 7. Le mosse da obiettivo ------------------------------------------------------------------

func _test_goals() -> void:
	var group: String = "obiettivi"
	# Solo qui: la squadra ferma, niente esperienza ai mostri, soglie basse.
	_squad.set_process(false)
	var level_config: MonsterLevelsConfig = _levels.config.duplicate() as MonsterLevelsConfig
	level_config.xp_per_enemy = 0.0
	_levels.config = level_config
	# Due conti che dal passo N7 nessun mostro usa: si provano lo stesso.
	GoalSamples.give_thunderhead(_roster("lemure.tres"))
	GoalSamples.give_coup_de_grace(_roster("tartaruga_cyborg.tres"))
	for data: MonsterData in _select.roster.monsters:
		for entry: MoveEntry in data.goal_moves:
			if MovesSystem.COUNTED_GOALS.has(entry.goal):
				entry.goal_count = GOAL_TEST
	_kill_all()
	await _frames(3)
	var furetto: MonsterData = _roster("furetto_mascherato.tres")
	var talpa: MonsterData = _roster("talpa_geode.tres")
	var tartaruga: MonsterData = _roster("tartaruga_cyborg.tres")
	var medusa: MonsterData = _roster("medusa_ciclope.tres")
	var lumaca: MonsterData = _roster("lumaca_felce.tres")
	var lemure: MonsterData = _roster("lemure.tres")
	var tasso: MonsterData = _roster("tasso_occhi.tres")
	var colibri: MonsterData = _roster("colibri_vortice.tres")
	var slot_a: int = _ferret
	var slot_b: int = _mole
	var slot_c: int = _turtle
	var reached: Array = []  # [slot, riga]
	_moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: reached.append([monster, entry]))
	# Si parte puliti: furetto e talpa nuovi, al livello 1.
	_squad.replace_monster(slot_a, furetto, 1, null)
	_squad.replace_monster(slot_b, talpa, 1, null)
	await _frames(2)
	# Dal passo M12 si conta anche l'ardore al massimo (Powder Keg), che è la
	# prima riga della lista del furetto: a pari merito l'HUD mostra quella.
	_check(group, "furetto e talpa reclutati da capo: conti a zero, HUD (a pari merito il primo della lista) \"Ardore al massimo 0/%d → Powder Keg\" e \"A terra 0/%d → Upheaval\"" % [GOAL_TEST, GOAL_TEST], _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING) == 0 and _moves.goal_count(slot_b, MoveEntry.Goal.ENEMIES_KNOCKED_DOWN) == 0 and _hud.shown_goal(slot_a) == "Ardore al massimo 0/%d → Powder Keg" % GOAL_TEST and _hud.shown_goal(slot_b) == "A terra 0/%d → Upheaval" % GOAL_TEST, "%s | %s" % [_hud.shown_goal(slot_a), _hud.shown_goal(slot_b)])

	# Tartaruga: le tagliole; poi una tartaruga nuova riparte da zero.
	var points: PackedVector2Array = _place(3)
	var before: int = _moves.goal_count(slot_c, MoveEntry.Goal.TRAP_CATCHES)
	_hit(points[0], _trap(slot_c))
	_hit(points[1], _trap(slot_c))
	_hit(points[2], _trap(slot_b))
	await _frames(2)
	_check(group, "tagliole: 2 della tartaruga contano, quella della talpa no", _moves.goal_count(slot_c, MoveEntry.Goal.TRAP_CATCHES) == before + 2 and _hud.shown_goal(slot_c) == "Tagliole %d/%d → Tripwire" % [before + 2, GOAL_TEST], _hud.shown_goal(slot_c))
	_squad.replace_monster(slot_c, tartaruga, 1, null)
	await _frames(2)
	_check(group, "una tartaruga nuova (patto) riparte da zero: \"Tagliole 0/%d\"" % GOAL_TEST, _moves.goal_count(slot_c, MoveEntry.Goal.TRAP_CATCHES) == 0 and _hud.shown_goal(slot_c) == "Tagliole 0/%d → Tripwire" % GOAL_TEST, _hud.shown_goal(slot_c))
	_kill_all()
	await _frames(2)
	points = _place(5)
	for k: int in GOAL_TEST:
		_hit(points[k], _trap(slot_c))
	await _frames(2)
	var trap_entry: MoveEntry = _goal_entry(tartaruga, MoveEntry.Goal.TRAP_CATCHES)
	# Dal passo M27 Tripwire ha il suo file: raggiunto l'obiettivo va in attesa.
	_check(group, "%d tagliole: obiettivo raggiunto, Tripwire in attesa" % GOAL_TEST, _moves.goal_count(slot_c, MoveEntry.Goal.TRAP_CATCHES) == GOAL_TEST and _reached_has(reached, slot_c, trap_entry) and _eq(_moves.pending_moves(slot_c), [trap_entry.move]), _names(_moves.pending_moves(slot_c)))
	_hit(points[4], _trap(slot_c))
	await _frames(2)
	# Dal passo M15 si conta anche l'altro obiettivo della tartaruga (i morsi
	# di Clamp Down su chi è all'amo): l'HUD passa a quello.
	_check(group, "raggiunto una volta sola; l'HUD non lo mostra più e passa all'altro: \"Morsi all'amo 0/%d\"" % GOAL_TEST, _moves.goal_count(slot_c, MoveEntry.Goal.TRAP_CATCHES) == GOAL_TEST and _reached_count(reached, slot_c) == 1 and _hud.shown_goal(slot_c) == "Morsi all'amo 0/%d → Coup de Grâce" % GOAL_TEST, _hud.shown_goal(slot_c))
	_kill_all()
	await _frames(3)

	# Furetto: morti mentre bruciano (la bruciatura è sua).
	points = _place(5)
	for k: int in 3:
		_hit(points[k], _burn(slot_a, false))
	_hit(points[3], _burn(slot_b, false))
	_hit(points[0], _kill(-1, null))
	_hit(points[3], _kill(-1, null))
	await _frames(3)
	_check(group, "morto mentre brucia (fuoco del furetto, colpo di nessuno): conta; quello che bruciava per la talpa no", _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING) == 1, "%d" % _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING))
	_check(group, "l'HUD mostra la più vicina a finire, \"Morti nel fuoco 1/%d → Wildfire\"" % GOAL_TEST, _hud.shown_goal(slot_a) == "Morti nel fuoco 1/%d → Wildfire" % GOAL_TEST, _hud.shown_goal(slot_a))
	_hit(points[1], _kill(-1, null))
	_hit(points[2], _kill(-1, null))
	_hit(points[4], _kill(-1, null))
	await _frames(3)
	_check(group, "altri 2 morti mentre bruciano (e uno che non bruciava): 3/%d" % GOAL_TEST, _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING) == 3, "%d" % _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING))
	points = _place(1)
	_hit(points[0], _burn(slot_a, false))
	_hit(points[0], _kill(slot_b, null))
	await _frames(3)
	# Resta l'ardore al massimo (Powder Keg, dal passo M12): l'HUD passa a quello.
	# Wildfire ha il suo file dal passo M20: in attesa. (Fan the Flames dal passo
	# N7 si impara al livello 11.)
	var wildfire: TechniqueData = _goal_entry(furetto, MoveEntry.Goal.KILLS_WHILE_BURNING).move
	_check(group, "il quarto (ucciso dalla talpa, ma bruciava per il furetto): Wildfire raggiunto e in attesa, HUD sull'obiettivo che resta (\"Ardore al massimo 0/%d → Powder Keg\")" % GOAL_TEST, _moves.goal_count(slot_a, MoveEntry.Goal.KILLS_WHILE_BURNING) == GOAL_TEST and _reached_has(reached, slot_a, _goal_entry(furetto, MoveEntry.Goal.KILLS_WHILE_BURNING)) and wildfire != null and _eq(_moves.pending_moves(slot_a), [wildfire]) and _hud.shown_goal(slot_a) == "Ardore al massimo 0/%d → Powder Keg" % GOAL_TEST, "%s | %s" % [_names(_moves.pending_moves(slot_a)), _hud.shown_goal(slot_a)])
	_kill_all()
	await _frames(3)

	# Talpa: a terra (solo i deboli all'elemento del colpo).
	points = _place(4)
	var weak: TypeData = _weak_type()
	_hit(points[0], _knock(slot_b, weak))
	_hit(points[1], _knock(slot_b, weak))
	_hit(points[2], _knock(slot_a, weak))
	_hit(points[0], _knock(slot_b, weak))
	await _frames(2)
	_check(group, "a terra: 2 della talpa; quello del furetto no, e chi è già a terra non conta di nuovo", _moves.goal_count(slot_b, MoveEntry.Goal.ENEMIES_KNOCKED_DOWN) == 2 and _hud.shown_goal(slot_b) == "A terra 2/%d → Upheaval" % GOAL_TEST, _hud.shown_goal(slot_b))
	_kill_all()
	await _frames(3)

	# Medusa al posto del furetto: rallentati, poi Downpour alla pausa.
	_squad.replace_monster(slot_a, medusa, 1, null)
	await _frames(2)
	var downpour: TechniqueData = _move(medusa, "Downpour")
	points = _place(5)
	for k: int in 3:
		_hit(points[k], _slow(slot_a))
	await _frames(2)
	var slowed_ok: bool = _moves.goal_count(slot_a, MoveEntry.Goal.ENEMIES_SLOWED) == 3 and _hud.shown_goal(slot_a) == "Rallenta 3/%d → Downpour" % GOAL_TEST
	for k: int in 3:
		_hit(points[k], _slow(slot_a))
	_hit(points[3], _slow(slot_b))
	await _frames(2)
	_check(group, "medusa: 3 rallentati (\"Rallenta 3/%d → Downpour\"); di nuovo gli stessi non contano, quello della talpa no" % GOAL_TEST, slowed_ok and _moves.goal_count(slot_a, MoveEntry.Goal.ENEMIES_SLOWED) == 3, _hud.shown_goal(slot_a))
	_hit(points[4], _slow(slot_a))
	await _frames(2)
	_check(group, "il quarto: obiettivo raggiunto, Downpour in attesa, niente proposta prima della pausa", _reached_has(reached, slot_a, _goal_entry(medusa, MoveEntry.Goal.ENEMIES_SLOWED)) and _eq(_moves.pending_moves(slot_a), [downpour]) and not _moves.is_open() and _time.sim_speed > 0.0, _names(_moves.pending_moves(slot_a)))
	_kill_all()
	await _frames(3)
	var medusa_moves: Array[TechniqueData] = _squad.moves_of(slot_a)
	await _key(KEY_L)
	var opened: bool = await _until(func() -> bool: return _screen.shown_page() == "proposta")
	await _wait(SETTLE)
	_check(group, "alla pausa delle carte: \"%s può imparare Downpour\"" % medusa.name_at(0), opened and _level_up_open and _screen.shown_title() == "%s può imparare Downpour" % medusa.name_at(0), _screen.shown_title())
	await _key(KEY_1)
	await _frames(3)
	medusa_moves.append(downpour)
	_check(group, "Impara: la medusa ha Downpour", _eq(_squad.moves_of(slot_a), medusa_moves), _names(_squad.moves_of(slot_a)))
	# Dal passo M27 Tripwire ha il suo file: nella stessa pausa si propone
	# anche alla tartaruga (in attesa dall'obiettivo delle tagliole). Rifiutata.
	var tripwire: TechniqueData = trap_entry.move
	var tripwire_open: bool = await _until(func() -> bool: return _screen.shown_title().ends_with("Tripwire"))
	await _wait(SETTLE)
	_check(group, "poi, nella stessa pausa, \"%s può imparare Tripwire\" (posti pieni)" % tartaruga.name_at(0), tripwire_open and _screen.shown_title() == "%s può imparare Tripwire" % tartaruga.name_at(0) and _eq(_screen.shown_choices(), [false, true, true]), "%s | %s" % [_screen.shown_title(), _screen.shown_details()])
	await _key(KEY_3)
	await _frames(3)
	_check(group, "tasto 3: Tripwire rifiutata, niente più in attesa", _eq(_moves.refused_moves(slot_c), [tripwire]) and _moves.pending_moves(slot_c).is_empty() and _screen.shown_page() == "", _names(_moves.pending_moves(slot_c)))
	await _wait(SETTLE)
	await _key(KEY_1)
	await _until(func() -> bool: return not _level_up_open)

	# Lumaca al posto della talpa: morti sui suoi rovi (scia e Bramble Patch).
	_squad.replace_monster(slot_b, lumaca, 1, null)
	await _frames(2)
	points = _place(5)
	_hit(points[0], _kill(slot_b, null))
	_hit(points[1], _kill(slot_b, _move(lumaca, "Bramble Patch")))
	_hit(points[2], _kill(slot_b, _move(lumaca, "Spore Burst")))
	_hit(points[3], _kill(slot_a, null))
	await _frames(3)
	_check(group, "lumaca: contano la scia e Bramble Patch, non Spore Burst né i colpi della medusa (\"Morti sui rovi 2/%d → Sproutlings\")" % GOAL_TEST, _moves.goal_count(slot_b, MoveEntry.Goal.BRAMBLE_KILLS) == 2 and _hud.shown_goal(slot_b) == "Morti sui rovi 2/%d → Sproutlings" % GOAL_TEST, _hud.shown_goal(slot_b))
	_kill_all()
	await _frames(3)

	# Lemure al posto della tartaruga: batteria piena e carichi.
	_squad.replace_monster(slot_c, lemure, 1, null)
	await _frames(2)
	for k: int in lemure.battery_sparks:
		_squad._charge_battery(slot_c, lemure)
	await _frames(2)
	var battery_ok: bool = _moves.goal_count(slot_c, MoveEntry.Goal.BATTERY_FULL) == 1 and _hud.shown_goal(slot_c) == "Batteria piena 1/%d → Overclock" % GOAL_TEST
	points = _place(5)
	_hit(points[0], _charge(slot_c))
	_hit(points[1], _charge(slot_c))
	_hit(points[2], _charge(slot_a))
	await _frames(2)
	_check(group, "lemure: batteria piena 1 volta, poi 2 carichi suoi (non quello della medusa): l'HUD passa a \"Carica 2/%d → Thunderhead\"" % GOAL_TEST, battery_ok and _moves.goal_count(slot_c, MoveEntry.Goal.ENEMIES_CHARGED) == 2 and _hud.shown_goal(slot_c) == "Carica 2/%d → Thunderhead" % GOAL_TEST, _hud.shown_goal(slot_c))
	_hit(points[3], _charge(slot_c))
	_hit(points[4], _charge(slot_c))
	await _frames(2)
	_check(group, "4 carichi: Thunderhead in attesa; l'HUD torna alla batteria", _eq(_moves.pending_moves(slot_c), [_move(lemure, "Thunderhead")]) and _hud.shown_goal(slot_c) == "Batteria piena 1/%d → Overclock" % GOAL_TEST, "%s | %s" % [_names(_moves.pending_moves(slot_c)), _hud.shown_goal(slot_c)])
	_kill_all()
	await _frames(3)

	# Tasso al posto della medusa: corrotti (lo stato). Colibrì al posto della lumaca: confusi.
	_squad.replace_monster(slot_a, tasso, 1, null)
	_squad.replace_monster(slot_b, colibri, 1, null)
	await _frames(2)
	points = _place(4)
	_hit(points[0], _corrupt(slot_a))
	_hit(points[1], _corrupt(slot_a))
	_hit(points[0], _corrupt(slot_a))
	_hit(points[2], _corrupt(slot_b))
	await _frames(2)
	_check(group, "tasso: 2 corrotti (lo stato), di nuovo lo stesso non conta, quello del colibrì no: \"Corrompi 2/%d → Shadow Brood\"" % GOAL_TEST, _moves.goal_count(slot_a, MoveEntry.Goal.ENEMIES_CORRUPTED) == 2 and _hud.shown_goal(slot_a) == "Corrompi 2/%d → Shadow Brood" % GOAL_TEST, _hud.shown_goal(slot_a))
	_hit(points[3], _confuse(slot_b))
	_hit(points[1], _confuse(slot_a))
	await _frames(2)
	_check(group, "colibrì: 1 confuso suo (non quello del tasso): \"Confondi 1/%d → Dust Devil\"" % GOAL_TEST, _moves.goal_count(slot_b, MoveEntry.Goal.ENEMIES_CONFUSED) == 1 and _hud.shown_goal(slot_b) == "Confondi 1/%d → Dust Devil" % GOAL_TEST, _hud.shown_goal(slot_b))
	# Dal passo M27 anche Tripwire ha il suo file: nessuno degli obiettivi
	# raggiunti qui dice più "la mossa non c'è ancora".
	var report: String = _log._build_report(true, 10.0)
	_check(group, "registro di playtest: gli obiettivi raggiunti", report.contains("Obiettivi raggiunti: ") and report.contains("%d nemici presi dalle tagliole → Tripwire (%s" % [GOAL_TEST, tartaruga.name_at(0)]) and report.contains("%d nemici rallentati → Downpour (%s" % [GOAL_TEST, medusa.name_at(0)]) and report.contains("%d nemici morti mentre bruciano → Wildfire" % GOAL_TEST) and not report.contains("la mossa non c'è ancora") and report.contains("→ Thunderhead"), report)
	if _pose == 4:
		print("Posa: le righe degli obiettivi nell'HUD.")
		_quit_at_end = false


# Il mostro del roster che sta nel file file.
func _roster(file: String) -> MonsterData:
	for data: MonsterData in _select.roster.monsters:
		if data.resource_path.get_file() == file:
			return data
	push_error("Mostro %s non trovato" % file)
	return null


func _goal_entry(data: MonsterData, goal: MoveEntry.Goal) -> MoveEntry:
	for entry: MoveEntry in data.goal_moves:
		if entry.goal == goal:
			return entry
	return null


func _reached_has(reached: Array, slot: int, entry: MoveEntry) -> bool:
	for item: Array in reached:
		if item[0] == slot and item[1] == entry:
			return true
	return false


func _reached_count(reached: Array, slot: int) -> int:
	return reached.filter(func(item: Array) -> bool: return item[0] == slot).size()


# Una specie comune (non élite) e un elemento a cui è debole.
func _plain_kind() -> int:
	for k: int in _horde.enemy_types.size():
		var kind: EnemyData = _horde.enemy_types[k]
		if kind != null and not kind.elite and _horde._kind_weak_bits[k] != 0:
			return k
	return 0


func _weak_type() -> TypeData:
	var bits: int = _horde._kind_weak_bits[_plain_kind()]
	for element: Variant in _horde._type_bit:
		if bits & int(_horde._type_bit[element]) != 0:
			return element as TypeData
	return null


# count nemici fermi (inchiodati per sempre) in fila davanti al domatore,
# lontani fra loro: dove sono.
func _place(count: int) -> PackedVector2Array:
	var tamer_at: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z)
	var points: PackedVector2Array = PackedVector2Array()
	var first: int = _horde._count
	_horde.spawn(count, _plain_kind())
	for k: int in count:
		var i: int = first + k
		var point: Vector2 = tamer_at + Vector2((k - (count - 1) * 0.5) * ENEMY_SPACING, ENEMY_AHEAD)
		_horde._pos[i] = point
		_horde._knock[i] = Vector2.ZERO
		_horde._pin_left[i] = INF
		points.append(point)
	return points


# Toglie tutti i nemici (un colpo senza autore e senza stati).
func _kill_all() -> void:
	var tamer_at: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, tamer_at, tamer_at, 1000.0, _kill(-1, null, false))


func _hit(point: Vector2, attack: AttackInfo) -> void:
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.3, attack)


# Un colpo senza danno, senza segno e senza elemento, del mostro source.
func _bare(source: int) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = source
	return attack


func _kill(source: int, technique: TechniqueData, single: bool = true) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.damage = KILL_DAMAGE
	attack.technique = technique
	attack.single_target = single
	return attack


func _trap(source: int) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.pin_seconds = 3.0
	return attack


func _burn(source: int, grows: bool) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.burn_damage_per_second = 0.001
	attack.burn_seconds = 60.0
	attack.burn_grows = grows
	return attack


func _knock(source: int, element: TypeData) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.001, element, true)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = source
	return attack


func _slow(source: int) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.slow_fraction = 0.3
	attack.slow_seconds = 60.0
	return attack


func _charge(source: int) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.charge_seconds = 60.0
	return attack


func _corrupt(source: int) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.corrupt_seconds = 60.0
	return attack


func _confuse(source: int) -> AttackInfo:
	var attack: AttackInfo = _bare(source)
	attack.confuse_seconds = 60.0
	return attack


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
		print("Mosse a livello e da obiettivo: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Mosse a livello e da obiettivo: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - %s" % line)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)

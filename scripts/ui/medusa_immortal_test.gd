extends CanvasLayer
## Scena di prova del passo M18 del piano delle mosse: la medusa, la medusa
## immortale. Squadra: il colibrì (slot 0, fermo: i suoi attacchi base non
## partono) e la medusa (slot 1: chi salva il domatore non è per forza il
## primo). La medusa parte con la sua firma Transfix e con Ripple e Water Jet
## (set_start_moves).
## Controlla:
## 1. i dati: la medusa salva il domatore dallo stadio 3, lo lascia con metà
##    degli HP e ricresce a metà delle condizioni; Ritorno veloce e Abbraccio
##    al posto di Acqua viva e Padrona dell'acqua; Transfix e Maelstrom più
##    forti con lo stadio (anche nella riga della lista del Focus); la riga
##    dell'obiettivo "tornare polipo" (Ebb Tide, col suo file dal passo M21);
## 2. stadio 1 e 2 (evoluzione vera): nessuno salva il domatore, niente
##    bagliore; Transfix e Maelstrom con i numeri dello stadio, anche nel
##    colpo vero del combattimento e nello stordimento dell'orda;
## 3. stadio 3: il domatore sa che lei lo salva (segnale, con la quota di HP
##    e l'Abbraccio della passiva), l'HUD lo dice, il bagliore si accende;
##    carte su Ripple e Maelstrom;
## 4. il salvataggio con Ritorno veloce: il colpo che lo ucciderebbe lo lascia
##    con metà degli HP; la medusa torna Gocciolo (slot giusto, il colibrì non
##    cambia), perde Maelstrom con la sua carta (il posto resta libero), tiene
##    Ripple con la sua carta e Water Jet; Transfix come allo stadio 1;
##    l'obiettivo di Ebb Tide è raggiunto ed Ebb Tide va in attesa (una volta);
##    nessun Abbraccio; non lo salva più;
## 5. ricresce a un quarto delle condizioni (Ritorno veloce): stadio 2 dopo 1
##    livello, Maelstrom torna senza carte, stadio 3 dopo 25 risucchiati (con
##    24 no); di nuovo pronta, con l'Abbraccio;
## 6. il salvataggio con l'Abbraccio, da un nemico vero dell'orda: per 3 s
##    nessun colpo lo tocca e il domatore cambia colore; ricresce a metà;
##    l'obiettivo non conta due volte; finito l'Abbraccio, da polipo non lo
##    salva più: il colpo dopo lo uccide.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Medusa immortale: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono (inchiodati, tranne quello che colpisce il domatore), e tiene fermi
## gli attacchi base dei due mostri. Gli HP del domatore li decide la prova.
##
## -- --pose=1: niente prove, la medusa allo stadio 3 col bagliore, poi salva
## il domatore (che si colora mentre lo avvolge), torna polipo e ricresce,
## ripetuto, per guardarla.

const COLIBRI: int = 0
const MEDUSA: int = 1
const TRANSFIX: TechniqueData = preload("res://data/moves/signatures/transfix.tres")
const MAELSTROM: TechniqueData = preload("res://data/moves/signatures/maelstrom.tres")
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")
const WATER_JET: TechniqueData = preload("res://data/moves/water/water_jet.tres")
const EBB_TIDE: TechniqueData = preload("res://data/moves/water/ebb_tide.tres")
## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 5.0
## Gli HP massimi del domatore nelle prove del salvataggio, e quelli che ha
## prima del colpo.
const TAMER_HP: int = 1000
const TAMER_HP_BEFORE: int = 100
## Un colpo che uccide di sicuro.
const KILL_DAMAGE: float = 100000000.0
## Il nemico di Transfix: a tanto dalla medusa, dalla parte opposta al domatore.
const GAZE_TARGET_DISTANCE: float = 3.5
## Il nemico che colpisce il domatore: a tanto da lui, e il suo colpo.
const BITER_DISTANCE: float = 0.8
const BITER_DAMAGE: float = 1000000.0
## Quando guardare il colore del domatore avvolto (dopo il lampo del colpo).
const EMBRACE_COLOR_AFTER: float = 0.45

static var _quit_at_end: bool = false
static var _pose: int = 0

## Colibrì, medusa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var moves: MovesSystem
@export var hud: Hud

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _time: float = 0.0
var _label: Label
var _current: String = ""
var _offered: bool = false
var _evolved_how: String = ""
var _level: int = 1  # il livello della medusa come lo dice la prova all'Evoluzione

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _areas: Array = []  # dal combattimento: [frame, forma, a, b, misura, colpo]
var _rescue_info: Array = []  # dalla squadra: [frame, soccorritore, quota di HP, abbraccio]
var _saved: Array = []  # dalla squadra: [frame, mostro, stadio, ricrescita]
var _rescued: Array = []  # dal domatore: [frame, soccorritore]
var _died: Array = []  # dal domatore: frame
var _damaged: Array = []  # dal domatore: [frame, quanto]
var _goals: Array = []  # [frame, mostro, riga]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[MEDUSA]
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		_launches[slot] = [_time, origin, a, b, Engine.get_process_frames()])
	squad.tamer_rescue_changed.connect(func(rescuer: int, hp_fraction: float, embrace_seconds: float) -> void:
		_rescue_info.append([Engine.get_process_frames(), rescuer, hp_fraction, embrace_seconds]))
	squad.tamer_saved.connect(func(monster: int, stage: int, regrowth: float) -> void:
		_saved.append([Engine.get_process_frames(), monster, stage, regrowth]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, b, size, attack]))
	tamer.rescued.connect(func(rescuer: int) -> void: _rescued.append([Engine.get_process_frames(), rescuer]))
	tamer.died.connect(func() -> void: _died.append(Engine.get_process_frames()))
	tamer.damaged.connect(func(amount: int) -> void: _damaged.append([Engine.get_process_frames(), amount]))
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([Engine.get_process_frames(), monster, entry]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	evolution.evolved.connect(func(_monster: int, _stage: int, _old: String, _new: String, how: String) -> void: _evolved_how = how)
	# Finché non si prova il salvataggio il domatore ha tanti HP.
	tamer.data.max_hp = 100000
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(MEDUSA, [RIPPLE, WATER_JET] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	# Attacchi base fermi: il loro prossimo colpo non arriva mai.
	if squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			squad._attack_timer[m] = INF
	var shown: String = _names[MEDUSA] if _names.size() > MEDUSA else ""
	_label.text = "Medusa immortale: %s\n%s\n%s\nDomatore: %d HP" % [shown, _current, evolution.progress_text(MEDUSA), tamer.hp]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Medusa immortale: squadra %s, %s." % [squad_members[COLIBRI].name_at(0), _data.name_at(0)])
	await _wait(1.0)
	_test_data()
	await _test_stage_1()
	await _test_stage_2()
	await _test_stage_3()
	await _test_first_rescue()
	await _test_regrowth()
	await _test_embrace_rescue()
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Medusa immortale: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Medusa immortale: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. I dati -------------------------------------------------------------------

func _test_data() -> void:
	_current = "dati"
	var group: String = "dati"
	_check(group, "la medusa salva il domatore dallo stadio 3, lo lascia con metà degli HP e ricresce a metà delle condizioni", _data.rescue_from_stage == 3 and _near(_data.rescue_hp_fraction, 0.5) and _near(_data.regrowth_factor, 0.5), "dallo stadio %d, HP %.2f, ricrescita %.2f" % [_data.rescue_from_stage, _data.rescue_hp_fraction, _data.regrowth_factor])
	_check(group, "gli altri mostri non salvano nessuno", squad_members[COLIBRI].rescue_from_stage == 0, "colibrì: %d" % squad_members[COLIBRI].rescue_from_stage)
	var passives: Array[PassiveData] = _data.passives_at(2)
	var ok: bool = passives.size() == 2 and passives[0].display_name == "Ritorno veloce" and passives[0].effect == PassiveData.Effect.FAST_RETURN and _near(passives[0].multiplier, 2.0) and passives[1].display_name == "Abbraccio" and passives[1].effect == PassiveData.Effect.EMBRACE and _near(passives[1].seconds, 3.0)
	var described: PackedStringArray = PackedStringArray()
	for p: PassiveData in passives:
		described.append("%s (%d)" % [p.display_name, p.effect])
	_check(group, "stadio 3: Ritorno veloce (x2, effetto %d) e Abbraccio (3 s, effetto %d)" % [PassiveData.Effect.FAST_RETURN, PassiveData.Effect.EMBRACE], ok, ", ".join(described))
	_check(group, "Transfix più forte con lo stadio: x1, x1.25, x1.5", _near(TRANSFIX.stage_factor(0), 1.0) and _near(TRANSFIX.stage_factor(1), 1.25) and _near(TRANSFIX.stage_factor(2), 1.5), str(TRANSFIX.stage_strength))
	_check(group, "Maelstrom più forte allo stadio 3: x1, x1, x1.4", _near(MAELSTROM.stage_factor(0), 1.0) and _near(MAELSTROM.stage_factor(1), 1.0) and _near(MAELSTROM.stage_factor(2), 1.4), str(MAELSTROM.stage_strength))
	_check(group, "le mosse di catalogo no (Ripple, Water Jet)", RIPPLE.stage_strength.is_empty() and WATER_JET.stage_strength.is_empty() and _near(RIPPLE.stage_factor(2), 1.0), "")
	_check(group, "la riga della lista del Focus: \"più forte con lo stadio (fino a x1.5)\"", TechniqueInfo.describe(TRANSFIX).contains("più forte con lo stadio (fino a x1.5)") and TechniqueInfo.describe(MAELSTROM).contains("più forte con lo stadio (fino a x1.4)") and not TechniqueInfo.describe(RIPPLE).contains("stadio"), TechniqueInfo.describe(TRANSFIX))
	var entry: MoveEntry = _goal_entry()
	_check(group, "l'obiettivo \"tornare polipo\" una volta → Ebb Tide (col suo file dal passo M21) e si conta", entry != null and entry.goal_count == 1 and entry.planned_name == "Ebb Tide" and entry.move == EBB_TIDE and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.TAMER_SAVED), "riga: %s" % (entry.planned_name if entry != null else "nessuna"))


# --- 2. Stadi 1 e 2 ----------------------------------------------------------------

func _test_stage_1() -> void:
	_current = "stadio 1"
	var group: String = "stadio 1"
	_check(group, "parte con Transfix, Ripple e Water Jet", _same(squad.moves_of(MEDUSA), [TRANSFIX, RIPPLE, WATER_JET]), _moves_text(MEDUSA))
	_check(group, "nessuno salva il domatore: il domatore lo sa dalla squadra (-1)", squad.rescuing_monster() == -1 and not _rescue_info.is_empty() and _rescue_info[-1][1] == -1 and tamer._rescuer == -1, "segnali: %s" % str(_rescue_info))
	_check(group, "niente bagliore", not _glow_visible(), "")
	_check(group, "l'HUD dice \"Evolve: Liv. %d\"" % _data.stages[1].evolution_level, _hud_evolution() == "Evolve: Liv. %d" % _data.stages[1].evolution_level, _hud_evolution())
	_check_strength(group, 0)
	await _test_gaze_in_world(group, 0)


func _test_stage_2() -> void:
	_current = "stadio 2"
	var group: String = "stadio 2"
	await _evolve_by_level(_data.stages[1].evolution_level, 0)
	_check(group, "si chiama %s, Maelstrom nel quarto posto" % _data.name_at(1), _medusa_name() == _data.name_at(1) and _same(squad.moves_of(MEDUSA), [TRANSFIX, RIPPLE, WATER_JET, MAELSTROM]), "%s: %s" % [_medusa_name(), _moves_text(MEDUSA)])
	_check(group, "ancora nessuno salva il domatore, niente bagliore", squad.rescuing_monster() == -1 and _rescue_info[-1][1] == -1 and not _glow_visible(), "chi salva: %d" % squad.rescuing_monster())
	_check_strength(group, 1)


# --- 3. Stadio 3 -------------------------------------------------------------------

func _test_stage_3() -> void:
	_current = "stadio 3"
	var group: String = "stadio 3"
	# Per la riserva (livello 10): l'impresa di Maelstrom si prova ricrescendo.
	await _evolve_by_level(_data.stages[2].fallback_level, 0)
	_check(group, "si chiama %s (riserva: %s)" % [_data.name_at(2), _evolved_how], _medusa_name() == _data.name_at(2) and _evolved_how.begins_with("riserva"), _medusa_name())
	var fast: PassiveData = _data.passives_at(2)[0]
	_check(group, "il domatore sa che la medusa (slot %d) lo salva, con metà degli HP e senza Abbraccio (passiva Ritorno veloce)" % MEDUSA, squad.rescuing_monster() == MEDUSA and _last_rescue_info() == [MEDUSA, 0.5, 0.0] and tamer._rescuer == MEDUSA, "ultimo segnale: %s" % str(_last_rescue_info()))
	var follows: bool = await _embrace_signal_follows_passive(fast)
	_check(group, "con l'Abbraccio il segnale cambia: 3 s; tornata Ritorno veloce, di nuovo 0", follows, str(_rescue_info.slice(-3)))
	_check(group, "l'HUD dice \"%s\"" % EvolutionSystem.RESCUE_READY_TEXT, _hud_evolution() == EvolutionSystem.RESCUE_READY_TEXT, _hud_evolution())
	await _wait(0.1)
	_check(group, "il bagliore azzurro è acceso dietro lo sprite", _glow_visible(), "")
	_check_strength(group, 2)
	await _test_gaze_in_world(group, 2)
	# Una carta su Ripple e una su Maelstrom: la prima resta, la seconda se ne va con lei.
	squad.on_card_applied(CardData.upgrade_card(RIPPLE, &"damage", MEDUSA))
	squad.on_card_applied(CardData.upgrade_card(MAELSTROM, &"duration", MEDUSA))
	var upgrades: Array[Dictionary] = squad.upgrades_of(MEDUSA)
	_check(group, "carte: danno su Ripple, durata su Maelstrom", upgrades.size() == 4 and upgrades[1] == {&"damage": 1} and upgrades[3] == {&"duration": 1}, str(upgrades))


# Con l'Abbraccio il segnale al domatore porta i suoi secondi; con Ritorno
# veloce di nuovo 0.
func _embrace_signal_follows_passive(fast: PassiveData) -> bool:
	var embrace: PassiveData = _data.passives_at(2)[1]
	squad.set_passive(MEDUSA, embrace)
	await _wait(0.05)
	var with_embrace: bool = _last_rescue_info() == [MEDUSA, 0.5, embrace.seconds]
	squad.set_passive(MEDUSA, fast)
	await _wait(0.05)
	return with_embrace and _last_rescue_info() == [MEDUSA, 0.5, 0.0]


# --- 4. Il salvataggio con Ritorno veloce ------------------------------------------

func _test_first_rescue() -> void:
	_current = "salvataggio (Ritorno veloce)"
	var group: String = "salvataggio con Ritorno veloce"
	var colibri_moves: Array[TechniqueData] = squad.moves_of(COLIBRI)
	var colibri_name: String = _names[COLIBRI]
	_set_tamer_hp(TAMER_HP, TAMER_HP_BEFORE)
	var frame: int = Engine.get_process_frames()
	tamer.take_damage(float(TAMER_HP_BEFORE + 50))
	var expected_hp: int = ceili(TAMER_HP * _data.rescue_hp_fraction)
	_check(group, "il colpo che l'ucciderebbe (%d su %d HP): resta vivo con %d HP, salvato dalla medusa (slot %d)" % [TAMER_HP_BEFORE + 50, TAMER_HP_BEFORE, expected_hp, MEDUSA], tamer.hp == expected_hp and _died.is_empty() and _rescued.size() == 1 and _rescued[0] == [frame, MEDUSA], "HP %d, salvato %s, morto %s" % [tamer.hp, str(_rescued), str(_died)])
	_check(group, "il colpo lo sente (damaged, per il lampo e Fare materno)", not _damaged.is_empty() and _damaged[-1] == [frame, TAMER_HP_BEFORE + 50], str(_damaged.slice(-1)))
	_check(group, "la squadra lo dice: tornata allo stadio 1, ricresce a un quarto (metà per Ritorno veloce)", _saved.size() == 1 and _saved[0][0] == frame and _saved[0][1] == MEDUSA and _saved[0][2] == 0 and _near(_saved[0][3], 0.25), str(_saved))
	_check(group, "torna %s e salta accanto al domatore" % _data.name_at(0), _medusa_name() == _data.name_at(0) and squad._behavior(MEDUSA) == MonsterData.Behavior.HOP_BESIDE, "%s, movimento %d" % [_medusa_name(), squad._behavior(MEDUSA)])
	_check(group, "il colibrì non cambia (nome e mosse)", _names[COLIBRI] == colibri_name and _same(squad.moves_of(COLIBRI), colibri_moves), "%s: %s" % [_names[COLIBRI], _moves_text(COLIBRI)])
	_check(group, "perde Maelstrom (il posto resta libero: 3 mosse su 4), tiene Ripple e Water Jet", _same(squad.moves_of(MEDUSA), [TRANSFIX, RIPPLE, WATER_JET]) and _same(squad.signatures_of(MEDUSA), [TRANSFIX]), _moves_text(MEDUSA))
	var upgrades: Array[Dictionary] = squad.upgrades_of(MEDUSA)
	_check(group, "Ripple tiene la sua carta, la carta di Maelstrom se n'è andata con lei", _same(upgrades, [{}, {&"damage": 1}, {}]), str(upgrades))
	_check_strength(group, 0)
	_check(group, "non lo salva più: il domatore lo sa (-1), niente bagliore", squad.rescuing_monster() == -1 and _last_rescue_info()[0] == -1 and tamer._rescuer == -1, str(_last_rescue_info()))
	await _wait(0.1)
	_check(group, "niente bagliore da polipo", not _glow_visible(), "")
	var expected_level: int = _level + maxi(ceili((_data.stages[1].evolution_level - 1) * 0.25 - 0.0001), 1)
	_check(group, "l'HUD dice \"Ricresce: Liv. %d\" (dal livello %d, un quarto dei 4 livelli)" % [expected_level, _level], _hud_evolution() == "Ricresce: Liv. %d" % expected_level, _hud_evolution())
	var entry: MoveEntry = _goal_entry()
	var reached: bool = _goals.size() == 1 and _goals[0][1] == MEDUSA and _goals[0][2] == entry
	var pending: Array[TechniqueData] = moves.pending_moves(MEDUSA)
	_check(group, "obiettivo \"tornare polipo\" raggiunto: Ebb Tide in attesa, una volta, per la prossima pausa", reached and moves.goal_count(MEDUSA, MoveEntry.Goal.TAMER_SAVED) == 1 and pending.count(EBB_TIDE) == 1, "%d obiettivi, conto %d, in attesa %s" % [_goals.size(), moves.goal_count(MEDUSA, MoveEntry.Goal.TAMER_SAVED), ", ".join(pending.map(func(t: TechniqueData) -> String: return t.display_name))])
	# Niente Abbraccio con Ritorno veloce: il colpo dopo arriva.
	var before: int = tamer.hp
	tamer.take_damage(1.0)
	_check(group, "senza Abbraccio: il colpo dopo toglie HP", not tamer.is_embraced() and tamer.hp == before - 1, "HP %d (prima %d)" % [tamer.hp, before])


# --- 5. Ricresce ----------------------------------------------------------------------

func _test_regrowth() -> void:
	_current = "ricresce"
	var group: String = "ricresce"
	_offered = false
	evolution.on_monster_level_changed(MEDUSA, _level, 0.0, 1.0)
	await _wait(0.3)
	_check(group, "allo stesso livello non evolve", not _offered and _medusa_name() == _data.name_at(0), _hud_evolution())
	var start_level: int = _level
	await _evolve_by_level(_level + 1, 0)
	_check(group, "un livello dopo torna %s (%s)" % [_data.name_at(1), _evolved_how], _medusa_name() == _data.name_at(1) and _evolved_how == "ricrescita, livello %d" % (start_level + 1), "%s, %s" % [_medusa_name(), _evolved_how])
	_check(group, "Maelstrom torna, senza la carta di prima", _same(squad.moves_of(MEDUSA), [TRANSFIX, RIPPLE, WATER_JET, MAELSTROM]) and _same(squad.upgrades_of(MEDUSA), [{}, {&"damage": 1}, {}, {}]), "%s; %s" % [_moves_text(MEDUSA), str(squad.upgrades_of(MEDUSA))])
	_check_strength(group, 1)
	var count: int = ceili(_data.stages[2].evolution_count * 0.25 - 0.0001)
	var fallback: int = _level + maxi(ceili((_data.stages[2].fallback_level - _data.stages[1].evolution_level) * 0.25 - 0.0001), 1)
	var text: String = "Ricresce: Risucchiati con Maelstrom 0/%d  ·  o Liv. %d" % [count, fallback]
	_check(group, "l'HUD dice \"%s\"" % text, _hud_evolution() == text, _hud_evolution())
	var gorgo: TechniqueData = _techniques[_slot_of_move(MEDUSA, MAELSTROM)]
	_offered = false
	evolution.on_enemies_pulled(count - 1, MEDUSA, gorgo)
	await _wait(0.3)
	_check(group, "con %d risucchiati non evolve" % (count - 1), not _offered and _medusa_name() == _data.name_at(1), _hud_evolution())
	evolution.on_enemies_pulled(1, MEDUSA, gorgo)
	await _wait_offered()
	evolution.on_passive_picked(1)
	await _wait(0.3)
	_check(group, "con %d torna %s (%s)" % [count, _data.name_at(2), _evolved_how], _medusa_name() == _data.name_at(2) and _evolved_how == "ricrescita, impresa: risucchiati con Maelstrom %d" % count, "%s, %s" % [_medusa_name(), _evolved_how])
	var embrace: PassiveData = _data.passives_at(2)[1]
	_check(group, "di nuovo pronta a salvarlo, ora con l'Abbraccio (%.1f s)" % embrace.seconds, squad.rescuing_monster() == MEDUSA and _last_rescue_info() == [MEDUSA, 0.5, embrace.seconds] and _hud_evolution() == EvolutionSystem.RESCUE_READY_TEXT, "%s, HUD %s" % [str(_last_rescue_info()), _hud_evolution()])
	_check(group, "tornata allo stadio finale, le condizioni tornano quelle di sempre", is_zero_approx(evolution._regrowth[MEDUSA]), str(evolution._regrowth[MEDUSA]))
	_check_strength(group, 2)


# --- 6. L'Abbraccio, da un nemico vero ------------------------------------------------

func _test_embrace_rescue() -> void:
	_current = "salvataggio (Abbraccio)"
	var group: String = "salvataggio con l'Abbraccio"
	var embrace: PassiveData = _data.passives_at(2)[1]
	_set_tamer_hp(TAMER_HP, TAMER_HP_BEFORE)
	var rescued_before: int = _rescued.size()
	var damaged_before: int = _damaged.size()
	# Un nemico vero accanto al domatore, con un colpo che uccide.
	var tamer_at: Vector2 = _tamer_world()
	var biter: int = _place([tamer_at + Vector2.LEFT * BITER_DISTANCE], false)[0]
	horde._attack_damage[biter] = BITER_DAMAGE
	var waited: float = 0.0
	while _rescued.size() == rescued_before and _died.is_empty() and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var rescue_time: float = _time
	_check(group, "il nemico lo colpisce: resta vivo con %d HP, salvato dalla medusa" % ceili(TAMER_HP * 0.5), _rescued.size() == rescued_before + 1 and _rescued[-1][1] == MEDUSA and _died.is_empty() and tamer.hp == ceili(TAMER_HP * 0.5), "HP %d, salvataggi %d, morto %s" % [tamer.hp, _rescued.size(), str(_died)])
	_check(group, "ricresce a metà (senza Ritorno veloce)", _saved.size() == 2 and _near(_saved[-1][3], 0.5), str(_saved))
	# Passato il lampo del colpo, il colore dell'abbraccio.
	await _wait(EMBRACE_COLOR_AFTER)
	var color: Color = tamer._body_material.albedo_color
	var tint: Color = tamer.anim_config.tamer_embrace_color
	var expected_color: Color = tamer._body_color.lerp(Color(tint.r, tint.g, tint.b, tamer._body_color.a), tint.a)
	_check(group, "avvolto: il domatore prende il colore dell'abbraccio", tamer.is_embraced() and _same_color(color, expected_color) and not _same_color(color, tamer._body_color), "%s (atteso %s)" % [str(color), str(expected_color)])
	var expected_level: int = _level + maxi(ceili((_data.stages[1].evolution_level - 1) * 0.5 - 0.0001), 1)
	_check(group, "l'HUD dice \"Ricresce: Liv. %d\" (metà dei 4 livelli)" % expected_level, _hud_evolution() == "Ricresce: Liv. %d" % expected_level, _hud_evolution())
	_check(group, "l'obiettivo non conta due volte", _goals.size() == 1 and moves.goal_count(MEDUSA, MoveEntry.Goal.TAMER_SAVED) == 1, "%d obiettivi" % _goals.size())
	# Il nemico continua a colpire: durante l'Abbraccio niente arriva.
	await _wait(embrace.seconds - EMBRACE_COLOR_AFTER - 0.3)
	_check(group, "per %.1f s il nemico continua a colpire ma niente arriva (un solo colpo sentito, quello del salvataggio)" % embrace.seconds, tamer.is_embraced() and tamer.hp == ceili(TAMER_HP * 0.5) and _damaged.size() == damaged_before + 1, "HP %d, colpi sentiti %d" % [tamer.hp, _damaged.size() - damaged_before])
	# Finito l'Abbraccio, da polipo non lo salva più: il colpo dopo lo uccide.
	waited = 0.0
	while _died.is_empty() and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_check(group, "finito l'Abbraccio (dopo %.1f s), da polipo non lo salva: il colpo dopo lo uccide" % embrace.seconds, _died.size() == 1 and _rescued.size() == rescued_before + 1 and tamer.hp == 0 and _time - rescue_time >= embrace.seconds - TIME_TOLERANCE, "morto %s dopo %.2f s" % [str(_died), _time - rescue_time])


# --- Stadio e forza delle firme -----------------------------------------------------

# Transfix (e Maelstrom, se ce l'ha) in campo: i numeri del file per le
# statistiche del mostro e per la forza del suo stadio.
func _check_strength(group: String, stage: int) -> void:
	var area: float = squad._stat_multiplier(MEDUSA, MonsterData.Stat.AREA)
	var reach: float = squad._stat_multiplier(MEDUSA, MonsterData.Stat.REACH)
	var gaze: TechniqueData = _techniques[_slot_of_move(MEDUSA, TRANSFIX)]
	var f: float = TRANSFIX.stage_factor(stage)
	var ok: bool = _near(gaze.stun_seconds, TRANSFIX.stun_seconds * f) and _near(gaze.angle_degrees, minf(TRANSFIX.angle_degrees * area * f, 360.0)) and _near(gaze.attack_range, TRANSFIX.attack_range * reach * f)
	_check(group, "Transfix x%.2f: stordisce %.1f s, cono di %.0f gradi lungo %.1f" % [f, TRANSFIX.stun_seconds * f, TRANSFIX.angle_degrees * area * f, TRANSFIX.attack_range * reach * f], ok, "stordisce %.2f, %.1f gradi, lungo %.2f" % [gaze.stun_seconds, gaze.angle_degrees, gaze.attack_range])
	var slot: int = _slot_of_move(MEDUSA, MAELSTROM)
	if slot == -1:
		return
	var gorgo: TechniqueData = _techniques[slot]
	var g: float = MAELSTROM.stage_factor(stage)
	var duration: float = MAELSTROM.duration * g
	ok = _near(gorgo.duration, duration) and _near(gorgo.pull_speed, MAELSTROM.pull_speed * g) and _near(gorgo.radius, MAELSTROM.radius * area * g) and _near(gorgo.attack_range, MAELSTROM.attack_range * reach)
	_check(group, "Maelstrom x%.2f: dura %.1f s, tira a %.1f, raggio %.1f (la gittata no)" % [g, duration, MAELSTROM.pull_speed * g, MAELSTROM.radius * area * g], ok, "dura %.2f, tira %.2f, raggio %.2f, gittata %.2f" % [gorgo.duration, gorgo.pull_speed, gorgo.radius, gorgo.attack_range])


# Transfix lanciato davvero su un nemico inchiodato, dalla parte opposta al
# domatore: il colpo del combattimento ha il cono e lo stordimento dello
# stadio, e l'orda stordisce il nemico per quel tempo.
func _test_gaze_in_world(group: String, stage: int) -> void:
	await _clear()
	var slot: int = _slot_of_move(MEDUSA, TRANSFIX)
	await _wait_free()
	var origin: Vector2 = squad._world_positions[MEDUSA]
	var away: Vector2 = origin - _tamer_world()
	away = away.normalized() if away.length() > 0.1 else Vector2.RIGHT
	var target: int = _place([origin + away * GAZE_TARGET_DISTANCE])[0]
	var gaze: TechniqueData = _techniques[slot]
	var launch: Array = await _cast_at(slot, origin, origin + away * gaze.attack_range)
	await _wait(0.05)
	var hit: Array = []
	for area: Array in _areas:
		if not launch.is_empty() and area[0] >= launch[4] and area[1] == TechniqueData.Shape.CONE and (area[5] as AttackInfo).stun_seconds > 0.0:
			hit = area
			break
	var stun: float = TRANSFIX.stun_seconds * TRANSFIX.stage_factor(stage)
	_check(group, "Transfix lanciato: il colpo del combattimento è un cono di %.0f gradi che stordisce %.1f s" % [gaze.angle_degrees, stun], not hit.is_empty() and _near(hit[4], gaze.angle_degrees) and _near((hit[5] as AttackInfo).stun_seconds, stun), "colpo: %s" % ("%.1f gradi, %.2f s" % [hit[4], (hit[5] as AttackInfo).stun_seconds] if not hit.is_empty() else "nessuno"))
	var left: float = horde._stun_left[target]
	var since: float = _time - launch[0] if not launch.is_empty() else 0.0
	_check(group, "l'orda stordisce il nemico per %.1f s" % stun, absf(left + since - stun) <= TIME_TOLERANCE, "restano %.2f s dopo %.2f s" % [left, since])
	await _clear()


# --- Posa ----------------------------------------------------------------------------

func _show_pose() -> void:
	_current = "posa: la medusa immortale"
	var embrace_pick: int = 1
	while true:
		await _evolve_by_level(_level + 20, 0)
		if _medusa_name() != _data.name_at(2):
			await _wait_offered()
			evolution.on_passive_picked(embrace_pick)
			await _wait(0.3)
		var center: Vector2 = _tamer_world()
		var spots: PackedVector2Array = PackedVector2Array()
		for k: int in 8:
			spots.append(center + Vector2.from_angle(TAU * k / 8.0) * 5.0)
		await _clear()
		_place(spots)
		await _wait(3.0)
		_set_tamer_hp(TAMER_HP, TAMER_HP_BEFORE)
		tamer.take_damage(KILL_DAMAGE)
		await _wait(4.0)


# --- Segnali registrati e aiuti --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Come nel gioco: la prova dice all'Evoluzione il livello nuovo, il sistema
# apre l'evoluzione e si sceglie la passiva numero pick.
func _evolve_by_level(level: int, pick: int) -> void:
	_offered = false
	_level = level
	evolution.on_monster_level_changed(MEDUSA, level, 0.0, 1.0)
	await _wait_offered()
	if not _offered:
		_check("evoluzione", "l'evoluzione al livello %d parte" % level, false, _hud_evolution())
		return
	evolution.on_passive_picked(pick)
	await _wait(0.3)


func _wait_offered() -> void:
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05


func _goal_entry() -> MoveEntry:
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == MoveEntry.Goal.TAMER_SAVED:
			return entry
	return null


func _last_rescue_info() -> Array:
	return _rescue_info[-1].slice(1) if not _rescue_info.is_empty() else []


func _glow_visible() -> bool:
	var glow: MeshInstance3D = squad._rescue_glows[MEDUSA]
	return glow != null and is_instance_valid(glow) and glow.visible


func _hud_evolution() -> String:
	return hud._evolution_texts.get(MEDUSA, "")


func _medusa_name() -> String:
	return _names[MEDUSA] if _names.size() > MEDUSA else ""


# Gli HP massimi e quelli che ha adesso (senza segnali di danno).
func _set_tamer_hp(maximum: int, now: int) -> void:
	tamer.data.max_hp = maximum
	tamer.hp = now
	tamer.hp_changed.emit(tamer.hp, maximum)


func _tamer_world() -> Vector2:
	return Vector2(tamer.global_position.x, tamer.global_position.z)


# Toglie tutti i nemici e aspetta che l'orda li tolga dagli array (così gli
# indici dei nemici messi dopo restano quelli).
func _clear() -> void:
	var at: Vector2 = _tamer_world()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)
	await _wait(0.3)


# Mette nemici di prova nei punti dati, inchiodati (pinned) o liberi;
# risponde i loro indici.
func _place(points: PackedVector2Array, pinned: bool = true) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	var indices: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF if pinned else 0.0
		indices.append(i)
	return indices


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Mette in coda la tecnica slot, pronta subito, mirata da a a b, e aspetta che
# parta: risponde [tempo, origine, a, b, frame] (vuoto se non parte).
func _cast_at(slot: int, a: Vector2, b: Vector2) -> Array:
	await _wait_free()
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


# Aspetta che la medusa non abbia tecniche in coda.
func _wait_free() -> void:
	var waited: float = 0.0
	while squad._held[MEDUSA] == 1 and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in squad.moves_of(m):
		names.append(move.display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


# Se le due liste hanno gli stessi elementi, nello stesso ordine.
func _same(list: Array, expected: Array) -> bool:
	if list.size() != expected.size():
		return false
	for k: int in list.size():
		if list[k] != expected[k]:
			return false
	return true


func _same_color(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.02 and absf(a.g - b.g) < 0.02 and absf(a.b - b.b) < 0.02

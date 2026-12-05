extends CanvasLayer
## Scena di prova del passo M14 del piano delle mosse: la talpa, "sotto e
## sopra" (la carica sotto terra). Squadra: la talpa, la medusa e il colibrì.
## La talpa parte con la firma Fault Line più Boulder Toss e Tremor (le prime
## due del gruppo d'inizio); allo stadio 2 arriva Undermine.
## Controlla:
## 1. stadio 1: la carica non c'è ancora (né nell'HUD né nella lista del
##    Focus), camminando in superficie non si carica, Fault Line non la spende;
##    le descrizioni delle firme;
## 2. stadio 2: la carica compare (HUD e lista del Focus, "Carica 0/10");
## 3. l'obiettivo "uscire con la carica piena" (Ground Pound), contato dal
##    sistema Mosse: una volta per ogni carica piena (uscire di nuovo con la
##    stessa carica non conta); anche una mossa di catalogo lanciata da sotto
##    la fa uscire (e conta), senza spenderla;
## 4. sotto terra si carica col tempo di gioco, solo mentre è sotto (fino al
##    massimo); fuori non cala; l'HUD la segue; uscendo dopo un viaggio lungo
##    è piena;
## 5. lo Spuntone spende la carica: danno e raggio crescono in proporzione
##    (a carica 0, metà e piena), poi è a zero;
## 6. lo Spuntone la fa uscire: sotto terra, con la carica piena, spunta fuori
##    nel punto in cui è, colpisce più forte, resta ferma un momento, poi torna
##    sotto e finisce il viaggio;
## 7. Fault Line (a carica 0, metà e piena) e Undermine (piena) spendono la
##    carica: danno più forte, poi carica a zero; scavando con Undermine non
##    si ricarica;
## 8. come si vede: il bagliore dietro lo sprite fuori dal terreno (spento a
##    zero e sotto terra, più forte e più grande con più carica, del colore
##    della carica) e il mucchio di terra sopra di lei sotto terra (più grande
##    e più chiaro con più carica), agli stadi 2 e 3;
## 9. Gallerie profonde (stadio 3, al posto di Schegge): sotto terra la carica
##    cresce il doppio più in fretta.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Carica della talpa: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono, inchiodati, e toglie gli altri; gli attacchi base dei tre mostri
## sono fermi (la prova tiene lontano il loro prossimo colpo) tranne quando la
## prova lascia partire uno Spuntone solo; il lato dove va la talpa lo decide
## la prova.
##
## -- --pose=1 (stadio 2: la talpa va da un lato all'altro sotto terra, si
## carica ed esce con lo Spuntone) o --pose=2 (Fault Line a carica piena,
## ripetuto): niente prove, per guardare.

const TALPA: int = 0
const MEDUSA: int = 1
const COLIBRI: int = 2
const FAULT_LINE: TechniqueData = preload("res://data/moves/signatures/fault_line.tres")
const UNDERMINE: TechniqueData = preload("res://data/moves/signatures/undermine.tres")
const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const TREMOR: TechniqueData = preload("res://data/moves/earth/tremor.tres")
const GROUND_POUND: TechniqueData = preload("res://data/moves/earth/ground_pound.tres")
## Lati dell'anello del Perimetro: 0 = alto, 1 = destra, 2 = basso, 3 = sinistra.
const SIDE_TOP: int = 0
const SIDE_RIGHT: int = 1
const SIDE_BOTTOM: int = 2
## Le quote di carica a cui si provano lo Spuntone e Fault Line.
const SHARES: Array[float] = [0.0, 0.5, 1.0]
## Tolleranza relativa sui numeri; tolleranza sulla carica (punti); sui tempi.
const NUMBER_TOLERANCE: float = 0.01
const CHARGE_TOLERANCE: float = 0.02
const TIME_TOLERANCE: float = 0.1
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.01
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 20.0
## Quanto ferma deve restare la talpa (secondi) per dire che è arrivata, e
## quanto vicina al centro del lato.
const SETTLE_SECONDS: float = 0.4
const ARRIVE_SLACK: float = 0.05
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Il nemico dello Spuntone: a che distanza dalla talpa, verso il domatore.
const SPIKE_TARGET_DISTANCE: float = 3.0
## Fault Line: il nemico sulla linea, a tanto dalla talpa.
const LINE_TARGET_DISTANCE: float = 4.0
## Undermine: il punto mirato, a tanto dalla talpa verso il domatore, e i nemici attorno.
const DIG_DISTANCE: float = 6.0
const DIG_SPREAD: float = 0.8
## Obiettivo: solo in questa prova la soglia di Ground Pound è più bassa
## (tante uscite più di quelle già contate).
const GOAL_IN_TEST: int = 3

static var _quit_at_end: bool = false
static var _pose: int = 0

## Talpa, medusa, colibrì.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var moves: MovesSystem

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _label: Label
var _current: String = ""
# Attacchi base fermi (la prova sposta in avanti il loro prossimo colpo).
var _frozen: Array[bool] = [true, true, true]
# Il lato con più nemici che la prova fa credere alla squadra.
var _forced_side: int = SIDE_TOP

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _log: Array = []  # ogni frame: [frame, delta, sotto terra, carica, punto, si vede]
var _launches: Dictionary = {}  # slot -> [tempo, origine, frame, a, b, carica al lancio]
var _empowered: Array = []  # [frame, slot, danno x]
var _burrows: Array = []  # [frame, sotto terra, punto]
var _spikes: Array = []  # Spuntoni della talpa: [frame, punto, raggio, colpo, carica subito dopo]
var _hits: Array = []  # colpi di lancio delle tecniche: [frame, forma, a, misura, colpo, carica adesso]
var _full: Array = []  # frame delle uscite a carica piena (segnale della squadra)
var _goals: Array = []  # [mostro, riga]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[TALPA]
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
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		_launches[slot] = [_time, origin, Engine.get_process_frames(), a, b, squad.burrow_charge_of(TALPA)])
	squad.technique_empowered.connect(func(slot: int, damage_multiplier: float) -> void:
		_empowered.append([Engine.get_process_frames(), slot, damage_multiplier]))
	squad.burrow_changed.connect(func(monster: int, under: bool, point: Vector2) -> void:
		if monster == TALPA:
			_burrows.append([Engine.get_process_frames(), under, point]))
	squad.burrow_full_surfaced.connect(func(monster: int) -> void:
		if monster == TALPA:
			_full.append(Engine.get_process_frames()))
	squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		if attack.source == TALPA and shape == TechniqueData.Shape.CIRCLE and attack.technique == null:
			_spikes.append([Engine.get_process_frames(), a, size, attack, squad.burrow_charge_of(TALPA)]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		if attack.technique != null and attack.source == TALPA and attack.can_react:
			_hits.append([Engine.get_process_frames(), shape, a, size, attack, squad.burrow_charge_of(TALPA)]))
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([monster, entry]))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			if _frozen[m]:
				squad._attack_timer[m] = INF
		# I nemici sono dove dice la prova: il lato con più nemici lo sceglie lei.
		var counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
		counts[_forced_side] = 100
		squad.on_threat_updated(true, Vector2.INF, counts, Vector2.INF, Vector2.INF)
		# Questo nodo viene dopo la squadra: quello che ha fatto in questo frame.
		_log.append([Engine.get_process_frames(), delta, squad._underground[TALPA] == 1, squad.burrow_charge_of(TALPA), squad._world_positions[TALPA], squad._views[TALPA].visible])
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Carica della talpa\n%s\nCarica %.1f/%.0f" % [_current, squad.burrow_charge_of(TALPA), _data.burrow_charge_max]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Carica della talpa: squadra %s, %s, %s." % [_data.name_at(0), squad_members[MEDUSA].name_at(0), squad_members[COLIBRI].name_at(0)])
	await _wait(1.0)
	await _test_stage_one()
	await _evolve(1)
	_test_stage_two_start()
	await _test_goal()
	await _test_growth()
	await _test_spike_spends()
	await _test_spike_exit()
	await _test_fault_line()
	await _test_undermine()
	await _test_looks(1)
	await _evolve(2)
	await _test_deep_tunnels()
	await _test_looks(2)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Carica della talpa: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Carica della talpa: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. Stadio 1 ----------------------------------------------------------------------

func _test_stage_one() -> void:
	var group: String = "stadio 1"
	_current = group
	var start: Array[TechniqueData] = [FAULT_LINE, BOULDER_TOSS, TREMOR]
	_check(group, "la talpa parte con %s" % _names_of(start), _has_moves(TALPA, start), _moves_text(TALPA))
	_check(group, "i dati: carica massima %.0f, +%.1f al secondo sotto terra; gli altri due non ce l'hanno" % [_data.burrow_charge_max, _data.burrow_charge_per_second], _data.burrow_charge_max > 0.0 and _data.burrow_charge_per_second > 0.0 and squad_members[MEDUSA].burrow_charge_max <= 0.0 and squad_members[COLIBRI].burrow_charge_max <= 0.0, "")
	_check(group, "la carica non c'è ancora: niente nell'HUD né nella lista del Focus", hud.shown_burrow_charge(TALPA) == "" and not wheel.tab_line(TALPA).begins_with("carica") and is_zero_approx(squad.burrow_charge_of(TALPA)), "HUD \"%s\", lista \"%s\"" % [hud.shown_burrow_charge(TALPA), wheel.tab_line(TALPA)])
	var fault_text: String = TechniqueInfo.describe(FAULT_LINE)
	var dig_text: String = TechniqueInfo.describe(UNDERMINE)
	_check(group, "la lista del Focus descrive le firme: \"%s\"" % fault_text, fault_text.contains("spende la carica sotto terra: piena, danno x2.5") and dig_text.contains("spende la carica sotto terra") and not TechniqueInfo.describe(BOULDER_TOSS).contains("carica sotto terra"), dig_text)
	_check(group, "Fault Line e Undermine la spendono, le mosse di catalogo no", FAULT_LINE.spends_burrow_charge and UNDERMINE.spends_burrow_charge and not BOULDER_TOSS.spends_burrow_charge and not TREMOR.spends_burrow_charge, "")
	# Cammina in superficie da un lato all'altro: non va sotto, non si carica.
	await _park(SIDE_TOP)
	var from: int = _log.size()
	await _park(SIDE_BOTTOM)
	var trip: Array = _log.slice(from)
	var under: int = trip.filter(func(e: Array) -> bool: return e[2]).size()
	_check(group, "da un lato all'altro cammina in superficie e la carica resta a zero", trip.size() > 10 and under == 0 and is_zero_approx(squad.burrow_charge_of(TALPA)), "%d frame, %d sotto terra, carica %.2f" % [trip.size(), under, squad.burrow_charge_of(TALPA)])
	# Fault Line allo stadio 1: nessun colpo più forte.
	await _cast_fault_line()
	var slot: int = _slot_of_move(TALPA, FAULT_LINE)
	var launch: Array = _launches.get(slot, [])
	var used: Array = _empowered.filter(func(u: Array) -> bool: return not launch.is_empty() and u[0] == launch[2] and u[1] == slot)
	var hits: Array = _hits.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] >= launch[2] and (h[4] as AttackInfo).technique.source_file() == FAULT_LINE)
	_check(group, "Fault Line non spende niente: danno %.2f" % _techniques[slot].damage, not launch.is_empty() and used.is_empty() and hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, _techniques[slot].damage), "%d potenziati, %d colpi" % [used.size(), hits.size()])
	_kill_all()
	await _wait(0.2)


# --- 2. Stadio 2: la carica compare -----------------------------------------------------

func _test_stage_two_start() -> void:
	var group: String = "stadio 2"
	_current = group
	var max_text: String = "%d" % roundi(_data.burrow_charge_max)
	_check(group, "va sotto terra lungo il bordo (UNDERGROUND_EDGE) e ha Undermine", squad._behavior(TALPA) == MonsterData.Behavior.UNDERGROUND_EDGE and _slot_of_move(TALPA, UNDERMINE) != -1, _moves_text(TALPA))
	_check(group, "la carica compare nell'HUD (\"%s\") e nella lista del Focus (\"%s\"), solo per la talpa" % [hud.shown_burrow_charge(TALPA), wheel.tab_line(TALPA)], hud.shown_burrow_charge(TALPA) == "Carica 0/" + max_text and wheel.tab_line(TALPA) == "carica 0/" + max_text and hud.shown_burrow_charge(MEDUSA) == "" and hud.shown_burrow_charge(COLIBRI) == "", "")
	_check(group, "allo stadio 1 nessuna uscita a carica piena contata", moves.goal_count(TALPA, MoveEntry.Goal.FULL_CHARGE_SURFACING) == 0 and _full.is_empty(), "%d" % moves.goal_count(TALPA, MoveEntry.Goal.FULL_CHARGE_SURFACING))


# --- 3. L'obiettivo (Ground Pound) ------------------------------------------------------

# Ogni carica piena conta una volta sola, alla prima uscita. Soglia abbassata
# a GOAL_IN_TEST solo in questa prova.
func _test_goal() -> void:
	var group: String = "obiettivo"
	_current = group
	var row: MoveEntry = _goal_row(MoveEntry.Goal.FULL_CHARGE_SURFACING)
	_check(group, "la riga della lista: %s %d → %s, contata dal sistema Mosse" % [row.goal_text if row != null else "?", row.goal_count if row != null else 0, row.planned_name if row != null else "?"], row != null and row.planned_name == "Ground Pound" and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.FULL_CHARGE_SURFACING), "")
	if row == null:
		return
	var real_count: int = row.goal_count
	var goal: MoveEntry.Goal = MoveEntry.Goal.FULL_CHARGE_SURFACING
	await _park(SIDE_TOP)
	# Andando in alto può già essere uscita a carica piena (il viaggio è
	# lungo): si conta da qui, con la soglia a base + GOAL_IN_TEST.
	var base: int = moves.goal_count(TALPA, goal)
	row.goal_count = base + GOAL_IN_TEST
	# a) Piena sotto terra, esce arrivando: conta.
	var full_from: int = _full.size()
	await _trip_with_full(SIDE_BOTTOM)
	_check(group, "esce arrivando con la carica piena: il segnale parte una volta e conta 1 (%d)" % (base + 1), _full.size() - full_from == 1 and moves.goal_count(TALPA, goal) == base + 1, "segnali %d, conto %d" % [_full.size() - full_from, moves.goal_count(TALPA, goal)])
	var expected_text: String = "%s %d/%d → %s" % [MovesSystem.GOAL_WORDS[goal], base + 1, base + GOAL_IN_TEST, row.planned_name]
	_check(group, "l'HUD mostra \"%s\"" % expected_text, hud.shown_goal(TALPA) == expected_text, "HUD: \"%s\"" % hud.shown_goal(TALPA))
	# b) Ancora piena (non l'ha spesa): esce di nuovo, non conta.
	full_from = _full.size()
	await _send_and_settle(SIDE_TOP)
	_check(group, "esce di nuovo con la stessa carica piena (non spesa): non conta", _full.size() == full_from and moves.goal_count(TALPA, goal) == base + 1 and is_equal_approx(squad.burrow_charge_of(TALPA), _data.burrow_charge_max), "segnali %d, conto %d, carica %.2f" % [_full.size() - full_from, moves.goal_count(TALPA, goal), squad.burrow_charge_of(TALPA)])
	# c) Spesa e di nuovo piena: conta.
	await _trip_with_full(SIDE_BOTTOM)
	_check(group, "spesa e di nuovo piena, esce: conta (%d)" % (base + 2), moves.goal_count(TALPA, goal) == base + 2, "%d" % moves.goal_count(TALPA, goal))
	# d) Una mossa di catalogo lanciata da sotto terra la fa uscire (conta)
	# senza spenderla.
	squad._set_burrow_charge(TALPA, 0.0)
	_send(SIDE_TOP)
	await _wait_under()
	squad._set_burrow_charge(TALPA, _data.burrow_charge_max)
	var stone: int = _slot_of_move(TALPA, BOULDER_TOSS)
	var burrows_from: int = _burrows.size()
	var empowered_from: int = _empowered.size()
	var goals_from: int = _goals.size()
	var at: Vector2 = squad._world_positions[TALPA]
	var aim: Vector2 = at + (_tamer_pos() - at).limit_length(BOULDER_TOSS.attack_range * 0.5)
	_cast(stone, aim, aim)
	var launch: Array = await _wait_launch(stone)
	await _wait(0.1)
	var ups: Array = _burrows.slice(burrows_from).filter(func(b: Array) -> bool: return not b[1])
	_check(group, "Boulder Toss lanciato da sotto terra la fa uscire", not launch.is_empty() and ups.size() >= 1 and ups[0][0] <= launch[2] and (ups[0][2] as Vector2).distance_to(at) < 1.0, "%d uscite" % ups.size())
	_check(group, "e non spende la carica: dopo il lancio è ancora piena, nessun colpo potenziato", not launch.is_empty() and is_equal_approx(launch[5], _data.burrow_charge_max) and is_equal_approx(squad.burrow_charge_of(TALPA), _data.burrow_charge_max) and _empowered.size() == empowered_from, "al lancio %.2f, adesso %.2f" % [launch[5] if not launch.is_empty() else -1.0, squad.burrow_charge_of(TALPA)])
	var reached: Array = _goals.slice(goals_from).filter(func(g: Array) -> bool: return g[0] == TALPA and g[1] == row)
	# Dal passo M22 Ground Pound ha il suo file: raggiunto l'obiettivo, va in
	# attesa della prossima pausa.
	_check(group, "quell'uscita conta: obiettivo raggiunto (%d), una volta sola; Ground Pound va in attesa della pausa" % (base + GOAL_IN_TEST), reached.size() == 1 and moves.goal_count(TALPA, goal) == base + GOAL_IN_TEST and row.move == GROUND_POUND and moves.pending_moves(TALPA).size() == 1 and moves.pending_moves(TALPA)[0] == GROUND_POUND, "raggiunti %d, conto %d, in attesa %d" % [reached.size(), moves.goal_count(TALPA, goal), moves.pending_moves(TALPA).size()])
	_check(group, "gli altri due non lo contano", moves.goal_count(MEDUSA, goal) == 0 and moves.goal_count(COLIBRI, goal) == 0, "")
	row.goal_count = real_count
	await _wait_free()
	await _park(SIDE_TOP)


# --- 4. Si carica sotto terra ------------------------------------------------------------

func _test_growth() -> void:
	var group: String = "carica sotto terra"
	_current = group
	await _park(SIDE_TOP)
	squad._set_burrow_charge(TALPA, 0.0)
	await _wait(0.2)
	var from: int = _log.size()
	var full_from: int = _full.size()
	await _send_and_settle(SIDE_BOTTOM)
	var trip: Array = _log.slice(from)
	_check_rate(group, trip, _data.burrow_charge_per_second, 0.0)
	var under_time: float = 0.0
	for entry: Array in trip:
		if entry[2]:
			under_time += entry[1]
	var expected: float = minf(_data.burrow_charge_max, _data.burrow_charge_per_second * under_time)
	_check(group, "dopo %.2f s sotto terra arriva con %.2f (piena se il viaggio è lungo: %.1f s bastano)" % [under_time, expected, _data.burrow_charge_max / _data.burrow_charge_per_second], absf(squad.burrow_charge_of(TALPA) - expected) <= CHARGE_TOLERANCE * _data.burrow_charge_max, "carica %.2f" % squad.burrow_charge_of(TALPA))
	if is_equal_approx(expected, _data.burrow_charge_max):
		_check(group, "piena per strada: l'uscita all'arrivo conta per l'obiettivo (segnale)", _full.size() - full_from == 1, "%d segnali" % (_full.size() - full_from))
	var shown: String = "Carica %d/%d" % [floori(squad.burrow_charge_of(TALPA) + 0.001), roundi(_data.burrow_charge_max)]
	_check(group, "l'HUD la segue (\"%s\") e la lista del Focus anche" % shown, hud.shown_burrow_charge(TALPA) == shown and wheel.tab_line(TALPA) == shown.to_lower(), "HUD \"%s\", lista \"%s\"" % [hud.shown_burrow_charge(TALPA), wheel.tab_line(TALPA)])
	# Fuori, ferma, non cala.
	squad._set_burrow_charge(TALPA, _data.burrow_charge_max * 0.4)
	var kept: float = squad.burrow_charge_of(TALPA)
	await _wait(2.0)
	_check(group, "fuori dal terreno, ferma, non cala (%.1f dopo 2 s)" % kept, is_equal_approx(squad.burrow_charge_of(TALPA), kept) and squad._underground[TALPA] == 0, "carica %.2f" % squad.burrow_charge_of(TALPA))
	squad._set_burrow_charge(TALPA, 0.0)


# Durante un viaggio partito con la carica a start, la carica segue rate al
# secondo di gioco sotto terra (fino al massimo), frame per frame.
func _check_rate(group: String, trip: Array, rate: float, start: float) -> void:
	var under_time: float = 0.0
	var worst: float = 0.0
	var frames_under: int = 0
	for entry: Array in trip:
		if entry[2]:
			under_time += entry[1]
			frames_under += 1
		var expected: float = minf(_data.burrow_charge_max, start + rate * under_time)
		worst = maxf(worst, absf(entry[3] - expected))
	_check(group, "frame per frame: +%.1f al secondo di gioco solo mentre è sotto terra, fino al massimo" % rate, frames_under > 10 and worst <= CHARGE_TOLERANCE * _data.burrow_charge_max, "%d frame sotto terra, scarto massimo %.3f" % [frames_under, worst])


# --- 5. Lo Spuntone la spende --------------------------------------------------------------

func _test_spike_spends() -> void:
	var group: String = "Spuntone"
	_current = group
	await _park(SIDE_BOTTOM)
	var base_radius: float = _data.base_attack_radius * squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	var base_damage: float = _data.base_damage * squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	var damages: Array = []
	for share: float in SHARES:
		var tag: String = "carica a %.0f%%" % (share * 100.0)
		_kill_all()
		await _wait(0.2)
		var origin: Vector2 = squad._world_positions[TALPA]
		var target: Vector2 = origin + (_tamer_pos() - origin).normalized() * SPIKE_TARGET_DISTANCE
		_place([target])
		squad._set_burrow_charge(TALPA, _data.burrow_charge_max * share)
		var burrows_from: int = _burrows.size()
		var spike: Array = await _one_spike()
		if spike.is_empty():
			_check(group, "%s: parte uno Spuntone" % tag, false, "")
			continue
		var damage: float = base_damage * (1.0 + _data.burrow_spike_damage_bonus * share)
		var radius: float = base_radius * (1.0 + _data.burrow_spike_area_bonus * share)
		var attack: AttackInfo = spike[3]
		_check(group, "%s: sotto il nemico, raggio %.2f e danno %.2f (x%.1f)" % [tag, radius, damage, 1.0 + _data.burrow_spike_damage_bonus * share], (spike[1] as Vector2).distance_to(target) < SAME_POINT and _near(spike[2], radius) and _near(attack.damage, damage), "raggio %.2f, danno %.2f" % [spike[2], attack.damage])
		_check(group, "%s: poi la carica è a zero (e l'HUD lo dice); era già fuori, nessuna uscita" % tag, is_zero_approx(spike[4]) and is_zero_approx(squad.burrow_charge_of(TALPA)) and hud.shown_burrow_charge(TALPA) == "Carica 0/%d" % roundi(_data.burrow_charge_max) and _burrows.size() == burrows_from, "carica %.2f, HUD \"%s\"" % [squad.burrow_charge_of(TALPA), hud.shown_burrow_charge(TALPA)])
		damages.append(attack.damage)
	var ok: bool = damages.size() == 3 and _near(damages[1] - damages[0], (damages[2] - damages[0]) * 0.5)
	_check(group, "il colpo cresce in proporzione alla carica", ok, str(damages))
	_kill_all()
	await _wait(0.2)


# --- 6. Lo Spuntone la fa uscire -----------------------------------------------------------

func _test_spike_exit() -> void:
	var group: String = "Spuntone da sotto terra"
	_current = group
	_kill_all()
	await _park(SIDE_TOP)
	squad._set_burrow_charge(TALPA, 0.0)
	_send(SIDE_BOTTOM)
	await _wait_under()
	await _wait(0.2)
	squad._set_burrow_charge(TALPA, _data.burrow_charge_max)
	var origin: Vector2 = squad._world_positions[TALPA]
	var target: Vector2 = origin + (_tamer_pos() - origin).normalized() * SPIKE_TARGET_DISTANCE
	_place([target])
	var burrows_from: int = _burrows.size()
	var full_from: int = _full.size()
	var log_from: int = _log.size()
	var spike: Array = await _one_spike()
	if spike.is_empty():
		_check(group, "parte uno Spuntone", false, "")
		return
	var ups: Array = _burrows.slice(burrows_from).filter(func(b: Array) -> bool: return not b[1])
	var exit_point: Vector2 = ups[0][2] if not ups.is_empty() else Vector2.INF
	_check(group, "lo Spuntone la fa uscire nello stesso frame, dov'è", ups.size() >= 1 and ups[0][0] == spike[0] and exit_point.distance_to(origin) < 1.0, "%d uscite%s" % [ups.size(), (" al frame %d (Spuntone %d)" % [ups[0][0], spike[0]]) if not ups.is_empty() else ""])
	var base_radius: float = _data.base_attack_radius * squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	var base_damage: float = _data.base_damage * squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	var attack: AttackInfo = spike[3]
	_check(group, "con la carica piena: raggio %.2f e danno %.2f, poi carica a zero" % [base_radius * (1.0 + _data.burrow_spike_area_bonus), base_damage * (1.0 + _data.burrow_spike_damage_bonus)], _near(spike[2], base_radius * (1.0 + _data.burrow_spike_area_bonus)) and _near(attack.damage, base_damage * (1.0 + _data.burrow_spike_damage_bonus)) and is_zero_approx(spike[4]), "raggio %.2f, danno %.2f, carica %.2f" % [spike[2], attack.damage, spike[4]])
	_check(group, "è uscita con la carica piena: conta per l'obiettivo (segnale)", _full.size() - full_from == 1, "%d segnali" % (_full.size() - full_from))
	# Resta ferma fuori surface_seconds, poi torna sotto e finisce il viaggio.
	await _wait(_data.surface_seconds + 0.5)
	var after: Array = _log.slice(log_from).filter(func(e: Array) -> bool: return e[0] > spike[0])
	var still_time: float = 0.0
	var still_ok: bool = true
	for entry: Array in after:
		if entry[2]:
			break
		still_ok = still_ok and (entry[4] as Vector2).distance_to(exit_point) < 0.001 and entry[5]
		still_time += entry[1]
	var downs: Array = _burrows.slice(burrows_from).filter(func(b: Array) -> bool: return b[1])
	_check(group, "resta ferma fuori, visibile, per %.1f s, poi torna sotto" % _data.surface_seconds, still_ok and absf(still_time - _data.surface_seconds) <= TIME_TOLERANCE and downs.size() >= 1, "ferma %.2f s, %d volte sotto dopo" % [still_time, downs.size()])
	var arrived: bool = await _wait_settled(_side_center(SIDE_BOTTOM))
	_check(group, "e finisce il viaggio fino al lato scelto", arrived, "a %.2f" % squad._world_positions[TALPA].distance_to(_tamer_pos() + _side_center(SIDE_BOTTOM)))
	_kill_all()
	await _wait(0.2)


# --- 7. Le firme la spendono ---------------------------------------------------------------

func _test_fault_line() -> void:
	var group: String = FAULT_LINE.display_name
	_current = group
	var slot: int = _slot_of_move(TALPA, FAULT_LINE)
	var damages: Array = []
	for share: float in SHARES:
		var tag: String = "carica a %.0f%%" % (share * 100.0)
		squad._set_burrow_charge(TALPA, _data.burrow_charge_max * share)
		var expected_charge: float = squad.burrow_charge_of(TALPA)
		await _cast_fault_line()
		var launch: Array = _launches.get(slot, [])
		if launch.is_empty():
			_check(group, "%s: parte" % tag, false, "")
			continue
		var multiplier: float = 1.0 + FAULT_LINE.burrow_damage_bonus * share
		var used: Array = _empowered.filter(func(u: Array) -> bool: return u[0] == launch[2] and u[1] == slot)
		_check(group, "%s (%.1f): la spende per un colpo x%.2f, poi è a zero" % [tag, expected_charge, multiplier], used.size() == 1 and _near(used[0][2], multiplier) and is_zero_approx(launch[5]), "%s, carica al lancio %.2f" % [str(used.map(func(u: Array) -> String: return "x%.3f" % u[2])), launch[5]])
		var hits: Array = _hits.filter(func(h: Array) -> bool: return h[0] >= launch[2] and (h[4] as AttackInfo).technique.source_file() == FAULT_LINE)
		_check(group, "%s: la crepa fa %.2f (base %.2f)" % [tag, _techniques[slot].damage * multiplier, _techniques[slot].damage], hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, _techniques[slot].damage * multiplier), str(hits.map(func(h: Array) -> String: return "%.2f" % (h[4] as AttackInfo).damage)))
		if not hits.is_empty():
			damages.append((hits[0][4] as AttackInfo).damage)
	var ok: bool = damages.size() == 3 and _near(damages[1] - damages[0], (damages[2] - damages[0]) * 0.5) and damages[2] > damages[0] * 2.0
	_check(group, "la crepa cresce in proporzione alla carica (piena: x%.1f)" % (1.0 + FAULT_LINE.burrow_damage_bonus), ok, str(damages))
	_kill_all()
	await _wait(0.2)


func _test_undermine() -> void:
	var group: String = UNDERMINE.display_name
	_current = group
	var slot: int = _slot_of_move(TALPA, UNDERMINE)
	_kill_all()
	await _wait_free()
	await _park(SIDE_BOTTOM)
	var origin: Vector2 = squad._world_positions[TALPA]
	var center: Vector2 = origin + (_tamer_pos() - origin).normalized() * DIG_DISTANCE
	var points: PackedVector2Array = PackedVector2Array([center])
	for k: int in 3:
		points.append(center + Vector2.from_angle(TAU * k / 3.0) * DIG_SPREAD)
	_place(points)
	squad._set_burrow_charge(TALPA, _data.burrow_charge_max)
	_cast(slot, center, center)
	var launch: Array = await _wait_launch(slot)
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _hits.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] >= launch[2] and (h[4] as AttackInfo).technique.source_file() == UNDERMINE).is_empty():
		await _wait(0.02)
		waited += 0.02
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var multiplier: float = 1.0 + UNDERMINE.burrow_damage_bonus
	var used: Array = _empowered.filter(func(u: Array) -> bool: return u[0] == launch[2] and u[1] == slot)
	_check(group, "carica piena: la spende tutta per un colpo x%.1f, poi è a zero" % multiplier, used.size() == 1 and _near(used[0][2], multiplier) and is_zero_approx(launch[5]), "%s, carica al lancio %.2f" % [str(used.map(func(u: Array) -> String: return "x%.3f" % u[2])), launch[5]])
	var hits: Array = _hits.filter(func(h: Array) -> bool: return h[0] >= launch[2] and (h[4] as AttackInfo).technique.source_file() == UNDERMINE)
	_check(group, "riemerge e colpisce con %.2f (base %.2f)" % [_techniques[slot].damage * multiplier, _techniques[slot].damage], hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, _techniques[slot].damage * multiplier), str(hits.map(func(h: Array) -> String: return "%.2f" % (h[4] as AttackInfo).damage)))
	# Scavando sotto terra fino al punto non si è ricaricata.
	var dig_frames: Array = _log.filter(func(e: Array) -> bool: return e[0] > launch[2] and not hits.is_empty() and e[0] <= hits[0][0] and e[2])
	_check(group, "mentre scava fino al punto (%d frame sotto terra) non si ricarica" % dig_frames.size(), dig_frames.size() > 0 and not hits.is_empty() and is_zero_approx(hits[0][5]) and dig_frames.all(func(e: Array) -> bool: return is_zero_approx(e[3])), "carica al colpo %.2f" % (hits[0][5] if not hits.is_empty() else -1.0))
	_kill_all()
	await _wait_free()
	await _park(SIDE_BOTTOM)


# --- 8. Come si vede ------------------------------------------------------------------------

func _test_looks(stage: int) -> void:
	var group: String = "come si vede (stadio %d)" % (stage + 1)
	_current = group
	var glow: MeshInstance3D = squad._burrow_glows[TALPA] if TALPA < squad._burrow_glows.size() else null
	_check(group, "c'è un bagliore attaccato allo sprite della talpa, e solo a lei", glow != null and is_instance_valid(glow) and glow.get_parent() == squad._view_sprites[TALPA] and squad._burrow_glows[MEDUSA] == null and squad._burrow_glows[COLIBRI] == null, "")
	if glow == null:
		return
	await _park(SIDE_TOP)
	squad._set_burrow_charge(TALPA, 0.0)
	await _wait(0.1)
	_check(group, "fuori dal terreno, spento a carica zero", not glow.visible, "")
	var alphas: Array = []
	var scales: Array = []
	for share: float in [0.3, 1.0]:
		squad._set_burrow_charge(TALPA, _data.burrow_charge_max * share)
		await _wait(0.1)
		alphas.append((glow.material_override as StandardMaterial3D).albedo_color.a)
		scales.append(glow.scale.x)
		_check(group, "carica a %.0f%%: acceso" % (share * 100.0), glow.visible, "")
	_check(group, "con più carica è più forte e più grande", alphas[0] < alphas[1] and scales[0] < scales[1], "alfa %s, scala %s" % [str(alphas), str(scales)])
	var color: Color = (glow.material_override as StandardMaterial3D).albedo_color
	var wanted: Color = _data.burrow_glow_color
	_check(group, "del colore della carica", is_equal_approx(color.r, wanted.r) and is_equal_approx(color.g, wanted.g) and is_equal_approx(color.b, wanted.b), "")
	var sprite: Sprite3D = squad._view_sprites[TALPA]
	var side: Vector2 = Vector2(sprite.texture.get_width(), sprite.texture.get_height()) * sprite.pixel_size
	var expected_size: float = side.y * _data.burrow_glow_size
	_check(group, "al centro del disegno, dietro lo sprite, grande %.2f (il disegno di questo stadio)" % expected_size, is_zero_approx(glow.position.x) and is_equal_approx(glow.position.y, side.y * 0.5) and glow.position.z < 0.0 and _near((glow.mesh as QuadMesh).size.x, expected_size), "posizione %s, lato %.3f" % [glow.position, (glow.mesh as QuadMesh).size.x])
	# Il mucchio di terra sopra di lei sotto terra.
	var radii: Array = []
	var colors: Array = []
	for share: float in [0.0, 1.0]:
		squad._set_burrow_charge(TALPA, _data.burrow_charge_max * share)
		radii.append(squad._head_mound_radius(TALPA))
		colors.append(squad._head_mound_color(TALPA))
	var lighter: bool = (colors[1] as Color).get_luminance() > (colors[0] as Color).get_luminance()
	_check(group, "il mucchio di terra sopra di lei: %.2f a carica zero, %.2f a carica piena, più chiaro" % [Squad.DIRT_HEAD, Squad.DIRT_HEAD * (1.0 + _data.burrow_mound_growth)], _near(radii[0], Squad.DIRT_HEAD) and _near(radii[1], Squad.DIRT_HEAD * (1.0 + _data.burrow_mound_growth)) and lighter, "raggi %s" % str(radii))
	# Sotto terra lo sprite (e il bagliore) non si vedono.
	_send(SIDE_BOTTOM)
	await _wait_under()
	await _wait(0.1)
	_check(group, "sotto terra il bagliore è spento (si vede solo il mucchio)", not glow.visible and not squad._views[TALPA].visible and squad._underground[TALPA] == 1, "")
	await _wait_settled(_side_center(SIDE_BOTTOM))
	squad._set_burrow_charge(TALPA, 0.0)


# --- 9. Gallerie profonde ---------------------------------------------------------------------

func _test_deep_tunnels() -> void:
	var p: PassiveData = _data.stages[2].passives[1]
	var group: String = p.display_name
	_current = group
	_check(group, "è la passiva dello stadio 3 al posto di Schegge (x%.0f)" % p.multiplier, p.effect == PassiveData.Effect.DEEP_TUNNELS and p.display_name == "Gallerie profonde" and p.multiplier > 1.0, "")
	_check(group, "allo stadio 3 la carica c'è ancora (HUD \"%s\")" % hud.shown_burrow_charge(TALPA), hud.shown_burrow_charge(TALPA).begins_with("Carica ") and squad._behavior(TALPA) == MonsterData.Behavior.UNDERGROUND_EDGE, "")
	for with: bool in [false, true]:
		squad.set_passive(TALPA, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		await _park(SIDE_TOP if with else SIDE_BOTTOM)
		squad._set_burrow_charge(TALPA, 0.0)
		await _wait(0.1)
		var from: int = _log.size()
		await _send_and_settle(SIDE_BOTTOM if with else SIDE_TOP)
		var rate: float = _data.burrow_charge_per_second * (p.multiplier if with else 1.0)
		_check_rate("%s, %s" % [group, tag], _log.slice(from), rate, 0.0)
	squad.set_passive(TALPA, null)
	squad._set_burrow_charge(TALPA, 0.0)


# --- L'evoluzione ----------------------------------------------------------------------

func _evolve(stage: int) -> void:
	_current = "evoluzione"
	await _wait_free()
	squad.on_stage_change_requested(TALPA, stage, null)
	await _wait(0.3)
	if stage == 1:
		var full: Array[TechniqueData] = [FAULT_LINE, BOULDER_TOSS, TREMOR, UNDERMINE]
		_check("evoluzione", "allo stadio 2 arriva Undermine nel quarto posto (%s)" % _names_of(full), _has_moves(TALPA, full), _moves_text(TALPA))


# --- Per guardare ----------------------------------------------------------------------

func _show_pose() -> void:
	await _wait(0.5)
	await _evolve(1)
	if _pose == 1:
		_current = "posa: sotto terra si carica, lo Spuntone la fa uscire"
		# Da destra a sinistra e ritorno: così si vede bene a schermo.
		var side: int = SIDE_RIGHT
		while true:
			_kill_all()
			await _park(side)
			side = (side + 2) % 4
			# Nemici lungo la strada e all'arrivo: lo Spuntone la fa uscire.
			var target: Vector2 = _tamer_pos() + _side_center(side)
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in 8:
				points.append(target.lerp(_tamer_pos(), 0.25 + 0.05 * k) + Vector2.from_angle(TAU * k / 8.0) * 0.9)
			_place(points)
			_frozen[TALPA] = true
			_send(side)
			await _wait(1.6)
			_frozen[TALPA] = false
			squad._attack_timer[TALPA] = 0.0
			await _wait(3.0)
			_frozen[TALPA] = true
	else:
		_current = "posa: Fault Line a carica piena"
		while true:
			await _park(SIDE_RIGHT)
			squad._set_burrow_charge(TALPA, _data.burrow_charge_max)
			await _wait(1.0)
			await _cast_fault_line()
			await _wait(2.0)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _goal_row(goal: MoveEntry.Goal) -> MoveEntry:
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == goal:
			return entry
	return null


func _tamer_pos() -> Vector2:
	return Vector2(tamer.global_position.x, tamer.global_position.z)


# Il centro del lato side dell'anello del Perimetro (rispetto al domatore).
func _side_center(side: int) -> Vector2:
	var length: float = squad._loop[side].distance_to(squad._loop[(side + 1) % squad._loop.size()])
	return squad._point_on_loop(squad._loop_starts[side] + length * 0.5)


# La prova fa credere alla squadra che i nemici siano dal lato side: la talpa
# ci va (subito, senza aspettare il prossimo controllo).
func _send(side: int) -> void:
	_forced_side = side
	var counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	counts[side] = 100
	squad.on_threat_updated(true, Vector2.INF, counts, Vector2.INF, Vector2.INF)
	squad._check_timer[TALPA] = 0.0


# Porta la talpa al centro del lato side e aspetta che sia ferma lì.
func _park(side: int) -> void:
	_send(side)
	await _wait_settled(_side_center(side))


# Manda la talpa al lato side e aspetta l'arrivo.
func _send_and_settle(side: int) -> void:
	_send(side)
	await _wait_settled(_side_center(side))


# Un viaggio fino al lato side; appena è sotto terra la carica va al massimo
# (da sotto il massimo: conta come carica piena nuova).
func _trip_with_full(side: int) -> void:
	_send(side)
	await _wait_under()
	squad._set_burrow_charge(TALPA, 0.0)
	squad._set_burrow_charge(TALPA, _data.burrow_charge_max)
	await _wait_settled(_side_center(side))


# Aspetta che la talpa sia ferma (non si sposta da SETTLE_SECONDS) al centro
# del lato (offset dal domatore). Risponde se ci è arrivata.
func _wait_settled(spot: Vector2) -> bool:
	var waited: float = 0.0
	var still: float = 0.0
	var last: Vector2 = squad._world_positions[TALPA]
	while waited < WAIT_LIMIT:
		await _wait(0.05)
		waited += 0.05
		var now: Vector2 = squad._world_positions[TALPA]
		still = still + 0.05 if now.distance_to(last) < 0.0001 else 0.0
		last = now
		if still >= SETTLE_SECONDS and now.distance_to(_tamer_pos() + spot) <= ARRIVE_SLACK and squad._held[TALPA] == 0:
			return true
	return false


func _wait_under() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._underground[TALPA] == 0:
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lascia partire un solo Spuntone della talpa: risponde [frame, punto,
# raggio, colpo, carica subito dopo] (vuoto se non parte).
func _one_spike() -> Array:
	var from: int = _spikes.size()
	_frozen[TALPA] = false
	squad._attack_timer[TALPA] = 0.0
	var waited: float = 0.0
	while _spikes.size() == from and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_frozen[TALPA] = true
	squad._attack_timer[TALPA] = INF
	await _wait(0.1)
	return _spikes[from] if _spikes.size() > from else []


# Fault Line dalla talpa ferma al suo posto, verso il domatore, con un nemico
# sulla linea; aspetta che parta e che colpisca.
func _cast_fault_line() -> void:
	var slot: int = _slot_of_move(TALPA, FAULT_LINE)
	_kill_all()
	await _wait(0.1)
	await _wait_free()
	var origin: Vector2 = squad._world_positions[TALPA]
	var direction: Vector2 = (_tamer_pos() - origin).normalized()
	_place([origin + direction * LINE_TARGET_DISTANCE])
	_cast(slot, origin, origin + direction * FAULT_LINE.attack_range)
	await _wait_launch(slot)
	await _wait(0.2)


# Mette nemici di prova nei punti dati, inchiodati (non si muovono).
func _place(points: PackedVector2Array) -> void:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var at: Vector2 = _tamer_pos()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che la tecnica slot parta: risponde [tempo, origine, frame, a, b,
# carica al lancio] (vuoto se non parte).
func _wait_launch(slot: int) -> Array:
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


# Aspetta che la talpa non abbia tecniche in coda e non stia scattando.
func _wait_free() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._held[TALPA] == 1:
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lancio pronto subito: in coda a Focus chiuso, così parte al prossimo giro
# della squadra. a e b come li darebbe la mira.
func _cast(slot: int, a: Vector2, b: Vector2) -> void:
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var list: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			list.append(_techniques[slot].source_file())
	return list == expected


func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)

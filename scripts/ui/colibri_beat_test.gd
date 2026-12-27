extends CanvasLayer
## Scena di prova del passo M13 del piano delle mosse: il colibrì e il battito.
## Squadra: il colibrì, la medusa e la talpa. Il colibrì parte con Needlestorm
## e Feather Dart (set_start_moves) più la sua firma dello stadio 1, Wing
## Frenzy.
## Controlla:
## 1. all'inizio: il battito c'è, a zero, e si vede nell'HUD e nella scheda del
##    colibrì nella lista del Focus; le descrizioni delle mosse;
## 2. l'obiettivo "battito al massimo per 60 s in tutto" (Downdraft), contato
##    dal sistema Mosse coi secondi passati al massimo (anche a pezzi);
## 3. gli aghi della Raffica a segno lo fanno salire, uno per uno; gli aghi a
##    vuoto no, e nemmeno gli attacchi base degli altri;
## 4. gli aghi di Needlestorm a segno lo fanno salire; Feather Dart no;
## 5. senza aghi a segno cala: niente per i primi secondi, poi a velocità
##    costante fino a zero;
## 6. più battito, più Velocità d'attacco (la Raffica riparte prima, gli aghi
##    sono più fitti) e più Velocità di movimento;
## 7. Wing Frenzy lo porta al massimo, senza colpire;
## 8. Heartpiercer (stadio 2) lo spende tutto: danno in proporzione a quanto
##    era alto, poi il battito è a zero e il suo colpo non lo fa risalire;
## 9. Turbine (stadio 3, al posto di Occhio del ciclone): al battito massimo la
##    Raffica spara un ago in più, sotto il massimo no;
## 10. come si vede: l'alone attorno allo sprite (spento a zero, più grande e
##    più forte con più battito, che pulsa più in fretta, al centro del
##    disegno, dietro lo sprite; anche allo stadio 3).
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Battito del colibrì: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono, inchiodati, e toglie gli altri; gli attacchi base dei tre mostri
## sono fermi (la prova tiene lontano il loro prossimo colpo) tranne quando la
## prova lascia partire una Raffica sola; il colibrì non cambia posto sul bordo.
##
## -- --pose=1 (il colibrì fra i nemici: il battito che sale con la Raffica e
## l'alone che batte) o --pose=2 (Wing Frenzy e poi Heartpiercer a battito
## pieno, ripetuti): niente prove, per guardare.

const COLIBRI: int = 0
const MEDUSA: int = 1
const TALPA: int = 2
const WING_FRENZY: TechniqueData = preload("res://data/moves/signatures/wing_frenzy.tres")
const HEARTPIERCER: TechniqueData = preload("res://data/moves/signatures/heartpiercer.tres")
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const FEATHER_DART: TechniqueData = preload("res://data/moves/body/feather_dart.tres")
## Le quote di battito a cui si provano velocità e Heartpiercer.
const SHARES: Array[float] = [0.0, 0.5, 1.0]
## Tolleranza relativa sui numeri.
const NUMBER_TOLERANCE: float = 0.01
## Tolleranza sul battito mentre cala (punti), per i frame di differenza.
const FADE_TOLERANCE: float = 0.3
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 10.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## A che distanza dal colibrì si mettono i nemici (verso il domatore).
const ENEMY_DISTANCE: float = 3.0
## Per tenere fermo il colibrì nel suo punto (secondi al prossimo cambio).
const STAY_PLANTED: float = 100000.0
## Per quanti secondi di gioco aspettare che gli aghi arrivino.
const FLIGHT_WAIT: float = 0.8

static var _quit_at_end: bool = false
static var _pose: int = 0

## Colibrì, medusa, talpa.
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
# Battito tenuto (niente calo): la prova azzera l'attesa a ogni frame.
var _hold: bool = false

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, frame, a, b, battito al lancio]
var _areas: Array = []  # dal combattimento, colpi di lancio: [frame, forma, a, misura, colpo]
var _empowered: Array = []  # [frame, slot, danno x]
var _beat_events: Array = []  # [frame, battito, massimo]
var _max_seconds: Array = []  # [frame, mostro]
var _shots: Array = []  # colpi che volano del colibrì: [frame, tempo, colpo]
var _struck: Array = []  # [frame, quanti, autore, tecnica]
var _goals: Array = []  # [mostro, riga]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[COLIBRI]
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
		_launches[slot] = [_time, origin, Engine.get_process_frames(), a, b, squad.heartbeat_of(COLIBRI)])
	squad.technique_empowered.connect(func(slot: int, damage_multiplier: float) -> void:
		_empowered.append([Engine.get_process_frames(), slot, damage_multiplier]))
	squad.heartbeat_changed.connect(func(monster: int, beat: float, maximum: float) -> void:
		if monster == COLIBRI:
			_beat_events.append([Engine.get_process_frames(), beat, maximum]))
	squad.heartbeat_max_second.connect(func(monster: int) -> void:
		_max_seconds.append([Engine.get_process_frames(), monster]))
	squad.base_attack_fired.connect(func(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
		if attack.source == COLIBRI:
			_shots.append([Engine.get_process_frames(), _time, attack]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		if attack.technique != null and attack.can_react:
			_areas.append([Engine.get_process_frames(), shape, a, size, attack]))
	horde.enemies_struck.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		_struck.append([Engine.get_process_frames(), count, source, technique]))
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([monster, entry]))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(COLIBRI, [NEEDLESTORM, FEATHER_DART] as Array[TechniqueData])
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
		# Il colibrì resta nel suo punto sul bordo.
		squad._check_timer[COLIBRI] = STAY_PLANTED
	if _hold:
		squad._heartbeat_idle[COLIBRI] = 0.0
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Battito del colibrì\n%s\nBattito %.1f/%.0f" % [_current, squad.heartbeat_of(COLIBRI), _data.heartbeat_max]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Battito del colibrì: squadra %s, %s, %s." % [_data.name_at(0), squad_members[MEDUSA].name_at(0), squad_members[TALPA].name_at(0)])
	await _wait(1.0)
	await _wait_still()
	_test_start()
	await _test_goal()
	await _test_raffica()
	await _test_needlestorm()
	await _test_fade()
	await _test_speed()
	await _test_wing_frenzy()
	await _test_halo(0)
	await _evolve(1)
	await _test_heartpiercer()
	await _evolve(2)
	await _test_turbine()
	await _test_halo(2)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Battito del colibrì: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Battito del colibrì: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. All'inizio --------------------------------------------------------------

func _test_start() -> void:
	var group: String = "inizio"
	_current = group
	var start: Array[TechniqueData] = [WING_FRENZY, NEEDLESTORM, FEATHER_DART]
	_check(group, "il colibrì parte con %s" % _names_of(start), _has_moves(COLIBRI, start), _moves_text(COLIBRI))
	_check(group, "il colibrì ha il battito (massimo %.0f), gli altri due no" % _data.heartbeat_max, _data.heartbeat_max > 0.0 and squad_members[MEDUSA].heartbeat_max <= 0.0 and squad_members[TALPA].heartbeat_max <= 0.0, "")
	_check(group, "parte a zero", is_zero_approx(squad.heartbeat_of(COLIBRI)) and not _beat_events.is_empty() and is_zero_approx(_beat_events[0][1]) and is_equal_approx(_beat_events[0][2], _data.heartbeat_max), str(_beat_events.slice(0, 1)))
	var max_text: String = "%d" % roundi(_data.heartbeat_max)
	_check(group, "l'HUD lo mostra nella casella del colibrì (\"%s\")" % hud.shown_heartbeat(COLIBRI), hud.shown_heartbeat(COLIBRI) == "Battito 0/" + max_text and hud.shown_heartbeat(MEDUSA) == "", "")
	_check(group, "la scheda del colibrì nella lista del Focus lo mostra (\"%s\")" % wheel.tab_line(COLIBRI), wheel.tab_line(COLIBRI) == "battito 0/" + max_text, "")
	var frenzy_text: String = TechniqueInfo.describe(WING_FRENZY)
	var storm_text: String = TechniqueInfo.describe(NEEDLESTORM)
	var heart_text: String = TechniqueInfo.describe(HEARTPIERCER)
	_check(group, "la lista del Focus descrive Wing Frenzy: \"%s\"" % frenzy_text, frenzy_text.contains("porta il battito al massimo") and WING_FRENZY.effect == TechniqueData.Effect.HEARTBEAT_RUSH and WING_FRENZY.damage <= 0.0, "")
	_check(group, "Needlestorm: \"%s\"" % storm_text, storm_text.contains("fa salire il battito") and NEEDLESTORM.heartbeat_per_hit > 0.0 and FEATHER_DART.heartbeat_per_hit <= 0.0, "")
	_check(group, "Heartpiercer: \"%s\"" % heart_text, heart_text.contains("spende il battito") and HEARTPIERCER.spends_heartbeat and HEARTPIERCER.heartbeat_damage_bonus > 0.0, "")


# --- 2. L'obiettivo di Downdraft --------------------------------------------------

# Ogni secondo di gioco passato col battito al massimo conta 1, anche a pezzi;
# sotto il massimo non conta. Dopo goal_count secondi l'obiettivo è raggiunto
# (dal passo M26 Downdraft ha il suo file: va in attesa della pausa).
func _test_goal() -> void:
	var group: String = "obiettivo"
	_current = group
	var row: MoveEntry = _goal_row(MoveEntry.Goal.HEARTBEAT_MAX_SECONDS)
	_check(group, "la riga della lista: %s %d → %s, contata" % [row.goal_text if row != null else "?", row.goal_count if row != null else 0, row.planned_name if row != null else "?"], row != null and row.planned_name == "Downdraft" and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.HEARTBEAT_MAX_SECONDS), "")
	if row == null:
		return
	_kill_all()
	# Al massimo per 3,3 s: 3 secondi contati.
	var from: int = _max_seconds.size()
	_hold = true
	squad._set_heartbeat(COLIBRI, _data.heartbeat_max)
	await _wait(3.3)
	squad._set_heartbeat(COLIBRI, _data.heartbeat_max - 1.0)
	var counted: int = moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS)
	var signals: int = _max_seconds.size() - from
	_check(group, "3,3 s al massimo: 3 secondi (segnali %d, contati %d)" % [signals, counted], signals == 3 and counted == 3, "")
	var expected_text: String = "%s %d/%d → %s" % [MovesSystem.GOAL_WORDS[MoveEntry.Goal.HEARTBEAT_MAX_SECONDS], 3, row.goal_count, row.planned_name]
	_check(group, "l'HUD mostra \"%s\"" % expected_text, hud.shown_goal(COLIBRI) == expected_text, "HUD: \"%s\"" % hud.shown_goal(COLIBRI))
	# Sotto il massimo (tenuto lì): niente.
	await _wait(1.5)
	_check(group, "sotto il massimo i secondi non contano", moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS) == 3 and _max_seconds.size() - from == 3, "contati %d" % moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS))
	# Due pezzi di 0,6 s al massimo fanno un secondo (si conta in tutto).
	for piece: int in 2:
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max)
		await _wait(0.6)
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max - 1.0)
		await _wait(0.3)
	_check(group, "due pezzi da 0,6 s al massimo contano un secondo (in tutto)", moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS) == 4, "contati %d" % moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS))
	_check(group, "la medusa e la talpa non contano", moves.goal_count(MEDUSA, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS) == 0 and moves.goal_count(TALPA, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS) == 0 and _max_seconds.all(func(m: Array) -> bool: return m[1] == COLIBRI), "")
	# Fino al conto della riga: i secondi che mancano tranne uno arrivano dal
	# segnale della squadra (come se fossero passati), l'ultimo dal gioco.
	for k: int in row.goal_count - 5:
		squad.heartbeat_max_second.emit(COLIBRI)
	var reached_from: int = _goals.size()
	squad._set_heartbeat(COLIBRI, _data.heartbeat_max)
	await _wait(1.3)
	squad._set_heartbeat(COLIBRI, _data.heartbeat_max - 1.0)
	var reached: Array = _goals.slice(reached_from).filter(func(g: Array) -> bool: return g[0] == COLIBRI and g[1] == row)
	_check(group, "a %d secondi l'obiettivo è raggiunto: Downdraft (col suo file dal passo M26) va in attesa della pausa, una volta" % row.goal_count, reached.size() == 1 and moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS) == row.goal_count and row.move != null and moves.pending_moves(COLIBRI).size() == 1 and moves.pending_moves(COLIBRI)[0] == row.move, "raggiunti %d, conto %d, in attesa %d" % [reached.size(), moves.goal_count(COLIBRI, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS), moves.pending_moves(COLIBRI).size()])
	squad._set_heartbeat(COLIBRI, _data.heartbeat_max)
	await _wait(1.3)
	_check(group, "altri secondi al massimo non lo raggiungono di nuovo (Downdraft in attesa una volta sola)", _goals.slice(reached_from).size() == 1 and moves.pending_moves(COLIBRI).size() == 1, "")
	_hold = false
	squad._set_heartbeat(COLIBRI, 0.0)


# --- 3. Gli aghi della Raffica ---------------------------------------------------

func _test_raffica() -> void:
	var group: String = "Raffica"
	_current = group
	_kill_all()
	await _wait(0.3)
	squad._set_heartbeat(COLIBRI, 0.0)
	var target: Vector2 = _spot(ENEMY_DISTANCE)
	_place([target])
	var struck_from: int = _struck.size()
	var shots: Array = await _one_burst()
	await _wait(FLIGHT_WAIT)
	var needles: Array = shots.filter(func(s: Array) -> bool: return (s[2] as AttackInfo).technique == null)
	var struck: Array = _struck.slice(struck_from).filter(func(s: Array) -> bool: return s[2] == COLIBRI and s[3] == null)
	var gain: float = _data.heartbeat_per_needle * _data.base_attack_hits
	_check(group, "la Raffica spara %d aghi, e l'orda dice che ognuno è andato a segno (enemies_struck senza tecnica, uno per ago)" % _data.base_attack_hits, needles.size() == _data.base_attack_hits and struck.size() == _data.base_attack_hits and struck.all(func(s: Array) -> bool: return s[1] == 1), "aghi %d, a segno %d" % [needles.size(), struck.size()])
	_check(group, "il battito sale di %.1f per ago: %.1f" % [_data.heartbeat_per_needle, gain], _near(squad.heartbeat_of(COLIBRI), gain), "battito %.2f" % squad.heartbeat_of(COLIBRI))
	_check(group, "l'HUD e la lista del Focus lo seguono", hud._heartbeat.get(COLIBRI, Vector2.ZERO).is_equal_approx(Vector2(gain, _data.heartbeat_max)) and wheel._heartbeat[COLIBRI].is_equal_approx(Vector2(gain, _data.heartbeat_max)), "HUD %s, lista %s" % [hud._heartbeat.get(COLIBRI), wheel._heartbeat[COLIBRI]])
	# Gli aghi a vuoto: il nemico tolto appena la Raffica parte.
	squad._set_heartbeat(COLIBRI, 0.0)
	struck_from = _struck.size()
	var missed: Array = await _one_burst(true)
	await _wait(FLIGHT_WAIT)
	var missed_struck: Array = _struck.slice(struck_from).filter(func(s: Array) -> bool: return s[2] == COLIBRI)
	_check(group, "aghi a vuoto (il nemico tolto appena la Raffica parte): il battito non sale", not missed.is_empty() and missed_struck.is_empty() and is_zero_approx(squad.heartbeat_of(COLIBRI)), "aghi %d, a segno %d, battito %.2f" % [missed.size(), missed_struck.size(), squad.heartbeat_of(COLIBRI)])
	# Gli attacchi base della medusa sullo stesso nemico: niente.
	_place([target])
	_frozen[MEDUSA] = false
	squad._attack_timer[MEDUSA] = 0.0
	await _wait(0.4)
	_frozen[MEDUSA] = true
	_check(group, "gli attacchi base degli altri non lo fanno salire", is_zero_approx(squad.heartbeat_of(COLIBRI)), "battito %.2f" % squad.heartbeat_of(COLIBRI))
	_kill_all()
	await _wait(0.2)


# --- 4. Needlestorm e Feather Dart -----------------------------------------------

func _test_needlestorm() -> void:
	var group: String = "Needlestorm"
	_current = group
	_kill_all()
	await _wait(0.3)
	squad._set_heartbeat(COLIBRI, 0.0)
	var target: Vector2 = _spot(ENEMY_DISTANCE)
	_place([target])
	var slot: int = _slot_of_move(COLIBRI, NEEDLESTORM)
	var technique: TechniqueData = _techniques[slot]
	var struck_from: int = _struck.size()
	var shots_from: int = _shots.size()
	_cast(slot, target, target)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	await _wait(technique.duration + FLIGHT_WAIT)
	var needles: Array = _shots.slice(shots_from).filter(func(s: Array) -> bool: return (s[2] as AttackInfo).technique == technique)
	var struck: Array = _struck.slice(struck_from).filter(func(s: Array) -> bool: return s[2] == COLIBRI and s[3] == technique)
	var expected: float = minf(technique.hits * NEEDLESTORM.heartbeat_per_hit, _data.heartbeat_max)
	_check(group, "%d aghi, tutti a segno (uno per volta con la tecnica)" % technique.hits, needles.size() == technique.hits and struck.size() == technique.hits and struck.all(func(s: Array) -> bool: return s[1] == 1), "aghi %d, a segno %d" % [needles.size(), struck.size()])
	_check(group, "ogni ago a segno lo fa salire di %.1f: %.1f" % [NEEDLESTORM.heartbeat_per_hit, expected], _near(squad.heartbeat_of(COLIBRI), expected), "battito %.2f" % squad.heartbeat_of(COLIBRI))
	# Feather Dart (le ali): colpisce, ma non è un ago che lo fa salire.
	await _wait_free([COLIBRI])
	var dart: int = _slot_of_move(COLIBRI, FEATHER_DART)
	var before: float = squad.heartbeat_of(COLIBRI)
	var areas_from: int = _areas.size()
	var origin: Vector2 = squad._world_positions[COLIBRI]
	_cast(dart, origin, origin + (target - origin).normalized() * _techniques[dart].attack_range)
	var dart_launch: Array = await _wait_launch(dart)
	await _wait(0.1)
	var dart_hits: Array = _areas.slice(areas_from).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == _techniques[dart])
	_check(group, "Feather Dart colpisce il nemico ma non lo fa salire", not dart_launch.is_empty() and dart_hits.size() == 1 and _near(squad.heartbeat_of(COLIBRI), before), "colpi %d, battito %.2f (prima %.2f)" % [dart_hits.size(), squad.heartbeat_of(COLIBRI), before])
	_kill_all()
	await _wait(0.2)


# --- 5. Senza aghi a segno cala ----------------------------------------------------

func _test_fade() -> void:
	var group: String = "calo"
	_current = group
	_kill_all()
	var start: float = _data.heartbeat_max * 0.8
	squad._set_heartbeat(COLIBRI, 0.0)
	squad._gain_heartbeat(COLIBRI, start)
	var from: float = _time
	await _wait(_data.heartbeat_idle_seconds - 0.4)
	_check(group, "per i primi %.1f s resta (%.1f)" % [_data.heartbeat_idle_seconds, start], is_equal_approx(squad.heartbeat_of(COLIBRI), start), "battito %.2f" % squad.heartbeat_of(COLIBRI))
	await _wait(1.4)
	var expected: float = start - (_time - from - _data.heartbeat_idle_seconds) * _data.heartbeat_fade_per_second
	_check(group, "poi cala di %.1f al secondo (adesso circa %.2f)" % [_data.heartbeat_fade_per_second, expected], absf(squad.heartbeat_of(COLIBRI) - expected) <= FADE_TOLERANCE, "battito %.2f" % squad.heartbeat_of(COLIBRI))
	var events_from: int = _beat_events.size()
	var shown: float = hud._heartbeat.get(COLIBRI, Vector2.ZERO).x
	_check(group, "l'HUD segue il calo a piccoli passi", absf(shown - squad.heartbeat_of(COLIBRI)) <= _data.heartbeat_max * Squad.HEARTBEAT_SIGNAL_STEP + 0.001, "HUD %.2f, battito %.2f" % [shown, squad.heartbeat_of(COLIBRI)])
	await _wait(start / _data.heartbeat_fade_per_second + 0.5)
	var steps: int = _beat_events.size() - events_from
	_check(group, "fino a zero (HUD %s); i segnali sono a passi, non uno per frame (%d)" % [hud.shown_heartbeat(COLIBRI), steps], is_zero_approx(squad.heartbeat_of(COLIBRI)) and hud.shown_heartbeat(COLIBRI) == "Battito 0/%d" % roundi(_data.heartbeat_max) and steps > 3 and steps < 60, "battito %.2f" % squad.heartbeat_of(COLIBRI))


# --- 6. Velocità d'attacco e di movimento --------------------------------------------

# Per ogni quota: la squadra dà +bonus · quota alla Velocità d'attacco e di
# movimento; la Raffica vera riparte dopo l'intervallo diviso per quella
# velocità, e i suoi aghi sono più fitti.
func _test_speed() -> void:
	var group: String = "velocità"
	_current = group
	_kill_all()
	await _wait(0.3)
	var target: Vector2 = _spot(ENEMY_DISTANCE)
	_place([target])
	var stat: float = squad._stat_multiplier(COLIBRI, MonsterData.Stat.ATTACK_SPEED)
	var intervals: Array = []
	for share: float in SHARES:
		var tag: String = "battito a %.0f%%" % (share * 100.0)
		_hold = true
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max * share)
		var attack_x: float = 1.0 + _data.heartbeat_attack_speed_bonus * share
		var move_x: float = 1.0 + _data.heartbeat_move_speed_bonus * share
		var plain_move: float = _data.move_speed * squad._stat_multiplier(COLIBRI, MonsterData.Stat.MOVE_SPEED)
		_check(group, "%s: velocità d'attacco x%.2f, di movimento x%.2f" % [tag, attack_x, move_x], _near(squad._heartbeat_speed(COLIBRI, MonsterData.Stat.ATTACK_SPEED), attack_x) and _near(squad._move_speed(COLIBRI), plain_move * move_x) and _near(squad._hit_gap(COLIBRI, _data), _data.base_hit_gap / (stat * attack_x)), "attacco x%.3f, movimento %.3f (senza %.3f)" % [squad._heartbeat_speed(COLIBRI, MonsterData.Stat.ATTACK_SPEED), squad._move_speed(COLIBRI), plain_move])
		# La Raffica vera: il prossimo attacco base fra intervallo / velocità.
		var next: float = await _burst_interval()
		var expected: float = _data.base_attack_interval / (stat * attack_x)
		_check(group, "%s: la Raffica riparte dopo %.3f s (senza battito %.3f)" % [tag, expected, _data.base_attack_interval / stat], _near(next, expected), "%.3f s" % next)
		intervals.append(next)
		await _wait(FLIGHT_WAIT)
	_hold = false
	_check(group, "più battito, più in fretta", intervals.size() == 3 and intervals[0] > intervals[1] and intervals[1] > intervals[2], str(intervals))
	_kill_all()
	squad._set_heartbeat(COLIBRI, 0.0)
	await _wait(0.2)


# --- 7. Wing Frenzy ----------------------------------------------------------------

func _test_wing_frenzy() -> void:
	var group: String = WING_FRENZY.display_name
	_current = group
	_kill_all()
	await _wait(0.2)
	await _wait_free([COLIBRI])
	squad._set_heartbeat(COLIBRI, 0.0)
	var slot: int = _slot_of_move(COLIBRI, WING_FRENZY)
	var areas_from: int = _areas.size()
	var origin: Vector2 = squad._world_positions[COLIBRI]
	_cast(slot, origin, origin)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	_check(group, "porta il battito al massimo nel frame del lancio (%.1f)" % _data.heartbeat_max, is_equal_approx(launch[5], _data.heartbeat_max) and is_equal_approx(hud._heartbeat.get(COLIBRI, Vector2.ZERO).x, _data.heartbeat_max), "al lancio %.2f" % launch[5])
	await _wait(0.2)
	var hits: Array = _areas.slice(areas_from).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == _techniques[slot])
	_check(group, "non colpisce nessuno (nessun colpo d'area)", hits.is_empty(), "%d colpi" % hits.size())
	_check(group, "HUD \"%s\", lista del Focus \"%s\"" % [hud.shown_heartbeat(COLIBRI), wheel.tab_line(COLIBRI)], hud.shown_heartbeat(COLIBRI) == "Battito %d/%d" % [roundi(_data.heartbeat_max), roundi(_data.heartbeat_max)] and wheel.tab_line(COLIBRI) == "battito %d/%d" % [roundi(_data.heartbeat_max), roundi(_data.heartbeat_max)], "")
	_check(group, "per %s secondi resta al massimo" % WING_FRENZY.duration, is_equal_approx(squad.heartbeat_of(COLIBRI), _data.heartbeat_max), "")
	await _wait(WING_FRENZY.duration + _data.heartbeat_idle_seconds + 0.5)
	_check(group, "senza aghi a segno poi cala", squad.heartbeat_of(COLIBRI) < _data.heartbeat_max, "battito %.2f" % squad.heartbeat_of(COLIBRI))
	squad._set_heartbeat(COLIBRI, 0.0)


# --- 8. Heartpiercer ---------------------------------------------------------------

func _test_heartpiercer() -> void:
	var group: String = HEARTPIERCER.display_name
	_current = group
	var slot: int = _slot_of_move(COLIBRI, HEARTPIERCER)
	if slot == -1:
		_check(group, "il colibrì ce l'ha allo stadio 2", false, _moves_text(COLIBRI))
		return
	var technique: TechniqueData = _techniques[slot]
	var damages: Array = []
	for share: float in SHARES:
		var tag: String = "battito a %.0f%%" % (share * 100.0)
		_kill_all()
		await _wait(0.2)
		await _wait_free([COLIBRI])
		var target: Vector2 = _spot(ENEMY_DISTANCE)
		_place([target])
		_hold = true
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max * share)
		var areas_from: int = _areas.size()
		_cast(slot, target, target)
		var launch: Array = await _wait_launch(slot)
		_hold = false
		if launch.is_empty():
			_check(group, "%s: parte" % tag, false, "")
			continue
		var multiplier: float = 1.0 + technique.heartbeat_damage_bonus * share
		var used: Array = _empowered.filter(func(u: Array) -> bool: return u[0] == launch[2] and u[1] == slot)
		_check(group, "%s: lo spende per un colpo x%.2f" % [tag, multiplier], used.size() == 1 and _near(used[0][2], multiplier), str(used.map(func(u: Array) -> String: return "x%.3f" % u[2])))
		_check(group, "%s: subito dopo il lancio il battito è a zero" % tag, is_zero_approx(launch[5]), "al lancio %.2f" % launch[5])
		await _wait(0.2)
		var hits: Array = _areas.slice(areas_from).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == technique)
		_check(group, "%s: il colpo fa %.2f (base %.2f)" % [tag, technique.damage * multiplier, technique.damage], hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, technique.damage * multiplier), str(hits.map(func(h: Array) -> String: return "%.2f" % (h[4] as AttackInfo).damage)))
		if not hits.is_empty():
			damages.append((hits[0][4] as AttackInfo).damage)
		_check(group, "%s: il suo colpo non lo fa risalire" % tag, is_zero_approx(squad.heartbeat_of(COLIBRI)), "battito %.2f" % squad.heartbeat_of(COLIBRI))
	var ok: bool = damages.size() == 3 and _near(damages[1] - damages[0], (damages[2] - damages[0]) * 0.5) and damages[2] > damages[0] * 2.5
	_check(group, "il colpo cresce in proporzione al battito (pieno: x%.0f)" % (1.0 + technique.heartbeat_damage_bonus), ok, str(damages))
	_kill_all()
	await _wait(0.2)


# --- 9. Turbine ---------------------------------------------------------------------

func _test_turbine() -> void:
	var p: PassiveData = _data.stages[2].passives[0]
	var group: String = p.display_name
	_current = group
	_check(group, "è la passiva dello stadio 3 al posto di Occhio del ciclone (+%d ago)" % p.count, p.effect == PassiveData.Effect.TURBINE and p.count >= 1 and p.display_name == "Turbine", "")
	var cases: Array = [[false, 1.0, 0], [true, 1.0, p.count], [true, 0.5, 0]]
	for case: Array in cases:
		var with: bool = case[0]
		var share: float = case[1]
		var tag: String = "%s, battito a %.0f%%" % ["con la passiva" if with else "senza", share * 100.0]
		squad.set_passive(COLIBRI, p if with else null)
		_kill_all()
		await _wait(0.2)
		_place([_spot(ENEMY_DISTANCE)])
		_hold = true
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max * share)
		var shots: Array = await _one_burst()
		await _wait(FLIGHT_WAIT)
		_hold = false
		var needles: Array = shots.filter(func(s: Array) -> bool: return (s[2] as AttackInfo).technique == null)
		var expected: int = _data.base_attack_hits + case[2]
		_check(group, "%s: la Raffica spara %d aghi" % [tag, expected], needles.size() == expected, "%d aghi" % needles.size())
	squad.set_passive(COLIBRI, null)
	squad._set_heartbeat(COLIBRI, 0.0)
	_kill_all()
	await _wait(0.2)


# --- 10. L'alone ----------------------------------------------------------------------

func _test_halo(stage: int) -> void:
	var group: String = "alone (stadio %d)" % (stage + 1)
	_current = group
	var halo: MeshInstance3D = squad._heartbeat_halos[COLIBRI] if COLIBRI < squad._heartbeat_halos.size() else null
	_check(group, "c'è un alone attaccato allo sprite del colibrì, e solo a lui", halo != null and is_instance_valid(halo) and halo.get_parent() == squad._view_sprites[COLIBRI] and squad._heartbeat_halos[MEDUSA] == null and squad._heartbeat_halos[TALPA] == null, "")
	if halo == null:
		return
	_kill_all()
	_hold = true
	squad._set_heartbeat(COLIBRI, 0.0)
	await _wait(0.1)
	_check(group, "spento a battito zero", not halo.visible, "")
	var alphas: Array = []
	var sizes: Array = []
	var speeds: Array = []
	for share: float in [0.3, 1.0]:
		squad._set_heartbeat(COLIBRI, _data.heartbeat_max * share)
		# Quanto pulsa: la scala più grande e più piccola in un po' di frame,
		# e quanto va avanti il battito dell'alone in un secondo reale.
		var low: float = INF
		var high: float = 0.0
		var phase_turns: float = 0.0
		var last_phase: float = squad._halo_phase[COLIBRI]
		var real: float = 0.0
		while real < 1.0:
			await get_tree().process_frame
			real += get_process_delta_time()
			low = minf(low, halo.scale.x)
			high = maxf(high, halo.scale.x)
			phase_turns += fposmod(squad._halo_phase[COLIBRI] - last_phase, 1.0)
			last_phase = squad._halo_phase[COLIBRI]
		alphas.append((halo.material_override as StandardMaterial3D).albedo_color.a)
		sizes.append((low + high) * 0.5)
		speeds.append(phase_turns / real)
		_check(group, "battito a %.0f%%: acceso e pulsa (scala da %.2f a %.2f)" % [share * 100.0, low, high], halo.visible and high > low * 1.05, "")
	_check(group, "con più battito è più forte, più grande e pulsa più in fretta", alphas[0] < alphas[1] and sizes[0] < sizes[1] and speeds[0] < speeds[1], "alfa %s, scala %s, battiti al secondo %s" % [str(alphas), str(sizes), str(speeds)])
	var color: Color = (halo.material_override as StandardMaterial3D).albedo_color
	var air: Color = _data.primary_type.color
	_check(group, "del colore dell'Aria", is_equal_approx(color.r, air.r) and is_equal_approx(color.g, air.g) and is_equal_approx(color.b, air.b), "")
	var sprite: Sprite3D = squad._view_sprites[COLIBRI]
	var side: Vector2 = Vector2(sprite.texture.get_width(), sprite.texture.get_height()) * sprite.pixel_size
	var expected_size: float = side.y * _data.heartbeat_halo_size
	_check(group, "al centro del disegno, dietro lo sprite, grande %.2f (il disegno di questo stadio)" % expected_size, is_zero_approx(halo.position.x) and is_equal_approx(halo.position.y, side.y * 0.5) and halo.position.z < 0.0 and _near((halo.mesh as QuadMesh).size.x, expected_size), "posizione %s, lato %.3f" % [halo.position, (halo.mesh as QuadMesh).size.x])
	_hold = false
	squad._set_heartbeat(COLIBRI, 0.0)


# --- L'evoluzione --------------------------------------------------------------------

func _evolve(stage: int) -> void:
	_current = "evoluzione"
	await _wait_free([COLIBRI])
	squad.on_stage_change_requested(COLIBRI, stage, null)
	await _wait(0.3)
	await _wait_still()
	if stage == 1:
		var full: Array[TechniqueData] = [WING_FRENZY, NEEDLESTORM, FEATHER_DART, HEARTPIERCER]
		_check("evoluzione", "allo stadio 2 arriva Heartpiercer nel quarto posto (%s)" % _names_of(full), _has_moves(COLIBRI, full), _moves_text(COLIBRI))


# --- Per guardare ----------------------------------------------------------------------

func _show_pose() -> void:
	await _wait(0.5)
	if _pose == 2:
		await _evolve(1)
	# Il colibrì sul lato destro del bordo, all'altezza del domatore: così
	# si vede bene a schermo.
	var best: float = INF
	for k: int in 200:
		var distance: float = squad._loop_length * k / 200.0
		var point: Vector2 = squad._point_on_loop(distance)
		if point.x > 0.0 and absf(point.y) < best:
			best = absf(point.y)
			squad._loop_pos[COLIBRI] = distance
	await _wait(1.0)
	await _wait_still()
	_current = "posa %d" % _pose
	while true:
		_kill_all()
		await _wait(0.3)
		await _wait_free([COLIBRI])
		var center: Vector2 = _spot(ENEMY_DISTANCE + 1.0)
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 10:
			points.append(center + Vector2.from_angle(TAU * k / 10.0) * (0.8 + 0.6 * float(k % 3)))
		_place(points)
		if _pose == 1:
			squad._set_heartbeat(COLIBRI, 0.0)
			_frozen[COLIBRI] = false
			squad._attack_timer[COLIBRI] = 0.0
			await _wait(10.0)
			_frozen[COLIBRI] = true
		else:
			var origin: Vector2 = squad._world_positions[COLIBRI]
			_cast(_slot_of_move(COLIBRI, WING_FRENZY), origin, origin)
			await _wait(1.0)
			_cast(_slot_of_move(COLIBRI, HEARTPIERCER), center, center)
			print("posa: lancio al frame %d" % Engine.get_process_frames())
			await _wait(3.0)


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


# La riga della lista da obiettivo del colibrì per goal.
func _goal_row(goal: MoveEntry.Goal) -> MoveEntry:
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == goal:
			return entry
	return null


# Un punto a distance dal colibrì, verso il domatore (dentro il campo).
func _spot(distance: float) -> Vector2:
	var at: Vector2 = squad._world_positions[COLIBRI]
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var toward: Vector2 = (tamer_at - at).normalized() if tamer_at.distance_to(at) > 0.01 else Vector2.RIGHT
	return at + toward * distance


# Lascia partire una sola Raffica del colibrì: risponde i suoi colpi che
# volano ([frame, tempo, colpo]) partiti finché la Raffica non è finita.
# Con remove_target i nemici si tolgono appena parte il primo ago (gli aghi
# vanno a vuoto).
func _one_burst(remove_target: bool = false) -> Array:
	var from: int = _shots.size()
	_frozen[COLIBRI] = false
	squad._attack_timer[COLIBRI] = 0.0
	var waited: float = 0.0
	while _shots.size() == from and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_frozen[COLIBRI] = true
	squad._attack_timer[COLIBRI] = INF
	if remove_target:
		_kill_all()
	# Gli aghi dopo il primo partono da soli, uno ogni hit_gap.
	waited = 0.0
	while squad._hits_left[COLIBRI] > 0 and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _shots.slice(from).filter(func(s: Array) -> bool: return (s[2] as AttackInfo).technique == null)


# Lascia partire una Raffica e risponde fra quanti secondi di gioco la
# squadra fa ripartire la prossima (il suo conto alla rovescia appena dopo).
func _burst_interval() -> float:
	var from: int = _shots.size()
	_frozen[COLIBRI] = false
	squad._attack_timer[COLIBRI] = 0.0
	var waited: float = 0.0
	while _shots.size() == from and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	# Il frame dopo, prima che la squadra lo faccia scorrere: è l'intervallo intero.
	var next: float = squad._attack_timer[COLIBRI]
	_frozen[COLIBRI] = true
	squad._attack_timer[COLIBRI] = INF
	while squad._hits_left[COLIBRI] > 0 and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return next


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
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che il colibrì sia fermo nel suo punto sul bordo.
func _wait_still() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var home: Vector2 = squad._point_on_loop(squad._loop_pos[COLIBRI])
		if squad._offsets[COLIBRI].distance_to(home) < 0.01 and squad._held[COLIBRI] == 0:
			return
		await get_tree().process_frame
		waited += get_process_delta_time()


# Aspetta che la tecnica slot parta: risponde [tempo, origine, frame, a, b,
# battito al lancio] (vuoto se non parte).
func _wait_launch(slot: int) -> Array:
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


# Aspetta che i mostri dati non abbiano tecniche in coda e non stiano scattando.
func _wait_free(members: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var free: bool = true
		for m: int in members:
			if squad._held[m] == 1:
				free = false
		if free:
			return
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

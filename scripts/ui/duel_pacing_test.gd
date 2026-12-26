extends Node
## Prova dei tempi del duello (docs/PIANO_REGIA_DUELLO.md, passo G2): il duello
## aspetta che la scena finisca, ma solo se la scena si dichiara occupata.
## Sistema vero coi dati veri, senza schermo: al posto della scena c'è un finto
## regista che si dichiara occupato quando glielo si chiede.
## Opzione dopo "--": --quit-at-end (codice 1 se qualcosa non va).

const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
## Con --boss=<nome> un altro boss.
var _boss: BossData = DuelGate.practice_boss if DuelGate.practice_boss != null else preload("res://data/bosses/rampasso.tres")
const ALL_OUT: AllOutConfig = preload("res://data/config/all_out.tres")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const STEP: float = 0.01
const LIMIT: float = 2.0

var _duel: DuelSystem
var _clock: float = 0.0
## [nome del segnale, quando], in ordine.
var _events: Array[Array] = []
## Per segnale: quanti secondi resta occupato il finto regista (-1 = per sempre).
var _busy_for: Dictionary = {}
var _free_at: float = INF
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_check_alone()
	_check_action()
	_check_preparation()
	_check_stuck()
	_check_ending()
	_check_restart()
	_check_hurry()
	print("I tempi del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _open(busy_for: Dictionary, boss_hp: float = 0.0, start: bool = true) -> void:
	if _duel != null:
		_duel.free()
	_clock = 0.0
	_events.clear()
	_busy_for = busy_for
	_free_at = INF
	_duel = DuelSystem.new()
	_duel.config = CONFIG
	_duel.chart = CHART
	_duel.boss = _boss.duplicate() as BossData
	if boss_hp > 0.0:
		_duel.boss.max_hp = boss_hp
	_duel.all_out = ALL_OUT
	add_child(_duel)
	_duel.set_process(false)
	for signal_name: String in ["action_confirmed", "action_resolved", "choices_offered", "turn_changed", "boss_target_changed", "boss_preparing", "boss_attack_started", "hit_incoming", "hit_resolved", "boss_attack_finished", "duel_ended", "pace_changed"]:
		if _duel.has_signal(signal_name):
			_duel.connect(signal_name, _on_event.bind(signal_name))
	if start:
		_duel.start(SQUAD)


func _on_event(...args: Array) -> void:
	var what: String = args.pop_back()
	_events.append([what, _clock, args])
	if _busy_for.has(what):
		var seconds: float = _busy_for[what]
		_free_at = INF if seconds < 0.0 else _clock + seconds
		_duel.on_scene_busy_changed(true, LIMIT)


func _step(seconds: float) -> void:
	for k: int in roundi(seconds / STEP):
		_clock += STEP
		if _clock >= _free_at - STEP * 0.5:
			_free_at = INF
			_duel.on_scene_busy_changed(false, 0.0)
		_duel.advance(STEP)


# Va avanti finché il segnale è partito tante volte (o per 60 secondi).
func _until(what: String, count: int = 1) -> void:
	for k: int in 6000:
		if _times(what).size() >= count:
			return
		_step(STEP)


func _times(what: String) -> Array[float]:
	var found: Array[float] = []
	for event: Array in _events:
		if event[0] == what:
			found.append(event[1])
	return found


# Tutta la squadra attacca, poi tocca al boss.
func _pass_turn() -> void:
	for i: int in SQUAD.fighters.size():
		_until("choices_offered", i + 1)
		_duel.on_action_chosen(0)
	_until("boss_attack_started")


func _near(a: float, b: float, room: float = 0.025) -> bool:
	return absf(a - b) <= room


# Nessuno ascolta: tutto come prima, nessuna attesa.
func _check_alone() -> void:
	_open({})
	_duel.on_action_chosen(0)
	_check("senza scena: conferma e colpo nella stessa pressione", _times("action_confirmed").size() == 1 and _times("action_resolved") == [0.0])
	_until("choices_offered", 2)
	_check("senza scena: il mostro dopo tocca dopo 0,8 s", _near(_clock, CONFIG.action_seconds), "%.2f" % _clock)
	_open({})
	_pass_turn()
	_check("senza scena: turno, bersaglio e attacco nello stesso istante", _times("boss_attack_started")[0] == _times("turn_changed")[1] and _times("boss_target_changed")[0] == _times("boss_attack_started")[0])
	# Una scena che chiede di aspettare, ma il duello è detto di non farlo.
	_open({"action_confirmed": 0.4}, 0.0, false)
	_duel.waits_for_scene = false
	_duel.start(SQUAD)
	_duel.on_action_chosen(0)
	_check("waits_for_scene spento: nessuna attesa", _times("action_resolved") == [0.0])


func _check_action() -> void:
	_open({"action_confirmed": 0.3, "action_resolved": 0.5})
	var focus: Array[float] = []
	_duel.focus_changed.connect(func(now: float, _most: float) -> void: focus.append(now))
	_duel.on_action_chosen(1)
	_check("il Focus si paga alla conferma", not focus.is_empty() and _times("action_resolved").is_empty(), str(focus))
	_duel.on_action_chosen(0)
	_duel.on_all_out_chosen()
	_duel.on_fighter_selected(1)
	_check("durante la carica le altre pressioni non contano", _times("action_confirmed").size() == 1 and _times("choices_offered").size() == 1)
	_until("action_resolved")
	_check("il colpo parte quando la carica è finita", _near(_clock, 0.3), "%.2f" % _clock)
	_until("choices_offered", 2)
	_check("poi tocca all'altro appena la scena è libera, anche prima di 0,8 s", _near(_clock, 0.8, 0.03) and _near(_times("choices_offered")[1] - _times("action_resolved")[0], 0.5), "%.2f" % (_times("choices_offered")[1] - _times("action_resolved")[0]))


func _check_preparation() -> void:
	_open({"turn_changed": 0.7, "boss_preparing": 0.6}, 0.0)
	# Il primo turn_changed (del giocatore) non deve bloccare la prima scelta.
	_check("la prima scelta c'è subito", _times("choices_offered") == [0.0])
	_pass_turn()
	var turn: float = _times("turn_changed")[1]
	var aimed: float = _times("boss_target_changed")[0]
	var started: float = _times("boss_attack_started")[0]
	_check("il passaggio al turno del boss si aspetta", _near(aimed - turn, 0.7), "%.2f" % (aimed - turn))
	_check("la preparazione sta fra il bersaglio e l'attacco", _near(started - aimed, 0.6), "%.2f" % (started - aimed))
	_duel.on_parry_pressed()
	_check("premere durante la preparazione non spreca il colpo", _times("hit_resolved").is_empty())
	_until("boss_attack_finished")
	var delays: PackedFloat32Array = (_events.filter(func(e: Array) -> bool: return e[0] == "boss_attack_started")[0][2][0] as BossAttackData).hit_delays
	var due: float = started
	var hits: Array[float] = _times("hit_resolved")
	_check("la fine dell'attacco arriva dopo tutti i colpi", hits.size() == delays.size() and _times("boss_attack_finished")[0] >= hits[-1], "%d colpi" % hits.size())
	for k: int in mini(delays.size(), hits.size()):
		due += delays[k]
		_check("il colpo %d arriva col ritmo dei dati" % (k + 1), _near(hits[k], due + CONFIG.late_grace_seconds), "%.2f, atteso %.2f" % [hits[k] - started, due + CONFIG.late_grace_seconds - started])


# Una scena che non finisce mai: dopo la durata massima più un secondo si va avanti.
func _check_stuck() -> void:
	_open({"action_confirmed": -1.0})
	_duel.on_action_chosen(0)
	_until("action_resolved")
	_check("scena bloccata: si va avanti dopo la durata massima più un secondo", _near(_clock, LIMIT + CONFIG.scene_grace_seconds), "%.2f" % _clock)


func _check_ending() -> void:
	_open({"action_resolved": 0.9}, 1.0)
	_duel.on_action_chosen(0)
	_step(0.5)
	_check("boss finito a scena occupata: il risultato aspetta", _times("duel_ended").is_empty() and _duel.is_over())
	_duel.on_action_chosen(0)
	_step(3.0)
	_check("il risultato arriva una volta sola, a scena libera", _times("duel_ended").size() == 1 and _near(_times("duel_ended")[0], 0.9), str(_times("duel_ended")))
	_check("e dopo non succede più niente", _times("choices_offered").size() == 1)
	_open({}, 1.0)
	_duel.on_action_chosen(0)
	_check("senza scena il risultato è immediato", _times("duel_ended") == [0.0])


func _check_restart() -> void:
	_open({"action_confirmed": -1.0})
	_duel.on_action_chosen(0)
	_step(0.2)
	_busy_for = {}
	_events.clear()
	_duel.start(SQUAD)
	_check("ricominciare a scena occupata: la scelta c'è subito", _times("choices_offered").size() == 1)
	_duel.on_action_chosen(0)
	_check("e la prima azione non eredita l'attesa", _times("action_resolved").size() == 1)
	_open({"action_resolved": 0.9}, 1.0)
	_duel.on_action_chosen(0)
	_duel.boss = _boss
	_events.clear()
	_busy_for = {}
	_duel.start(SQUAD)
	_step(2.0)
	_check("ricominciare col risultato in sospeso: non arriva più", _times("duel_ended").is_empty())


# Invio tenuto: tre volte più in fretta, ma mai coi colpi in arrivo.
func _check_hurry() -> void:
	_open({})
	_duel.on_hurry_changed(true)
	_step(CONFIG.hurry_hold_seconds - 0.05)
	_duel.on_action_chosen(0)
	_step(0.04)
	_check("Invio appena premuto: velocità normale", _times("pace_changed").is_empty())
	_open({})
	_duel.on_hurry_changed(true)
	_step(0.3)
	_check("Invio tenuto mentre si sceglie: velocità normale", _times("pace_changed").is_empty())
	_duel.on_action_chosen(0)
	_until("choices_offered", 2)
	_check("Invio tenuto: l'azione dura un terzo", _near(_clock - 0.3, CONFIG.action_seconds / CONFIG.hurry_speed), "%.2f" % (_clock - 0.3))
	_pass_turn_from(1)
	var started: float = _times("boss_attack_started")[0]
	var paces: Array = _events.filter(func(e: Array) -> bool: return e[0] == "pace_changed" and e[1] <= started).map(func(e: Array) -> float: return e[2][0])
	_check("all'attacco la velocità è tornata normale", not paces.is_empty() and paces[-1] == 1.0, str(paces))
	_until("boss_attack_finished")
	var delays: PackedFloat32Array = (_events.filter(func(e: Array) -> bool: return e[0] == "boss_attack_started")[0][2][0] as BossAttackData).hit_delays
	var total: float = CONFIG.late_grace_seconds
	for delay: float in delays:
		total += delay
	_check("i colpi del boss non accelerano", _near(_times("boss_attack_finished")[0] - started, total), "%.2f, atteso %.2f" % [_times("boss_attack_finished")[0] - started, total])
	_until("boss_attack_started", 2)
	_check("la pausa dopo sì", _near(_times("boss_attack_started")[1] - _times("boss_attack_finished")[0], CONFIG.attack_gap_seconds / CONFIG.hurry_speed), "%.2f" % (_times("boss_attack_started")[1] - _times("boss_attack_finished")[0]))
	_duel.on_hurry_changed(false)
	_until("boss_attack_finished", 2)
	_until("choices_offered", 4)
	_check("lasciato Invio: la pausa è intera", _near(_times("choices_offered")[3] - _times("boss_attack_finished")[1], CONFIG.attack_gap_seconds, 0.05), "%.2f" % (_times("choices_offered")[3] - _times("boss_attack_finished")[1]))


func _pass_turn_from(done: int) -> void:
	for i: int in range(done, SQUAD.fighters.size()):
		_until("choices_offered", i + 1)
		_duel.on_action_chosen(0)
	_until("boss_attack_started")


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])

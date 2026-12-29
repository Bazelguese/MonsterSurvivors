extends Node
## Prova del passaggio dalla partita al duello col boss (docs/PIANO_BOSS.md,
## passo D5): scenes/tests/test_duel_gate.tscn.
## Controlla da sola, senza la partita vera:
## 1. la "fotografia" della squadra che DuelGate compone dai segnali (mostri,
##    stadio, Potenza, mosse con i potenziamenti sul danno, vita, Focus,
##    carica dell'All-Out), anche dopo un patto che cambia un mostro;
## 2. la partita che a tempo scaduto chiede il boss invece di finire, solo se
##    è accesa la fine col boss; il tasto di debug che ci arriva subito;
## 3. DuelGate che, quando la partita chiede il boss, mette da parte la
##    fotografia e annuncia il duello.
## Nel pannello Output un "[ok]" o "[NO]" per controllo e la riga finale.
## Opzioni (dopo "--"): --quit-at-end si chiude da sola (codice 1 se qualcosa non va).

@onready var _gate: DuelGate = $DuelGate
@onready var _run_boss: RunSystem = $RunBoss
@onready var _run_plain: RunSystem = $RunPlain
@onready var _run_jump: RunSystem = $RunJump
@onready var _time: TimeSystem = $TimeSystem
@onready var _log: PlaytestLog = $PlaytestLog

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _medusa: MonsterData = load("res://data/monsters/medusa_ciclope.tres")
var _furetto: MonsterData = load("res://data/monsters/furetto_mascherato.tres")
var _tartaruga: MonsterData = load("res://data/monsters/tartaruga_cyborg.tres")
var _tasso: MonsterData = load("res://data/monsters/tasso_occhi.tres")
var _water_jet: TechniqueData = load("res://data/moves/water/water_jet.tres")
var _ripple: TechniqueData = load("res://data/moves/water/ripple.tres")
var _flare: TechniqueData = load("res://data/moves/fire/flare.tres")
var _railshot: TechniqueData = load("res://data/moves/metal/railshot.tres")
var _miasma: TechniqueData = load("res://data/moves/corruption/miasma.tres")


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	await _run_checks()
	if _failures.is_empty():
		print("Passaggio al duello: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Passaggio al duello: %d cose non vanno su %d controlli:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - ", failure)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("[ok] " if ok else "[NO] ", what)
	if not ok:
		_failures.append(what)


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _run_checks() -> void:
	# 1. La fotografia.
	var monsters: Array[MonsterData] = [_medusa, _furetto, _tartaruga]
	_gate.on_squad_chosen(monsters)
	var techniques: Array[TechniqueData] = [_water_jet, _ripple, _flare, _railshot]
	var owners: Array[MonsterData] = [_medusa, _medusa, _furetto, _tartaruga]
	_gate.on_techniques_changed(techniques, owners, PackedInt32Array([0, 0, 1, 2]))
	_gate.on_technique_upgrades_changed([{&"damage": 2}, {}, {&"area": 1}, {}])
	_gate.on_monster_stages_changed(PackedInt32Array([1, 0, 2]))
	_gate.on_power_multipliers_changed(PackedFloat32Array([1.02, 1.3, 1.68]))
	_gate.on_monster_values_changed(1, PackedFloat32Array([80, 70, 60, 50, 40, 30, 90, 50, 50, 110]))
	_gate.on_tamer_hp_changed(37, 120)
	_gate.on_focus_amount_changed(64.0, 100.0)
	_gate.on_all_out_charge_changed(80.0, 100.0, 1.0)
	var setup: DuelSetup = _gate.snapshot()
	_check(setup.fighters.size() == 3, "fotografia: tre mostri")
	_check(setup.fighters[0].monster == _medusa and setup.fighters[1].monster == _furetto and setup.fighters[2].monster == _tartaruga, "fotografia: i mostri della squadra, nell'ordine")
	_check(setup.fighters[0].stage == 2 and setup.fighters[1].stage == 1 and setup.fighters[2].stage == 3, "fotografia: lo stadio di ognuno (da 1 a 3)")
	_check(is_equal_approx(setup.fighters[0].power_multiplier, 1.02) and is_equal_approx(setup.fighters[2].power_multiplier, 1.68), "fotografia: la Potenza di ognuno")
	_check(setup.fighters[1].values.size() == MonsterData.Stat.size() and setup.fighters[1].values[MonsterData.Stat.AFFINITY] == 110.0 and setup.fighters[0].values.is_empty(), "fotografia: le dieci statistiche di chi le manda")
	_check(setup.fighters[0].moves == [_water_jet, _ripple] and setup.fighters[1].moves == [_flare] and setup.fighters[2].moves == [_railshot], "fotografia: le mosse di ognuno")
	_check(setup.fighters[0].move_damage_factors.size() == 2 and is_equal_approx(setup.fighters[0].move_damage_factors[0], 1.4) and is_equal_approx(setup.fighters[0].move_damage_factors[1], 1.0), "fotografia: due potenziamenti sul danno valgono +40%% (ha: %s)" % [setup.fighters[0].move_damage_factors])
	_check(is_equal_approx(setup.fighters[1].move_damage_factors[0], 1.0), "fotografia: un potenziamento sull'area non cambia il danno")
	_check(setup.tamer_hp == 37 and setup.tamer_max_hp == 120, "fotografia: la vita del domatore")
	_check(is_equal_approx(setup.focus, 64.0) and is_equal_approx(setup.all_out_charge, 80.0), "fotografia: Focus e carica dell'All-Out")
	# Vita dei mostri (V9): vita e difese di ognuno; chi è a terra entra a vita 0.
	var no_elements: Array[TypeData] = []
	_gate.on_monster_vitals_changed(0, 96.0, 0.24, 0.48, no_elements)
	_gate.on_monster_vitals_changed(1, 100.0, 0.2, 0.2, no_elements)
	_gate.on_monster_life_changed(0, 70.0, 96.0)
	_gate.on_monster_life_changed(1, 0.0, 100.0)
	_gate.on_monster_knocked_out(1)
	setup = _gate.snapshot()
	_check(is_equal_approx(setup.fighters[0].max_life, 96.0) and is_equal_approx(setup.fighters[0].life, 70.0) and is_equal_approx(setup.fighters[0].magic_cut, 0.48), "fotografia: vita e difese di ogni mostro (medusa 70 su 96)")
	_check(is_zero_approx(setup.fighters[1].life), "fotografia: un mostro a terra entra a vita 0 (il duello gliene darà un quarto)")
	_check(setup.fighters[2].life < 0.0, "fotografia: di chi non si sa la vita, vita piena")
	_gate.on_monster_revived(1, false)
	_gate.on_monster_life_changed(1, 50.0, 100.0)
	# La meccanica della linea: quanto è piena, da 0 a 1.
	_gate.on_line_meter_changed(1, 6.0, 10.0)
	setup = _gate.snapshot()
	_check(is_equal_approx(setup.fighters[1].line_share, 0.6) and setup.fighters[0].line_share < 0.0, "fotografia: l'ardore a 6 su 10 arriva al duello, chi non ha una meccanica comincia come dice la sua linea")
	# Un patto cambia il secondo mostro: mosse e Potenza nuove.
	_gate.on_monster_replaced(1, _tasso, 5, null)
	techniques = [_water_jet, _ripple, _miasma, _railshot]
	owners = [_medusa, _medusa, _tasso, _tartaruga]
	_gate.on_techniques_changed(techniques, owners, PackedInt32Array([0, 0, 1, 2]))
	_gate.on_technique_upgrades_changed([{&"damage": 2}, {}, {}, {}])
	setup = _gate.snapshot()
	_check(setup.fighters[1].monster == _tasso and setup.fighters[1].moves == [_miasma], "fotografia: dopo un patto c'è il mostro nuovo con le sue mosse")
	_check(setup.fighters[1].line_share < 0.0, "fotografia: dopo un patto la meccanica riparte da come comincia la sua linea")
	# Senza dati sulla Potenza o sullo stadio non si rompe: vale 1 e il primo stadio.
	var bare: DuelGate = DuelGate.new()
	bare.on_squad_chosen(monsters)
	var bare_setup: DuelSetup = bare.snapshot()
	# La classe porta il suo ordine nel duello.
	_check(bare_setup.tamer_class == null, "fotografia: senza classe scelta resta vuota (vale quella di riserva)")
	var hunter: ClassData = load("res://data/classes/cacciatore.tres") as ClassData
	_gate.on_class_chosen(hunter)
	_check(_gate.snapshot().tamer_class == hunter, "fotografia: la classe scelta arriva al duello")
	var links: String = FileAccess.get_file_as_string("res://scenes/main.tscn")
	_check(links.contains('signal="class_chosen" from="SquadSelect" to="DuelGate" method="on_class_chosen"'), "nel gioco la scelta della squadra dice la classe al passaggio")
	_check(bare_setup.fighters.size() == 3 and bare_setup.fighters[0].stage == 1 and is_equal_approx(bare_setup.fighters[0].power_multiplier, 1.0) and bare_setup.fighters[0].moves.is_empty(), "fotografia: senza altri dati, primo stadio, Potenza 1, nessuna mossa")
	bare.free()

	# 2. La partita che chiede il boss.
	var asked: Array[float] = []
	var ended: Array[bool] = []
	_run_boss.boss_requested.connect(func(elapsed: float) -> void: asked.append(elapsed))
	_run_boss.run_ended.connect(func(survived: bool, _elapsed: float) -> void: ended.append(survived))
	var plain_asked: Array[float] = []
	var plain_ended: Array[bool] = []
	_run_plain.boss_requested.connect(func(elapsed: float) -> void: plain_asked.append(elapsed))
	_run_plain.run_ended.connect(func(survived: bool, _elapsed: float) -> void: plain_ended.append(survived))
	await get_tree().create_timer(0.5).timeout
	_check(asked.is_empty() and plain_asked.is_empty() and ended.is_empty(), "partita: prima della fine nessuno chiede il boss")
	await get_tree().create_timer(1.0).timeout
	_check(asked.size() == 1 and ended.is_empty(), "partita con la fine col boss: a tempo scaduto chiede il boss, una volta, e non finisce (chiesto %d, finita %d)" % [asked.size(), ended.size()])
	_check(plain_asked.is_empty() and plain_ended == [true], "partita senza: a tempo scaduto finisce con la vittoria, come prima")
	_run_boss.on_tamer_died()
	_check(ended.is_empty(), "partita: dopo aver chiesto il boss, il domatore che cade non la fa finire")

	_run_boss.on_duel_skipped()
	_check(ended == [true], "partita: se il duello non c'è, finisce con la vittoria come prima")
	# Il tasto di debug: al boss subito, col tempo vero della partita.
	var jumped: Array[float] = []
	_run_jump.boss_requested.connect(func(elapsed: float) -> void: jumped.append(elapsed))
	await _press(&"debug_boss")
	_check(jumped.size() == 1 and jumped[0] < 10.0, "tasto di debug: chiede il boss subito, e dice il tempo vero (ha: %s)" % [jumped])
	await _press(&"debug_boss")
	_check(jumped.size() == 1, "tasto di debug premuto due volte: il boss è chiesto una volta")

	# Il registro: arrivare al boss non è ancora una vittoria.
	var report: String = _log.boss_report(125.0)
	_check(report.contains("ARRIVATO AL BOSS") and not report.contains("VITTORIA"), "registro: arrivato al boss, non ancora vittoria")

	# L'annuncio ferma il gioco e chiude il Focus, che non si riapre.
	_time.call("_set_focus_active", true)
	_check(_time.focus_active, "prova: il Focus è aperto")
	_time.on_duel_announced(2.0)
	_check(not _time.focus_active and is_zero_approx(_time.sim_speed), "annuncio del boss: il Focus si chiude e il gioco è fermo")
	await _press(&"focus")
	_check(not _time.focus_active, "durante l'annuncio il Focus non si riapre")

	# 3. Il passaggio. Senza scena del duello: niente annuncio, la partita finisce come prima.
	var announced: Array[float] = []
	var skipped: Array[bool] = []
	_gate.duel_announced.connect(func(seconds: float) -> void: announced.append(seconds))
	_gate.duel_skipped.connect(func() -> void: skipped.append(true))
	DuelGate.pending = null
	_gate.on_boss_requested(600.0)
	_check(announced.is_empty() and skipped.size() == 1 and DuelGate.pending == null, "passaggio senza scena del duello: nessun annuncio, nessuna fotografia, la partita finisce come prima")
	# Dentro un'altra scena (nessun proprietario): niente duello, niente fotografia lasciata in giro.
	var nested: DuelGate = DuelGate.new()
	nested.config = _gate.config
	nested.duel_scene = "res://scenes/boss_duel_run.tscn"
	add_child(nested)
	nested.on_squad_chosen(monsters)
	nested.duel_skipped.connect(func() -> void: skipped.append(true))
	DuelGate.pending = null
	nested.on_boss_requested(600.0)
	_check(skipped.size() == 2 and DuelGate.pending == null, "partita dentro un'altra scena: niente duello e nessuna fotografia lasciata")
	nested.free()
	# Con la scena del duello: annuncio, una volta sola. (Il nodo si toglie
	# subito, prima che apra davvero la scena.)
	var real: DuelGate = DuelGate.new()
	real.config = _gate.config
	real.duel_scene = "res://scenes/boss_duel_run.tscn"
	add_child(real)
	real.owner = self
	real.on_squad_chosen(monsters)
	real.duel_announced.connect(func(seconds: float) -> void: announced.append(seconds))
	real.duel_skipped.connect(func() -> void: skipped.append(true))
	real.on_boss_requested(600.0)
	real.on_boss_requested(600.0)
	_check(announced.size() == 1 and announced[0] > 0.0 and skipped.size() == 2, "passaggio con la scena del duello: annunciato, una volta sola")
	_check(DuelGate.pending != null and DuelGate.pending.fighters.size() == 3 and DuelGate.pending.fighters[0].monster == _medusa, "passaggio: la fotografia è messa da parte per la scena del duello")
	DuelGate.pending = null
	real.free()
	# Regia G5: fra la partita e il duello solo una dissolvenza breve verso il
	# nero; il nome del boss lo dice la sua entrata.
	var real_config: DuelConfig = load("res://data/config/duel.tres") as DuelConfig
	_check(real_config.entry_announce_seconds <= 0.7 and is_zero_approx(DuelAnnounce.veil_alpha(0.0)) and is_equal_approx(DuelAnnounce.veil_alpha(1.0), 1.0) and DuelAnnounce.veil_alpha(0.5) > 0.3, "passaggio: una dissolvenza breve, fino al nero pieno")
	# Rifiniture: il registro distingue un duello lasciato a metà.
	_check(PlaytestLog.duel_line(true, 5) == "DUELLO COL BOSS: vinto al giro 5" and PlaytestLog.duel_line(false, 2) == "DUELLO COL BOSS: perso al giro 2", "registro: le righe di vittoria e sconfitta sono quelle di prima")
	_check(PlaytestLog.duel_line(false, 3, false) == "DUELLO COL BOSS: lasciato al giro 3", "registro: un duello lasciato a metà ha la sua riga")

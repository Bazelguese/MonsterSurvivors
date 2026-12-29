extends "res://scripts/ui/duel_moth_test.gd"
## Prova del lombrico nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_worm.tscn. Gli anelli, Buried Bolt, Glass Quake, Bodyguard, le tre
## passive, e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const WORM: String = "lombrico"
const BOLT: String = "signatures/buried_bolt"
const QUAKE: String = "signatures/glass_quake"
const GUARDING: String = "body/bodyguard"
const PULSE: String = "lightning/static_pulse"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Anelli", _check_rings)
	_group("Buried Bolt", _check_bolt)
	_group("Glass Quake", _check_quake)
	_group("Bodyguard", _check_guarding)
	_group("Sente tremare", _check_tremors)
	_group("Mal comune", _check_shared)
	_group("Straordinari", _check_overtime)
	print("Il lombrico nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il lombrico con Buried Bolt (1), Glass Quake (2), Bodyguard (3) e Static Pulse (4); accanto il
# furetto con una mossa che spiazza (1) e la medusa. Senza incastri, classi, reazioni.
func _worm(effect: Effect = Effect.NONE, rings: int = 0, types: Array[TypeData] = []) -> void:
	var moves: Array = [BOLT, QUAKE, GUARDING, PULSE].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(WORM, effect, moves), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "spiazzato")]), _plain("medusa_ciclope", [load("res://data/moves/water/ripple.tres")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null, types)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, rings)


func _rings() -> int:
	return _duel._moves.lines.value(0)


func _promised(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _help_row(who: int, title: String) -> DuelInterventions.Row:
	return _duel._help.rows(who).filter(func(row: DuelInterventions.Row) -> bool: return row.title == title)[0]


func _until_free() -> void:
	for k: int in 6000:
		if _duel._state == State.CHOOSING:
			return
		_duel.advance(STEP)


func _check_rings() -> void:
	_worm()
	_same(_rings(), 0, "si comincia spenti")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	_duel.on_action_chosen(0)
	_until_free()
	_same(_rings(), 1, "se ne accende uno a ogni attacco del boss")


func _check_bolt() -> void:
	_worm()
	_check(not (_last_reasons(0)[1] as String).is_empty(), "senza anelli non si usa (%s)" % [_last_reasons(0)[1]])
	var hits: PackedInt32Array = []
	for rings: int in [1, 4]:
		_worm(Effect.NONE, rings)
		if rings == 4:
			_check(_note(0, 1).contains("4 colpi") and _note(0, 1).contains("spende 4 anelli"), "la carta: un colpo per anello (%s)" % _note(0, 1))
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _rings(), _boss_states().has(S.CHARGED)], [told, 0, true], "con %d anelli: quello che promette, li spende e lascia il boss carico" % rings)
	_same(hits[1], hits[0] * 4, "quattro anelli, quattro fulmini uguali")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	_same(_help_row(0, "Buried Bolt").usable, false, "non si usa in difesa")


# Perché ogni voce del mostro non si può usare.
func _last_reasons(who: int) -> Array:
	_duel.on_fighter_picked(who)
	_duel._offer()
	var out: Array = [""]
	for choice: int in range(1, 5):
		out.append(_duel._moves.wasted_reason(who, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1])))
	return out


func _check_quake() -> void:
	_worm(Effect.NONE, 5)
	_check(_note(0, 2).contains("preparata usa 5 anelli: +60%"), "non preparata dice cosa farebbe (%s)" % _note(0, 2))
	var hits: PackedInt32Array = []
	for rings: int in [0, 5]:
		_worm(Effect.NONE, rings)
		_use(1, 1)
		var told: int = _promised(0, 2)
		hits.append(_use(0, 2))
		_same([hits[-1], _rings(), _boss_states().has(S.UNBALANCED)], [told, rings, true], "con %d anelli: quello che promette, restano accesi, il boss è sbilanciato" % rings)
	_check(absf(hits[1] / float(hits[0]) - 1.6) < 0.05, "cinque anelli: +60%% (%s)" % [hits])
	_pass_round()
	_check((_duel._rest.get(Vector2i(0, 2), 0) as int) >= _duel._round, "al giro dopo riposa")
	# In difesa: un terzo in meno, e meno ancora per ogni anello.
	var takes: PackedFloat32Array = []
	for rings: int in [-1, 0, 4]:
		_worm(Effect.NONE, maxi(rings, 0))
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		if rings == 4:
			_check(_help_row(0, "Glass Quake").text.contains("anello"), "la carta in difesa (%s)" % _help_row(0, "Glass Quake").text)
		var life: float = _duel._life[1]
		var held: int = _rings()
		if rings < 0:
			_duel.on_action_chosen(0)
			_until_free()
		else:
			_step_in(2)
			_check(_rings() >= held, "gli anelli restano (%d)" % _rings())
		takes.append(life - _duel._life[1])
	_check(absf(takes[1] / takes[0] - 0.67) < 0.03 and absf(takes[2] / takes[0] - 0.47) < 0.04, "in difesa: −33%%, e −5%% per anello (%s)" % [takes])


func _check_guarding() -> void:
	_worm()
	_check(_note(0, 3).contains("lo prende lui: −40%"), "la carta (%s)" % _note(0, 3))
	_use(0, 3)
	_check("; ".join(_duel._moves.waiting()).contains("davanti al domatore"), "si legge che è davanti al domatore")
	_check(not (_last_reasons(0)[3] as String).is_empty(), "e finché c'è non si rifà")
	_same(_duel._moves.stands_before(true), 0, "se il boss puntasse il domatore, colpirebbe lui")
	# Il boss punta il domatore: il colpo lo prende il lombrico, più piccolo.
	var takes: PackedFloat32Array = []
	for on: bool in [false, true]:
		_worm()
		if on:
			_use(0, 3)
		else:
			_use(0, 0)
		_duel.config.tamer_target_every = 1 if on else 0
		if not on:
			_duel._dealt_by[0] = 9999.0
		_one_attack(null, 1, 60)
		_wait_help(0, 1)
		_same(_duel._target, 0, "il bersaglio è il lombrico")
		var life: float = _duel._life[0]
		var tamer: int = _duel._tamer_hp
		var told: DuelInterventions.Outcome = _duel._help.predict(DuelInterventions.Plan.new())
		_duel.on_action_chosen(0)
		_until_free()
		takes.append(life - _duel._life[0])
		_same([roundi(takes[-1]), tamer - _duel._tamer_hp], [told.losses.get(1, 0), 0], "e perde quello che dice la carta, il domatore niente")
	_check(absf(takes[1] / takes[0] - 0.6) < 0.03, "il 40%% in meno (%s)" % [takes])
	_check(not "; ".join(_duel._moves.waiting()).contains("davanti al domatore"), "una volta sola")
	# In difesa prende il colpo al posto di un compagno.
	_worm()
	_one_attack(null, 2, 60)
	_wait_help(0, 3)
	var before: Array = [_duel._life[0], _duel._life[2]]
	_step_in(3)
	_check(_duel._life[2] == before[1] and _duel._life[0] < before[0], "in difesa prende lui il colpo diretto alla medusa (%s)" % [[before, _duel._life]])


func _check_tremors() -> void:
	for on: bool in [false, true]:
		_worm(Effect.FEELS_TREMORS if on else Effect.NONE)
		_duel._add_stagger()
		_same([_rings(), _worked(Effect.FEELS_TREMORS)], [int(on), int(on)], "una tacca di Squilibrio, un anello" if on else "senza la passiva no")
		while not _duel._down:
			_duel._add_stagger()
		_same(_rings(), 5 if on else 0, "e quando il boss cade si accendono tutti" if on else "nemmeno se cade")


func _check_shared() -> void:
	for on: bool in [false, true]:
		_worm(Effect.SHARED_PAIN if on else Effect.NONE)
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var size: int = _duel.hit_size(2, 1.0)
		_duel._life[1] = size * 0.8
		var own: float = _duel._life[0]
		var told: DuelInterventions.Outcome = _duel._help.predict(DuelInterventions.Plan.new())
		_duel.on_action_chosen(0)
		_until_free()
		_same(_duel.is_fighter_down(1), not on, "con la passiva il furetto resta in piedi" if on else "senza la passiva va a terra")
		_same([told.falls.has(2), told.losses.get(1, 0)], [not on, roundi(own - _duel._life[0])], "e la carta lo aveva detto")
		if on:
			_check(absf(own - _duel._life[0] - size * 0.5) <= 1.0, "metà del colpo l'ha presa lui (%.0f di %d)" % [own - _duel._life[0], size])
			_same(_duel._passives.sharer_of(1, 9999.0), -1, "non basta se il colpo lo stende lo stesso")


func _check_overtime() -> void:
	for on: bool in [false, true]:
		_worm(Effect.OVERTIME if on else Effect.NONE)
		_one_attack(null, 1, 30)
		_wait_help(0, 3)
		_duel.on_action_chosen(3)
		_same(_duel._help.can(0), on, "può intervenire una seconda volta" if on else "senza la passiva una volta sola")
		if on:
			_duel._help.commit(_duel._help.plan_of(0, 3))
			_same(_duel._help.can(0), false, "ma non una terza")
			_until_free()
			_check(_duel._passives.is_worn_out(0) and not _duel._can_act(0) and _duel._can_act(1), "al giro dopo non agisce, gli altri sì")
			_same((_last("who_can_act_changed") as Array)[0][0], DuelSystem.TIRED, "e la schermata dice che riposa")
			_pass_round()
			_check(_duel._can_act(0), "poi torna")

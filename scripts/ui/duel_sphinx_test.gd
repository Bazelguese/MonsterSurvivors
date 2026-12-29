extends "res://scripts/ui/duel_moth_test.gd"
## Prova della sfinge nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_sphinx.tscn. Gli enigmi e i sigilli, Gatekeeper e Khamsin, le tre
## passive, e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const SPHINX: String = "sfinge"
const GATE: String = "signatures/gatekeeper"
const WIND: String = "signatures/khamsin"
const TREMOR: String = "earth/tremor"
const RIDDLES: RiddleConfig = preload("res://data/config/riddles.tres")
const Riddle := RiddleData.Kind


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Enigmi", _check_asking)
	_group("Risposte", _check_answers)
	_group("Gatekeeper", _check_gate)
	_group("Khamsin", _check_wind)
	_group("In difesa", _check_shielding)
	_group("Domanda doppia", _check_twice)
	_group("Braccio destro", _check_right_hand)
	_group("Curioso", _check_curious)
	_group("Cambio e KO", _check_leaving)
	print("La sfinge nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# La sfinge con Gatekeeper (1), Khamsin (2) e Tremor (3); accanto il lemure con una mossa che
# chiude sul boss distratto (1) e il furetto con un colpo d'acqua (1).
func _sphinx(effect: Effect = Effect.NONE, seals: int = 0, whole: bool = false, outside: Array = []) -> void:
	var moves: Array = [GATE, WIND, TREMOR].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(SPHINX, effect, moves), _plain(LEMURE, [_role(DuelMoveData.Role.CLOSE, "distratto")]), _plain(FURETTO, [_strike(_water)])], "stratega", outside, func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		if not whole:
			config.interlocks = null)
	if not whole:
		_duel.chart = _duel.chart.duplicate() as TypeChart
		_duel.chart.reactions = []
	_duel._moves.lines.gain(0, seals)


func _seals() -> int:
	return _duel._moves.lines.value(0)


func _asked() -> Array[RiddleAsk]:
	return _duel._riddles.asked(0)


# Fa fare alla sfinge proprio questa domanda.
func _put_ask(kind: Riddle, element: TypeData = null, seals: int = 1) -> RiddleAsk:
	var riddle: RiddleData = RIDDLES.list.filter(func(one: RiddleData) -> bool: return one.kind == kind)[0]
	var ask: RiddleAsk = RiddleAsk.new(riddle, seals, element)
	_duel._riddles._asks[0] = [ask]
	_duel._riddles._tell(0)
	return ask


func _hush() -> void:
	_duel._riddles.drop(0)


func _check_asking() -> void:
	_sphinx(Effect.NONE, 0, true)
	_check(_asked().size() == 1 and (_last("riddles_changed") as Array)[1].size() == 1, "all'inizio del duello fa una domanda (%s)" % [_asked().map(func(ask: RiddleAsk) -> String: return ask.text())])
	var kinds: Dictionary = {}
	var twice: bool = false
	var before: RiddleData = null
	for k: int in 80:
		_duel._riddles.begin_round()
		var now: RiddleData = _asked()[0].data
		twice = twice or now == before
		before = now
		kinds[now.kind] = true
	_check(not twice, "mai la stessa due volte di fila")
	_check([Riddle.REACTION, Riddle.ELEMENT, Riddle.HARMLESS, Riddle.COMBO, Riddle.REST].all(func(kind: Riddle) -> bool: return kinds.has(kind)), "chiede tutto quello che sanno fare (%s)" % [kinds.keys()])
	_check(not [Riddle.FALLS, Riddle.CROWD, Riddle.UNTOUCHED].any(func(kind: Riddle) -> bool: return kinds.has(kind)), "e niente di quello che si fa solo nell'orda")
	_play([_with(SPHINX, Effect.NONE, [load("res://data/moves/%s.tres" % GATE)])], "stratega", [], func(config: DuelConfig) -> void: config.interlocks = null)
	kinds = {}
	for k: int in 40:
		_duel._riddles.begin_round()
		for ask: RiddleAsk in _asked():
			kinds[ask.data.kind] = true
	_check(not [Riddle.COMBO, Riddle.REST, Riddle.INTERLOCK].any(func(kind: Riddle) -> bool: return kinds.has(kind)), "da sola non chiede cose che vogliono un compagno (%s)" % [kinds.keys()])
	_sphinx()
	_put_ask(Riddle.HARMLESS)
	_pass_round()
	_same([_seals(), _asked().size()], [0, 1], "se non si risponde non si perde niente, e ne arriva un'altra")


func _check_answers() -> void:
	_sphinx()
	_put_ask(Riddle.ELEMENT, _water)
	_check(_said(2, 1).contains("risponde a Erosfinge: +1") and not _said(0, 3).contains("risponde a"), "la carta giusta lo dice, le altre no (%s)" % _said(2, 1))
	_use(0, 3)
	_same(_seals(), 0, "un altro elemento non basta")
	_use(2, 1)
	_same([_seals(), _asked().size(), _count("riddle_solved")], [1, 0, 1], "quello giusto dà un sigillo")
	_sphinx()
	_put_ask(Riddle.HARMLESS)
	_check(_said(0, 1).contains("risponde a Erosfinge"), "senza danno: Gatekeeper risponde")
	_use(0, 1)
	_same(_seals(), 1, "e il sigillo arriva dopo che ha speso gli altri")
	_sphinx()
	_put_ask(Riddle.COMBO)
	_check(not _said(1, 1).contains("risponde a"), "prepara e chiudi: chi chiude da solo non basta")
	_use(0, 1)
	_same(_seals(), 0, "preparare non basta")
	_check(_said(1, 1).contains("risponde a Erosfinge"), "col boss distratto la carta di chi chiude lo dice (%s)" % _said(1, 1))
	_use(1, 1)
	_same(_seals(), 1, "un altro chiude: risolto")
	_sphinx()
	_put_ask(Riddle.REST)
	_use(1, 0)
	_same(_seals(), 0, "uno fermo: si vede a fine turno")
	_pass()
	_same(_seals(), 1, "due sono rimasti fermi: risolto")
	_sphinx()
	_put_ask(Riddle.REST)
	for who: int in 3:
		_use(who, 0)
	if _turn() == DuelSystem.Side.PLAYER:
		_pass()
	_same(_seals(), 0, "se hanno agito tutti no")
	_sphinx()
	_put_ask(Riddle.STAGGER)
	_check(_said(0, 2).contains("risponde a Erosfinge"), "spingere il boss: Khamsin lo dice (%s)" % _said(0, 2))
	_use(0, 2)
	_same(_seals(), 1, "e lo fa")
	_sphinx(Effect.NONE, 0, true)
	_put_ask(Riddle.REACTION)
	_use(0, 3)
	_same(_seals(), 0, "la prima mossa lascia il segno")
	_check(_said(2, 1).contains("risponde a Erosfinge"), "la seconda farebbe reazione, e lo dice (%s)" % _said(2, 1))
	_use(2, 1)
	_same(_seals(), 1, "la reazione risponde")
	_sphinx(Effect.NONE, 0, true)
	_hush()
	_boss_states().apply(S.SLOW, 2, false, 0, 0.0, 1.0)
	_put_ask(Riddle.INTERLOCK)
	var locks: Array = []
	for state: S in [S.SLOW, S.BURN, S.CONFUSED, S.CORRUPTED, S.CHARGED]:
		_boss_states().apply(state, 2, false, 0, 0.0, 1.0)
	for choice: int in [1, 2, 3]:
		if _said(0, choice).contains("risponde a Erosfinge"):
			locks.append(choice)
	_check(not locks.is_empty(), "con gli stati addosso una carta promette l'incastro (%s, %s)" % [locks, _note(0, 3)])
	_use(0, locks[-1])
	_same(_seals(), 1, "e facendola risponde")


func _check_gate() -> void:
	var lost: Array[float] = []
	for turns: int in [-1, 0, 2]:
		_sphinx(Effect.NONE, maxi(turns, 0))
		_hush()
		if turns >= 0:
			_check(_note(0, 1).contains("turni: %d" % (1 + turns)), "la carta dice quanto dura (%s)" % _note(0, 1))
			_use(0, 1)
			_same([_seals(), _duel._moves.has_prepared(0)], [0, true], "spende i sigilli, e prepara")
		lost.append_array(_tamer_loses(4))
	_check(absf(lost[4] / lost[0] - 0.5) < 0.03, "il domatore prende metà (%s)" % [lost])
	_check(is_equal_approx(lost[5], lost[1]), "senza sigilli dura un turno")
	_check(absf(lost[10] / lost[2] - 0.5) < 0.03 and is_equal_approx(lost[11], lost[3]), "con due, tre turni")
	_sphinx()
	_hush()
	_use(0, 1)
	_one_attack(null, 1, 40)
	var life: float = _duel._life[1]
	_wait_help(0, 2)
	_step_in(0)
	var guarded: float = life - _duel._life[1]
	_sphinx()
	_one_attack(null, 1, 40)
	life = _duel._life[1]
	_wait_help(0, 2)
	_step_in(0)
	_check(is_equal_approx(guarded, life - _duel._life[1]), "ai mostri non serve")


# Quanta vita perde il domatore in tanti turni del boss, con un colpo solo su di lui.
func _tamer_loses(turns: int) -> Array[float]:
	var out: Array[float] = []
	_one_attack(null, 1, 10)
	for k: int in turns:
		_hush()
		var before: int = _duel._tamer_hp
		_to_attack()
		_duel._target = -1
		var share: float = _duel._moves.guard_share(-1)
		out.append(share)
		_duel._tamer_hp = before
		_pass_round()
	return out


func _check_wind() -> void:
	for seals: int in [0, 3]:
		_sphinx(Effect.NONE, seals)
		_hush()
		_check(_note(0, 2).contains("attacchi: %d" % (1 + seals)), "la carta dice quanto resta confuso (%s)" % _note(0, 2))
		var stagger: int = _duel._stagger
		var lost: int = _use(0, 2)
		_same([lost, _boss_states().has(S.CONFUSED), _duel._stagger - stagger, _seals()], [0, true, 1, 0], "niente danno: confuso, un passo verso la caduta, sigilli spesi")
		_check(_duel._moves.has_prepared(0), "e lo lascia spiazzato per gli altri")
	_pass_round()
	_check(_duel.is_tired(0) or _duel.is_resting(0, 2), "al giro dopo Khamsin riposa")


func _check_shielding() -> void:
	var taken: Array[float] = []
	for seals: int in [-1, 0, 2]:
		_sphinx(Effect.NONE, maxi(seals, 0))
		_one_attack(null, 1, 40)
		# Un enigma sorteggiato potrebbe risolversi da solo, e dare un sigillo in più.
		_hush()
		_wait_help(0, 2)
		_hush()
		var life: float = _duel._life[1]
		var rows: Array[DuelInterventions.Row] = _duel._help.rows(0)
		_same(rows.filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Khamsin")[0].usable, false, "Khamsin non si usa in difesa")
		var now: int = _seals()
		_step_in(1 if seals >= 0 else 0)
		taken.append(life - _duel._life[1])
		if seals >= 0:
			_same(_seals(), maxi(now - 1, 0), "con %d sigilli ne spende %d" % [seals, mini(now, 1)])
	_check(absf(taken[1] / taken[0] - 0.6) < 0.05 and absf(taken[2] / taken[0] - 0.2) < 0.05, "la pietra toglie il 40%%, con un sigillo l'80%% (%s)" % [taken])


func _check_twice() -> void:
	_sphinx(Effect.TWO_ANSWERS, 0, true)
	var asks: Array[RiddleAsk] = _asked()
	_same([asks.size(), asks.map(func(ask: RiddleAsk) -> bool: return ask.data.is_hard), asks.map(func(ask: RiddleAsk) -> int: return ask.seals)], [2, [false, true], [1, 2]], "due domande: la facile vale uno, la difficile due")
	_duel._riddles._solve(0, asks[1])
	_same([_seals(), _asked().size()], [2, 0], "risolta la difficile, l'altra sparisce")


func _check_right_hand() -> void:
	for on: bool in [false, true]:
		_sphinx(Effect.RIGHT_HAND if on else Effect.NONE)
		_hush()
		var boss: int = _duel._boss_hp
		var worked: int = _worked(Effect.RIGHT_HAND)
		_hit_tamer()
		_check((_duel._boss_hp < boss) == on and (_worked(Effect.RIGHT_HAND) > worked) == on, "colpito il domatore, %s" % ("la scheggia torna al boss (%d)" % (boss - _duel._boss_hp) if on else "senza la passiva non succede niente"))


# Un turno del boss che colpisce il domatore, senza che nessuno intervenga.
func _hit_tamer() -> void:
	_one_attack(null, 1, 10)
	for k: int in 12:
		_to_attack()
		if _duel._target == -1:
			break
		_pass_round()
	_pass_round()


func _check_curious() -> void:
	for on: bool in [false, true]:
		_sphinx(Effect.CURIOUS if on else Effect.NONE, 0, true)
		_hush()
		_use(0, 3)
		var left: int = _duel._actions_left
		_use(2, 1)
		_same([_count("reaction_triggered"), left - _duel._actions_left], [1, 0 if on else 1], "una reazione mai vista ridà l'azione" if on else "senza la passiva costa un'azione")


func _check_leaving() -> void:
	_sphinx(Effect.NONE, 0, false, [_plain(TALPA, [_strike(_water)])])
	_put_ask(Riddle.HARMLESS)
	_duel._bench.swap(0, 0)
	_check(_asked().is_empty() and (_last("riddles_changed") as Array)[1].is_empty(), "se esce, la domanda se ne va con lei")
	_sphinx()
	_put_ask(Riddle.HARMLESS)
	_duel._life[0] = 0.0
	_duel._fall_if_empty(0)
	_check(_asked().is_empty(), "e anche se va a terra")

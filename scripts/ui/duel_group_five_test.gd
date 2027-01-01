extends "res://scripts/ui/duel_group_four_test.gd"
## Prova del quinto gruppo nel duello: elefante d'argilla, pesce palla, upupa e formica corazzata
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il quinto gruppo"), e Pinpoint:
## scenes/tests/test_duel_group_five.tscn. Le tacche, le firme, le dodici passive, e che la carta
## prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const WATER: TypeData = preload("res://data/types/water.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const METAL: TypeData = preload("res://data/types/metal.tres")
const AIR: TypeData = preload("res://data/types/air.tres")
const CLAY: String = "signatures/clay_cast"
const LANE: String = "signatures/memory_lane"
const PUFF: String = "signatures/puff_up"
const HOT: String = "signatures/hot_air"
const REKINDLE: String = "signatures/rekindle"
const BLOOM: String = "signatures/full_bloom"
const LEAD: String = "signatures/follow_the_leader"
const CRUNCH: String = "signatures/crunch_time"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Impronte", _check_prints)
	_group("Clay Cast", _check_clay)
	_group("Memory Lane", _check_lane)
	_group("Non dimentica", _check_remembers)
	_group("Terracotta", _check_baked)
	_group("Due manate", _check_two)
	_group("Paura", _check_fear)
	_group("Puff Up", _check_puff)
	_group("Hot Air", _check_hot_air)
	_group("Permaloso", _check_touchy)
	_group("Boccone", _check_mouthful)
	_group("Scoppiare", _check_burst)
	_group("Cenere", _check_ash)
	_group("Rekindle", _check_rekindle)
	_group("Full Bloom", _check_bloom)
	_group("Negli occhi", _check_cinders)
	_group("Sangue caldo", _check_warm)
	_group("Tutto fa cenere", _check_all_ash)
	_group("Odore", _check_scent)
	_group("Follow the Leader", _check_leader_ant)
	_group("Crunch Time", _check_crunch)
	_group("Breccia", _check_breach)
	_group("Nessuno resta", _check_home)
	_group("Uno di noi", _check_one_of_us)
	_group("Pinpoint", _check_pinpoint)
	print("Il quinto gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


## Le tacche del mostro in prova.
func _put(notches: int) -> void:
	_duel._lines.spend(0)
	_duel._lines.gain(0, notches)


func _bolt(type: TypeData, damage: float = 10.0) -> TechniqueData:
	return _strike(type, func(data: DuelMoveData) -> void: data.damage = damage)


# Il boss attacca chi si vuole (0 = domatore) e nessuno interviene.
func _boss_hits(target: int, type: TypeData = null, damage: int = 10) -> void:
	_one_attack(type, 1, damage)
	_wait_help(0, target)
	_duel.on_action_chosen(0)
	_until_free()


# --- L'elefante d'argilla ---

func _check_prints() -> void:
	_four("elefante", [CLAY], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_same(_held(), 0, "si comincia senza impronte")
	_use(1, 1)
	_same(_held(), 1, "una per la mossa di un compagno")
	_use(2, 0)
	_same(_held(), 1, "l'attacco base non ne lascia")
	_use(0, 1)
	_same(_held(), 1, "e nemmeno le sue mosse")
	_four("elefante", [CLAY], Effect.NONE, 3)
	_one_attack()
	_wait_help(0, 0)
	_duel.on_action_chosen(1)
	_until_free()
	_same(_held(), 1, "difendendo ne prende una")


func _check_clay() -> void:
	for case: Array in [[null, S.UNBALANCED, "sbilanciato"], [FIRE, S.BURN, "bruciatura"], [WATER, S.SLOW, "rallentato"], [AIR, S.CONFUSED, "confuso"]]:
		_four("elefante", [CLAY], Effect.NONE, 3, [_bolt(case[0] if case[0] != null else FIRE)])
		if case[0] != null:
			_use(1, 1)
			_duel._states.consume(case[1])
		_check(_note_of(0, 1).contains("lascia %s" % case[2]), "la carta dice cosa lascia (%s)" % _note_of(0, 1))
		var stagger: float = _duel._stagger
		_use(0, 1)
		_same([_boss_states().has(case[1]), _duel._stagger > stagger], [true, true], "dopo %s lascia %s e lo spinge" % ["una mossa di %s" % case[0].display_name if case[0] != null else "nessuna mossa", case[2]])


func _note_of(who: int, choice: int) -> String:
	return _duel._moves.forecast(who, choice, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1])).note


func _check_lane() -> void:
	for prepared: bool in [false, true]:
		_four("elefante", [LANE], Effect.NONE, 3, [_opener("logorato")])
		_put(4)
		if prepared:
			_use(1, 1)
			_put(4)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(LANE))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _held(), _boss_states().has(S.SLOW)], [told, 4 if prepared else 1, 0 if prepared else 4, true], "preparata: un getto per impronta" if prepared else "da sola: un getto solo, e le impronte restano")


func _check_remembers() -> void:
	for on: bool in [false, true]:
		_four("elefante", [CLAY], Effect.REMEMBERS if on else Effect.NONE)
		_boss_hits(1, METAL)
		_same(_held(), 1 if on else 0, "colpito dal boss %s" % ("prende un'impronta" if on else "senza la passiva niente"))
		if on:
			_check(_note_of(0, 1).contains("armatura rotta"), "dell'elemento del colpo (%s)" % _note_of(0, 1))
			_use(0, 1)
			_check(_boss_states().has(S.ARMOR_BROKEN), "e Clay Cast gliela ributta addosso")


func _check_baked() -> void:
	var lost: Array[float] = []
	for on: bool in [false, true]:
		_four("elefante", [CLAY], Effect.BAKED if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
		_use(1, 1)
		_use(2, 1)
		_same(_held(), 0 if on else 2, "cotto non prende impronte" if on else "da crudo sì")
		var life: float = _duel._life[0]
		_boss_hits(1, METAL, 60)
		lost.append(life - _duel._life[0])
		_check(not _duel._passives.is_baked(0), "la crosta si è rotta")
	_check(absf(lost[1] / lost[0] - 0.5) < 0.03, "il colpo su di lui fa metà (%s)" % [lost])


func _check_two() -> void:
	_four("elefante", [CLAY], Effect.TWO_HANDFULS, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_use(1, 1)
	_use(2, 1)
	_duel._states.consume(S.BURN)
	_duel._states.consume(S.SLOW)
	_check(_note_of(0, 1).contains("rallentato e bruciatura") and _said(0, 1).contains("due tacche"), "la carta lo dice (%s, %s)" % [_note_of(0, 1), _said(0, 1)])
	_use(0, 1)
	_same([_boss_states().has(S.BURN), _boss_states().has(S.SLOW), _held()], [true, true, 0], "lascia tutti e due gli stati, e perde due tacche")


# --- Il pesce palla ---

func _check_fear() -> void:
	_four("pescepalla", [PUFF, HOT])
	_same(_held(), 0, "si comincia tranquilli")
	_boss_hits(0)
	_same(_held(), 1, "una tacca se il boss ferisce qualcuno")
	_boss_hits(1)
	_same(_held(), 2, "anche se è lui")
	_one_attack()
	_wait_help(0, 0)
	_duel.on_action_chosen(1)
	_until_free()
	_same(_held(), 5, "difendendo due, più quella del colpo")


func _check_puff() -> void:
	_four("pescepalla", [PUFF])
	var stagger: float = _duel._stagger
	_use(0, 1)
	_same([_held(), _boss_states().has(S.SLOW), _duel._stagger > stagger], [5, true, true], "si gonfia al massimo, rallenta il boss e lo spinge")


func _check_hot_air() -> void:
	for prepared: bool in [false, true]:
		_four("pescepalla", [HOT], Effect.NONE, 3, [_opener("spiazzato")])
		_put(4)
		if prepared:
			_use(1, 1)
		var burn: int = _duel._states.count(S.BURN)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(HOT))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _held()], [told, 4 if prepared else 1, 0 if prepared else 4], "preparato: un rimbalzo per tacca" if prepared else "da solo: uno, e la paura resta")
		_check(_duel._states.count(S.BURN) - burn >= (2 if prepared else 1), "la bruciatura cresce a ogni colpo (%s)" % [[burn, _duel._states.count(S.BURN)]])


func _check_touchy() -> void:
	for on: bool in [false, true]:
		_four("pescepalla", ["water/bubble_guard", PUFF], Effect.TOUCHY if on else Effect.NONE)
		_use_on(0, 1, 0)
		_one_attack(null, 1, 10)
		_wait_help(1, 0)
		_duel.on_action_chosen(0)
		_until_free()
		_same(_boss_states().has(S.SLOW), on, "il boss colpisce il suo scudo %s" % ("e rallenta" if on else "e basta"))
	_four("pescepalla", ["water/bubble_guard"], Effect.TOUCHY)
	_boss_hits(0)
	_check(not _boss_states().has(S.SLOW), "senza protezioni sue non succede niente")


func _check_mouthful() -> void:
	for case: Array in [[2, false], [4, true]]:
		_four("pescepalla", [PUFF], Effect.INDIGESTIBLE)
		_put(case[0])
		_boss_hits(1)
		_same([_held() == 0, _duel._states.is_waiting(DuelStates.STUNNED)], [case[1], case[1]], "con %d tacche %s" % [case[0], "il boss perderà un attacco, e lui le tacche" if case[1] else "niente"])
	var skipped: int = _count("boss_attack_skipped")
	_pass_round()
	_same(_count("boss_attack_skipped") - skipped, 1, "al turno dopo l'attacco non arriva")
	_put(5)
	_boss_hits(1)
	_check(not _duel._states.is_waiting(DuelStates.STUNNED) and _held() > 0, "ma non due turni di fila")


func _count(title: String) -> int:
	return (_events.get(title, []) as Array).size()


func _check_burst() -> void:
	for case: Array in [[4, false], [5, true]]:
		_four("pescepalla", [PUFF], Effect.BURSTING)
		_put(case[0])
		var before: int = _duel._boss_hp
		_boss_hits(0)
		_same([_duel._boss_hp < before, _duel._states.has(S.BURN)], [case[1], case[1]], "con %d tacche e un altro colpo del boss %s" % [case[0], "parte da solo" if case[1] else "si gonfia e basta"])
		_same(_held(), 0 if case[1] else 5, "tacche")


# --- L'upupa ---

func _check_ash() -> void:
	_four("upupa", [REKINDLE], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_same(_held(), 0, "si comincia senza cenere")
	_use(1, 1)
	_same(_held(), 1, "una per ogni mossa di Fuoco della squadra")
	_use(2, 1)
	_same(_held(), 1, "le altre no")
	_duel._states.apply(S.BURN, 3)
	_pass_round()
	_same(_held(), 2, "e una a ogni giro se il boss brucia")


func _check_rekindle() -> void:
	for prepared: bool in [false, true]:
		_four("upupa", [REKINDLE], Effect.NONE, 3, [_opener("logorato")])
		_put(3)
		if prepared:
			_use(1, 1)
			_put(3)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(REKINDLE))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _boss_states().has(S.BURN), _held()], [told, 3 if prepared else 1, true, 1 if prepared else 4], "preparato: una fiammata per tacca (e la sua mossa ne rimette una)" if prepared else "da solo: una fiammata")


func _check_bloom() -> void:
	_four("upupa", [BLOOM])
	_duel._life[1] = 100.0
	_check(_wasted(0, 1).contains("serve"), "senza cenere non serve (%s)" % _wasted(0, 1))
	_put(4)
	_check(_note_of(0, 1).contains("cura"), "la carta dice quanto cura (%s)" % _note_of(0, 1))
	var before: int = _duel._boss_hp
	_use_on(0, 1, 2)
	_check(absf(_duel._life[1] - 100.0 - _duel._max_life[1] * 0.2 * _duel._stats.effect_power(0, 1, false)) < 12.0, "ogni tacca cura il 5%% (%s)" % [_duel._life[1]])
	_same([_held(), _boss_states().has(S.WEAKENED), _duel._boss_hp], [0, true, before], "la spende tutta, e il boss resta indebolito senza danno")


func _wasted(who: int, choice: int) -> String:
	return _duel._moves.wasted_reason(who, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1]))


func _check_cinders() -> void:
	for case: Array in [[2, false], [3, true]]:
		_four("upupa", [REKINDLE], Effect.ASH_IN_EYES)
		_put(case[0])
		_one_attack(null, 2, 10)
		_to_attack()
		_same([_duel.hits_itself(0), _held()], [case[1], 2], "con %d tacche a fine giro il boss %s" % [case[0], "è confuso, e ne va via una" if case[1] else "sta benissimo"])


func _check_warm() -> void:
	for full: bool in [false, true]:
		_four("upupa", [REKINDLE], Effect.WARM_BLOOD)
		_duel._charge = _duel._charge_max() if full else 0.0
		_same([_duel._choice_cost(_duel._setup.fighters[0], 1) == 0.0, _said(0, 1).contains("gratis")], [full, full], "All-Out %s" % ("carico: la sua mossa è gratis" if full else "scarico: si paga"))
		if full:
			var focus: float = _duel._focus
			_use(0, 1)
			_check(_duel._focus >= focus, "e il Focus non cala (%s)" % [[focus, _duel._focus]])


func _check_all_ash() -> void:
	for on: bool in [false, true]:
		_four("upupa", [REKINDLE], Effect.ALL_ASH if on else Effect.NONE)
		_duel._states.apply(S.BURN, 3)
		_duel._states.apply(S.SLOW, 3)
		_duel._states.apply(S.WEAKENED, 3)
		_pass_round()
		_same(_held(), 3 if on else 1, "a inizio giro una per ogni stato diverso" if on else "senza la passiva solo per la bruciatura")


# --- La formica corazzata ---

func _check_scent() -> void:
	_four("formica", [LEAD, CRUNCH], Effect.NONE, 3, [_bolt(FIRE)])
	_same(_held(), 0, "si comincia senza odore")
	_use(1, 1)
	_same(_held(), 1, "una tacca per il compagno che ferisce il boss")
	_use(2, 0)
	_same(_held(), 2, "anche con l'attacco base")
	_four("formica", [LEAD, CRUNCH])
	_use(0, 0)
	_same(_held(), 0, "i suoi colpi no")


func _check_leader_ant() -> void:
	var dealt: Array[int] = []
	for on: bool in [false, true]:
		_four("formica", [LEAD], Effect.NONE, 3, [_bolt(FIRE, 20.0)])
		if on:
			_use(0, 1)
		var told: int = _promised(1, 1)
		dealt.append(_use(1, 1))
		_same([dealt[-1], _held()], [told, 2 if on else 1], "l'odore vale %s" % ("il doppio" if on else "uno"))
	_check(absf(float(dealt[1]) / dealt[0] - 1.0 - 0.25 * _duel._stats.effect_power(0, 1, false)) < 0.03, "e i compagni fanno un quarto in più (%s)" % [dealt])
	_pass_round()
	_same(_duel._moves.rally_leader(), -1, "solo in quel giro")


func _check_crunch() -> void:
	var dealt: Array[int] = []
	for notches: int in [0, 4]:
		_four("formica", [CRUNCH], Effect.NONE, 3, [_opener("spiazzato")])
		_use(1, 1)
		_put(notches)
		var told: int = _promised(0, 1)
		dealt.append(_use(0, 1))
		_same([dealt[-1], _held()], [told, 0], "con %d tacche fa quello che promette e le spende" % notches)
	_check(absf(float(dealt[1]) / dealt[0] - 2.0) < 0.03, "ogni tacca un quarto in più (%s)" % [dealt])


func _check_breach() -> void:
	var dealt: Array[int] = []
	for on: bool in [false, true]:
		# Un boss di Terra: la Natura della formica lo trova debole, il Metallo no.
		_four("formica", [LEAD], Effect.BREACH if on else Effect.NONE, 3, [_bolt(METAL, 20.0)], [_bolt(METAL, 20.0)], true, [EARTH_TYPE])
		_use(0, 0)
		var told: int = _promised(1, 1)
		dealt.append(_use(1, 1))
		_same(dealt[-1], told, "la carta promette quello che succede")
		dealt.append(_use(2, 1))
	_check(absf(float(dealt[2]) / dealt[0] - _duel.chart.weakness_multiplier) < 0.03, "la mossa dopo vale come su una debolezza (%s)" % [dealt])
	_same(dealt[3], dealt[1], "una volta sola")


func _check_home() -> void:
	_four("formica", [LEAD], Effect.NO_ONE_LEFT)
	_duel._life[2] = 0.0
	_duel._fall_if_empty(2)
	_check(_duel.is_fighter_down(2), "la medusa è a terra")
	_use(1, 0)
	_one_attack(null, 1, 1)
	_to_attack()
	_check(not _duel.is_fighter_down(2), "è rimasta ferma: la riporta su")
	_check(absf(_duel._life[2] / _duel._max_life[2] - 0.25 * 1.0) < 0.15, "con un quarto della vita (%s)" % [_duel._life[2] / _duel._max_life[2]])
	_four("formica", [LEAD], Effect.NO_ONE_LEFT)
	_duel._life[2] = 0.0
	_duel._fall_if_empty(2)
	_use(0, 0)
	_one_attack(null, 1, 1)
	_to_attack()
	_check(_duel.is_fighter_down(2), "se ha agito no")


func _check_one_of_us() -> void:
	for case: Array in [[4, false], [5, true]]:
		_four("formica", [CRUNCH], Effect.ONE_OF_US)
		_put(case[0])
		_one_attack(null, 3, 10)
		var before: int = _duel._boss_hp
		_to_attack()
		_same([_duel.hits_itself(0), _duel.hits_itself(1), _held()], [case[1], case[1], 0 if case[1] else 4], "con %d tacche %s" % [case[0], "il primo attacco se lo dà da solo" if case[1] else "attacca voi"])
		_duel.on_action_chosen(0)
		_until_free()
		_same(_duel._boss_hp < before, case[1], "e si fa male" if case[1] else "e non si fa niente")


# --- Pinpoint ---

func _check_pinpoint() -> void:
	# L'Acqua resiste al Fuoco: il becco dell'upupa buca.
	_four("upupa", ["body/pinpoint", REKINDLE], Effect.NONE, 1, [], [], true, [WATER])
	var plain: int = _promised(0, 1)
	_four("upupa", ["body/pinpoint", REKINDLE], Effect.NONE, 1, [], [], true, [EARTH_TYPE])
	_same(_use(0, 1), plain, "chi resiste prende il danno intero")


const EARTH_TYPE: TypeData = preload("res://data/types/earth.tres")

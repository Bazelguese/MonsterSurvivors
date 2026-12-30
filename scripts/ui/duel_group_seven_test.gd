extends "res://scripts/ui/duel_group_six_test.gd"
## Prova del settimo gruppo nel duello: ghepardo, rana che medita, gipeto e bruco di ferro
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il settimo gruppo"): scenes/tests/test_duel_group_seven.tscn.
## Le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const HUNT: String = "signatures/hot_pursuit"
const FLARE: String = "signatures/burnout"
const BREATH: String = "signatures/deep_breath"
const STORM: String = "signatures/eye_of_the_storm"
const BONE: String = "signatures/bone_to_pick"
const BARE: String = "signatures/bare_bones"
const WRAP: String = "signatures/all_wrapped_up"
const EDGE: String = "signatures/cutting_edge"
const SWAP: DuelOrderData = preload("res://data/duel_orders/swap.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Fiato", _check_breath)
	_group("Hot Pursuit", _check_hunt)
	_group("Burnout", _check_burnout)
	_group("Sgambetto", _check_trip)
	_group("Testimone", _check_handover)
	_group("Pranzo", _check_lunch)
	_group("Calma", _check_calm)
	_group("Deep Breath", _check_deep)
	_group("Ciclone", _check_storm)
	_group("Ninna nanna", _check_lullaby)
	_group("Acqua cheta", _check_still)
	_group("Lascia correre", _check_let_pass)
	_group("Trofei", _check_trophies)
	_group("Bone to Pick", _check_bone)
	_group("Bare Bones", _check_bare)
	_group("Panchinaro", _check_substitute)
	_group("Ultimo", _check_last)
	_group("Souvenir", _check_souvenir)
	_group("Fili", _check_threads)
	_group("Cutting Edge", _check_edge)
	_group("Inciampo", _check_stumble)
	_group("Doppio filo", _check_double)
	_group("Esce diverso", _check_different)
	print("Il settimo gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _tells(who: int, choice: int) -> int:
	return _duel._moves.forecast(who, choice, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1])).hits


# Con la riserva: fuori c'è la talpa, che ha queste mosse.
func _with_bench(title: String, moves: Array, effect: Effect, outside: Array = [], ferret: Array = []) -> void:
	_play([_with(title, effect, moves.map(_file)), _plain(FURETTO, ferret), _plain("medusa_ciclope")], "stratega", [_plain("talpa_geode", outside)], func(config: DuelConfig) -> void:
		config.class_rules = false
		config.interlocks = null)


func _change(slot: int) -> void:
	_duel._entrant = 0
	_duel._orders.give(SWAP, slot + 1)


# --- Il ghepardo ---

func _check_breath() -> void:
	_four("ghepardo", [HUNT, FLARE])
	_same(_held(), 5, "comincia col fiato pieno")
	_put(1)
	_boss_hits(0)
	_same(_held(), 1, "se nel giro prima ha corso non ne riprende")
	_boss_hits(0)
	_same(_held(), 3, "se no ne riprende due")
	_boss_hits(0)
	_boss_hits(0)
	_same(_held(), 5, "al più cinque")


func _check_hunt() -> void:
	for notches: int in [4, 0]:
		_four("ghepardo", [HUNT])
		_put(notches)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [maxi(notches, 1), told, 0], "un morso per tacca, e le spende" if notches > 0 else "senza fiato almeno un morso")
		_check(_boss_states().has(S.BURN) and _open_to("logorato"), "resta a bruciare e logorato")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("ghepardo", [HUNT])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.67) < 0.04, "in difesa un terzo di danno in meno (%s)" % [lost])
	_same(_held(), 4, "e costa una tacca")
	_four("ghepardo", [HUNT])
	_put(0)
	_one_attack()
	_wait_help(0, 0)
	_check(not _duel._help.rows(0)[1].usable, "senza fiato non può")


func _check_burnout() -> void:
	var damages: Array[int] = []
	for case: Array in [[true, 1], [true, 5], [false, 1]]:
		_four("ghepardo", [FLARE], Effect.NONE, 3, [_opener("distratto")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		var done: int = _use(0, 1)
		damages.append(done)
		_same([hits, done, _held(), _boss_states().has(S.CHARGED)], [5 - case[1] if case[0] and case[1] < 5 else 1, told, mini(case[1] + 4, 5), true], "preparata %s, fiato %d: una scossa per tacca che manca, e poi ne riprende 4" % case)
	_check(damages[0] > damages[1] * 3, "sfinito fa molto più male (%s)" % [damages])


func _check_trip() -> void:
	for case: Array in [[true, 3], [true, 0], [false, 3]]:
		_four("ghepardo", [FLARE], Effect.TRIP_UP if case[0] else Effect.NONE)
		_put(case[1])
		_knock_down()
		_duel._rise()
		var works: bool = case[0] and case[1] > 0
		_same([_duel._stagger, _held()], [int(works), case[1] - int(works)], "rialzandosi il boss %s" % ("inciampa: una tacca, che costa una di fiato" if works else "riparte da zero (passiva %s, fiato %d)" % case))


func _check_handover() -> void:
	for case: Array in [[true, 5], [true, 2], [false, 5]]:
		_with_bench("ghepardo", [HUNT], Effect.HANDOVER if case[0] else Effect.NONE)
		_put(case[1])
		_duel._moves.set_cheer(0, 0.3)
		_duel.give_shield(1)
		_duel._fighter_shield[0] = 1
		_duel._help.give_soak(1, 0.2)
		var soak: float = _duel._help.soak[1]
		var actions: int = _duel._actions_left
		_same(_duel._bench.rows(SWAP)[0].asks.contains("non costa un'azione"), case[0] and case[1] >= 3, "e si legge quando si sceglie")
		_change(0)
		_same([_duel._moves.cheers[0] > 0.0, _duel._fighter_shield[0] == 1, _duel._help.soak[1] == soak and soak > 0.0], [case[0], case[0], case[0]], "chi entra %s potenziamenti e scudo" % ("tiene" if case[0] else "non ha"))
		_same(actions - _duel._actions_left, 0 if case[0] and case[1] >= 3 else 1, "con %d tacche il cambio %s" % [case[1], "è gratis" if case[0] and case[1] >= 3 else "costa un'azione"])


func _check_lunch() -> void:
	for on: bool in [true, false]:
		_four("ghepardo", [HUNT, FLARE], Effect.STOLEN_LUNCH if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(FIRE)])
		var full: float = _duel._choice_cost(_duel._setup.fighters[1], 1)
		_use(0, 1)
		_check(_said(1, 1).contains("gratis") == on, "la carta del compagno %s" % ("lo dice" if on else "tace"))
		var focus: float = _duel._focus
		_use(1, 1)
		_check((absf(_duel._focus - focus) < 0.01) == on and full > 0.0, "dopo Hot Pursuit la sua mossa %s" % ("non costa niente" if on else "costa"))
		if on:
			focus = _duel._focus
			_use(2, 1)
			_check(_duel._focus < focus - 0.5, "quella dopo sì")


# --- La rana ---

func _check_calm() -> void:
	_four("rana", [BREATH, STORM])
	_same(_held(), 2, "comincia con due")
	_boss_hits(2)
	_same(_held(), 4, "due in più se il domatore non è ferito")
	_boss_hits(2)
	_same(_held(), 5, "al più cinque")
	_boss_hits(0)
	_same(_held(), 2, "ferito il domatore si dimezza")
	_four("rana", [STORM])
	_duel.give_shield(0)
	_boss_hits(0)
	_same(_held(), 4, "un colpo fermato dallo scudo non conta")


func _check_deep() -> void:
	for notches: int in [3, 5]:
		var heavy: Callable = func(data: DuelMoveData) -> void: data.weight = DuelMoveData.Weight.HEAVY
		_four("rana", [BREATH], Effect.NONE, 3, [_strike(FIRE, heavy)], [_strike(FIRE, heavy)])
		_use(1, 1)
		_use(2, 1)
		_same([_duel.is_tired(1), _duel.is_tired(2)], [true, true], "due compagni riposano")
		_put(notches)
		_duel._add_focus(100.0)
		_use(0, 1)
		_same([int(_duel.is_tired(1)) + int(_duel.is_tired(2)), _held()], [1 if notches < 5 else 0, notches], "con %d tacche ne sveglia %s, e la calma resta" % [notches, "uno" if notches < 5 else "tutti"])
	_four("rana", [BREATH])
	_duel._rest[Vector2i(1, 1)] = _duel._round + 1
	_use(0, 1)
	_check(_open_to("distratto"), "e lascia il boss distratto")


func _check_storm() -> void:
	for prepared: bool in [true, false]:
		_four("rana", [STORM], Effect.NONE, 3, [_opener("spiazzato")])
		if prepared:
			_use(1, 1)
		_put(4)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held(), _boss_states().has(S.SLOW)], [4 if prepared else 1, told, 4, true], "una folata per tacca, e la calma resta" if prepared else "da sola una folata")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("rana", [STORM])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.5) < 0.04, "in difesa metà (%s)" % [lost])
	_four("rana", [STORM])
	_put(4)
	_guards(1, 0, 40)
	_check(_duel._tamer_hp < _duel._tamer_max_hp and _held() == 4, "difendendo il domatore la calma non si dimezza (%d)" % _held())


func _check_lullaby() -> void:
	for case: Array in [[true, true, 5], [true, false, 5], [true, true, 4], [false, true, 5]]:
		_four("rana", [STORM], Effect.LULLABY if case[0] else Effect.NONE)
		_put(case[2])
		if case[1]:
			_boss_states().apply(S.SLOW)
		var works: bool = case[0] and case[1] and case[2] == 5
		_one_attack()
		var before: int = _skips()
		_pass_round()
		_same(_skips() - before, int(works), "passiva %s, boss lento %s, calma %d: %s" % (case + ["si appisola" if works else "attacca"]))
		if works:
			_same(_held(), 4, "gli costa tre, e poi due tornano")


func _check_still() -> void:
	for case: Array in [[true, 5], [true, 4], [false, 5]]:
		_play([_with("rana", Effect.STILL_WATER if case[0] else Effect.NONE, [_file(BREATH)]), _plain(FURETTO, [_bolt(WATER), _bolt(BOLT), _bolt(BOLT)]), _plain("medusa_ciclope", [_bolt(BOLT)])], "stratega", [], func(config: DuelConfig) -> void:
			config.interlocks = null
			config.class_rules = false)
		_put(case[1])
		_use(1, 1)
		_check(_duel._mark == WATER, "il segno d'Acqua c'è")
		_use(2, 1)
		var works: bool = case[0] and case[1] == 5
		_same(_duel._mark == WATER, works, "dopo la reazione %s (passiva %s, calma %d)" % (["il segno resta" if works else "il segno non c'è più"] + case))


func _check_let_pass() -> void:
	for case: Array in [[true, 5], [true, 4], [false, 5]]:
		_four("rana", [STORM], Effect.LET_IT_PASS if case[0] else Effect.NONE)
		_put(case[1])
		var works: bool = case[0] and case[1] == 5
		_one_attack(null, 2, 20)
		_wait_help(0, 0)
		var seen: DuelInterventions.Outcome = _duel._help.rows(0)[0].outcome
		var before: int = _duel._tamer_hp
		_duel.on_action_chosen(0)
		_until_free()
		var lost: int = before - _duel._tamer_hp
		_same(lost, int(seen.losses.get(0, 0)), "la carta promette quello che succede (%d)" % lost)
		_check((_worked(Effect.LET_IT_PASS) == 1) == works and lost > 0, "il primo colpo %s, il secondo passa" % ("non fa niente" if works else "ferisce"))


# --- Il gipeto ---

func _check_trophies() -> void:
	_four("gipeto", [BONE, BARE])
	_same(_held(), 3, "nel duello di prova comincia con tre")
	_knock_down()
	_same(_held(), 4, "un osso in più quando il boss va a terra")
	var fighter: DuelFighter = _with("gipeto", Effect.NONE, [_file(BONE)])
	fighter.line_share = 0.4
	_play([fighter, _plain(FURETTO), _plain("medusa_ciclope")])
	_same(_held(), 2, "dalla partita arrivano quelli presi")


func _check_bone() -> void:
	for prepared: bool in [true, false]:
		_four("gipeto", [BONE], Effect.NONE, 3, [_opener("logorato")])
		if prepared:
			_use(1, 1)
		_put(5)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held(), _boss_states().has(S.CORRUPTED)], [5 if prepared else 1, told, 5, true], "un colpo per trofeo, e restano" if prepared else "da solo un colpo")


func _check_bare() -> void:
	_four("gipeto", [BARE])
	_put(2)
	_duel._life[1] = 300.0
	_use_on(0, 1, 3)
	_same([_duel._moves.guard_share(2) < 0.6, _duel._moves.guard_share(-1) < 0.6, _duel._moves.guard_share(1), _duel._moves.guard_share(0)], [true, true, 1.0, 1.0], "due ossa: a chi scegli e al domatore")
	_same([_held(), _open_to("distratto")], [2, true], "i trofei restano, e il boss è distratto")
	_check(_waiting().contains("Bare Bones"), "si legge nei foglietti (%s)" % _waiting())
	var lost: Array[float] = []
	for on: bool in [false, true]:
		_four("gipeto", [BARE])
		if on:
			_use_on(0, 1, 2)
		lost.append(_taken(0))
		if on:
			_same(_duel._moves.guard_share(1), 1.0, "poi l'osso torna da lui")
	_check(lost[1] / lost[0] > 0.3 and lost[1] / lost[0] < 0.56, "il prossimo attacco fa metà (%s)" % [lost])
	_four("gipeto", [BARE])
	_put(5)
	_use_on(0, 1, 0)
	_same(range(-1, 3).filter(func(i: int) -> bool: return _duel._moves.guard_share(i) < 1.0).size(), 4, "cinque ossa: tutti ne hanno una")
	_duel._special_now = true
	_same(_duel._moves.guard_share(-1), 1.0, "l'attacco speciale non lo ferma")
	_duel._special_now = false
	lost.clear()
	for choice: int in [0, 1]:
		_four("gipeto", [BARE])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.45) < 0.04, "in difesa più di metà in meno (%s)" % [lost])
	_same(_held(), 3, "e l'osso torna")
	_four("gipeto", [BARE])
	_put(0)
	_check(_duel._moves.wasted_reason(0, _duel._moves.version_of(_file(BARE))) != "", "senza trofei non si può")


func _check_substitute() -> void:
	for on: bool in [true, false]:
		var outside: DuelFighter = _with("gipeto", Effect.SUBSTITUTE if on else Effect.NONE, [_file(BONE)])
		_play([_plain(FURETTO), _plain("medusa_ciclope", [_file(WRAP)])], "cacciatore", [outside])
		_duel._life[0] = 5.0
		_one_attack(null, 1, 60)
		_wait_help(1, 1)
		_duel.on_action_chosen(0)
		_until_free()
		_same([_duel._setup.fighters[0].monster.resource_path.get_file(), _duel.is_fighter_down(0)], ["gipeto.tres" if on else "furetto_mascherato.tres", not on], "un compagno cade: %s" % ("entra lui" if on else "senza la passiva il posto resta vuoto"))
		if on:
			_same(_duel._actions_left, _duel._actions_total, "senza spendere un'azione")
	var saver: DuelFighter = _with("gipeto", Effect.SUBSTITUTE, [_file(BONE)])
	_play([_plain(FURETTO, [_file(WRAP)])], "cacciatore", [saver])
	_duel._life[0] = 5.0
	_one_attack(null, 1, 60)
	_wait_help(0, 1)
	_duel.on_action_chosen(0)
	_until_free()
	_check(not _duel.is_over() and not _duel.is_fighter_down(0), "anche se era l'unico in campo: non è finita")
	_duel._life[0] = 5.0
	_one_attack(null, 1, 60)
	_wait_help(0, 1)
	_duel.on_action_chosen(0)
	_until_free()
	_check(_duel.is_over(), "una volta per duello")


func _check_last() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("gipeto", [BONE], Effect.LAST_AT_TABLE if case[0] else Effect.NONE, 3, [_opener("spiazzato")], [_bolt(FIRE)])
		_use(1, 1)
		if case[1]:
			_use(2, 1)
		_same(_tells(0, 1), 3 if case[0] and case[1] else 1, "passiva %s, ultimo %s" % case)


func _check_souvenir() -> void:
	var hurt: Array[int] = []
	for on: bool in [false, true]:
		var fighter: DuelFighter = _with("gipeto", Effect.SOUVENIR if on else Effect.NONE, [_file(BONE)])
		_play([fighter, _plain(FURETTO), _plain("medusa_ciclope")], "stratega", [], func(config: DuelConfig) -> void: config.interlocks = null, [WATER] as Array[TypeData])
		var weak: Array = _duel.chart.elements().filter(func(element: TypeData) -> bool: return _duel._matchup(element) > 0)
		fighter.trophies = [weak[0]] as Array[TypeData]
		_duel._quartet.dress(0)
		_same(_said(0, 1).contains("osso di %s" % weak[0].display_name), on, "la carta %s" % ("dice quale osso" if on else "tace"))
		hurt.append(_use(0, 1))
		_check(_boss_states().has(S.CORRUPTED), "e lo corrompe lo stesso")
	_check(hurt[1] > hurt[0], "usa l'osso a cui il boss è debole (%s)" % [hurt])


# --- Il bruco ---

func _check_threads() -> void:
	_four("bruco", [WRAP, EDGE])
	_same(_held(), 0, "comincia senza fili")
	_use(0, 1)
	_same([_held(), _boss_states().has(S.WEAKENED), _open_to("spiazzato")], [2, true, true], "All Wrapped Up: due fili, indebolito, spiazzato")
	_guards(1)
	_same(_held(), 3, "difendendo uno")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("bruco", [WRAP])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.5) < 0.04, "e metà danno in meno (%s)" % [lost])


func _check_edge() -> void:
	for prepared: bool in [true, false]:
		_four("bruco", [EDGE], Effect.NONE, 3, [_opener("logorato")])
		if prepared:
			_use(1, 1)
		_put(4)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		var done: int = _use(0, 1)
		_same([hits, done, _boss_states().has(S.ARMOR_BROKEN)], [4 if prepared else 1, told, true], "una farfalla per filo" if prepared else "da sola una")
		var before: float = _duel._boss_hp
		_boss_hits(0)
		_check((before - _duel._boss_hp > 1.0) == prepared, "e al giro dopo %s (%d)" % ["tornano" if prepared else "niente", before - _duel._boss_hp])


func _check_stumble() -> void:
	for case: Array in [[true, 2], [true, 1], [false, 2]]:
		_four("bruco", [WRAP], Effect.STUMBLE if case[0] else Effect.NONE)
		_put(case[1])
		var stagger: float = _duel._stagger
		_boss_hits(0)
		_same(_duel._stagger - stagger, float(int(case[0] and case[1] >= 2)), "passiva %s, %d fili: il boss attacca" % case)


func _check_double() -> void:
	var left: Array[int] = []
	for on: bool in [false, true]:
		_four("bruco", [WRAP], Effect.DOUBLE_THREAD if on else Effect.NONE, 3, [_strike(preload("res://data/types/corruption.tres"), func(data: DuelMoveData) -> void: data.leaves_state = true)])
		_put(2)
		_use(1, 1)
		left.append(_boss_states().until.get(S.CORRUPTED, 0))
		_same(_held(), 1 if on else 2, "lo stato di un compagno %s" % ("consuma un filo" if on else "senza la passiva no"))
	_same(left[1], left[0] + 1, "e dura un giro in più")


func _check_different() -> void:
	for on: bool in [true, false]:
		_with_bench("bruco", [WRAP], Effect.CAME_OUT_DIFFERENT if on else Effect.NONE, [_bolt(FIRE), _bolt(FIRE)])
		_change(1)
		var element: TypeData = _duel._setup.fighters[1].moves[0].type
		_check(_said(1, 1).contains("esce diverso") == on, "la carta di chi entra %s" % ("lo dice" if on else "tace"))
		var told: int = _promised(1, 1)
		_same([_use(1, 1), _boss_states().has(S.ARMOR_BROKEN)], [told, on], "la prima mossa %s (%s)" % ["rompe l'armatura" if on else "è come le altre", element.display_name])
		_check(not _duel._quartet.is_fresh(1), "una volta sola")

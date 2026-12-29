extends "res://scripts/ui/duel_interlocks_test.gd"
## Prova della falena nel duello (docs/nuovo_sistema/primo-gruppo.md e firme.md):
## scenes/tests/test_duel_moth.tscn. Le tacche di presagio, Doomlight e Harbinger, le tre
## passive, e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const MOTH: String = "falena"
const BURN: int = TypeData.ElementState.BURN
const LIGHT: String = "signatures/doomlight"
const HERALD: String = "signatures/harbinger"
const EVIL: String = "body/evil_eye"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Tacche", _check_notches)
	_group("Doomlight", _check_light)
	_group("Debole", _check_weak)
	_group("Harbinger", _check_herald)
	_group("In difesa", _check_help)
	_group("Contagioso", _check_contagious)
	_group("Lesto", _check_quick)
	_group("Passaparola", _check_word)
	_group("Due elementi", _check_both)
	_group("Da sola", _check_lonely)
	print("La falena nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# La falena con Evil Eye (1), Doomlight (2) e Harbinger (3); accanto il lemure, con una mossa
# che lascia il boss distratto (1), e il furetto con un colpo (1). Senza incastri né classi.
func _moth(effect: Effect = Effect.NONE, types: Array[TypeData] = [], reactions: bool = false, preparations: bool = true) -> void:
	var moves: Array = [EVIL, LIGHT, HERALD].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(MOTH, effect, moves), _plain(LEMURE, [_role(DuelMoveData.Role.PREPARE, "distratto")]), _plain(FURETTO, [_strike(_water)])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = preparations
		config.class_rules = false
		config.interlocks = null, types)
	if not reactions:
		_duel.chart = _duel.chart.duplicate() as TypeChart
		_duel.chart.reactions = []


func _omens() -> int:
	return _duel._moves.lines.value(0)


func _burns() -> int:
	return _boss_states().count(S.BURN)


func _use(who: int, choice: int) -> int:
	var before: int = _duel._boss_hp
	_act(who, choice)
	return before - _duel._boss_hp


func _check_notches() -> void:
	_moth()
	_same(_omens(), 0, "si comincia da zero")
	_use(0, 0)
	_same(_omens(), 1, "l'attacco base: un presagio")
	_pass_round()
	_use(0, 1)
	_same(_omens(), 2, "Evil Eye: un altro")
	_pass_round()
	_use(0, 3)
	_same(_omens(), 5, "Harbinger: tre, e al massimo cinque")


func _check_light() -> void:
	_moth()
	_check(_note(0, 2).contains("nessun presagio"), "senza presagi la carta lo dice (%s)" % _note(0, 2))
	_duel._moves.lines.gain(0, 4)
	_check(_note(0, 2).contains("bruciatura: 1 strat"), "senza preparazione promette uno strato (%s)" % _note(0, 2))
	var lost: int = _use(0, 2)
	_same([lost, _burns(), _omens()], [0, 1, 4], "e uno ne accende: le tacche restano, e non fa danno")
	var plain: float = _boss_states()._powers[BURN]
	_moth()
	_duel._moves.lines.gain(0, 4)
	_use(1, 1)
	_check(_note(0, 2).contains("bruciatura: 4 strati"), "col boss distratto promette tutti (%s)" % _note(0, 2))
	_use(0, 2)
	_same([_burns(), _omens()], [4, 0], "quattro presagi, quattro strati, e le tacche sono spese")
	_check(_duel._mark == load("res://data/types/fire.tres"), "resta il segno del Fuoco")
	var strong: float = _boss_states()._powers[BURN]
	_check(strong > plain * 1.5, "e ogni strato brucia di più, quanto vale una chiusura (x%.2f)" % (strong / plain))


func _check_weak() -> void:
	for weak: bool in [false, true]:
		var types: Array[TypeData] = [load("res://data/types/%s.tres" % ("nature" if weak else "water"))]
		_moth(Effect.NONE, types)
		_duel._moves.lines.gain(0, 2)
		_use(1, 1)
		var before: float = _duel._stagger
		_use(0, 2)
		_check((_duel._stagger > before) == weak, "contro chi è debole al Fuoco fa salire lo Squilibrio" if weak else "contro gli altri no")


func _check_herald() -> void:
	_moth()
	var lost: int = _use(0, 3)
	_same([lost, _omens(), _boss_states().has(S.CORRUPTED)], [0, 3, true], "niente danno, tre presagi, boss corrotto")
	_check(_duel._mark == load("res://data/types/corruption.tres"), "resta il segno della Corruzione")
	_duel.on_fighter_picked(2)
	_check(_duel._moves.is_opened(2, (load("res://data/duel_moves/signatures/doomlight.tres") as DuelMoveData)), "e il boss è distratto per i compagni")
	_check(not _duel._moves.is_opened(0, (load("res://data/duel_moves/signatures/doomlight.tres") as DuelMoveData)), "ma non per lei: chi prepara non chiude")
	_use(2, 0)
	_pass_round()
	_check(_duel.is_tired(0), "al giro dopo si riposa")


func _check_help() -> void:
	var taken: Array = []
	for helped: bool in [false, true]:
		_moth()
		_one_attack(null, 1, 40)
		_wait_help(0, 3)
		var life: float = _duel._life[2]
		var omens: int = _omens()
		var rows: Array[DuelInterventions.Row] = _duel._help.rows(0)
		var choice: int = 0
		for k: int in rows.size():
			if rows[k].title == "Harbinger":
				choice = k
		_check(choice > 0, "Harbinger si usa anche in difesa")
		_step_in(choice if helped else 0)
		taken.append(life - _duel._life[2])
		if helped:
			_same(_omens() - omens, 1, "fissa le ali: un presagio in più")
	_check(absf(taken[1] / taken[0] - 0.55) < 0.02, "e il colpo fa il 45%% in meno (%.1f su %.1f)" % [taken[1], taken[0]])


func _check_contagious() -> void:
	_moth(Effect.OMEN_PASSES)
	_duel._moves.lines.gain(0, 3)
	_use(1, 1)
	_check(_note(0, 2).contains("resta un presagio") or _said(0, 2).contains("resta un presagio"), "la carta lo dice prima (%s)" % _said(0, 2))
	_use(0, 2)
	_same([_burns(), _omens()], [3, 1], "Presagio contagioso: dopo Doomlight ne resta uno")


func _check_quick() -> void:
	_moth(Effect.QUICK)
	var had: int = _duel._actions_left if "_actions_left" in _duel else -1
	_check(_said(0, 3).contains("non costa un'azione"), "la carta lo dice prima (%s)" % _said(0, 3))
	_use(0, 3)
	var now: int = (_last("actions_changed") as Array)[0]
	_same(now, 3, "Lesto: la prima mossa senza danno non costa un'azione (%d)" % had)
	_moth()
	_use(0, 3)
	_same((_last("actions_changed") as Array)[0], 2, "senza la passiva sì")
	_moth(Effect.QUICK)
	_use(0, 0)
	_same((_last("actions_changed") as Array)[0], 2, "e un attacco costa sempre")


func _check_word() -> void:
	for on: bool in [false, true]:
		_moth(Effect.WORD_OF_MOUTH if on else Effect.NONE, [], true)
		_duel._moves.lines.gain(0, 1)
		_use(2, 1)
		_use(0, 2)
		_same([_count("reaction_triggered"), _duel._mark], [1, load("res://data/types/fire.tres") if on else null], "Passaparola: dopo la reazione resta il segno della sua mossa" if on else "senza la passiva il segno si consuma")


func _check_both() -> void:
	var chart: TypeChart = load("res://data/types/chart.tres")
	var moth: MonsterData = load("res://data/monsters/%s.tres" % MOTH)
	var bad: PackedStringArray = []
	var weak: PackedStringArray = []
	var taken: Dictionary[String, float] = {}
	for path: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var type: TypeData = load("res://data/types/%s.tres" % path)
		_moth()
		_one_attack(type, 1, 40)
		_wait_help(1, 1)
		var life: float = _duel._life[0]
		_step_in(0)
		taken[path] = life - _duel._life[0]
	var plain: float = 0.0
	for path: String in taken:
		if chart.matchup(load("res://data/types/%s.tres" % path), moth.elements()) == 0:
			plain = taken[path]
	for path: String in taken:
		var sum: int = chart.matchup(load("res://data/types/%s.tres" % path), moth.elements())
		var more: bool = taken[path] > plain + 0.5
		var less: bool = taken[path] < plain - 0.5
		if (sum > 0) != more or (sum < 0) != less:
			bad.append("%s %.1f (%d)" % [path, taken[path], sum])
		if sum > 0:
			weak.append(path)
	_check(bad.is_empty(), "i colpi del boss su di lei contano tutti e due gli elementi (debole a: %s)" % ", ".join(weak))
	if not bad.is_empty():
		print("      %s, normale %.1f" % [bad, plain])


func _check_lonely() -> void:
	_play([_with(MOTH, Effect.NONE, [load("res://data/moves/signatures/doomlight.tres")])], "stratega", [], func(config: DuelConfig) -> void: config.interlocks = null)
	_duel._moves.lines.gain(0, 5)
	_act(0, 1)
	_same([_burns(), _omens()], [1, 5], "da sola nessuno le prepara Doomlight: uno strato, e le tacche restano")

extends "res://scripts/ui/duel_moth_test.gd"
## Prova del barracuda nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_barracuda.tscn. Gli anelli, Coil Shot e Tide Cannon, le tre passive,
## e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const FISH: String = "barracuda"
const COIL: String = "signatures/coil_shot"
const TIDE: String = "signatures/tide_cannon"
const CHOMP: String = "body/chomp"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Anelli", _check_rings)
	_group("Coil Shot", _check_coil)
	_group("Tide Cannon", _check_tide)
	_group("In difesa", _check_shielding)
	_group("Ultimo colpo", _check_last_ring)
	_group("Risparmiatore", _check_saver)
	_group("Idea fissa", _check_fixation)
	print("Il barracuda nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il barracuda con Coil Shot (1), Tide Cannon (2) e Chomp (3); accanto la tartaruga con una
# mossa che spiazza (1) e la talpa con una che distrae (1). Senza incastri, classi, reazioni.
func _fish(effect: Effect = Effect.NONE, rings: int = -1) -> void:
	var moves: Array = [COIL, TIDE, CHOMP].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(FISH, effect, moves), _plain(TARTARUGA, [_role(DuelMoveData.Role.PREPARE, "spiazzato")]), _plain(TALPA, [_role(DuelMoveData.Role.PREPARE, "distratto")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	if rings >= 0:
		_duel._moves.lines.gain(0, rings - _rings())


func _rings() -> int:
	return _duel._moves.lines.value(0)


func _charges() -> int:
	return _boss_states().count(S.CHARGED)


func _promised(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _check_rings() -> void:
	_fish()
	var first: int = _rings()
	_pass_round()
	_same(_rings() - first, 2, "resta fermo un giro: due anelli")
	_use(0, 0)
	var before: int = _rings()
	_pass_round()
	_same(_rings() - before, 1, "se ha agito uno solo")
	for k: int in 3:
		_pass_round()
	_same(_rings(), 5, "al massimo cinque")


func _check_coil() -> void:
	_fish(Effect.NONE, 2)
	_check(_note(0, 1).contains("1 anello"), "la carta dice cosa spende (%s)" % _note(0, 1))
	var told: int = _promised(0, 1)
	var lost: int = _use(0, 1)
	_same([lost, _rings(), _charges()], [told, 1, 1], "fa quello che promette, spende un anello e lascia una carica")
	_check(_duel._moves.has_prepared(0), "e conta come preparazione")
	_fish(Effect.NONE, 0)
	_check(_reason(0, 1).contains("serve 1 anello"), "senza anelli non parte, e dice perché (%s)" % _reason(0, 1))


# Perché la mossa choice adesso non si può usare.
func _reason(who: int, choice: int) -> String:
	return _duel._moves.wasted_reason(who, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1]))


func _check_tide() -> void:
	_fish(Effect.NONE, 5)
	_use(0, 2)
	_same([_rings(), _boss_states().has(S.SLOW)], [5, true], "non preparata rallenta, ma gli anelli restano")
	var hits: PackedInt32Array = []
	for rings: int in [0, 2, 5]:
		_fish(Effect.NONE, rings)
		_use(1, 1)
		if rings > 0:
			_check(_note(0, 2).contains("spende %d anell" % rings) and _note(0, 2).contains("+%d%%" % (rings * 14)), "preparata: %s" % _note(0, 2))
		var told: int = _promised(0, 2)
		hits.append(_use(0, 2))
		_same([hits[-1], _rings(), _boss_states().has(S.SLOW)], [told, 0, true], "con %d anelli: quello che promette, e li spende tutti" % rings)
	_check(absf(hits[2] / float(hits[0]) - 1.7) < 0.06, "con cinque anelli fa il 70%% in più (%s)" % [hits])
	_pass_round()
	_check(_duel.is_tired(0), "al giro dopo si riposa")
	_same(_rings(), 1, "ma ha acceso un anello lo stesso")


func _check_shielding() -> void:
	for rings: int in [0, 3]:
		_fish(Effect.NONE, rings)
		_one_attack(null, 1, 40)
		_wait_help(0, 2)
		var now: int = _rings()
		var rows: Array[DuelInterventions.Row] = _duel._help.rows(0)
		var coil: DuelInterventions.Row = rows.filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Coil Shot")[0]
		_same(rows.filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Tide Cannon")[0].usable, false, "Tide Cannon non si usa in difesa")
		if now == 0:
			_same([coil.usable, coil.reason], [false, "serve 1 anello"], "senza anelli non può difendere con Coil Shot")
			continue
		_check(coil.usable, "con un anello sì")
		var boss: float = _duel._boss_hp
		_step_in(1)
		_check(_duel._boss_hp < boss, "ferisce il boss mentre attacca (%.0f)" % (boss - _duel._boss_hp))
		_same(_rings(), now - 1 + 2, "e spende un anello (poi comincia il giro, e ne accende due)")


func _check_last_ring() -> void:
	for case: Array in [[1, 1, true], [2, 1, false], [3, 2, true]]:
		_fish(Effect.LAST_RING, case[0])
		_use(1, 1)
		var name: String = "Coil Shot" if case[1] == 1 else "Tide Cannon"
		_same(_said(0, case[1]).contains("poi Coil Shot gratis"), case[2], "%s con %d anelli: la carta %s (%s)" % [name, case[0], "lo dice prima" if case[2] else "non promette niente", _said(0, case[1])])
		var acted: int = _duel._actions_left
		_use(0, case[1])
		_same([_worked(Effect.LAST_RING) > 0, acted - _duel._actions_left], [case[2], 1], "%s, e costa un'azione sola" % ["parte un altro Coil Shot" if case[2] else "nessun altro colpo"])
		_same(_charges(), 1, "e il boss resta carico")


func _check_saver() -> void:
	for on: bool in [false, true]:
		_fish(Effect.SAVER if on else Effect.NONE)
		var all: int = _duel._actions_left
		_use(1, 1)
		_pass_round()
		_same(_duel._actions_left, all + int(on), "Risparmiatore: un'azione avanzata, quella di adesso sono %d" % (all + int(on)) if on else "senza la passiva le azioni sono sempre quelle")
		_pass_round()
		_same(_duel._actions_left, all + int(on), "e non si sommano")


func _check_fixation() -> void:
	_fish(Effect.FIXATION, 5)
	var focus: float = _duel._focus
	_use(0, 3)
	_check(_duel._focus < focus, "Idea fissa: la prima volta costa")
	_pass_round()
	_check(_said(0, 3).contains("non costa") or _said(0, 3).contains("gratis"), "la seconda volta la carta lo dice (%s)" % _said(0, 3))
	_check(_duel._passives.blocks(0, 1).contains("pensa solo a Chomp"), "le altre sono chiuse (%s)" % _duel._passives.blocks(0, 1))
	focus = _duel._focus
	_use(0, 3)
	_same(_duel._focus, focus, "e non costa Focus")
	_pass_round()
	_pass_round()
	_same(_duel._passives.blocks(0, 1), "", "saltato un giro può pensare ad altro")

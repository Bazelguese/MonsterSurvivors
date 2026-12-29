extends "res://scripts/ui/duel_shark_test.gd"
## Prova del montone nel duello (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): scenes/tests/test_duel_ram.tscn. La rabbia, quando parte da solo, Hothead,
## Hardheaded, Head-On, le tre passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const RAM: String = "agnello"
const HOTHEAD: String = "signatures/hothead"
const WALL: String = "signatures/hardheaded"
const HEAD_ON: String = "body/head_on"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Rabbia", _check_rage)
	_group("Da solo", _check_alone)
	_group("Hothead", _check_hothead)
	_group("Hardheaded", _check_wall)
	_group("In difesa", _check_in_help)
	_group("Vede le stelle", _check_stars)
	_group("Adesso basta", _check_enough)
	_group("Una tira l'altra", _check_chain)
	_group("Un elemento", _check_elements)
	print("Il montone nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il montone con Hothead (1), Hardheaded (2) e Head-On (3); accanto il furetto con una mossa che
# spiazza (1) e la medusa con una d'Acqua (1).
func _ram(effect: Effect = Effect.NONE, rage: int = 0, stage: int = 3) -> void:
	var moves: Array = [HOTHEAD, WALL, HEAD_ON].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(RAM, effect, moves, stage), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "spiazzato")]), _plain("medusa_ciclope", [load("res://data/moves/water/ripple.tres")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, rage)


func _rage() -> int:
	return _duel._moves.lines.value(0)


func _check_rage() -> void:
	_ram()
	_same(_rage(), 0, "si comincia calmo")
	_use(0, 0)
	_same(_rage(), 1, "una a ogni Zuccata")
	# Un attacco che ferisce un compagno; uno che ferisce lui no; uno sul domatore nemmeno.
	for case: Array in [[2, 1], [1, 0], [0, 0]]:
		_ram()
		_one_attack(null, 2, 20)
		_wait_help(0, case[0])
		_duel.on_action_chosen(0)
		_until_free()
		_same(_rage(), case[1], ["il boss colpisce il domatore: niente", "il boss colpisce lui: niente", "il boss ferisce un compagno: una, anche con due colpi"][case[0]])


func _check_alone() -> void:
	_ram(Effect.NONE, 4)
	_check(not _duel._moves.will_burst_out(0), "a quattro resta calmo")
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_check(_duel._help.is_able(0), "e può difendere")
	# Quanto fa la mossa vera, a cinque e preparata.
	_ram(Effect.NONE, 5)
	_use(1, 1)
	var thrown: int = _use(0, 1)
	_ram(Effect.NONE, 5)
	_duel._passives.tell_tags()
	_check((_last("passive_tags_changed")[0] as Dictionary).get(1, "") == "sta per partire", "a cinque si legge sulla sua casella (%s)" % [_last("passive_tags_changed")])
	_one_attack(null, 1, 10)
	var before: int = _duel._boss_hp
	_wait_help(0, 2)
	var alone: int = before - _duel._boss_hp
	_same([_rage(), _duel._help.is_able(0), _duel._help.is_able(1)], [0, false, true], "passando al boss parte: la rabbia è zero, e non può difendere")
	_check(alone > 0 and alone < thrown * 0.5, "e fa molto meno di quando lo lanci tu (%d e %d)" % [alone, thrown])
	_check((_events.get("strikes_incoming", []) as Array).any(func(args: Array) -> bool: return (args[0] as Array).any(func(move: TechniqueData) -> bool: return move.display_name == "Hothead")), "la scena lo sa prima")
	_duel.on_action_chosen(0)
	_until_free()
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_check(_duel._help.is_able(0), "al turno dopo può difendere di nuovo")


func _check_hothead() -> void:
	_ram(Effect.NONE, 5)
	_check(_note(0, 1).contains("preparata spende 5 rabbia: +125%"), "non preparata dice cosa farebbe (%s)" % _note(0, 1))
	_use(0, 1)
	_same(_rage(), 5, "non preparata la rabbia resta")
	var hits: PackedInt32Array = []
	for rage: int in [0, 5]:
		_ram(Effect.NONE, rage)
		_use(1, 1)
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _rage(), _boss_states().has(S.BURN)], [told, 0, true], "con %d tacche: quello che promette, le spende tutte e lo brucia" % rage)
	_check(absf(hits[1] / float(hits[0]) - 2.25) < 0.05, "a cinque tacche fa due volte e un quarto (%s)" % [hits])
	_pass_round()
	_check(not _duel.is_tired(0), "al giro dopo non si riposa")


func _check_wall() -> void:
	_ram(Effect.NONE, 4)
	var stagger: int = _duel._stagger
	_check(_note(0, 2).contains("+2 rabbia"), "la carta lo dice (%s)" % _note(0, 2))
	_use(0, 2)
	_same([_rage(), _duel._stagger - stagger, _duel._moves.will_burst_out(0)], [5, 1, false], "la rabbia sale di due, il boss è più vicino alla caduta, e lui non parte")
	var whole: float = 0.0
	_one_attack(null, 1, 60)
	_until_choice()
	_same(_duel._target, 0, "il prossimo attacco va su di lui")
	_check(_duel._help.is_able(1), "e intanto si può intervenire")
	var life: float = _duel._life[0]
	_duel.on_action_chosen(0)
	_until_free()
	var half: float = life - _duel._life[0]
	_same([_boss_states().has(S.UNBALANCED), _rage()], [true, 5], "resta in piedi: il boss è sbilanciato, e la rabbia resta")
	_ram()
	_one_attack(null, 1, 60)
	_wait_help(0, 1)
	life = _duel._life[0]
	_duel.on_action_chosen(0)
	_until_free()
	whole = life - _duel._life[0]
	_check(absf(half / whole - 0.5) < 0.12, "ne prende circa la metà (%.0f invece di %.0f)" % [half, whole])


# Va avanti finché c'è da scegliere chi interviene, su chiunque sia l'attacco.
func _until_choice() -> void:
	_pass()
	for k: int in 6000:
		if _duel._state == State.INTERVENING:
			return
		_duel.advance(STEP)


func _check_in_help() -> void:
	for case: Array in [[2, 0.45, 1, "Hardheaded"], [3, 0.75, 0, "Head-On"]]:
		var lost: PackedFloat32Array = []
		for on: bool in [false, true]:
			_ram(Effect.NONE, 1)
			_one_attack(null, 1, 60)
			_wait_help(0, 2)
			var life: float = _duel._life[1]
			var rage: int = _rage()
			var boss: int = _duel._boss_hp
			if on:
				_step_in(case[0])
				# Il compagno ferito ne dà una in più, come sempre.
				_same(_rage() - rage, case[2] + 1, "%s in difesa: la rabbia" % case[3])
				_check((_duel._boss_hp < boss) == (case[0] == 3), "Head-On ferisce anche il boss" if case[0] == 3 else "Hardheaded non lo ferisce")
			else:
				_duel.on_action_chosen(0)
				_until_free()
			lost.append(life - _duel._life[1])
		_check(absf(lost[1] / lost[0] - case[1]) < 0.05, "%s: passa il %d%% (%s)" % [case[3], roundi(case[1] * 100.0), lost])
	_ram()
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_same(_duel._help.rows(0).filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Hothead")[0].usable, false, "Hothead non si usa in difesa")


func _check_stars() -> void:
	for case: Array in [[true, 3, true], [true, 2, false], [false, 5, false]]:
		_ram(Effect.SEES_STARS if case[0] else Effect.NONE, case[1])
		_use(1, 1)
		_use(0, 1)
		_same(_boss_states().has(S.CONFUSED), case[2], "%s, rabbia %d" % ["con la passiva" if case[0] else "senza", case[1]])
	_ram(Effect.SEES_STARS, 5)
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_check(_boss_states().has(S.CONFUSED), "anche quando parte da solo")


func _check_enough() -> void:
	for on: bool in [false, true]:
		_ram(Effect.ENOUGH if on else Effect.NONE)
		_one_attack(null, 1, 4000)
		_wait_help(0, 2)
		_duel.on_action_chosen(0)
		_until_free()
		_check(_duel.is_fighter_down(1), "il furetto è a terra")
		_use(0, 0)
		_same(_duel._can_act(0), on, "può agire ancora" if on else "senza la passiva no")
		if on:
			_use(0, 0)
			_same([_duel._can_act(0), _rage()], [false, 3], "due volte, non tre")
			_one_attack(null, 1, 5)
			_pass_round()
			_use(0, 0)
			_check(not _duel._can_act(0), "al giro dopo una sola")


func _check_chain() -> void:
	for on: bool in [false, true]:
		_ram(Effect.ONE_AFTER_ANOTHER if on else Effect.NONE, 4)
		_use(1, 1)
		var told: int = _promised(0, 1)
		var stagger: int = _duel._stagger
		var lost: int = _use(0, 1)
		var flurries: Array = _events.get("flurry_resolved", [])
		_same([lost, flurries.size()], [told, int(on)], "quello che promette")
		if on:
			_same(flurries[-1][0], 4, "quattro tacche, quattro testate")
			_check(_duel._stagger - stagger <= 1, "e lo Squilibrio sale al più di uno")


func _check_elements() -> void:
	for stage: int in [1, 2, 3]:
		_ram(Effect.NONE, 0, stage)
		_same(_duel._setup.fighters[0].elements().size(), 2 if stage == 3 else 1, "stadio %d: quanti elementi si difendono" % stage)

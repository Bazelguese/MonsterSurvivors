extends "res://scripts/ui/duel_ram_test.gd"
## Prova dello scorpione nel duello (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): scenes/tests/test_duel_scorpion.tscn. La zavorra che cresce coi colpi dei compagni,
## Ballast Drop, Lodestone, le tre passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const SCORPION: String = "scorpione"
const DROP: String = "signatures/ballast_drop"
const STONE_PULL: String = "signatures/lodestone"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Zavorra", _check_ballast)
	_group("Ballast Drop", _check_drop)
	_group("Lodestone", _check_stone)
	_group("In difesa", _check_shield)
	_group("Attaccaticcio", _check_sticky)
	_group("Duro a cadere", _check_tough)
	_group("Attrazione", _check_drawn)
	_group("Un elemento", _check_stages)
	print("Lo scorpione nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Lo scorpione con Ballast Drop (1), Lodestone (2) e Tremor (3); il furetto con una mossa che
# logora (1), la Spallata (2) e la Buca (3); la medusa con Ripple (1) e Caltrops (2).
func _scorpion(effect: Effect = Effect.NONE, ballast: int = 0, stage: int = 3) -> void:
	var moves: Array = [DROP, STONE_PULL, "earth/tremor"].map(func(name: String) -> TechniqueData: return _file(name))
	_play([_with(SCORPION, effect, moves, stage), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "logorato"), _file("common/spallata"), _file("common/buca")]), _plain("medusa_ciclope", [_file("water/ripple"), _file("metal/caltrops")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, ballast)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


func _ballast() -> int:
	return _duel._moves.lines.value(0)


func _check_ballast() -> void:
	_scorpion()
	_same(_ballast(), 0, "si comincia senza zavorra")
	_use(1, 0)
	_same(_ballast(), 0, "l'attacco base di un compagno non conta")
	_use(2, 1)
	_same(_ballast(), 1, "una mossa di un compagno che ferisce il boss: una tacca")
	_use(0, 3)
	_same(_ballast(), 1, "una mossa sua no")
	_scorpion()
	_use(1, 3)
	_same(_ballast(), 0, "una mossa che non ferisce nemmeno")
	_scorpion(Effect.NONE, 5)
	_use(2, 1)
	_same(_ballast(), 5, "al massimo cinque")


func _check_drop() -> void:
	_scorpion(Effect.NONE, 5)
	_check(_note(0, 1).contains("preparata spende 5 zavorra"), "non preparata dice cosa farebbe (%s)" % _note(0, 1))
	_use(0, 1)
	_same(_ballast(), 5, "non preparata la zavorra resta")
	var hits: PackedInt32Array = []
	for ballast: int in [0, 4]:
		_scorpion(Effect.NONE, ballast)
		_use(1, 1)
		var held: int = _ballast()
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _ballast(), _boss_states().has(S.UNBALANCED)], [told, 0, true], "con %d tacche: quello che promette, le spende tutte e lo sbilancia" % held)
	_check(hits[1] > hits[0] * 1.6, "più zavorra, più danno (%s)" % [hits])


func _check_stone() -> void:
	_scorpion(Effect.NONE, 1)
	_check(_note(0, 2).contains("+2 zavorra"), "la carta lo dice (%s)" % _note(0, 2))
	var before: int = _duel._boss_hp
	_use(0, 2)
	_same([_ballast(), _boss_states().has(S.ARMOR_BROKEN), _duel._boss_hp], [3, true, before], "+2 zavorra, armatura rotta, nessun danno")
	_check(_duel.is_tired(0) or not _duel._can_act(0), "è pesante: poi si riposa")


func _check_shield() -> void:
	var lost: Dictionary = {}
	for ballast: int in [-1, 0, 5]:
		_scorpion(Effect.NONE, maxi(ballast, 0))
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var life: Array = [_duel._life[0], _duel._life[1]]
		if ballast < 0:
			_duel.on_action_chosen(0)
			_until_free()
			lost[ballast] = life[1] - _duel._life[1]
			continue
		_step_in(2)
		_same([_duel._life[1], _ballast()], [life[1], ballast], "con %d: il compagno non perde niente, e la zavorra resta" % ballast)
		lost[ballast] = life[0] - _duel._life[0]
	_check(lost[5] < lost[0] * 0.55 and lost[5] > 0.0, "lo prende lui, e con più zavorra ne prende meno (%s)" % [lost])
	_scorpion()
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_same(_duel._help.rows(0).filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Ballast Drop")[0].usable, false, "Ballast Drop non si usa in difesa")


func _traps() -> int:
	return _duel._moves.every_trap().size()


func _check_sticky() -> void:
	for on: bool in [false, true]:
		_scorpion(Effect.STICKY if on else Effect.NONE)
		_use(1, 3)
		_same(_traps(), 1, "c'è una buca in campo")
		_duel.on_fighter_picked(0)
		_same(_note(0, 3).contains("fa scattare Buca") or _boosts(0, 3).contains("fa scattare Buca"), on, "la carta lo dice solo con la passiva")
		_use(0, 3)
		_same(_traps(), 0 if on else 1, "la sua prima mossa la fa scattare" if on else "senza la passiva resta lì")
	_scorpion(Effect.STICKY)
	_use(1, 3)
	_use(0, 0)
	_same(_traps(), 1, "l'attacco base no: vuole una mossa")


# Quello che le passive scrivono sulla carta della voce.
func _boosts(who: int, choice: int) -> String:
	return _duel._passives.boost_text(who, choice, _duel._moves.version_of(_duel._setup.fighters[who].moves[choice - 1]), 1.0)


func _check_tough() -> void:
	for case: Array in [[Effect.TOUGH, 3, false], [Effect.TOUGH, 2, true], [Effect.NONE, 5, true]]:
		_scorpion(case[0], case[1])
		_one_attack(null, 1, 4000)
		_wait_help(0, 1)
		_same(_duel._help.predict(DuelInterventions.Plan.new()).falls.has(1), case[2], "zavorra %d: la previsione" % case[1])
		_duel.on_action_chosen(0)
		_until_free()
		_same(_duel.is_fighter_down(0), case[2], "va a terra" if case[2] else "resta in piedi")
		if not case[2]:
			_same([_ballast(), roundi(_duel._life[0])], [0, roundi(_duel._passives.scrap_life(0))], "la zavorra è finita, e gli resta un filo di vita")
			_one_attack(null, 1, 4000)
			_wait_help(0, 1)
			_duel.on_action_chosen(0)
			_until_free()
			_check(_duel.is_fighter_down(0), "la seconda volta cade")


func _check_drawn() -> void:
	for case: Array in [[Effect.ATTRACTION, 5, true], [Effect.ATTRACTION, 4, false], [Effect.NONE, 5, false]]:
		_scorpion(case[0], case[1])
		_use(1, 2)
		_same(_duel._passives.openings().any(func(data: DuelOpeningData) -> bool: return data.display_name == "spiazzato"), case[2], "un compagno spinge il boss con %d di zavorra" % case[1])
	_scorpion(Effect.ATTRACTION, 5)
	_use(1, 2)
	_use(2, 1)
	_pass_round()
	_check(_duel._passives.openings().is_empty(), "a fine giro finisce")


func _check_stages() -> void:
	for stage: int in [1, 2]:
		_scorpion(Effect.NONE, 0, stage)
		_same(_duel._setup.fighters[0].elements().size(), stage, "stadio %d: quanti elementi si difendono" % stage)

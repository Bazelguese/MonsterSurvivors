extends "res://scripts/ui/duel_ram_test.gd"
## Prova del pipistrello nel duello (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): scenes/tests/test_duel_bat.tscn. Le schegge che strappa al boss, Talon Drop, Grim
## Visage, le tre passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const BAT: String = "pipistrello"
const TALON: String = "signatures/talon_drop"
const VISAGE: String = "signatures/grim_visage"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Schegge", _check_shards)
	_group("Talon Drop", _check_talon)
	_group("Grim Visage", _check_visage)
	_group("In difesa", _check_lift)
	_group("Merce avariata", _check_spoiled)
	_group("Salta su!", _check_hop)
	_group("Preda grossa", _check_big)
	_group("Elementi", _check_stages)
	print("Il pipistrello nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il pipistrello con Talon Drop (1), Grim Visage (2) e Can Opener (3); il furetto con una mossa che
# distrae (1) e Flare (2); la medusa con Ripple (1).
func _bat(effect: Effect = Effect.NONE, shards: int = 0, stage: int = 3) -> void:
	var moves: Array = [TALON, VISAGE, "metal/can_opener"].map(func(name: String) -> TechniqueData: return _file(name))
	_play([_with(BAT, effect, moves, stage), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "distratto"), _file("fire/flare")]), _plain("medusa_ciclope", [_file("water/ripple")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, shards)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


func _shards() -> int:
	return _duel._moves.lines.value(0)


func _check_shards() -> void:
	_bat()
	_same(_shards(), 0, "si comincia senza schegge")
	_check(_duel._base_note().contains("+1 schegg") if _duel.has_method("_base_note") else true, "l'attacco base lo dice")
	_use(0, 0)
	_same(_shards(), 1, "il Graffio ne strappa una")
	_bat()
	_use(0, 3)
	_same(_shards(), 0, "una mossa no")
	_bat(Effect.NONE, 5)
	_use(0, 0)
	_same(_shards(), 5, "al massimo cinque")
	_bat(Effect.NONE, 1)
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_step_in(1)
	_same(_shards(), 2, "difendendo ne prende una, e Talon Drop in difesa non le spende")


func _check_talon() -> void:
	_bat(Effect.NONE, 5)
	_check(_note(0, 1).contains("preparata spende 5 schegge"), "non preparata dice cosa farebbe (%s)" % _note(0, 1))
	_use(0, 1)
	_same(_shards(), 5, "non preparata le schegge restano")
	var hits: PackedInt32Array = []
	for shards: int in [0, 4]:
		_bat(Effect.NONE, shards)
		_use(1, 1)
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _shards(), _boss_states().has(S.ARMOR_BROKEN)], [told, 0, true], "con %d schegge: quello che promette, le spende tutte e rompe l'armatura" % shards)
	_check(hits[1] > hits[0] * 1.5, "più schegge, più danno (%s)" % [hits])


func _check_visage() -> void:
	for shards: int in [0, 3]:
		_bat(Effect.NONE, shards)
		_duel._focus = 60.0
		_same(_note(0, 2).contains("+18 Focus"), shards == 3, "la carta lo dice (%s)" % _note(0, 2))
		var before: int = _duel._boss_hp
		var cost: float = _duel.full_cost(_duel._moves.version_of(_file(VISAGE)))
		_use(0, 2)
		_same([_shards(), _duel._boss_hp, _boss_states().has(S.CORRUPTED), _duel._moves.states.has(DuelStates.STUNNED)], [0, before, true, true], "divora %d schegge: niente danno, corrotto, e salta un attacco" % shards)
		_same(roundi(_duel._focus), roundi(60.0 - cost + 6.0 * shards), "e il Focus torna")
		_check(_duel.is_tired(0) or not _duel._can_act(0), "è pesante: poi si riposa")
	_bat(Effect.NONE, 5)
	_duel._focus = 60.0
	var paid: float = _duel.full_cost(_duel._moves.version_of(_file(VISAGE)))
	_use(0, 2)
	_check(_duel._focus < 60.0 and _duel._focus <= 60.0 - paid + 30.1, "mai più di quanto è costata (%s)" % _duel._focus)


func _check_lift() -> void:
	var lost: Array = []
	for picked: bool in [false, true]:
		_bat()
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var life: float = _duel._life[1]
		if picked:
			_step_in(1)
		else:
			_duel.on_action_chosen(0)
			_until_free()
		lost.append(life - _duel._life[1])
	_check(lost[1] > 0.0 and lost[1] < lost[0] * 0.5, "lo porta in alto: meno della metà (%s)" % [lost])
	_bat()
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_check(_duel._help.rows(0).all(func(row: DuelInterventions.Row) -> bool: return row.title != "Grim Visage" or not row.usable), "Grim Visage non si usa in difesa")


func _check_spoiled() -> void:
	for on: bool in [true, false]:
		_bat(Effect.SPOILED if on else Effect.NONE)
		_duel._moves.states.apply(S.BURN, 2)
		_duel._moves.states.apply(S.CHARGED, 1)
		_use(0, 0)
		_duel._moves.states.consume(S.BURN)
		_duel._moves.states.consume(S.CHARGED)
		_pass_round()
		_use(1, 1)
		_duel._moves.states.consume(S.BURN)
		_same(_note(0, 1).contains("gli ridà: "), on, "la carta dice cosa ridà solo con la passiva (%s)" % _note(0, 1))
		_use(0, 1)
		_same(_boss_states().has(S.BURN) and _boss_states().has(S.CHARGED), on, "Talon Drop rimette gli stati che le schegge ricordano" if on else "senza la passiva no")
	_bat(Effect.SPOILED)
	_use(0, 0)
	_duel._moves.states.apply(S.BURN, 2)
	_duel._moves.states.consume(S.BURN)
	_use(1, 1)
	_same(_duel._passives.spilling(0, _duel._moves.version_of(_file(TALON)), 1), "", "una scheggia strappata a un boss pulito non ricorda niente")


func _check_hop() -> void:
	for case: Array in [[Effect.HOP_ON, false], [Effect.HOP_ON, true], [Effect.NONE, false]]:
		_bat(case[0])
		_duel._life[2] = 5.0
		_duel._dealt_by.fill(0.0)
		var flies: bool = case[0] == Effect.HOP_ON and not case[1]
		if case[1]:
			_use(0, 3)
			_duel._dealt_by.fill(0.0)
		_same(_duel._passives.in_flight(), 2 if flies else -1, "in volo il compagno messo peggio" if flies else "non tiene nessuno")
		var picked: Array = []
		for k: int in 12:
			_duel._attack_index = 1
			_duel._boss_attack_count = 1
			picked.append(_duel._next_target(true))
		_same(picked.has(2), not flies, "il boss non può puntarlo" if flies else "il boss lo punta")
		_same(_duel._blows.in_sight().has(3), not flies, "nemmeno coi colpi sparsi, né al buio" if flies else "e coi colpi sparsi anche")
		_check(_duel._blows.standing().has(3), "gli attacchi su tutti lo prendono lo stesso")


func _check_big() -> void:
	for case: Array in [[Effect.BIG_GAME, true], [Effect.BIG_GAME, false], [Effect.NONE, true]]:
		_bat(case[0], 1)
		_use(1, 1)
		_duel._down = case[1]
		var whole: bool = case[0] == Effect.BIG_GAME and case[1]
		_same(_note(0, 1).contains("vale 5 schegge"), whole, "la carta (%s)" % _note(0, 1))
		var told: int = _promised(0, 1)
		_same([_use(0, 1), _shards()], [told, 1 if whole else 0], "col boss a terra vale cinque schegge e non le spende" if whole else "se no spende la sua")


func _check_stages() -> void:
	for stage: int in [1, 3]:
		_bat(Effect.NONE, 0, stage)
		_same(_duel._setup.fighters[0].elements().size(), 1 if stage == 1 else 2, "stadio %d: quanti elementi si difendono" % stage)

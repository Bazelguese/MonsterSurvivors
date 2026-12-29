extends "res://scripts/ui/duel_moth_test.gd"
## Prova dello scarabeo nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_scarab.tscn. Le tacche di calore, Heatseeker e Fire Lily, le tre
## passive, e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const SCARAB: String = "scarabeo"
const SEEK: String = "signatures/heatseeker"
const LILY: String = "signatures/fire_lily"
const RAM: String = "body/battering_ram"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Calore", _check_heat)
	_group("Heatseeker", _check_seek)
	_group("Fire Lily", _check_lily)
	_group("In difesa", _check_shielding)
	_group("Corazza rovente", _check_hot_armor)
	_group("Ci penso io", _check_covers)
	_group("Goloso", _check_devourer)
	print("Lo scarabeo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Lo scarabeo con Heatseeker (1), Fire Lily (2) e Battering Ram (3); accanto il furetto con una
# mossa che logora (1) e il lemure con una che distrae (1). Senza incastri, classi, reazioni.
func _scarab(effect: Effect = Effect.NONE, burning: int = 0, heat: int = 0) -> void:
	var moves: Array = [SEEK, LILY, RAM].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(SCARAB, effect, moves), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "logorato")]), _plain(LEMURE, [_role(DuelMoveData.Role.PREPARE, "distratto")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	if burning > 0:
		_boss_states().apply(S.BURN, burning)
	_duel._moves.lines.gain(0, heat)


func _heat() -> int:
	return _duel._moves.lines.value(0)


func _promised(who: int, choice: int) -> int:
	return _damage_now(who, choice)


func _damage_now(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _check_heat() -> void:
	_scarab(Effect.NONE, 1)
	_same(_heat(), 0, "si comincia freddi")
	_boss_states().burn_turns = 9
	_pass_round()
	_same(_heat(), 1, "il boss brucia: una tacca all'inizio del giro")
	_pass_round()
	_same(_heat(), 2, "e una a ogni giro")
	_boss_states().consume(S.BURN)
	_pass_round()
	_same(_heat(), 2, "se non brucia niente, e non si perde")
	_scarab()
	var cold: int = _use(0, 0)
	_scarab(Effect.NONE, 0, 5)
	_check(_note(0, 0).contains("5 calore: +100%"), "la carta dell'attacco base dice quanto dà il calore (%s)" % _note(0, 0))
	var hot: int = _use(0, 0)
	_check(absf(float(hot) / cold - 2.0) < 0.06, "a cinque tacche l'attacco base fa il doppio (%d e %d)" % [cold, hot])
	_same(_heat(), 5, "e non le spende")


func _check_seek() -> void:
	_scarab(Effect.NONE, 3)
	_check(_note(0, 1).contains("se un compagno lo lascia logorato"), "non preparata dice cosa aspetta (%s)" % _note(0, 1))
	_use(0, 1)
	_same([_burns(), _heat(), _boss_states().has(S.ARMOR_BROKEN)], [3, 0, true], "non preparata rompe l'armatura, ma non beve niente")
	for layers: int in [1, 3, 5]:
		_scarab(Effect.NONE, layers)
		_use(1, 1)
		_check(_note(0, 1).contains("+%d calore" % mini(layers, 3)), "preparata promette il calore di %d strati (%s)" % [layers, _note(0, 1)])
		var told: int = _promised(0, 1)
		var lost: int = _use(0, 1)
		_same([_burns(), _heat(), lost], [0, mini(layers, 3), told], "beve tutto il fuoco: una tacca per strato, al massimo tre")


func _check_lily() -> void:
	_scarab(Effect.NONE, 0, 5)
	_check(_note(0, 2).contains("preparata spende 5 calore: +60%"), "non preparata dice cosa farebbe (%s)" % _note(0, 2))
	_use(0, 2)
	_same([_burns(), _heat()], [3, 5], "non preparata brucia già forte, e il calore resta")
	var hits: PackedInt32Array = []
	for heat: int in [0, 2, 5]:
		_scarab(Effect.NONE, 0, heat)
		_use(2, 1)
		if heat > 0:
			_check(_note(0, 2).contains("spende %d calore: +%d%%" % [heat, heat * 12]), "preparata: %s" % _note(0, 2))
		var told: int = _promised(0, 2)
		hits.append(_use(0, 2))
		_same([hits[-1], _heat(), _burns()], [told, 0, 3], "con %d tacche: quello che promette, e le spende tutte" % heat)
	_check(absf(hits[2] / float(hits[0]) - 1.6) < 0.05, "a cinque tacche fa il 60%% in più (%s)" % [hits])
	_pass_round()
	_check(_duel.is_tired(0), "al giro dopo si riposa")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	var rows: Array[DuelInterventions.Row] = _duel._help.rows(0)
	_same(rows.filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Fire Lily")[0].usable, false, "non si usa in difesa")


func _check_shielding() -> void:
	for burning: int in [0, 2]:
		_scarab(Effect.NONE, burning)
		_boss_states().burn_turns = 9 if burning > 0 else 0
		_one_attack(null, 1, 40)
		_wait_help(0, 2)
		var lives: Array = [_duel._life[0], _duel._life[1]]
		var heat: int = _heat()
		_step_in(1)
		_same(_duel._life[1], lives[1], "Heatseeker in difesa: il furetto non prende niente")
		_check(_duel._life[0] < lives[0], "il colpo lo prende lui (%.1f)" % (lives[0] - _duel._life[0]))
		_same(_heat() - heat, 2 if burning > 0 else 0, "e se il boss brucia si scalda: la tacca della difesa, più quella del giro" if burning > 0 else "se il boss non brucia resta freddo")
		if burning > 0:
			_check(_burns() >= burning, "il fuoco del boss resta")


func _check_hot_armor() -> void:
	for heat: int in [2, 3]:
		_scarab(Effect.HOT_ARMOR, 0, heat)
		_one_attack(null, 3, 6)
		_wait_help(1, 1)
		_step_in(0)
		_same([_burns(), _worked(Effect.HOT_ARMOR)], [1, 1] if heat == 3 else [0, 0], "Corazza rovente con %d tacche, tre colpi: %s" % [heat, "uno strato solo" if heat == 3 else "niente"])
	_scarab(Effect.HOT_ARMOR, 0, 5)
	_one_attack(null, 1, 6)
	_wait_help(0, 2)
	_step_in(0)
	_same(_burns(), 0, "se colpisce un altro niente")


func _check_covers() -> void:
	var nature: TypeData = load("res://data/types/nature.tres")
	var water: TypeData = load("res://data/types/water.tres")
	for case: Array in [[nature, true, 0, "a un attacco di Natura resiste: si mette lui davanti"], [water, true, 1, "all'Acqua è debole: resta sul compagno"], [nature, false, 1, "senza la passiva resta sul compagno"]]:
		_scarab(Effect.COVERS if case[1] else Effect.NONE)
		_one_attack(case[0], 1, 20)
		_duel._dealt_by[1] = 500.0
		_duel._emit_threat()
		_same((_last("threat_changed") as Array)[0] - 1, case[2], case[3] + " (nel mirino)")
		_to_attack()
		_same(_duel._target, case[2], case[3])
		_step_in(0)
	_scarab(Effect.COVERS)
	_one_attack(nature, 1, 5)
	_duel.config.attacks_per_turn = 2
	_duel._dealt_by[1] = 500.0
	_duel._life[1] = 300.0
	_to_attack()
	var first: int = _duel._target
	_duel.on_action_chosen(0)
	for k: int in 3000:
		_duel.advance(STEP)
		if _duel._state == State.INTERVENING:
			break
	_same([first, _duel._target], [0, 1], "una volta per turno: il secondo attacco va sul compagno")


func _check_devourer() -> void:
	_scarab(Effect.DEVOURER, 2)
	_boss_states().apply(S.SLOW)
	var focus: float = _duel._focus
	_check(_said(0, 3).contains("gratis, si mangia: rallentato"), "la carta lo dice prima, e il fuoco lo lascia per ultimo (%s)" % _said(0, 3))
	_use(0, 3)
	_same([_boss_states().has(S.SLOW), _burns(), _duel._focus], [false, 2, focus], "Goloso: la mossa non costa Focus e lo stato non c'è più")
	_pass_round()
	_boss_states().apply(S.BURN, 1)
	_check(_said(0, 3).contains("si mangia: bruciatura"), "al giro dopo ne mangia un altro: resta solo il fuoco (%s)" % _said(0, 3))
	_scarab(Effect.DEVOURER)
	focus = _duel._focus
	_use(0, 3)
	_check(_duel._focus < focus, "senza stati la mossa costa come sempre")
	_scarab(Effect.DEVOURER, 3)
	_boss_states().apply(S.WEAKENED)
	_use(1, 1)
	_use(0, 1)
	_same([_boss_states().has(S.WEAKENED), _burns(), _heat()], [false, 0, 3], "con Heatseeker mangia l'altro stato, e il fuoco lo beve la mossa")

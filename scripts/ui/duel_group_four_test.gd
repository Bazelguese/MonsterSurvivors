extends "res://scripts/ui/duel_ram_test.gd"
## Prova del quarto gruppo nel duello: cavalluccio, cervo, scoiattolo e clamidosauro
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il quarto gruppo"), e Hoist:
## scenes/tests/test_duel_group_four.tscn. Le tacche, le firme, le dodici passive, e che la carta
## prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const LIGHTNING: TypeData = preload("res://data/types/lightning.tres")
const NATURE: TypeData = preload("res://data/types/nature.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Cavalluccio", _check_seahorse)
	_group("Occhio di guardia", _check_guard_eye)
	_group("Rincaro", _check_stakes)
	_group("Occhi ubbidienti", _check_eyes)
	_group("Punte", _check_tips)
	_group("Corna in regalo", _check_antlers)
	_group("Capobanda", _check_leader)
	_group("Fischio", _check_kickoff)
	_group("Hoist", _check_hoist)
	_group("Pelo", _check_coat)
	_group("Strofina", _check_rub)
	_group("Grilletto", _check_trigger)
	_group("Secondo tempo", _check_encore)
	_group("Collare", _check_frill)
	_group("Corona", _check_corona)
	_group("Porta in giro", _check_carry)
	_group("Risveglio", _check_rude)
	_group("Camaleonte", _check_chameleon)
	print("Il quarto gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


# Il mostro in prova (0) con le sue mosse, il furetto (1) e la medusa (2) con quelle date.
func _four(title: String, moves: Array, effect: Effect = Effect.NONE, stage: int = 3, ferret: Array = [], jelly: Array = [], prepares: bool = true, types: Array[TypeData] = []) -> void:
	_play([_with(title, effect, moves.map(_file), stage), _plain(FURETTO, ferret), _plain("medusa_ciclope", jelly)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = prepares
		config.class_rules = false
		config.interlocks = null, types)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []


func _use_on(who: int, choice: int, target: int) -> void:
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	_duel.on_support_target_chosen(target)
	_settle()


func _held() -> int:
	return _duel._moves.lines.value(0)


func _opener(opening: String) -> TechniqueData:
	return _role(DuelMoveData.Role.PREPARE, opening)


# Quello che i colpi del boss hanno tolto al compagno 1.
func _taken(choice: int, damage: int = 60, target: int = 2) -> float:
	_one_attack(null, 1, damage)
	_wait_help(0, target)
	var life: float = _duel._life[target - 1]
	_duel.on_action_chosen(choice)
	_until_free()
	return life - _duel._life[target - 1]


# --- Cavalluccio ---

func _check_seahorse() -> void:
	_four("cavalluccio", ["signatures/snout_shot", "signatures/drifting_garden"])
	_same(_duel._lines.line(0), null, "non ha tacche")
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _boss_states().has(S.SLOW), roundi(_duel._moves.next_cut * 100.0)], [told, true, 20], "Snout Shot fa quello che promette, rallenta, e il prossimo attacco fa il 20% in meno")
	_four("cavalluccio", ["signatures/snout_shot", "signatures/drifting_garden"])
	var before: int = _duel._boss_hp
	_use(0, 2)
	_same([_duel._boss_hp, _boss_states().has(S.WEAKENED)], [before, true], "Drifting Garden lo indebolisce, senza danno")
	_pass_round()
	_check(_boss_states().has(S.WEAKENED), "e dura due turni del boss")
	_pass_round()
	_check(not _boss_states().has(S.WEAKENED), "poi finisce")


func _check_guard_eye() -> void:
	for on: bool in [false, true]:
		_four("cavalluccio", ["signatures/drifting_garden"], Effect.GUARD_EYE if on else Effect.NONE)
		_use(0, 0)
		_same(_duel.help_factor(0), 1.0 if on else 0.5, "ha già agito: difende %s" % ("a forza piena" if on else "a metà"))
		_to_attack()
		_same(_duel._help.plan_of(0, 1).opening, null, "ma non lascia il boss aperto")


func _check_stakes() -> void:
	for case: Array in [[false, true, false], [true, false, false], [true, true, true]]:
		_four("cavalluccio", ["signatures/snout_shot"], Effect.RAISE_STAKES if case[0] else Effect.NONE)
		if case[1]:
			_duel._states.apply(S.BURN, 1)
		_same(_said(0, 0).contains("lo rallenta"), case[2], "la carta lo dice solo quando vale")
		_use(0, 0)
		_same(_boss_states().has(S.SLOW), case[2], "passiva %s, stato %s" % ["sì" if case[0] else "no", "sì" if case[1] else "no"])


func _check_eyes() -> void:
	_four("cavalluccio", ["signatures/snout_shot"])
	var plain: int = _use(0, 1)
	_four("cavalluccio", ["signatures/snout_shot"], Effect.OBEDIENT_EYES)
	_check(_said(0, 1).contains("secondo occhio"), "la carta lo dice (%s)" % _said(0, 1))
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	_same(_duel._state, State.TARGETING, "chiede dove guarda il secondo occhio")
	var names: PackedStringArray = _last("support_targets_offered")[2]
	_same([names[1], names.size()], ["Il boss", 5], "al suo posto c'è il boss")
	var before: int = _duel._boss_hp
	_duel.on_support_target_chosen(1)
	_settle()
	_check(before - _duel._boss_hp > plain, "sul boss lo ferisce di più (%s)" % [[before - _duel._boss_hp, plain]])
	var lost: PackedFloat32Array = []
	for target: int in [1, 2]:
		_four("cavalluccio", ["signatures/drifting_garden"], Effect.OBEDIENT_EYES)
		_use_on(0, 1, target)
		lost.append(_taken(0))
	_check(absf(lost[1] / lost[0] - 0.67) < 0.04, "su un compagno, il prossimo colpo fa un terzo in meno (%s)" % [lost])


# --- Cervo ---

func _check_tips() -> void:
	_four("cervo", ["signatures/shedding_bolt", "signatures/velvet_rub", "nature/bramble_patch"], Effect.NONE, 3, [_opener("spiazzato")])
	_same(_held(), 0, "si comincia senza punte")
	_check(_note(0, 1).contains("senza punte"), "e la carta lo dice (%s)" % _note(0, 1))
	_pass_round()
	_same(_held(), 1, "una a ogni giro")
	_use(0, 2)
	_same([_held(), _boss_states().has(S.WEAKENED)], [3, true], "Velvet Rub ne dà due e indebolisce")
	var hits: PackedInt32Array = []
	for tips: int in [0, 4]:
		_four("cervo", ["signatures/shedding_bolt"], Effect.NONE, 3, [_opener("spiazzato")])
		_duel._moves.lines.gain(0, tips)
		_use(1, 1)
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _held(), _boss_states().has(S.CHARGED)], [told, 0, true], "preparata, con %d punte: quello che promette, e il boss resta carico" % tips)
	_check(absf(hits[1] / float(hits[0]) - 2.0) < 0.05, "quattro punte: il doppio del danno (%s)" % [hits])
	_four("cervo", ["signatures/shedding_bolt"])
	_duel._moves.lines.gain(0, 3)
	_use(0, 1)
	_same(_held(), 3, "non preparata le punte restano")
	_four("cervo", ["signatures/shedding_bolt", "signatures/velvet_rub"])
	_duel._moves.lines.gain(0, 1)
	var full: float = _taken(0)
	_four("cervo", ["signatures/shedding_bolt", "signatures/velvet_rub"])
	_duel._moves.lines.gain(0, 1)
	_one_attack(null, 1, 60)
	_wait_help(0, 2)
	var life: float = _duel._life[1]
	_step_in(2)
	_check(absf((life - _duel._life[1]) / full - 0.67) < 0.05, "in difesa Velvet Rub toglie un terzo (%s)" % [[life - _duel._life[1], full]])
	_same(_held(), 3, "difendendo spunta una punta, e un'altra col giro nuovo")


func _check_antlers() -> void:
	var extras: PackedInt32Array = []
	for on: bool in [false, true]:
		_four("cervo", ["signatures/shedding_bolt"], Effect.GIFT_ANTLERS if on else Effect.NONE, 3, [_opener("spiazzato")], [_file("water/ripple")])
		_duel._moves.lines.gain(0, 5)
		_use(1, 1)
		_use(0, 1)
		_same(_said(2, 0).contains("con le corna"), on, "la carta del compagno lo dice solo con la passiva")
		var told: int = _promised(2, 0)
		var bonus: int = _duel._passives._antlers_damage() if on else 0
		extras.append(_use(2, 0) - told)
		_same([_duel._passives._antlers, extras[-1] - extras[0]], [null, bonus], "il compagno dopo aggiunge due fulmini, e le corna finiscono (%d)" % bonus)


func _all_out() -> int:
	_duel._add_charge(1000.0)
	var before: int = _duel._boss_hp
	_duel.on_all_out_chosen()
	_settle()
	return before - _duel._boss_hp


func _check_leader() -> void:
	var hits: PackedInt32Array = []
	for on: bool in [false, true]:
		_four("cervo", ["signatures/velvet_rub"], Effect.RINGLEADER if on else Effect.NONE, 3, [], [], true, [load("res://data/types/earth.tres")] as Array[TypeData])
		var before: float = _duel._stagger
		var told: int = 0
		_duel._add_charge(1000.0)
		told = _duel.all_out_damage()
		hits.append(_all_out())
		_same([hits[-1], _boss_states().has(S.WEAKENED), _duel._stagger > before], [told, on, on], "l'All-Out: quello che promette%s" % (", lo indebolisce e lo avvicina alla caduta" if on else " e basta"))
	_check(hits[1] > hits[0], "il boss è debole alla Natura: fa di più (%s)" % [hits])


func _check_kickoff() -> void:
	for on: bool in [false, true]:
		_four("cervo", ["body/hoist"], Effect.KICKOFF if on else Effect.NONE)
		_duel._add_stagger(_duel._stagger_max - 1)
		var before: int = _duel._boss_hp
		_use(0, 1)
		_same(_duel._down, true, "Hoist lo manda a terra")
		_check((_duel._boss_hp < before) == on, "i compagni gli saltano addosso" if on else "senza la passiva no")
		_same([_duel._acted[1], _duel._acted[2], _duel._actor != 0], [0, 0, true], "e devono ancora agire")
	_four("cervo", ["body/hoist"], Effect.KICKOFF)
	_duel._add_stagger(_duel._stagger_max - 1)
	_duel._add_stagger()
	_same(_duel._passives._called.size(), 0, "se cade per altro nessuno è chiamato")


func _check_hoist() -> void:
	_four("cervo", ["body/hoist"])
	var before: Array = [_duel._stagger, _duel._boss_hp]
	_use(0, 1)
	_same([_duel._stagger, _duel._boss_hp], [before[0] + 2, before[1]], "due passi verso la caduta, senza danno")
	_same(_duel._moves.prepared[0].display_name, "spiazzato", "e resta spiazzato")
	_to_attack()
	_same(_duel._help.rows(0)[1].usable, false, "in difesa non si usa")


# --- Scoiattolo ---

func _check_coat() -> void:
	_four("scoiattolo", ["signatures/hair_trigger", "signatures/updraft_glide"], Effect.NONE, 3, [_opener("distratto")])
	_use(0, 0)
	_same(_held(), 1, "una ogni volta che agisce")
	_pass_round()
	_same(_held(), 1, "stando fermo niente")
	_use(0, 2)
	_same([_held(), _boss_states().has(S.CONFUSED)], [3, true], "due con Updraft Glide, che confonde il boss")
	_pass_round()
	_use(1, 1)
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.CHARGED)], [told, 0, true], "Hair Trigger preparata: quello che promette, le spende e lascia il boss carico")
	_four("scoiattolo", ["signatures/hair_trigger"])
	_duel._moves.lines.gain(0, 2)
	_use(0, 1)
	_same(_held(), 3, "non preparata non le spende, e ne prende una")
	var struck: PackedInt32Array = []
	for coat: int in [0, 4]:
		_four("scoiattolo", ["signatures/hair_trigger"])
		_duel._moves.lines.gain(0, coat)
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var boss: int = _duel._boss_hp
		_step_in(1)
		struck.append(boss - _duel._boss_hp)
		_same(_held(), 0, "in difesa con %d: le spende tutte" % coat)
	_check(struck[1] > struck[0] * 3, "e più pelo, più scossa (%s)" % [struck])


func _check_rub() -> void:
	for on: bool in [false, true]:
		_four("scoiattolo", ["signatures/hair_trigger"], Effect.RUBS_ALL if on else Effect.NONE, 3, [_file("common/buca")])
		_use(1, 1)
		_same(_said(0, 0).contains("pelo in più"), on, "la carta lo dice solo con la passiva")
		_use(0, 0)
		_same(_held(), 2 if on else 1, "con una buca in campo: %d" % (2 if on else 1))
		_boss_states().consume(S.CHARGED)
		_one_attack(null, 1, 10)
		_to_attack()
		_same(_boss_states().has(S.CHARGED), on, "e scattando lascia il boss carico" if on else "e scattando non lascia niente")
	_four("scoiattolo", ["signatures/hair_trigger"], Effect.RUBS_ALL)
	_use(0, 0)
	_same(_held(), 1, "senza niente in campo una sola")


func _check_trigger() -> void:
	for on: bool in [false, true]:
		_four("scoiattolo", ["signatures/hair_trigger"], Effect.EASY_TRIGGER if on else Effect.NONE)
		_duel.chart = load("res://data/types/chart.tres")
		_duel._set_mark(load("res://data/types/water.tres"), 1)
		_duel._add_focus(-1000.0)
		_duel._actor = 0
		_duel._offer()
		_same((_last("choices_offered")[7] as PackedStringArray)[0] != "", on, "la carta dell'attacco base dice la reazione solo con la passiva")
		var before: int = (_events.get("reaction_triggered", []) as Array).size()
		_use(0, 0)
		_same([(_events.get("reaction_triggered", []) as Array).size() - before, _duel._focus > 0.0], [1 if on else 0, true], "fa la reazione, e ridà Focus" if on else "senza la passiva lascia solo il segno")


func _check_encore() -> void:
	for on: bool in [false, true]:
		_four("scoiattolo", ["signatures/hair_trigger"], Effect.SECOND_HALF if on else Effect.NONE)
		_use(0, 0)
		_same(_duel._can_act(0), false, "ha agito")
		_all_out()
		_same(_duel._can_act(0), on, "dopo l'All-Out può farlo ancora" if on else "senza la passiva no")
		if on:
			_use(0, 0)
			_same(_duel._can_act(0), false, "una volta sola")
	_four("scoiattolo", ["signatures/hair_trigger"], Effect.SECOND_HALF)
	_all_out()
	_use(0, 0)
	_same(_duel._can_act(0), false, "se non aveva ancora agito, agisce una volta come sempre")


# --- Clamidosauro ---

func _check_frill() -> void:
	_four("clamidosauro", ["signatures/frill_fright", "air/wind_shear", "signatures/corona_dash"])
	_same([_held(), _duel._lines.maximum(0)], [0, 1], "si comincia chiuso")
	var shut: int = _promised(0, 2)
	_use(0, 1)
	_same([_held(), _boss_states().has(DuelStates.STUNNED)], [1, true], "Frill Fright apre il collare e fa saltare un attacco al boss")
	_to_attack()
	_check(not _duel._help.can(0), "a collare aperto non può difendere")
	_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "collare aperto", "e si legge sulla sua casella")
	_next_round()
	_same(_held(), 1, "nel giro dopo è ancora aperto")
	_check(absf(_promised(0, 2) / float(shut) - 1.4) < 0.05, "le sue mosse fanno il 40%% in più (%s)" % [[_promised(0, 2), shut]])
	_to_attack()
	_same(_held(), 0, "alla fine del turno si chiude")
	_four("clamidosauro", ["signatures/frill_fright"])
	_taken(0, 60, 1)
	_same(_held(), 1, "se il boss lo ferisce si apre da solo")
	_to_attack()
	_same(_held(), 0, "e si chiude alla fine del giro dopo")
	_four("clamidosauro", ["signatures/frill_fright"])
	var full: float = _taken(0)
	_four("clamidosauro", ["signatures/frill_fright"])
	_one_attack(null, 1, 60)
	_wait_help(0, 2)
	var life: float = _duel._life[1]
	_step_in(1)
	_check(absf((life - _duel._life[1]) / full - 0.45) < 0.05, "in difesa toglie il 55%% (%s)" % [[life - _duel._life[1], full]])
	_same(_held(), 1, "e resta aperto")


func _check_corona() -> void:
	var burned: PackedInt32Array = []
	for open: bool in [false, true]:
		_four("clamidosauro", ["signatures/corona_dash"])
		if open:
			_duel._moves.lines.gain(0, 1)
		_check(_note(0, 1).contains("collare aperto" if open else "collare chiuso"), "la carta dice com'è il collare (%s)" % _note(0, 1))
		_use(0, 1)
		_same(_held(), 0, "dopo è chiuso")
		var trap: DuelMoves.Placed = _duel._moves.every_trap()[0]
		burned.append(_duel._moves._damage_of(trap, trap.damage))
		_one_attack(null, 1, 10)
		var before: int = _duel._boss_hp
		_to_attack()
		_same([before - _duel._boss_hp, _boss_states().has(S.BURN)], [burned[-1], true], "il boss attacca, e attraversa il fuoco")
		_next_round()
		_check(not _duel._moves.every_trap().is_empty(), "l'anello c'è ancora")
		_pass_round()
		_same(_duel._moves.every_trap().size(), 0, "dopo due turni no")
	_check(burned[1] > burned[0] * 1.45, "col collare aperto brucia di più (%s)" % [burned])


func _check_carry() -> void:
	for on: bool in [false, true]:
		_four("clamidosauro", ["air/wind_shear"], Effect.CARRIES_AROUND if on else Effect.NONE)
		_duel._moves.lines.gain(0, 1)
		_duel._states.apply(S.BURN, 1)
		_duel._states.burn_turns = 1
		_same(_said(0, 0).contains("gli stati ripartono"), on, "la carta lo dice solo con la passiva")
		_use(0, 0)
		_same(_duel._states.burn_turns > 1, on, "la bruciatura ricomincia" if on else "senza la passiva no")
		if on:
			_duel._states.burn_turns = 1
			_duel._passives._carry_around(0)
			_same(_duel._states.burn_turns, 1, "una volta sola per stato")
	_four("clamidosauro", ["air/wind_shear"], Effect.CARRIES_AROUND)
	_duel._states.apply(S.BURN, 1)
	_duel._states.burn_turns = 1
	_use(0, 0)
	_same(_duel._states.burn_turns, 1, "a collare chiuso no")


func _check_rude() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("clamidosauro", ["signatures/frill_fright"], Effect.RUDE_AWAKENING if case[0] else Effect.NONE)
		if case[1]:
			_use(0, 1)
		_pass_round()
		_same(_boss_states().has(S.UNBALANCED), case[0] and case[1], "passiva %s, attacco saltato %s" % ["sì" if case[0] else "no", "sì" if case[1] else "no"])


func _check_chameleon() -> void:
	var own: TypeData = _file("air/wind_shear").type
	for on: bool in [false, true]:
		_four("clamidosauro", ["air/wind_shear"], Effect.CHAMELEON if on else Effect.NONE, 3, [_strike(LIGHTNING, func(_data: DuelMoveData) -> void: pass)])
		_same(_duel._setup.fighters[0].moves[0].type, own, "all'inizio del giro è del suo elemento")
		_use(1, 1)
		_same(_duel._setup.fighters[0].moves[0].type, LIGHTNING if on else own, "dopo il compagno è di Fulmine" if on else "senza la passiva resta la sua")
		_same(_said(0, 1).contains("è di Fulmine"), on, "e la carta lo dice")
		_use(0, 1)
		_pass_round()
		_same(_duel._setup.fighters[0].moves[0].type, own, "al giro dopo torna sua")

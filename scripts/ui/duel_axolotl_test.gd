extends "res://scripts/ui/duel_ram_test.gd"
## Prova dell'axolotl nel duello (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): scenes/tests/test_duel_axolotl.tscn. Le branchie, Spare Gill, Gill Tide anche in
## difesa, le tre passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const AXO: String = "axolotl"
const TUFT: String = "signatures/spare_gill"
const TIDE: String = "signatures/gill_tide"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Branchie", _check_gills)
	_group("Spare Gill", _check_tuft)
	_group("Gill Tide", _check_tide)
	_group("In difesa", _check_wave)
	_group("Trapianto", _check_graft)
	_group("Compagnone", _check_mate)
	_group("Come nuovo", _check_renewed)
	_group("Elementi", _check_both)
	print("L'axolotl nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# L'axolotl con Spare Gill (1), Gill Tide (2) e Miasma (3); il furetto con Flare (1), Lecca ferite
# (2), Riparo (3) e Incoraggia (4); la medusa con Ripple (1).
func _axo(effect: Effect = Effect.NONE, gills: int = 5, stage: int = 3) -> void:
	var moves: Array = [TUFT, TIDE, "corruption/miasma"].map(func(name: String) -> TechniqueData: return _file(name))
	var helps: Array = ["fire/flare", "common/lecca_ferite", "common/riparo", "common/incoraggia"].map(func(name: String) -> TechniqueData: return _file(name))
	_play([_with(AXO, effect, moves, stage), _plain(FURETTO, helps), _plain("medusa_ciclope", [_file("water/ripple")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, gills - 5)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


func _gills() -> int:
	return _duel._moves.lines.value(0)


# Quello che la passiva dell'axolotl aggiunge alla voce.
func _passive_said(choice: int) -> String:
	return _duel._passives.boost_text(0, choice, _duel._moves.version_of(_duel._setup.fighters[0].moves[choice - 1]), 0.0)


func _life_share(i: int) -> float:
	return _duel._life[i] / _duel._max_life[i]


# La mossa choice di who, data a target (0 = il domatore, i+1 = il mostro i).
func _aid(who: int, choice: int, target: int) -> int:
	var before: int = _duel._boss_hp
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	if _duel._state == State.TARGETING:
		_duel.on_support_target_chosen(target)
	_settle()
	return before - _duel._boss_hp


func _check_gills() -> void:
	_axo()
	_same(_gills(), 5, "si comincia con cinque")
	var base: PackedInt32Array = []
	for gills: int in [0, 5]:
		_axo(Effect.NONE, gills)
		base.append(_use(0, 0))
		_same(_gills(), gills, "l'attacco base non ne spende")
	_check(absf(base[1] / float(base[0]) - 1.5) < 0.05, "con cinque fa la metà in più (%s)" % [base])
	_axo(Effect.NONE, 2)
	var seen: PackedInt32Array = []
	for k: int in 4:
		_pass_round()
		seen.append(_gills())
	_same(Array(seen), [2, 3, 3, 4], "ne ricresce una ogni due giri")


func _check_tuft() -> void:
	_axo()
	_duel._moves.lines.spend(0)
	_check(not _duel._usable(_duel._setup.fighters[0], 1) and _note(0, 1).contains("serve"), "senza branchie non si può usare (%s)" % _note(0, 1))
	_axo()
	var stagger: int = _duel._stagger
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _gills(), _boss_states().has(S.CORRUPTED), _duel._stagger - stagger], [told, 4, true, 1], "fa quello che promette, spende una branchia, corrompe, e un passo di Squilibrio")
	_check(not _duel.is_tired(0), "e non si riposa")
	_check(_duel._moves.prepared[0] != null and _duel._moves.prepared[0].display_name == "logorato", "prepara: logorato")
	var lost: PackedInt32Array = []
	for k: int in 3:
		var before: int = _duel._boss_hp
		_pass_round()
		lost.append(before - _duel._boss_hp)
	_check(lost[0] > 0 and lost[1] > 0 and lost[2] == 0, "il ciuffo morde per altri due turni (%s)" % [lost])


func _check_tide() -> void:
	var shares: PackedFloat32Array = []
	for gills: int in [5, 1]:
		_axo(Effect.NONE, gills)
		_duel._life[2] = _duel._max_life[2] * 0.2
		var told: String = _note(0, 2)
		var boss: int = _duel._boss_hp
		_aid(0, 2, 3)
		shares.append(_life_share(2) - 0.2)
		_check(told.contains("cura %d%%" % roundi(shares[-1] * 100.0)), "con %d branchie cura quello che dice (%s)" % [gills, told])
		_same([_gills(), _duel._boss_hp, _boss_states().has(S.SLOW), _duel.is_tired(0)], [5, boss, true, true], "poi tornano tutte; il boss rallenta, senza ferirsi; e lui si riposa")
	_check(shares[1] > shares[0] * 2.5, "meno ne ha, più cura (%s)" % [shares])
	_axo(Effect.NONE, 3)
	_duel._life[2] = 0.0
	_duel._fighter_down[2] = 1
	_aid(0, 2, 3)
	_check(_duel._life[2] > 0.0, "rialza chi è a terra")
	_axo()
	_check(not _duel._usable(_duel._setup.fighters[0], 2), "tutti sani e branchie piene: non serve")
	_axo(Effect.NONE, 2)
	_check(_duel._usable(_duel._setup.fighters[0], 2), "tutti sani ma branchie mancanti: serve a farle ricrescere")


func _check_wave() -> void:
	var healed: PackedFloat32Array = []
	for gills: int in [5, 1]:
		_axo(Effect.NONE, gills)
		_duel._life[1] = _duel._max_life[1] * 0.5
		_one_attack(null, 1, 40)
		_wait_help(0, 2)
		var row: DuelInterventions.Row = _duel._help.rows(0).filter(func(one: DuelInterventions.Row) -> bool: return one.title == "Gill Tide")[0]
		var out: DuelInterventions.Outcome = _duel._help.predict(_duel._help.plan_of(0, 2))
		var due: float = _duel._life[1] - (out.losses.get(2, 0) as int) + (out.heals.get(2, 0) as int)
		_step_in(2)
		_check(absf(_duel._life[1] - due) < 1.5, "con %d branchie finisce come dice (%s)" % [gills, row.text])
		healed.append(out.heals.get(2, 0) as int)
		_same(_gills(), gills, "le branchie restano")
	_check(healed[1] > healed[0] * 2.0, "meno ne ha, più cura (%s)" % [healed])
	_axo()
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_check(_duel._help.rows(0).all(func(row: DuelInterventions.Row) -> bool: return row.title != "Spare Gill" or not row.usable), "Spare Gill non si usa in difesa")


func _check_graft() -> void:
	for on: bool in [true, false]:
		_axo(Effect.GRAFT if on else Effect.NONE)
		_same(_passive_said(1).contains("un ciuffo anche"), on, "la carta (%s)" % _passive_said(1))
		_use(0, 1)
		_duel._moves.states.consume(S.CORRUPTED)
		_same(_note(1, 1).contains("ciuffo: anche corrotto"), on, "la carta del compagno (%s)" % _note(1, 1))
		_use(1, 1)
		_same(_boss_states().has(S.CORRUPTED), on, "la mossa del compagno lascia il corrotto" if on else "senza la passiva no")
		_check(_duel._moves.graft == null, "una volta sola")


func _check_mate() -> void:
	for on: bool in [true, false]:
		var effect: Effect = Effect.GOOD_MATE if on else Effect.NONE
		_axo(effect)
		for i: int in 3:
			_duel._life[i] = _duel._max_life[i] * [0.4, 0.6, 0.3][i]
		_aid(1, 2, 1)
		_check(_life_share(0) > 0.45 and (_life_share(2) > 0.35) == on and absf(_life_share(1) - 0.6) < 0.01, ("la cura va anche al compagno messo peggio" if on else "senza la passiva solo a lui") + " (%s)" % [[_life_share(0), _life_share(1), _life_share(2)]])
		if on:
			_check(absf((_life_share(2) - 0.3) - (_life_share(0) - 0.4)) < 0.01, "e intera")
		_axo(effect)
		_duel._life[2] *= 0.5
		_aid(1, 3, 1)
		_same([_duel._help.soak[1] > 0.0, _duel._help.soak[3] > 0.0], [true, on], "lo scudo" + ("" if on else ": solo a lui"))
		_axo(effect)
		_duel._life[2] *= 0.5
		_aid(1, 4, 1)
		_same([_duel._moves.cheers[0] > 0.0, _duel._moves.cheers[2] > 0.0, _duel._moves.cheers[1] > 0.0], [true, on, false], "l'aiuto" + (", e mai a chi lo dà" if on else ": solo a lui"))
		# In difesa: la carta lo dice, e succede.
		_axo(effect)
		_duel._life[0] = _duel._max_life[0] * 0.5
		_duel._life[2] = _duel._max_life[2] * 0.3
		_one_attack(null, 1, 10)
		_wait_help(1, 1)
		var made: DuelInterventions.Plan = _duel._help.plan_of(1, 3)
		var out: DuelInterventions.Outcome = _duel._help.predict(made)
		_same(out.heals.has(3) or out.shields.has(3), on, "in difesa la previsione conta anche il compagno (%s, %s)" % [out.heals, out.shields])
		var life: float = _duel._life[2]
		var soaked: float = _duel._help.soak[3]
		_duel._helper = 1
		_step_in(3)
		_check(absf(_duel._life[2] - life - (out.heals.get(3, 0) as int)) < 1.5 and absf(_duel._help.soak[3] - soaked - (out.shields.get(3, 0) as int)) < 1.5, "e finisce così (%s)" % [[_duel._life[2] - life, _duel._help.soak[3] - soaked]])
	# Quello che si dà da solo resta suo.
	_axo(Effect.GOOD_MATE, 2)
	_duel._life[0] = _duel._max_life[0] * 0.4
	_duel._life[2] = _duel._max_life[2] * 0.3
	_aid(0, 2, 1)
	_check(_life_share(0) > 0.45 and absf(_life_share(2) - 0.3) < 0.01, "la cura che si dà da solo resta sua")


func _check_renewed() -> void:
	for on: bool in [true, false]:
		_axo(Effect.LIKE_NEW if on else Effect.NONE, 2)
		_duel._rest[Vector2i(1, 1)] = _duel._round + 1
		_same(_passive_said(2).contains("non riposano più"), on, "la carta (%s)" % _passive_said(2))
		_aid(0, 2, 0)
		_same([_duel.is_tired(1), _duel.is_tired(0)], [not on, true], "i compagni non riposano più, lui sì" if on else "senza la passiva restano stanchi")
	_axo(Effect.LIKE_NEW, 5, 1)
	_same(_duel._passives.of(0), null, "allo stadio 1 non fa ancora niente")


func _check_both() -> void:
	for stage: int in [1, 2]:
		_axo(Effect.NONE, 5, stage)
		_same(_duel._setup.fighters[0].elements().size(), stage, "stadio %d: quanti elementi si difendono" % stage)

extends "res://scripts/ui/duel_moth_test.gd"
## Prova del leone nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_lion.tscn. I semi, i denti di leone, Make a Wish, Lion's Tooth, le tre passive, e che la
## carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const LION: String = "leone"
const NAMES: PackedStringArray = ["signatures/make_a_wish", "signatures/lions_tooth", "air/wind_shear", "nature/thorn_volley", "common/assalto", "air/sirocco"]
const WISH: int = 1
const TOOTH: int = 2
const SHEAR: int = 3
const THORNS: int = 4


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Semi", _check_seeds)
	_group("Prato", _check_meadow)
	_group("Make a Wish", _check_wish)
	_group("Lion's Tooth", _check_tooth)
	_group("Basta un soffio", _check_breath)
	_group("Entrata di scena", _check_entrance)
	_group("Collezionista", _check_three)
	print("Il leone nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il leone con le sue mosse; accanto il furetto con Assalto (1), Wind Shear (2) e Spallata (3), e la
# medusa. Senza incastri, classi, reazioni.
func _lion(effect: Effect = Effect.NONE, seeds: int = 0) -> void:
	var mates: Array = ["common/assalto", "air/wind_shear", "common/spallata"].map(_file)
	_play([_with(LION, effect, Array(NAMES).map(_file)), _plain(FURETTO, mates), _plain("medusa_ciclope", mates)], "stratega", [], _bare)
	_quiet(seeds)


func _bare(config: DuelConfig) -> void:
	config.preparations = true
	config.class_rules = false
	config.interlocks = null


func _quiet(seeds: int) -> void:
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.spend(0)
	_duel._moves.lines.gain(0, seeds)
	_one_attack(null, 1, 5)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


func _held() -> int:
	return _duel._moves.lines.value(0)


func _sown() -> int:
	var seeds: Array = _duel._moves.seeds()
	return 0 if seeds.is_empty() else (seeds[0] as DuelMoves.Placed).count


func _flowers() -> int:
	return _duel._moves.flowers


func _promised(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _until_free() -> void:
	for k: int in 6000:
		if _duel._state == State.CHOOSING:
			return
		_duel.advance(STEP)


func _check_seeds() -> void:
	_lion()
	_same([_held(), _duel._moves.lines.maximum(0)], [0, 5], "si comincia senza semi, al massimo cinque")
	_check(_note(0, SHEAR).find("pianta un seme") < 0, "senza semi la carta non lo dice (%s)" % _note(0, SHEAR))
	_use(0, SHEAR)
	_same(_sown(), 0, "senza semi non pianta niente")
	_pass_round()
	_same(_held(), 1, "un seme a ogni giro")
	_check(_note(0, SHEAR).contains("pianta un seme"), "adesso la carta lo dice (%s)" % _note(0, SHEAR))
	var told: int = _promised(0, SHEAR)
	_same([_use(0, SHEAR), _sown(), _held()], [told, 1, 0], "la mossa fa quello che promette, spende il seme e lo pianta")
	_check((_duel._moves.waiting() as Array).any(func(line: String) -> bool: return line.contains("germogliano")), "il seme che aspetta si legge (%s)" % [_duel._moves.waiting()])
	var life: float = _duel._boss_hp
	_pass_round()
	_check(_duel._boss_hp < life and _sown() == 0 and _flowers() == 1, "al giro dopo ferisce e lascia un fiore (%d)" % [life - _duel._boss_hp])
	_check((_duel._moves.waiting() as Array).any(func(line: String) -> bool: return line.contains("denti di leone")), "anche il fiore si legge (%s)" % [_duel._moves.waiting()])
	_lion(Effect.NONE, 3)
	_use(0, THORNS)
	_same([_sown(), _held()], [0, 3], "una mossa di Natura non semina")


func _check_meadow() -> void:
	_lion()
	var before: int = _duel._moves.things_on_boss()
	_duel._moves._set_flowers(4)
	_same(_duel._moves.things_on_boss() - before, 1, "tutto il prato è una cosa sola")
	_lion(Effect.NONE, 5)
	_duel._moves._set_flowers(3)
	_use(0, WISH)
	_pass_round()
	_same(_flowers(), 5, "al massimo cinque fiori")


func _check_wish() -> void:
	var hurts: Array = []
	for seeds: int in [3, 5]:
		_lion(Effect.NONE, seeds)
		_duel._tamer_hp = _duel._tamer_max_hp / 2
		_same(_use(0, WISH), 0, "al lancio non ferisce")
		_same([_held(), _sown(), _boss_states().has(S.CONFUSED)], [0, seeds, true], "%d semi piantati, boss confuso" % seeds)
		var share: float = float(_duel._tamer_hp) / _duel._tamer_max_hp - 0.5
		_check(share > 0.05 if seeds == 5 else is_zero_approx(share), "a criniera piena cura il domatore" if seeds == 5 else "se no non cura (%.2f)" % share)
		_check(_duel._moves.has_prepared(0), "e prepara")
		var sprouted: Array = []
		_duel.boss_state_damage.connect(func(title: String, damage: int) -> void: sprouted.append([title, damage]))
		_pass_round()
		hurts.append(sprouted)
	_check(hurts[0][-1][0] == "Semi" and absf(hurts[1][-1][1] / float(hurts[0][-1][1]) - 5.0 / 3.0) < 0.05, "un colpo per ogni seme (%s)" % [hurts])
	_lion()
	_same(_duel._moves.wasted_reason(0, _duel._version(_duel._setup.fighters[0], WISH)) != "", true, "senza semi non si può usare")
	# In difesa: il colpo fa poco più della metà, e spende un seme solo.
	var takes: PackedFloat32Array = []
	for step: bool in [false, true]:
		_lion(Effect.NONE, 2)
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var life: float = _duel._life[1]
		var held: int = _held()
		if step:
			_step_in(WISH)
			_same(_held(), held, "in difesa ne spende uno (e uno torna col giro)")
		else:
			_duel.on_action_chosen(0)
			_until_free()
		takes.append(life - _duel._life[1])
	_check(absf(takes[1] / takes[0] - 0.55) < 0.03, "in difesa: −45%% (%s)" % [takes])


func _check_tooth() -> void:
	_lion()
	_check(_duel._moves.wasted_reason(0, _duel._version(_duel._setup.fighters[0], TOOTH)).contains("dente di leone"), "senza fiori non si può usare")
	var single: int = 0
	for ready: bool in [false, true]:
		_lion()
		_duel._moves._set_flowers(4)
		if ready:
			_duel._moves.prepared[1] = _file(NAMES[TOOTH - 1]).duel.opening
			_duel._offer()
		var told: int = _promised(0, TOOTH)
		var note: String = _note(0, TOOTH)
		var lost: int = _use(0, TOOTH)
		_same(lost, told, "fa quello che promette (%s)" % note)
		_check(_boss_states().has(S.WEAKENED), "il boss è indebolito")
		_same(_flowers(), 0 if ready else 4, "i fiori spariscono" if ready else "un morso solo, e i fiori restano")
		if ready:
			_check(lost > single * 4, "preparata: un morso per fiore, più la chiusura (%d e %d)" % [single, lost])
		single = lost
	_same((_duel._rest.get(Vector2i(0, TOOTH), 0) as int) > _duel._round, true, "poi riposa un giro")


func _check_breath() -> void:
	for on: bool in [false, true]:
		for choice: int in [1, 2]:
			_lion(Effect.ONE_BREATH if on else Effect.NONE, 3)
			_use(0, WISH)
			var told: int = _promised(1, choice)
			var lost: int = _use(1, choice)
			var blew: bool = on and choice == 2
			_same([_sown(), _flowers()], [0, 3] if blew else [3, 0], "l'Aria del furetto li fa germogliare subito" if blew else "senza la passiva no" if not on else "Assalto no")
			_same(lost > told, blew, "e feriscono in più" if blew else "niente danno in più")
	_lion(Effect.ONE_BREATH, 1)
	_use(0, SHEAR)
	_same(_sown(), 1, "la sua stessa mossa no")


func _check_entrance() -> void:
	for on: bool in [false, true]:
		var lion: DuelFighter = _with(LION, Effect.STAGE_ENTRY if on else Effect.NONE, Array(NAMES).map(_file))
		var mates: Array = ["common/assalto"].map(_file)
		_play([_plain(FURETTO, mates), _plain("medusa_ciclope", mates), _plain("talpa_geode", mates)], "stratega", [lion], _bare)
		_quiet(0)
		var actions: int = _duel._actions_left - 1
		var held: int = _held()
		_order(DuelOrderData.Kind.SWAP)
		if _duel._state != State.TARGETING:
			_duel.on_action_chosen(0)
		_duel.on_support_target_chosen(1)
		_until_free()
		_same([_sown(), _boss_states().has(S.CONFUSED)], [5, true] if on else [0, false], "entra e fa subito Make a Wish, come con cinque semi" if on else "senza la passiva no")
		_same([_held(), _duel._can_act(0), _duel._actions_left], [held, true, actions], "costa solo il cambio, coi semi di prima, e può ancora agire")


func _check_three() -> void:
	for on: bool in [false, true]:
		_lion(Effect.COLLECTOR if on else Effect.NONE, 2)
		_boss_states().apply(S.BURN, 3)
		_boss_states().apply(S.WEAKENED, 3)
		_duel._passives.settle_states()
		var before: int = _duel._stagger
		_use(0, WISH)
		_same(_duel._stagger - before, 1 if on else 0, "il terzo stato lo avvicina alla caduta" if on else "senza la passiva no")
		if on:
			before = _duel._stagger
			_boss_states().apply(S.CORRUPTED, 3)
			_duel._passives.settle_states()
			_same(_duel._stagger, before, "una volta sola, finché non cade")

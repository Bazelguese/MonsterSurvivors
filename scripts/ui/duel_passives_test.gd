extends "res://scripts/ui/duel_orders_test.gd"
## Prova delle passive dei mostri nel duello (docs/PIANO_PASSIVE.md, passo P2):
## scenes/tests/test_duel_passives.tscn. Sistema vero, senza scena, cogli attrezzi della
## prova degli ordini. Un gruppo per passiva, più i dati e tanti duelli a caso.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const Effect = PassiveData.Effect
const S = TypeData.ElementState
const FURETTO: String = "furetto_mascherato"
const COLIBRI: String = "colibri_vortice"
const TARTARUGA: String = "tartaruga_cyborg"
const TASSO: String = "tasso_occhi"
const ALL: PackedStringArray = [FURETTO, MEDUSA, TALPA, LUMACA, COLIBRI, LEMURE, TARTARUGA, TASSO, "falena", "scarabeo", "barracuda", "sfinge"]

var _outside: Array[DuelFighter] = []
var _lightning: TypeData = load("res://data/types/lightning.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_passive_data)
	_group("Lama rovente", _check_hot_blade)
	_group("Battistrada", _check_forerunner)
	_group("Assolo", _check_solo)
	_group("Angelo custode", _check_angel)
	_group("Niente sprechi", _check_no_waste)
	_group("Doppia traccia", _check_double_mark)
	_group("Tana comune", _check_burrow)
	_group("Atterraggio", _check_landing)
	_group("Imboscata", _check_ambush)
	_group("Radici", _check_roots)
	_group("Custode", _check_keeper)
	_group("Terra fertile", _check_fertile)
	_group("In formazione", _check_formation)
	_group("Fuori tiro", _check_out_of_sight)
	_group("Puntiglio", _check_stubborn)
	_group("Occhio", _check_storm_eye)
	_group("Valigia", _check_packed_bag)
	_group("Dormiglione", _check_sleeper)
	_group("Pesca", _check_trawl)
	_group("Provocatore", _check_taunter)
	_group("Ghiotto", _check_glutton)
	_group("Mangia tutto", _check_scavenger)
	_group("Rimbalzo", _check_rebound)
	_group("Debito", _check_debt)
	_group("A terra", _check_fallen)
	_group("Spente", _check_switch)
	_group("Partita", _check_gate)
	_group("A caso", _check_random)
	print("Passive nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

func _passive_of(effect: Effect) -> PassiveData:
	for title: String in ALL:
		for passive: PassiveData in (load("res://data/monsters/%s.tres" % title) as MonsterData).all_passives():
			if passive.effect == effect:
				return passive
	return null


# Un mostro con la passiva effect (allo stadio 3: funzionano tutte).
func _with(title: String, effect: Effect, moves: Array = [], stage: int = 3) -> DuelFighter:
	var fighter: DuelFighter = _fighter(title, moves)
	fighter.stage = stage
	fighter.max_life = 1000.0
	fighter.passive = _passive_of(effect) if effect != Effect.NONE else null
	return fighter


func _plain(title: String, moves: Array = [], stage: int = 3) -> DuelFighter:
	return _with(title, Effect.NONE, moves, stage)


func _play(fighters: Array, tamer: String = "stratega", outside: Array = [], tweak: Callable = Callable(), types: Array[TypeData] = []) -> void:
	_outside.assign(outside)
	_new_duel(fighters, tamer, types, 0.0, tweak)
	_duel._add_focus(200.0)


func _fill(setup: DuelSetup) -> void:
	setup.reserve = _outside


# Il boss fa un attacco solo a turno, di hits colpi da damage, di questo elemento.
func _one_attack(type: TypeData = null, hits: int = 1, damage: int = 10) -> void:
	var boss: BossData = _duel.boss.duplicate() as BossData
	var attack: BossAttackData = BossAttackData.new()
	attack.display_name = "Prova"
	attack.type = type
	attack.damage_per_hit = damage
	attack.ring_seconds = 0.1
	var delays: PackedFloat32Array = PackedFloat32Array()
	for k: int in hits:
		delays.append(0.2)
	attack.hit_delays = delays
	boss.attacks = [attack] as Array[BossAttackData]
	boss.body = boss.body.duplicate() as BossBodyData
	boss.body.attacks = [] as Array[BossAttackData]
	boss.special = null
	boss.rule = null
	_duel.boss = boss
	_duel.config.attacks_per_turn = 1
	_duel.config.attacks_low_hp = 1


# Passa al boss con quello che resta.
func _pass() -> void:
	_duel.on_fighter_picked(_tamer())
	for k: int in _rows().size():
		if _rows()[k].order == null:
			_duel.on_action_chosen(k)
			return


# Passa, e incassa tutto fino al prossimo turno.
func _pass_round() -> void:
	if _turn() == DuelSystem.Side.PLAYER and _duel._state in [State.CHOOSING, State.ORDERING]:
		_pass()
	_next_round()


# Va avanti fino a quando il boss aspetta che qualcuno intervenga (o al turno dopo).
func _to_attack() -> void:
	_pass()
	for k: int in 3000:
		if _duel._state in [State.INTERVENING, State.ENDED] or (_turn() == DuelSystem.Side.PLAYER and _duel._state == State.CHOOSING):
			return
		_duel.advance(STEP)


func _worked(effect: Effect) -> int:
	return (_events.get("passive_worked", []) as Array).filter(func(args: Array) -> bool: return args[1] != null and (args[1] as PassiveData).effect == effect).size()


func _said(who: int, choice: int) -> String:
	_duel._actor = who
	_duel._offer()
	return (_last("choice_boosts_offered")[0] as PackedStringArray)[choice]


func _boss_lost() -> float:
	return _duel._boss_max_hp - _duel._boss_hp


func _effect(kind: DuelMoveEffect.Kind, tweak: Callable = Callable(), turns: int = 2) -> TechniqueData:
	return _strike(_fire, func(data: DuelMoveData) -> void:
		data.damage = 0.0
		var effect: DuelMoveEffect = DuelMoveEffect.new()
		effect.kind = kind
		effect.turns = turns
		effect.count = 1
		if tweak.is_valid():
			tweak.call(effect)
		data.effects = [effect] as Array[DuelMoveEffect])


func _role(role: DuelMoveData.Role, opening: String) -> TechniqueData:
	return _strike(_fire, func(data: DuelMoveData) -> void:
		data.role = role
		data.opening = load("res://data/duel_openings/%s.tres" % opening))


func _knock_down() -> void:
	_duel._add_stagger(_duel._stagger_max)


# --- I controlli ---

func _check_passive_data() -> void:
	var seen: Array[int] = []
	var texts: bool = true
	for title: String in ALL:
		var all: Array[PassiveData] = (load("res://data/monsters/%s.tres" % title) as MonsterData).all_passives()
		_same(all.size(), 3, "%s: passive" % title)
		for passive: PassiveData in all:
			seen.append(passive.effect)
			texts = texts and not passive.duel_text.is_empty()
	seen.sort()
	_same(seen, range(1, Effect.size()), "ogni effetto è di un mostro solo")
	_check(texts, "ognuna dice cosa fa nel duello")


func _check_hot_blade() -> void:
	for full: bool in [false, true]:
		_play([_with(FURETTO, Effect.HOT_BLADE, [_strike(_water)]), _plain(TALPA)])
		_duel._lines.gain(0, 5 if full else 4)
		_same(_said(0, 1), "passiva: lascia la bruciatura" if full else "", "la carta, ardore %s" % ("pieno" if full else "quasi pieno"))
		_act(0, 1)
		_same(_duel._states.count(S.BURN), 1 if full else 0, "una mossa d'Acqua: bruciatura")
	_play([_with(FURETTO, Effect.HOT_BLADE), _plain(TALPA)])
	_duel._lines.gain(0, 5)
	_act(0, 0)
	_same(_duel._states.count(S.BURN), 1, "anche l'attacco base")


func _check_forerunner() -> void:
	var close: TechniqueData = _role(DuelMoveData.Role.CLOSE, "spiazzato")
	_play([_with(FURETTO, Effect.FORERUNNER, [_strike(_fire)]), _plain(TALPA, [close]), _plain(LEMURE, [close])])
	_same(_duel._moves.is_opened(1, close.duel), false, "prima la chiusura è chiusa")
	_act(0, 1)
	_check(_duel._moves.is_opened(1, close.duel) and _duel._moves.is_opened(2, close.duel), "dopo un attacco da vicino il boss è spiazzato per chi segue")
	_check(not _duel._moves.is_opened(0, close.duel), "ma non per lui")
	_check((_last("preparations_changed")[0] as Array).has(load("res://data/duel_openings/spiazzato.tres")), "e si vede accanto al boss")
	_act(1, 0)
	_same(_duel._moves.is_opened(2, close.duel), false, "vale solo per chi agisce subito dopo")
	_play([_with(FURETTO, Effect.FORERUNNER, ["metal/railshot"]), _plain(TALPA, [close])])
	_act(0, 1)
	_same(_duel._moves.is_opened(1, close.duel), false, "una mossa da lontano non apre niente")
	_pass_round()
	_act(0, 0)
	_pass_round()
	_same(_duel._moves.is_opened(1, close.duel), false, "a fine giro finisce")


func _check_solo() -> void:
	_play([_plain(TALPA), _with(FURETTO, Effect.SOLO, [_strike(_fire)]), _plain(LEMURE)])
	_act(1, 0)
	_check(_duel._can_act(0) and _duel._can_act(1) and _duel._can_act(2), "agito lui, può ancora agire chiunque, lui compreso")
	_same(_duel._actor, 0, "ma si propone prima chi non ha agito")
	_act(1, 0)
	_check(not _duel._can_act(0) and _duel._can_act(1) and not _duel._can_act(2), "alla seconda il giro è suo")
	_same(Array(_last("who_can_act_changed")[0]).slice(0, 3), [DuelSystem.SHUT_OUT, 1, DuelSystem.SHUT_OUT], "e gli altri lo sanno")
	_act(1, 0)
	_same(_duel._actions_left, 0, "tre azioni, tutte sue")
	_same(_count("action_resolved"), 3, "tre attacchi")
	_play([_plain(TALPA), _with(FURETTO, Effect.SOLO), _plain(LEMURE)])
	_act(1, 0)
	_act(0, 0)
	_check(not _duel._can_act(1), "se poi agisce un altro lui ha finito")
	_pass_round()
	_act(0, 0)
	_act(1, 0)
	_check(not _duel._can_act(1), "e se un altro ha agito prima, lui agisce una volta sola")


func _check_angel() -> void:
	_play([_with(MEDUSA, Effect.GUARDIAN_ANGEL), _plain(TALPA), _plain(LEMURE)])
	_same(_last("passive_tags_changed")[0], {0: "protetto"} as Dictionary[int, String], "all'inizio protegge il domatore")
	_check(_row(Kind.PROTECT).usable, "l'ordine in più c'è")
	_order(Kind.PROTECT)
	_same(Array(_last("support_targets_offered")[3]).slice(0, 4), [0, 0, 1, 1], "si sceglie fra i compagni")
	_duel.on_support_target_chosen(2)
	_settle()
	_same([_duel._actions_left, _duel._orders.given], [3, false], "non costa azioni né l'ordine del giro")
	_same(_last("passive_tags_changed")[0], {2: "protetto"} as Dictionary[int, String], "adesso protegge la talpa")
	_duel._drain(2, 5000, false)
	_check(_duel.is_fighter_down(2) and _duel.fighter_stage(0) == 3, "un altro compagno cade")
	_duel._drain(1, 5000, false)
	_check(not _duel.is_fighter_down(1) and _duel.fighter_life(1) >= 1.0, "la talpa resta in piedi con %d di vita" % _duel.fighter_life(1))
	_same(_duel.fighter_stage(0), 1, "e la medusa torna piccola")
	_same(_last("passive_tags_changed")[0], {} as Dictionary[int, String], "una volta sola")
	_check(not _row(Kind.PROTECT).usable, "l'ordine non serve più")
	# La previsione dell'intervento dice la stessa cosa, e il domatore senza medusa rischia.
	_play([_with(MEDUSA, Effect.GUARDIAN_ANGEL, [_effect(DuelMoveEffect.Kind.STATE)]), _plain(TALPA)], "cacciatore")
	_duel._passives.guard(2)
	_one_attack(null, 1, 100000)
	_duel._dealt_by[1] = 500.0
	_to_attack()
	var out: DuelInterventions.Outcome = _duel._help.predict(DuelInterventions.Plan.new())
	_same([_duel._target, Array(out.falls), out.rescuer], [1, [], 0], "sulla talpa: non cade, la salva la medusa")
	_duel._passives.guard(0)
	out = _duel._help.predict(DuelInterventions.Plan.new())
	_same([Array(out.falls), out.rescuer], [[2], -1], "se protegge il domatore la talpa cade")
	_play([_plain(MEDUSA), _plain(TALPA)], "cacciatore")
	_same(_index(Kind.PROTECT), -1, "senza la passiva l'ordine non c'è")


func _check_no_waste() -> void:
	var heal: TechniqueData = _effect(DuelMoveEffect.Kind.HEAL, func(e: DuelMoveEffect) -> void:
		e.amount = 0.3)
	for wise: bool in [false, true]:
		_play([_with(MEDUSA, Effect.NO_WASTE if wise else Effect.NONE, [heal]), _plain(TALPA)], "cacciatore")
		_duel.on_fighter_picked(0)
		_same(_duel._usable(_duel._setup.fighters[0], 1), wise, "curare chi è già pieno si può")
		if wise:
			_duel.on_action_chosen(1)
			_duel.on_support_target_chosen(2)
			_settle()
			_same(_duel._help.soak[2], minf(0.3, _duel.config.soak_max_share) * 1000.0, "tutta la cura diventa scudo")
	_play([_with(MEDUSA, Effect.NO_WASTE), _plain(TALPA)], "cacciatore")
	_duel._life[1] = 900.0
	_duel.heal_target(2, 0.3, false, 0)
	_same([_duel.fighter_life(1), _duel._help.soak[2]], [1000.0, 200.0], "a chi manca il 10%: 100 di vita e 200 di scudo")
	_duel.heal_target(1, 0.1, false, 1)
	_same(_duel._help.soak[1], 0.0, "la cura di un altro no")


func _check_double_mark() -> void:
	_play([_with(MEDUSA, Effect.DOUBLE_MARK), _plain(FURETTO, [_strike(_fire)]), _plain(LEMURE, [_strike(_lightning)])])
	_act(1, 0)
	_act(0, 0)
	_same([_duel._mark, _duel._second_mark], [_fire, _water], "attacco base del furetto, poi della medusa: due segni")
	_duel.on_fighter_picked(2)
	var told: String = (_last("choices_offered")[7] as PackedStringArray)[1]
	_check(told.contains(" e "), "la carta dice tutte e due le reazioni: %s" % told)
	_act(2, 1)
	_same(_count("reaction_triggered"), 2, "una mossa li fa reagire tutti e due")
	_same([_duel._mark, _duel._second_mark], [null, null], "e non resta niente")
	_play([_with(MEDUSA, Effect.DOUBLE_MARK), _plain(FURETTO, [_strike(_fire)]), _plain(LEMURE)])
	_act(0, 0)
	_act(2, 0)
	_same([_duel._mark, _duel._second_mark], [_lightning, _water], "in quest'ordine il segno d'Acqua si fa da parte e resta")
	_act(1, 1)
	_same(_count("reaction_triggered"), 2, "e reagiscono lo stesso")
	_play([_with(MEDUSA, Effect.DOUBLE_MARK, [_strike(_water)]), _plain(FURETTO), _plain(LEMURE)])
	_act(1, 0)
	_act(0, 1)
	_same(_count("reaction_triggered"), 1, "una mossa sua col segno di un altro reagisce come sempre")
	_play([_plain(MEDUSA), _plain(FURETTO), _plain(LEMURE)])
	_act(1, 0)
	_act(0, 0)
	_same([_duel._mark, _duel._second_mark], [_water, null], "senza la passiva l'ultimo segno copre l'altro")
	_play([_with(MEDUSA, Effect.DOUBLE_MARK), _plain(FURETTO), _plain(LEMURE)])
	_act(1, 0)
	_act(0, 0)
	_pass_round()
	_same([_duel._mark, _duel._second_mark], [_fire, _water], "durano fino al giro dopo")
	_pass_round()
	_same([_duel._mark, _duel._second_mark], [null, null], "poi finiscono insieme")


func _check_burrow() -> void:
	_play([_with(TALPA, Effect.SHARED_BURROW), _plain(FURETTO), _plain(LEMURE)])
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	_same(_duel._state, State.TARGETING, "scavando si sceglie chi portare")
	_same(Array(_last("support_targets_offered")[3]), [0, 1, 1, 1, 1], "sé stessa, o un compagno")
	_duel.on_support_target_chosen(2)
	_settle()
	_same([Array(_duel._under), _duel._can_act(1), _duel._can_act(2)], [[1, 1, 0], false, true], "sono giù in due, e il furetto non agisce")
	_check(not _duel._targetable(0) and not _duel._targetable(1), "il boss non può puntarli")
	_pass_round()
	_same(Array(_duel._under), [1, 0, 0], "il giro dopo il furetto risale, la talpa resta")
	_duel.on_fighter_picked(0)
	_duel._under[0] = 0
	_duel.on_action_chosen(1)
	_duel.on_support_target_chosen(1)
	_settle()
	_same([Array(_duel._under), _duel._can_act(1)], [[1, 0, 0], true], "scegliendo sé stessa scende da sola")
	_play([_with(TALPA, Effect.SHARED_BURROW), _plain(FURETTO)], "cacciatore")
	_act(1, 0)
	_act(0, 1)
	_same(Array(_duel._under), [1, 0], "chi ha già agito non può scendere: va giù da sola")


func _check_landing() -> void:
	_play([_with(TALPA, Effect.HEAVY_LANDING), _plain(FURETTO, [_strike(_fire)])], "cacciatore")
	_same(_duel._states.count(S.UNBALANCED), 1, "all'inizio il boss è sbilanciato")
	_act(1, 1)
	_same([_duel._states.count(S.UNBALANCED), _duel._stagger], [0, 1], "la prima mossa riempie lo Squilibrio")
	_play([_plain(LEMURE), _plain(FURETTO)], "cacciatore", [_with(TALPA, Effect.HEAVY_LANDING)])
	_same(_duel._states.count(S.UNBALANCED), 0, "dalla riserva no")
	_order(Kind.SWAP)
	if _duel._state != State.TARGETING:
		_duel.on_action_chosen(0)
	_duel.on_support_target_chosen(1)
	_settle()
	_same(_duel._states.count(S.UNBALANCED), 1, "ma appena entra sì")


func _check_ambush() -> void:
	var close: TechniqueData = _role(DuelMoveData.Role.CLOSE, "logorato")
	var linger: TechniqueData = _effect(DuelMoveEffect.Kind.LINGER, Callable(), 5)
	_play([_with(TALPA, Effect.AMBUSH, [close]), _plain(FURETTO, [linger])], "cacciatore")
	_pass_round()
	_same(Array(_duel._under), [0, 0], "senza niente in campo non si nasconde")
	_act(1, 1)
	_pass()
	_same(Array(_duel._under), [1, 0], "con qualcosa in campo, restando ferma, si nasconde")
	_next_round()
	_check(_duel._moves.is_opened(0, close.duel), "e trova il boss già preparato")
	_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "in agguato", "si legge sulla casella")
	_act(0, 1)
	_same(Array(_duel._under), [0, 0], "attaccando esce")
	_same(_duel._moves.is_opened(0, close.duel), false, "una volta sola")
	_pass()
	_same(Array(_duel._under), [0, 0], "se ha agito non si nasconde")


func _check_roots() -> void:
	var push: TechniqueData = _strike(_fire, func(data: DuelMoveData) -> void: data.push = 1)
	for notches: int in [2, 3]:
		_play([_with(LUMACA, Effect.DEEP_ROOTS), _plain(FURETTO, [push])], "cacciatore")
		_duel._lines.gain(0, notches)
		_act(1, 1)
		_same(_duel._moves.next_cut, 0.3 if notches == 3 else 0.0, "spinto con %d tacche di rovi: il prossimo attacco perde" % notches)
	_play([_with(LUMACA, Effect.DEEP_ROOTS, [push]), _plain(FURETTO)], "cacciatore")
	_duel._lines.gain(0, 5)
	_act(0, 1)
	_same(_duel._moves.next_cut, 0.0, "se spinge lei non conta")


func _check_keeper() -> void:
	var lasting: Callable = func(rests: bool, kind: DuelMoveEffect.Kind) -> int:
		_play([_with(LUMACA, Effect.KEEPER), _plain(FURETTO, [_effect(kind, func(e: DuelMoveEffect) -> void: e.damage = 5.0, 2)])], "cacciatore")
		_act(1, 1)
		for round_now: int in 12:
			if _duel._moves.placed.is_empty():
				return round_now
			if not rests:
				_act(0, 0)
			_pass_round()
		return 99
	for kind: Array in [[DuelMoveEffect.Kind.LINGER, "una mossa che resta"], [DuelMoveEffect.Kind.CREATURES, "le creature"], [DuelMoveEffect.Kind.RETURN, "un colpo che torna"]]:
		var usual: int = lasting.call(false, kind[0])
		_same([usual, lasting.call(true, kind[0])], [2, 4], "%s, se lei agisce e se sta ferma: giri" % kind[1])


func _check_fertile() -> void:
	_play([_with(LUMACA, Effect.FERTILE_GROUND), _plain(FURETTO), _plain(LEMURE)])
	_duel._lines.gain(0, 3)
	_act(1, 0)
	_act(2, 0)
	_act(0, 0)
	_events.erase("mark_changed")
	_pass_round()
	_same(_duel._mark, _lightning, "i rovi segnano con l'elemento dell'ultimo compagno, non col suo")
	_check(_worked(Effect.FERTILE_GROUND) >= 1, "e lo dice")
	_play([_with(LUMACA, Effect.FERTILE_GROUND), _plain(FURETTO), _plain(LEMURE)])
	_duel._lines.gain(0, 3)
	_pass_round()
	_same(_duel._mark, null, "se nessuno ha agito non segnano niente")


func _check_formation() -> void:
	_play([_with(COLIBRI, Effect.FORMATION), _plain(FURETTO, [_strike(_fire)]), _plain(LEMURE, ["metal/railshot"])])
	_act(1, 1)
	_same((_events["action_resolved"] as Array).map(func(args: Array) -> Array: return args.slice(0, 2)), [[1, 1], [0, 0]], "il furetto attacca, il colibrì lo segue")
	_same([_duel._actions_left, _duel._can_act(0), _duel._can_act(1)], [2, true, false], "gratis, e il colibrì può ancora agire")
	_same(_duel._lines.value(0), 1, "alimenta il battito")
	_act(2, 0)
	_same(_count("action_resolved"), 3, "una volta per giro")
	_play([_with(COLIBRI, Effect.FORMATION), _plain(FURETTO), _plain(LEMURE, ["metal/railshot"])])
	_act(2, 1)
	_same(_count("action_resolved"), 1, "a un colpo da lontano non va dietro")
	_act(0, 0)
	_same(_count("action_resolved"), 2, "e nemmeno a sé stesso")


func _check_out_of_sight() -> void:
	var hurt: DuelFighter = _with(COLIBRI, Effect.OUT_OF_SIGHT)
	hurt.life = 500.0
	_play([_plain(TALPA), _plain(LEMURE)], "cacciatore", [hurt])
	_same(_duel._bench.seats[0].life, 500.0, "entra con metà vita")
	_pass_round()
	_same(_duel._bench.seats[0].life, 650.0, "dopo un giro fuori: vita")
	_same((_last("bench_changed")[0] as Array)[0].life, 650.0, "e la schermata lo sa")
	for k: int in 3:
		_pass_round()
	_same(_duel._bench.seats[0].life, 1000.0, "mai oltre il massimo")


func _check_stubborn() -> void:
	var close: TechniqueData = _role(DuelMoveData.Role.CLOSE, "logorato")
	_play([_with(COLIBRI, Effect.STUBBORN, [_strike(_fire, func(data: DuelMoveData) -> void: data.hits = 6)]), _plain(TALPA, [close])], "cacciatore")
	_act(0, 0)
	_check(not _duel._moves.is_opened(1, close.duel), "pochi colpi non bastano")
	_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "1 colpi su 6", "la casella conta i colpi")
	_pass_round()
	_act(0, 1)
	_check(_duel._moves.is_opened(1, close.duel) and not _duel._moves.is_opened(0, close.duel), "sei colpi: il boss è logorato, per i compagni")
	_pass_round()
	_check(not _duel._moves.is_opened(1, close.duel), "fino a fine giro")


func _check_storm_eye() -> void:
	for eye: bool in [false, true]:
		_play([_with(LEMURE, Effect.STORM_EYE if eye else Effect.NONE), _plain(FURETTO, [_strike(_fire), _strike(_water)]), _plain(TALPA, [_strike(_fire)])])
		_duel._lines.gain(0, 5)
		_same(_duel._lines.value(0), 5 if eye else 0, "la batteria piena")
		if not eye:
			continue
		var before: float = _duel._focus
		_same(_said(1, 1), "passiva: gratis", "la carta")
		_act(1, 1)
		_same(_duel._focus, before, "la prima mossa di un compagno è gratis")
		_act(2, 1)
		_check(_duel._focus < before, "la seconda no")
		_pass_round()
		before = _duel._focus
		_act(1, 2)
		_same(_duel._focus, before, "il giro dopo di nuovo")
	_play([_with(LEMURE, Effect.STORM_EYE, [_strike(_fire)]), _plain(FURETTO)], "cacciatore")
	_duel._lines.gain(0, 5)
	var focus: float = _duel._focus
	_act(0, 1)
	_check(_duel._focus < focus, "le sue le paga")


func _check_packed_bag() -> void:
	_play([_plain(TALPA), _plain(FURETTO)], "cacciatore", [_with(LEMURE, Effect.PACKED_BAG)])
	for expected: int in [1, 2, 3, 4, 4]:
		_pass_round()
		_same(_duel._bench.seats[0].line[1], expected, "batteria in riserva")


func _check_sleeper() -> void:
	_play([_with(LEMURE, Effect.SLEEPER, [_strike(_fire)]), _plain(TALPA)], "cacciatore")
	_one_attack(null, 1, 1)
	_same(_said(0, 1), "passiva: parte due volte", "la carta")
	_act(0, 1)
	var hits: Array = (_events["action_resolved"] as Array).map(func(args: Array) -> int: return args[3])
	_same(hits, [hits[0], roundi(hits[0] * _duel.config.second_time_share)], "la mossa parte due volte, la seconda a metà")
	_same(_duel._actions_left, 2, "e costa un'azione")
	_duel._dealt_by[0] = 0.0
	_duel._boss_attack_count = _duel.config.tamer_target_every - 1
	_pass_round()
	_check(not _duel._can_act(0) and _duel._can_act(1), "il giro dopo dorme")
	_same((_last("who_can_act_changed")[0] as PackedByteArray)[0], DuelSystem.ASLEEP, "e si legge")
	_duel._boss_attack_count = _duel.config.tamer_target_every - 1
	_pass_round()
	_check(_duel._can_act(0) and _duel._passives.doubles(0), "poi è sveglio, e pronto")
	_act(0, 1)
	_pass()
	_duel._drain(0, 10, false)
	_next_round()
	_check(_duel._can_act(0) and not _duel._passives.doubles(0), "colpito nel sonno si sveglia, ma la mossa parte una volta sola")


func _check_trawl() -> void:
	var trap: TechniqueData = _effect(DuelMoveEffect.Kind.TRAP, func(e: DuelMoveEffect) -> void: e.damage = 50.0)
	for case: Array in [[true, true, 2], [true, false, 1], [false, true, 1]]:
		_play([_with(TARTARUGA, Effect.TRAWL if case[0] else Effect.NONE, [trap]), _plain(FURETTO, [trap]), _plain(LEMURE)])
		_one_attack()
		_act(0, 1)
		_act(1, 1)
		if case[1]:
			_duel._moves.hook(0)
		_pass_round()
		_same((_events["traps_incoming"] as Array)[0][0].size(), case[2], "passiva %s, boss all'amo %s: trappole che scattano" % ["sì" if case[0] else "no", "sì" if case[1] else "no"])


func _check_taunter() -> void:
	_play([_with(TARTARUGA, Effect.TAUNTER), _plain(FURETTO), _plain(LEMURE)])
	_one_attack()
	_act(0, 0)
	_duel._dealt_by[1] = 5000.0
	_duel._offer()
	_same(_last("threat_changed"), [1], "ha agito per ultima: il boss guarda lei")
	_act(1, 0)
	_same(_last("threat_changed"), [2], "agisce un altro: non più")
	_play([_with(TARTARUGA, Effect.TAUNTER), _plain(FURETTO), _plain(LEMURE)])
	_one_attack()
	_act(1, 0)
	_act(0, 0)
	_duel._dealt_by[1] = 5000.0
	_duel._boss_attack_count = _duel.config.tamer_target_every - 1
	_pass_round()
	_same((_events["boss_target_changed"] as Array)[0], [0], "e il primo attacco è su di lei, anche se toccava al domatore")


func _check_glutton() -> void:
	var tortoise: DuelFighter = _with(TARTARUGA, Effect.GLUTTON, [_effect(DuelMoveEffect.Kind.STATE)])
	var chart: TypeChart = load("res://data/types/chart.tres")
	var resisted: TypeData
	var other: TypeData
	for path: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var type: TypeData = load("res://data/types/%s.tres" % path)
		var score: int = chart.matchup(type, tortoise.monster.elements())
		resisted = type if score < 0 and resisted == null else resisted
		other = type if score == 0 and other == null else other
	for eaten: bool in [true, false]:
		_play([tortoise, _plain(FURETTO)], "cacciatore")
		_one_attack(resisted if eaten else other, 3, 20)
		_duel._dealt_by[0] = 5000.0
		_duel._add_focus(-100.0)
		var focus: float = _duel._focus
		_to_attack()
		_same(_duel._target, 0, "attacco di %s su di lei" % _duel._attack.type.display_name)
		var lost: int = _duel._help.predict(DuelInterventions.Plan.new()).losses.get(1, 0)
		_same(lost == 0, eaten, "la previsione: perde %d" % lost)
		_next_round()
		_same(_duel.fighter_life(0) == 1000.0, eaten, "vita dopo l'attacco: %d" % _duel.fighter_life(0))
		_same(_duel._focus - focus - _duel.config.focus_per_turn, 15.0 if eaten else 0.0, "Focus in più, una volta per attacco")


func _check_scavenger() -> void:
	_play([_with(TASSO, Effect.SCAVENGER, [_strike(_fire)]), _plain(FURETTO)], "cacciatore")
	_duel._states.apply(S.BURN, 2)
	_duel._states.burn_turns = 1
	_duel._states.apply(S.WEAKENED)
	_duel._states.until[S.WEAKENED] = _duel._round
	_act(0, 1)
	_same(_duel._states.burn_turns, 1, "col boss in piedi niente")
	_pass_round()
	_knock_down()
	_duel._states.apply(S.BURN, 2)
	_duel._states.burn_turns = 1
	_duel._states.until[S.WEAKENED] = _duel._round
	_check(_said(0, 1).contains("gli stati ripartono"), "la carta: %s" % _said(0, 1))
	_act(0, 1)
	_same([_duel._states.burn_turns, _duel._states.burn_stacks], [_duel.config.burn_state_turns, 2], "a terra la bruciatura riparte, con gli stessi strati")
	_same(_duel._states.until[S.WEAKENED], _duel._round + 1, "e l'indebolito anche")
	_same(_worked(Effect.SCAVENGER), 1, "una volta")
	_check(_said(1, 0).is_empty() and _duel._passives._of(0).fed, "per caduta")


func _check_rebound() -> void:
	_play([_with(TASSO, Effect.REBOUND, [_strike(_fire)]), _plain(FURETTO), _plain(LEMURE)])
	_act(0, 0)
	_check(not _duel._can_act(0), "col boss in piedi agisce una volta")
	_knock_down()
	_check(_duel._can_act(0), "appena il boss è a terra può rifarlo")
	_act(0, 1)
	_same([_duel._can_act(0), _duel._actions_left], [false, 1], "due volte, non tre, e costa due azioni")
	_act(1, 0)
	_same(_duel._actions_left, 0, "agli altri resta la terza")


func _check_debt() -> void:
	_play([_with(TASSO, Effect.BLOOD_DEBT, [_strike(_fire)]), _plain(FURETTO, [_strike(_fire)])], "cacciatore")
	_duel._focus = 0.0
	_duel._offer()
	var cost: float = _duel.full_cost(_duel._setup.fighters[0].moves[0].duel)
	var price: int = ceili(cost * 0.006 * 100.0)
	_same(_said(0, 1), "passiva: paghi %d vita" % price, "la carta, con zero Focus")
	_same(_duel._usable(_duel._setup.fighters[0], 1), true, "si può usare")
	_act(0, 1)
	_same([_duel._tamer_hp, _duel._focus], [100 - price, 0.0], "vita e Focus del domatore")
	_duel.on_fighter_picked(1)
	_same(_duel._usable(_duel._setup.fighters[1], 1), false, "gli altri no")
	_pass_round()
	_duel._focus = 0.0
	_duel._tamer_hp = price
	_duel.on_fighter_picked(0)
	_same(_duel._usable(_duel._setup.fighters[0], 1), false, "mai fino a morire")


func _check_fallen() -> void:
	for title: String in ALL:
		for passive: PassiveData in (load("res://data/monsters/%s.tres" % title) as MonsterData).all_passives():
			_play([_with(title, passive.effect), _plain(FURETTO), _plain(LEMURE)])
			_kill(0)
			if _duel._passives.find(passive.effect) >= 0:
				_check(false, "%s vale anche a terra" % passive.display_name)
	_check(true, "a terra nessuna fa effetto")
	_play([_with(MEDUSA, Effect.GUARDIAN_ANGEL, [], 2), _plain(FURETTO)], "cacciatore")
	_same(_duel._passives.of(0), null, "e chi non è ancora cresciuto aspetta")


func _check_switch() -> void:
	_play([_with(LEMURE, Effect.STORM_EYE), _with(TALPA, Effect.HEAVY_LANDING)], "cacciatore", [], func(config: DuelConfig) -> void: config.passives = false)
	_same([_duel._passives.find(Effect.STORM_EYE), _duel._states.count(S.UNBALANCED)], [-1, 0], "con l'interruttore spento non c'è niente")


# Dalla partita: la fotografia porta la passiva di ognuno, riserva compresa.
func _check_gate() -> void:
	var gate: DuelGate = DuelGate.new()
	gate.config = load("res://data/config/duel.tres")
	var monsters: Array[MonsterData] = [load("res://data/monsters/%s.tres" % LEMURE), load("res://data/monsters/%s.tres" % TALPA), load("res://data/monsters/%s.tres" % TASSO)]
	gate.on_squad_chosen(monsters)
	gate.on_passives_changed([monsters[0].passives[1], monsters[1].hidden_passive, monsters[2].passives[0]] as Array[PassiveData])
	gate.on_field_changed(PackedInt32Array([0, 1]), PackedInt32Array([2]))
	var setup: DuelSetup = gate.snapshot()
	_same([setup.fighters[0].passive, setup.fighters[1].passive, setup.reserve[0].passive], [monsters[0].passives[1], monsters[1].hidden_passive, monsters[2].passives[0]], "la fotografia porta la passiva di ognuno")
	gate.free()
	var main: String = FileAccess.get_file_as_string("res://scenes/main.tscn")
	_check(main.contains("signal=\"passives_changed\" from=\"Squad\" to=\"DuelGate\""), "e nella partita è collegata")


# Una squadra a caso: mostri, mosse e passive (senza passive se plain).
func _any_fighters(count: int, plain: bool) -> Array:
	var titles: Array = Array(ALL)
	titles.shuffle()
	var out: Array = []
	for title: String in titles.slice(0, count):
		var monster: MonsterData = load("res://data/monsters/%s.tres" % title)
		var known: Array[TechniqueData] = monster.start_move_choices()
		known.append_array(monster.signature_moves_at(3))
		known.shuffle()
		var fighter: DuelFighter = _plain(title)
		fighter.moves = known.slice(0, 4)
		fighter.power_multiplier = 1.8
		fighter.max_life = randf_range(150.0, 260.0)
		if not plain:
			fighter.passive = monster.all_passives()[randi() % 3]
		out.append(fighter)
	return out


# Tanti duelli a caso: nessuno si ferma, si vedono tutte le passive, e la vita che la
# previsione degli interventi promette è quella che resta.
func _check_random() -> void:
	seed(7)
	var worked: Dictionary = {}
	for plain: bool in [true, false]:
		var ended: int = 0
		var asked: int = 0
		var wrong: PackedStringArray = []
		for k: int in 60:
			var tamer: String = CLASSES[k % 3]
			var count: int = _class(tamer).field_monsters
			var all: Array = _any_fighters(count + 2, plain)
			_play(all.slice(0, count), tamer, all.slice(count), Callable(), [_fire] as Array[TypeData])
			_duel._boss_max_hp = 9000
			_duel._boss_hp = 9000
			_duel.boss.max_hp = 9000.0
			var said: DuelInterventions.Outcome = null
			var before: PackedFloat32Array
			var where: String = ""
			for step: int in 40000:
				if _duel._state == State.ENDED:
					break
				if _duel._state == State.INTERVENING:
					if said != null and before.size() == _duel._life.size() + 1:
						asked += 1
						var after: PackedFloat32Array = _duel._all_life()
						for i: int in after.size():
							var promised: float = maxf(before[i] - (said.losses.get(i, 0) as int) + (said.heals.get(i, 0) as int), 0.0)
							if absf(after[i] - promised) > 2.0 and said.rescuer < 0 and not (i == 0 and _count("tamer_ring_started") > 0):
								wrong.append("%s: bersaglio %d, resta %d invece di %d" % [where, i, after[i], promised])
					var rows: Array[DuelInterventions.Row] = _last("interventions_offered")[1]
					var chosen: int = randi_range(0, rows.size() - 1)
					said = rows[chosen].outcome if rows[chosen].usable else null
					before = _duel._all_life()
					where = "%s contro %s" % [rows[chosen].title, _duel._attack.display_name]
					_events.erase("tamer_ring_started")
				elif _turn() == DuelSystem.Side.PLAYER:
					said = null
				if _duel._state == State.INTERVENING:
					_duel.on_action_chosen(_rows_index(where))
				else:
					_choose_anything()
				_duel.advance(0.1)
			ended += 1 if _duel._state == State.ENDED else 0
			for args: Array in _events.get("passive_worked", []):
				if args[1] != null:
					worked[(args[1] as PassiveData).display_name] = (worked.get((args[1] as PassiveData).display_name, 0) as int) + 1
		_same(ended, 60, "%s passive: duelli a caso arrivati in fondo" % ("senza" if plain else "con le"))
		for line: String in wrong.slice(0, 12):
			print("     ", line)
		print("   previsioni guardate %d, diverse %d" % [asked, wrong.size()])
	print("   passive che si sono viste: ", worked)
	_check(worked.size() >= 12, "si sono viste %d passive, sulle 20 che si annunciano" % worked.size())


# La voce appena scelta, fra quelle offerte.
func _rows_index(where: String) -> int:
	var rows: Array[DuelInterventions.Row] = _last("interventions_offered")[1]
	for k: int in rows.size():
		if where.begins_with(rows[k].title + " contro"):
			return k
	return 0


func _choose_anything() -> void:
	match _duel._state:
		State.CHOOSING:
			if randf() < 0.3:
				_duel.on_fighter_selected(1)
			var count: int = _duel._choice_count(_duel._actor) if _duel._state == State.CHOOSING else 0
			if count > 0:
				_duel.on_action_chosen(randi_range(0, count - 1))
		State.ORDERING:
			_duel.on_action_chosen(randi_range(0, maxi(_rows().size(), _duel._entrants.size()) - 1))
		State.TARGETING:
			_duel.on_support_target_chosen(randi_range(0, _tamer() + 1))
		State.INTERVENING:
			_duel.on_action_chosen(randi_range(0, 4))

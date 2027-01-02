extends "res://scripts/ui/duel_group_ten_test.gd"
## Prova dell'undicesimo gruppo nel duello: megattera, granchio scultore, ratto canguro e serpente delle correnti
## (docs/nuovo_sistema/gli_altri_mostri.md, "L'undicesimo gruppo"): scenes/tests/test_duel_group_eleven.tscn.
## La marea, le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const TIDE: String = "signatures/turn_the_tide"
const WHOLE: String = "signatures/swallow_whole"
const LINE: String = "signatures/a_line_in_the_sand"
const CASTLES: String = "signatures/castles_in_the_air"
const DUST: String = "signatures/bite_the_dust"
const LEAPS: String = "signatures/by_leaps_and_bounds"
const PEARLS: String = "signatures/pearls_before_swine"
const CIRCLE: String = "signatures/come_full_circle"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Marea", _check_tide)
	_group("Bassa", _check_low)
	_group("Turn", _check_turn)
	_group("Swallow", _check_whole)
	_group("Relitti", _check_flotsam)
	_group("Spiaggiati", _check_stranded)
	_group("Canzone", _check_song)
	_group("Piani", _check_floors)
	_group("Una riga", _check_line)
	_group("Castles", _check_castles)
	_group("Buon materiale", _check_stuff)
	_group("Recupero", _check_salvage)
	_group("Ritratto", _check_portrait)
	_group("Rimbalzi", _check_hops)
	_group("Bite", _check_dust)
	_group("By Leaps", _check_leaps)
	_group("Tamburo", _check_drum)
	_group("Anche sulle vostre", _check_yours_too)
	_group("Mai dove pensi", _check_never_there)
	_group("Cariche", _check_pearl)
	_group("Pearls", _check_pearls)
	_group("Come Full", _check_circle)
	_group("Sa di te", _check_knows)
	_group("Al volo", _check_fly)
	_group("Pioggia", _check_rain)
	_group("Tutte le carte", _check_cards)
	print("L'undicesimo gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _heavy(type: TypeData) -> TechniqueData:
	return _strike(type, func(data: DuelMoveData) -> void:
		data.damage = 10.0
		data.weight = DuelMoveData.Weight.HEAVY)


func _tag_of(target: int) -> String:
	_duel._passives.tell_tags()
	return (_last("passive_tags_changed")[0] as Dictionary).get(target, "")


# Quante azioni si vogliono.
func _freely() -> void:
	_duel.config.actions_per_round = 9
	_duel._refill_actions()


# Passa, e al primo attacco del boss nessuno interviene: quanto perde chi è colpito e la previsione.
func _second_attack() -> void:
	for k: int in 6000:
		if _duel._attacks_done == 1 and _duel._state == State.INTERVENING:
			return
		_duel.advance(STEP)


# Due attacchi uguali nello stesso turno, tutti e due su who: quanto toglie ognuno.
func _two_attacks(who: int, damage: int = 60) -> Array:
	_one_attack(null, 1, damage)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, who)
	var life: float = _life_now(who)
	_duel.on_action_chosen(0)
	_second_attack()
	var middle: float = _life_now(who)
	_duel._target = who - 1
	_duel._help.begin_attack(who)
	_duel.on_action_chosen(0)
	_until_free()
	return [roundi(life - middle), roundi(middle - _life_now(who))]


# --- La megattera -------------------------------------------------------------

func _check_tide() -> void:
	_four("megattera", [TIDE])
	_same([_held(), _duel._lines.line(0).counted(1), _duel._lines.line(0).counted(0)], [1, "marea alta", "marea bassa"], "comincia con l'alta")
	_check(_waiting().contains("alta marea: primo attacco −25%"), "si legge (%s)" % _waiting())
	_put(0)
	var full: int = _toll(2)[0][2]
	_four("megattera", [TIDE])
	var less: Array = _toll(2)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.75), "−25%% (%s su %d)" % [less, full])
	_same(_held(), 0, "al giro dopo è bassa")
	_pass_round()
	_same(_held(), 1, "e poi di nuovo alta")
	_four("megattera", [TIDE])
	var two: Array = _two_attacks(2)
	_check(_near(two[0] / float(two[1]), 0.75), "solo il primo attacco (%s)" % [two])
	_four("megattera", [TIDE])
	_duel._drain(0, 5000, false)
	_same([_duel._shore.tide_cut(), _waiting().contains("marea")], [0.0, false], "da a terra la marea non c'è")
	_four("megattera", [TIDE])
	_use(0, 0)
	_same(_held(), 1, "le sue azioni non la girano")


func _check_low() -> void:
	for low: bool in [false, true]:
		_four("megattera", [TIDE], Effect.NONE, 3, [_bolt(FIRE), _heavy(FIRE)], [_heavy(FIRE)])
		_freely()
		_put(0 if low else 1)
		_check(_waiting().contains("bassa marea: prima mossa pesante, +1 Squilibrio") == low, "si legge solo con la bassa (%s)" % _waiting())
		_check(_said_note(1, 2).contains("bassa marea: +1 Squilibrio") == low and not _said_note(1, 1).contains("bassa marea"), "e sulla carta delle pesanti (%s)" % _said_note(1, 2))
		var steps: Array = []
		var before: int = _duel._stagger
		for blow: Array in [[1, 1], [1, 2], [2, 1]]:
			_duel._acted[1] = 0
			_use(blow[0], blow[1])
			steps.append(_duel._stagger - before)
			before = _duel._stagger
		_same(steps[1] - steps[0], int(low), "la pesante %s (%s)" % ["ne toglie una in più" if low else "fa come le altre", steps])
		_same(steps[2], steps[0], "la seconda pesante del giro no")
	_four("megattera", [TIDE], Effect.NONE, 3, [_heavy(FIRE)])
	_put(0)
	_knock_down()
	_check(not _said_note(1, 1).contains("bassa marea"), "col boss a terra non serve")


func _check_turn() -> void:
	for low: bool in [false, true]:
		_four("megattera", [TIDE])
		_put(0 if low else 1)
		_use(0, 1)
		_same([_held(), _duel._stagger, _boss_states().has(S.SLOW), _open_to("spiazzato")], [int(low), 1, true, true], "da %s si gira, perde l'appoggio, rallenta, spiazzato" % ("bassa" if low else "alta"))
	_four("megattera", [TIDE])
	_duel._moves.repeat_ready = true
	_duel._moves.repeat_share = 0.5
	_use(0, 1)
	_same(_held(), 0, "fatta due volte si gira una volta sola")
	_four("megattera", [TIDE])
	_put(0)
	var full: int = _toll(2)[0][2]
	_four("megattera", [TIDE])
	_put(0)
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.55), "−45%% (%s su %d)" % [less, full])


func _check_whole() -> void:
	for case: Array in [[true, true], [true, false], [false, true], [false, false]]:
		_four("megattera", [WHOLE], Effect.NONE, 3, [_opener("distratto")])
		if case[0]:
			_use(1, 1)
		_put(0 if case[1] else 1)
		_duel._tamer_hp = 50
		_duel._life[1] = 500.0
		_duel._life[2] = 1000.0
		var said: String = _said_note(0, 1)
		_same([said.contains("bassa marea: un colpo in più"), said.contains("alta marea: cura tutti del ")], [case[1], not case[1]], "la carta dice cosa fa con la %s (%s)" % ["bassa" if case[1] else "alta", said])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1)], [3 if case[1] else 2, told], "preparata %s, bassa %s: i colpi" % case)
		var healed: Array = [_duel._tamer_hp > 50, _duel._life[1] > 500.0, _duel._life[2]]
		_same(healed, [not case[1], not case[1], 1000.0], "la cura c'è solo con l'alta")
		if not case[1]:
			_check(said.contains("cura tutti del %d%%" % (_duel._tamer_hp - 50)), "di quanto diceva (%d)" % (_duel._tamer_hp - 50))
	_no_help("megattera", WHOLE)


func _check_flotsam() -> void:
	var lasting: TechniqueData = _effect(DuelMoveEffect.Kind.LINGER, func(effect: DuelMoveEffect) -> void: effect.damage = 5.0)
	var wall: TechniqueData = _effect(DuelMoveEffect.Kind.BARRIER, func(effect: DuelMoveEffect) -> void: effect.amount = 500.0)
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("megattera", [TIDE], Effect.FLOTSAM_TIDE if case[0] else Effect.NONE, 3, [lasting], [wall])
		_put(int(case[1]))
		var works: bool = case[0] and case[1]
		_same([_said(1, 1).contains("resta +1 giro"), _said(2, 1).contains("resta +1 giro")], [works, works], "passiva %s, alta %s: la carta" % case)
		_use(1, 1)
		_use(2, 1)
		_same(_duel._moves._of_kind(DuelMoveEffect.Kind.LINGER)[0].turns, 2 + int(works), "una cosa che resta")
		_boss_hits(2)
		_same(_duel._moves.barrier_life() > 0, works, "e una barriera: %s" % ("regge un turno in più" if works else "finisce"))
		_boss_hits(2)
		_same(_duel._moves.barrier_life(), 0, "poi finisce")


func _check_stranded() -> void:
	for on: bool in [true, false]:
		_four("megattera", [TIDE], Effect.STRANDED if on else Effect.NONE)
		_same(_boss_states().has(S.UNBALANCED), false, "con l'alta niente")
		_pass_round()
		_same([_held(), _boss_states().has(S.UNBALANCED)], [0, on], "torna la bassa: %s" % ("sbilanciato" if on else "niente"))
		_duel._states.consume(S.UNBALANCED)
		_duel._emit_states()
		_duel._lines.changed.emit(0)
		_same(_boss_states().has(S.UNBALANCED), false, "una volta sola, finché resta bassa")
	_four("megattera", [TIDE], Effect.STRANDED)
	_use(0, 1)
	_same([_held(), _boss_states().has(S.UNBALANCED)], [0, true], "vale anche girandola con un colpo di coda")


func _check_song() -> void:
	for on: bool in [true, false]:
		_outgoing("megattera", [TIDE], Effect.NEW_SONG if on else Effect.NONE, [_heavy(FIRE)], [_heavy(FIRE)])
		_swap(0)
		_same(_waiting().contains("alta marea: primo attacco −25%"), on, "uscita lei: %s" % ("l'alta vale ancora" if on else "niente marea"))
		_pass_round()
		_same([_duel._bench.seats[0].line[1], _waiting().contains("bassa marea")], [0, true] if on else [1, false], "e %s" % ("gira da sola" if on else "resta ferma"))
		_same(_said_note(1, 1).contains("bassa marea: +1 Squilibrio"), on, "la pesante di un compagno la usa")
		_pass_round()
		_same(_duel._bench.seats[0].line[1], 1, "poi di nuovo alta" if on else "ferma com'era")
		_duel._add_focus(200.0)
		_swap(0)
		_same(_held(), 1, "e quando rientra è la sua")


# --- Il granchio --------------------------------------------------------------

func _check_floors() -> void:
	_four("granchio", [LINE])
	_same(_held(), 0, "comincia senza castello")
	_use(0, 0)
	_same(_held(), 1, "un piano a ogni sua azione")
	_pass_round()
	_same(_held(), 1, "al giro dopo nessuno in più: aveva agito")
	_put(1)
	_boss_hits(2)
	_same(_held(), 2, "uno a fine giro, se è rimasto fermo")
	_four("granchio", [LINE])
	var full: int = _toll(0, 0, 40, 2)[0][0]
	_four("granchio", [LINE])
	_put(3)
	_duel._acted[0] = 1
	_check(_waiting().contains("castello di 3 piani: attacchi al domatore −20%"), "si legge (%s)" % _waiting())
	var less: Array = _toll(0, 0, 40, 2)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(_near(less[0][0] / float(full), 0.8), "−20%%, tutti e due i colpi (%s su %d)" % [less, full])
	_same(_held(), 2, "e butta giù un piano solo")
	_duel._acted[0] = 1
	_boss_hits(1)
	_same(_held(), 2, "un attacco su un mostro non lo tocca")
	_four("granchio", [LINE])
	_put(1)
	_duel._acted[0] = 1
	_one_attack(null, 1, 30)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, 0)
	var life: int = _duel._tamer_hp
	_duel.on_action_chosen(0)
	_second_attack()
	_duel._target = -1
	_duel._help.begin_attack(0)
	var first: int = life - _duel._tamer_hp
	_duel.on_action_chosen(0)
	_until_free()
	_check(_near(first / float(life - first - _duel._tamer_hp), 0.8, 0.05) and _held() == 0, "finito il castello il secondo attacco è intero (%d, %d)" % [first, life - first - _duel._tamer_hp])


func _check_line() -> void:
	_four("granchio", [LINE])
	var said: String = _said_note(0, 1)
	_use(0, 1)
	_same([_duel._stagger, _open_to("logorato")], [0, true], "traccia la riga: logorato, e per ora niente")
	_check(_waiting().contains("A Line in the Sand: armata"), "si legge (%s)" % _waiting())
	var told: int = _duel._moves._damage_of(_duel._moves.every_trap()[0], 10.0)
	_check(said.contains("al suo primo attacco %d danni e +1 Squilibrio" % told), "la carta diceva quanto (%s)" % said)
	var boss: int = _duel._boss_hp
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_same([boss - _duel._boss_hp, _duel._stagger], [told, 0], "il boss la passa: si ferisce")
	_duel.on_action_chosen(0)
	_until_free()
	_same([_duel._stagger, _duel._moves.every_trap().size()], [1, 0], "e a fine attacco perde una tacca. La riga è cancellata")
	# Se la tacca è l'ultima, cade e perde gli altri attacchi.
	_four("granchio", [LINE])
	_use(0, 1)
	_duel._add_stagger(_duel._stagger_max - 1)
	_one_attack(null, 1, 10)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	var before: int = (_events.get("boss_attack_started", []) as Array).size()
	_pass()
	_until_or_take()
	_same([(_events.get("boss_attack_started", []) as Array).size() - before, _duel._down], [1, true], "l'ultima tacca lo butta giù, e il secondo attacco non parte")
	_four("granchio", [LINE])
	var full: int = _toll(2)[0][2]
	_four("granchio", [LINE])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.55), "−45%% (%s su %d)" % [less, full])


# Una mossa che chiude: un colpo per tacca, se è preparata, e le spende.
func _check_closing(title: String, move: String, opening: String, alone: int) -> void:
	for case: Array in [[true, 4], [true, 0], [false, 4]]:
		_four(title, [move], Effect.NONE, 3, [_opener(opening)])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [maxi(case[1], 1) if case[0] else 1, told, (0 if case[1] > 0 else 1) if case[0] else 4 + alone], "%s preparata %s, tacche %d: un colpo per tacca, e le spende" % [move.get_file(), case[0], case[1]])
	_no_help(title, move)


func _check_castles() -> void:
	_check_closing("granchio", CASTLES, "spiazzato", 1)
	_check(_duel != null and _file(CASTLES).duel.leaves_state, "lo sbilancia")


func _check_stuff() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("granchio", [LINE], Effect.GOOD_STUFF if case[0] else Effect.NONE)
		_duel._acted[0] = 1
		if case[1]:
			_duel._set_mark(WATER)
		_put(1)
		_one_attack()
		_pass()
		_same(_held(), 1 + int(case[0] and case[1]), "passiva %s, bagnato %s: i piani a fine giro" % case)
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("granchio", [LINE], Effect.GOOD_STUFF if case[0] else Effect.NONE)
		if case[1]:
			_duel._states.apply(S.BURN)
			_duel._emit_states()
		_put(2)
		_one_attack(null, 1, 20)
		_wait_help(0, 0)
		var told: int = _duel._help.rows(0)[0].outcome.boss_damage
		var boss: int = _duel._boss_hp
		_duel.on_action_chosen(0)
		_until_free()
		var cuts: Array = (_events.get("boss_state_damage", []) as Array).filter(func(args: Array) -> bool: return args[0] == "vetro")
		var cut: int = cuts[0][1] if not cuts.is_empty() else 0
		_check(cut == told and cuts.size() <= 1 and (cut > 0) == (case[0] and case[1]) and boss - _duel._boss_hp >= cut, "passiva %s, brucia %s: si ferisce quanto dice la carta (%d, %d)" % [case[0], case[1], cut, told])
	_four("granchio", [LINE], Effect.GOOD_STUFF)
	_duel._states.apply(S.BURN)
	_duel._emit_states()
	_put(2)
	_boss_hits(2)
	_same(_count_damage("vetro"), 0, "su un mostro no")


func _check_salvage() -> void:
	for on: bool in [true, false]:
		_four("granchio", [LINE], Effect.SALVAGE if on else Effect.NONE)
		_knock_down()
		_same(_held(), 2 if on else 0, "il boss va a terra: %s" % ("due piani" if on else "niente"))


func _check_portrait() -> void:
	for case: Array in [[true, 5], [true, 4], [false, 5]]:
		_four("granchio", [LINE], Effect.PORTRAIT if case[0] else Effect.NONE)
		_duel._acted[0] = 1
		_put(case[1])
		var ready: bool = case[0] and case[1] == 5
		_same(_waiting().contains("il ritratto è pronto: perde un attacco"), ready, "passiva %s, piani %d: si legge" % case)
		_one_attack()
		_same(_attacks_in_a_round(), 0 if ready else 1, "e il boss %s" % ("si guarda" if ready else "attacca"))
		if not ready:
			continue
		_same(_held(), 5, "il castello resta")
		_put(5)
		_pass_round()
		_put(5)
		_same([_attacks_in_a_round(), _waiting().contains("ritratto")], [1, false], "una volta per duello")
	# Due turni di fila no: aspetta.
	_four("granchio", [LINE], Effect.PORTRAIT)
	_one_attack()
	_duel._states.apply(DuelStates.STUNNED)
	_duel._emit_states()
	_same(_attacks_in_a_round(), 0, "stordito: ne perde uno")
	_put(5)
	_check(_waiting().contains("appena può"), "in guardia lo dice (%s)" % _waiting())
	_same(_attacks_in_a_round(), 1, "e quel turno non si ferma")
	_put(5)
	_same(_attacks_in_a_round(), 0, "al turno dopo sì")


# --- Il ratto -----------------------------------------------------------------

func _check_hops() -> void:
	_four("ratto_canguro", [DUST])
	_same(_held(), 0, "comincia a terra")
	_use(0, 0)
	_same(_held(), 1, "uno a ogni sua azione")
	_boss_hits(2)
	_use(1, 0)
	_use(0, 0)
	_same(_held(), 3, "due se agisce subito dopo un compagno")
	_boss_hits(2)
	_use(0, 0)
	_same(_held(), 4, "chi ha agito nel giro prima non conta")
	_boss_hits(2)
	_same(_held(), 4, "se il boss colpisce un altro restano")
	_boss_hits(1)
	_same(_held(), 0, "se ferisce lui le perde tutte")
	_four("ratto_canguro", [DUST])
	_put(3)
	_duel._help.give_brief_soak(1, 0.5)
	_boss_hits(1)
	_same(_held(), 3, "se lo scudo ferma tutto no")


func _check_dust() -> void:
	_four("ratto_canguro", [DUST])
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.UNBALANCED), _open_to("distratto")], [told, 2, false, true], "un colpo, una tacca in più, distratto e non sbilanciato")
	_four("ratto_canguro", [DUST])
	var full: int = _toll(2)[0][2]
	_four("ratto_canguro", [DUST])
	_use(0, 1)
	var less: Array = _toll(2)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.8), "il primo attacco −20%% (%s su %d)" % [less, full])
	_four("ratto_canguro", [DUST])
	var helped: Array = _toll(2, 1)
	_same(helped[0], helped[1], "in difesa: come promesso")
	_check(_near(helped[0][2] / float(full), 0.6), "−40%% (%s su %d)" % [helped, full])


func _check_leaps() -> void:
	var done: Dictionary[int, int] = {}
	for notches: int in [0, 4]:
		_four("ratto_canguro", [LEAPS], Effect.NONE, 3, [_opener("logorato")])
		_use(1, 1)
		_put(notches)
		var told: int = _promised(0, 1)
		var hits: int = _tells(0, 1)
		done[notches] = _use(0, 1)
		_same([hits, done[notches], _held(), _boss_states().has(S.UNBALANCED)], [1, told, 0 if notches > 0 else 2, false], "un colpo solo con %d rimbalzi, e poi è a terra" % notches)
	_check(_near(done[4] / float(done[0]), 2.0, 0.05), "4 rimbalzi: il doppio (%s)" % done)
	_four("ratto_canguro", [LEAPS])
	_put(4)
	_use(0, 1)
	_same(_held(), 5, "non preparata non li spende")
	_no_help("ratto_canguro", LEAPS)


func _check_drum() -> void:
	var full: int = 0
	for on: bool in [false, true]:
		_four("ratto_canguro", [DUST], Effect.DRUMMING if on else Effect.NONE)
		_check(_waiting().contains("tamburo: primo attacco a chi è fermo −25%") == on, "si legge (%s)" % _waiting())
		var done: Array = _toll(2)
		_same(done[0], done[1], "la carta promette quello che succede")
		if on:
			_check(_near(done[0][2] / float(full), 0.75), "−25%% su chi non ha agito (%s su %d)" % [done, full])
		full = done[0][2]
	_four("ratto_canguro", [DUST], Effect.DRUMMING)
	_use(1, 0)
	_same([_toll(2)[0][2], _worked(Effect.DRUMMING)], [full if full == 0 else _whole_blow(), 0], "su chi ha agito no")
	_four("ratto_canguro", [DUST], Effect.DRUMMING)
	var two: Array = _two_attacks(2)
	_check(_near(two[0] / float(two[1]), 0.75), "una volta per turno (%s)" % [two])


# Quanto toglie al furetto lo stesso attacco senza niente in mezzo.
func _whole_blow() -> int:
	_four("ratto_canguro", [DUST])
	return _toll(2)[0][2]


func _check_yours_too() -> void:
	for on: bool in [true, false]:
		_four("ratto_canguro", [DUST], Effect.ON_YOURS_TOO if on else Effect.NONE, 3, [_heavy(FIRE)], [_heavy(FIRE)])
		_freely()
		var full: float = _costs(1)[1]
		_use(1, 0)
		_check(_said(0, 0).contains(": prossima mossa −5 Focus") == on, "la carta lo dice (%s)" % _said(0, 0))
		_use(0, 0)
		_same(_tag_of(2), "mossa −5 Focus" if on else "", "si legge sulla casella del compagno")
		_same([full - _costs(1)[1], full - _costs(2)[1]], [5.0 if on else 0.0, 0.0], "costa meno solo a lui")
		_pass_round()
		_same(full - _costs(1)[1], 5.0 if on else 0.0, "anche al giro dopo")
		var focus: float = _duel._focus
		_use(1, 1)
		_same([focus - _duel._focus, _duel._shore.gift_of(1)], [full - (5.0 if on else 0.0), 0.0], "pagata, lo sconto finisce")


func _check_never_there() -> void:
	for on: bool in [true, false]:
		_four("ratto_canguro", [DUST], Effect.NEVER_THERE if on else Effect.NONE)
		_put(4)
		_same(_tag_of(1), "schiva il primo" if on else "", "si legge sulla casella")
		var done: Array = _toll(1, 0, 10, 3)
		_same(done[0], done[1], "la carta promette quello che succede")
		_same([done[0][1] == 0, _held()], [on, 1 if on else 0], "tre colpi: %s" % ("a vuoto, e costa 3" if on else "a terra"))
	_four("ratto_canguro", [DUST], Effect.NEVER_THERE)
	_put(2)
	_check(_toll(1)[0][1] > 0, "con 2 non basta")
	_four("ratto_canguro", [DUST], Effect.NEVER_THERE)
	_put(5)
	var two: Array = _two_attacks(1)
	_check(two[0] == 0 and two[1] > 0 and _held() == 0, "una volta per giro (%s, %d)" % [two, _held()])
	_four("ratto_canguro", [DUST], Effect.NEVER_THERE)
	_put(5)
	_boss_hits(1)
	_put(5)
	_same([_toll(1)[0][1], _held()], [0, 2], "al giro dopo di nuovo")


# --- Il serpente --------------------------------------------------------------

func _check_pearl() -> void:
	_four("serpente", [PEARLS])
	_freely()
	_same(_held(), 0, "comincia scarica")
	_use(0, 0)
	_same(_held(), 0, "la perla è già sua")
	_use(1, 0)
	_same([_held(), _tag_of(2)], [1, "ha la perla"], "un altro agisce: una, e la perla è lì")
	_duel._acted[1] = 0
	_use(1, 0)
	_same(_held(), 1, "lo stesso due volte di fila no")
	_use(2, 0)
	_same([_held(), _tag_of(2), _tag_of(3)], [2, "", "ha la perla"], "passa a un altro")
	_boss_hits(1)
	_same(_held(), 2, "il boss colpisce chi non ce l'ha: niente")
	_boss_hits(3)
	_same(_held(), 1, "colpisce chi ha agito per ultimo: una in meno")
	_use(2, 0)
	_same(_held(), 1, "al giro dopo la perla è ancora lì")
	_use(0, 0)
	_same(_held(), 2, "e torna al serpente")
	_outgoing("serpente", [PEARLS], Effect.NONE)
	_use(1, 0)
	_use(0, 0)
	_use(2, 0)
	_duel._refill_actions()
	_same(_held(), 3, "tre passaggi")
	_swap(1)
	_same(_held(), 3, "esce uno che non ce l'ha: niente")
	_duel._refill_actions()
	_swap(2)
	_same(_held(), 2, "esce chi ce l'ha: una in meno")


func _check_pearls() -> void:
	for mates: int in 3:
		_four("serpente", [PEARLS])
		for who: int in mates:
			_use(who + 1, 0)
		var before: int = _held()
		var said: String = _said_note(0, 1)
		_check(said.contains("mostri che hanno già agito: +%d cariche" % mates), "la carta dice quante (%s)" % said)
		_use(0, 1)
		_same([_held(), _boss_states().has(S.CONFUSED), _duel._stagger, mates == 2 or _open_to("distratto")], [before + mates + int(mates > 0), true, 0, true], "%d hanno già agito: una a testa, più il passaggio; confuso, distratto" % mates)
	_four("serpente", [PEARLS])
	var full: int = _toll(2)[0][2]
	_four("serpente", [PEARLS])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.6), "−40%% (%s su %d)" % [less, full])


func _check_circle() -> void:
	# Da solo, senza che nessuno gli passi la perla, non ne prende.
	_check_closing("serpente", CIRCLE, "spiazzato", 0)


func _check_knows() -> void:
	for on: bool in [true, false]:
		_four("serpente", [PEARLS], Effect.KNOWS_YOU if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER), _effect(DuelMoveEffect.Kind.BOOST)])
		_freely()
		_use(1, 0)
		_duel._drop_mark()
		_same(_said(2, 2).contains(", se manca"), on, "la carta lo dice (%s)" % _said(2, 2))
		_use(2, 0)
		_duel._drop_mark()
		_duel._acted[1] = 0
		_use(1, 0)
		_duel._drop_mark()
		_duel._acted[2] = 0
		_use(2, 2)
		_same(_duel._mark, FIRE if on else null, "la prima mossa dopo un compagno: %s" % ("resta il suo segno" if on else "niente"))
		_duel._drop_mark()
		_duel._acted[1] = 0
		_duel._acted[2] = 0
		_use(1, 0)
		_duel._drop_mark()
		_use(2, 2)
		_same(_duel._mark, null, "una volta per giro")
	_four("serpente", [PEARLS], Effect.KNOWS_YOU, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_use(1, 0)
	_use(2, 1)
	_same(_duel._mark, WATER, "se il segno c'è già resta quello")


func _check_fly() -> void:
	for on: bool in [true, false]:
		_outgoing("serpente", [PEARLS], Effect.ON_THE_FLY if on else Effect.NONE)
		_use(1, 0)
		_same(_held(), 1, "la perla è del compagno")
		_swap(1)
		_same(_held(), 2 if on else 0, "esce lui: %s" % ("la prende al volo" if on else "cade"))
		_duel._refill_actions()
		_swap(0)
		_same(_duel._bench.seats[0].line[1], 3 if on else 0, "uscendo lui stesso: %s" % ("la porta con sé" if on else "niente"))


func _check_rain() -> void:
	for case: Array in [[true, 5], [true, 4], [false, 5]]:
		_four("serpente", [PEARLS], Effect.DOWNFALL if case[0] else Effect.NONE)
		_put(case[1])
		_one_attack()
		_pass()
		_same([_duel._mark, _held()], [WATER if case[0] and case[1] == 5 else null, case[1]], "passiva %s, cariche %d: a fine giro" % case)
		_until_or_take()
		_same(_duel._wiles.is_wet(), case[0] and case[1] == 5, "e al giro dopo è ancora bagnato" if case[0] and case[1] == 5 else "niente")
	_four("serpente", [PEARLS], Effect.DOWNFALL)
	_duel._set_mark(FIRE)
	_put(5)
	_pass()
	_same(_duel._mark, FIRE, "se ha già un segno resta quello")
	# La pioggia bagna anche la sabbia del compagno.
	_play([_with("serpente", Effect.DOWNFALL, [_file(PEARLS)]), _with("granchio", Effect.GOOD_STUFF, [_file(LINE)]), _plain(FURETTO)], "stratega", [], _simple)
	_put(5)
	_duel._acted[1] = 1
	_one_attack()
	_pass()
	_same(_duel._lines.value(1), 1, "e il castello del granchio tiene già in questo giro")


# --- Le carte -----------------------------------------------------------------

# Ogni firma e ogni passiva ha la sua frase, e si gioca fino in fondo con ognuna.
func _check_cards() -> void:
	for case: Array in [["megattera", [TIDE, WHOLE], [Effect.FLOTSAM_TIDE, Effect.STRANDED, Effect.NEW_SONG]], ["granchio", [LINE, CASTLES], [Effect.GOOD_STUFF, Effect.SALVAGE, Effect.PORTRAIT]],
			["ratto_canguro", [DUST, LEAPS], [Effect.DRUMMING, Effect.ON_YOURS_TOO, Effect.NEVER_THERE]], ["serpente", [PEARLS, CIRCLE], [Effect.KNOWS_YOU, Effect.ON_THE_FLY, Effect.DOWNFALL]]]:
		for effect: Effect in case[2]:
			_play_through(case[0], effect, case[1])


# Otto giri interi col mostro, le sue firme e una passiva.
func _play_through(title: String, effect: Effect, moves: Array) -> void:
	_check(_passive_of(effect) != null and not _passive_of(effect).duel_text.is_empty() and _passive_of(effect).duel_text.length() <= 100, "%s ha la sua frase" % _passive_of(effect).display_name)
	_play([_with(title, effect, moves.map(_file)), _plain(FURETTO, [_bolt(FIRE)]), _plain("medusa_ciclope", [_bolt(WATER)])], "stratega", [_plain(GEO, [_bolt(METAL)])], _simple)
	var played: int = 0
	for round_: int in 8:
		if round_ in [3, 5] and _duel._state == State.CHOOSING:
			_swap(0)
		for who: int in 3:
			if _duel._state == State.CHOOSING and _duel._can_act(who):
				for choice: int in [1 + round_ % 2, 0]:
					if choice < _duel._choice_count(who) and _duel._usable(_duel._setup.fighters[who], choice):
						_use(who, choice)
						played += 1
						break
		_pass_round()
	_check(played > 12 and not _duel.is_over(), "%s, %s: otto giri senza intoppi (%d azioni)" % [title, _passive_of(effect).display_name, played])

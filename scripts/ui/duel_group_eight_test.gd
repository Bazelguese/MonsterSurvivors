extends "res://scripts/ui/duel_group_seven_test.gd"
## Prova dell'ottavo gruppo nel duello: grillo lottatore, canocchia, casuario e diavolo spinoso
## (docs/nuovo_sistema/gli_altri_mostri.md, "L'ottavo gruppo"): scenes/tests/test_duel_group_eight.tscn.
## Le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const RING: String = "signatures/ringside"
const MUSIC: String = "signatures/face_the_music"
const PUNCH: String = "signatures/punch_drunk"
const BURST: String = "signatures/burst_your_bubble"
const PLOUGH: String = "signatures/break_new_ground"
const STONES: String = "signatures/no_stone_unturned"
const THORN: String = "signatures/thorn_in_the_side"
const TAILS: String = "signatures/heads_or_tails"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Vittorie", _check_wins)
	_group("Ringside", _check_ringside)
	_group("Face the Music", _check_music)
	_group("Cambio", _check_tag)
	_group("Rissa", _check_brawl)
	_group("Un volo e via", _check_shaken)
	_group("Bolle", _check_bubbles)
	_group("Colori", _check_colors)
	_group("Bolle fuori", _check_bubbles_outside)
	_group("Punch-Drunk", _check_punch)
	_group("Burst", _check_burst)
	_group("Colpo su colpo", _check_blow)
	_group("Bluff", _check_bluff)
	_group("Due colori", _check_two_colors)
	_group("Sassi", _check_stones)
	_group("Break New Ground", _check_plough)
	_group("No Stone", _check_no_stone)
	_group("Assist", _check_assist)
	_group("Di sponda", _check_bank)
	_group("Nelle ossa", _check_bones_feel)
	_group("Testa", _check_head)
	_group("Testa, tutti", _check_head_all)
	_group("Thorn", _check_thorn)
	_group("Heads or Tails", _check_tails)
	_group("Beve", _check_drinks)
	_group("Te la lascio", _check_left)
	_group("Polline", _check_pollen)
	_group("Carte", _check_cards)
	print("L'ottavo gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Con la riserva, chi esce è title. Le reazioni no.
func _outgoing(title: String, moves: Array, effect: Effect, outside: Array = [], ferret: Array = []) -> void:
	_play([_with(title, effect, moves.map(_file)), _plain(FURETTO, ferret), _plain("medusa_ciclope")], "stratega", [_plain("talpa_geode", outside)], func(config: DuelConfig) -> void:
		config.class_rules = false
		config.interlocks = null)


# Il boss fa un attacco su who (0 = il domatore) e nessuno interviene: quanta vita perde.
func _struck(who: int, damage: int = 60, hits: int = 1) -> float:
	_one_attack(null, hits, damage)
	_wait_help(0, who)
	var before: float = _life_now(who)
	_duel.on_action_chosen(0)
	_until_free()
	return before - _life_now(who)


func _life_now(who: int) -> float:
	return float(_duel._tamer_hp) if who == 0 else _duel._life[who - 1]


# --- Il grillo ---

func _check_wins() -> void:
	_four("grillo", [RING, MUSIC])
	_same(_held(), 1, "comincia con una vittoria")
	_boss_hits(1)
	_same(_held(), 2, "il boss attacca lui e resta in piedi: una in più")
	_boss_hits(2)
	_same(_held(), 2, "se attacca un altro no")
	_boss_hits(0)
	_same(_held(), 2, "né se attacca il domatore")
	_struck(1, 10, 3)
	_same(_held(), 3, "tre colpi dello stesso attacco valgono una")
	_knock_down()
	_same(_held(), 4, "una quando il boss va a terra")
	_put(5)
	_duel._rise()
	_boss_hits(1)
	_same(_held(), 5, "al più cinque")
	_duel._life[0] = 5.0
	_struck(1, 60)
	_same([_duel.is_fighter_down(0), _held()], [true, 0], "a terra le perde tutte")
	_duel._stand_up(0)
	_same(_held(), 0, "e rialzandosi non tornano")


func _check_ringside() -> void:
	_four("grillo", [RING])
	_use(0, 1)
	_same([_boss_states().has(S.BURN), _open_to("distratto"), _held()], [true, true, 1], "il boss brucia ed è distratto")
	_check(_said_note(0, 1).contains("−50%"), "la carta dice quanto prende (%s)" % _said_note(0, 1))
	_one_attack(null, 1, 60)
	_to_attack()
	_same(_duel._target, 0, "il primo attacco va su di lui")
	var seen: int = int(_duel._help.rows(1)[0].outcome.losses.get(1, 0))
	var before: float = _duel._life[0]
	_duel.on_action_chosen(0)
	_until_free()
	var half: float = before - _duel._life[0]
	_same([roundi(half), _held()], [seen, 2], "la carta dice quanto, e se regge è una vittoria")
	_four("grillo", [RING])
	var full: float = _struck(1, 60)
	_check(absf(half / full - 0.5) < 0.04, "a metà danno (%s e %s)" % [half, full])
	# In difesa.
	_four("grillo", [RING])
	_one_attack(null, 1, 60)
	_wait_help(0, 2)
	seen = int(_duel._help.rows(0)[1].outcome.losses.get(1, 0))
	before = _duel._life[0]
	var mate: float = _duel._life[1]
	_duel.on_action_chosen(1)
	_until_free()
	_same([roundi(before - _duel._life[0]), _duel._life[1], _held()], [seen, mate, 2], "in difesa lo prende lui, come dice la carta, ed è una vittoria sola")
	_check(absf((before - _duel._life[0]) / full - 0.5) < 0.04, "a metà")
	_four("grillo", [RING])
	_duel._life[0] = 3.0
	_guards(1, 2, 200)
	_same([_duel.is_fighter_down(0), _held()], [true, 0], "se cade non è una vittoria")


func _said_note(who: int, choice: int) -> String:
	_duel._actor = who
	_duel._offer()
	return (_last("choices_offered")[8] as PackedStringArray)[choice]


func _check_music() -> void:
	for case: Array in [[true, 3], [true, 0], [false, 3]]:
		_four("grillo", [MUSIC], Effect.NONE, 3, [_opener("spiazzato")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held(), _boss_states().has(S.BURN)], [1 + case[1] if case[0] else 1, told, case[1], true], "preparata %s, vittorie %d: un'onda più una per vittoria, e restano" % case)
	_four("grillo", [MUSIC])
	_one_attack()
	_wait_help(0, 0)
	_check(not _duel._help.rows(0)[1].usable, "in difesa non si usa")


func _check_tag() -> void:
	for on: bool in [true, false]:
		_outgoing("grillo", [RING], Effect.TAG_TEAM if on else Effect.NONE, [_bolt(METAL), _bolt(METAL)])
		_change(0)
		var row: PackedInt32Array = _matchups(0)
		_same(row[1], 1 if on else _duel._matchup(METAL), "la carta di chi entra %s" % ("dice debolezza" if on else "dice com'è"))
		_check(_said_note(0, 1).contains("come su una debolezza") == on, "e lo scrive")
		var told: int = _promised(0, 1)
		var stagger: float = _duel._stagger
		var done: int = _use(0, 1)
		_same(done, told, "fa quello che promette")
		_same(_duel._stagger - stagger, float(int(on)), "e riempie lo Squilibrio" if on else "senza Squilibrio")
		_check(_said_note(0, 2).contains("come su una debolezza") == false, "una mossa sola")
		if on:
			_check(_promised(0, 2) < done, "la seconda vale di meno (%d e %d)" % [done, _promised(0, 2)])
	_outgoing("grillo", [RING], Effect.TAG_TEAM, [_bolt(METAL)])
	_duel._life[0] = 1.0
	_duel._drain(0, 5, false)
	_change(0)
	_same(_matchups(0)[1], _duel._matchup(METAL), "da a terra non tocca la mano a nessuno")


func _matchups(who: int) -> PackedInt32Array:
	_duel._actor = who
	_duel._offer()
	return _last("choices_offered")[5]


func _check_brawl() -> void:
	for on: bool in [true, false]:
		_four("grillo", [RING], Effect.BRAWL if on else Effect.NONE)
		_knock_down()
		_duel._rise()
		_same(_boss_states().has(S.CONFUSED), on, "rialzandosi il boss %s" % ("è confuso" if on else "è com'era"))
	_four("grillo", [RING], Effect.BRAWL)
	_knock_down()
	_duel._life[0] = 1.0
	_duel._drain(0, 5, false)
	_duel._rise()
	_same(_boss_states().has(S.CONFUSED), false, "se il grillo è a terra no")


func _check_shaken() -> void:
	for on: bool in [true, false]:
		_outgoing("grillo", [RING], Effect.SHAKEN_OFF if on else Effect.NONE)
		_put(4)
		_duel._drain(0, 5000, false)
		_same(_held(), 0, "cade e le perde")
		_duel._stand_up(0)
		_change(0)
		_pass_round()
		_duel._entrant = 0
		_duel._orders.give(SWAP, 1)
		_same([_duel._setup.fighters[0].monster.resource_path.get_file(), _held()], ["grillo.tres", 4 if on else 0], "rialzato, esce e rientra: %s" % ("le ritrova" if on else "restano zero"))
	_outgoing("grillo", [RING], Effect.SHAKEN_OFF)
	_put(3)
	_change(0)
	_pass_round()
	_duel._entrant = 0
	_duel._orders.give(SWAP, 1)
	_same(_held(), 3, "se non è caduto rientra con le sue")


# --- La canocchia ---

func _check_bubbles() -> void:
	_four("canocchia", [PUNCH, BURST], Effect.NONE, 3, [_bolt(METAL)])
	_same(_held(), 0, "comincia senza bolle")
	_use(0, 0)
	_same(_held(), 1, "una a ogni sua azione")
	_check(_waiting().contains("bolle: 1 Acqua"), "si legge accanto al boss (%s)" % _waiting())
	_put(3)
	var before: float = _duel._boss_hp
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	_same([_held(), before - _duel._boss_hp], [2, float(_duel._moves.damage_now(9.0, _duel._setup.fighters[0].power_multiplier, WATER, false, false, 0.0, true, _duel._stats.reach(0)))], "a fine giro ne scoppia una, e ferisce")
	_check(_count("lone_moment_started") > 0, "insieme agli altri effetti")
	_put(0)
	_four("canocchia", [PUNCH])
	before = _duel._boss_hp
	_boss_hits(1)
	_same(_duel._boss_hp, before, "senza bolle non succede niente")


func _check_colors() -> void:
	_four("canocchia", [BURST], Effect.NONE, 3, [_bolt(FIRE)], [_strike(NATURE, func(data: DuelMoveData) -> void: data.damage = 0.0)])
	_put(2)
	_use(1, 1)
	_same(_colors_now(), [FIRE, FIRE], "la mossa di un compagno che colpisce le colora")
	_duel._lines.gain(0, 1)
	_same(_colors_now(), [FIRE, FIRE, WATER], "quelle dopo sono d'Acqua")
	_check(_waiting().contains("bolle: 2 Fuoco, 1 Acqua"), "e si legge (%s)" % _waiting())
	_use(2, 1)
	_same(_colors_now(), [FIRE, FIRE, WATER], "una mossa che non colpisce no")
	_pass_round()
	_same(_colors_now(), [FIRE, WATER], "scoppia per prima la più vecchia")
	_use(1, 0)
	_same(_colors_now().back(), WATER, "un attacco base non colora")
	_four("canocchia", ["fire/flare"])
	_put(2)
	_use(0, 1)
	_same(_colors_now()[0], WATER, "né una mossa sua")


func _colors_now(who: int = 0) -> Array:
	return _duel._bouts._set_of(_duel._setup.fighters[who], _duel._lines.value(who)).map(func(bubble: Array) -> TypeData: return bubble.back())


func _check_bubbles_outside() -> void:
	_outgoing("canocchia", [PUNCH], Effect.NONE, [_bolt(FIRE)], [_bolt(FIRE)])
	_put(3)
	_change(0)
	_check(_waiting().contains("bolle: 3 Acqua"), "se esce le bolle restano (%s)" % _waiting())
	_use(1, 1)
	_check(_waiting().contains("bolle: 3 Fuoco"), "e si colorano (%s)" % _waiting())
	var before: float = _duel._boss_hp
	_one_attack(null, 1, 10)
	_wait_help(0, 2)
	_same([_duel._bench.seats[0].line[1], _duel._boss_hp < before], [2, true], "ne scoppia una a giro anche da fuori")
	_duel.on_action_chosen(0)
	_until_free()
	_duel._entrant = 0
	_duel._orders.give(SWAP, 1)
	_same([_held(), _colors_now()], [2, [FIRE, FIRE]], "rientrando le ritrova")
	_duel._drain(0, 5000, false)
	_same(_held(), 2, "anche da a terra restano")
	_pass_round()
	_same(_held(), 1, "e scoppiano da sole")


func _check_punch() -> void:
	_four("canocchia", [PUNCH])
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.SLOW), _open_to("logorato")], [told, 3, true, true], "un colpo: tre bolle, lento, logorato")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("canocchia", [PUNCH])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.65) < 0.04, "in difesa un terzo in meno (%s)" % [lost])
	_same(_held(), 1, "e resta una bolla")


func _check_burst() -> void:
	for prepared: bool in [true, false]:
		_play([_with("canocchia", Effect.NONE, [_file(BURST)]), _plain(FURETTO, [_opener("distratto")]), _plain("medusa_ciclope", [_bolt(BOLT)])], "stratega", [], _simple, [WATER] as Array[TypeData])
		_duel.config.actions_per_round = 9
		_duel._refill_actions()
		_duel.chart = _duel.chart.duplicate() as TypeChart
		_duel.chart.reactions = []
		_put(2)
		_use(2, 1)
		_duel._lines.gain(0, 1)
		if prepared:
			_use(1, 1)
			_duel._bouts._bubbles[_duel._setup.fighters[0]] = [[BOLT], [BOLT], [WATER]]
		var each: Array = _colors_now()
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		var best: int = _matchups(0)[1]
		var done: int = _use(0, 1)
		_same([hits, done], [3 if prepared else 1, told], "un colpo per bolla, come dice la carta" if prepared else "da sola uno")
		_same(best, each.map(_duel._matchup).max() if prepared else _duel._matchup(each[0]), "la carta dice la debolezza migliore fra le bolle")
		_same(_held(), 0 if prepared else 4, "le bolle finiscono" if prepared else "le bolle restano, più quella di ogni azione")
	# Ognuna col suo elemento.
	var sums: Array[int] = []
	for colors: Array in [[BOLT, BOLT], [WATER, WATER], [BOLT, WATER]]:
		_play([_with("canocchia", Effect.NONE, [_file(BURST)]), _plain(FURETTO, [_opener("distratto")])], "cacciatore", [], _simple, [WATER] as Array[TypeData])
		_use(1, 1)
		_put(2)
		_duel._bouts._bubbles[_duel._setup.fighters[0]] = [[colors[0]], [colors[1]]]
		sums.append(_use(0, 1))
	_check(sums[0] > sums[1] and absi(sums[0] + sums[1] - sums[2] * 2) <= 2, "ogni bolla vale col suo elemento (%s)" % [sums])
	_four("canocchia", [BURST])
	_same([_tells(0, 1), _use(0, 1) > 0], [1, true], "senza bolle un colpo d'Acqua")


func _simple(config: DuelConfig) -> void:
	config.class_rules = false
	config.interlocks = null
	config.orders = true


func _check_blow() -> void:
	for on: bool in [true, false]:
		_four("canocchia", [PUNCH], Effect.BLOW_FOR_BLOW if on else Effect.NONE)
		_boss_hits(1)
		_same(_held(), int(on), "il boss la colpisce: %s" % ("una bolla" if on else "niente"))
		_boss_hits(2)
		_same(_held(), 0, "colpisce un altro: niente, e quella è scoppiata")
		_guards(1, 2)
		_same(_held(), 1 + int(on), "quando interviene %s" % ("una in più di quella del pugno" if on else "solo quella del pugno"))


func _check_bluff() -> void:
	for on: bool in [true, false]:
		_four("canocchia", [PUNCH], Effect.BLUFF if on else Effect.NONE)
		_duel._life[0] = 340.0
		_struck(1, 10)
		_check(_duel._life[0] > 0.0 and _duel._life[0] < _duel._max_life[0] * 0.3333, "scende sotto un terzo (%s)" % _duel._life[0])
		_same(_duel._bouts.shuns(0), on, "il boss %s" % ("non la guarda" if on else "la può guardare"))
		if not on:
			continue
		_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "il boss non la guarda", "e si legge sulla casella")
		_duel._dealt_by.fill(0.0)
		_duel._dealt_by[0] = 9000.0
		_duel._boss_attack_count = 0
		_same(_duel._next_target(true) != 0, true, "il prossimo va su un altro, anche se è lei che gli ha fatto più male")
		_to_attack()
		_check(_duel._target != 0, "e ci va davvero (%d)" % _duel._target)
		_duel.on_action_chosen(0)
		_until_free()
		_same(_duel._bouts.shuns(0), false, "poi torna come prima")
		_struck(1, 5)
		_check(_duel._life[0] > 0.0, "la colpisce ancora")
		_same(_duel._bouts.shuns(0), false, "una volta per duello")


func _check_two_colors() -> void:
	for on: bool in [true, false]:
		_play([_with("canocchia", Effect.TWO_COLORS if on else Effect.NONE, [_file(BURST)]), _plain(FURETTO, [_bolt(FIRE), _opener("distratto")]), _plain("medusa_ciclope", [_bolt(BOLT)])], "stratega", [], _simple)
		_put(3)
		_use(1, 1)
		_check(_waiting().contains("Acqua e Fuoco") == on, "la bolla tiene %s (%s)" % ["due colori" if on else "l'ultimo", _waiting()])
		var before: int = _count("reaction_triggered")
		_one_attack(null, 1, 10)
		_wait_help(0, 1)
		_same(_count("reaction_triggered") - before, int(on), "scoppiando %s" % ("fa la reazione fra i due" if on else "non reagisce"))
		_duel.on_action_chosen(0)
		_until_free()
	_play([_with("canocchia", Effect.TWO_COLORS, [_file(BURST)]), _plain(FURETTO, [_opener("distratto")]), _plain("medusa_ciclope", [_bolt(BOLT)])], "stratega", [], _simple)
	_put(3)
	_use(1, 1)
	_check(_said(0, 1).contains("fra due colori"), "la carta di Burst lo dice (%s)" % _said(0, 1))
	_duel._drop_mark()
	var before: int = _count("reaction_triggered")
	_use(0, 1)
	_same(_count("reaction_triggered") - before, 1, "tre bolle con due colori: una reazione sola")
	_same(_duel._bouts._mixed, true, "in questo giro è fatta")
	_pass_round()
	_same(_duel._bouts._mixed, false, "al giro dopo si può ancora")


# --- Il casuario ---

func _check_stones() -> void:
	_four("casuario", [PLOUGH, STONES])
	_same(_held(), 0, "comincia senza sassi")
	_boss_hits(2)
	_same(_held(), 1, "uno a fine giro")
	_knock_down()
	_same(_held(), 2, "uno quando il boss va a terra")
	_duel._rise()
	for k: int in 5:
		_boss_hits(2)
	_same(_held(), 5, "al più cinque")


func _check_plough() -> void:
	_four("casuario", [PLOUGH])
	_use(0, 1)
	_same([_held(), _boss_states().has(S.UNBALANCED), _open_to("spiazzato")], [2, true, true], "due sassi, sbilanciato, spiazzato")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("casuario", [PLOUGH])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.55) < 0.04, "in difesa quasi metà in meno (%s)" % [lost])
	_same(_held(), 2, "un sasso solo, più quello di fine giro")


func _check_no_stone() -> void:
	for prepared: bool in [true, false]:
		_four("casuario", [STONES], Effect.NONE, 3, [_opener("logorato")])
		if prepared:
			_use(1, 1)
		_put(4)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [4 if prepared else 1, told, 0 if prepared else 4], "un sasso per tacca, e le spende" if prepared else "da sola uno, e restano")


func _check_assist() -> void:
	for on: bool in [true, false]:
		_four("casuario", [PLOUGH], Effect.ASSIST if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(BOLT)])
		_use(1, 1)
		_check(_worked(Effect.ASSIST) == 0, "prima della sua mossa niente")
		_pass_round()
		_use(0, 1)
		var held: int = _held()
		_check(_said_note(1, 1).contains("un sasso") == on, "la carta del compagno %s" % ("lo dice" if on else "tace"))
		var stone: int = _duel._bouts.stone_damage(0, FIRE) if on else 0
		var told: int = _promised(1, 1)
		_same([_use(1, 1) - told, held - _held()], [stone, int(on)], "la prima mossa di un compagno %s" % ("tira un sasso, e costa una tacca" if on else "è come le altre"))
		var again: int = _promised(2, 1)
		_same(_use(2, 1), again, "la seconda no")
	_four("casuario", [PLOUGH], Effect.ASSIST, 3, [_bolt(FIRE)])
	_use(0, 1)
	_put(0)
	_check(not _said_note(1, 1).contains("un sasso"), "senza sassi non c'è")
	_four("casuario", [PLOUGH], Effect.ASSIST, 3, [_bolt(FIRE)])
	_use(0, 1)
	_pass_round()
	_check(not _said_note(1, 1).contains("un sasso"), "vale solo in quel giro")


func _check_bank() -> void:
	var done: Array[int] = []
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("casuario", [STONES], Effect.BANK_SHOT if case[0] else Effect.NONE, 3, [_opener("logorato")], [_effect(DuelMoveEffect.Kind.BARRIER, func(effect: DuelMoveEffect) -> void: effect.amount = 80.0)])
		_use(1, 1)
		if case[1]:
			_use(2, 1)
		_put(4)
		_check(_said_note(0, 1).contains("di sponda") == (case[0] and case[1]), "passiva %s, barriera %s: la carta" % case)
		var told: int = _promised(0, 1)
		done.append(_use(0, 1))
		_same(done[-1], told, "fa quello che promette")
	_check(absf(done[0] / float(done[1]) - 1.5) < 0.05 and done[1] == done[2], "con la barriera ogni sasso ne fa un altro a metà (%s)" % [done])


func _check_bones_feel() -> void:
	for on: bool in [true, false]:
		_four("casuario", [PLOUGH], Effect.IN_THE_BONES if on else Effect.NONE)
		_duel._special_round = _duel._round
		_duel._warn_special()
		_same(_duel._stagger, int(on), "prepara lo speciale: %s" % ("una tacca di Squilibrio" if on else "niente"))
		_duel._warn_special()
		_same(_duel._stagger, int(on), "una volta per turno")
	for on: bool in [true, false]:
		_four("casuario", [PLOUGH], Effect.IN_THE_BONES if on else Effect.NONE, 3, [], [], true, [FIRE] as Array[TypeData])
		_duel._rule = DuelBossRule.new(_duel, load("res://data/bosses/rules/lombrico.tres"))
		_duel._rule.begin_turn()
		_same([_duel._rule.charge, _duel._stagger], [1, int(on)], "si carica per la sua regola: %s" % ("una tacca" if on else "niente"))


# --- Il diavolo ---

func _check_head() -> void:
	var full: float = 0.0
	var halved: float = 0.0
	for who: int in [2, 0, 1]:
		_four("diavolo", [THORN])
		_same(_held(), 5, "comincia con tutti i morsi")
		_check(_waiting().contains("testa finta"), "si legge accanto al boss")
		_put(1)
		full = _struck(who)
		_same(_held(), 2, "con meno di due non scatta, e a fine giro ne torna uno")
		_put(4)
		_one_attack(null, 1, 60)
		_wait_help(0, who)
		var seen: int = int(_duel._help.rows(0)[0].outcome.losses.get(who, 0))
		var before: float = _life_now(who)
		_duel.on_action_chosen(0)
		_until_free()
		halved = before - _life_now(who)
		_same([roundi(halved), _held()], [seen, 3], "su %s: la carta promette quello che succede, costa due e ne torna uno" % ["il domatore", "di lui", "un compagno"][who])
		_check(absf(halved / full - 0.5) < 0.04, "metà danno (%s e %s)" % [halved, full])
	_four("diavolo", [THORN])
	_duel._drain(0, 5000, false)
	_check(not _waiting().contains("testa finta"), "a terra non c'è più")
	_same([_struck(2), _held()], [_plain_blow(), 5], "e non protegge")
	# Solo il primo attacco del turno.
	_four("diavolo", [THORN])
	_one_attack(null, 1, 60)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, 2)
	var life: float = _duel._life[1]
	_duel.on_action_chosen(0)
	for k: int in 6000:
		if _duel._attacks_done == 1 and _duel._state == State.INTERVENING:
			break
		_duel.advance(STEP)
	var first: float = life - _duel._life[1]
	_same([_held(), _duel._bouts.head_share()], [3, 1.0], "il secondo attacco del turno non lo prende la testa (primo: %s)" % first)
	# Speciale: non conta.
	_four("diavolo", [THORN])
	_duel._special_now = true
	_duel._bouts.attack_begins()
	_same(_duel._bouts.head_share(), 1.0, "quello speciale non lo tocca")
	_duel._special_now = false
	_duel._bouts.attack_begins()
	_same(_duel._bouts.head_share(), 0.5, "e il primo normale dopo sì")
	# L'acqua.
	_four("diavolo", [THORN], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_put(0)
	_use(1, 1)
	_same(_held(), 0, "una mossa di Fuoco non dà niente")
	_use(2, 1)
	_same(_held(), 5, "una mossa d'Acqua di un compagno li riempie tutti")


# Quanto fa al furetto lo stesso attacco senza testa finta.
func _plain_blow() -> float:
	var kept: DuelSystem = _duel
	_duel = null
	_four("diavolo", [THORN])
	_duel._drain(0, 5000, false)
	_duel._lines.spend(0)
	var out: float = _struck(2)
	_duel.free()
	_duel = kept
	return out


func _check_head_all() -> void:
	var lost: Array[Array] = []
	for on: bool in [false, true]:
		_four("diavolo", [THORN])
		if not on:
			_put(0)
		var boss: BossData = _duel.boss.duplicate() as BossData
		var attack: BossAttackData = BossAttackData.new()
		attack.display_name = "Spazzata"
		attack.damage_per_hit = 60
		attack.gesture = BossAttackData.Gesture.SWEEP
		attack.hit_delays = PackedFloat32Array([0.2])
		boss.attacks = [attack] as Array[BossAttackData]
		boss.body = boss.body.duplicate() as BossBodyData
		boss.body.attacks = [] as Array[BossAttackData]
		boss.special = null
		boss.rule = null
		_duel.boss = boss
		_duel.config.attacks_per_turn = 1
		_duel.config.attacks_low_hp = 1
		_to_attack()
		_same(_duel._blows.shields_all(), true, "il colpo prende tutti")
		var seen: DuelInterventions.Outcome = _duel._help.rows(0)[0].outcome
		var before: Array = range(4).map(_life_now)
		_duel.on_action_chosen(0)
		_until_free()
		var after: Array = range(4).map(_life_now)
		var now: Array = range(4).map(func(who: int) -> int: return roundi(before[who] - after[who]))
		_same(now, range(4).map(func(who: int) -> int: return int(seen.losses.get(who, 0))), "la carta promette quello che succede")
		lost.append(now)
	_check(range(4).all(func(who: int) -> bool: return absf(lost[1][who] / float(lost[0][who]) - 0.5) < 0.08), "metà a testa (%s)" % [lost])


func _check_thorn() -> void:
	_four("diavolo", [THORN])
	_check(_said_note(0, 1).contains("a ogni suo attacco"), "la carta dice quanto (%s)" % _said_note(0, 1))
	_use(0, 1)
	_same([_boss_states().has(S.WEAKENED), _open_to("logorato"), _held()], [true, true, 5], "indebolito, logorato")
	for turn: int in 3:
		var before: float = _duel._boss_hp
		_one_attack(null, 1, 10)
		_duel.config.attacks_per_turn = 2
		_duel.config.attacks_low_hp = 2
		_pass_round()
		var stung: int = _count_damage("Thorn in the Side")
		_events.erase("boss_state_damage")
		_check((stung == 2 and _duel._boss_hp < before) if turn < 2 else stung == 0, "turno %d: %d punture, una per attacco" % [turn + 1, stung])
	_four("diavolo", [THORN])
	_use(0, 1)
	_pass_round()
	_use(0, 1)
	_same(_duel._moves.traps_armed(), 1, "una sola alla volta")
	var lost: Array[float] = []
	var hurt: float = 0.0
	for choice: int in [0, 1]:
		_four("diavolo", [THORN])
		_put(0)
		var before: float = _duel._boss_hp
		lost.append(_taken(choice))
		hurt = before - _duel._boss_hp
	_check(absf(lost[1] / lost[0] - 0.7) < 0.04 and hurt >= 5.0, "in difesa −30%% e il boss si fa male (%s, %d)" % [lost, hurt])


func _count_damage(title: String) -> int:
	return (_events.get("boss_state_damage", []) as Array).filter(func(args: Array) -> bool: return args[0] == title).size()


func _check_tails() -> void:
	var done: Array[int] = []
	for case: Array in [[true, 5], [true, 0], [false, 0]]:
		_four("diavolo", [TAILS], Effect.NONE, 3, [_opener("distratto")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_check(_said_note(0, 1).contains("il secondo") == (case[0] and case[1] == 0), "la carta dice quanto è più forte il secondo (%s)" % _said_note(0, 1))
		done.append(_use(0, 1))
		_same([hits, done[-1], _held()], [2, told, 5], "preparata %s, morsi %d: due colpi, e tornano tutti" % case)
	_check(absf(done[1] / float(done[0]) - 1.5) < 0.03, "a testa finita il secondo vale il doppio (%s)" % [done])


func _check_drinks() -> void:
	for case: Array in [[true, 1, WATER], [true, 5, WATER], [true, 1, FIRE], [false, 1, WATER]]:
		_four("diavolo", [THORN], Effect.DRINKS_SKIN if case[0] else Effect.NONE, 3)
		_put(case[1])
		_duel._set_mark(case[2], 1)
		var works: bool = case[0] and case[1] < 5 and case[2] == WATER
		_one_attack(null, 1, 10)
		_wait_help(0, 2)
		_same([_duel._mark == null, _held()], [works, case[1] + (2 if works else 0)], "passiva %s, morsi %d, segno di %s" % [case[0], case[1], (case[2] as TypeData).display_name])


func _check_left() -> void:
	for case: Array in [[true, 5], [true, 1], [false, 5]]:
		_outgoing("diavolo", [THORN], Effect.LEFT_BEHIND if case[0] else Effect.NONE, [_bolt(FIRE)])
		_put(case[1])
		_change(0)
		_use(1, 0)
		var works: bool = case[0] and case[1] >= 2
		_check(_waiting().contains("testa finta") == works, "uscito con %d morsi, passiva %s" % [case[1], case[0]])
		var first: float = _struck(2)
		var second: float = _struck(2)
		_check(absf(first / second - (0.5 if works else 1.0)) < 0.04, "il primo attacco del turno dopo %s, quello dopo ancora intero (%s, %s)" % ["fa metà" if works else "è intero", first, second])
		_same(_duel._bench.seats[0].line[1], case[1], "fuori i suoi morsi restano quelli")


func _check_pollen() -> void:
	for on: bool in [true, false]:
		_four("diavolo", [THORN], Effect.POLLEN if on else Effect.NONE)
		var grown: Array[int] = []
		for k: int in 10:
			_put(5)
			_boss_hits(2)
			grown.append(_duel._bouts.cacti.size())
		_same(grown, [0, 0, 1, 1, 1, 2, 2, 2, 2, 2] if on else [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "ogni tre attacchi un cactus, al più due" if on else "senza la passiva niente")
		_events.erase("boss_state_damage")
		_put(0)
		_boss_hits(2)
		_same(_count_damage("cactus"), 2 if on else 0, "pungono a ogni attacco")
		_same(_duel._moves.distinct_things(), int(on), "e contano fra le cose in campo")
		if on:
			_check(_waiting().contains("cactus ×2"), "si legge (%s)" % _waiting())
	_four("diavolo", [THORN], Effect.POLLEN)
	for k: int in 3:
		_put(1)
		_boss_hits(2)
	_same(_duel._bouts.cacti.size(), 0, "gli attacchi che la testa non prende non contano")


# --- Le carte ---

# Ogni firma e ogni passiva ha la sua frase, corta, e si gioca fino in fondo con ognuna.
func _check_cards() -> void:
	for case: Array in [["grillo", [RING, MUSIC], [Effect.TAG_TEAM, Effect.BRAWL, Effect.SHAKEN_OFF]], ["canocchia", [PUNCH, BURST], [Effect.BLOW_FOR_BLOW, Effect.BLUFF, Effect.TWO_COLORS]],
			["casuario", [PLOUGH, STONES], [Effect.ASSIST, Effect.BANK_SHOT, Effect.IN_THE_BONES]], ["diavolo", [THORN, TAILS], [Effect.DRINKS_SKIN, Effect.LEFT_BEHIND, Effect.POLLEN]]]:
		for effect: Effect in case[2]:
			_play([_with(case[0], effect, (case[1] as Array).map(_file)), _plain(FURETTO, [_bolt(FIRE)]), _plain("medusa_ciclope", [_bolt(WATER)])], "stratega", [_plain("talpa_geode", [_bolt(METAL)])], _simple)
			var played: int = 0
			for round_: int in 8:
				for who: int in 3:
					if _duel._state == State.CHOOSING and _duel._can_act(who):
						for choice: int in [1 + round_ % 2, 0]:
							if choice < _duel._choice_count(who) and _duel._usable(_duel._setup.fighters[who], choice):
								_use(who, choice)
								played += 1
								break
				_pass_round()
			_check(played > 12 and not _duel.is_over(), "%s, %s: otto giri senza intoppi (%d azioni)" % [case[0], _passive_of(effect).display_name, played])

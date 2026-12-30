extends "res://scripts/ui/duel_group_five_test.gd"
## Prova del sesto gruppo nel duello: cuculo, martin pescatore, istrice e lucciola
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il sesto gruppo"): scenes/tests/test_duel_group_six.tscn.
## Le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const BOLT: TypeData = preload("res://data/types/lightning.tres")
const MOUTH: String = "signatures/big_mouth"
const NEST: String = "signatures/empty_nest"
const DIVE: String = "signatures/deep_dive"
const MIRRORS: String = "signatures/hall_of_mirrors"
const PINS: String = "signatures/pins_and_needles"
const BLUE: String = "signatures/bolt_from_the_blue"
const LAMP: String = "signatures/spotlight"
const DARK: String = "signatures/lights_out"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Inganno", _check_wile)
	_group("Big Mouth", _check_mouth)
	_group("Empty Nest", _check_nest)
	_group("Genitori", _check_parents)
	_group("Uovo", _check_egg)
	_group("Rapace", _check_raptor)
	_group("Pazienza", _check_patience)
	_group("Deep Dive", _check_dive)
	_group("Specchi", _check_mirrors)
	_group("Acqua vera", _check_water)
	_group("Contro il ramo", _check_branch)
	_group("Specchietto", _check_lark)
	_group("Aculei", _check_quills)
	_group("Bolt", _check_blue)
	_group("Contropiede", _check_counterfoot)
	_group("Infilzati", _check_skewered)
	_group("Attira fulmini", _check_rod)
	_group("Luce", _check_light)
	_group("Spotlight", _check_lamp)
	_group("Lights Out", _check_dark)
	_group("Interruttore", _check_switch_light)
	_group("Luce amara", _check_bitter)
	_group("Falsa luce", _check_false_light)
	print("Il sesto gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il boss attacca chi si vuole e il mostro in prova interviene con la voce choice.
func _guards(choice: int, target: int = 0, damage: int = 10) -> DuelInterventions.Outcome:
	_one_attack(null, 1, damage)
	_wait_help(0, target)
	var seen: DuelInterventions.Outcome = _duel._help.rows(0)[choice].outcome
	_duel.on_action_chosen(choice)
	_until_free()
	return seen


# Il boss è aperto adesso, per una mossa che chiude, dallo stato opening.
func _open_to(opening: String) -> bool:
	var closer: DuelMoveData = _duel._moves.version_of(_role(DuelMoveData.Role.CLOSE, opening))
	return range(1, 3).any(func(who: int) -> bool: return _duel._moves.is_opened(who, closer))


func _skips() -> int:
	return _count("boss_attack_skipped")


# --- Il cuculo ---

func _check_wile() -> void:
	_four("cuculo", [MOUTH])
	_same(_held(), 0, "si comincia senza inganno")
	_boss_hits(0)
	_same(_held(), 1, "una tacca se il boss attacca il domatore")
	_boss_hits(2)
	_same(_held(), 2, "o un compagno")
	_boss_hits(1)
	_same(_held(), 2, "se attacca lui no")
	_guards(1)
	_same(_held(), 4, "difendendo una, più quella dell'attacco agli altri")


func _check_mouth() -> void:
	_four("cuculo", [MOUTH])
	var stagger: float = _duel._stagger
	_check(_duel._moves.version_of(_file(MOUTH)).text.contains("+2 inganno"), "la carta dice le tacche")
	_use(0, 1)
	_same([_held(), _duel._stagger > stagger, _boss_states().has(S.CORRUPTED), _open_to("spiazzato")], [2, true, true, true], "due tacche, un passo di Squilibrio, corrotto e spiazzato")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("cuculo", [MOUTH])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.67) < 0.04, "in difesa un terzo di danno in meno (%s)" % [lost])


func _check_nest() -> void:
	for prepared: bool in [false, true]:
		_four("cuculo", [NEST], Effect.NONE, 3, [_opener("logorato")])
		if prepared:
			_use(1, 1)
		_put(4)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(NEST))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _held()], [told, 4 if prepared else 1, 0 if prepared else 4], "preparata: una raffica per tacca" if prepared else "da sola: una raffica sola, e l'inganno resta")
	_pass_round()
	_check(_duel.is_resting(0, 1), "il giro dopo riposa")
	_four("cuculo", [NEST])
	_one_attack()
	_wait_help(0, 0)
	_check(_duel._help.rows(0).all(func(row: DuelInterventions.Row) -> bool: return row.style < 0 or not row.usable), "in difesa non serve")


func _check_parents() -> void:
	var lost: Array[float] = []
	for notches: int in [2, 3]:
		_four("cuculo", [MOUTH], Effect.DOTING_PARENTS)
		_put(notches)
		var life: float = _duel._life[0]
		_boss_hits(1, null, 60)
		lost.append(life - _duel._life[0])
		_same([_held(), _open_to("spiazzato")], [0 if notches == 3 else 2, notches == 3], "con %d tacche %s" % [notches, "lo difendono, ne costa 3 e il boss parte spiazzato" if notches == 3 else "non basta"])
	_check(absf(lost[1] / lost[0] - 0.5) < 0.03, "e il colpo su di lui fa metà (%s)" % [lost])


func _check_egg() -> void:
	for on: bool in [false, true]:
		_play([_with("cuculo", Effect.EGG_IN_NEST if on else Effect.NONE, [_file(MOUTH)]), _plain(FURETTO), _plain("medusa_ciclope")], "stratega", [_plain("talpa_geode")])
		_one_attack(null, 1, 60)
		_duel._bench.swap(0, 0)
		_same(_waiting().contains("uovo nel nido"), on, "uscendo %s" % ("lascia l'uovo, e si legge" if on else "senza la passiva niente"))
		var tamer: int = _duel._tamer_hp
		var lives: float = _duel._life[0] + _duel._life[1] + _duel._life[2]
		_pass_round()
		_same([_skips(), _duel._tamer_hp == tamer and is_equal_approx(_duel._life[0] + _duel._life[1] + _duel._life[2], lives)], [int(on), on], "il boss %s" % ("cova l'uovo: nessuno si fa male" if on else "attacca"))
		if on:
			_check(not _waiting().contains("uovo nel nido"), "e l'uovo è finito")


func _waiting() -> String:
	return " | ".join(_duel._moves.waiting())


func _check_raptor() -> void:
	var lost: Array[float] = []
	for on: bool in [false, true]:
		_four("cuculo", [MOUTH, "corruption/miasma"], Effect.FAKE_RAPTOR if on else Effect.NONE)
		_use(0, 1)
		lost.append(_taken(0))
	_check(absf(lost[1] / lost[0] - 0.5) < 0.04, "dopo una sua firma il primo attacco fa metà (%s)" % [lost])
	_four("cuculo", [MOUTH, "corruption/miasma"], Effect.FAKE_RAPTOR)
	_use(0, 2)
	_pass()
	_same(_worked(Effect.FAKE_RAPTOR), 0, "con un'altra mossa no")


# --- Il martin pescatore ---

func _check_patience() -> void:
	_four("martin", [DIVE, MIRRORS])
	_same(_held(), 0, "si comincia senza pazienza")
	_boss_hits(0)
	_same(_held(), 2, "due se nel giro non agisce")
	_use(0, 2)
	_boss_hits(0)
	_same(_held(), 2, "se agisce niente")
	_guards(1)
	_same(_held(), 5, "ferma due, e difendendo una")


func _check_dive() -> void:
	var hurt: Array[int] = []
	for notches: int in [0, 4]:
		_four("martin", [DIVE], Effect.NONE, 3, [_opener("distratto")])
		_use(1, 1)
		_put(notches)
		var told: int = _promised(0, 1)
		var damage: int = _use(0, 1)
		hurt.append(damage)
		_same([damage, _held()], [told, 0], "con %d tacche fa quello che promette, e le spende" % notches)
	_check(hurt[1] > hurt[0] * 1.4, "più pazienza, più danno (%s)" % [hurt])
	_four("martin", [DIVE])
	_put(4)
	_use(0, 1)
	_same(_held(), 4, "da sola non le spende")
	var before: int = _duel._boss_hp
	var seen: DuelInterventions.Outcome = _guards(1)
	_check(before - _duel._boss_hp > 0 and before - _duel._boss_hp == seen.boss_damage, "in difesa ferisce quanto promette (%d, %d)" % [before - _duel._boss_hp, seen.boss_damage])


func _check_mirrors() -> void:
	var hurt: Array[int] = []
	for on: bool in [false, true]:
		_four("martin", [MIRRORS], Effect.NONE, 3, [_bolt(WATER, 40.0)])
		if on:
			_use(0, 1)
			_same([_open_to("distratto"), _boss_states().has(S.ARMOR_BROKEN)], [true, true], "distratto, con l'armatura rotta")
			_boss_states().consume(S.ARMOR_BROKEN)
			_check(_note_of(1, 1).contains("specchi"), "la carta del compagno lo dice (%s)" % _note_of(1, 1))
			_check(_waiting().contains("rimbalzano"), "e anche i foglietti del boss (%s)" % _waiting())
		hurt.append(_use(1, 1))
	_check(absf(float(hurt[1]) / hurt[0] - 1.0 - _duel._wiles.mirror_share(1)) < 0.03 and _duel._wiles.mirror_share(1) >= 0.3, "la mossa del compagno colpisce ancora, più piano (%s)" % [hurt])
	_same(_duel._wiles.mirror_share(0), 0.0, "le sue no")
	_boss_hits(0)
	_check(_duel._wiles.mirror_share(1) > 0.0, "restano anche il giro dopo")
	_boss_hits(0)
	_same(_duel._wiles.mirror_share(1), 0.0, "e poi finiscono")
	_four("martin", [MIRRORS])
	var before: int = _duel._boss_hp
	var seen: DuelInterventions.Outcome = _guards(1, 0, 40)
	_check(seen.boss_damage > 0 and before - _duel._boss_hp == seen.boss_damage, "in difesa un pezzo torna al boss, quanto promesso (%d, %d)" % [before - _duel._boss_hp, seen.boss_damage])


func _check_water() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("martin", [DIVE], Effect.REAL_WATER if case[0] else Effect.NONE, 3, [_opener("distratto")], [_bolt(WATER)])
		_use(1, 1)
		if case[1]:
			_use(2, 1)
		_put(4)
		_same(_said(0, 1).contains("metà delle tacche"), case[0] and case[1], "la carta %s" % ("lo dice" if case[0] and case[1] else "tace"))
		_use(0, 1)
		_same(_held(), 2 if case[0] and case[1] else 0, "passiva %s, segno d'Acqua %s" % case)


func _check_branch() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("martin", [DIVE], Effect.AGAINST_BRANCH if case[0] else Effect.NONE, 3, [_effect(DuelMoveEffect.Kind.LINGER)])
		if case[1]:
			_use(1, 1)
		var stagger: float = _duel._stagger
		var weak: bool = _duel._matchup(_file(DIVE).type) > 0
		_use(0, 1)
		_same(_duel._stagger > stagger, case[0] and case[1] or weak, "passiva %s, una cosa in campo %s" % case)
	_check(_worked(Effect.AGAINST_BRANCH) <= 1, "una volta per giro")


func _check_lark() -> void:
	for on: bool in [false, true]:
		_four("martin", [DIVE], Effect.LARK_MIRROR if on else Effect.NONE)
		_use(0, 1)
		_same(_open_to("distratto"), on, "dopo Deep Dive il boss %s" % ("è distratto" if on else "resta com'era"))


# --- L'istrice ---

func _check_quills() -> void:
	_four("istrice", [PINS, BLUE])
	_same(_held(), 0, "si comincia senza aculei nel boss")
	_boss_hits(0)
	_same(_held(), 0, "se il boss colpisce altri niente")
	_boss_hits(1)
	_same(_held(), 1, "se colpisce lui uno")
	_use(0, 1)
	_same([_held(), _open_to("logorato"), _boss_states().has(S.ARMOR_BROKEN)], [3, true, true], "Pins and Needles: due aculei, logorato, armatura rotta")
	_guards(1)
	_same(_held(), 4, "difendendo un altro")
	var lost: Array[float] = []
	for choice: int in [0, 1]:
		_four("istrice", [PINS])
		lost.append(_taken(choice))
	_check(absf(lost[1] / lost[0] - 0.75) < 0.04, "e un quarto di danno in meno (%s)" % [lost])


func _check_blue() -> void:
	for prepared: bool in [false, true]:
		_four("istrice", [BLUE], Effect.NONE, 3, [_opener("spiazzato")])
		if prepared:
			_use(1, 1)
		_put(4)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(BLUE))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _held(), _boss_states().has(S.CHARGED)], [told, 4 if prepared else 1, 0 if prepared else 4, true], "preparata: una saetta per aculeo" if prepared else "da sola: una saetta sola, e gli aculei restano")


func _check_counterfoot() -> void:
	for on: bool in [false, true]:
		for acts: bool in [false, true]:
			_four("istrice", [PINS], Effect.COUNTERFOOT if on else Effect.NONE)
			if acts:
				_use(0, 1)
			_guards(1)
			_same(_open_to("spiazzato"), on, "fermato un colpo%s, il boss %s" % [" dopo aver agito" if acts else "", "parte spiazzato" if on else "non parte spiazzato"])


func _check_skewered() -> void:
	var shove: TechniqueData = _strike(FIRE, func(data: DuelMoveData) -> void: data.push = 1)
	for on: bool in [false, true]:
		_four("istrice", [PINS], Effect.SKEWERED if on else Effect.NONE, 3, [shove], [shove])
		_use(1, 1)
		_same(_held(), int(on), "un compagno che sposta il boss %s" % ("pianta un aculeo" if on else "senza la passiva non fa niente"))
		_use(2, 1)
		_same(_held(), int(on), "una volta per giro")


func _check_rod() -> void:
	var hurt: Array[int] = []
	for on: bool in [false, true]:
		_four("istrice", [PINS], Effect.LIGHTNING_ROD if on else Effect.NONE, 3, [_bolt(BOLT)], [_bolt(FIRE)])
		_put(2)
		_check(_note_of(1, 1).contains("aculeo") == on, "la carta del compagno %s" % ("lo dice" if on else "tace"))
		_use(2, 1)
		_same(_held(), 2, "il Fuoco non lo chiama")
		var told: int = _duel._wiles.rod_damage(0, BOLT) if on else 0
		hurt.append(_use(1, 1) - told)
		_same(_held(), 1 if on else 2, "il Fulmine %s" % ("consuma un aculeo" if on else "lo lascia"))
	_same(hurt[1], hurt[0], "la saetta in più fa quanto promesso")


# --- La lucciola ---

func _check_light() -> void:
	_four("lucciola", [LAMP, DARK])
	var seen: Array[int] = [_held()]
	for k: int in 3:
		_boss_hits(0)
		seen.append(_held())
	_same(seen, [1, 0, 1, 0], "un giro accesa e uno spenta")
	_check(_duel._lines.line(0).counted(0).contains("spenta") and _duel._lines.line(0).counted(1).contains("accesa"), "e si legge")


func _check_lamp() -> void:
	var lost: Array[float] = []
	for lit: int in [0, 1]:
		_four("lucciola", [LAMP])
		_put(lit)
		_use(0, 1)
		_same([_open_to("distratto"), _boss_states().has(S.CHARGED)], [true, true], "il boss è distratto e carico")
		lost.append(_taken(0))
	_check(absf(lost[1] / lost[0] - 0.75) < 0.05, "accesa: nel suo turno fa un quarto in meno (%s)" % [lost])
	lost.clear()
	_four("lucciola", [LAMP])
	lost.append(_taken(0))
	for lit: int in [0, 1]:
		_four("lucciola", [LAMP])
		_put(lit)
		lost.append(_taken(1))
	_check(absf(lost[1] / lost[0] - 0.75) < 0.04 and absf(lost[2] / lost[0] - 0.45) < 0.05, "in difesa −25%% da spenta, −55%% da accesa (%s)" % [lost])


func _check_dark() -> void:
	for lit: int in [0, 1]:
		_four("lucciola", [DARK], Effect.NONE, 3, [_opener("logorato")])
		_use(1, 1)
		_put(lit)
		var hits: int = _duel._moves.forecast(0, 1, _duel._moves.version_of(_file(DARK))).hits
		var told: int = _promised(0, 1)
		_same([_use(0, 1), hits, _held(), _boss_states().has(S.CORRUPTED)], [told, 3 if lit == 1 else 6, lit, true], "accesa: tre colpi" if lit == 1 else "al buio: sei colpi")


func _check_switch_light() -> void:
	for acts: bool in [false, true]:
		_four("lucciola", [LAMP], Effect.SWITCH)
		if acts:
			_check(_said(0, 1).contains("resta com'è"), "la carta lo dice (%s)" % _said(0, 1))
			_use(0, 1)
		_boss_hits(0)
		_same(_held(), int(acts), "se agisce resta accesa" if acts else "se non agisce si spegne")


func _check_bitter() -> void:
	for on: bool in [false, true]:
		_four("lucciola", [LAMP], Effect.BITTER_LIGHT if on else Effect.NONE)
		_boss_hits(1)
		_same(_duel._wiles.shuns(0), on, "colpita da accesa: il boss %s" % ("non la sceglie più" if on else "non ci bada"))
		_duel._dealt_by[0] = 9999.0
		_duel._boss_attack_count = 1
		_same(_duel._next_target(true) == 0, not on, "anche se gli ha fatto più danno di tutti" if on else "e la sceglie")
	_check(not _duel._blows.in_sight().has(1) and _duel._blows.standing().has(1), "al buio non la punta, ma un colpo su tutti la prende")
	_boss_hits(0)
	_check(_duel._wiles.shuns(0), "vale per due turni")
	_boss_hits(0)
	_check(not _duel._wiles.shuns(0), "poi finisce")
	_four("lucciola", [LAMP], Effect.BITTER_LIGHT)
	_put(0)
	_boss_hits(1)
	_check(not _duel._wiles.shuns(0), "da spenta non vale")


func _check_false_light() -> void:
	for on: bool in [false, true]:
		_four("lucciola", [LAMP], Effect.FALSE_LIGHT if on else Effect.NONE)
		_one_attack(null, 1, 10)
		_pass_round()
		_same([_held(), _skips()], [0, 0], "da accesa il boss attacca")
		_pass_round()
		_same([_held(), _skips()], [0 if on else 1, int(on)], "da spenta %s" % ("il boss va sulla luce finta, e lei resta spenta" if on else "attacca lo stesso"))
		if on:
			_pass_round()
			_same([_held(), _skips()], [1, 1], "mai due turni di fila, e poi si riaccende")

extends "res://scripts/ui/duel_group_eleven_test.gd"
## Prova del dodicesimo gruppo nel duello: geco elettrostatico e stella canestro
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il dodicesimo gruppo"): scenes/tests/test_duel_group_twelve.tscn.
## Le tacche, i regali e la fame, le firme, le sei passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const FIVE: String = "signatures/high_five"
const OPPOSITES: String = "signatures/opposites_attract"
const ARMS: String = "signatures/with_open_arms"
const BITE: String = "signatures/bite_off_more_than_you_can_chew"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Carica", _check_charge)
	_group("High", _check_five)
	_group("Opposites", _check_opposites)
	_group("Appiccicoso", _check_sticky)
	_group("Coda", _check_tail)
	_group("Stesso segno", _check_sign)
	_group("Bocconi", _check_meals)
	_group("Regali", _check_gifts)
	_group("Fame", _check_hunger)
	_group("With", _check_arms)
	_group("Boccone", _check_bite)
	_group("Buongustaia", _check_gourmet)
	_group("Morsetto", _check_nibble)
	_group("Quarta bocca", _check_fourth)
	_group("Insieme", _check_together)
	_group("Tutte le carte", _check_cards)
	print("Il dodicesimo gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _charge(number: int = 3) -> void:
	_duel._states.apply(S.CHARGED, number)
	_duel._emit_states()


# Le scritte di trap_told che contengono text.
func _told(text: String) -> int:
	return (_events.get("trap_told", []) as Array).filter(func(args: Array) -> bool: return (args[0] as String).contains(text)).size()


# --- Il geco ------------------------------------------------------------------

func _check_charge() -> void:
	_four("geco", [FIVE], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_freely()
	_same(_held(), 0, "comincia scarico")
	_use(0, 0)
	_same(_held(), 1, "una a ogni sua azione")
	_use(1, 1)
	_same(_held(), 1, "un compagno colpisce il boss non carico: niente")
	_charge()
	_use(2, 1)
	_same(_held(), 2, "lo colpisce carico: una")
	_duel._acted[1] = 0
	_charge()
	_use(1, 0)
	_same(_held(), 3, "vale anche un attacco base")
	_duel._acted[0] = 0
	_charge()
	_use(0, 0)
	_same(_held(), 4, "il suo no: solo quella dell'azione")
	_charge()
	_duel._drain(0, 5000, false)
	_duel._acted[2] = 0
	_use(2, 0)
	_same(_held(), 4, "da a terra no")


func _check_five() -> void:
	_four("geco", [FIVE], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_freely()
	var boss: int = _duel._boss_hp
	_use(0, 1)
	_same([_duel._boss_hp, _held(), _boss_states().has(S.CHARGED), _open_to("distratto")], [boss, 1, false, true], "batte il cinque: niente danno, una tacca, distratto")
	_check(_waiting().contains("High Five: la prossima mossa di un compagno lascia carico"), "si legge (%s)" % _waiting())
	_check(_said_note(1, 1).contains("High Five: anche carico") and not _said_note(0, 1).contains("anche carico"), "e sulla carta del compagno (%s)" % _said_note(1, 1))
	_use(1, 1)
	_same([_boss_states().has(S.CHARGED), _held(), _waiting().contains("High Five")], [true, 1, false], "il compagno lo lascia carico, e la mano si scarica")
	_use(2, 1)
	_same(_held(), 2, "chi viene dopo lo colpisce carico")
	_four("geco", [FIVE])
	var full: int = _toll(2)[0][2]
	_four("geco", [FIVE])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.65) and _duel._states.has(S.CHARGED), "−35%%, e il boss è carico (%s su %d)" % [less, full])


func _check_opposites() -> void:
	_check_closing("geco", OPPOSITES, "logorato", 1)
	_four("geco", [OPPOSITES], Effect.NONE, 3, [_opener("logorato")])
	_use(1, 1)
	_put(3)
	_use(0, 1)
	_check(_duel._states.has(S.CHARGED), "e lo lascia carico")


func _check_sticky() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("geco", [FIVE], Effect.STUCK_TOGETHER if case[0] else Effect.NONE, 3, [_file(JOINED)], [_bolt(METAL)])
		_freely()
		if case[1]:
			_charge()
		var works: bool = case[0] and case[1]
		_same(_said(1, 1).contains("lo stato dura un giro in più"), works, "passiva %s, carico %s: la carta (%s)" % [case[0], case[1], _said(1, 1)])
		_use(1, 1)
		_same([_duel._states.until[S.CORRUPTED] - _duel._round, _worked(Effect.STUCK_TOGETHER)], [2 if works else 1, int(works)], "e quanto dura lo stato")
	# L'ultima carica se la mangia il colpo stesso: il boss era carico quando la mossa è partita.
	_four("geco", [FIVE], Effect.STUCK_TOGETHER, 3, [_file(JOINED)])
	_charge(1)
	_use(1, 1)
	_same(_duel._states.until[S.CORRUPTED] - _duel._round, 2, "con una carica sola vale lo stesso")
	_four("geco", ["metal/shrapnel", FIVE], Effect.STUCK_TOGETHER)
	_charge()
	_same(_said(0, 1).contains("dura un giro in più"), false, "sulle sue mosse no")


func _check_tail() -> void:
	for on: bool in [true, false]:
		_four("geco", [FIVE], Effect.DROPS_TAIL if on else Effect.NONE)
		_same(_tag_of(1), "ha ancora la coda" if on else "", "si legge sulla casella")
		_duel._life[0] = 20.0
		_one_attack(null, 1, 60)
		_wait_help(0, 1)
		var seen: DuelInterventions.Outcome = _duel._help.rows(0)[0].outcome
		_same([Array(seen.falls), seen.shed, int(seen.losses.get(1, 0))], [[] if on else [1], [1] if on else [], 0 if on else 20], "la carta dice se cade")
		_duel.on_action_chosen(0)
		_until_free()
		_same([_duel.is_fighter_down(0), _duel._life[0]], [not on, 20.0 if on else 0.0], "e va così: %s" % ("il colpo prende la coda" if on else "a terra"))
		if on:
			_same([_tag_of(1), _worked(Effect.DROPS_TAIL)], ["", 1], "la coda non c'è più")
			_wait_help(0, 1)
			_same(Array(_duel._help.rows(0)[0].outcome.falls), [1], "la seconda volta la carta non promette più niente")
			_duel.on_action_chosen(0)
			_until_free()
			_check(_duel.is_fighter_down(0), "e cade")
	# Due colpi, tutti e due mortali: la coda è una.
	_four("geco", [FIVE], Effect.DROPS_TAIL)
	_duel._life[0] = 20.0
	var two: Array = _toll(1, 0, 60, 2)
	_same([two[0], two[1], _duel.is_fighter_down(0)], [[0, 20, 0, 0], [0, 20, 0, 0], true], "due colpi mortali: il primo prende la coda, il secondo lui")
	_four("geco", [FIVE], Effect.DROPS_TAIL)
	_boss_hits(1)
	_same([_worked(Effect.DROPS_TAIL), _tag_of(1)], [0, "ha ancora la coda"], "un colpo che non lo manda a terra lo ferisce e basta")
	# Chi è ferito conta: il colpo sulla coda non è una ferita.
	_play([_with("stella_canestro", Effect.NONE, [_file(ARMS)]), _with("geco", Effect.DROPS_TAIL, [_file(FIVE)])], "stratega", [], _simple)
	_duel._life[1] = 20.0
	_one_attack(null, 1, 60)
	_wait_help(0, 2)
	_duel.on_action_chosen(0)
	_until_free()
	_same([_held(), _told("ha fame"), _duel._life[1] < 20.0], [0, 1, true], "la stella accanto non prende il boccone, e ha fame")


func _check_sign() -> void:
	_four("geco", [FIVE])
	_charge()
	var full: int = _toll(0, 0, 40, 2)[0][0]
	for charged: bool in [true, false]:
		_four("geco", [FIVE], Effect.SAME_SIGN)
		if charged:
			_charge()
			_duel._moves.emit_waiting()
		_same(_waiting().contains("stesso segno: primo attacco al domatore −30%"), charged, "carico %s: si legge" % charged)
		var less: Array = _toll(0, 0, 40, 2)
		_same(less[0], less[1], "la carta promette quello che succede")
		_check(_near(less[0][0] / float(full), 0.7 if charged else 1.0), "tutto l'attacco %s (%s su %d)" % ["−30%" if charged else "intero", less, full])
	_four("geco", [FIVE], Effect.SAME_SIGN)
	_charge()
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
	_check(_near(first / float(life - first - _duel._tamer_hp), 0.7, 0.05), "solo il primo del turno (%d, %d)" % [first, life - first - _duel._tamer_hp])
	_four("geco", [FIVE])
	_charge()
	var on_mate: int = _toll(2)[0][2]
	_four("geco", [FIVE], Effect.SAME_SIGN)
	_charge()
	_same(_toll(2)[0][2], on_mate, "su un mostro no")


# --- La stella ----------------------------------------------------------------

func _check_meals() -> void:
	_four("stella_canestro", [ARMS])
	_same(_held(), 0, "comincia a bocca vuota")
	_use(0, 0)
	_same(_held(), 1, "uno a ogni sua azione")
	_use(1, 0)
	_same(_held(), 1, "i compagni no")
	_put(3)
	_boss_hits(2)
	_same(_held(), 3, "il boss colpisce un mostro: uno, e a fine giro uno se ne va")
	_boss_hits(1)
	_same(_held(), 3, "vale anche se è lei")
	_boss_hits(0)
	_same(_held(), 2, "sul domatore no")
	_duel._drain(0, 5000, false)
	_one_attack()
	_wait_help(1, 2)
	_duel.on_action_chosen(0)
	_until_free()
	_same([_held(), _waiting().contains("fine giro")], [2, false], "da a terra non mangia e non lascia niente")


func _check_gifts() -> void:
	_four("stella_canestro", [ARMS])
	_put(5)
	_duel._life[2] = 500.0
	_check(_waiting().contains("a fine giro un regalo: cura del 6%"), "si legge (%s)" % _waiting())
	_boss_hits(0, null, 1)
	_same([_duel._life[2], _held()], [560.0, 4], "prima la vita, a chi ne ha meno")
	_check(_waiting().contains("a fine giro un regalo: +8 Focus"), "poi il Focus (%s)" % _waiting())
	_duel._focus = 10.0
	_boss_hits(0, null, 1)
	var quiet: float = _duel._focus
	_same(_held(), 3, "un boccone a giro")
	_check(_waiting().contains("a fine giro un regalo: scudo del 6%"), "poi lo scudo (%s)" % _waiting())
	_duel._focus = 10.0
	_boss_hits(0, null, 1)
	_same(quiet - _duel._focus, 8.0, "gli 8 Focus c'erano")
	_same([roundi(_duel._help.soak[3]), _duel._life[2]], [60, 560.0], "lo scudo va a chi sta peggio")
	var bare: int = _bare_toll(0.0)
	_same(bare - _bare_toll(0.06), 60, "e ferma 60, come dice la carta")
	_four("stella_canestro", [ARMS])
	_put(5)
	_duel._duet._given[_duel._setup.fighters[0]] = 2
	_duel._life[2] = 500.0
	_boss_hits(0, null, 1)
	_boss_hits(0, null, 1)
	_same(roundi(_duel._help.soak[3]), 0, "non usato finisce col turno del boss")


# Quanto perde la medusa, con addosso uno scudo della stella; la carta deve dire lo stesso.
func _bare_toll(shield: float) -> int:
	_four("stella_canestro", [ARMS])
	_put(5)
	# Il prossimo regalo è il Focus: la cura non si mescola ai conti.
	_duel._duet._given[_duel._setup.fighters[0]] = 1
	if shield > 0.0:
		_duel._help.give_brief_soak(3, shield)
	var hit: Array = _toll(3, 0, 60)
	_same(hit[0], hit[1], "scudo %s: promesso = successo" % shield)
	return hit[0][3]


func _check_hunger() -> void:
	_four("stella_canestro", [ARMS])
	_duel._life[1] = 900.0
	_check(_waiting().contains("ha fame: a fine giro morde %s" % _duel.fighter_title(2)), "si legge chi (%s)" % _waiting())
	_boss_hits(0)
	_same([_duel._life[0], _duel._life[1], _duel._life[2], _told("ha fame: morde")], [1000.0, 900.0, 960.0, 1], "morde il compagno che sta meglio: un graffio")
	_duel._life[1] = 3.0
	_duel._life[2] = 2.0
	_boss_hits(0)
	_boss_hits(0)
	_same([_duel.is_fighter_down(1), _duel.is_fighter_down(2), _duel._life[1], _duel._life[2]], [false, false, 1.0, 1.0], "non manda mai a terra")
	_play([_with("stella_canestro", Effect.NONE, [_file(ARMS)])], "stratega", [], _simple)
	_check(_waiting().contains("morde sé stessa"), "da sola morde sé stessa (%s)" % _waiting())
	_boss_hits(0)
	_same(_duel._life[0], 960.0, "anche lei un graffio")
	_outgoing("stella_canestro", [ARMS], Effect.NONE)
	_swap(0)
	_boss_hits(0)
	_same([_told("ha fame"), _waiting().contains("fine giro")], [0, false], "in riserva non morde nessuno")


func _check_arms() -> void:
	_four("stella_canestro", [ARMS])
	var boss: int = _duel._boss_hp
	_use(0, 1)
	_same([_duel._boss_hp, _held(), _boss_states().has(S.CORRUPTED), _open_to("logorato")], [boss, 2, true, true], "abbraccia: corrotto, logorato, una tacca in più")
	var tolls: Array = []
	for choice: int in 2:
		_four("stella_canestro", [ARMS])
		# Il regalo di fine giro è il Focus, non la cura.
		_duel._duet._given[_duel._setup.fighters[0]] = 1
		tolls.append(_toll(2, choice))
	var full: int = tolls[0][0][2]
	var less: Array = tolls[1]
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.55), "−45%% (%s su %d)" % [less, full])


func _check_bite() -> void:
	var done: Dictionary[int, int] = {}
	for notches: int in [0, 5]:
		_four("stella_canestro", [BITE], Effect.NONE, 3, [_opener("distratto")])
		_use(1, 1)
		_put(notches)
		var told: int = _promised(0, 1)
		var hits: int = _tells(0, 1)
		done[notches] = _use(0, 1)
		_same([hits, done[notches], _held(), _boss_states().has(S.CORRUPTED)], [3, told, 0 if notches > 0 else 1, true], "tre morsi con %d bocconi, e poi la bocca è piena" % notches)
	_check(_near(done[5] / float(done[0]), 2.0, 0.11), "5 bocconi: il doppio, a meno degli arrotondamenti (%s)" % done)
	_boss_hits(0)
	_same(_told("ha fame: morde"), 1, "e a fine giro la fame tocca a voi")
	_four("stella_canestro", [BITE])
	_put(4)
	_use(0, 1)
	_same(_held(), 5, "non preparata non li spende")
	_no_help("stella_canestro", BITE)


func _check_gourmet() -> void:
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("stella_canestro", [ARMS], Effect.GOURMET if case[0] else Effect.NONE)
		if case[1]:
			_duel._states.apply(S.BURN, 3)
			_duel._emit_states()
		_put(5)
		_duel._moves.emit_waiting()
		var works: bool = case[0] and case[1]
		_check(_waiting().contains("cura del %d%%" % (9 if works else 6)), "passiva %s, brucia %s: si legge (%s)" % [case[0], case[1], _waiting()])
		_duel._life[2] = 500.0
		_boss_hits(0, null, 1)
		_same(_duel._life[2], 590.0 if works else 560.0, "e la cura")
		_duel._states.apply(S.BURN, 3) if case[1] else null
		_duel._focus = 10.0
		_boss_hits(0, null, 1)
		var more: float = _duel._focus
		_duel._focus = 10.0
		_duel._duet._given[_duel._setup.fighters[0]] = 0
		_boss_hits(0, null, 1)
		_same(more - _duel._focus, 12.0 if works else 8.0, "e il Focus")


func _check_nibble() -> void:
	for on: bool in [true, false]:
		_four("stella_canestro", [ARMS], Effect.JUST_A_NIBBLE if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(FIRE)])
		_duel._life[2] = 500.0
		var plain: int = _promised(1, 1)
		_boss_hits(0)
		_same([_duel._life[1], roundi(_duel._moves.cheers[1] * 100.0), _duel._moves.cheers[2]], [960.0, 30 if on else 0, 0.0], "il compagno morso %s" % ("si arrabbia" if on else "e basta"))
		var told: int = _promised(1, 1)
		_same(_use(1, 1), told, "la carta dice quanto fa")
		_check(_near(told / float(plain), 1.3 if on else 1.0), "la prossima mossa (%d, %d)" % [told, plain])
		_same(_duel._moves.cheers[1], 0.0, "una sola")


# Il boss prepara lo speciale al prossimo giro.
func _special_next() -> void:
	_duel._special_round = _duel._round + 1
	_duel._moves.emit_waiting()


func _check_fourth() -> void:
	var lost: Array[int] = []
	for on: bool in [false, true]:
		_four("stella_canestro", [ARMS], Effect.FOURTH_MOUTH if on else Effect.NONE)
		_same(_waiting().contains("quarta bocca"), false, "finché lo speciale non arriva non si legge")
		var special: BossAttackData = _duel.boss.special
		_duel._tamer_max_hp = 1000
		_duel._tamer_hp = 1000
		_one_attack(null, 1, 1)
		_duel.boss.special = special
		_special_next()
		_same(_waiting().contains("quarta bocca: morderà prima dello speciale"), on, "il giro prima sì")
		var boss: int = _duel._boss_hp
		_pass_round()
		var bites: Array = (_events.get("boss_state_damage", []) as Array).filter(func(args: Array) -> bool: return args[0] == "quarta bocca")
		_same([bites.size(), _duel._special_warned, _waiting().contains("morso: attacco speciale −30%")], [int(on), true, on], "si carica: %s" % ("morde prima lei" if on else "niente"))
		if on:
			_same([bites[0][1], boss - _duel._boss_hp >= bites[0][1]], [_duel._duet.mouth_damage(0), true], "un colpo forte (%s)" % [bites])
		_to_attack()
		var told: int = _duel._help.rows(0)[0].outcome.losses.get(0, 0)
		var life: int = _duel._tamer_hp
		_duel.on_action_chosen(0)
		_until_free()
		lost.append(life - _duel._tamer_hp)
		_same(lost.back(), told, "la carta promette quanto fa lo speciale")
		if on:
			_special_next()
			_pass_round()
			_same([_count_damage("quarta bocca"), _waiting().contains("morso")], [1, false], "una volta per duello")
			_to_attack()
			life = _duel._tamer_hp
			_duel.on_action_chosen(0)
			_until_free()
			_same(life - _duel._tamer_hp, lost[0], "e lo speciale dopo è intero")
	_check(_near(lost[1] / float(lost[0]), 0.7), "−30%% (%s)" % [lost])
	# Un morso che finisce il boss chiude il duello lì.
	_four("stella_canestro", [ARMS], Effect.FOURTH_MOUTH)
	_duel._special_round = _duel._round + 1
	_duel._boss_hp = 1
	_duel._enraged = true
	_pass()
	for k: int in 3000:
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0)
		if _duel.is_over() or _duel._special_warned:
			break
		_duel.advance(STEP)
	_check(_duel.is_over(), "se il morso lo finisce, il duello finisce lì")


# --- Insieme ------------------------------------------------------------------

# Il geco distrae il boss per la stella, la stella lo logora per il geco.
func _check_together() -> void:
	_play([_with("geco", Effect.NONE, [_file(FIVE), _file(OPPOSITES)]), _with("stella_canestro", Effect.NONE, [_file(ARMS), _file(BITE)])], "stratega", [], _simple)
	_freely()
	_duel._add_focus(200.0)
	_same([_duel._moves.is_opened(1, _file(BITE).duel), _duel._moves.is_opened(0, _file(OPPOSITES).duel)], [false, false], "all'inizio niente è aperto")
	_use(0, 1)
	_same(_duel._moves.is_opened(1, _file(BITE).duel), true, "il cinque apre il boccone")
	_use(1, 2)
	_same(_boss_states().has(S.CHARGED), true, "e il boccone lo lascia carico")
	_duel._acted[1] = 0
	_use(1, 1)
	_same(_duel._moves.is_opened(0, _file(OPPOSITES).duel), true, "l'abbraccio apre gli opposti")


func _check_cards() -> void:
	for case: Array in [["geco", [FIVE, OPPOSITES], [Effect.STUCK_TOGETHER, Effect.DROPS_TAIL, Effect.SAME_SIGN]], ["stella_canestro", [ARMS, BITE], [Effect.GOURMET, Effect.JUST_A_NIBBLE, Effect.FOURTH_MOUTH]]]:
		for effect: Effect in case[2]:
			_play_through(case[0], effect, case[1])

extends "res://scripts/ui/duel_group_nine_test.gd"
## Prova del decimo gruppo nel duello: vespa, planaria, fregata e ragno palombaro
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il decimo gruppo"): scenes/tests/test_duel_group_ten.tscn.
## Le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const NOSE: String = "signatures/lead_by_the_nose"
const POINT: String = "signatures/straight_to_the_point"
const JOINED: String = "signatures/joined_at_the_hip"
const HEADS: String = "signatures/off_with_her_head"
const ROBBERY: String = "signatures/daylight_robbery"
const COUGH: String = "signatures/cough_it_up"
const BELL: String = "signatures/in_over_your_head"
const PLUNGE: String = "signatures/take_the_plunge"
const IRON: String = "metal/ironclad"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Foro", _check_hole)
	_group("Foro fuori", _check_hole_outside)
	_group("Lead", _check_nose)
	_group("Straight", _check_point)
	_group("Sottopelle", _check_skin)
	_group("Ago", _check_needle)
	_group("A catena", _check_chain)
	_group("Pezzi", _check_pieces)
	_group("In piedi", _check_stands)
	_group("Joined", _check_joined)
	_group("Joined in difesa", _check_joined_help)
	_group("Off", _check_heads)
	_group("Si ricordano", _check_remember)
	_group("Quale sono io", _check_which)
	_group("Innesto", _check_piece_for_you)
	_group("Gola", _check_throat)
	_group("Daylight", _check_robbery)
	_group("Cough", _check_cough)
	_group("Dorme in volo", _check_asleep)
	_group("Trabocca", _check_overflow)
	_group("Passamano", _check_pass_along)
	_group("Campana", _check_bell)
	_group("In over", _check_in_over)
	_group("Take", _check_plunge)
	_group("Aria buona", _check_air)
	_group("Conduttore", _check_conductor)
	_group("Casa sua", _check_house)
	_group("Tutte le carte", _check_cards)
	print("Il decimo gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _near(value: float, want: float, room: float = 0.03) -> bool:
	return absf(value - want) <= room


# Una mossa per chi si sceglie (i+1 = il mostro i).
func _aimed_move(who: int, choice: int, target: int) -> void:
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	if _duel._state == State.TARGETING:
		_duel.on_support_target_chosen(target)
	_settle()


# --- La vespa -----------------------------------------------------------------

func _check_hole() -> void:
	_four("vespa", [NOSE, POINT], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_duel.config.actions_per_round = 9
	_duel._refill_actions()
	_same(_held(), 0, "comincia senza foro")
	_duel._setup.fighters[0].line_share = 1.0
	_same(DuelLines.entry(_duel._setup.fighters[0], true)[1], 0, "qualunque cosa arrivi dalla partita")
	_use(0, 0)
	_same(_held(), 1, "uno a ogni sua azione")
	_put(2)
	_check(not _said_note(1, 1).contains("entra nel foro"), "a 2 non ci si entra")
	_put(4)
	_check(_waiting().contains("foro 4: la prossima mossa di un compagno entra"), "a 4 si legge (%s)" % _waiting())
	_check(_said_note(1, 1).contains("entra nel foro: +1 Squilibrio"), "e sulla carta del compagno (%s)" % _said_note(1, 1))
	_check(not _said_note(0, 1).contains("entra nel foro"), "sulla sua no")
	var plain: int = _duel._stagger
	_use(1, 0)
	_same(_held(), 4, "un attacco base non entra")
	var based: int = _duel._stagger
	_use(1, 1)
	var with_hole: int = _duel._stagger - based
	_same(_held(), 2, "la mossa entra: il foro è meno profondo di 2")
	_four("vespa", [NOSE, POINT], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_use(1, 1)
	_same(with_hole - _duel._stagger, 1, "e lo Squilibrio prende una tacca in più (%d)" % plain)
	_put(4)
	_knock_down()
	_check(not _said_note(2, 1).contains("entra nel foro"), "col boss a terra non serve")
	_use(2, 1)
	_same(_held(), 4, "e il foro resta")


func _check_hole_outside() -> void:
	_outgoing("vespa", [NOSE], Effect.NONE, [_bolt(METAL)], [_bolt(FIRE)])
	_put(4)
	_swap(0)
	_same(_duel._bench.seats[0].line[1], 0, "se esce il foro si chiude")
	_four("vespa", [NOSE], Effect.NONE, 3, [_bolt(FIRE)])
	_put(4)
	_duel._drain(0, 5000, false)
	_use(1, 1)
	_same(_held(), 2, "da a terra no: ci si entra ancora")


func _check_nose() -> void:
	_four("vespa", [NOSE])
	_duel._life[1] = 400.0
	_duel._life[2] = 700.0
	_duel._life[0] = 500.0
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.ARMOR_BROKEN), _open_to("distratto")], [told, 2, true, true], "un colpo, foro di 2, armatura rotta, distratto")
	_same(_duel._troupe.led(), 2, "il primo attacco andrà su chi ha più vita")
	_check(_waiting().contains("per il naso"), "si legge (%s)" % _waiting())
	_one_attack()
	_duel._emit_threat()
	_same(_duel._threat, 3, "e l'occhio nel mirino è su di lui")
	_to_attack()
	_same(_duel._target, 2, "ci va davvero")
	_until_or_take()
	_same([_duel._troupe.led(), _waiting().contains("per il naso")], [-1, false], "una volta sola")
	_four("vespa", [NOSE])
	var full: int = _toll(2)[0][2]
	_four("vespa", [NOSE])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.45), "−55%% (%s su %d)" % [less, full])


# Nessuno interviene, e si arriva al giro dopo.
func _until_or_take() -> void:
	for k: int in 9000:
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0)
		elif _duel._state == State.CHOOSING:
			return
		_duel.advance(STEP)


func _check_point() -> void:
	for case: Array in [[true, 0], [true, 3], [true, 5], [false, 5]]:
		_four("vespa", [POINT], Effect.NONE, 3, [_opener("spiazzato")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [1 + case[1] / 2 if case[0] else 1, told, mini(case[1] + 1, 5)], "preparata %s, foro %d: uno più uno ogni 2, e resta" % case)
	_no_help("vespa", POINT)


# In difesa la mossa non si usa.
func _no_help(title: String, move: String) -> void:
	_four(title, [move])
	_one_attack()
	_wait_help(0, 0)
	_check(not _duel._help.rows(0)[1].usable, "in difesa non si usa")


func _check_skin() -> void:
	for on: bool in [true, false]:
		_four("vespa", [NOSE], Effect.UNDER_THE_SKIN if on else Effect.NONE)
		_duel._states.apply(S.CORRUPTED)
		_duel._emit_states()
		var normal: int = _duel._states.until[S.CORRUPTED]
		_put(2)
		_same(_duel._states.until[S.CORRUPTED], normal, "a 2 niente")
		_put(3)
		_same(_duel._states.until[S.CORRUPTED], normal + int(on), "a 3 quelli che ha durano %s" % ("un giro in più" if on else "uguale"))
		_put(4)
		_duel._states.apply(S.BURN)
		_duel._emit_states()
		_duel._emit_states()
		_same([_duel._states.burn_turns, _duel._states.until[S.CORRUPTED]], [_duel.config.burn_state_turns + int(on), normal + int(on)], "e quelli che arrivano dopo, una volta sola")


func _check_needle() -> void:
	_outgoing("vespa", [NOSE], Effect.NEEDLE_LEFT, [_bolt(METAL)], [_bolt(FIRE)])
	_duel.config.actions_per_round = 9
	_duel._refill_actions()
	_put(4)
	_swap(0)
	_same(_duel._bench.seats[0].line[1], 4, "quando esce il foro resta com'è")
	_check(_waiting().contains("foro 4: la prossima mossa di un compagno entra, e resta com'è"), "si legge (%s)" % _waiting())
	_use(1, 1)
	_same(_duel._bench.seats[0].line[1], 4, "la prima mossa che ci entra non lo consuma")
	_use(0, 1)
	_same(_duel._bench.seats[0].line[1], 2, "la seconda sì")


func _check_chain() -> void:
	for on: bool in [true, false]:
		_four("vespa", [NOSE], Effect.HOLE_LEADS_ON if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(FIRE)])
		_duel.config.element_states = false
		_put(5)
		var told: int = _promised(1, 1)
		var sting: int = _duel._troupe.sting_of(_duel._kin._holders(func(line: DuelLineData) -> bool: return line.hole_from > 0)[0])
		_check((sting > 0) == on and _said_note(1, 1).contains("poi punge anche") == on, "la carta lo dice (%s)" % _said_note(1, 1))
		_same(_use(1, 1), told + sting, "un compagno entra: %s" % ("lei punge subito dopo" if on else "e basta"))
		_check(_duel._mark == FIRE, "senza segno")
		told = _promised(2, 1)
		_same([_use(2, 1), _worked(Effect.HOLE_LEADS_ON)], [told, int(on)], "una volta per giro")


# --- La planaria --------------------------------------------------------------

func _check_pieces() -> void:
	_four("planaria", [JOINED])
	_same(_held(), 0, "comincia da zero")
	_use(0, 0)
	_same(_held(), 0, "la sua azione non dà pezzi")
	_boss_hits(1)
	_same(_held(), 1, "il boss la colpisce: uno")
	_boss_hits(2)
	_same(_held(), 1, "colpisce un altro: niente")
	_duel.pay_fighter_life(0, 50.0)
	_same(_held(), 2, "paga vita: uno")


func _check_stands() -> void:
	for case: Array in [[3, 200.0, 1], [2, 200.0, 1], [5, 100.0, 2], [3, 1000.0, 1]]:
		_four("planaria", [JOINED])
		_put(case[0])
		_duel._life[0] = case[1]
		var before: float = case[1]
		_one_attack(null, case[2], 4000)
		_wait_help(0, 1)
		var seen: DuelInterventions.Outcome = _duel._help.rows(0)[0].outcome
		_duel.on_action_chosen(0)
		_until_free()
		var stands: bool = case[0] >= 3 and case[2] == 1
		_same([_duel.is_fighter_down(0), Array(seen.falls)], [not stands, [] if stands else [1]], "%d pezzi, %d di vita, %d colpi: %s" % [case[0], case[1], case[2], "resta in piedi" if stands else "cade"])
		_same(before - _duel._life[0], float(seen.losses[1]), "e la vita è quella promessa (%s)" % seen.losses)
		if stands:
			_same([_duel._life[0], _held(), seen.shed.has(1)], [250.0, 1, true], "un quarto della vita, tutti i pezzi persi, più quello del colpo")


func _check_joined() -> void:
	_four("planaria", [JOINED])
	_check(_said_note(0, 1).contains("paga 80 vita"), "la carta dice quanto costa (%s)" % _said_note(0, 1))
	_use(0, 1)
	_same([_duel._life[0], _held(), _boss_states().has(S.CORRUPTED), _open_to("logorato"), _duel._troupe.tied], [920.0, 1, true, true, 0.33], "costa vita, un pezzo, corrotto, logorato, legato")
	_check(_waiting().contains("legato: gli torna il 33%"), "si legge (%s)" % _waiting())
	for case: Array in [[3, 1], [0, 1], [2, 3]]:
		_four("planaria", [JOINED])
		_use(0, 1)
		_one_attack(null, case[1], 60)
		_wait_help(0, case[0])
		var told: int = _duel._help.rows(0)[0].outcome.boss_damage
		var life: float = _life_now(case[0])
		var boss: int = _duel._boss_hp
		var shown: Array[TechniqueData] = []
		_duel.move_struck.connect(func(move: TechniqueData) -> void: shown.append(move))
		_duel.on_action_chosen(0)
		_until_free()
		var lost: float = life - _life_now(case[0])
		_same(shown.map(func(move: TechniqueData) -> String: return move.display_name), ["Joined at the Hip"] if case[0] > 0 else [], "quando gli torna indietro si vede il disegno della mossa")
		_same([boss - _duel._boss_hp, told], [roundi(lost * 0.33) if case[0] > 0 else 0, boss - _duel._boss_hp], "colpisce %d in %d volte e toglie %d: un terzo gli torna, se è un mostro, come dice la carta" % [case[0], case[1], lost])
		_same(_duel._troupe.tied, 0.0, "a fine turno è sciolto")
	_four("planaria", [JOINED])
	_duel._life[0] = 1.0
	_use(0, 1)
	_same([_duel._life[0], _duel.is_fighter_down(0)], [1.0, false], "con un punto solo non paga, e non cade")


func _check_joined_help() -> void:
	_four("planaria", [JOINED])
	var full: int = _toll(2)[0][2]
	_four("planaria", [JOINED])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.5) and _near(less[0][1] / float(full), 0.5, 0.12), "metà la prende lei (%s su %d)" % [less, full])
	_four("planaria", [JOINED])
	_one_attack(null, 1, 60)
	_wait_help(0, 2)
	var told: int = _duel._help.rows(0)[1].outcome.boss_damage
	var boss: int = _duel._boss_hp
	_duel.on_action_chosen(1)
	_until_free()
	_same(boss - _duel._boss_hp, told, "e altrettanto torna al boss, come dice la carta")
	_check(_near(told / float(full), 0.5, 0.05), "metà del colpo (%d su %d)" % [told, full])
	_same(_held(), 1, "ferita: un pezzo")


func _check_heads() -> void:
	var done: Dictionary[int, int] = {}
	for life: int in [1000, 300]:
		_four("planaria", [HEADS], Effect.NONE, 3, [_opener("distratto")])
		_use(1, 1)
		_duel._life[0] = life
		_check(_said_note(0, 1).contains("paga %d vita" % roundi(life * 0.34)), "con %d di vita la carta dice quanto paga (%s)" % [life, _said_note(0, 1)])
		var told: int = _promised(0, 1)
		var hits: int = _tells(0, 1)
		done[life] = _use(0, 1)
		_same([hits, done[life], _duel._life[0], _held()], [3, told, life - roundf(life * 0.34), 5], "tre colpi, un terzo della vita, cinque pezzi")
	_check(_near(done[1000] / float(done[300]), 1.51 / 1.153, 0.03), "più vita paga, più fanno male (%s)" % done)
	_no_help("planaria", HEADS)


func _check_remember() -> void:
	var guard: TechniqueData = _file(IRON)
	for case: Array in [[true, 2], [true, 1], [false, 5]]:
		_four("planaria", [JOINED], Effect.PIECES_REMEMBER if case[0] else Effect.NONE, 3, [guard])
		_put(case[1])
		_aimed_move(1, 1, 1)
		var held: Array = _duel._moves._of_kind(DuelMoveEffect.Kind.GUARD)
		_same(held[0].turns if not held.is_empty() else -1, held[0].effect.turns + int(case[0] and case[1] >= 2) if not held.is_empty() else 0, "%d pezzi, passiva %s: la protezione" % [case[1], case[0]])
	for on: bool in [true, false]:
		_four("planaria", [JOINED], Effect.PIECES_REMEMBER if on else Effect.NONE)
		_put(2)
		_duel._help.give_brief_soak(1, 0.2)
		_boss_hits(2)
		_same(_duel._help.soak[1] > 0.0, on, "lo scudo che finiva a fine turno: %s" % ("resta" if on else "finisce"))
		_boss_hits(2)
		_same(_duel._help.soak[1], 0.0, "al turno dopo è finito")
		_put(2)
		_same(_duel._troupe.remembers(1), int(on), "vale anche per chi la incoraggia o la affila")
	_same(_duel._troupe.remembers(2), 0, "un compagno no")


func _check_which() -> void:
	for on: bool in [true, false]:
		_four("planaria", [JOINED], Effect.WHICH_ONE if on else Effect.NONE)
		_put(2)
		_duel._passives.tell_tags()
		_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "un pezzo davanti" if on else "", "si legge sulla casella")
		var done: Array = _toll(1, 0, 10, 3)
		_same(done[0], done[1], "la carta promette quello che succede")
		_same([done[0][1] == 0, _held()], [on, 1 if on else 3], "tre colpi: %s" % ("una tacca sola, e niente vita" if on else "perde vita"))
	_four("planaria", [JOINED], Effect.WHICH_ONE)
	_check(_toll(1)[0][1] > 0, "senza pezzi il colpo la prende")
	# Una volta per turno.
	_four("planaria", [JOINED], Effect.WHICH_ONE)
	_put(3)
	_one_attack(null, 1, 60)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, 1)
	_duel.on_action_chosen(0)
	for k: int in 6000:
		if _duel._attacks_done == 1 and _duel._state == State.INTERVENING:
			break
		_duel.advance(STEP)
	_same([_duel._life[0], _held(), _duel._troupe.swaps(0)], [1000.0, 2, false], "il secondo attacco del turno è suo")
	# Mettersi in mezzo è un attacco su di lei.
	_four("planaria", [JOINED], Effect.WHICH_ONE)
	_put(2)
	var help: Array = _toll(2, 1)
	_same([help[0] == help[1], help[0][1], _held()], [true, 0, 1], "se si mette in mezzo ci va un pezzo, e costa la tacca")


func _check_piece_for_you() -> void:
	for on: bool in [true, false]:
		_four("planaria", [JOINED], Effect.PIECE_FOR_YOU if on else Effect.NONE)
		_one_attack(null, 1, 5000)
		_wait_help(0, 2)
		var seen: DuelInterventions.Outcome = _duel._help.rows(0)[0].outcome
		_same([Array(seen.falls), seen.regrows], [[2], 1 if on else -1], "la carta dice che cade%s" % (", e che si rialza" if on else ""))
		_duel.on_action_chosen(0)
		_until_free()
		_same([_duel.is_fighter_down(1), _duel._life[1], _duel._life[0]], [not on, 250.0 if on else 0.0, 750.0 if on else 1000.0], "a fine turno %s" % ("è in piedi con un quarto, e lei ha perso altrettanto" if on else "resta a terra"))
		if not on:
			continue
		_same([_held(), _duel._can_act(1)], [1, true], "ha pagato vita: un pezzo. E lui può agire")
		_one_attack(null, 1, 5000)
		_wait_help(0, 2)
		_same(_duel._help.rows(0)[0].outcome.regrows, -1, "la seconda volta no, e la carta non lo promette")
		_duel.on_action_chosen(0)
		_until_free()
		_same(_duel.is_fighter_down(1), true, "resta a terra")
	_four("planaria", [JOINED], Effect.PIECE_FOR_YOU)
	_one_attack(null, 1, 5000)
	_wait_help(0, 1)
	_same(_duel._help.rows(0)[0].outcome.regrows, -1, "se cade lei non si rialza nessuno")


# --- La fregata ---------------------------------------------------------------

func _check_throat() -> void:
	for case: Array in [[[], 0], [[S.SLOW], 1], [[S.SLOW, S.CORRUPTED, S.BURN], 2]]:
		_four("fregata", [ROBBERY])
		for state: int in case[0]:
			_duel._states.apply(state)
		_duel._emit_states()
		_use(0, 0)
		_same(_held(), case[1], "%d stati: %d tacche" % [(case[0] as Array).size(), case[1]])
	_four("fregata", [ROBBERY])
	_duel._states.apply(S.SLOW)
	_duel._states.apply(S.CORRUPTED)
	_duel._emit_states()
	_duel._states.consume(S.SLOW)
	_duel._emit_states()
	_same([_held(), _duel._troupe.last_lost()], [1, S.SLOW], "uno stato finisce: una tacca")
	_duel._emit_states()
	_same(_held(), 1, "una volta sola")
	_duel._states.consume(S.CORRUPTED)
	_duel._emit_states()
	_same([_held(), _duel._troupe.last_lost()], [2, S.CORRUPTED], "e si ricorda l'ultimo")
	_four("fregata", [ROBBERY])
	_duel._states.apply(S.CORRUPTED)
	_duel._emit_states()
	_pass_round()
	_pass_round()
	_same([_held(), _boss_states().has(S.CORRUPTED)], [1, false], "vale anche quando finisce col giro")


func _check_robbery() -> void:
	for states: Array in [[], [S.SLOW, S.CORRUPTED, S.BURN]]:
		_four("fregata", [ROBBERY])
		for state: int in states:
			_duel._states.apply(state)
		_duel._emit_states()
		var told: int = _promised(0, 1)
		_check(_said_note(0, 1).contains("stati rubati: %d" % states.size()), "la carta dice quanti (%s)" % _said_note(0, 1))
		_same([_use(0, 1), _held(), _open_to("distratto")], [told, states.size(), true], "un colpo, una tacca per stato, distratto")
	_four("fregata", [ROBBERY])
	var full: int = _toll(2)[0][2]
	_four("fregata", [ROBBERY])
	_use(0, 1)
	var less: Array = _toll(2)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.5), "il primo attacco −50%% (%s su %d)" % [less, full])
	_four("fregata", [ROBBERY])
	var helped: Array = _toll(2, 1)
	_same([helped[0], _held()], [helped[1], 1], "in difesa: come promesso, e una tacca")
	_check(_near(helped[0][2] / float(full), 0.45), "−55%% (%s su %d)" % [helped, full])


func _check_cough() -> void:
	for case: Array in [[true, 4], [true, 0], [false, 4]]:
		_four("fregata", [COUGH], Effect.NONE, 3, [_opener("logorato")])
		_duel._states.apply(S.SLOW)
		_duel._emit_states()
		_duel._states.consume(S.SLOW)
		_duel._emit_states()
		if case[0]:
			_use(1, 1)
		_put(case[1])
		_check(_said_note(0, 1).contains("il boss riprende: rallentato"), "la carta dice cosa riprende (%s)" % _said_note(0, 1))
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		var seen: int = _duel._states.distinct()
		_same([hits, _use(0, 1), _held()], [maxi(case[1], 1) if case[0] else 1, told, (0 if case[1] > 0 else mini(seen, 2)) if case[0] else 4 + mini(seen, 1)], "preparata %s, tacche %d: un colpo per tacca, e le spende" % case)
		_check(_boss_states().has(S.SLOW) and _boss_states().has(S.BURN), "brucia, e riprende l'ultimo stato perso")
	_four("fregata", [COUGH])
	_check(_said_note(0, 1).contains("il boss riprende: niente"), "se non ne ha persi non riprende niente")
	_no_help("fregata", COUGH)


func _check_asleep() -> void:
	for on: bool in [true, false]:
		_outgoing("fregata", [ROBBERY], Effect.SLEEPS_ON_WING if on else Effect.NONE)
		_put(1)
		_swap(0)
		_pass_round()
		_pass_round()
		_same(_duel._bench.seats[0].line[1], 3 if on else 1, "due giri in riserva: %s" % ("due tacche" if on else "niente"))


func _check_overflow() -> void:
	for on: bool in [true, false]:
		_four("fregata", [ROBBERY], Effect.OVERFLOWS if on else Effect.NONE)
		_duel._states.apply(S.SLOW)
		_duel._states.apply(S.CORRUPTED)
		_duel._emit_states()
		_put(3)
		_use(0, 0)
		_same([_held(), _boss_states().has(S.BURN)], [5, false], "arriva a 5 giuste: niente")
		_put(4)
		_duel._acted[0] = 0
		_duel._refill_actions()
		_use(0, 0)
		_same([_held(), _duel._states.count(S.BURN)], [5, int(on)], "una di troppo: %s" % ("brucia" if on else "si perde"))


func _check_pass_along() -> void:
	for on: bool in [true, false]:
		_four("fregata", [COUGH, ROBBERY], Effect.PASS_ALONG if on else Effect.NONE, 3, [_opener("logorato")], [_file(JOINED)])
		_duel.config.actions_per_round = 9
		_duel._refill_actions()
		_use(1, 1)
		_put(2)
		_use(2, 1)
		_check(_said(0, 1).contains("+1 stato in gola da ") == on, "la carta lo dice (%s)" % _said(0, 1))
		_put(2)
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [2 + int(on), told, 0], "la mossa di prima lascia uno stato: %s" % ("il soffio ne ha uno in più" if on else "niente"))
	_four("fregata", [ROBBERY], Effect.PASS_ALONG, 3, [_bolt(FIRE)])
	_duel.config.element_states = false
	_use(1, 0)
	_same(_duel._troupe.handed(0), 0, "un attacco base no")
	_four("fregata", [ROBBERY], Effect.PASS_ALONG, 3, [], [_file(HOOK)])
	_use(2, 1)
	_same(_duel._troupe.handed(0), 1, "aspetta la sua mossa")
	_pass_round()
	_same(_duel._troupe.handed(0), 0, "non al giro dopo")


# --- Il ragno -----------------------------------------------------------------

func _check_bell() -> void:
	_four("ragno", [BELL], Effect.NONE, 3, [_bolt(WATER)], [_bolt(FIRE)])
	_duel.config.actions_per_round = 9
	_duel._refill_actions()
	_use(0, 0)
	_same(_held(), 1, "una a ogni sua azione (il suo segno no)")
	_four("ragno", [BELL], Effect.NONE, 3, [_bolt(WATER)], [_bolt(FIRE)])
	_use(1, 1)
	_same(_held(), 1, "un compagno lascia il segno d'Acqua: una")
	_use(2, 1)
	_same(_held(), 1, "quello di Fuoco no")
	_four("ragno", [BELL])
	_put(4)
	_check(not _waiting().contains("senz'aria"), "a 4 niente")
	_put(5)
	_check(_waiting().contains("senz'aria: perde un attacco"), "a 5 si legge (%s)" % _waiting())
	_one_attack()
	_same([_attacks_in_a_round(), _held()], [0, 0], "perde l'attacco, e la campana si rompe")
	_put(5)
	_check(_waiting().contains("appena può"), "se ne ha già perso uno nel turno prima lo dice (%s)" % _waiting())
	_same([_attacks_in_a_round(), _held()], [1, 5], "e non ne perde due di fila: la campana resta")
	_same([_attacks_in_a_round(), _held()], [0, 0], "al turno dopo sì")
	_outgoing("ragno", [BELL], Effect.NONE)
	_put(3)
	_swap(0)
	_same(_duel._bench.seats[0].line[1], 0, "se esce si apre")
	_four("ragno", [BELL])
	_put(5)
	_duel._drain(0, 5000, false)
	_one_attack()
	_same([_attacks_in_a_round(), _held()], [0, 0], "chiusa vale anche se lui è a terra")


# Quanti attacchi fa il boss nel suo prossimo turno, senza che nessuno intervenga.
func _attacks_in_a_round() -> int:
	var before: int = (_events.get("boss_attack_started", []) as Array).size()
	_pass()
	_until_or_take()
	return (_events.get("boss_attack_started", []) as Array).size() - before


func _check_in_over() -> void:
	_four("ragno", [BELL])
	_use(0, 1)
	_same([_held(), _boss_states().has(S.SLOW), _duel._stagger, _open_to("spiazzato")], [2, true, 1, true], "si chiude di 2, rallentato, perde l'appoggio, spiazzato")
	_four("ragno", [BELL])
	var full: int = _toll(2)[0][2]
	_four("ragno", [BELL])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(_near(less[0][2] / float(full), 0.55), "−55%% (%s su %d)" % [less, full])


func _check_plunge() -> void:
	for case: Array in [[true, 4], [true, 1], [true, 0], [false, 4]]:
		_four("ragno", [PLUNGE], Effect.NONE, 3, [_opener("distratto")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [1 + case[1] / 2 if case[0] else 1, told, (0 if case[1] > 0 else 1) if case[0] else 5], "preparato %s, tacche %d: uno più uno ogni 2, e si rompe" % case)
	_no_help("ragno", PLUNGE)


func _check_air() -> void:
	var full: int = 0
	for on: bool in [false, true]:
		_four("ragno", [BELL], Effect.GOOD_AIR if on else Effect.NONE)
		_put(3)
		_duel._passives.tell_tags()
		_same((_last("passive_tags_changed")[0] as Dictionary).get(1, ""), "ripara il domatore" if on else "", "si legge sulla casella")
		var done: Array = _toll(0, 0, 40, 2)
		_same(done[0], done[1], "la carta promette quello che succede")
		if on:
			_check(_near(done[0][0] / float(full), 0.67), "un terzo in meno, tutti e due i colpi (%s su %d)" % [done, full])
		full = done[0][0]
		_same(_held(), 1 if on else 3, "costa 2 tacche" if on else "senza non costa")
	_four("ragno", [BELL], Effect.GOOD_AIR)
	_put(3)
	_boss_hits(2)
	_same(_held(), 3, "su un mostro niente")
	_put(1)
	_boss_hits(0)
	_same([_held(), _worked(Effect.GOOD_AIR)], [1, 0], "con una tacca non basta")


func _check_conductor() -> void:
	var slow: TechniqueData = _file(HOOK)
	for case: Array in [[true, true], [true, false], [false, true]]:
		_four("ragno", [BELL], Effect.CONDUCTOR if case[0] else Effect.NONE, 3, [slow, _file(JOINED)])
		if case[1]:
			_duel._set_mark(WATER)
		_check(_said(1, 2).contains("lo stato dura un giro in più") == (case[0] and case[1]), "passiva %s, segno %s: la carta" % case)
		_use(1, 2)
		_same(_duel._states.until[S.CORRUPTED], _duel._round + 1 + int(case[0] and case[1]), "e quanto dura")
	_four("ragno", [BELL], Effect.CONDUCTOR)
	_duel._set_mark(WATER)
	_use(0, 1)
	_same(_duel._states.uses[S.SLOW], 1, "quello che lascia lui no")


func _check_house() -> void:
	_outgoing("ragno", [BELL], Effect.HIS_HOUSE)
	_put(3)
	_swap(0)
	_same(_duel._bench.seats[0].line[1], 3, "se esce resta chiusa com'è")
	_check(_waiting().contains("campana chiusa a 3"), "si legge (%s)" % _waiting())
	_pass_round()
	_swap(0)
	_same(_held(), 3, "e quando rientra è la sua")
	_put(5)
	_pass_round()
	_outgoing("ragno", [BELL], Effect.HIS_HOUSE)
	_put(5)
	_swap(0)
	_one_attack()
	_same([_attacks_in_a_round(), _duel._bench.seats[0].line[1]], [0, 0], "chiusa vale anche da fuori")


# --- Le carte -----------------------------------------------------------------

# Ogni firma e ogni passiva ha la sua frase, e si gioca fino in fondo con ognuna.
func _check_cards() -> void:
	for case: Array in [["vespa", [NOSE, POINT], [Effect.UNDER_THE_SKIN, Effect.NEEDLE_LEFT, Effect.HOLE_LEADS_ON]], ["planaria", [JOINED, HEADS], [Effect.PIECES_REMEMBER, Effect.WHICH_ONE, Effect.PIECE_FOR_YOU]],
			["fregata", [ROBBERY, COUGH], [Effect.SLEEPS_ON_WING, Effect.OVERFLOWS, Effect.PASS_ALONG]], ["ragno", [BELL, PLUNGE], [Effect.GOOD_AIR, Effect.CONDUCTOR, Effect.HIS_HOUSE]]]:
		for effect: Effect in case[2]:
			_check(_passive_of(effect) != null and not _passive_of(effect).duel_text.is_empty() and _passive_of(effect).duel_text.length() <= 100, "%s ha la sua frase" % _passive_of(effect).display_name)
			_play([_with(case[0], effect, (case[1] as Array).map(_file)), _plain(FURETTO, [_bolt(FIRE)]), _plain("medusa_ciclope", [_bolt(WATER)])], "stratega", [_plain(GEO, [_bolt(METAL)])], _simple)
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
			_check(played > 12 and not _duel.is_over(), "%s, %s: otto giri senza intoppi (%d azioni)" % [case[0], _passive_of(effect).display_name, played])

extends "res://scripts/ui/duel_group_eight_test.gd"
## Prova del nono gruppo nel duello: cactus, calamaro volante, rana pescatrice e chitone
## (docs/nuovo_sistema/gli_altri_mostri.md, "Il nono gruppo"): scenes/tests/test_duel_group_nine.tscn.
## Le tacche, le firme, le dodici passive, e che la carta prometta quello che succede.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const TIES: String = "signatures/family_ties"
const CHIP: String = "signatures/chip_off_the_old_block"
const NIGHT: String = "signatures/fly_by_night"
const PERFECT: String = "signatures/perfect_storm"
const HOOK: String = "signatures/hook_line_and_sinker"
const FISH: String = "signatures/bigger_fish_to_fry"
const SCRATCH: String = "signatures/scratch_the_surface"
const BALL: String = "signatures/get_the_ball_rolling"
const GEO: String = "talpa_geode"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Figli", _check_kids)
	_group("Figli fuori", _check_kids_outside)
	_group("Family Ties", _check_ties)
	_group("Chip", _check_chip)
	_group("Baby-sitter", _check_sitter)
	_group("Mette radici", _check_roots)
	_group("Adottato", _check_adopted)
	_group("Scie", _check_trails)
	_group("Fly-by-Night", _check_night)
	_group("Perfect Storm", _check_perfect)
	_group("Vento in poppa", _check_tailwind)
	_group("Nel nero", _check_cloud)
	_group("In stormo", _check_flock)
	_group("Fili", _check_wires)
	_group("Hook", _check_hook)
	_group("Bigger Fish", _check_fish)
	_group("Presa", _check_socket)
	_group("Corto circuito", _check_circuit)
	_group("Messa a terra", _check_ground)
	_group("Scaglie", _check_scales)
	_group("Scratch", _check_scratch)
	_group("Ball", _check_ball)
	_group("Carta vetrata", _check_sandpaper)
	_group("Il suo posto", _check_hollow)
	_group("Mano di lima", _check_file)
	_group("Tutte le carte", _check_cards)
	print("Il nono gruppo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il mostro in prova con due compagni scelti, senza reazioni. outside = chi è in riserva.
func _crew(title: String, moves: Array, effect: Effect, mates: Array, outside: Array = [], types: Array[TypeData] = []) -> void:
	_play([_with(title, effect, moves.map(_file))] + mates, "stratega", outside, _simple, types)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []


func _costs(who: int) -> PackedFloat32Array:
	_duel._actor = who
	_duel._offer()
	return _last("choices_offered")[3]


func _swap(slot: int, seat: int = 0) -> void:
	_duel._entrant = seat
	_duel._orders.give(SWAP, slot + 1)


# Quanto perde ognuno (0 = il domatore) con un attacco su who, e quanto prometteva la carta di chi incassa.
func _toll(who: int, choice: int = 0, damage: int = 60, hits: int = 1) -> Array:
	_one_attack(null, hits, damage)
	_wait_help(0, who)
	var seen: DuelInterventions.Outcome = _duel._help.rows(0)[choice].outcome
	var all: Array = range(_duel._setup.fighters.size() + 1)
	var before: Array = all.map(_life_now)
	_duel.on_action_chosen(choice)
	_until_free()
	var after: Array = all.map(_life_now)
	return [all.map(func(k: int) -> int: return roundi(before[k] - after[k])), all.map(func(k: int) -> int: return int(seen.losses.get(k, 0)))]


# --- Il cactus ----------------------------------------------------------------

func _check_kids() -> void:
	_four("cactus", [TIES, CHIP])
	_same(_held(), 0, "comincia senza figli addosso al boss")
	var full: Array = _toll(2)
	_four("cactus", [TIES, CHIP])
	_duel._setup.fighters[0].line_share = 1.0
	_same(DuelLines.entry(_duel._setup.fighters[0], true)[1], 0, "qualunque cosa arrivi dalla partita")
	_use(0, 0)
	_same(_held(), 1, "uno a ogni sua azione")
	_put(5)
	_check(_waiting().contains("5 figli: i suoi attacchi −15%"), "si legge quanto tolgono (%s)" % _waiting())
	var less: Array = _toll(2)
	_same(less[0], less[1], "la carta promette quello che succede")
	_check(absf(less[0][2] / float(full[0][2]) - 0.85) < 0.03, "cinque figli: −15%% (%s e %s)" % [less, full])
	_same(_held(), 4, "a fine giro uno torna a casa")
	_four("cactus", [TIES])
	var bare_blow: Array = _toll(0, 0, 40)
	_put(4)
	var on_him: Array = _toll(0, 0, 40)
	_check(absf(on_him[0][0] / float(bare_blow[0][0]) - 0.88) < 0.03 and on_him[0] == on_him[1], "vale anche sul domatore (%s, %s)" % [on_him, bare_blow])


func _check_kids_outside() -> void:
	_outgoing("cactus", [TIES], Effect.NONE, [], [])
	_put(3)
	_swap(0)
	_check(_waiting().contains("3 figli"), "se esce restano sul boss (%s)" % _waiting())
	_pass_round()
	_same(_duel._bench.seats[0].line[1], 2, "e ne torna uno a giro anche da fuori")
	_swap(0)
	_same(_held(), 2, "rientrando sono i suoi")
	_duel._drain(0, 5000, false)
	_same(_held(), 2, "anche da a terra restano")


func _check_ties() -> void:
	_four("cactus", [TIES])
	_put(1)
	_use(0, 1)
	_same([_held(), _boss_states().has(S.UNBALANCED), _open_to("spiazzato")], [3, true, true], "due figli in più, sbilanciato, spiazzato")
	_pass_round()
	_same(_held(), 3, "in questo giro nessuno torna a casa")
	_pass_round()
	_same(_held(), 2, "in quello dopo sì")
	_four("cactus", [TIES])
	var full: int = _toll(2)[0][2]
	_four("cactus", [TIES])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(absf(less[0][2] / float(full) - 0.65) < 0.03, "−35%% (%s su %d)" % [less, full])
	_same(_held(), 0, "resta attaccato, e a fine giro torna")


func _check_chip() -> void:
	for case: Array in [[true, 3], [true, 0], [false, 3]]:
		_four("cactus", [CHIP], Effect.NONE, 3, [_opener("logorato")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [1 + case[1] if case[0] else 1, told, (0 if case[1] > 0 else 1) if case[0] else case[1] + 1], "preparata %s, figli %d: uno per figlio più il suo, e tornano a casa" % case)
	_four("cactus", [CHIP])
	_one_attack()
	_wait_help(0, 0)
	_check(not _duel._help.rows(0)[1].usable, "in difesa non si usa")


func _check_sitter() -> void:
	var whole: int = 0
	for on: bool in [false, true]:
		_four("cactus", [TIES], Effect.BABYSITTER if on else Effect.NONE)
		_duel._life[1] = 500.0
		_duel._passives.tell_tags()
		_same((_last("passive_tags_changed")[0] as Dictionary).get(2, ""), "figlio in spalla" if on else "", "si legge su chi sta peggio")
		var done: Array = _toll(2)
		_same(done[0], done[1], "la carta promette quello che succede")
		if on:
			_check(absf(done[0][2] / float(whole) - 0.75) < 0.03, "un quarto in meno (%s su %d)" % [done, whole])
		whole = done[0][2]
		_same([_worked(Effect.BABYSITTER), _held()], [int(on), 0], "e il figlio resta sul boss, fino a fine giro")
	_four("cactus", [TIES], Effect.BABYSITTER)
	_duel._life[1] = 500.0
	_same([_toll(3)[0][3] > 0, _worked(Effect.BABYSITTER)], [true, 0], "su un altro non serve")
	_same(_toll(1)[0][1] > 0 and _worked(Effect.BABYSITTER) == 0, true, "né su di lui")
	# Una volta per turno.
	_four("cactus", [TIES], Effect.BABYSITTER)
	_duel._life[1] = 500.0
	_one_attack(null, 1, 60)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, 2)
	_duel.on_action_chosen(0)
	for k: int in 6000:
		if _duel._attacks_done == 1 and _duel._state == State.INTERVENING:
			break
		_duel.advance(STEP)
	_same([_held(), _duel._kin.sitter_share(1), _duel._kin.tag(1)], [1, 1.0, ""], "il secondo attacco del turno è intero")


func _check_roots() -> void:
	for on: bool in [true, false]:
		_four("cactus", [TIES], Effect.TAKES_ROOT if on else Effect.NONE)
		_put(3)
		_knock_down()
		_pass_round()
		_same([_held(), _duel._down], [3 if on else 2, false], "il boss era a terra: %s" % ("restano" if on else "uno torna"))
		_pass_round()
		_same(_held(), 2 if on else 1, "da in piedi torna")


func _check_adopted() -> void:
	for on: bool in [true, false]:
		_outgoing("cactus", [TIES], Effect.ADOPTED if on else Effect.NONE, [_bolt(METAL)], [])
		_put(1)
		_swap(0)
		_same(_duel._kin.tag(0), "porta un figlio" if on else "", "si legge su chi entra")
		_check(_said(0, 0).contains("si attacca un figlio") == on, "e sulla sua carta")
		_use(0, 0)
		_use(1, 0)
		_same(_duel._bench.seats[0].line[1], 2 if on else 1, "un'azione di chi è entrato: %s" % ("un figlio" if on else "niente"))
		_pass_round()
		_swap(0)
		_same([_held(), _duel._kin._adopted.size()], [1 if on else 0, 0], "rientrando il figlio torna con lui")


# --- Il calamaro --------------------------------------------------------------

func _check_trails() -> void:
	_crew("calamaro", [NIGHT], Effect.NONE, [_plain(FURETTO, [_bolt(FIRE)]), _plain("medusa_ciclope", [_bolt(WATER)])])
	_duel.config.actions_per_round = 9
	_duel._refill_actions()
	_use(1, 0)
	_same(_held(), 0, "un compagno solo non basta")
	_use(2, 0)
	_same(_held(), 1, "due compagni di elemento diverso, uno dopo l'altro")
	_use(0, 0)
	_same(_held(), 2, "e una quando agisce lui")
	_pass_round()
	_same(_held(), 1, "a fine giro ne sparisce una")
	_use(1, 0)
	_use(0, 0)
	_use(2, 0)
	_same(_held(), 2, "se in mezzo agisce lui, no")
	_crew("calamaro", [NIGHT], Effect.NONE, [_plain(FURETTO), _plain(FURETTO)])
	_use(1, 0)
	_use(2, 0)
	_same(_held(), 0, "se hanno lo stesso elemento, no")


func _check_night() -> void:
	_four("calamaro", [NIGHT])
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.SLOW), _boss_states().has(S.CONFUSED), _open_to("distratto")], [told, 2, true, false, true], "un colpo, due scie, rallentato e basta, distratto")
	_four("calamaro", [NIGHT])
	var full: int = _toll(2)[0][2]
	_four("calamaro", [NIGHT])
	_put(1)
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(absf(less[0][2] / float(full) - 0.6) < 0.03, "−40%% (%s su %d)" % [less, full])
	_same(_held(), 1, "una scia, e una sparisce")


func _check_perfect() -> void:
	var done: Dictionary[String, int] = {}
	for case: Array in [["sola", false, false, 3], ["un elemento", true, false, 3], ["due elementi", true, true, 3], ["due, senza scie", true, true, 0]]:
		_four("calamaro", [PERFECT], Effect.NONE, 3, [_opener("spiazzato")])
		if case[1]:
			_use(1, 1)
		if case[2]:
			_use(2, 0)
		_put(case[3])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_check(_said_note(0, 1).contains("due elementi hanno già agito") == case[2], "%s: la carta (%s)" % [case[0], _said_note(0, 1)])
		done[case[0]] = _use(0, 1)
		_same([hits, done[case[0]], _held()], [maxi(case[3], 1) if case[1] else 1, told, (0 if case[3] > 0 else 1) if case[1] else 4], "%s: un colpo per scia, come dice la carta" % case[0])
	_check(absf(done["due elementi"] / float(done["un elemento"]) - 4.0 / 3.0) < 0.04, "il primo vale doppio (%s)" % done)


func _check_tailwind() -> void:
	for on: bool in [true, false]:
		_four("calamaro", [NIGHT], Effect.TAILWIND if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
		var full: float = _costs(1)[1]
		_use(0, 1)
		_same(_costs(1)[1], full - (10.0 if on else 0.0), "la mossa dopo la sua costa %s" % ("10 in meno" if on else "uguale"))
		_check(_said(1, 1).contains("vento in poppa") == on, "e lo scrive")
		var before: float = _duel._focus
		_use(1, 1)
		_same(before - _duel._focus, full - (10.0 if on else 0.0), "e si paga così")
		_same(_costs(2)[1], full, "quella dopo ancora costa intera")
	_four("calamaro", [NIGHT], Effect.TAILWIND, 3, [_bolt(FIRE)])
	var whole: float = _costs(1)[1]
	_use(0, 0)
	_same(_costs(1)[1], whole, "dopo un attacco base no")
	_pass_round()
	_use(0, 1)
	_pass_round()
	_same(_costs(1)[1], whole, "né al giro dopo")


func _check_cloud() -> void:
	for on: bool in [true, false]:
		_outgoing("calamaro", [NIGHT], Effect.INTO_THE_BLACK if on else Effect.NONE, [_bolt(METAL)])
		_swap(0)
		_check(_waiting().contains("nuvola nera") == on, "uscendo (%s)" % _waiting())
		var first: Array = _toll(2)
		_same(first[0], first[1], "la carta promette quello che succede")
		var second: Array = _toll(2)
		_check(absf(first[0][2] / float(second[0][2]) - (0.67 if on else 1.0)) < 0.03, "il primo attacco del turno dopo %s (%s, %s)" % ["fa un terzo in meno" if on else "è intero", first, second])


func _check_flock() -> void:
	for on: bool in [true, false]:
		_four("calamaro", [NIGHT], Effect.IN_FLOCK if on else Effect.NONE, 3, [_file("common/assalto")], [_bolt(WATER)])
		_use(1, 1)
		_same(_held(), int(on), "un compagno corre addosso al boss: %s" % ("una scia" if on else "niente"))
		_pass_round()
		var held: int = _held()
		_use(2, 1)
		_same(_held(), held, "una mossa da ferma no")
	var moving: Array = ["fire/ember_pounce", "body/battering_ram", "signatures/undermine", "signatures/riposte"].filter(func(name: String) -> bool: return ResourceLoader.exists("res://data/moves/%s.tres" % name))
	_check(moving.all(func(name: String) -> bool: return DuelKin.displaces(_file(name))), "corse, salti e scavi spostano (%s)" % [moving])
	_check(not DuelKin.displaces(_file("fire/flare")) and not DuelKin.displaces(_file("signatures/full_bloom")), "Flare no")


# --- La rana pescatrice -------------------------------------------------------

func _check_wires() -> void:
	_four("rana_pescatrice", [HOOK, FISH])
	_use(1, 0)
	_same(_held(), 0, "chi agisce prima di lei non è al filo")
	_use(0, 0)
	_same([_held(), _duel._kin.tag(1), _duel._kin.tag(2)], [0, "", ""], "la sua azione non dà tacche")
	_four("rana_pescatrice", [HOOK, FISH])
	_use(0, 0)
	_use(2, 0)
	_same([_held(), _duel._kin.tag(2), _duel._kin.tag(1)], [1, "al filo", ""], "un compagno che agisce dopo sì, e si legge sulla casella")
	_boss_hits(3)
	_same(_held(), 2, "il boss ferisce chi è al filo: una tacca")
	_same(_duel._kin.tag(2), "", "al giro dopo si ricomincia")
	_boss_hits(3)
	_same(_held(), 2, "e chi non è collegato non ne dà")
	_use(0, 0)
	_use(1, 0)
	_boss_hits(0)
	_same(_held(), 3, "né un attacco sul domatore")


func _check_hook() -> void:
	_four("rana_pescatrice", [HOOK], Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
	_check(_said_note(0, 1).contains("una scossa da"), "la carta dice quanto (%s)" % _said_note(0, 1))
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _boss_states().has(S.CHARGED), _open_to("distratto")], [told, true, true], "un colpo, carico, distratto")
	_check(_waiting().contains("esca"), "si legge (%s)" % _waiting())
	_check(_said_note(1, 1).contains("esca: una scossa"), "la carta del compagno lo dice (%s)" % _said_note(1, 1))
	_check(_said(2, 0).contains("fa scattare l'esca"), "anche sull'attacco base (%s)" % _said(2, 0))
	_events.erase("boss_state_damage")
	_use(1, 1)
	_same(_count_damage("Hook, Line and Sinker"), 1, "una scossa")
	_use(2, 0)
	_same(_count_damage("Hook, Line and Sinker"), 2, "e una dall'attacco base dell'altro")
	_pass_round()
	_use(1, 1)
	_same([_count_damage("Hook, Line and Sinker"), _waiting().contains("esca")], [2, false], "al giro dopo è finita")
	_four("rana_pescatrice", [HOOK], Effect.NONE, 3, [_bolt(FIRE)])
	_duel.config.actions_per_round = 9
	_duel._refill_actions()
	_events.erase("boss_state_damage")
	_use(0, 1)
	_use(1, 1)
	_duel._acted[1] = 0
	_use(1, 0)
	_same(_count_damage("Hook, Line and Sinker"), 1, "una a testa")
	_four("rana_pescatrice", [HOOK])
	var full: int = _toll(2)[0][2]
	_four("rana_pescatrice", [HOOK])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(absf(less[0][2] / float(full) - 0.65) < 0.03, "−35%% (%s su %d)" % [less, full])


func _check_fish() -> void:
	var done: Array[int] = []
	for case: Array in [[true, 4, false], [true, 4, true], [true, 0, true], [false, 4, true]]:
		_four("rana_pescatrice", [FISH], Effect.NONE, 3, [_opener("spiazzato")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		if case[2]:
			_duel._states.apply(S.CHARGED, 1, false, 0, 0.0, 1.0)
			_duel._emit_states()
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_check(_said_note(0, 1).contains("l'ultimo +50%") == (case[0] and case[2]), "la carta dice l'ultimo (%s)" % _said_note(0, 1))
		_events.erase("action_resolved")
		_use(0, 1)
		done.append(_last("action_resolved")[3])
		_same([hits, done[-1], _held()], [maxi(case[1], 1) if case[0] else 1, told, 0 if case[0] else 4], "preparata %s, fili %d, carico %s: un colpo per filo, come dice la carta" % case)
	_check(absf(done[1] / float(done[0]) - 4.5 / 4.0) < 0.03, "l'ultimo fa metà in più (%s)" % [done])


func _check_socket() -> void:
	for on: bool in [true, false]:
		_four("rana_pescatrice", ["common/stuzzica"] if ResourceLoader.exists("res://data/moves/common/stuzzica.tres") else [HOOK], Effect.POWER_SOCKET if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
		_use(0, 1)
		_duel._states.consume(S.CHARGED)
		_check(_waiting().contains("presa di corrente") == on, "si legge (%s)" % _waiting())
		_check(_said(1, 1).contains("lascia il boss carico") == on, "la carta del compagno")
		_use(1, 1)
		_same(_boss_states().has(S.CHARGED), on, "la mossa di un compagno dopo la sua %s" % ("lo lascia carico" if on else "no"))
		_check(not _said(2, 1).contains("lascia il boss carico"), "una sola")


func _check_circuit() -> void:
	for on: bool in [true, false]:
		_four("rana_pescatrice", [HOOK], Effect.SHORT_CIRCUIT if on else Effect.NONE)
		_events.erase("boss_state_damage")
		_use(0, 0)
		_use(1, 0)
		_one_attack(null, 3, 10)
		_wait_help(0, 2)
		var before: int = _duel._boss_hp
		_duel.on_action_chosen(0)
		_until_free()
		_same([_count_damage("corto circuito"), before - _duel._boss_hp], [int(on), _duel._kin.circuit_damage(0) if on else 0], "un attacco su chi è al filo: %s" % ("una scossa sola" if on else "niente"))
		_boss_hits(2)
		_same(_count_damage("corto circuito"), int(on), "se non è al filo no")


func _check_ground() -> void:
	var whole: int = 0
	for on: bool in [false, true]:
		_four("rana_pescatrice", [HOOK], Effect.EARTHED if on else Effect.NONE)
		var done: Array = _toll(2)
		_same(done[0], done[1], "la carta promette quello che succede")
		if on:
			_same(done[0], [0, roundi(whole / 3.0), roundi(whole / 3.0), roundi(whole / 3.0)], "un terzo a testa")
		whole = done[0][2]
		var tamer: Array = _toll(0)
		_check(tamer[0][0] > 0 and tamer[0].slice(1) == [0, 0, 0], "sul domatore resta a lui (%s)" % [tamer])
	_four("rana_pescatrice", [HOOK], Effect.EARTHED)
	_duel._life[1] = 10.0
	var fall: Array = _toll(3)
	_same([fall[0], _duel.is_fighter_down(1)], [fall[1], true], "chi è fragile può cadere, e la carta lo dice")
	var two: Array = _toll(3)
	_check(two[0][3] == two[0][1] and absi(two[0][3] * 2 - whole * 3) <= 3 and two[0] == two[1], "in due, metà a testa (%s su %d)" % [two, whole * 3])
	_four("rana_pescatrice", [HOOK], Effect.EARTHED)
	var flurry: Array = _toll(2, 0, 20, 3)
	_check(flurry[0] == flurry[1] and flurry[0][1] == flurry[0][2], "una raffica intera si divide (%s)" % [flurry])
	_same(_worked(Effect.EARTHED), 1, "e si dice una volta sola")
	# Solo il primo attacco del turno.
	_four("rana_pescatrice", [HOOK], Effect.EARTHED)
	_one_attack(null, 1, 60)
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_wait_help(0, 2)
	_duel.on_action_chosen(0)
	for k: int in 6000:
		if _duel._attacks_done == 1 and _duel._state == State.INTERVENING:
			break
		_duel.advance(STEP)
	_same(_duel._kin.splits(1).size(), 0, "il secondo attacco del turno è di chi lo prende")


# --- Il chitone ---------------------------------------------------------------

func _check_scales() -> void:
	_crew("chitone", [SCRATCH, BALL], Effect.NONE, [_plain(FURETTO, [_bolt(FIRE)]), _plain("medusa_ciclope", [_bolt(WATER)])], [_plain(GEO)], [WATER] as Array[TypeData])
	_same(_held(), 0, "comincia senza scaglie tolte")
	var resisted: Array = [METAL, FIRE, WATER, EARTH_TYPE].filter(func(element: TypeData) -> bool: return _duel._matchup(element) < 0)
	_check(resisted.has(FIRE), "il boss d'Acqua resiste al Fuoco (%d elementi della squadra)" % resisted.size())
	var before: int = _promised(1, 1)
	_use(0, 0)
	_same([_held(), _duel._kin.bare.size()], [1, 0], "una scaglia a ogni sua azione: non basta")
	_pass_round()
	_use(0, 0)
	_same([_held(), _duel._kin.bare], [2, [resisted[0]]], "due: non resiste più a un elemento della squadra")
	_check(_waiting().contains("nudo: non resiste a %s" % resisted[0].display_name), "si legge (%s)" % _waiting())
	_put(5)
	_same(_duel._kin.bare.size(), mini(resisted.size(), 2), "quattro: un altro, se c'è")
	_check(_promised(1, 1) > before and _duel._matchup(FIRE) == 0, "e la mossa di Fuoco fa danno pieno (%d, prima %d)" % [_promised(1, 1), before])
	_duel._drain(0, 5000, false)
	_pass_round()
	_same([_held(), _duel._matchup(FIRE)], [5, 0], "non si perdono: né a terra, né a fine giro")
	_crew("chitone", [SCRATCH], Effect.NONE, [_plain(FURETTO)], [_plain(GEO)], [NATURE] as Array[TypeData])
	_duel._setup.boss_bare_to = null
	var none: bool = [METAL, FIRE].all(func(element: TypeData) -> bool: return _duel._matchup(element) >= 0)
	_put(4)
	_check(not none or _duel._kin.bare.all(func(element: TypeData) -> bool: return element == EARTH_TYPE), "se il boss non resiste a chi è in campo guarda la riserva (%s)" % _waiting())


func _check_scratch() -> void:
	_four("chitone", [SCRATCH])
	var told: int = _promised(0, 1)
	_same([_use(0, 1), _held(), _boss_states().has(S.ARMOR_BROKEN), _open_to("logorato")], [told, 2, true, true], "un colpo, due scaglie, armatura rotta, logorato")
	_four("chitone", [SCRATCH])
	var full: int = _toll(2)[0][2]
	_four("chitone", [SCRATCH])
	var less: Array = _toll(2, 1)
	_same(less[0], less[1], "in difesa la carta promette quello che succede")
	_check(absf(less[0][2] / float(full) - 0.55) < 0.03, "−45%% (%s su %d)" % [less, full])
	_same(_held(), 1, "e una scaglia")


func _check_ball() -> void:
	for case: Array in [[true, 3], [true, 0], [false, 3]]:
		_four("chitone", [BALL], Effect.NONE, 3, [_opener("distratto")])
		if case[0]:
			_use(1, 1)
		_put(case[1])
		var hits: int = _tells(0, 1)
		var told: int = _promised(0, 1)
		_same([hits, _use(0, 1), _held()], [1 + case[1] if case[0] else 1, told, case[1] + 1], "preparata %s, scaglie %d: uno più uno per scaglia, e restano tolte" % case)


func _check_sandpaper() -> void:
	for on: bool in [true, false]:
		_four("chitone", [SCRATCH], Effect.SANDPAPER if on else Effect.NONE)
		_boss_hits(1)
		_same(_held(), int(on), "il boss lo colpisce: %s" % ("una scaglia" if on else "niente"))
		_boss_hits(2)
		_same(_held(), int(on), "colpisce un altro: niente")
		_guards(1, 2)
		_same(_held(), 1 + 2 * int(on), "quando interviene %s" % ("una in più di quella della lingua" if on else "solo quella della lingua"))


func _check_hollow() -> void:
	for on: bool in [true, false]:
		_outgoing("chitone", [SCRATCH], Effect.OWN_HOLLOW if on else Effect.NONE)
		_put(1)
		_swap(0)
		_pass_round()
		_swap(0)
		_same(_held(), 3 if on else 1, "quando rientra %s" % ("due scaglie" if on else "niente"))


func _check_file() -> void:
	for on: bool in [true, false]:
		_four("chitone", [SCRATCH], Effect.FILE_HAND if on else Effect.NONE, 3, [_bolt(FIRE)], [_bolt(WATER)])
		_use(0, 1)
		_check(_said(1, 1).contains("toglie una scaglia") == on, "la carta del compagno")
		_use(1, 1)
		_same(_held(), 2 + int(on), "la mossa subito dopo la sua: %s" % ("una scaglia" if on else "niente"))
		_use(2, 1)
		_same(_held(), 2 + int(on), "quella dopo ancora no")
	_four("chitone", [SCRATCH], Effect.FILE_HAND, 3, [_bolt(FIRE)])
	_use(0, 1)
	_use(1, 0)
	_same(_held(), 2, "un attacco base no")


# --- Le carte -----------------------------------------------------------------

# Ogni firma e ogni passiva ha la sua frase, e si gioca fino in fondo con ognuna.
func _check_cards() -> void:
	for case: Array in [["cactus", [TIES, CHIP], [Effect.BABYSITTER, Effect.TAKES_ROOT, Effect.ADOPTED]], ["calamaro", [NIGHT, PERFECT], [Effect.TAILWIND, Effect.INTO_THE_BLACK, Effect.IN_FLOCK]],
			["rana_pescatrice", [HOOK, FISH], [Effect.POWER_SOCKET, Effect.SHORT_CIRCUIT, Effect.EARTHED]], ["chitone", [SCRATCH, BALL], [Effect.SANDPAPER, Effect.OWN_HOLLOW, Effect.FILE_HAND]]]:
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

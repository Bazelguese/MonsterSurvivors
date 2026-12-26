extends "res://scripts/ui/duel_interventions_test.gd"
## Prova della guardia (docs/PIANO_CLASSI.md, sezione 2): chi nel giro è rimasto
## fermo interviene a forza piena, chi ha agito a metà.
## scenes/tests/test_duel_guard.tscn. Usa gli attrezzi della prova degli interventi.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Pezzi    solo i gruppi che cominciano così

## Chi ha agito nel giro, quando il turno passa al boss.
var _moved: PackedByteArray = PackedByteArray([1, 0, 0])


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_guard_data)
	_group("Pezzi", _check_halves)
	_group("Conti", _check_half_forecasts)
	_group("Restano", _check_lasting)
	_group("Giro", _check_who_acted)
	_group("Ultimo punto", _check_last_point)
	_group("Passare", _check_pass_text)
	_group("Spenta", _check_guard_off)
	print("La guardia: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _new_duel(fighters: Array, hits: int = 2, tweak: Callable = Callable(), types: Array[TypeData] = []) -> void:
	super(fighters, hits, func(config: DuelConfig, boss: BossData) -> void:
		config.orders = true
		if tweak.is_valid():
			tweak.call(config, boss), types)


func _pass_turn() -> void:
	if _duel._state in [State.CHOOSING, State.ORDERING]:
		_duel._acted = _moved.duplicate()
		_duel._acted.resize(_duel.fighter_count())
		_duel._end_player_turn()


# Il piano dell'intervento del mostro 0, che ha agito (acted) o è rimasto fermo.
func _plan(acted: bool) -> DuelInterventions.Plan:
	_duel._acted[0] = int(acted)
	return _duel._help.plan_of(0, 1)


func _check_guard_data() -> void:
	_same(_duel_config().acted_help_share, 0.5, "chi ha agito aiuta a metà")
	_check(_duel_config().guard_on(), "e nel gioco è accesa")


func _check_halves() -> void:
	_case("fire/flame_lance")
	var full: DuelInterventions.Plan = _plan(false)
	var half: DuelInterventions.Plan = _plan(true)
	_same([full.damage, half.damage], [18, 9], "danno")
	_same([full.cut, half.cut], [0.3, 0.15], "danno tolto")
	_case("body/battering_ram")
	_same([_plan(false).cut, _plan(true).cut], [0.35, 0.175], "chi prende il colpo ne toglie metà")
	_check(_plan(true).takes, "ma lo prende lo stesso")
	_case("metal/caltrops")
	_same([_plan(false).hit_damage, _plan(true).hit_damage], [5, 3], "danno a ogni colpo (2,5 si arrotonda)")
	_case("corruption/wither")
	_same([_plan(false).damage, _plan(true).damage], [1500, 750], "parte della vita del boss")
	_case("earth/rampart")
	_same([_duel._help.predict(_plan(false)).shields[2], _duel._help.predict(_plan(true)).shields[2]], [250, 125], "scudo")
	_case("water/hot_spring")
	_duel._life[1] = 500.0
	_same([_duel._help.predict(_plan(false)).heals[2], _duel._help.predict(_plan(true)).heals[2]], [100, 50], "cura")
	_check(_plan(true).holds, "\"tiene in piedi\" resta intero")
	_case("water/ebb_tide")
	_same([_duel._help.predict(_plan(false)).heals[2], _duel._help.predict(_plan(true)).heals[2]], [60, 30], "quello che riprende dopo il colpo")
	_case("air/headwind")
	_same([_plan(false).lost_last, _plan(true).lost_last], [1, 1], "un colpo perso resta perso")
	_case("fire/powder_keg")
	var said: DuelInterventions.Outcome = _duel._help.predict(_plan(true))
	_same([said.losses[1], said.boss_damage], [10, 13], "il prezzo resta intero, il danno no")
	_case("lightning/quick_charge")
	var focus: float = _duel._focus
	_duel._acted[0] = 1
	_help_with(0, 1)
	_same(_duel._focus, focus + 21.0, "il Focus che ridà resta intero")
	_case("fire/flare")
	_duel._acted[0] = 1
	_help_with(0, 1)
	_same(_duel._states.count(S.BURN), 1, "e gli stati anche")
	# "Il prossimo intervento vale una volta e mezza" si moltiplica con la guardia.
	_case("fire/flame_lance")
	_duel._help.next_factor = 1.5
	_same([_plan(false).damage, _plan(true).damage], [27, 14], "con Overclock prima: 18 x 1,5, e metà")


	# La carta avverte solo se c'è qualcosa che si dimezza.
	for case: Array in [["corruption/bloodlust", 2, false], ["corruption/bloodlust", 0, true], ["nature/sproutlings", 2, false], ["fire/flame_lance", 2, true], ["body/battering_ram", 2, true], ["water/hot_spring", 2, true], ["corruption/blight", 2, true]]:
		_case(case[0], case[1])
		_duel._acted[0] = 1
		_same(_duel._help.rows(0)[1].halved, case[2], "\"Metà forza\" su %s, bersaglio %d" % [case[0], case[1]])


# Tutte le mosse a metà: quello che la carta promette è quello che succede.
func _check_half_forecasts() -> void:
	_case("fire/flare")
	_same(_duel._help.plan_of(0, 1).factor, 0.5, "i conti che seguono sono davvero a metà")
	_check_forecasts()


func _check_lasting() -> void:
	# Tiene la forza di chi l'ha fatto, anche se il prossimo è fermo.
	_case("water/ripple")
	_duel._acted[0] = 1
	_help_with(0, 1)
	_same(_duel._help.next_cut, 0.15, "la riduzione dell'attacco dopo è metà")
	_case("body/grapple", 2, 2)
	_duel._attacks_left = 1
	_duel._acted[0] = 1
	_help_with(0, 1)
	_same(_duel._help.taker_cut, 0.175, "chi resta in mezzo toglie la metà anche dopo")
	_case("corruption/blight")
	_duel._acted[0] = 1
	_help_with(0, 1)
	_same(_duel._moves.placed[0].power, 0.5, "quello che lascia sul boss fa metà danno")


# Chi si rialza grazie a un intervento si rialza anche se aveva pochissima vita.
func _check_last_point() -> void:
	for acted: int in [0, 1]:
		for life: float in [1.0, 2.0, 3.0, 40.0]:
			_case("water/ebb_tide")
			_duel._acted[0] = acted
			_duel._life[1] = life
			_duel._help._lives_at_start[2] = life
			var said: DuelInterventions.Outcome = _duel._help.predict(_duel._help.plan_of(0, 1))
			_help_with(0, 1)
			var who: String = "Ebb Tide %s su un mostro con %d di vita" % ["a metà" if acted == 1 else "piena", roundi(life)]
			_check(said.falls.is_empty() and not _duel.is_fighter_down(1), "%s: lo rialza, come promesso" % who)
			_same(_life(1), said.heals.get(2, 0), "%s: con la vita promessa" % who)


# "Passa al boss" promette l'aiuto a forza piena solo se servirà a qualcosa.
func _check_pass_text() -> void:
	var promise: String = "Chi è rimasto fermo aiuta a forza piena"
	var open: Callable = func() -> void:
		_new_duel([_fighter(TALPA, ["fire/flare"], 2), _fighter(TARTARUGA, ["fire/flare"])])
	var told: Callable = func() -> bool: return _duel._orders.rows()[-1].text.contains(promise)
	open.call()
	_check(told.call(), "un mostro fermo che potrà aiutare: lo dice")
	_duel._acted[0] = 1
	_duel._under[1] = 1
	_check(not told.call(), "resta fermo solo chi è sottoterra: niente promesse")
	open.call()
	_duel._down = true
	_check(not told.call(), "boss a terra, salta il turno: niente promesse")
	_duel._rises_on_own_turn = true
	_check(told.call(), "se si rialza in tempo per attaccare: lo dice")
	open.call()
	_duel._sleepy = true
	_check(not told.call(), "boss che dormirà: niente promesse")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)])
	_check(not told.call(), "nessuno ha mosse per intervenire: niente promesse")


func _check_who_acted() -> void:
	_new_duel([_fighter(TALPA, ["fire/flame_lance"], 2), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
	var told: Array = []
	_duel.help_strength_changed.connect(func(factors: PackedFloat32Array) -> void: told.append(factors))
	_to_attack()
	_same(told.back(), PackedFloat32Array([0.5, 1.0, 1.0]), "il duello dice a che forza aiuta ognuno")
	var rows: Array = _last("interventions_offered")[1]
	_check((rows[1] as DuelInterventions.Row).halved and not (rows[0] as DuelInterventions.Row).halved, "e lo dice sulla voce, non su \"incassa\"")
	_moved = PackedByteArray([0, 1, 0])
	_finish_turn()
	_to_attack()
	_same(told.back(), PackedFloat32Array([1.0, 0.5, 1.0]), "nel giro dopo si riparte: conta chi ha agito in quello")
	_moved = PackedByteArray([1, 0, 0])
	# Rialzato con Soccorri e rimasto fermo: aiuta a forza piena.
	_finish_turn()
	_duel._acted[2] = 1
	_duel._life[2] = 0.0
	_duel._fighter_down[2] = 1
	_duel.rescue_fighter(2)
	_same(_duel.help_factor(2), 1.0, "rialzato e fermo: forza piena")
	# L'All-Out non è un'azione dei mostri.
	_finish_turn()
	_duel._charge = _duel._charge_max()
	_duel.on_all_out_chosen()
	var guard: int = 0
	while not (_duel._state in [State.CHOOSING, State.ORDERING]) and guard < 3000:
		_tick()
		guard += 1
	_check(not _all("all_out_resolved").is_empty(), "l'All-Out è partito")
	_same(range(3).map(func(i: int) -> float: return _duel.help_factor(i)), [1.0, 1.0, 1.0], "l'All-Out non toglie la guardia")
	# Le azioni vere, giocate: attacco base e "Scava".
	_duel.on_fighter_picked(1)
	_duel.on_action_chosen(0)
	guard = 0
	while not (_duel._state in [State.CHOOSING, State.ORDERING]) and guard < 3000:
		_tick()
		guard += 1
	_same(_duel.help_factor(1), 0.5, "un attacco base conta come azione")
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(2)
	guard = 0
	while not (_duel._state in [State.CHOOSING, State.ORDERING, State.INTERVENING]) and guard < 3000:
		_tick()
		guard += 1
	_same(_duel._under[0], 1, "la talpa ha scavato")
	_same(_duel.help_factor(0), 0.5, "e anche scavare è un'azione")


func _check_guard_off() -> void:
	var off: Callable = func(config: DuelConfig, _boss: BossData) -> void: config.acted_help_share = 1.0
	_case("fire/flame_lance", 2, 2, 1, TARTARUGA, off)
	_same(_plan(true).damage, 18, "interruttore spento: forza piena")
	_check(not _duel._help.rows(0)[1].halved, "e la carta non dice niente")
	_case("fire/flame_lance", 2, 2, 1, TARTARUGA, func(config: DuelConfig, _boss: BossData) -> void: config.actions_per_round = 0)
	_same(_plan(true).damage, 18, "se le azioni non si contano, forza piena")

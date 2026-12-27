extends "res://scripts/ui/duel_orders_test.gd"
## Prova del cambio con la riserva nel duello (docs/PIANO_CAMBIO_DUELLO.md, passo C1):
## scenes/tests/test_duel_swap.tscn. Sistema vero, senza scena, cogli attrezzi della prova
## degli ordini. Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const FURETTO: String = "furetto_mascherato"
const COLIBRI: String = "colibri_vortice"

var _outside: Array[DuelFighter] = []
var _setup_tweak: Callable = Callable()
var _given: DuelSetup


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Voce", _check_row)
	_group("Domande", _check_questions)
	_group("Azioni", _check_costs)
	_group("Memoria", _check_memory)
	_group("Perde", _check_lost)
	_group("Campo", _check_field)
	_group("Ritardo", _check_burst)
	_group("Boss", _check_boss)
	_group("Preparazioni", _check_prepared)
	_group("Classi", _check_classes)
	_group("Guardia", _check_guard)
	_group("Sconfitta", _check_defeat)
	_group("Forza", _check_strength)
	_group("Partita", _check_gate)
	_group("A caso", _check_random)
	print("Cambio nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _fill(setup: DuelSetup) -> void:
	setup.reserve = _outside
	_given = setup
	if _setup_tweak.is_valid():
		_setup_tweak.call(setup)


# Un duello con count mostri in campo e questi in riserva.
func _with_bench(outside: Array, count: int = 3, tamer: String = "stratega", tweak: Callable = Callable(), field: Array = []) -> void:
	_outside.assign(outside)
	var squad: Array = field
	if squad.is_empty():
		for name_now: String in [TALPA, LEMURE, MEDUSA, LUMACA].slice(0, count):
			squad.append(_fighter(name_now, [_strike(_fire)]))
	_new_duel(squad, tamer, [], 0.0, tweak)


# Il cambio: esce il mostro slot, entra chi è al posto entrant della riserva.
func _swap(slot: int, entrant: int = 0) -> void:
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_index(Kind.SWAP))
	if not _duel._entrants.is_empty():
		_duel.on_action_chosen(entrant)
	_duel.on_support_target_chosen(slot + 1)
	_settle()


func _name(slot: int) -> String:
	return _duel._setup.fighters[slot].monster.resource_path.get_file().get_basename()


func _out_name(k: int) -> String:
	return _duel._bench.seats[k].fighter.monster.resource_path.get_file().get_basename()


# --- I controlli ---

func _check_row() -> void:
	_with_bench([])
	_same(_index(Kind.SWAP), -1, "senza riserva l'ordine non c'è")
	_same(_count("bench_changed"), 0, "e nessuno parla di riserva")
	_with_bench([_fighter(FURETTO)], 3, "stratega", func(config: DuelConfig) -> void: config.swaps = false)
	_same(_index(Kind.SWAP), -1, "spento nei dati, non c'è")
	_with_bench([_fighter(FURETTO)])
	var row: DuelOrders.Row = _row(Kind.SWAP)
	_check(row.usable and row.effect.contains(_duel._bench.seats[0].title()) and row.text.contains("Costa 1 azione"), "con uno in riserva dice chi può entrare: \"%s\"" % row.effect)
	_same(_last("bench_changed")[0].size(), 1, "la riserva viene detta alla partenza")
	_with_bench([_fighter(FURETTO), _fighter(COLIBRI)])
	_check(_row(Kind.SWAP).effect.contains("fra 2"), "con due si sceglie")
	var down: DuelFighter = _fighter(FURETTO)
	down.life = 0.0
	_with_bench([down])
	row = _row(Kind.SWAP)
	_check(not row.usable and row.reason.contains("a terra"), "chi in riserva è a terra non entra: \"%s\"" % row.reason)
	_with_bench([down, _fighter(COLIBRI)])
	_check(_row(Kind.SWAP).usable and _row(Kind.SWAP).entrant == 1, "se uno solo è in piedi, entra lui")


func _check_questions() -> void:
	_with_bench([_fighter(FURETTO, [_strike(_fire)]), _fighter(COLIBRI)])
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_index(Kind.SWAP))
	var rows: Array[DuelOrders.Row] = _last("orders_offered")[0]
	_check(_duel._state == State.ORDERING and rows.size() == 3 and rows[2].goes_back, "prima si chiede chi entra, e in fondo c'è \"Indietro\"")
	_check(rows[0].title == _duel._bench.seats[0].title() and rows[0].text.contains("Colpo Fuoco") and rows[0].effect.contains("vita 100 / 100") and rows[0].element != null, "ognuno dice elemento, mosse e vita: \"%s %s\"" % [rows[0].text, rows[0].effect])
	_duel.on_action_chosen(2)
	_check(_duel._state == State.ORDERING and _duel._entrants.is_empty() and (_last("orders_offered")[0] as Array)[0].order.kind == Kind.ALL_OUT, "\"Indietro\" torna agli ordini")
	_duel.on_action_chosen(_index(Kind.SWAP))
	_duel.on_action_chosen(1)
	var offered: Array = _last("support_targets_offered")
	_check(_duel._state == State.TARGETING and offered[3] == PackedByteArray([0, 1, 1, 1, 1]), "poi si chiede al posto di chi: non del domatore")
	_duel.on_support_target_chosen(4)
	_check(_duel._state == State.ORDERING and not _duel._entrants.is_empty(), "da lì \"Indietro\" torna a chi entra")
	_duel.on_support_target_chosen(1)
	_same(_count("fighter_swapped"), 0, "e finora non è cambiato niente")
	# A e D portano via dalla domanda senza lasciare niente a metà.
	_duel.on_fighter_selected(1)
	_check(_duel._state == State.CHOOSING, "si può cambiare idea e passare a un mostro")
	_duel.on_fighter_picked(_tamer())
	_check((_last("orders_offered")[0] as Array)[0].order.kind == Kind.ALL_OUT, "e tornando al domatore ci sono gli ordini")
	_with_bench([_fighter(FURETTO)])
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_index(Kind.SWAP))
	_same(_duel._state, State.TARGETING, "con uno solo in piedi si chiede subito al posto di chi")
	_duel.on_support_target_chosen(4)
	_check(_duel._state == State.ORDERING and (_last("orders_offered")[0] as Array)[0].order.kind == Kind.ALL_OUT, "e \"Indietro\" torna agli ordini")


func _check_costs() -> void:
	for count: int in [2, 3, 4]:
		_with_bench([_fighter(FURETTO), _fighter(COLIBRI)], count)
		_act(0, 0)
		_swap(0, 1)
		_check(_name(0) == COLIBRI and _out_name(1) == TALPA and _out_name(0) == FURETTO, "%d mostri: entra chi si è scelto, al posto di chi si è scelto" % count)
		_same(_last("actions_changed"), [1, 3], "%d mostri: è costato un'azione" % count)
		_check(_duel._state == State.CHOOSING and _duel._actor == 0 and _duel._can_act(0), "%d mostri: chi entra può agire subito, anche se chi è uscito aveva agito" % count)
		_check(_row(Kind.SWAP).reason == "un ordine a round", "%d mostri: un cambio a round" % count)
		_act(0, 0)
		_same(_turn(), DuelSystem.Side.BOSS, "%d mostri: tre azioni, e tocca al boss" % count)
		_next_round()
		_check(_row(Kind.SWAP).usable, "%d mostri: il round dopo si può cambiare ancora" % count)
		_swap(0, 1)
		_check(_name(0) == TALPA, "%d mostri: e chi era uscito può tornare" % count)
	# L'ultima azione.
	_with_bench([_fighter(FURETTO)], 2)
	_act(0, 0)
	_act(1, 0)
	_check(_row(Kind.SWAP).usable and _row(Kind.SWAP).effect.contains("in questo round non agisce"), "con l'ultima azione si può, e si dice che non agisce")
	_swap(1)
	_same(_turn(), DuelSystem.Side.BOSS, "poi tocca al boss")
	_check(_name(1) == FURETTO and _duel._acted[1] == 0, "chi è entrato c'è, e non ha agito")
	# Con le azioni finite no.
	_with_bench([_fighter(FURETTO)], 4)
	_act(0, 0)
	_act(1, 0)
	_act(2, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "azioni finite: niente cambio")
	# Chi è a terra esce e lascia il posto.
	_with_bench([_fighter(FURETTO)])
	_kill(1)
	_swap(1)
	_check(not _duel.is_fighter_down(1) and _name(1) == FURETTO and _duel._bench.seats[0].down, "si cambia anche uno a terra, che a terra resta")
	_next_round_after_pass()
	_check(not _row(Kind.SWAP).usable, "e da lì non può rientrare")
	# Aprire il giro conta una volta sola.
	_with_bench([_fighter(FURETTO)])
	_check(_duel.is_first_action(), "all'inizio la prima azione è da fare")
	_act(0, 0)
	_swap(0)
	_check(not _duel.is_first_action(), "chi entra al posto di chi ha agito non apre il round un'altra volta")
	_with_bench([_fighter(FURETTO)])
	_swap(0)
	_check(_duel.is_first_action(), "se non aveva agito nessuno sì")


func _next_round_after_pass() -> void:
	if _turn() == DuelSystem.Side.PLAYER:
		_duel.on_fighter_picked(_tamer())
		_duel.on_action_chosen(_rows().size() - 1)
		_settle()
	_next_round()


func _check_memory() -> void:
	var wide: MonsterStatsConfig = load("res://data/config/monster_stats_wide.tres")
	var values: PackedFloat32Array = PackedFloat32Array([80, 70, 60, 60, 60, 60, 60, 60, 60, 90])
	var away: DuelFighter = _fighter(FURETTO, [_strike(_fire), _strike(_water)])
	away.values = values
	away.stage = 3
	away.life = 42.0
	away.line_share = 0.6
	away.power_multiplier = 2.0
	var heavy: TechniqueData = _strike(_fire, func(data: DuelMoveData) -> void: data.weight = DuelMoveData.Weight.HEAVY)
	var lemur: DuelFighter = _fighter(LEMURE, [heavy, _strike(_fire)])
	lemur.line_share = 0.4
	_with_bench([away], 3, "stratega", Callable(), [_fighter(TALPA, [_strike(_fire)]), lemur, _fighter(MEDUSA, [_strike(_fire)])])
	_check(_duel._setup != _given, "la squadra data non è quella che il duello sposta")
	_act(1, 1)
	_duel._life[1] = 33.0
	var before: Array = [_duel._life[1], _duel._max_life[1], _duel._lines.value(1), _duel._dealt_by[1], _duel._defense_cut[1], _duel._rest.duplicate()]
	_check(_duel.is_resting(1, 1), "la mossa pesante del lemure riposa")
	_swap(1)
	_same([_duel._life[1], _duel._max_life[1], _duel._stage_now[1]], [42.0, 100.0, 3], "chi entra ha la sua vita e il suo stadio")
	_same(_duel._lines.value(1), roundi(0.6 * _duel._lines.line(1).maximum), "e le tacche della sua linea")
	_check(_duel._stats._values[1] == values and wide != null, "e le sue statistiche")
	_check(not _duel.is_resting(1, 1), "le sue mosse non riposano per colpa di chi è uscito")
	_same(_duel._dealt_by[1], 0.0, "il danno fatto al boss era di chi è uscito")
	_same([_last("fighter_swapped")[0], _last("fighter_swapped")[2]], [1, 3], "il cambio viene detto: posto e stadio")
	_same(_last("fighter_life_changed"), [1, 42.0, 100.0], "e subito dopo la vita")
	_check(_card(1, 1) > _card(0, 1), "la carta è quella di chi è entrato, con la sua Potenza")
	var held: DuelBench.Seat = _duel._bench.seats[0]
	_same([held.life, held.max_life, held.line[1], held.dealt, held.defense_cut], before.slice(0, 5), "chi è uscito tiene vita, tacche e danno fatto")
	_act(1, 0)
	_next_round_after_pass()
	_same(_duel._bench.seats[0].line[1], before[2], "in riserva le tacche stanno ferme")
	_swap(1)
	_same([_duel._life[1], _duel._max_life[1], _duel._lines.value(1)], before.slice(0, 3), "e rientrando le ritrova")
	_check(_name(1) == LEMURE and _duel._lines.line(1) == lemur.monster.duel_line, "con la sua linea")
	# Da capo: tutto torna com'era.
	_duel.start(_given)
	_settle()
	_check(_name(1) == LEMURE and _out_name(0) == FURETTO and _given.fighters[1] == lemur, "ricominciando, ognuno è al posto dell'inizio")


func _check_lost() -> void:
	_with_bench([_fighter(FURETTO, [_strike(_fire)])])
	_duel.give_shield(1)
	_duel._moves.set_cheer(0, 0.4)
	_duel._moves.keeps[0] = 1
	_duel._help.give_brief_soak(1, 0.5)
	_duel._help.cheaper[0] = 10.0
	_duel._under[0] = 1
	_swap(0)
	_check(_duel._fighter_shield[0] == 0 and _last("fighter_shield_changed") == [0, false], "lo scudo di chi esce non passa a chi entra")
	_check(_duel._moves.cheers[0] == 0.0 and _last("cheer_changed") == [0, 0.0], "né l'incoraggiamento")
	_check(_duel._help.soak[1] == 0.0 and _last("soak_changed") == [1, 0], "né lo scudo che assorbe")
	_check(_duel._moves.keeps[0] == 0 and _duel._help.cheaper[0] == 0.0, "né gli sconti e le pose")
	_check(_duel._under[0] == 0 and _last("fighter_dug") == [0, false], "chi era sotto terra esce, e chi entra è in piedi")
	_next_round_after_pass()
	_swap(0)
	_check(_duel._fighter_shield[0] == 0 and _duel._help.soak[1] == 0.0, "e rientrando non li ritrova")


func _effect(kind: DuelMoveEffect.Kind, tweak: Callable) -> TechniqueData:
	return _strike(_fire, func(data: DuelMoveData) -> void:
		data.damage = 0.0
		var effect: DuelMoveEffect = DuelMoveEffect.new()
		effect.kind = kind
		effect.turns = 3
		effect.count = 1
		tweak.call(effect)
		data.effects = [effect] as Array[DuelMoveEffect])


# Lo stesso duello con e senza il cambio: quanta vita ha perso il boss in due round.
func _field_loss(move: TechniqueData, with_swap: bool, monster: String = MEDUSA, share: float = 0.0) -> float:
	var maker: DuelFighter = _fighter(monster, [move])
	maker.power_multiplier = 1.7
	maker.line_share = share
	if share > 0.0:
		maker.stage = 3
	_with_bench([_fighter(FURETTO)], 2, "cacciatore", func(config: DuelConfig) -> void: config.monster_hit_by_squad = PackedFloat32Array([0.0]), [maker, _fighter(LEMURE)])
	if share <= 0.0:
		_act(0, 1)
	if with_swap:
		_swap(0)
	_next_round_after_pass()
	_next_round_after_pass()
	return _duel._boss_max_hp - _duel._boss_hp


func _check_field() -> void:
	var linger: Callable = func() -> TechniqueData: return _effect(DuelMoveEffect.Kind.LINGER, func(e: DuelMoveEffect) -> void: e.damage = 30.0)
	var trap: Callable = func() -> TechniqueData: return _effect(DuelMoveEffect.Kind.TRAP, func(e: DuelMoveEffect) -> void: e.damage = 50.0)
	var beasts: Callable = func() -> TechniqueData: return _effect(DuelMoveEffect.Kind.CREATURES, func(e: DuelMoveEffect) -> void: e.damage = 20.0)
	var back: Callable = func() -> TechniqueData: return _effect(DuelMoveEffect.Kind.RETURN, func(e: DuelMoveEffect) -> void: e.damage = 25.0)
	for one: Array in [["quello che brucia", linger], ["la trappola", trap], ["le creature", beasts], ["il colpo che torna", back]]:
		var stays: float = _field_loss(one[1].call(), false)
		_check(stays > 0.0, "%s fa danno da sola (%d)" % [one[0], stays])
		_same(_field_loss(one[1].call(), true), stays, "%s di chi è uscito fa lo stesso danno" % one[0])
	var thorns: float = _field_loss(_strike(_fire), false, LUMACA, 0.6)
	_check(thorns > 0.0, "i rovi pungono (%d)" % thorns)
	var left: float = _field_loss(_strike(_fire), true, LUMACA, 0.6)
	_check(left > 0.0, "i rovi restano sul boss anche con la lumaca in riserva (%d)" % left)
	_same(_duel._moves.things_on_boss(), 1, "e contano fra le cose che ha addosso")
	# Il merito, e il ritorno.
	_with_bench([_fighter(FURETTO)], 2, "cacciatore", Callable(), [_fighter(MEDUSA, [linger.call()]), _fighter(LEMURE)])
	_act(0, 1)
	_swap(0)
	_same(_duel._moves.placed[0].owner, -1, "fuori, la sua mossa è senza padrone")
	_next_round_after_pass()
	_same(_duel._dealt_by[0], 0.0, "e il merito non va a chi è entrato")
	_swap(0)
	_same(_duel._moves.placed[0].owner, 0, "rientrando torna sua")
	# Le protezioni date a chi esce finiscono, quelle date da lui restano.
	var guard: TechniqueData = _strike(_fire, func(data: DuelMoveData) -> void:
		data.damage = 0.0
		var effect: DuelMoveEffect = DuelMoveEffect.new()
		effect.kind = DuelMoveEffect.Kind.GUARD
		effect.amount = 0.4
		effect.turns = 2
		data.effects = [effect] as Array[DuelMoveEffect])
	for aimed: int in [0, 1]:
		_with_bench([_fighter(FURETTO)], 2, "cacciatore", Callable(), [_fighter(MEDUSA, [guard]), _fighter(LEMURE)])
		_duel.on_fighter_picked(0)
		_duel.on_action_chosen(1)
		_duel.on_support_target_chosen(aimed + 1)
		_settle()
		_check(_duel._moves.guard_share(aimed) < 1.0, "protetto il mostro %d" % aimed)
		_swap(0)
		_check((_duel._moves.guard_share(aimed) < 1.0) == (aimed == 1), "uscendo chi l'ha data, la protezione %s" % ("sul compagno resta" if aimed == 1 else "su di sé finisce"))


# La mossa che scoppia un giro dopo, con chi l'ha lanciata in riserva.
func _burst_loss(with_swap: bool) -> Array:
	# La talpa: la sua linea non cambia i colpi, quindi i due conti devono essere uguali.
	var keg: DuelFighter = _fighter(TALPA, ["fire/powder_keg"])
	keg.power_multiplier = 1.9
	keg.stage = 3
	_with_bench([_fighter(LUMACA)], 2, "cacciatore", func(config: DuelConfig) -> void: config.monster_hit_by_squad = PackedFloat32Array([0.0]), [keg, _fighter(LEMURE)])
	_act(0, 1)
	if with_swap:
		_swap(0)
	_events.erase("action_resolved")
	_next_round_after_pass()
	var seen: Array = []
	_check(_count("burst_incoming") == 1 and _count("action_resolved") == 1, "la carica scoppia")
	seen.append(_last("action_resolved")[3])
	return seen


func _check_burst() -> void:
	var stays: Array = _burst_loss(false)
	var left: Array = _burst_loss(true)
	_same(left, stays, "la mossa che scoppia dopo fa lo stesso danno anche se chi l'ha lanciata è fuori")
	_check(_name(0) == LUMACA and _out_name(0) == TALPA, "e dopo lo scoppio ognuno è al suo posto")
	_check(_duel._dealt_by[0] == 0.0 and _duel._bench.seats[0].dealt > 0.0, "col merito a chi l'ha lanciata")


func _check_boss() -> void:
	_with_bench([_fighter(FURETTO)])
	_duel._moves.taunt = DuelMoveEffect.new()
	_duel._moves.taunt_by = 0
	_duel._moves.hook(0)
	_duel._moves.expose(0, 2)
	_duel._moves.latched[0] = 0.5
	_swap(0)
	_same(_duel._moves.taunt_by, -1, "chi provocava non c'è più: il boss sceglie fra chi resta")
	_check(_duel._moves.is_hooked() and _duel._moves.hooked_by == -1, "il boss resta all'amo, ma non di chi è entrato")
	_check(_duel._moves.exposes(0), "lo scoperto lasciato da chi è uscito vale anche per chi entra")
	_check(_duel._moves.latched.is_empty() and _duel._moves.latch_cut() == 0.0, "chi era attaccato al boss si stacca")
	# Il mirino.
	_with_bench([_fighter(FURETTO)])
	_duel._boss_attack_count = 0
	_duel._dealt_by[1] = 500.0
	_duel._offer()
	_same(_last("threat_changed"), [2], "il boss punta chi gli ha fatto più danno")
	_swap(1)
	_check(_last("threat_changed") != [2], "uscito lui, punta un altro")
	# La mossa doppia vale secondo chi l'ha resa doppia, anche se è uscito.
	var values: PackedFloat32Array = PackedFloat32Array([50, 50, 50, 50, 50, 50, 50, 50, 50, 100])
	var maker: DuelFighter = _fighter(LEMURE, ["lightning/overclock"])
	maker.values = values
	var flat: DuelFighter = _fighter(FURETTO, [_strike(_fire)])
	flat.values = PackedFloat32Array([50, 50, 50, 50, 50, 50, 50, 50, 50, 50])
	_with_bench([flat], 2, "cacciatore", Callable(), [maker, flat])
	_act(0, 1)
	var worth: float = _duel._moves.repeat_share
	_check(worth > _duel.config.second_time_share, "la seconda volta vale di più con tanta Affinità (%.2f)" % worth)
	_swap(0)
	_events.erase("action_resolved")
	_duel._add_focus(100.0)
	_act(0, 1)
	var hits: Array = _events["action_resolved"]
	_check(hits.size() == 2 and absf(float(hits[1][3]) / hits[0][3] - worth) < 0.02, "e vale lo stesso se chi l'ha resa doppia è uscito")


func _check_prepared() -> void:
	var opening: DuelOpeningData = load("res://data/duel_openings/logorato.tres")
	var prepares: TechniqueData = _strike(_fire, func(data: DuelMoveData) -> void:
		data.role = DuelMoveData.Role.PREPARE
		data.opening = opening)
	var closes: TechniqueData = _strike(_fire, func(data: DuelMoveData) -> void:
		data.role = DuelMoveData.Role.CLOSE
		data.opening = opening)
	for tamer: String in ["cacciatore", "stratega"]:
		_with_bench([_fighter(FURETTO, [closes])], 2, tamer, Callable(), [_fighter(TALPA, [prepares, closes]), _fighter(LEMURE, [prepares])])
		_act(0, 1)
		var data: DuelMoveData = closes.duel
		_check(not _duel._moves.is_opened(0, data) and _duel._moves.is_opened(1, data), "chi prepara non chiude da solo")
		_swap(0)
		_check(_duel._moves.is_opened(0, data) and _duel._moves.is_opened(1, data), "%s: chi entra al suo posto può chiudere" % tamer)
		_same((_last("preparations_changed")[0] as Array).size(), 3, "la preparazione di chi è uscito si vede ancora")
		_act(0, 1)
		_check(_count("move_closed") == 1, "%s: e chiude davvero" % tamer)
		_next_round_after_pass()
		_check(not _duel._moves.is_opened(1, data), "finito il round non vale più")
	_with_bench([_fighter(FURETTO, [closes])], 3, "stratega", Callable(), [_fighter(TALPA, [prepares]), _fighter(LEMURE, [prepares]), _fighter(MEDUSA, [prepares])])
	_act(0, 1)
	_swap(0)
	_same(_duel._class.preparations(1), 1, "lo Stratega conta anche chi ha preparato ed è uscito")


# Il boss colpisce i mostri più forte se dalla riserva può entrare qualcuno: quanti sono
# all'inizio, e chi è a terra non conta. Coi numeri veri, non con quelli della prova.
func _check_strength() -> void:
	var config: DuelConfig = load("res://data/config/duel.tres")
	for squad: int in [2, 3, 4]:
		var alone: float = config.monster_hit(squad)
		_check(config.monster_hit(squad, 2) > config.monster_hit(squad, 1) and config.monster_hit(squad, 1) > alone and config.monster_hit(squad, 2) < alone * 1.7, "%d in campo: con la riserva i colpi sono un po' più forti (%.2f, %.2f, %.2f)" % [squad, alone, config.monster_hit(squad, 1), config.monster_hit(squad, 2)])
	var down: DuelFighter = _fighter(TALPA, [_strike(_fire)])
	down.life = 0.0
	_with_bench([_fighter(FURETTO, [_strike(_fire)]), down], 2)
	_same(_duel._bench.at_start, 1, "chi è a terra in riserva non conta")
	_swap(0)
	_same(_duel._bench.at_start, 1, "e durante il duello non cambia")
	_with_bench([], 2)
	_same(_duel._bench.at_start, 0, "senza riserva niente in più")


func _check_classes() -> void:
	_with_bench([_fighter(FURETTO, [_strike(_fire)])], 3, "specialista")
	var bonus: float = _class("specialista").duel_return_bonus
	_same(_duel._class.return_bonus(0), 0.0, "Specialista: al primo round nessuno rientra")
	_swap(0)
	_same(_last("returning_changed")[0], PackedFloat32Array([bonus, 0.0, 0.0]), "Specialista: chi entra rientra")
	var damage: int = _card(0)
	_act(0, 1)
	_same(_last("action_resolved")[3], damage, "Specialista: e fa quello che dice la carta")
	_same(_duel._class.return_bonus(1), 0.0, "Specialista: il premio è uno per round")
	# Se il premio è già andato, chi entra non ne ha un altro.
	_with_bench([_fighter(FURETTO, [_strike(_fire)])], 3, "specialista")
	_act(0, 0)
	_act(1, 0)
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_rows().size() - 1)
	_settle()
	_next_round()
	_same(_duel._class.return_bonus(2), bonus, "Specialista: chi è rimasto fermo rientra")
	_act(2, 0)
	_swap(0)
	_same(_duel._class.return_bonus(0), 0.0, "Specialista: se il premio è già andato, chi entra non lo prende")
	# Entra e resta fermo: rientra il round dopo (il boss qui non fa male: a terra non rientrerebbe).
	_with_bench([_fighter(FURETTO, [_strike(_fire)])], 3, "specialista", func(config: DuelConfig) -> void: config.monster_hit_by_squad = PackedFloat32Array([0.0]))
	_act(1, 0)
	_act(2, 0)
	_swap(0)
	_next_round()
	_same(_duel._class.return_bonus(0), bonus, "Specialista: chi entra per ultimo rientra il round dopo")
	for tamer: String in ["cacciatore", "stratega"]:
		_with_bench([_fighter(FURETTO)], 2, tamer)
		_swap(0)
		_same(_duel._class.return_bonus(0), 0.0, "%s: nessun premio a chi entra" % tamer)


func _check_guard() -> void:
	_with_bench([_fighter(FURETTO)], 2, "cacciatore")
	_act(0, 0)
	_act(1, 0)
	_swap(0)
	_check(_duel.help_factor(0) == 1.0 and _duel.help_factor(1) < 1.0, "chi entra e non agisce difende a forza piena, chi ha agito no")


func _check_defeat() -> void:
	_with_bench([_fighter(FURETTO)], 2, "cacciatore")
	_duel.hurt_fighter(0, 1000)
	_check(not _duel.is_over(), "uno a terra: si va avanti")
	_duel.hurt_fighter(1, 1000)
	_check(_duel.is_over(), "tutti quelli in campo a terra: è persa, anche con la riserva sana")


func _check_gate() -> void:
	var gate: DuelGate = DuelGate.new()
	var squad: Array[MonsterData] = []
	for title: String in [TALPA, LEMURE, MEDUSA, FURETTO, COLIBRI]:
		squad.append(load("res://data/monsters/%s.tres" % title))
	gate.on_squad_chosen(squad)
	gate.on_monster_stages_changed(PackedInt32Array([0, 1, 2, 2, 0]))
	gate.on_monster_vitals_changed(3, 200.0, 0.1, 0.2, [] as Array[TypeData])
	gate.on_monster_life_changed(3, 90.0, 200.0)
	gate.on_monster_vitals_changed(4, 150.0, 0.1, 0.2, [] as Array[TypeData])
	gate.on_monster_knocked_out(4)
	gate.on_field_changed(PackedInt32Array([2, 0, 1]), PackedInt32Array([3, 4]))
	var setup: DuelSetup = gate.snapshot()
	_same(setup.fighters.map(func(f: DuelFighter) -> MonsterData: return f.monster), [squad[2], squad[0], squad[1]], "dalla partita entra chi è in campo, in ordine di posto")
	_same(setup.reserve.map(func(f: DuelFighter) -> MonsterData: return f.monster), [squad[3], squad[4]], "e chi è in riserva resta fuori, ma c'è")
	_check(setup.reserve[0].life == 90.0 and setup.reserve[0].max_life == 200.0 and setup.reserve[0].stage == 3 and setup.reserve[1].life == 0.0, "con la vita e lo stadio che aveva")
	gate.on_away_changed(3)
	setup = gate.snapshot()
	_check(setup.fighters.size() == 4 and setup.reserve.size() == 1, "chi era via per un passaggio non c'è due volte")
	gate.free()


# Duelli veri a caso, coi mostri del duello di prova: nessuno si perde e nessuno si sdoppia.
func _check_random() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	var stats: MonsterStatsConfig = load("res://data/config/monster_stats_wide.tres")
	var base: DuelSetup = load("res://data/duel/prova_classi.tres")
	var swaps: int = 0
	var wrong: int = 0
	var ended: int = 0
	for game: int in 45:
		var field: int = 2 + game % 3
		var setup: DuelSetup = base.duplicate() as DuelSetup
		var all: Array[DuelFighter] = base.fighters.duplicate()
		for title: String in ["talpa_geode", "colibri_vortice", "lumaca_felce", "tasso_occhi"]:
			var more: DuelFighter = _fighter(title, ["signatures/bear_trap", "fire/powder_keg", "nature/leech_seed" if ResourceLoader.exists("res://data/moves/nature/leech_seed.tres") else "fire/flare", "lightning/overclock"])
			more.stage = 3
			more.max_life = 0.0
			all.append(more)
		all.shuffle()
		setup.fighters = all.slice(0, field)
		setup.reserve = all.slice(field, field + 2)
		setup.level = 14
		setup.tamer_class = _class(CLASSES[game % 3])
		setup = setup.grown(stats)
		_new_duel([_fighter(TALPA)])
		_duel.boss = load("res://data/bosses/rampasso.tres")
		_events.clear()
		_duel.start(setup)
		var everyone: Array = setup.fighters + setup.reserve
		for k: int in 20000:
			if _duel.is_over():
				ended += 1
				break
			match _duel._state:
				State.CHOOSING:
					if _duel._orders.can_order() and _row(Kind.SWAP).usable and dice.randf() < 0.5:
						_swap(dice.randi_range(0, field - 1), _duel._bench.ready()[dice.randi_range(0, _duel._bench.ready().size() - 1)])
						swaps += 1
					else:
						var can: PackedByteArray = _last("choices_offered")[6]
						var pick: int = dice.randi_range(0, can.size() - 1)
						_duel.on_action_chosen(pick if can[pick] == 1 else 0)
				State.TARGETING:
					var usable: PackedByteArray = _last("support_targets_offered")[3]
					_duel.on_support_target_chosen(usable.find(1))
				State.ORDERING:
					_duel.on_action_chosen(_rows().size() - 1)
				State.INTERVENING:
					_duel.on_action_chosen(dice.randi_range(0, 4))
			_duel.advance(STEP)
			if _is_mixed(everyone, field):
				wrong += 1
				break
	_check(swaps > 60, "%d cambi in 45 duelli a caso" % swaps)
	_same(wrong, 0, "nessun mostro perso o doppio")
	_check(ended == 45, "tutti i duelli finiscono (%d)" % ended)


# Vero se fra campo e riserva manca qualcuno, o la vita di un posto non è la sua.
func _is_mixed(everyone: Array, field: int) -> bool:
	var now: Array = _duel._setup.fighters.duplicate()
	for seat: DuelBench.Seat in _duel._bench.seats:
		now.append(seat.fighter)
	if now.size() != everyone.size() or _duel._setup.fighters.size() != field:
		return true
	for one: DuelFighter in everyone:
		if now.count(one) != 1:
			return true
	for i: int in field:
		if _duel._lines.line(i) != DuelLines.entry(_duel._setup.fighters[i], true)[0] or _duel._life[i] > _duel._max_life[i] + 0.01:
			return true
	return false

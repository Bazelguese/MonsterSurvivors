extends "res://scripts/ui/duel_interventions_test.gd"
## Prova delle regole dei boss (docs/PIANO_BOSS_SORTEGGIO.md, passo S3):
## scenes/tests/test_duel_boss_rules.tscn. Usa gli attrezzi della prova degli interventi.
## Opzioni dopo "--": --quit-at-end, --only=<inizio del nome di un gruppo>.

const E = DuelBossRule.Event


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Regole", _check_rules)
	_group("Senza", _check_none)
	_group("Carica", _check_charge)
	_group("Promesse", _check_promises)
	_group("Piantato", _check_stuck)
	_group("Enigma", _check_riddle)
	_group("Forme", _check_shapes)
	_group("Imita", _check_mimic)
	_group("Copie", _check_echo_promises)
	_group("Rancore", _check_grudge)
	print("Regole dei boss: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _rule_of(boss: String) -> BossRuleData:
	if boss == "padrone":
		# Tolta dal Padrone (Davide, 2026-12-28): il codice si prova finché "Il buio" non ne prende il posto.
		return load("res://data/bosses/rules/padrone.tres")
	return (load("res://data/bosses/%s.tres" % boss) as BossData).rule


# Un duello di prova con la regola di quel boss.
func _duel_with(boss: String, fighters: Array, hits: int = 1, tweak: Callable = Callable()) -> void:
	_new_duel(fighters, hits, func(config: DuelConfig, data: BossData) -> void:
		data.rule = _rule_of(boss)
		if tweak.is_valid():
			tweak.call(config, data), [load("res://data/types/corruption.tres")] as Array[TypeData])


func _trio() -> Array:
	return [_fighter(TALPA, ["fire/flare", "earth/upheaval"]), _fighter(LEMURE, ["lightning/overclock"]), _fighter(TARTARUGA, ["water/bubble_guard"])]


func _events_of(event: int) -> int:
	return _all("boss_rule_worked").filter(func(args: Array) -> bool: return args[0] == event).size()


func _check_rules() -> void:
	_check(_rule_of("rampasso") == null, "Rampasso non ne ha")
	_check((load("res://data/bosses/padrone.tres") as BossData).rule == null, "il Padrone non imita più")
	var kinds: Dictionary[int, bool] = {}
	for boss: String in ["lombrico", "squalo", "sfinge", "padrone"]:
		var rule: BossRuleData = _rule_of(boss)
		_check(rule != null and rule.count > 0 and not rule.display_name.is_empty() and not rule.text.is_empty(), "%s: %s" % [boss, rule.display_name if rule != null else "manca"])
		kinds[rule.kind] = true
	_same(kinds.size(), 4, "una diversa a testa")


func _check_none() -> void:
	_new_duel(_trio(), 1)
	for k: int in 4:
		_finish_turn_all()
	_same(_all("boss_rule_worked").size() + _all("fighter_swept").size(), 0, "senza regola non succede niente")
	_check(_all("boss_rule_changed").all(func(args: Array) -> bool: return (args[0] as PackedStringArray).is_empty()), "e non si legge niente")


func _check_charge() -> void:
	_duel_with("lombrico", _trio())
	_same(_duel._rule.charge, 1, "giro 1: una carica")
	_check((_last("boss_rule_changed")[0] as PackedStringArray)[0] == "Carica 1 su 3", "e si legge")
	_finish_turn_all()
	_same(_duel._rule.charge, 2, "giro 2: due")
	_same(_all("fighter_swept").size(), 0, "finché non è piena i colpi vanno a uno solo")
	_finish_turn_all()
	_same([_duel._rule.charge, _events_of(E.FULL)], [3, 1], "giro 3: è carico, e lo dice nel turno del giocatore")
	_to_attack()
	_aim(2)
	_check(_duel._rule.sweeping, "il primo attacco prende tutti")
	var before: Array = [_life(0), _life(1), _life(2)]
	var tamer: int = _duel._tamer_hp
	_duel.on_action_chosen(0)
	_finish()
	var lost: Array = [before[0] - _life(0), before[1] - _life(1), before[2] - _life(2)]
	_check(lost[1] > 0 and lost[0] > 0 and lost[2] > 0, "%s di vita persa: il bersaglio e gli altri" % str(lost))
	_check(absf(lost[0] - lost[1] * _rule_of("lombrico").amount) <= 1.0, "chi non è il bersaglio ne prende la sua parte (%.0f%%)" % (_rule_of("lombrico").amount * 100.0))
	_same(_duel._tamer_hp, tamer, "il domatore non c'entra, se non è il bersaglio")
	_same(_duel._rule.charge, 0, "poi è scarico")
	_to_attack()
	_check(not _duel._rule.sweeping, "il secondo attacco del turno è normale")
	_finish_turn_all()
	_same(_duel._rule.charge, 1, "e ricomincia da capo")
	# A terra si scarica.
	_finish_turn_all()
	_same(_duel._rule.charge, 2, "di nuovo due")
	while not _duel._down:
		_duel._add_stagger()
	_same(_duel._rule.charge, 0, "a terra si scarica")
	# Scudo, attacco perso, chi è a terra o sottoterra.
	_duel_with("lombrico", _trio())
	_duel._rule.charge = 3
	_duel._fighter_shield[0] = 1
	_duel._life[2] = 0.0
	_duel._fighter_down[2] = 1
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(0), _all("fighter_swept")], [1000, [[0, 0]]], "lo scudo ferma la sua parte, e chi è a terra non prende niente")
	_duel_with("lombrico", _trio())
	_duel._rule.charge = 3
	_to_attack()
	_aim(0)
	_duel.on_action_chosen(0)
	_finish()
	_check(_all("fighter_swept").size() == 3 and _duel._tamer_hp < 100, "se è puntato il domatore, i mostri ne prendono una parte tutti e tre")
	_duel_with("lombrico", _trio())
	_duel._rule.charge = 3
	_duel._life.fill(3.0)
	_to_attack()
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel.is_over() and _all("duel_ended").size() == 1 and _all("duel_ended")[0][0] == false, "se stende tutti il duello finisce, una volta sola")


# La carta dice quanto prenderanno tutti, anche quando colpisce tutta la squadra.
func _check_promises() -> void:
	var wrong: int = 0
	var tried: int = 0
	for move: TechniqueData in _helping_moves():
		var path: String = move.resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres")
		for target: int in [0, 1, 2]:
			_duel_with("lombrico", [_fighter(TALPA, [path], 3), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], 2)
			_duel._rule.charge = 3
			_to_attack()
			_aim(target)
			for i: int in 3:
				_duel._life[i] = 400.0
			_duel._tamer_hp = 70
			_duel._help._lives_at_start[target] = 70.0 if target == 0 else 400.0
			_duel._help.soak[3] = 7.0
			_duel._fighter_shield[1] = 1 if target == 1 else 0
			var said: DuelInterventions.Outcome = _duel._help.predict(_duel._help.plan_of(0, 1))
			var before: PackedFloat32Array = _duel._all_life()
			_duel._helper = 0
			_duel.on_action_chosen(1)
			_finish()
			var after: PackedFloat32Array = _duel._all_life()
			tried += 1
			for who: int in 4:
				var promised: int = (said.heals.get(who, 0) as int) - (said.losses.get(who, 0) as int)
				if absi(roundi(after[who] - before[who]) - promised) > 1:
					wrong += 1
					print("     %s (bersaglio %d): %d invece di %d su %d" % [move.display_name, target, roundi(after[who] - before[who]), promised, who])
	_same(wrong, 0, "%d casi: la carta promette quello che succede a tutti; sbagliati" % tried)


func _check_stuck() -> void:
	_duel_with("squalo", _trio())
	_duel._boss_hp = 40000
	# Qui si incassa e basta: se cade il domatore il duello finisce, se cade un mostro il boss fa un attacco in meno.
	_duel._tamer_hp = 9000
	for i: int in 3:
		_duel._life[i] = 9000.0
	_finish_turn_all()
	_to_attack()
	_check(_duel.is_special(), "l'attacco speciale")
	_duel.on_action_chosen(0)
	_finish()
	_same([_events_of(E.STUCK), _duel._rule.stuck_round], [1, 3], "dopo, resta piantato per il giro dopo")
	_finish_turn_all()
	_check("PIANTATO" in (_last("boss_rule_changed")[0] as PackedStringArray)[0], "e si legge")
	var from: int = _all("boss_attack_started").size()
	_finish_turn_all()
	_same(_all("boss_attack_started").size() - from, 2, "il giro dopo ne fa uno in meno (2 invece di 3)")
	_same([_events_of(E.FREED), _duel._rule.stuck_round], [1, 0], "poi si libera")
	from = _all("boss_attack_started").size()
	_finish_turn_all()
	_same(_all("boss_attack_started").size() - from, 3, "e torna a farne tre")
	# Mai meno di uno.
	_duel_with("squalo", _trio(), 1, func(config: DuelConfig, _boss: BossData) -> void: config.attacks_per_turn = 1)
	_duel._rule.stuck_round = 1
	_finish_turn_all()
	_same(_all("boss_attack_started").size(), 1, "ma mai meno di uno")


# L'elemento chiesto, qui sempre quello che serve alla prova.
func _ask(element: TypeData) -> void:
	_duel._rule.riddle = element
	_duel._offer()


func _check_riddle() -> void:
	var fire: TypeData = load("res://data/types/fire.tres")
	var earth: TypeData = load("res://data/types/earth.tres")
	_duel_with("sfinge", _trio())
	_check(_duel._rule.riddle != null and _events_of(E.ASKED) == 1, "chiede un elemento a inizio giro")
	var seen: Dictionary[TypeData, bool] = {}
	var again: int = 0
	var before: TypeData = _duel._rule.riddle
	for k: int in 40:
		_duel._rule.begin_turn()
		seen[_duel._rule.riddle] = true
		again += 1 if _duel._rule.riddle == before else 0
		before = _duel._rule.riddle
	_same([seen.size(), again], [4, 0], "sempre uno della squadra (quattro in tutto), mai due volte di fila lo stesso")
	_ask(fire)
	_check((_last("choice_boosts_offered")[0] as PackedStringArray)[1] == "enigma +1", "la carta giusta lo dice")
	_check((_last("choice_boosts_offered")[0] as PackedStringArray)[2] == "", "l'altra no")
	var stagger: int = _duel._stagger
	_duel.on_action_chosen(1)
	_finish()
	_same([_duel._stagger - stagger, _events_of(E.SOLVED)], [1, 1], "la mossa giusta: un colpo di Squilibrio in più")
	_check(_duel._rule.riddle == null, "risponde solo la prima")
	_duel_with("sfinge", _trio())
	_ask(fire)
	stagger = _duel._stagger
	_duel.on_action_chosen(2)
	_finish()
	_same([_duel._stagger - stagger, _events_of(E.FAILED), _duel._rule.riddle], [0, 1, null], "quella sbagliata: enigma perso")
	_duel_with("sfinge", _trio())
	_ask(earth)
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel._rule.riddle == earth, "l'attacco base non risponde")
	_finish_turn_all()
	_check(_duel._rule.riddle != null and _events_of(E.FAILED) == 0, "senza rispondere non si perde niente: il giro dopo ne chiede un altro")
	# Chi può risponde sempre: mai un elemento che non si può usare adesso.
	_duel_with("sfinge", _trio())
	_duel._fighter_down[1] = 1
	_duel._fighter_down[2] = 1
	var wrong: int = 0
	for k: int in 40:
		_duel._rule.begin_turn()
		wrong += 0 if _duel._rule.riddle in [fire, earth] else 1
	_same(wrong, 0, "mai l'elemento di chi è a terra")
	# Il costo è quello di chi la farebbe: qui solo il primo mostro ha le mosse gratis.
	_duel_with("sfinge", _trio())
	_duel._focus = 0.0
	_duel._help.cheaper[0] = 1000.0
	wrong = 0
	for actor: int in 3:
		_duel._actor = actor
		_duel._rule.begin_turn()
		wrong += 0 if _duel._rule.riddle in [fire, earth] and _duel._actor == actor else 1
	_same(wrong, 0, "e mai una mossa che non si può pagare")
	while not _duel._down:
		_duel._add_stagger()
	_check(_duel._rule.riddle == null, "a terra non chiede niente")


# --- Il Padrone ---

const SH = BossRuleData.Shape
const STAGE: DuelStageConfig = preload("res://data/config/duel_stage.tres")


# Tutte le mosse del gioco, come le ha in mano un mostro.
func _every_move() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		if folder == "test":
			continue
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			if file.ends_with(".tres"):
				var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
				if move != null and move.duel != null:
					out.append(move)
	return out


func _check_shapes() -> void:
	var rule: BossRuleData = _rule_of("padrone")
	_same(rule.echoes.size(), SH.size(), "un attacco per ogni forma")
	_check(rule.echoes.all(func(one: BossAttackData) -> bool: return absf(one.damage_per_hit * one.hit_delays.size() - 14.5) <= 0.6), "tutti da 14-15 danni")
	_new_duel(_trio(), 1, func(_config: DuelConfig, data: BossData) -> void: data.rule = rule)
	var counts: Dictionary[int, PackedStringArray] = {}
	var wrong: PackedStringArray = []
	var silent: PackedStringArray = []
	for move: TechniqueData in _every_move():
		var fighter: DuelFighter = _fighter(TALPA, [])
		fighter.moves = [move] as Array[TechniqueData]
		var copy: BossAttackData = _duel._rule.echo_of(fighter, 1)
		if (copy != null) != move.duel.attacks():
			wrong.append(move.display_name + " (copiata o no)")
		if copy == null:
			silent.append(move.display_name)
			continue
		var shape: int = copy.get_meta(&"shape")
		if not counts.has(shape):
			counts[shape] = PackedStringArray()
		counts[shape].append(move.display_name)
		# Vicino o lontano come si vede nella scena.
		var near: bool = STAGE.act_of(move) in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]
		if near != (shape < SH.FAR_ONE):
			wrong.append(move.display_name + " (vicino o lontano)")
		if copy.type != move.type or copy.physical != move.is_physical() or (shape >= SH.FAR_ONE and copy.hit_sheet == null) or (shape < SH.FAR_ONE and copy.hit_sheet != null):
			wrong.append(move.display_name + " (elemento, disegno)")
		if copy.takes_all != (shape == SH.FAR_ALL):
			wrong.append(move.display_name + " (su tutti)")
	for shape: int in SH.size():
		print("     %s: %s" % [rule.echoes[shape].display_name, ", ".join(counts.get(shape, PackedStringArray()))])
		_check(counts.has(shape), "%s: %d mosse" % [rule.echoes[shape].display_name, (counts.get(shape, PackedStringArray()) as PackedStringArray).size()])
	print("     non si copiano: ", ", ".join(silent))
	_same(wrong, PackedStringArray(), "ogni mossa dà il suo attacco")


func _note() -> String:
	return (_last("boss_rule_changed")[0] as PackedStringArray)[0]


func _echo(choice: int) -> String:
	return (_last("choice_echoes_offered")[0] as PackedStringArray)[choice]


# Il mostro who fa la voce choice, e la sua azione finisce.
func _acts(who: int, choice: int) -> void:
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	if _duel._state == State.TARGETING:
		_duel.on_support_target_chosen(0)
	var guard: int = 0
	while not _duel._state in [State.CHOOSING, State.ORDERING, State.INTERVENING] and not _duel.is_over() and guard < 3000:
		_tick()
		guard += 1


func _check_mimic() -> void:
	var fire: TypeData = load("res://data/types/fire.tres")
	var water: TypeData = load("res://data/types/water.tres")
	var team: Callable = func() -> Array: return [_fighter(TALPA, ["fire/flare", "fire/hot_breath"]), _fighter(MEDUSA, ["water/water_jet", "water/bubble_guard"]), _fighter(TARTARUGA, ["body/flurry"])]
	_duel_with("padrone", team.call())
	_duel._focus = 100.0
	_duel._offer()
	_same(_note(), "TI IMITA", "a inizio giro dice la regola")
	_same(_echo(1), "se è l'ultima ti torna: Fuoco, manata", "la carta dice cosa torna: da vicino")
	_same(_echo(2), "se è l'ultima ti torna: Fuoco, da lontano, su tutti", "una zona")
	_check(_echo(0).contains("manata"), "anche per il colpo base")
	_acts(0, 2)
	_same(_note(), "TI IMITA: Fuoco, da lontano, su tutti", "dopo la mossa il foglietto la dice")
	_same(_last("threat_changed")[0], DuelSystem.THREAT_ALL, "e nel mirino ci sono tutti")
	_acts(1, 1)
	_check(_note().contains("Acqua, tre colpi da lontano"), "vale l'ultima: %s" % _note())
	_to_attack()
	_same([_duel._attack.type, _duel._attack.display_name, _duel._impacts.size()], [water, "Imita Water Jet", 3], "il primo attacco la copia")
	_same([_events_of(E.MIMICS), _last("boss_rule_eyed")], [1, [1]], "e prima guarda chi l'ha fatta")
	_same(_duel._attack.damage_per_hit * 3, 15.0, "col danno di un suo attacco")
	_duel.on_action_chosen(0)
	_finish()
	_to_attack()
	_same([_duel._attack.display_name, _note()], ["Prova", "TI IMITA"], "il secondo è suo, e il foglietto non promette più niente")
	_finish_turn_all()
	_same([_note(), _duel._rule.last_actor], ["TI IMITA", -1], "il giro dopo ricomincia da capo")
	# Quello che non colpisce non si copia.
	_duel_with("padrone", team.call())
	_duel._focus = 100.0
	_acts(0, 1)
	_duel.on_fighter_picked(1)
	_same(_echo(2), "", "uno scudo non torna indietro, e la carta non dice niente")
	_acts(1, 2)
	_check(_note().contains("Fuoco, manata"), "resta quella che ha colpito prima")
	_to_attack()
	_same(_duel._attack.type, fire, "ed è quella che copia")
	_duel_with("padrone", team.call())
	_to_attack()
	_same([_duel._attack.display_name, _events_of(E.MIMICS)], ["Prova", 0], "se nessuna ha colpito fa un attacco suo")
	# L'attacco speciale passa davanti.
	_duel_with("padrone", team.call())
	_duel._focus = 100.0
	_duel._special_round = _duel._round
	_duel._special_warned = true
	_acts(0, 1)
	_to_attack()
	_check(_duel.is_special() and _events_of(E.MIMICS) == 0, "prima lo speciale")
	_duel.on_action_chosen(0)
	_finish()
	_to_attack()
	_same(_duel._attack.display_name, "Imita Flare", "poi la copia")
	# A terra non copia.
	_duel_with("padrone", team.call())
	while not _duel._down:
		_duel._add_stagger()
	_duel._offer()
	_same(_echo(1), "", "a terra le carte non dicono niente")
	# Con la regola spenta è un boss come gli altri.
	_duel_with("padrone", team.call(), 1, func(config: DuelConfig, _boss: BossData) -> void: config.boss_rules = false)
	_duel._focus = 100.0
	_acts(0, 1)
	_to_attack()
	_same([_duel._attack.display_name, _echo(1)], ["Prova", ""], "con le regole spente non copia")


# Ogni copia: la carta di chi interviene promette quello che succede, anche se prende tutti.
func _check_echo_promises() -> void:
	var wrong: int = 0
	var tried: int = 0
	var seen: Dictionary[int, bool] = {}
	for copied: String in ["fire/flare", "fire/hot_breath", "water/water_jet", "body/flurry", "body/rend", "earth/boulder_toss", "nature/thorn_volley", "earth/tremor"]:
		for helper: String in ["fire/flare", "earth/tremor", "water/water_jet"]:
			for target: int in [0, 1, 2]:
				_duel_with("padrone", [_fighter(TALPA, [copied, helper], 3), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
				_duel._focus = 100.0
				_acts(0, 1)
				_to_attack()
				seen[_duel._attack.get_meta(&"shape")] = true
				if _duel._blows.spread == DuelBlows.Spread.ONE:
					_aim(target)
				for i: int in 3:
					_duel._life[i] = 400.0
				_duel._tamer_hp = 70
				var plan: DuelInterventions.Plan = _duel._help.plan_of(0, 2)
				var said: DuelInterventions.Outcome = _duel._help.predict(plan)
				var before: PackedFloat32Array = _duel._all_life()
				_duel._helper = 0
				_duel.on_action_chosen(2)
				_finish()
				var after: PackedFloat32Array = _duel._all_life()
				tried += 1
				for who: int in 4:
					var promised: int = (said.heals.get(who, 0) as int) - (said.losses.get(who, 0) as int)
					if absi(roundi(after[who] - before[who]) - promised) > 1:
						wrong += 1
						print("     copia %s, aiuta %s (bersaglio %d): %d invece di %d su %d" % [copied, helper, target, roundi(after[who] - before[who]), promised, who])
	_same([wrong, seen.size()], [0, 6], "%d copie di tutte le forme: la carta promette quello che succede" % tried)


# Un duello col Padrone già sotto metà vita, coi suoi attacchi veri.
func _torn(tweak: Callable = Callable()) -> void:
	var real: BossData = load("res://data/bosses/padrone.tres")
	_duel_with("padrone", [_fighter(TALPA, ["fire/flare", "fire/hot_breath"]), _fighter(MEDUSA, ["water/water_jet", "water/bubble_guard"]), _fighter(TARTARUGA, ["body/flurry"])], 1, func(config: DuelConfig, data: BossData) -> void:
		data.attacks = real.attacks
		data.body = real.body
		data.special = null
		if tweak.is_valid():
			tweak.call(config, data))
	_duel._boss_hp = 40000
	_duel._tamer_hp = 9000
	_duel._focus = 100.0
	for i: int in 3:
		_duel._life[i] = 9000.0


func _check_grudge() -> void:
	_torn()
	_duel._offer()
	_same(_echo(1), "se è l'ultimo, colpisce lui", "sotto metà vita la carta cambia subito")
	_duel.on_fighter_picked(1)
	_same(_echo(2), "se è l'ultimo, colpisce lui", "anche quella di uno scudo")
	_acts(0, 1)
	_check(_note().begins_with("RANCORE: contro"), "il foglietto dice contro chi: %s" % _note())
	_same(_last("threat_changed")[0], 1, "e l'occhio nel mirino è su di lui")
	_acts(2, 1)
	_acts(1, 2)
	_same([_duel._rule.last_actor, _last("threat_changed")[0]], [1, 2], "conta l'ultimo, anche se ha solo messo uno scudo")
	_to_attack()
	_same([_duel._target, _events_of(E.RESENTS), _events_of(E.MIMICS)], [1, 1, 0], "il primo attacco è contro di lui, e non copia")
	_same(_all("boss_enraged").size(), 1, "dopo essersi strappato la faccia")
	# Il primo attacco del turno è sempre su uno solo; gli altri girano tutti lo stesso.
	_torn()
	var firsts: Dictionary[String, int] = {}
	var others: Dictionary[String, int] = {}
	var wrong: int = 0
	for turn: int in 8:
		_duel._focus = 100.0
		_acts(turn % 3, 0)
		var index: int = 0
		var from: int = _duel._round
		while _duel._round == from and not _duel.is_over():
			if _duel._state != State.INTERVENING:
				_to_attack()
			if _duel._round != from:
				break
			var title: String = _duel._attack.display_name
			if index == 0:
				firsts[title] = (firsts.get(title, 0) as int) + 1
				wrong += int(_duel._blows.spread != DuelBlows.Spread.ONE or _duel._target != turn % 3)
			else:
				others[title] = (others.get(title, 0) as int) + 1
			index += 1
			_duel.on_action_chosen(0)
			_finish()
			while _duel._state != State.INTERVENING and _duel._round == from and not _duel.is_over():
				_tick()
	_same(wrong, 0, "8 turni: il primo attacco va sempre sull'ultimo, da solo; sbagliati")
	_check(not firsts.has("Artigliata") and (others.get("Artigliata", 0) as int) >= 5, "l'artigliata su tutti slitta, ma non sparisce: primi %s, altri %s" % [firsts, others])
	# Se chi ha agito non si può colpire, sceglie come sempre.
	_torn()
	_acts(1, 1)
	_duel._life[1] = 0.0
	_duel._fighter_down[1] = 1
	_to_attack()
	_check(_duel._target != 1 and _events_of(E.RESENTS) == 0, "se è a terra sceglie come sempre")
	_torn()
	_acts(1, 1)
	_duel._rule.fighter_left(1)
	_same([_duel._rule.last_actor, _note()], [-1, "RANCORE"], "se è tornato in riserva non vale più")
	# Un'esca vale di più.
	_torn()
	_acts(1, 1)
	_duel._moves.taunt_by = 2
	_duel._moves.taunt = null
	_to_attack()
	_same([_duel._target, _events_of(E.RESENTS)], [2, 0], "chi lo provoca vale di più del rancore")
	# La collera spezzata toglie un attacco, non il rancore.
	_torn()
	_duel._setup.boss_stays_calm = true
	_acts(2, 1)
	_to_attack()
	_same(_duel._target, 2, "con la vena della collera il rancore resta")

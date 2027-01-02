extends "res://scripts/ui/duel_interventions_test.gd"
## Prova delle regole dei boss (docs/PIANO_BOSS_SORTEGGIO.md, passo S3):
## scenes/tests/test_duel_boss_rules.tscn. Usa gli attrezzi della prova degli interventi.
## Opzioni dopo "--": --quit-at-end, --only=<inizio del nome di un gruppo>,
## --part=1/3 (con "Promesse" e "Al sicuro", solo una parte delle mosse).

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
	_group("Buio", _check_dark)
	_group("Mai", _check_never_dark)
	_group("Coperti", _check_covers)
	_group("Al sicuro", _check_dark_promises)
	print("Regole dei boss: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _rule_of(boss: String) -> BossRuleData:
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
	for move: TechniqueData in _part_of(_helping_moves()):
		var path: String = move.resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres")
		for target: int in [0, 1, 2]:
			_duel_with("lombrico", [_fighter(TALPA, [path], 3), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], 2)
			_duel._rule.charge = 3
			_duel._lines.gain(0, 1)  # Coil Shot vuole un anello.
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


# --- Il Padrone: il buio ---

const R = DuelInterventions.Row
const HID = DuelBlows.Spread.HIDDEN


func _pack() -> Array:
	return [_fighter(TALPA, ["fire/flare", "fire/hot_breath"]), _fighter(MEDUSA, ["water/water_jet", "water/bubble_guard"]), _fighter(TARTARUGA, ["body/flurry"])]


# Al giro numero round, fermo alla scelta di chi interviene.
func _dark_duel(round: int = 2, tweak: Callable = Callable()) -> void:
	_duel_with("padrone", _pack(), 1, tweak)
	_duel._round = round
	_duel._focus = 100.0
	for i: int in 3:
		_duel._life[i] = 400.0
	_duel._emit_threat()


func _note() -> String:
	return (_last("boss_rule_changed")[0] as PackedStringArray)[0]


# Il boss punta who invece di chi aveva scelto.
func _hunt(who: int) -> void:
	_duel._rule.prey = who
	_duel._target = who - 1
	_duel._blows.drawn.fill(who)
	_duel._help.aimed = who


func _check_dark() -> void:
	_dark_duel(1)
	_to_attack()
	_same([_events_of(E.DARKENS), _duel._blows.spread], [0, DuelBlows.Spread.ONE], "il primo giro no")
	_dark_duel()
	_duel._rule.emit()
	_same(_note(), "IL BUIO: in questo giro", "il secondo sì, e il foglietto lo dice prima")
	_same(_last("threat_changed")[0], DuelSystem.THREAT_UNKNOWN, "nel mirino c'è una domanda")
	var told: int = _all("boss_target_changed").size()
	_to_attack()
	var prey: int = _duel._target + 1
	_same([_events_of(E.DARKENS), _duel._blows.spread], [1, HID], "il primo attacco è al buio")
	_same(_all("gaze_told").size(), 1, "prima guarda tutti")
	var gaze: Array = _last("gaze_told")
	_same([gaze[0], gaze[1]], [PackedInt32Array([0, 1, 2, 3]), prey], "domatore compreso, e si ferma su chi punta")
	_check((gaze[2] as Vector2).y > (gaze[2] as Vector2).x * 1.5, "di più")
	_same([_all("boss_target_changed").size() - told, _last("darkness_changed")], [0, [true, -1]], "ma chi è il duello non lo dice")
	_duel.on_action_chosen(0)
	_same([_last("darkness_changed"), _last("boss_target_changed")], [[false, -1], [prey - 1]], "scelto chi interviene torna la luce, e si vede")
	_finish()
	_to_attack()
	_same([_duel._blows.spread == HID, _events_of(E.DARKENS)], [false, 1], "il secondo attacco del turno no")
	_finish_turn_all()
	_duel._rule.emit()
	_same([_duel._round, _note()], [3, "IL BUIO: il giro dopo"], "e il giro dopo nemmeno")
	_dark_duel(3)
	_duel._enraged = true
	_duel._rule.emit()
	_same(_note(), "IL BUIO: in questo giro", "sotto metà vita ogni giro")
	_to_attack()
	_check((_last("gaze_told")[2] as Vector2).y < (gaze[2] as Vector2).y, "e lo sguardo dura meno")
	# Chi punta è a caso: a lungo andare tocca a tutti.
	var seen: Dictionary[int, int] = {}
	for k: int in 60:
		_dark_duel()
		_duel._rule.announce()
		seen[_duel._rule.prey] = seen.get(_duel._rule.prey, 0) + 1
	_check(seen.size() == 4 and seen.values().min() >= 4, "chi punta è a caso: %s" % seen)


func _check_never_dark() -> void:
	_dark_duel(2)
	_duel._special_round = _duel._round
	_duel._special_warned = true
	_to_attack()
	_check(_duel.is_special() and _events_of(E.DARKENS) == 0, "l'attacco speciale si vede")
	_duel.on_action_chosen(0)
	_finish()
	_to_attack()
	_same(_events_of(E.DARKENS), 1, "il buio viene dopo")
	# Provocato: si sa già chi colpisce.
	_dark_duel()
	_duel._moves.taunt_by = 2
	_duel._moves.taunt = null
	_duel._emit_threat()
	_same(_last("threat_changed")[0], 3, "se uno lo provoca si sa chi colpisce")
	_to_attack()
	_same([_duel._target, _events_of(E.DARKENS)], [2, 0], "e niente buio")
	# Le reazioni: Radici dice chi colpisce, Vapore gli nasconde il domatore.
	_dark_duel()
	_duel._reactions._waiting[DuelReactionData.Kind.ROOT] = true
	_duel._reactions._rooted_on = _duel._setup.fighters[1]
	_same([_duel._rule.darkens(), _duel._next_target(true)], [false, 1], "Radici: si sa chi colpisce, niente buio")
	for turn: int in 6:
		_dark_duel()
		_duel._reactions._waiting[DuelReactionData.Kind.HIDE_TAMER] = true
		_to_attack()
		_check(_duel._rule.prey > 0 and not _duel._blows.in_sight().has(0), "Vapore: al buio non punta il domatore (%d)" % _duel._rule.prey)
	_dark_duel()
	_duel._fighter_down[0] = 1
	_duel._fighter_down[1] = 1
	_duel._under[2] = 1
	_to_attack()
	_same(_events_of(E.DARKENS), 0, "se può colpire solo uno, niente buio")
	_dark_duel(2, func(config: DuelConfig, _boss: BossData) -> void: config.boss_rules = false)
	_to_attack()
	_same(_events_of(E.DARKENS), 0, "con le regole spente nemmeno")
	_dark_duel()
	for fighter: DuelFighter in _duel._setup.fighters:
		fighter.moves = [load("res://data/moves/fire/hot_breath.tres")] as Array[TechniqueData]
	_check(not _duel._rule.darkens(), "se nessuno può intervenire nemmeno")
	_dark_duel()
	while not _duel._down:
		_duel._add_stagger()
	_duel._rule.emit()
	_same((_last("boss_rule_changed")[0] as PackedStringArray)[1], "a terra non può", "a terra non può")
	# Coi suoi attacchi veri: al buio sempre su uno solo, e gli altri girano lo stesso.
	var real: BossData = load("res://data/bosses/padrone.tres")
	_dark_duel(2, func(_config: DuelConfig, data: BossData) -> void:
		data.attacks = real.attacks
		data.body = real.body
		data.special = null)
	_duel._enraged = true
	_duel._boss_hp = 40000
	_duel._tamer_hp = 9000
	for i: int in 3:
		_duel._life[i] = 9000.0
	var titles: Dictionary[String, int] = {}
	var wrong: int = 0
	for turn: int in 8:
		var from: int = _duel._round
		var index: int = 0
		while _duel._round == from and not _duel.is_over():
			_to_attack()
			if _duel._round != from:
				break
			titles[_duel._attack.display_name] = (titles.get(_duel._attack.display_name, 0) as int) + 1
			wrong += int((_duel._blows.spread == HID) != (index == 0))
			index += 1
			_duel.on_action_chosen(0)
			_finish()
			while _duel._state != State.INTERVENING and _duel._round == from and not _duel.is_over():
				_tick()
	_same([wrong, titles.size()], [0, real.attack_list().size()], "8 turni: al buio solo il primo, e li fa tutti %s" % titles)


func _check_covers() -> void:
	_dark_duel()
	_to_attack()
	_hunt(2)
	_duel.on_action_chosen(9)
	_same(_duel._state, State.INTERVENING, "una voce che non c'è non fa niente")
	# La medusa, mossa 2: uno scudo.
	_duel._helper = 1
	_duel.on_action_chosen(2)
	_same([_duel._state, _all("intervention_confirmed").size()], [State.COVERING, 0], "scelta la mossa, chiede chi coprire")
	var rows: Array = _last("covers_offered")[2]
	_same(rows.map(func(row: R) -> int: return row.cover), [0, 1, 2, 3, R.GO_BACK], "tutti, e l'ultima voce torna indietro")
	_duel.on_action_chosen(4)
	_same([_duel._state, _duel._helper], [State.INTERVENING, 1], "indietro: si sceglie di nuovo")
	_duel.on_action_chosen(2)
	_duel.on_action_chosen(2)
	_same([_last("darkness_changed"), _last("intervention_confirmed")[4]], [[false, 1], 2], "indovinato")
	_dark_duel()
	_to_attack()
	_hunt(2)
	_duel._helper = 1
	_duel.on_action_chosen(2)
	_duel.on_action_chosen(3)
	_same([_last("darkness_changed"), _last("boss_target_changed"), _duel._target], [[false, 0], [1], 1], "sbagliato: il colpo va su chi puntava")
	# Le frasi non tradiscono chi punta.
	_dark_duel()
	_to_attack()
	var texts: Array[String] = []
	for who: int in 4:
		_hunt(who)
		texts.append(" | ".join(_duel._help.rows(1).map(func(row: R) -> String: return "%s %s %s" % [row.title, row.text, row.outcome.losses])))
	_check(texts.all(func(text: String) -> bool: return text == texts[0]), "voci, frasi e numeri sono gli stessi chiunque punti")
	_same(_duel._help.rows(0)[0].outcome.cases.keys(), [0, 1, 2, 3], "ogni voce dice come finisce per ognuno")
	# Oggi ogni intervento ha qualcosa per il bersaglio, quindi tutti chiedono; chi colpisse soltanto no.
	var silent: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _every_help():
		_duel._setup.fighters[0].moves = [move] as Array[TechniqueData]
		# Make a Wish difende solo con un seme da spendere.
		_duel._lines._values[0] = 1
		if not _duel._help.needs_cover(_duel._help.plan_of(0, 1)):
			silent.append(move.display_name)
	_same(silent, PackedStringArray(), "ogni mossa chiede chi coprire")
	var plain: DuelInterventions.Plan = DuelInterventions.Plan.new()
	var strike: DuelInterventionPart = DuelInterventionPart.new()
	strike.kind = DuelInterventionPart.Kind.DAMAGE
	plain.parts.append(strike)
	_check(not _duel._help.needs_cover(plain), "una che colpisce soltanto non lo chiederebbe")


# Tutte le mosse che si usano in difesa.
func _every_help() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		if folder == "test":
			continue
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData if file.ends_with(".tres") else null
			if move != null and move.duel != null and not move.duel.attack_only:
				out.append(move)
	return out


# Ogni intervento, indovinando e sbagliando: quello che dice la carta è quello che succede.
func _check_dark_promises() -> void:
	var wrong: int = 0
	var tried: int = 0
	for move: TechniqueData in _part_of(_every_help()):
		for case: Vector2i in [Vector2i(2, 2), Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 3), Vector2i(0, 2), Vector2i(3, 0), Vector2i(2, 1)]:
			_dark_duel()
			_duel._setup.fighters[0].moves = [move] as Array[TechniqueData]
			_duel._moves.lines.gain(0, 3)
			_to_attack()
			_hunt(case.y)
			_duel._tamer_hp = 70
			for i: int in 3:
				_duel._life[i] = 300.0
			_duel._help._lives_at_start = _duel._all_life()
			_duel._helper = 0
			if not _duel._help.blocked(_duel._help.plan_of(0, 1)).is_empty():
				continue
			var asks: bool = _duel._help.needs_cover(_duel._help.plan_of(0, 1))
			var said: DuelInterventions.Outcome = _duel._help.guess(0, 1, case.x if asks else case.y, case.y)
			var before: PackedFloat32Array = _duel._all_life()
			_duel.on_action_chosen(1)
			if asks:
				_duel.on_action_chosen(case.x)
			_finish()
			var after: PackedFloat32Array = _duel._all_life()
			tried += 1
			for who: int in 4:
				var promised: int = (said.heals.get(who, 0) as int) - (said.losses.get(who, 0) as int)
				if absi(roundi(after[who] - before[who]) - promised) > 1:
					wrong += 1
					print("     %s copre %d, punta %d: %d invece di %d su %d" % [move.display_name, case.x, case.y, roundi(after[who] - before[who]), promised, who])
	_same(wrong, 0, "%d interventi al buio: promesse mancate" % tried)

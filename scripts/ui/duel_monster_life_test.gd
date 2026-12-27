extends Control
## Prova del passo V9 della vita dei mostri: la vita dei mostri nel duello
## col boss. Sistema vero (DuelSystem coi dati veri: configurazione, boss di
## prova Rampasso, squadra di prova medusa-furetto-tartaruga); la prova gioca
## da sola: ogni mostro usa l'attacco base, e nel turno del boss non preme
## niente (i colpi vanno a segno) tranne dove dice di schivare.
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)

const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const BOSS: BossData = preload("res://data/bosses/rampasso.tres")
const ALL_OUT: AllOutConfig = preload("res://data/config/all_out.tres")
const SQUAD: DuelSetup = preload("res://data/duel/prova_squadra.tres")
const STATS: MonsterStatsConfig = preload("res://data/config/monster_stats.tres")
const STEP: float = 0.02

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _duel: DuelSystem
var _targets: Array = []  # [bersaglio, attacco] per ogni attacco del boss
var _offered: Array = []  # mostri a cui è toccato
var _results: Array = []  # [colpo, esito, danno]
var _knocked: Array = []
var _ended: Array = []
var _incoming: Array = []  # [colpo, secondi]
var _dodge_target: int = -2  # schiva i colpi su questo bersaglio (-2 = mai)
var _current_target: int = -1
## Passo V10: le scelte della squadra (una per turno di un mostro, poi
## attacco base), i bersagli delle Difese, e gli eventi da contare.
var _plan: Array = []
var _target_plan: Array = []
var _events: Dictionary = {}


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_check_entry()
	await _check_targets()
	await _check_damage_and_dodge()
	await _check_magic()
	await _check_knockout()
	await _check_states()
	await _check_taunt_and_support()
	await _check_medusa()
	var summary: String = "Vita dei mostri nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _new_duel(setup: DuelSetup, config: DuelConfig = CONFIG) -> void:
	if _duel != null:
		_duel.queue_free()
	_duel = DuelSystem.new()
	_duel.config = config
	_duel.chart = CHART
	# Solo gli attacchi su uno solo: spazzate e pugni, che il corpo aggiunge, li prova test_duel_blows.
	var boss: BossData = BOSS.duplicate() as BossData
	boss.body = null
	_duel.boss = boss
	_duel.all_out = ALL_OUT
	add_child(_duel)
	_duel.set_process(false)  # dopo add_child: entrando nella scena Godot lo riaccende
	_targets.clear()
	_offered.clear()
	_results.clear()
	_knocked.clear()
	_ended.clear()
	_incoming.clear()
	_dodge_target = -2
	_duel.boss_target_changed.connect(func(f: int) -> void: _current_target = f)
	_duel.boss_attack_started.connect(func(attack: BossAttackData, _index: int) -> void: _targets.append([_current_target, attack]))
	_plan.clear()
	_target_plan.clear()
	_events.clear()
	_duel.choices_offered.connect(func(f: int, _n: PackedStringArray, _e: Array[TypeData], _c: PackedFloat32Array, _d: PackedInt32Array, _m: PackedInt32Array, _a: PackedByteArray, _r: PackedStringArray, _no: PackedStringArray) -> void:
		_offered.append(f)
		# Il piano si legge quando la scelta parte (dopo che la prova l'ha scritto).
		(func() -> void: _duel.on_action_chosen(_plan.pop_front() if not _plan.is_empty() else 0)).call_deferred())
	_duel.support_targets_offered.connect(func(_f: int, _choice: int, _names: PackedStringArray, _usable: PackedByteArray) -> void:
		(func() -> void: _duel.on_support_target_chosen(_target_plan.pop_front() if not _target_plan.is_empty() else 0)).call_deferred())
	for signal_name: String in ["boss_states_changed", "boss_state_damage", "boss_attack_skipped", "fighter_revived", "fighter_shield_changed", "fighter_saved", "fighter_stage_changed", "boss_attack_started"]:
		_duel.connect(signal_name, _record.bind(signal_name))
	_duel.hit_resolved.connect(func(hit: int, result: int, damage: int) -> void: _results.append([hit, result, damage, _current_target]))
	_duel.fighter_knocked_out.connect(func(f: int) -> void: _knocked.append(f))
	_duel.duel_ended.connect(func(won: bool) -> void: _ended.append(won))
	_duel.hit_incoming.connect(func(hit: int, seconds: float, _color: Color) -> void: _incoming.append([hit, seconds, _current_target]))
	_duel.start(setup)


# Registra un segnale del duello coi suoi argomenti (l'ultimo argomento è il nome).
func _record(a: Variant = null, b: Variant = null, c: Variant = null) -> void:
	var args: Array = [a, b, c].filter(func(x: Variant) -> bool: return x != null)
	var name: String = args.pop_back()
	if not _events.has(name):
		_events[name] = []
	(_events[name] as Array).append(args)


func _got(name: String) -> Array:
	return _events.get(name, [])


# Fa andare il duello per "seconds" secondi (a passi), schivando dove serve.
func _run(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds and _ended.is_empty():
		await get_tree().process_frame  # lascia partire le scelte rimandate
		_duel.advance(STEP)
		t += STEP
		# Schiva i colpi sul bersaglio scelto quando mancano pochi centesimi
		# (dentro la finestra della schivata), uno alla volta.
		for item: Array in _incoming:
			item[1] -= STEP
		if _dodge_target != -2 and not _incoming.is_empty():
			var first: Array = _incoming[0]
			if first[2] == _dodge_target and first[1] <= CONFIG.dodge_window_seconds * 0.4:
				_duel.on_dodge_pressed()
				_incoming.remove_at(0)
			elif first[2] != _dodge_target or first[1] < -1.0:
				_incoming.remove_at(0)


# Una copia della squadra di prova, con vita e difese date a mano (o no).
func _squad(lives: Array = [], max_lives: Array = []) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true)
	for i: int in setup.fighters.size():
		if i < max_lives.size():
			setup.fighters[i].max_life = max_lives[i]
		if i < lives.size():
			setup.fighters[i].life = lives[i]
	return setup


func _check_entry() -> void:
	_new_duel(_squad())
	var medusa: DuelFighter = SQUAD.fighters[0]
	var want: float = STATS.max_life(medusa.monster.life, STATS.evolution_jump * (medusa.stage - 1))
	_check(is_equal_approx(_duel.fighter_max_life(0), want) and is_equal_approx(_duel.fighter_life(0), want), "una squadra scritta a mano: la vita viene dalle statistiche e dallo stadio (medusa stadio 2: %.0f)" % want)
	_new_duel(_squad([0.0, 50.0, -1.0], [100.0, 100.0, 100.0]))
	_check(is_equal_approx(_duel.fighter_life(0), 25.0) and is_equal_approx(_duel.fighter_life(1), 50.0) and is_equal_approx(_duel.fighter_life(2), 100.0), "dalla partita: chi era a terra entra con un quarto della vita (25), gli altri con quella che avevano (50, piena)")


func _check_targets() -> void:
	await get_tree().process_frame
	_new_duel(_squad())
	await _run(40.0)
	var seq: Array = []
	for t: Array in _targets.slice(0, 6):
		seq.append(t[0])
	_check(seq.size() == 6 and seq[0] == -1 and seq[1] == -1 and seq[2] >= 0 and seq[3] == -1 and seq[4] == -1 and seq[5] >= 0, "un attacco del boss su tre va su un mostro (bersagli: %s; -1 = domatore)" % str(seq))
	if seq.size() == 6:
		_check(seq[2] == _strongest_after_round(), "ed è il mostro che gli ha fatto più danno")


# Chi fa più danno con l'attacco base in un giro: il più forte contro il boss.
func _strongest_after_round() -> int:
	var best: int = -1
	var best_damage: float = -1.0
	for i: int in SQUAD.fighters.size():
		var fighter: DuelFighter = SQUAD.fighters[i]
		var damage: float = CONFIG.base_attack_damage * fighter.power_multiplier
		var matchup: int = CHART.matchup(fighter.monster.primary_type, BOSS.types)
		if matchup > 0:
			damage *= CHART.weakness_multiplier
		elif matchup < 0:
			damage *= CHART.resistance_multiplier
		if damage > best_damage:
			best_damage = damage
			best = i
	return best


func _check_damage_and_dodge() -> void:
	_new_duel(_squad())
	await _run(40.0)
	var on_monster: Array = []
	for r: Array in _results:
		if r[3] >= 0 and r[1] == DuelSystem.Defense.TAKEN:
			on_monster.append(r)
	if on_monster.is_empty():
		_check(false, "un colpo del boss va a segno su un mostro")
		return
	var who: int = on_monster[0][3]
	var attack: BossAttackData = _targets[2][1]
	var fighter: DuelFighter = SQUAD.fighters[who]
	var growth: float = STATS.evolution_jump * (fighter.stage - 1)
	var cut: float = STATS.defense_share(fighter.monster.defense if attack.physical else fighter.monster.magic_defense, growth)
	var want: int = roundi(MonsterStatsConfig.damage_to_monster(attack.damage_per_hit, attack.type, fighter.monster.elements(), cut, CHART))
	_check(on_monster[0][2] == want, "il colpo \"%s\" sul mostro toglie %d (attesi %d: elemento del colpo, %s)" % [attack.display_name, on_monster[0][2], want, "Difesa" if attack.physical else "Difesa magica"])
	_check(_duel.fighter_life(who) < _duel.fighter_max_life(who), "e la sua vita scende (%.0f su %.0f)" % [_duel.fighter_life(who), _duel.fighter_max_life(who)])
	# Ora schivando i colpi su quel mostro: niente danno.
	_new_duel(_squad())
	_dodge_target = who
	await _run(40.0)
	var dodged: int = 0
	var taken: int = 0
	for r: Array in _results:
		if r[3] == who:
			if r[1] == DuelSystem.Defense.DODGED:
				dodged += 1
			elif r[1] == DuelSystem.Defense.TAKEN:
				taken += 1
	_check(dodged > 0 and taken == 0 and is_equal_approx(_duel.fighter_life(who), _duel.fighter_max_life(who)), "schivando a tempo i colpi sul mostro (%d schivate) non perde vita" % dodged)


func _check_magic() -> void:
	var config: DuelConfig = CONFIG.duplicate()
	config.monster_target_every = 4  # il quarto attacco è la Vampata, magica
	_new_duel(_squad(), config)
	await _run(60.0)
	var magic: Array = []
	for k: int in _targets.size():
		if _targets[k][0] >= 0:
			magic.append(_targets[k])
	_check(not magic.is_empty() and not (magic[0][1] as BossAttackData).physical, "la Vampata è magica (sul mostro conta la Difesa magica)")


func _check_knockout() -> void:
	# Vita piccola: il primo colpo su un mostro lo manda KO.
	_new_duel(_squad([3.0, 3.0, 3.0], [3.0, 3.0, 3.0]))
	await _run(40.0)
	_check(not _knocked.is_empty(), "un mostro con poca vita colpito dal boss va KO")
	if _knocked.is_empty():
		return
	var down: int = _knocked[0]
	_check(_duel.is_fighter_down(down), "e resta KO (non si rialza da solo)")
	# Dopo il KO non gli tocca più: nei giri successivi agiscono solo gli altri.
	var turns_after: Array = _offered.slice(_offered.size() - 2)
	_check(not turns_after.has(down), "nei turni dopo salta il suo turno (ultimi a cui è toccato: %s)" % str(turns_after))
	# Tutti KO: si perde.
	var config: DuelConfig = CONFIG.duplicate()
	config.monster_target_every = 1  # tutti gli attacchi sui mostri
	_new_duel(_squad([3.0, 3.0, 3.0], [3.0, 3.0, 3.0]), config)
	await _run(60.0)
	_check(_knocked.size() == 3 and _ended == [false], "quando sono KO tutti e tre il duello è perso (KO: %s, fine: %s)" % [str(_knocked), str(_ended)])


# --- Passo V10: stati a turni, provocazione, Difesa sui mostri, medusa -------

func _fighter(monster: String, stage: int, moves: Array) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = load("res://data/monsters/%s.tres" % monster)
	fighter.stage = stage
	var list: Array[TechniqueData] = []
	for move: Variant in moves:
		list.append(load("res://data/moves/%s.tres" % move) if move is String else move)
	fighter.moves = list
	return fighter


func _team(fighters: Array, tamer_hp: int = 100) -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	var list: Array[DuelFighter] = []
	list.assign(fighters)
	setup.fighters = list
	setup.tamer_hp = tamer_hp
	setup.tamer_max_hp = 100
	setup.focus = 100.0
	return setup


func _states_have(text: String) -> bool:
	for states: Array in _got("boss_states_changed"):
		for name: String in states[0]:
			if name.begins_with(text):
				return true
	return false


func _check_states() -> void:
	# Bruciatura: Hot Breath (Fuoco) lascia lo stato; brucia all'inizio del turno del boss.
	_new_duel(_team([_fighter("furetto_mascherato", 2, ["fire/hot_breath"]), _fighter("lemure", 1, ["lightning/skybolt"]), _fighter("colibri_vortice", 1, ["air/downdraft"])]))
	_plan = [1, 1, 1]
	await _run(6.0)
	_check(_states_have("bruciatura ×1"), "bruciatura: una mossa di Fuoco la lascia sul boss")
	var scorched: bool = false
	var discharged: bool = false
	for item: Array in _got("boss_state_damage"):
		scorched = scorched or (item[0] == "bruciatura" and item[1] > 0)
		discharged = discharged or (item[0] == "scarica" and item[1] > 0)
	_check(scorched, "bruciatura: danno al boss all'inizio del suo turno")
	_check(_states_have("carico") and discharged, "carico: Skybolt (Fulmine) lo carica e il colpo dopo fa la scarica")
	_check(_states_have("confuso"), "confuso: Downdraft (Aria) lo confonde")
	var self_hits: int = 0
	for r: Array in _results:
		if r[1] == DuelSystem.Defense.SELF:
			self_hits += 1
	_check(self_hits >= 1, "confuso: nel suo attacco dopo metà dei colpi li prende lui (%d)" % self_hits)
	# Stordito: Transfix fa saltare un attacco.
	_new_duel(_team([_fighter("medusa_ciclope", 1, ["signatures/transfix"]), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])]))
	_plan = [1]
	await _run(6.0)
	_check(_got("boss_attack_skipped").size() == 1 and _got("boss_attack_started").size() == CONFIG.attacks_per_turn - 1, "stordito: Transfix gli fa saltare un attacco (attacchi nel turno: %d)" % _got("boss_attack_started").size())


func _check_taunt_and_support() -> void:
	# Provocazione: Honeypot (esca) della lumaca: il prossimo attacco va su di lei.
	_new_duel(_team([_fighter("furetto_mascherato", 1, []), _fighter("medusa_ciclope", 1, []), _fighter("lumaca_felce", 1, ["nature/honeypot"])]))
	_plan = [0, 0, 1]
	await _run(4.0)
	_check(not _targets.is_empty() and _targets[0][0] == 2, "provocazione: dopo Honeypot il primo attacco del boss va sulla lumaca (bersaglio %s)" % str(_targets[0][0] if not _targets.is_empty() else "-"))
	# Cura su un mostro KO: lo rialza con un quarto della vita, se la mossa lo dice.
	var cure: TechniqueData = (load("res://data/moves/water/hot_spring.tres") as TechniqueData).duplicate()
	cure.duel = cure.duel.duplicate()
	var raising: Array[DuelMoveEffect] = [cure.duel.effect_of(DuelMoveEffect.Kind.HEAL).duplicate()]
	raising[0].revives = true
	cure.duel.effects = raising
	_new_duel(_team([_fighter("medusa_ciclope", 1, [cure]), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])]))
	_duel._fighter_down[1] = 1  # la prova mette a terra il furetto
	_duel._life[1] = 0.0
	_plan = [1]
	_target_plan = [2]  # 0 domatore, 1 medusa, 2 furetto
	await _run(1.0)
	_check(_got("fighter_revived").size() == 1 and not _duel.is_fighter_down(1) and is_equal_approx(_duel.fighter_life(1), _duel.fighter_max_life(1) * CONFIG.revive_life_share), "cura sul furetto KO: si rialza con un quarto della vita (%.0f)" % _duel.fighter_life(1))
	# Scudo su un mostro: annulla il colpo che lo prende.
	_new_duel(_team([_fighter("medusa_ciclope", 1, ["water/bubble_guard"]), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])]))
	_plan = [1]
	_target_plan = [2]
	await _run(0.5)
	_check(_got("fighter_shield_changed").size() == 1 and _got("fighter_shield_changed")[0] == [1, true], "scudo sul furetto: ce l'ha")
	_duel._moves.taunt_by = 1  # la prova fa mirare il furetto
	await _run(6.0)
	var blocked: bool = false
	for r: Array in _results:
		blocked = blocked or (r[3] == 1 and r[1] == DuelSystem.Defense.BLOCKED)
	_check(blocked and is_equal_approx(_duel.fighter_life(1), _duel.fighter_max_life(1)), "il colpo sul furetto con lo scudo non fa danno, e lo scudo si consuma")


func _check_medusa() -> void:
	# La medusa allo stadio 3 colpita a morte salva sé stessa: torna stadio 1, vita piena.
	_new_duel(_team([_fighter("medusa_ciclope", 3, []), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])]))
	var max_three: float = _duel.fighter_max_life(0)
	_duel._life[0] = 1.0
	_duel._moves.taunt_by = 0
	await _run(6.0)
	var saved: Array = _got("fighter_saved")
	_check(not saved.is_empty() and saved[0] == [0, false] and not _duel.is_fighter_down(0), "medusa stadio 3 a zero: non va KO, salva sé stessa")
	_check(_duel.fighter_stage(0) == 1 and _duel.fighter_max_life(0) < max_three and is_equal_approx(_duel.fighter_life(0), _duel.fighter_max_life(0)), "torna stadio 1 con la vita piena del polipo (%.0f; prima %.0f)" % [_duel.fighter_max_life(0), max_three])
	# La medusa pronta salva il domatore dal colpo che lo ucciderebbe.
	var config: DuelConfig = CONFIG.duplicate()
	config.entry_min_hp_fraction = 0.0
	config.monster_target_every = 0
	_new_duel(_team([_fighter("medusa_ciclope", 3, []), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])], 1), config)
	var hp_at_save: Array = []
	_duel.fighter_saved.connect(func(_f: int, _t: bool) -> void: hp_at_save.append(_duel._tamer_hp))
	await _run(6.0)
	saved = _got("fighter_saved")
	_check(not saved.is_empty() and saved[0] == [0, true] and _ended.is_empty() and _duel.fighter_stage(0) == 1, "medusa stadio 3: salva il domatore dal colpo che lo ucciderebbe e torna stadio 1")
	_check(hp_at_save == [50], "il domatore resta con metà della vita (%s)" % str(hp_at_save))
	# Da stadio 1 non salva più: il domatore a 1 di vita muore.
	_new_duel(_team([_fighter("medusa_ciclope", 1, []), _fighter("furetto_mascherato", 1, []), _fighter("lemure", 1, [])], 1), config)
	await _run(6.0)
	_check(_got("fighter_saved").is_empty() and _ended == [false], "medusa allo stadio 1: non salva nessuno")

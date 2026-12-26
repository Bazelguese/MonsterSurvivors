extends "res://scripts/ui/duel_interventions_test.gd"
## Prova di chi prende i colpi del boss col corpo in 3D (DuelBlows): la spazzata che prende tutti e i
## pugni a bersagli sorteggiati. scenes/tests/test_duel_blows.tscn. Usa gli attrezzi della prova degli
## interventi.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Pugni    solo i gruppi che cominciano così

const Spread = DuelBlows.Spread
const Gesture = BossAttackData.Gesture
const FACTORS: Array[int] = [1, 5, 5, 5]

## Cosa fa il boss di queste prove.
var _gesture: Gesture = Gesture.SWEEP
var _scattered: bool = false
var _rule: BossRuleData


func _ready() -> void:
	BossData.bodies = true
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_blow_data)
	_group("Spazzata", _check_sweep)
	_group("Protegge tutti", _check_shields_all)
	_group("Pugni", _check_pounds)
	_group("Solo uno", _check_guards_one)
	_group("Promesse", _check_promises)
	_group("Mirino", _check_threat)
	_group("Senza corpo", _check_bodiless)
	print("Colpi del boss: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _new_duel(fighters: Array, hits: int = 2, tweak: Callable = Callable(), types: Array[TypeData] = []) -> void:
	super(fighters, hits, func(config: DuelConfig, boss: BossData) -> void:
		boss.attacks[0].gesture = _gesture
		boss.attacks[0].scattered = _scattered
		boss.rule = _rule
		boss.body = boss.body.duplicate() as BossBodyData if boss.body != null else null
		if boss.body != null:
			boss.body.attacks = []
			boss.body.sweep_shares = PackedFloat32Array([0.5])
		if tweak.is_valid():
			tweak.call(config, boss), types)


# Tre mostri, il primo con la mossa path; il boss è già all'attacco. draws: chi prende ogni pugno.
func _start(path: String, hits: int, draws: Array = [], stage: int = 3) -> void:
	_new_duel([_fighter(TALPA, [path], stage), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], hits)
	_to_attack()
	if not draws.is_empty():
		_duel._blows.drawn = PackedInt32Array(draws)
		_duel._target = _duel._blows._most_hit() - 1
		_duel._help.aimed = _duel._target + 1


# Quanto hanno perso domatore e mostri con l'attacco in corso.
func _losses(who: int, choice: int) -> Array[int]:
	var before: PackedFloat32Array = _duel._all_life()
	_help_with(who, choice)
	var out: Array[int] = []
	var after: PackedFloat32Array = _duel._all_life()
	for k: int in before.size():
		out.append(roundi(before[k] - after[k]))
	return out


func _check_blow_data() -> void:
	for id: String in ["rampasso", "lombrico", "squalo", "sfinge"]:
		var boss: BossData = load("res://data/bosses/%s.tres" % id)
		var kinds: Array = boss.attack_list().map(func(attack: BossAttackData) -> int: return DuelBlows.spread_of(boss, attack))
		_check(kinds.has(Spread.ALL) and kinds.count(Spread.SCATTERED) == 1 and kinds.has(Spread.ONE), "%s: ha una spazzata, i pugni e colpi su uno solo %s" % [id, kinds])
		_same(DuelBlows.spread_of(boss, boss.special), Spread.ONE, "%s: lo speciale resta sul domatore" % id)
	var pounds: BossAttackData = load("res://data/bosses/attacks/pugni.tres")
	_same(pounds.hit_delays.size(), 4, "i pugni sono quattro")


func _check_sweep() -> void:
	_gesture = Gesture.SWEEP
	_scattered = false
	_start("fire/flare", 2)
	_same(_duel._blows.spread, Spread.ALL, "la spazzata prende tutti")
	_same(_last("blows_told")[0], Spread.ALL, "e lo dice")
	_same(_losses(0, 0), [10, 50, 50, 50], "due colpi, metà danno a ognuno: domatore e mostri")
	_same(_all("fighter_swept").size(), 6, "un numero per mostro e per colpo")
	_start("fire/flare", 1)
	_duel._fighter_shield[1] = 1
	_duel._fighter_down[2] = 1
	_duel._life[2] = 0.0
	_same(_losses(0, 0), [5, 25, 0, 0], "chi ha lo scudo lo consuma, chi è a terra non c'entra")
	_start("fire/flare", 1)
	_duel._tamer_hp = 3
	_ring = "press"
	_losses(0, 0)
	_check(not _all("tamer_ring_started").is_empty() and not _duel.is_over(), "se sarebbe mortale, il domatore ha la sua ultima salvezza")


func _check_shields_all() -> void:
	_gesture = Gesture.SWEEP
	_scattered = false
	# Muro: il colpo dimezzato e poi ridotto, per tutti.
	_start("body/battering_ram", 1)
	var plan: DuelInterventions.Plan = _duel._help.plan_of(0, 1)
	_check(plan.cut > 0.0, "la riduzione c'è: %.2f" % plan.cut)
	var share: float = 1.0 - plan.cut
	_same(_losses(0, 1), [roundi(5 * share), roundi(25 * share), roundi(25 * share), roundi(25 * share)], "e vale per ognuno")
	_start("water/hot_spring", 1)
	_duel._life[1] = 10.0
	_duel._life[2] = 10.0
	_help_with(0, 1)
	_check(not _duel.is_fighter_down(1) and not _duel.is_fighter_down(2), "chi tiene in piedi, tiene in piedi tutti")
	_check(_duel._life[1] > 1.0 and _duel._life[2] > 1.0, "e la cura è per tutti: %s" % str(_duel._life))


func _check_pounds() -> void:
	_gesture = Gesture.POUND
	_scattered = true
	var seen: Dictionary[int, bool] = {}
	var most: bool = true
	for k: int in 40:
		_start("fire/flare", 4)
		var drawn: PackedInt32Array = _duel._blows.drawn
		for who: int in drawn:
			seen[who] = true
			most = most and drawn.count(_duel._help.aimed) >= drawn.count(who)
	_same(seen.size(), 4, "in tante volte capitano tutti")
	_check(most, "il bersaglio è chi ne prende di più")
	_same(_last("blows_told"), [Spread.SCATTERED, _duel._blows.drawn], "il sorteggio si dice subito")
	_start("fire/flare", 4, [2, 0, 2, 3])
	_same(_duel._help.predict(DuelInterventions.Plan.new()).losses, {2: 100, 0: 10, 3: 50} as Dictionary[int, int], "la previsione conta ognuno")
	_same(_losses(0, 0), [10, 0, 100, 50], "e ognuno prende i suoi")
	_same(_all("hit_turned").map(func(args: Array) -> int: return args[0]), [2, 0, 2, 3], "ogni pugno dice su chi va")
	_start("fire/flare", 4, [2, 2, 2, 1])
	_duel._life[1] = 60.0
	_same(_losses(0, 0), [0, 50, 60, 0], "su chi è già caduto il pugno batte a vuoto")
	_check(not _duel.is_over(), "e il duello continua")
	_start("fire/flare", 4)
	_duel._fighter_down[0] = 1
	_duel._life[0] = 0.0
	var fallen: bool = false
	for k: int in 30:
		_duel._blows.aim(_duel._attack, 1, false, 4)
		fallen = fallen or _duel._blows.drawn.has(1)
	_check(not fallen, "chi è a terra non viene mai sorteggiato")
	_duel._blows.aim(_duel._attack, 1, true, 4)
	_same(_duel._blows.drawn.slice(0, 2), PackedInt32Array([2, 2]), "un'esca si tira addosso i primi due")


func _check_guards_one() -> void:
	_gesture = Gesture.POUND
	_scattered = true
	_start("body/battering_ram", 4, [2, 0, 2, 3])
	var cut: float = _duel._help.plan_of(0, 1).cut
	var takes: bool = _duel._help.plan_of(0, 1).takes
	var got: Array[int] = _losses(0, 1)
	_same([got[0], got[3]], [10, 50], "gli altri pugni passano interi")
	_check((got[1] if takes else got[2]) == roundi(50.0 * (1.0 - cut)) * 2, "quelli sul bersaglio sono ridotti: %s" % str(got))


# Quello che la carta promette è quello che succede, con tutte le mosse.
func _check_promises() -> void:
	for kind: Array in [[Gesture.SWEEP, false, 1, []], [Gesture.SWEEP, false, 3, []], [Gesture.POUND, true, 4, [2, 0, 2, 3]], [Gesture.POUND, true, 4, [0, 0, 1, 2]], [Gesture.POUND, true, 4, [1, 3, 1, 0]]]:
		_gesture = kind[0]
		_scattered = kind[1]
		var wrong: PackedStringArray = []
		var moves: Array[TechniqueData] = _all_moves()
		for move: TechniqueData in moves:
			for low: bool in [false, true]:
				_start(move.resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres"), kind[2], kind[3])
				for i: int in 3:
					_duel._life[i] = 70.0 if low and i == 1 else 400.0
				_duel._tamer_hp = 70
				_duel._help.begin_attack(_duel._help.aimed)
				_duel._lines._values[0] = 2 if _duel._lines.line(0) != null else 0
				_duel._states.apply(S.BURN, 2)
				_duel._help.soak[2] = 7.0
				_duel._fighter_shield[2] = 1
				var said: DuelInterventions.Outcome = _duel._help.predict(_duel._help.plan_of(0, 1))
				var boss: int = _duel._boss_hp
				var got: Array[int] = _losses(0, 1)
				for target: int in 4:
					var promised: int = (said.losses.get(target, 0) as int) - (said.heals.get(target, 0) as int)
					if absi(got[target] - promised) > 1:
						wrong.append("%s%s: %d invece di %d su %d" % [move.display_name, " (uno sta male)" if low else "", got[target], promised, target])
				var extra: int = 0
				for args: Array in _all("boss_state_damage"):
					extra += (args[1] as int) if args[0] == "bruciatura" else 0
				if absi(boss - _duel._boss_hp - extra - said.boss_damage) > 1:
					wrong.append("%s: al boss %d invece di %d" % [move.display_name, boss - _duel._boss_hp - extra, said.boss_damage])
		for line: String in wrong:
			print("     ", line)
		_same(wrong.size(), 0, "%d mosse contro %s: succede quello che è promesso; sbagliati" % [moves.size(), "una spazzata da %d" % kind[2] if not _scattered else "i pugni %s" % str(kind[3])])


func _check_threat() -> void:
	_gesture = Gesture.SWEEP
	_scattered = false
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
	_same(_last("threat_changed")[0], DuelSystem.THREAT_ALL, "prima di una spazzata nel mirino ci sono tutti")
	_gesture = Gesture.SLAM
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
	_check(_last("threat_changed")[0] < DuelSystem.THREAT_ALL, "prima di una manata uno solo")


func _check_bodiless() -> void:
	BossData.bodies = false
	_gesture = Gesture.SWEEP
	_scattered = false
	_start("fire/flare", 2)
	_same(_duel._blows.spread, Spread.ONE, "senza corpo la spazzata è su uno solo")
	_check(_all("blows_told").is_empty(), "e non si dice niente di nuovo")
	BossData.bodies = true

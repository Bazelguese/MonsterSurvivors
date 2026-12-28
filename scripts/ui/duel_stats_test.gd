extends "res://scripts/ui/duel_preparations_test.gd"
## Prova delle dieci statistiche nel duello, nel turno del giocatore (docs/DESIGN.md, "Le
## dieci statistiche"; i conti stanno in DuelStats): scenes/tests/test_duel_stats.tscn.
## Il turno del boss lo prova test_duel_stats_help.tscn.
##   --quit-at-end      si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Affinità    solo i gruppi che cominciano così

const Stat = MonsterData.Stat
const HEAVY: int = DuelMoveData.Weight.HEAVY


func _ready() -> void:
	var shared: DuelConfig = load("res://data/config/duel.tres")
	shared.interventions = false
	shared.orders = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_numbers)
	_group("Media", _check_average)
	_group("Affinità", _check_affinity)
	_group("Reazioni", _check_reactions)
	_group("Note", _check_notes)
	_group("Velocità d'attacco", _check_attack_speed)
	_group("Ricarica", _check_recharge)
	_group("Area", _check_area)
	_group("Portata", _check_reach)
	_group("Movimento", _check_movement)
	_group("Tutte", _check_every_stat)
	_group("Quanti mostri", _check_by_squad)
	_group("Squadra di prova", _check_grown)
	print("Statistiche nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il boss si misura su quanti mostri si hanno: contro uno solo in tutto ha meno vita e colpisce
# più piano. Con due, tre e quattro valgono i numeri di sempre.
func _check_by_squad() -> void:
	var names: Array = [TALPA, LEMURE, TARTARUGA, TALPA]
	var usual: PackedFloat32Array = [1.0, 1.7, 6.0, 12.0]
	for count: int in [1, 2, 3, 4]:
		_new_duel(names.slice(0, count).map(func(called: String) -> DuelFighter: return _known(called)))
		var life: float = _duel._stats.boss_life()
		var hit: float = _duel.config.monster_hit(count) * _duel._stats.monster_hit()
		if count == 1:
			_check(life < 0.7 and hit < usual[1] * 1.6 * 0.7, "da solo il boss ha meno vita e colpisce più piano (x%.2f, x%.2f)" % [life, hit])
		else:
			_check(is_equal_approx(life, 1.25) and is_equal_approx(hit, usual[count - 1] * 1.6), "in %d il boss è quello di sempre (x%.2f, x%.2f)" % [count, life, hit])
	_new_duel([_known(TALPA)])
	_duel._setup.reserve.append(_known(LEMURE))
	_check(is_equal_approx(_duel._stats.boss_life(), 1.25) and _duel.config.monster_hit(1, 1) > 1.7, "con uno in riserva non si è soli: il boss è quello di sempre (x%.2f, x%.2f)" % [_duel._stats.boss_life(), _duel.config.monster_hit(1, 1)])


# Un mostro che porta le sue statistiche: 50 in tutto, tranne quelle dette.
func _known(monster: String, values: Dictionary = {}, moves: Array = [], stage: int = 1) -> DuelFighter:
	var fighter: DuelFighter = _fighter(monster, stage, moves)
	var all: PackedFloat32Array = []
	all.resize(MonsterData.Stat.size())
	all.fill(50.0)
	for stat: int in values:
		all[stat] = values[stat]
	fighter.values = all
	return fighter


func _move(damage: float = 20.0, values: Dictionary = {}) -> TechniqueData:
	var data: DuelMoveData = _data(damage)
	data.leaves_state = false
	for title: String in values:
		data.set(title, values[title])
	return _made_up("earth", data)


# Una mossa che fa un effetto solo, senza ferire.
func _gives(kind: int, values: Dictionary, note: String = "") -> TechniqueData:
	var effects: Array[DuelMoveEffect] = [_effect(kind, values)]
	return _move(0.0, {"effects": effects, "note": note})


# Un'altra mossa dello stesso mostro nello stesso turno (la prima è come se non contasse).
func _again(who: int, choice: int, target: int = 0) -> int:
	var guard: int = 0
	while not _choosing() and guard < 200:
		_tick()
		guard += 1
	_duel._acted.fill(0)
	return _use(who, choice, target)


func _state_move(state: int, amount: int = 1) -> TechniqueData:
	var move: TechniqueData = _move(20.0, {"leaves_state": true, "state_amount": amount})
	var type: TypeData = move.type.duplicate() as TypeData
	type.element_state = state as TypeData.ElementState
	move.type = type
	return move


func _check_numbers() -> void:
	_check(CONFIG.wide_stats != null and CONFIG.wide_stats.wide_scale, "nel gioco la scala è quella nuova")
	var limits: Array = [CONFIG.affinity_max, CONFIG.base_hits_max, CONFIG.notch_max, CONFIG.reach_max]
	_check(limits.min() > 1.0 and CONFIG.opener_max > 0.0 and CONFIG.graze_max > 0.0 and CONFIG.cover_max > 0.0, "ogni statistica fa qualcosa, e ha il suo massimo: %s" % [limits])
	_check(CONFIG.help_share_max < 1.0 and CONFIG.help_share_max > CONFIG.acted_help_share, "il più veloce perde ancora un po' di forza")
	_check(CONFIG.rest_longer_below < CONFIG.rest_none_from, "ricarica: due soglie in fila")


# Un mostro nella media fa quello che faceva prima; con la Ricarica media riposa un giro.
func _check_average() -> void:
	var made: Array = []
	for knows: bool in [false, true]:
		var moves: Array = [_move(20.0), _role(CLOSES, "spiazzato"), _move(30.0, {"weight": HEAVY})]
		var who: DuelFighter = _known(TALPA, {Stat.COOLDOWN: 100.0}, moves) if knows else _fighter(TALPA, 1, moves)
		_new_duel([who, _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato")])])
		_row(0)
		var row: Array = [Array(_damages), Array(_notes), Array(_costs)]
		_use(1, 1)
		row.append(_use(0, 2))
		made.append(row)
	_same(made[1], made[0], "nella media: carte e colpi di prima")


func _check_affinity() -> void:
	var strong: Dictionary = {Stat.AFFINITY: 100.0}
	_new_duel([_known(TALPA, {Stat.AFFINITY: 25.0}), _known(TALPA, strong), _known(TALPA, {Stat.AFFINITY: 400.0}), _fighter(TALPA)])
	_same(range(4).map(func(i: int) -> float: return snappedf(_duel._stats.affinity(i), 0.01)), [0.75, 1.5, 2.0, 1.0], "25, 100, 400 (al massimo) e chi non la porta")
	# Il danno del colpo non cambia, quello che lascia sì.
	var got: Dictionary = {}
	for values: Dictionary in [{}, strong]:
		_new_duel([_known(TALPA, values, [_state_move(S.BURN)])])
		var hit: int = _use(0, 1)
		got[values.size()] = [hit, _only_ticks()]
	_same([got[0][0], got[1][0]], [20, 20], "il colpo è uguale")
	_same([got[0][1], got[1][1]], [6, 9], "bruciatura: 6, e con 100 di Affinità 9")
	for values: Dictionary in [{}, strong]:
		_new_duel([_known(TALPA, values, [_state_move(S.CHARGED)]), _fighter(LEMURE, 1, [_move()])])
		_use(0, 1)
		var before: int = _duel._boss_hp
		_duel._moves.discharge(1)
		got[values.size()] = before - _duel._boss_hp
	_same([got[0], got[1]], [15, 23], "scariche: 15 e 23, chiunque le faccia partire")
	for values: Dictionary in [{}, strong]:
		_new_duel([_known(TALPA, values, [_state_move(S.CORRUPTED), _state_move(S.ARMOR_BROKEN), _state_move(S.WEAKENED)]), _fighter(LEMURE, 1, [_move(100.0)])])
		var row: Array = []
		for choice: int in [1, 2, 3]:
			_duel._states = DuelStates.new(_duel.config)
			_duel._moves.states = _duel._states
			_again(0, choice)
			_tick()
			_row(1)
			row.append(_damages[1])
			if choice != 2:
				row.append(snappedf(_duel._boss_dealt_multiplier(), 0.01))
		got[values.size()] = row
	_same(got[0], [130, 1.3, 125, 100, 0.6], "corrotto, armatura rotta, indebolito")
	_same(got[1], [145, 1.3, 138, 100, 0.46], "più forti; il corrotto non fa più male di prima")
	for values: Dictionary in [{}, strong, {Stat.AFFINITY: 400.0, Stat.POWER: 50.0}]:
		_new_duel([_known(TALPA, values, [_state_move(S.UNBALANCED, 2), _state_move(S.CONFUSED, 2)]), _fighter(LEMURE)])
		_use(0, 1)
		var first: int = _states().uses.get(S.UNBALANCED, 0)
		_again(0, 2)
		got[values.size()] = [first, _states().uses.get(S.CONFUSED, 0)]
	_same([got[0], got[1], got[2]], [[2, 2], [3, 3], [4, 4]], "sbilanciato e confuso durano di più, al massimo il doppio")
	# Cure, scudi, barriere, squadra, protezione.
	for values: Dictionary in [{}, strong]:
		_new_duel([_known(TALPA, values, [_gives(Kind.HEAL, {"amount": 0.2}), _gives(Kind.BARRIER, {"amount": 20.0}), _gives(Kind.BOOST, {"amount": 0.5, "turns": 2}), _gives(Kind.GUARD, {"amount": 0.5, "turns": 2})]), _fighter(LEMURE, 1, [_move(100.0)])])
		_duel._tamer_hp = 10
		_use(0, 1, 0)
		var row: Array = [_duel._tamer_hp - 10]
		_again(0, 2)
		row.append(roundi(_duel._moves.barrier_life()))
		_again(0, 3)
		_tick()
		_row(1)
		row.append(_damages[1])
		_again(0, 4, 2)
		row.append(roundi(_duel._moves.guard_share(1) * 100.0))
		got[values.size()] = row
	_same(got[0], [20, 20, 150, 50], "cura, barriera, squadra, protezione")
	_same(got[1], [30, 30, 175, 35], "con 100 di Affinità: una volta e mezza (la protezione non arriva mai a tutto)")


func _check_reactions() -> void:
	var hits: Array = []
	for pair: Array in [[50.0, 50.0], [150.0, 50.0], [50.0, 150.0], [150.0, 150.0]]:
		_new_duel([_known(TALPA, {Stat.AFFINITY: pair[0]}, [_move()]), _known(LEMURE, {Stat.AFFINITY: pair[1]}, [_move()])])
		_duel.chart.reactions = CHART.reactions
		_duel._reactions._set = null
		var marked: TypeData
		for reaction: ReactionData in CHART.reactions:
			if _duel._reaction_effect(reaction) == DuelReactionRule.Effect.VULNERABLE:
				marked = reaction.element_a
				_duel._setup.fighters[1].moves[0].type = reaction.element_b
				break
		_duel._set_mark(marked, 0)
		_use(1, 1)
		var got: Array = _all("reaction_triggered")
		hits.append([got[0][1] if not got.is_empty() else -1, snappedf(_duel._vulnerable_multiplier(), 0.01)])
	_same(hits, [[20, 1.3], [30, 1.45], [30, 1.45], [40, 1.6]], "conta la coppia: chi lascia il segno e chi la fa scattare")


# Le frasi delle carte dicono i numeri veri, e nella media quelli di sempre.
func _check_notes() -> void:
	var said: Dictionary = {}
	for affinity: float in [50.0, 100.0]:
		var row: Array = []
		for path: String in ["earth/rampart", "metal/can_opener", "nature/spore_burst", "water/hot_spring", "corruption/bloodlust", "corruption/miasma", "air/dust_devil", "earth/upheaval"]:
			_new_duel([_known(TARTARUGA, {Stat.AFFINITY: affinity}, [load("res://data/moves/%s.tres" % path)], 3), _fighter(LEMURE)])
			_duel._life[1] = 10.0
			_duel._tamer_hp = 50
			_row(0)
			row.append(_notes[1])
		said[affinity] = row
	for k: int in 8:
		_check(not (said[50.0][k] as String).contains("{") and said[50.0][k] != said[100.0][k], "%s → %s" % [said[50.0][k], said[100.0][k]])
	for part: Array in [[0, "barriera da 20"], [1, "+50%"], [2, "40%"], [3, "cura 6%"], [4, "squadra +50%"], [5, "+30%"], [6, "scoperto: +50%"], [7, "per 3 mosse"]]:
		_check((said[50.0][part[0]] as String).contains(part[1]), "nella media: \"%s\"" % part[1])
	# Nessuna carta di nessuna mossa resta con una graffa.
	var broken: PackedStringArray = []
	for title: String in _all_moves():
		_new_duel([_known(TARTARUGA, {}, [_all_moves()[title]], 3), _fighter(LEMURE)])
		_row(0)
		if _notes[1].contains("{"):
			broken.append("%s: %s" % [title, _notes[1]])
	_same(broken, PackedStringArray(), "nessuna frase resta a metà")


func _check_attack_speed() -> void:
	var rows: Array = []
	for value: float in [30.0, 50.0, 85.0, 120.0, 155.0, 300.0]:
		_new_duel([_known(TALPA, {Stat.ATTACK_SPEED: value})], 10.0)
		_row(0)
		var note: String = _notes[0]
		var promised: int = _damages[0]
		var hit: int = _use(0, 0)
		rows.append([hit, roundi(_duel._focus - 10.0), promised == hit, note.get_slice(" · ", 0) if note.contains("colpi") else ""])
	_same(rows, [[10, 6, true, ""], [10, 6, true, ""], [14, 9, true, "2 colpi"], [17, 12, true, "3 colpi"], [21, 15, true, "4 colpi"], [21, 15, true, "4 colpi"]], "colpi, danno e Focus dell'attacco base (da 1 a 4 colpi)")
	_new_duel([_known(TALPA, {Stat.ATTACK_SPEED: 85.0})])
	_states().apply(S.CHARGED, 3)
	_use(0, 0)
	_same(_states().count(S.CHARGED), 1, "ogni colpo fa scoppiare una scarica")


func _check_recharge() -> void:
	var heavy: Callable = func(value: float) -> void:
		_new_duel([_known(TALPA, {Stat.COOLDOWN: value}, [_move(20.0, {"weight": HEAVY})]), _fighter(LEMURE)])
	for case: Array in [[40.0, [false, false, true]], [100.0, [false, true, true]], [140.0, [true, true, true]]]:
		heavy.call(case[0])
		_use(0, 1)
		var free: Array = []
		for k: int in 3:
			_next_round()
			free.append(not _duel.is_resting(0, 1))
		_same(free, case[1], "Ricarica %d: libera dopo 1, 2, 3 giri" % case[0])
	heavy.call(140.0)
	var hits: Array = []
	for k: int in 3:
		_duel._focus = 100.0
		_row(0)
		var promised: int = _damages[1]
		var tired: bool = _notes[1].contains("di fila: −40%")
		hits.append([_use(0, 1), promised, tired])
		_next_round()
	_same(hits, [[20, 20, false], [12, 12, true], [12, 12, true]], "rifatta ogni giro: dalla seconda vale il 60%, e la carta lo dice")
	_next_round()
	_duel._focus = 100.0
	_same(_use(0, 1), 20, "saltato un giro torna intera")


func _check_area() -> void:
	var earth: TypeData = load("res://data/types/earth.tres")
	var weak: Array[TypeData] = []
	for file: String in DirAccess.get_files_at("res://data/types"):
		var type: TypeData = load("res://data/types/" + file.trim_suffix(".remap")) as TypeData
		if type != null and weak.is_empty() and CHART.matchup(earth, [type] as Array[TypeData]) > 0:
			weak = [type]
	_check(not weak.is_empty(), "un boss debole alla Terra")
	for case: Array in [[50.0, [1, 0.0], [2, 0.0]], [121.43, [1, 0.5], [3, 0.0]], [400.0, [2, 0.0], [4, 0.0]]]:
		_new_duel([_known(TALPA, {Stat.AREA: case[0]}, [_move()]), _fighter(LEMURE)], 100.0, weak)
		_use(0, 1)
		var first: Array = [_duel._stagger, snappedf(_duel._stagger_part, 0.01)]
		_again(0, 1)
		_same([first, [_duel._stagger, snappedf(_duel._stagger_part, 0.01)]], [case[1], case[2]], "Area %d: tacche dopo un colpo e dopo due" % case[0])
	_new_duel([_known(TALPA)], 100.0, weak)
	_same(_duel._stagger_max, _boss.stagger_hits + CONFIG.stagger_more, "la barra è più lunga")
	_new_duel([_fighter(TALPA)], 100.0, weak)
	_same(_duel._stagger_max, _boss.stagger_hits, "ma non per una squadra senza statistiche")
	# Il pezzo che avanza non passa di là dalla caduta.
	_new_duel([_known(TALPA, {Stat.AREA: 121.43}, [_move()]), _fighter(LEMURE)], 100.0, weak)
	for k: int in 5:
		_again(0, 1)
	_same([_duel._down, _duel._stagger_part], [true, 0.0], "a terra con cinque colpi da 1,5 su %d; il resto si perde" % (_boss.stagger_hits + CONFIG.stagger_more))


func _check_reach() -> void:
	_new_duel([_known(TALPA, {Stat.REACH: 50.0}), _known(TALPA, {Stat.REACH: 121.43}), _known(TALPA, {Stat.REACH: 500.0})])
	_same(range(3).map(func(i: int) -> float: return snappedf(_duel._stats.reach(i), 0.01)), [1.0, 1.5, 2.0], "Portata 50, 121, 500 (al massimo)")
	_same(range(3).map(func(i: int) -> float: return snappedf(_duel._stats.notice(i), 0.01)), [1.0, 0.44, 0.3], "e quanto il boss lo nota")
	for case: Array in [[50.0, [20, 30, 25, 32]], [121.43, [20, 35, 28, 38]]]:
		var row: Array = []
		for opening: int in 4:
			_new_duel([_known(TALPA, {Stat.REACH: case[0]}, [_role(CLOSES, "spiazzato") if opening == 3 else _move()]), _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato")])])
			_duel._acted[1] = 1
			match opening:
				1:
					_duel._down = true
				2:
					_states().apply(S.ARMOR_BROKEN)
				3:
					_duel._acted[1] = 0
					_use(1, 1)
			_row(0)
			var promised: int = _damages[1]
			var dealt: int = _use(0, 1)
			_same(dealt, promised, "carta e colpo dicono lo stesso") if dealt != promised else null
			row.append(dealt)
		_same(row, case[1], "Portata %d: niente, a terra, armatura rotta, preparato" % case[0])
	# Anche quello che la mossa lascia in campo.
	for case: Array in [[50.0, 15], [121.43, 18]]:
		var lasting: TechniqueData = _move(20.0, {"effects": [_effect(Kind.LINGER, {"damage": 10.0, "turns": 2})] as Array[DuelMoveEffect]})
		_new_duel([_known(TALPA, {Stat.REACH: case[0]}, [lasting]), _fighter(LEMURE)])
		_use(0, 1)
		_duel._down = true
		_same(_only_ticks(), case[1], "Portata %d: un colpo che torna, a boss a terra" % case[0])
	# Il boss punta chi ha fatto più danno; chi è lontano lo nota di meno.
	for case: Array in [[50.0, 0], [300.0, 1]]:
		_new_duel([_known(TALPA, {Stat.REACH: case[0]}), _known(LEMURE)])
		_duel._dealt_by = PackedFloat32Array([100.0, 60.0])
		_same(_duel._next_target(true), case[1], "Portata %d, 100 di danno contro 60: puntato" % case[0])
	_new_duel([_known(TALPA, {Stat.REACH: 500.0}), _known(LEMURE, {Stat.REACH: 500.0})])
	_duel._dealt_by = PackedFloat32Array([100.0, 60.0])
	_same(_duel._next_target(true), 0, "tutti lontani: qualcuno viene puntato lo stesso")


func _check_movement() -> void:
	var fast: Dictionary = {Stat.MOVE_SPEED: 150.0}
	_new_duel([_known(TALPA, fast, [_move()]), _fighter(LEMURE, 1, [_move()])])
	_row(0)
	_check(_damages[1] == 28 and _damages[0] == 14 and _notes[1].contains("apre il giro: +40%"), "apre il giro: +40% — %s" % _notes[1])
	_same(_use(0, 1), 28, "e il colpo lo fa")
	_new_duel([_known(TALPA, fast, [_move()]), _fighter(LEMURE, 1, [_move()])])
	_use(1, 1)
	_row(0)
	_check(_damages[1] == 20 and not _notes[1].contains("apre"), "per secondo: niente")
	_new_duel([_known(TALPA, {Stat.MOVE_SPEED: 20.0}, [_move()])])
	_row(0)
	_same(_damages[1], 20, "chi è lento non perde niente")
	_new_duel([_known(TALPA, {Stat.MOVE_SPEED: 900.0}, [_move()])])
	_row(0)
	_same(_damages[1], roundi(20.0 * (1.0 + CONFIG.opener_max)), "e c'è un massimo")
	# Se non ferisce, è più forte quello che fa; se ferisce no.
	_new_duel([_known(TALPA, fast, [_gives(Kind.HEAL, {"amount": 0.2})]), _fighter(LEMURE)])
	_duel._tamer_hp = 10
	_row(0)
	_check(_notes[1].contains("apre il giro: +40%"), "la carta di una cura lo dice — %s" % _notes[1])
	_use(0, 1, 0)
	_same(_duel._tamer_hp, 38, "cura del 20%: 28 per primo")
	_new_duel([_known(TALPA, fast, [_state_move(S.BURN)])])
	_use(0, 1)
	_same(_only_ticks(), 6, "una mossa che ferisce lascia la bruciatura di sempre")
	# Vale anche per quello che la mossa fa dopo.
	var late: TechniqueData = _move(20.0, {"effects": [_effect(Kind.LINGER, {"damage": 10.0, "turns": 1})] as Array[DuelMoveEffect]})
	_new_duel([_known(TALPA, fast, [late])])
	_use(0, 1)
	_same(_next_round(), 14, "e quello che resta in campo tiene la sua forza")


# Con statistiche altissime, ogni mossa fa quello che la carta dice.
func _check_every_stat() -> void:
	var high: Dictionary = {}
	for stat: int in MonsterData.Stat.size():
		high[stat] = 130.0
	var wrong: PackedStringArray = []
	var moves: Dictionary = _all_moves()
	for title: String in moves:
		for floored: bool in [false, true]:
			_new_duel([_known(TARTARUGA, high, [moves[title]], 3), _fighter(LEMURE)])
			_duel._moves.flowers = 1  # Lion's Tooth ne vuole uno.
			_duel._down = floored
			_row(0)
			var promised: int = _damages[1]
			var data: DuelMoveData = (moves[title] as TechniqueData).duel
			if data.delayed or data.hits > 1 or promised <= 0:
				continue
			_select(0)
			_duel.on_action_chosen(1)
			if _duel._state == DuelSystem._State.TARGETING:
				_duel.on_support_target_chosen(2 if data.effect_of(Kind.HONE) != null else 0)
			var first: Array = _all("action_resolved")
			if first.is_empty() or absi((first[0] as Array)[3] - promised) > 1:
				wrong.append("%s: carta %d, colpo %s" % [title, promised, first])
	for line: String in wrong:
		print("     ", line)
	_same(wrong.size(), 0, "tutte le mosse, in piedi e a terra: la carta dice il vero; sbagliate")


func _check_grown() -> void:
	var practice: DuelSetup = load("res://data/duel/prova_classi.tres")
	_check(practice.level > 0, "il duello di prova ha un livello")
	var grown: DuelSetup = practice.grown(CONFIG.wide_stats)
	for fighter: DuelFighter in grown.fighters:
		var all: float = 0.0
		for value: float in fighter.values:
			all += value
		_check(fighter.values.size() == MonsterData.Stat.size() and all > 700.0 and fighter.max_life > 0.0, "%s: %d punti in tutto, Potenza x%.2f, vita %d" % [fighter.monster.name_at(fighter.stage - 1), roundi(all), fighter.power_multiplier, roundi(fighter.max_life)])
	_check((practice.fighters[0] as DuelFighter).values.is_empty(), "i dati della squadra non si toccano")

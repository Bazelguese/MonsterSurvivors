extends Control
## L'equilibrio del duello col boss (docs/MOSSE_DUELLO.md, sezione 8):
## scenes/tests/test_duel_balance.tscn. Gioca tanti duelli senza schermo, con
## squadre e mosse a caso, e scrive quanti giri durano, quanti se ne vincono e
## qual è il colpo più grosso. Non ha un "giusto": serve a scegliere i numeri.
## Opzioni dopo "--": --duels=N (per ogni modo di difendersi), --boss-hp=N,
## --power=X (Potenza di tutti), --seed=N, --quit-at-end.

const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const ALL_OUT: AllOutConfig = preload("res://data/config/all_out.tres")
const BOSS: BossData = preload("res://data/bosses/rampasso.tres")
const LINES: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "talpa_geode", "lumaca_felce", "colibri_vortice", "lemure", "tartaruga_cyborg", "tasso_occhi"]
const STEP: float = 0.04
const MAX_ROUNDS: int = 40
const MOVES_EACH: int = 4

var _duels: int = 60
var _power: float = 2.0
var _boss_hp: float = BOSS.max_hp
var _duel: DuelSystem
## L'ultima offerta.
var _fighter: int = 0
var _damages: PackedInt32Array = []
var _usable: PackedByteArray = []
var _roles: PackedInt32Array = []
var _closes: PackedByteArray = []
var _targets: PackedByteArray = []
var _rings: PackedFloat32Array = []
var _hp: int = 0
var _action_hp: int = 0
var _biggest: int = 0
var _biggest_name: String = ""
## Il colpo più grosso di ogni mossa, su tutti i duelli.
var _best_of: Dictionary = {}
var _uses_of: Dictionary = {}
var _names: PackedStringArray = []


func _ready() -> void:
	seed(1)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--duels="):
			_duels = arg.trim_prefix("--duels=").to_int()
		elif arg.begins_with("--boss-hp="):
			_boss_hp = arg.trim_prefix("--boss-hp=").to_float()
		elif arg.begins_with("--power="):
			_power = arg.trim_prefix("--power=").to_float()
		elif arg.begins_with("--seed="):
			seed(arg.trim_prefix("--seed=").to_int())
	print("Equilibrio: boss %d di vita, Potenza %.2f, %d duelli per riga" % [roundi(_boss_hp), _power, _duels])
	# [nome, quanto para, quanto schiva]
	for way: Array in [["non si difende", 0.0, 0.0], ["schiva metà dei colpi", 0.0, 0.5], ["schiva quasi tutto", 0.0, 0.9], ["para metà dei colpi", 0.5, 0.0], ["para quasi tutto", 0.9, 0.0]]:
		_play_many(way[0], way[1], way[2])
	var names: Array = _best_of.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _best_of[a] > _best_of[b])
	print("Colpi più grossi (in parte della vita del boss):")
	for k: int in mini(12, names.size()):
		print("  %s: %d (%.0f%%)" % [names[k], _best_of[names[k]], 100.0 * _best_of[names[k]] / _boss_hp])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit()


func _play_many(title: String, parry: float, dodge: float) -> void:
	var rounds: PackedInt32Array = []
	var lost_rounds: PackedInt32Array = []
	var wins: int = 0
	for k: int in _duels:
		var won: bool = _play(parry, dodge)
		if won:
			wins += 1
			rounds.append(_duel._round)
		else:
			lost_rounds.append(_duel._round)
	rounds.sort()
	lost_rounds.sort()
	print("  %s: vinti %d%%, giri per vincere %s, giri quando si perde %s" % [title, roundi(100.0 * wins / _duels), _spread(rounds), _spread(lost_rounds)])


# Il quarto più corto, il mezzo e il quarto più lungo.
func _spread(values: PackedInt32Array) -> String:
	if values.is_empty():
		return "-"
	return "%d / %d / %d" % [values[values.size() / 4], values[values.size() / 2], values[values.size() * 3 / 4]]


func _play(parry: float, dodge: float) -> bool:
	if _duel != null:
		_duel.free()
	var boss: BossData = BOSS.duplicate() as BossData
	boss.max_hp = _boss_hp
	_duel = DuelSystem.new()
	_duel.config = CONFIG
	_duel.chart = CHART
	_duel.boss = boss
	_duel.all_out = ALL_OUT
	add_child(_duel)
	_duel.set_process(false)
	_rings.clear()
	_duel.choice_marks_offered.connect(func(roles: PackedInt32Array, closes: PackedByteArray) -> void:
		_roles = roles
		_closes = closes)
	_duel.choices_offered.connect(func(fighter: int, names: PackedStringArray, _e: Array[TypeData], _c: PackedFloat32Array, damages: PackedInt32Array, _m: PackedInt32Array, usable: PackedByteArray, _r: PackedStringArray, _n: PackedStringArray) -> void:
		_fighter = fighter
		_names = names
		_damages = damages
		_usable = usable)
	_duel.support_targets_offered.connect(func(_f: int, _c: int, _n: PackedStringArray, usable: PackedByteArray) -> void: _targets = usable)
	_duel.hit_incoming.connect(func(_h: int, seconds: float, _c: Color) -> void: _rings.append(seconds))
	_duel.action_resolved.connect(func(who: int, choice: int, _e: TypeData, damage: int, _m: int) -> void:
		var moves: Array[TechniqueData] = _duel._setup.fighters[who].moves
		if choice > 0 and choice <= moves.size():
			var title: String = moves[choice - 1].display_name
			_best_of[title] = maxi(_best_of.get(title, 0) as int, damage))
	_duel.start(_squad())
	var guard: int = 0
	while not _duel.is_over() and _duel._round <= MAX_ROUNDS:
		guard += 1
		if guard > 200000:
			push_error("Duello fermo: stato %d, giro %d, voci %s" % [_duel._state, _duel._round, _names])
			break
		match _duel._state:
			DuelSystem._State.CHOOSING:
				_choose()
			DuelSystem._State.TARGETING:
				_duel.on_support_target_chosen(_target())
			_:
				_tick(parry, dodge)
	return _duel._boss_hp <= 0


func _tick(parry: float, dodge: float) -> void:
	for i: int in _rings.size():
		_rings[i] -= STEP
	if not _rings.is_empty() and _rings[0] <= STEP:
		_rings.remove_at(0)
		var luck: float = randf()
		if luck < parry:
			_duel.on_parry_pressed()
		elif luck < parry + dodge:
			_duel.on_dodge_pressed()
	_duel.advance(STEP)


# Tre linee a caso, allo stadio 3, con le loro mosse (quelle che nel gioco
# possono avere), Focus e carica di fine partita.
func _squad() -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	var pool: Array = Array(LINES)
	pool.shuffle()
	var fighters: Array[DuelFighter] = []
	for k: int in 3:
		var fighter: DuelFighter = DuelFighter.new()
		fighter.monster = load("res://data/monsters/%s.tres" % pool[k])
		fighter.stage = 3
		fighter.power_multiplier = _power
		fighter.line_share = randf_range(0.0, 0.6)
		fighter.moves = _moves_of(fighter.monster)
		fighters.append(fighter)
	setup.fighters = fighters
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = 60.0
	setup.all_out_charge = 40.0
	return setup


func _moves_of(monster: MonsterData) -> Array[TechniqueData]:
	var pool: Array[TechniqueData] = []
	for entries: Variant in [monster.start_moves, monster.level_moves, monster.goal_moves]:
		for entry: MoveEntry in entries:
			if entry.move != null and not pool.has(entry.move):
				pool.append(entry.move)
	pool.shuffle()
	# Prima le firme, che nel gioco ci sono sempre e non si tolgono.
	var signatures: Array[TechniqueData] = monster.signature_moves_at(2)
	pool = pool.filter(func(move: TechniqueData) -> bool: return not signatures.has(move))
	signatures.append_array(pool)
	pool = signatures
	var out: Array[TechniqueData] = []
	for move: TechniqueData in pool:
		if out.size() >= MOVES_EACH:
			break
		var held: TechniqueData = move.duplicate() as TechniqueData
		held.origin = move
		held.type = move.element_in(monster, 2)
		out.append(held)
	return out


# Come una persona attenta ma non perfetta: prima guarda se qualcuno chiude;
# poi spende il Focus, preparando chi può preparare.
func _choose() -> void:
	if _duel._charge >= _duel.all_out.charge_max:
		_duel.on_all_out_chosen()
		return
	var best_fighter: int = -1
	var best_choice: int = 0
	var best: float = -1.0
	for k: int in 3:
		for choice: int in _usable.size():
			if _usable[choice] == 0:
				continue
			var score: float = _damages[choice] + randf_range(0.0, 12.0)
			if choice > 0 and choice < _roles.size():
				if _closes[choice] == 1:
					score += 60.0
				elif _roles[choice] == DuelMoveData.Role.PREPARE:
					score += 35.0
				elif _roles[choice] == DuelMoveData.Role.CLOSE:
					score -= 15.0
			if score > best:
				best = score
				best_fighter = _fighter
				best_choice = choice
		_duel.on_fighter_selected(1)
	for k: int in 3:
		if _fighter == best_fighter:
			break
		_duel.on_fighter_selected(1)
	var title: String = _names[best_choice]
	_uses_of[title] = (_uses_of.get(title, 0) as int) + 1
	_duel.on_action_chosen(best_choice)


func _target() -> int:
	for i: int in range(1, _targets.size() - 1):
		if _targets[i] == 1 and _duel.is_fighter_down(i - 1):
			return i
	return maxi(_targets.find(1), 0)

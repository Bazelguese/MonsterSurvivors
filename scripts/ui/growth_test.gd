extends Node
## Prova delle dieci statistiche e della crescita (sistema nuovo, passi N2 e N3
## di docs/PIANO_NUOVO_SISTEMA.md): scenes/tests/test_growth.tscn. I dati, i
## punti di ogni livello, lo stesso furetto cresciuto in due modi, le strade,
## l'Affinità su mosse, stati e reazioni, e che con l'interruttore spento tutto
## resti com'era.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --table         scrive le statistiche degli 8 mostri livello per livello

const WIDE: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")
const OLD: MonsterStatsConfig = preload("res://data/config/monster_stats.tres")
const SQUAD: PackedScene = preload("res://scenes/squad.tscn")
const S = MonsterData.Stat
const NAMES: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "talpa_geode", "lumaca_felce", "colibri_vortice", "lemure", "tartaruga_cyborg", "tasso_occhi"]
const FERRET: int = 0
const JELLY: int = 1

var _checks: int = 0
var _failed: int = 0
var _group: String = ""
var _all: Array[MonsterData] = []

@onready var _horde: Horde = $Horde


func _ready() -> void:
	for n: String in NAMES:
		_all.append(load("res://data/monsters/%s.tres" % n) as MonsterData)
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	_data()
	_level_points()
	_two_ferrets()
	_wiki_ferrets()
	_paths()
	_medusa()
	_recruit()
	_affinity_moves()
	_old_rules()
	_states()
	_reactions()
	_evolution()
	_debug_key()
	if OS.get_cmdline_user_args().has("--table"):
		_table()
	print("Statistiche e crescita: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s: %s%s" % ["[ok]" if ok else "[NO]", _group, what, "" if str(detail) == "" else " (%s)" % str(detail)])


func _near(got: float, wanted: float, what: String) -> void:
	_check(absf(got - wanted) <= 0.002 * maxf(1.0, absf(wanted)), what, "%.3f, atteso %.3f" % [got, wanted])


# Maiusc+L: un livello a tutti; L da solo non li tocca (è il livello della squadra).
func _debug_key() -> void:
	_group = "Maiusc+L"
	var levels: MonsterLevels = MonsterLevels.new()
	levels.config = load("res://data/config/monster_levels.tres") as MonsterLevelsConfig
	add_child(levels)
	levels.on_techniques_ready([], [], PackedInt32Array([0, 1, 2]))
	for shift: bool in [false, true]:
		var press: InputEventKey = InputEventKey.new()
		press.physical_keycode = KEY_L
		press.shift_pressed = shift
		press.pressed = true
		levels._unhandled_input(press)
		var wanted: int = 2 if shift else 1
		_check(levels.level_of(0) == wanted and levels.level_of(2) == wanted, "col Maiusc sale di uno" if shift else "senza, resta dov'è", levels.level_of(0))
	levels.queue_free()


# Una squadra vera, da sola: questi mostri con queste mosse d'inizio.
func _squad_of(list: Array[MonsterData], moves: Array = [], rules: MonsterStatsConfig = WIDE) -> Squad:
	var squad: Squad = SQUAD.instantiate() as Squad
	squad.wait_for_choice = true
	squad.stats_config = rules
	add_child(squad)
	squad.set_process(false)
	if not moves.is_empty():
		squad.on_start_moves_chosen(moves)
	squad.on_squad_chosen(list)
	return squad


func _drop(squad: Squad) -> void:
	remove_child(squad)
	squad.free()


func _data() -> void:
	_group = "Dati"
	_check(WIDE.wide_scale and not OLD.wide_scale, "l'interruttore è acceso solo nel file della partita")
	for data: MonsterData in _all:
		_check(data.values != null and data.values.total() == 500, "%s: dieci valori, 500 in tutto" % data.name_at(0), data.values.total() if data.values != null else "senza")
	_check(WIDE.paths.size() == 5 and WIDE.paths_offered == 3, "cinque strade, tre offerte")
	var covered: Dictionary = {}
	for path: GrowthPathData in WIDE.paths:
		covered[path.stat_a] = true
		covered[path.stat_b] = true
	_check(covered.size() == MonsterData.STAT_NAMES.size(), "ogni statistica sta in una strada sola")
	_check(MonsterData.STAT_NAMES.size() == 10 and MonsterData.STAT_EFFECTS.size() == 10 and MonsterData.STAT_ORDER.size() == 10, "dieci nomi, dieci frasi")
	_near(WIDE.multiplier_at(50.0), 1.0, "chi ha 50 fa quello che è scritto")
	_near(WIDE.multiplier_at(75.0), 1.25, "chi ha 75 fa il 25% in più")
	_near(WIDE.multiplier_at(30.0), 0.8, "chi ha 30 il 20% in meno")


func _level_points() -> void:
	_group = "Un livello"
	var ferret: MonsterData = _all[FERRET]
	var points: PackedFloat32Array = WIDE.points_of_level(ferret, [S.POWER, S.AREA, S.AFFINITY, S.REACH], 4)
	_check(_sum(points) == 25.0 and points[S.POWER] == 4.0 and points[S.MOVE_SPEED] == 4.0 and points[S.LIFE] == 1.0, "quattro mosse diverse: 25 punti, 4 alle allenate e all'indole", points)
	points = WIDE.points_of_level(ferret, [S.POWER, S.POWER, S.POWER, S.AREA], 4)
	_check(points[S.POWER] == 7.0 and _sum(points) == 22.0, "tre mosse uguali: ne contano due", points)
	points = WIDE.points_of_level(ferret, [S.POWER], 4)
	_check(points[S.MOVE_SPEED] == 10.0 and points[S.POWER] == 4.0, "i posti vuoti allenano l'indole, al massimo due volte", points)


func _sum(points: PackedFloat32Array) -> float:
	var total: float = 0.0
	for amount: float in points:
		total += amount
	return total


# Lo stesso furetto, stessa indole e stesso livello, con mosse diverse.
func _two_ferrets() -> void:
	_group = "Due furetti"
	var ferret: MonsterData = _all[FERRET]
	var known: Array[TechniqueData] = []
	for entry: MoveEntry in ferret.start_moves:
		known.append(entry.move)
	var by_stat: Dictionary = {}
	for move: TechniqueData in known:
		by_stat[move.trains] = by_stat.get(move.trains, []) + [move.display_name]
	print("    mosse d'inizio del furetto: %s" % str(by_stat))
	var squad: Squad = _squad_of([ferret, ferret], [known.slice(0, 2), known.slice(known.size() - 2)])
	for who: int in 2:
		squad.on_monster_level_changed(who, 14, 0.0, 1.0)
		squad.set_stage(who, 1)
	var different: int = 0
	for stat: int in 10:
		different += int(absf(squad._stat_value(0, stat) - squad._stat_value(1, stat)) > 20.0)
	_check(different >= 2, "al livello 14 almeno due statistiche sono lontane più di 20 punti", _values_text(squad, 0) + " | " + _values_text(squad, 1))
	_near(squad._stat_value(0, S.MAGIC_DEFENSE), 25.0 + 13.0 + 10.0 + (25.0 if WIDE.path_of_nature(ferret).has(S.MAGIC_DEFENSE) else 0.0) + 13.0 * 3.0 * _trained(squad, 0, S.MAGIC_DEFENSE), "Difesa magica: partenza, un punto a livello, lo stadio")
	# Cambiare mossa cambia solo i livelli dopo.
	var before: float = squad._stat_value(0, S.POWER)
	squad._technique_sources[squad._technique_owner.find(0)] = _move_that_trains(S.LIFE)
	_near(squad._stat_value(0, S.POWER), before, "i punti presi restano se si cambia mossa")
	var life: float = squad._stat_value(0, S.LIFE)
	squad.on_monster_level_changed(0, 15, 0.0, 1.0)
	_check(squad._stat_value(0, S.LIFE) >= life + 4.0, "la mossa nuova allena dal livello dopo", squad._stat_value(0, S.LIFE) - life)
	_drop(squad)


# I due furetti da provare in partita, coi numeri scritti nella wiki: livello 5,
# stadio 2, tre mosse (la firma Riposte e le due d'inizio) e un posto vuoto.
func _wiki_ferrets() -> void:
	_group = "I due della wiki"
	var ferret: MonsterData = _all[FERRET]
	var moves: Dictionary = {}
	for entry: MoveEntry in ferret.start_moves:
		moves[entry.move.display_name] = entry.move
	var fast: Array[TechniqueData] = [moves["Blaze Trail"], moves["Flame Lance"]]
	var steady: Array[TechniqueData] = [moves["Flare"], moves["Whiplash"]]
	var squad: Squad = _squad_of([ferret, ferret], [fast, steady])
	var paths: Array[GrowthPathData] = [load("res://data/growth_paths/zanna.tres"), load("res://data/growth_paths/occhio.tres")]
	for who: int in 2:
		squad.on_monster_level_changed(who, 5, 0.0, 1.0)
		squad.on_path_chosen(who, 1, paths[who])
		squad.set_stage(who, 1)
	for row: Array in [[0, S.POWER, 99.0], [0, S.MOVE_SPEED, 170.0], [0, S.COOLDOWN, 64.0], [1, S.POWER, 74.0], [1, S.MOVE_SPEED, 133.0], [1, S.COOLDOWN, 113.0]]:
		_near(squad._stat_value(row[0], row[1]), row[2], "%s, %s" % [["Blaze Trail, Flame Lance e Zanna", "Flare, Whiplash e Occhio"][row[0]], MonsterData.STAT_NAMES[row[1]]])
	_drop(squad)


func _trained(squad: Squad, who: int, stat: int) -> int:
	var times: int = 0
	for slot: int in squad._technique_sources.size():
		if squad._technique_owner[slot] == who and squad._technique_sources[slot].trains == stat:
			times += 1
	return mini(times, WIDE.training_same_max)


func _values_text(squad: Squad, who: int) -> String:
	var parts: PackedStringArray = []
	for stat: int in MonsterData.STAT_ORDER:
		parts.append("%s %d" % [MonsterData.STAT_NAMES[stat], roundi(squad._stat_value(who, stat as MonsterData.Stat))])
	return ", ".join(parts)


func _move_that_trains(stat: int) -> TechniqueData:
	for data: MonsterData in _all:
		for entry: MoveEntry in data.start_moves:
			if entry.move != null and entry.move.trains == stat:
				return entry.move
	return null


func _paths() -> void:
	_group = "Strade"
	var squad: Squad = _squad_of([_all[FERRET]])
	var seen: Array = []
	squad.monster_values_changed.connect(func(_who: int, values: PackedFloat32Array) -> void: seen.append(values))
	var start: PackedFloat32Array = PackedFloat32Array()
	for stat: int in 10:
		start.append(squad._stat_value(0, stat))
	squad.on_path_chosen(0, 1, _path("Soffio"))
	squad.on_stage_change_requested(0, 1, null)
	_near(squad._stat_value(0, S.AFFINITY), start[S.AFFINITY] + 35.0, "Soffio: Affinità +10 e +25")
	_near(squad._stat_value(0, S.AREA), start[S.AREA] + 35.0, "Soffio: Area +10 e +25")
	_near(squad._stat_value(0, S.POWER), start[S.POWER] + 10.0, "Soffio: Potenza solo +10")
	_check(not seen.is_empty() and is_equal_approx(seen[-1][S.AREA], start[S.AREA] + 35.0), "la schermata e la scheda lo sanno")
	squad.on_path_chosen(0, 2, _path("Zanna"))
	squad.on_stage_change_requested(0, 2, null)
	_near(squad._stat_value(0, S.AFFINITY), start[S.AFFINITY] + 45.0, "la strada di prima resta")
	_near(squad._stat_value(0, S.POWER), start[S.POWER] + 45.0, "e quella nuova si aggiunge")
	_drop(squad)


func _path(title: String) -> GrowthPathData:
	for path: GrowthPathData in WIDE.paths:
		if path.display_name == title:
			return path
	return null


func _medusa() -> void:
	_group = "Medusa"
	var squad: Squad = _squad_of([_all[JELLY]])
	squad.on_path_chosen(0, 1, _path("Guscio"))
	squad.set_stage(0, 1)
	var high: float = squad._stat_value(0, S.DEFENSE)
	squad.set_stage(0, 0)
	_near(squad._stat_value(0, S.DEFENSE), high - 35.0, "tornata polipo perde quello che dava lo stadio")
	squad.set_stage(0, 1)
	_near(squad._stat_value(0, S.DEFENSE), high, "ricresciuta riprende la sua strada")
	_drop(squad)


func _recruit() -> void:
	_group = "Reclutato"
	var squad: Squad = _squad_of([_all[FERRET]])
	squad.replace_monster(0, _all[7], 8, null)
	var trained: PackedInt32Array = PackedInt32Array()
	for slot: int in squad._technique_sources.size():
		trained.append(squad._technique_sources[slot].trains)
	var points: PackedFloat32Array = WIDE.points_of_level(_all[7], trained, squad.config.move_slots)
	_near(squad._stat_value(0, S.ATTACK_SPEED), 90.0 + 7.0 * points[S.ATTACK_SPEED], "arriva al livello 8 già allenato dalle sue mosse")
	squad.set_stage(0, 1)
	_check(squad._stat_value(0, S.LIFE) >= 75.0 + 7.0 + 35.0, "per lo stadio già passato prende la strada della sua indole", _values_text(squad, 0))
	_drop(squad)


func _affinity_moves() -> void:
	_group = "Affinità sulle mosse"
	var squad: Squad = _squad_of([_all[JELLY]])
	var base: TechniqueData = TechniqueData.new()
	base.heal_fraction = 0.1
	base.barrier_life = 50.0
	base.boost_multiplier = 1.4
	base.guard_share = 0.5
	base.stun_seconds = 2.0
	base.knockback_distance = 3.0
	var live: TechniqueData = base.duplicate() as TechniqueData
	squad._apply_affinity(base, live, 1.5, 0)
	_near(live.heal_fraction, 0.15, "cura +50%")
	_near(live.barrier_life, 75.0, "barriera +50%")
	_near(live.boost_multiplier, 1.6, "potenziamento: cresce la parte in più")
	_near(live.guard_share, 1.0 - pow(0.5, 1.5), "protezione parziale: sale ma non arriva a tutto")
	_near(live.stun_seconds, 3.0, "stordisce più a lungo")
	_near(live.knockback_distance, 4.5, "spinge più lontano")
	squad._apply_affinity(base, live, 5.0, 0)
	_near(live.stun_seconds, 4.0, "il blocco al massimo raddoppia")
	_near(live.knockback_distance, 6.0, "la spinta anche")
	base.guard_share = 1.0
	base.effect = TechniqueData.Effect.SHIELD
	base.duration = 2.0
	squad._apply_affinity(base, live, 1.5, 0)
	_near(live.duration, 3.0, "uno scudo che para tutto dura di più")
	_drop(squad)
	# La stessa bruciatura con Potenza e Affinità diverse.
	var burn: TechniqueData = TechniqueData.new()
	burn.type = load("res://data/types/fire.tres")
	burn.damage = 10.0
	burn.affinity = 1.6
	burn.affinity_time = 1.6
	var strong: AttackInfo = AttackInfo.new(10.0, burn.type, true)
	burn.fill_states(strong)
	burn.affinity = 1.0
	burn.affinity_time = 1.0
	var plain: AttackInfo = AttackInfo.new(10.0, burn.type, true)
	burn.fill_states(plain)
	_near(strong.burn_damage_per_second, plain.burn_damage_per_second * 1.6, "la bruciatura cresce con l'Affinità")
	_near(strong.burn_seconds, plain.burn_seconds, "ma non dura di più")
	_check(strong.damage == plain.damage, "il danno del colpo non cambia")


# Con l'interruttore spento: gli stessi conti di prima.
func _old_rules() -> void:
	_group = "Spento"
	var squad: Squad = _squad_of([_all[FERRET]], [], OLD)
	squad.on_monster_level_changed(0, 5, 0.0, 1.0)
	squad.on_path_chosen(0, 1, _path("Zanna"))
	squad.set_stage(0, 1)
	var data: MonsterData = _all[FERRET]
	for stat: int in 9:
		var main: bool = stat == data.growth_main_a or stat == data.growth_main_b
		var wanted: float = OLD.scale_multipliers[data.stat_value(stat)] * (1.0 + (0.06 if main else 0.02) * 4.0 + 0.2)
		if absf(squad._stat_multiplier(0, stat) - wanted) > 0.001:
			_check(false, MonsterData.STAT_NAMES[stat], "%.3f, atteso %.3f" % [squad._stat_multiplier(0, stat), wanted])
	_near(squad._stat_multiplier(0, S.AFFINITY), 1.0, "l'Affinità non fa niente")
	_drop(squad)


# --- Nell'orda ----------------------------------------------------------------------

func _enemy(at: Vector2) -> int:
	_horde.spawn(1, 0)
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	return i


func _hit(at: Vector2, element: String, affinity: float, damage: float = 1.0) -> void:
	var type: TypeData = load("res://data/types/%s.tres" % element)
	var move: TechniqueData = TechniqueData.new()
	move.type = type
	move.affinity = affinity
	move.affinity_time = WIDE.time_factor(affinity)
	var attack: AttackInfo = AttackInfo.new(damage, type, false)
	attack.leaves_mark = true
	attack.can_react = true
	move.fill_states(attack)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, attack)


func _states() -> void:
	_group = "Stati"
	_horde.on_ground_view_changed(PackedVector2Array([Vector2(-40.0, -40.0), Vector2(40.0, -40.0), Vector2(40.0, 40.0), Vector2(-40.0, 40.0)]))
	var a: int = _enemy(Vector2(10.0, 0.0))
	var b: int = _enemy(Vector2(14.0, 0.0))
	_hit(_horde._pos[a], "water", 1.0)
	_hit(_horde._pos[b], "water", 1.5)
	_check(_horde._slow_factor[b] < _horde._slow_factor[a] and _horde._slow_factor[b] > 0.0, "rallenta di più, mai del tutto", "%.2f contro %.2f" % [_horde._slow_factor[b], _horde._slow_factor[a]])
	_near(_horde._slow_left[b], _horde._slow_left[a], "ma per lo stesso tempo")
	var c: int = _enemy(Vector2(18.0, 0.0))
	var d: int = _enemy(Vector2(22.0, 0.0))
	_hit(_horde._pos[c], "corruption", 1.0)
	_hit(_horde._pos[d], "corruption", 1.5)
	_near(_horde._taken_multiplier(d) - 1.0, (_horde._taken_multiplier(c) - 1.0) * 1.5, "corrotto: il danno in più cresce della metà")
	_near(_horde._corrupt_left[d], _horde._corrupt_left[c], "e dura uguale")
	var e: int = _enemy(Vector2(26.0, 0.0))
	var f: int = _enemy(Vector2(30.0, 0.0))
	_hit(_horde._pos[e], "lightning", 1.0)
	_hit(_horde._pos[f], "lightning", 1.5)
	var discharge: float = _horde._charge_damage
	var before: PackedFloat32Array = [_horde._hp[e], _horde._hp[f]]
	_hit(_horde._pos[e], "lightning", 1.0, 1.0)
	_hit(_horde._pos[f], "lightning", 1.0, 1.0)
	_near((before[1] - _horde._hp[f]) - (before[0] - _horde._hp[e]), discharge * 0.5, "la scarica del carico fa la metà in più")


func _reactions() -> void:
	_group = "Reazioni"
	var blast: ReactionData = load("res://data/reactions/detonazione.tres")
	_check(blast.scaled(1.0, 1.0) == blast, "con Affinità medie la reazione è quella di sempre")
	var strong: ReactionData = blast.scaled(1.5, 1.5)
	_near(strong.detonation_damage, blast.detonation_damage * 1.5, "danno della metà in più")
	_check(strong.original == blast and blast.scaled(1.2, 1.0) != blast, "sa da quale viene, e il file non cambia")
	for name_of: String in ReactionData.STRONGER + ReactionData.LONGER:
		if not name_of in blast:
			_check(false, "il campo %s esiste" % name_of)
	var a: int = _enemy(Vector2(-10.0, 0.0))
	_hit(_horde._pos[a], "fire", 1.8)
	var attack: AttackInfo = AttackInfo.new(1.0, load("res://data/types/water.tres"), false)
	attack.affinity = 1.2
	var paired: ReactionData = _horde._paired(blast, [a], attack)
	_near(paired.strength, 1.5, "la via di mezzo fra chi ha lasciato il segno e chi colpisce")


func _evolution() -> void:
	_group = "Scelta"
	var system: EvolutionSystem = EvolutionSystem.new()
	system.stats_config = WIDE
	var offered: Array = []
	var chosen: Array = []
	var order: PackedStringArray = PackedStringArray()
	system.paths_offered.connect(func(paths: Array[GrowthPathData]) -> void: offered.append(paths))
	system.path_chosen.connect(func(who: int, stage: int, path: GrowthPathData) -> void:
		chosen.append([who, stage, path])
		order.append("strada"))
	system.stage_change_requested.connect(func(_w: int, _s: int, _p: PassiveData) -> void: order.append("stadio"))
	add_child(system)
	system.set_process(false)
	var jelly: Array[MonsterData] = [_all[JELLY]]
	var none: Array[TechniqueData] = []
	system.on_techniques_ready(none, jelly, PackedInt32Array([0]))
	system.on_stage_ensured(0, 1, "prova")
	system._try_start()
	_check(offered.size() == 1 and offered[0].size() == 3 and offered[0][0] != offered[0][1] and offered[0][1] != offered[0][2] and offered[0][0] != offered[0][2], "tre strade diverse fra le cinque")
	var second: GrowthPathData = offered[0][1]
	system.on_path_picked(1)
	system.on_passive_picked(0)
	_check(chosen.size() == 1 and chosen[0] == [0, 1, second] and order == PackedStringArray(["strada", "stadio"]), "la strada scelta arriva alla squadra prima dello stadio", order)
	system.on_tamer_saved(0, 0, 0.5)
	system.on_stage_ensured(0, 1, "ricresce")
	system._try_start()
	_check(offered.size() == 2 and offered[1].is_empty(), "la medusa che ricresce non sceglie di nuovo")
	system.on_passive_picked(0)
	_check(chosen.size() == 1, "e tiene la sua")
	system.queue_free()


func _table() -> void:
	for data: MonsterData in _all:
		var squad: Squad = _squad_of([data])
		print("%s (%s)" % [data.name_at(0), TechniqueInfo.nature_line(data)])
		for level: int in [1, 5, 10, 14, 20]:
			squad.on_monster_level_changed(0, level, 0.0, 1.0)
			squad.set_stage(0, 0 if level < 5 else 1 if level < 12 else 2)
			var total: float = 0.0
			for stat: int in 10:
				total += squad._stat_value(0, stat)
			print("  livello %d: %s · in tutto %d" % [level, _values_text(squad, 0), roundi(total)])
		_drop(squad)

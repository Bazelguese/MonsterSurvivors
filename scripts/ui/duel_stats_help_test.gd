extends "res://scripts/ui/duel_guard_test.gd"
## Prova delle dieci statistiche nel turno del boss (docs/DESIGN.md, "Le dieci
## statistiche"): interventi più forti, chi ha già agito, chi schiva di striscio, quello
## che resta per l'attacco dopo. scenes/tests/test_duel_stats_help.tscn; il turno del
## giocatore lo prova test_duel_stats.tscn.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Striscio solo i gruppi che cominciano così

const Stat = MonsterData.Stat
const CONFIG_WIDE: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")

## Le statistiche di chi interviene (mostro 0) e del bersaglio (mostro 1).
var _helper_stats: Dictionary = {}
var _target_stats: Dictionary = {}


func _ready() -> void:
	# Qui di solito chi interviene è rimasto fermo: "ha agito" lo dice ogni caso.
	_moved = PackedByteArray([0, 0, 0])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Media", _check_average)
	_group("Affinità", _check_affinity)
	_group("Forza", _check_help_strength)
	_group("Striscio", _check_graze)
	_group("Area", _check_cover)
	_group("Parole", _check_words)
	_group("Conti", _check_strong_forecasts)
	_group("Medusa", _check_medusa)
	print("Statistiche nel turno del boss: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _new_duel(fighters: Array, hits: int = 2, tweak: Callable = Callable(), types: Array[TypeData] = []) -> void:
	for i: int in fighters.size():
		var values: PackedFloat32Array = []
		values.resize(MonsterData.Stat.size())
		values.fill(50.0)
		var given: Dictionary = [_helper_stats, _target_stats, {}, {}][i]
		for stat: int in given:
			values[stat] = given[stat]
		(fighters[i] as DuelFighter).values = values
	super(fighters, hits, func(config: DuelConfig, boss: BossData) -> void:
		# I colpi restano da 50: quanto è più tosto il boss lo misura test_duel_balance.
		config.stats_monster_hit = PackedFloat32Array()
		if tweak.is_valid():
			tweak.call(config, boss), types)


# Come se il boss puntasse target per la prima volta in questo turno.
func _aim(target: int) -> void:
	super(target)
	_duel._stats.begin_boss_turn()
	_duel._stats.begin_attack(target)


# Prepara un caso con queste statistiche: chi interviene, e il bersaglio.
func _with(helper: Dictionary, target: Dictionary = {}) -> void:
	_helper_stats = helper
	_target_stats = target


# La vita che il mostro 1 perde con la mossa del mostro 0 (0 = nessun intervento), e
# quella promessa.
func _lost(move: String, choice: int = 1, target: int = 2, acted: bool = false) -> Array:
	_case(move, target)
	_duel._acted[0] = int(acted)
	var said: DuelInterventions.Outcome = _duel._help.predict(_duel._help.plan_of(0, choice) if choice > 0 else DuelInterventions.Plan.new())
	var before: PackedFloat32Array = _duel._all_life()
	if choice > 0:
		_help_with(0, choice)
	else:
		_duel.on_action_chosen(0)
		_finish()
	var after: PackedFloat32Array = _duel._all_life()
	var out: Array = []
	for i: int in 3:
		out.append(roundi(before[i] - after[i]))
		var promised: int = (said.losses.get(i, 0) as int) - (said.heals.get(i, 0) as int)
		if absi(promised - out[i]) > 1:
			_check(false, "%s: promesso %d e perso %d (bersaglio %d)" % [move, promised, out[i], i])
	return out


func _check_average() -> void:
	_with({})
	_same(_lost("fire/flare", 0), [0, 0, 100], "nella media: due colpi da 50")
	_same(_lost("fire/flare"), [0, 0, 50], "Flare toglie metà")
	_same(_lost("fire/flare", 1, 2, true), [0, 0, 76], "a metà forza se ha agito")
	_case("fire/flare")
	_check(not _duel._help.rows(0)[1].text.is_empty() and is_zero_approx(_duel._stats.cover(0)), "niente resta per dopo")


func _check_affinity() -> void:
	_with({Stat.AFFINITY: 100.0})
	_same(_lost("fire/flare"), [0, 0, 36], "Affinità 100: di 100 ne passano 35 (18 a colpo)")
	_same(_duel._states.power_of(S.BURN), 1.5, "e la bruciatura è una volta e mezza")
	_same(_lost("body/battering_ram"), [0, 52, 0], "chi si mette in mezzo ne ferma di più")
	_case("earth/rampart")
	_same(_duel._help.predict(_duel._help.plan_of(0, 1)).shields[2], 375, "scudo")
	_case("water/hot_spring")
	_duel._life[1] = 500.0
	_same(_duel._help.predict(_duel._help.plan_of(0, 1)).heals[2], 150, "cura")
	_case("fire/flame_lance")
	_same(_duel._help.plan_of(0, 1).damage, 18, "ma il danno resta: quello è la Potenza")
	_with({Stat.AFFINITY: 1000.0})
	_same(_lost("fire/flare"), [0, 0, 26], "non arriva mai a tutto")


func _check_help_strength() -> void:
	var forces: Array = []
	for value: float in [20.0, 50.0, 100.0, 150.0, 400.0]:
		_with({Stat.ATTACK_SPEED: value})
		_case("fire/flare")
		_duel._acted[0] = 1
		forces.append(snappedf(_duel.help_factor(0), 0.01))
	_same(forces, [0.5, 0.5, 0.65, 0.8, 0.85], "chi ha agito: metà, poi di meno, mai niente")
	_duel._acted[0] = 0
	_same(_duel.help_factor(0), 1.0, "chi è rimasto fermo: tutta")
	_with({Stat.ATTACK_SPEED: 150.0})
	_same(_lost("fire/flare", 1, 2, true), [0, 0, 60], "e il colpo lo sente")


func _check_graze() -> void:
	_with({}, {Stat.MOVE_SPEED: 150.0})
	_same(_lost("fire/flare", 0), [0, 0, 70], "il primo attacco contro di lui: di striscio, −30%")
	_case("fire/flare")
	_check(_duel._help.rows(0)[0].text.contains("di striscio: −30%"), "e la scelta dice perché — %s" % _duel._help.rows(0)[0].text)
	_same(_lost("fire/flare"), [0, 0, 36], "e si somma con chi lo aiuta")
	# Il secondo dello stesso turno lo prende intero.
	_case("fire/flare")
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(1), 930, "primo attacco")
	_duel._stats.begin_attack(2)
	_same(_duel._stats.graze(2), 0.0, "dal secondo in poi: intero")
	_duel._stats.begin_boss_turn()
	_duel._stats.begin_attack(2)
	_same(snappedf(_duel._stats.graze(2), 0.01), 0.3, "nel turno dopo torna")
	# Se si mette davanti a un compagno, no.
	_with({Stat.MOVE_SPEED: 150.0})
	_same(_lost("body/battering_ram"), [0, 66, 0], "chi si mette in mezzo prende il colpo intero")
	_with({}, {Stat.MOVE_SPEED: 150.0})
	_same(_lost("body/battering_ram"), [0, 66, 0], "anche se il puntato era svelto")
	_with({}, {Stat.MOVE_SPEED: 900.0})
	_same(_lost("fire/flare", 0), [0, 0, 50], "al massimo metà")


func _check_cover() -> void:
	for case: Array in [[50.0, 0.0], [100.0, 0.2], [400.0, 0.5]]:
		_with({Stat.AREA: case[0]})
		_case("fire/flare")
		_help_with(0, 1)
		_same(snappedf(_duel._help.next_cut + _duel._help.carried_cut, 0.01), snappedf(0.5 * case[1], 0.01), "Area %d: di −50%% resta il %d%%" % [case[0], roundi(case[1] * 100.0)])
	_with({Stat.AREA: 100.0})
	_case("fire/flare")
	_check(_duel._help.rows(0)[1].text.contains("All'attacco dopo resta −10%"), "la carta lo dice — %s" % _duel._help.rows(0)[1].text)
	_with({Stat.AREA: 400.0})
	_case("body/grapple", 2, 2)
	_help_with(0, 1)
	_same(_duel._help.next_cut + _duel._help.carried_cut, 0.0, "chi resta in mezzo tutto il turno lo fa già")


func _check_words() -> void:
	_with({})
	_case("fire/flare")
	_check(_duel._help.rows(0)[1].text.contains("−50%"), "nella media la frase è quella di sempre — %s" % _duel._help.rows(0)[1].text)
	_with({Stat.AFFINITY: 100.0, Stat.ATTACK_SPEED: 150.0})
	_case("fire/flare")
	_check(_duel._help.rows(0)[1].text.contains("−65%"), "con 100 di Affinità il suo numero vero — %s" % _duel._help.rows(0)[1].text)
	_duel._acted[0] = 1
	var row: DuelInterventions.Row = _duel._help.rows(0)[1]
	_same([row.halved, snappedf(row.force, 0.01)], [true, 0.8], "e a che forza, se ha agito")
	# Ogni frase con una parte che cresce cambia numero: nessuna resta indietro.
	var stuck: PackedStringArray = []
	for move: TechniqueData in _all_moves():
		var path: String = move.resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres")
		_case(path)
		var made: DuelInterventions.Plan = _duel._help.plan_of(0, 1)
		var grows: bool = made.parts.any(func(part: DuelInterventionPart) -> bool: return part.kind in [Kind.CUT, Kind.TAKE, Kind.SHIELD, Kind.HEAL, Kind.TURN_BACK, Kind.STRONGER])
		if grows and _duel._help.rows(0)[1].text == made.data.text:
			stuck.append("%s: %s" % [move.display_name, made.data.text])
	_same(stuck, PackedStringArray(), "tutte le frasi seguono l'Affinità")


# Con statistiche altissime e tutte le mosse: la carta promette quello che succede.
func _check_strong_forecasts() -> void:
	var high: Dictionary = {}
	for stat: int in MonsterData.Stat.size():
		high[stat] = 140.0
	_with(high, high)
	_check_forecasts()


func _check_medusa() -> void:
	_with({Stat.LIFE: 80.0})
	_new_duel([_fighter(MEDUSA, [], 3), _fighter(LEMURE)])
	var before: float = _duel._max_life[0]
	_duel._revert_to_first_stage(0, false)
	_same(roundi(before - _duel._max_life[0]), roundi(CONFIG_WIDE.wide_life(0.2)), "tornata polipo perde i punti dei due stadi")

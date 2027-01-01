extends "res://scripts/ui/duel_passives_test.gd"
## Prova dei frutti dell'attacco base nel duello (docs/superpowers/plans/2026-12-28-frutti-f1-*.md,
## Task 5): scenes/tests/test_duel_fruits.tscn. Sistema vero, senza scena, cogli attrezzi della
## prova delle passive. Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const FRUITS: FruitConfig = preload("res://data/config/fruits.tres")

## Le tacche che dà l'attacco base senza frutti (_check_five).
var _gain: int = 0


func _ready() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Danni", _check_damage)
	_group("Boomerancia", _check_return)
	_group("Orbitangerino", _check_thorns)
	_group("Uvalanga", _check_pips)
	_group("Pomodorosso", _check_burn)
	_group("Fichiodi", _check_toll)
	_group("Susinferno", _check_pool)
	_group("Cinque", _check_five)
	_group("Fuori", _check_untouched)
	_group("Appetito", _check_appetite)
	_group("Riserva", _check_bench)
	_group("Fine", _check_end)
	_group("Partita", _check_photo)
	_group("Segnali", _check_told)
	_group("Spenti", _check_off_same)
	for group: Array in [["Colpetti", _check_hits], ["Kumquattro", _check_fourth], ["Compagni", _check_mates], ["Fantasmango", _check_ghost], ["Mirtilotto", _check_gamble], ["Mangostanco", _check_tired], ["Fila", _check_streak], ["Riserve", _check_stores], ["Distratto", _check_distract], ["Ananascosto", _check_ambush_fruit], ["Avvocado", _check_guard], ["Contatori", _check_tallies], ["Trapera", _check_pierce], ["Ogni due", _check_every_other], ["Dopo", _check_later], ["Coccolpo", _check_downed], ["Semelone", _check_seed], ["Succhiamora", _check_leech], ["Dominespola", _check_lengthen], ["Tamarapido", _check_ready], ["Otto stati", _check_states], ["Ribrezzo", _check_fright], ["Nocciolo", _check_fewer], ["Inchiodurian", _check_lure], ["Corazzucca", _check_shield], ["Melontano", _check_unnoticed], ["Camamelonte", _check_chameleon], ["Macedonia", _check_surprise]]:
		_group(group[0], group[1])
	OS.remove_logger(errors)
	_check(errors.count == 0, "nessun errore di script: %s" % errors.told())
	print("Frutti nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Un mostro coi frutti names ("*" in fondo = maturo), allo stadio 3.
func _full(title: String, names: Array, moves: Array = []) -> DuelFighter:
	var fighter: DuelFighter = _plain(title, moves)
	for name: String in names:
		var fruit: FruitData = load("res://data/fruits/%s.tres" % name.trim_suffix("*"))
		fighter.fruits.append(fruit)
		if name.ends_with("*"):
			fighter.ripe.append(fruit)
	return fighter


# Quanto toglie al boss l'attacco base di chi ha mangiato names.
func _hit_with(names: Array, hurt: bool = false, types: Array[TypeData] = []) -> int:
	_play([_full(FURETTO, names), _plain(TALPA)], "stratega", [], Callable(), types)
	if hurt:
		_duel._life[0] -= 1.0
	var said: int = _card(0, 0)
	_act(0, 0)
	_same(roundi(_boss_lost()), said, "%s: la carta dice il danno che arriva" % [names])
	return said


func _check_damage() -> void:
	var usual: int = _hit_with([])
	_same(usual, 10, "senza frutti l'attacco base fa 10")
	_same(_hit_with(["doppianana"]), 15, "Doppianana: 15")
	_same(_hit_with(["doppianana*"]), 18, "matura: 17,5, che fa 18")
	_same(_hit_with(["cocomerone"]), 20, "Cocomerone a vita piena: 20")
	_same(_hit_with(["cocomerone"], true), 10, "ferito: 10")
	_same(_hit_with(["doppianana", "cocomerone"]), 25, "insieme si sommano")
	var weak: TypeData = null
	for matchup: TypeMatchup in _duel.chart.matchups:
		var element: TypeData = matchup.element
		if _duel.chart.matchup(_fire, [element] as Array[TypeData]) > 0:
			weak = element
	_same(_hit_with(["doppianana"], false, [weak] as Array[TypeData]), roundi(15 * _duel.chart.weakness_multiplier), "contro chi è debole il +5 si moltiplica come il resto")
	# Tanti colpi in un attacco: il +5 una volta sola.
	var many: Array[int] = []
	for names: Array in [[], ["doppianana"]]:
		var fighter: DuelFighter = _full(COLIBRI, names)
		fighter.values = PackedFloat32Array()
		fighter.values.resize(MonsterData.Stat.size())
		fighter.values.fill(50.0)
		fighter.values[MonsterData.Stat.ATTACK_SPEED] = 150.0
		_play([fighter, _plain(TALPA)])
		many.append(_card(0, 0))
		if names.is_empty():
			_check(_duel._stats.base_hits(0) > 1, "un mostro veloce dà %d colpi" % _duel._stats.base_hits(0))
	_same(many[1] - many[0], 5, "e il +5 lo conta una volta sola")


func _check_return() -> void:
	_play([_full(FURETTO, ["boomerancia"]), _plain(TALPA)])
	_act(0, 0)
	_same(roundi(_boss_lost()), 10, "subito fa il suo danno")
	_pass_round()
	_same(roundi(_boss_lost()), 15, "all'inizio del giro dopo torna, a metà")
	_same(_last("boss_state_damage"), ["Boomerancia", 5], "e si vede")
	_pass_round()
	_same(roundi(_boss_lost()), 15, "una volta sola")
	_play([_full(FURETTO, ["boomerancia*"]), _plain(TALPA)])
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 18, "matura: tre quarti")


func _check_thorns() -> void:
	_play([_full(FURETTO, ["orbitangerino"]), _plain(TALPA)])
	_one_attack()
	_act(0, 0)
	_aim_boss(0)
	_same(roundi(_boss_lost()), 18, "il boss che lo colpisce perde 8")
	_aim_boss(0)
	_same(roundi(_boss_lost()), 18, "dal giro dopo niente")
	_play([_full(FURETTO, ["orbitangerino"]), _plain(TALPA)])
	_one_attack()
	_act(0, 0)
	_aim_boss(1)
	_same(roundi(_boss_lost()), 10, "se colpisce un altro niente")


# Il turno del boss, col suo attacco sul mostro who.
func _aim_boss(who: int) -> void:
	_duel._dealt_by[who] += 10000
	_pass()
	for k: int in 5000:
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0)
		if _turn() == DuelSystem.Side.PLAYER and _duel._state in [State.CHOOSING, State.ORDERING]:
			return
		_duel.advance(STEP)


func _check_pips() -> void:
	_play([_full(FURETTO, ["uvalanga"], [_strike(_fire)]), _plain(TALPA, [_strike(_fire)]), _plain(LEMURE)])
	_act(0, 0)
	_same(roundi(_boss_lost()), 10, "gli acini da soli non scoppiano")
	_act(1, 0)
	_same(roundi(_boss_lost()), 24, "un compagno colpisce: ne scoppia uno, 4 danni")
	_same(_last("boss_state_damage"), ["Uvalanga", 4], "e si vede")
	_pass_round()
	_act(1, 1)
	_same(_popped(), 2, "anche con una mossa")
	_act(0, 1)
	_same(_popped(), 2, "le sue no")
	_pass_round()
	_act(0, 0)
	_act(1, 0)
	_act(2, 0)
	_pass_round()
	_act(1, 0)
	_act(2, 0)
	_same(_popped(), 5, "rifatti sono sempre tre, e il quarto colpo non ne trova")


func _popped() -> int:
	return (_events.get("boss_state_damage", []) as Array).filter(func(args: Array) -> bool: return args[0] == "Uvalanga").size()


func _check_burn() -> void:
	_play([_full(FURETTO, ["pomodorosso"]), _plain(TALPA)])
	seed(11)
	var burned: int = 0
	for n: int in 2000:
		_duel._states.consume(S.BURN)
		_duel._fruits.struck(0, 10, true)
		burned += _duel._states.count(S.BURN)
	_check(burned > 440 and burned < 560, "brucia una volta su quattro (%d su 2000)" % burned)
	_check(_said(0, 0).contains("25% bruciatura"), "la carta lo dice: %s" % _said(0, 0))


func _check_toll() -> void:
	_play([_full(FURETTO, ["fichiodi"]), _plain(TALPA)])
	_one_attack()
	_duel.config.attacks_per_turn = 2
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 20, "il primo attacco del turno gli costa 10, il secondo niente")
	_pass_round()
	_same(roundi(_boss_lost()), 20, "e il turno dopo è finita")


func _check_pool() -> void:
	_play([_full(FURETTO, ["susinferno"]), _plain(TALPA)])
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 15, "la pozza: 5 nel suo turno")
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 30, "rinnovata non raddoppia")
	_pass_round()
	_pass_round()
	_same(roundi(_boss_lost()), 35, "e dura due turni")


# Gli altri mostri: i frutti valgono anche per loro, e la carta dice il vero.
func _check_five() -> void:
	for title: String in [TALPA, LUMACA, "lemure", TARTARUGA, TASSO, "falena", "scarabeo", "barracuda", "sfinge", "squalo", "lombrico", "coniglio", "leone", "agnello", "scorpione", "pipistrello", "axolotl"]:
		_check((load("res://data/monsters/%s.tres" % title) as MonsterData).base_shot != null, "%s può mangiare" % title)
		var usual: int = 0
		var strong: float = 1.0
		var gained: Array[int] = []
		for names: Array in [[], ["doppianana"], ["cocomerone", "pomodorosso", "boomerancia"], ["uvalanga", "fichiodi", "susinferno"], ["orbitangerino"]]:
			_play([_full(title, names), _plain(FURETTO)])
			var said: int = _card(0, 0)
			if names.is_empty():
				usual = said
				# La riserva piena (le branchie) moltiplica anche quello che danno i frutti.
				strong = _duel._lines.base_multiplier(0)
			gained.append(said - usual)
			var notches: int = _duel._lines._values[0] if _duel._lines.line(0) != null else 0
			_act(0, 0)
			_same(roundi(_boss_lost()), said, "%s con %s: la carta dice il danno che arriva" % [title, names])
			_same(_duel._fruits._left.size(), names.filter(func(name: String) -> bool: return not name in ["doppianana", "cocomerone", "pomodorosso"]).size(), "e lascia quello che deve")
			if _duel._lines.line(0) != null and not names.is_empty():
				_same(_duel._lines._values[0] - notches, _gain, "le tacche salgono come senza frutti")
			elif _duel._lines.line(0) != null:
				_gain = _duel._lines._values[0] - notches
		_check(absf(gained[1] - 5 * strong) <= 0.5 and absf(gained[2] - 10 * strong) <= 0.5 and gained[3] == 0, "%s: +5 e +10, una volta sola %s" % [title, gained])
	# Il tasso graffia più volte in un attacco: la bruciatura si tira una volta sola.
	var fighter: DuelFighter = _full(TASSO, ["pomodorosso"])
	fighter.values = PackedFloat32Array()
	fighter.values.resize(MonsterData.Stat.size())
	fighter.values.fill(50.0)
	fighter.values[MonsterData.Stat.ATTACK_SPEED] = 150.0
	_play([fighter, _plain(TALPA)])
	_check(_duel._stats.base_hits(0) > 1, "il tasso veloce dà %d colpi" % _duel._stats.base_hits(0))
	seed(5)
	var burned: int = 0
	for n: int in 400:
		_duel._states.consume(S.BURN)
		_duel._life[0] = 60.0
		_duel._actor = 0
		_duel._boss_hp = 1000000
		_duel._base_attack(true)
		burned += _duel._states.count(S.BURN)
	_check(burned > 70 and burned < 130, "e tira il 25%% una volta per attacco (%d su 400)" % burned)


# Contrattacco e All-Out non sono attacchi base.
func _check_untouched() -> void:
	var lost: Array[int] = []
	for names: Array in [[], ["doppianana*", "cocomerone*", "pomodorosso*"]]:
		_play([_full(FURETTO, names), _full(TALPA, names)])
		_duel._stagger = 0
		_knock_down()
		_duel._add_charge(1000.0)
		_duel.on_all_out_chosen()
		_settle()
		lost.append(roundi(_boss_lost()))
	_check(lost[0] > 0 and lost[0] == lost[1], "l'All-Out fa lo stesso danno con e senza frutti (%d, %d)" % lost)


func _check_appetite() -> void:
	_play([_full(MEDUSA, ["pomodorosso", "fichiodi", "doppianana"]), _plain(TALPA)])
	_same(_card(0, 0), 15, "la medusa cresciuta ne tiene tre")
	_duel._stage_now[0] = 1
	_same(_card(0, 0), 10, "tornata polipo il terzo dorme")
	_duel._stage_now[0] = 3
	_same(_card(0, 0), 15, "e poi si risveglia")


func _check_bench() -> void:
	_play([_full(FURETTO, ["boomerancia", "uvalanga"]), _plain(TALPA)], "stratega", [_full(LEMURE, ["doppianana"])])
	_act(0, 0)
	_duel._bench.swap(0, 0)
	_said(0, 0)
	_same((_last("choices_offered")[4] as PackedInt32Array)[0], 15, "chi entra porta i suoi frutti")
	_act(1, 0)
	_same(roundi(_boss_lost()), 24, "gli acini di chi è uscito restano sul boss")
	_pass_round()
	_same(roundi(_boss_lost()), 29, "e il suo colpo torna lo stesso")


func _check_end() -> void:
	for names: Array in [["orbitangerino"], ["susinferno"], ["fichiodi"], ["boomerancia"]]:
		_play([_full(FURETTO, names), _plain(TALPA)])
		_one_attack()
		_act(0, 0)
		_duel._boss_hp = 2
		if names[0] == "orbitangerino":
			_aim_boss(0)
		else:
			_pass()
			for k: int in 5000:
				if _duel._state == State.ENDED:
					break
				if _duel._state == State.INTERVENING:
					_duel.on_action_chosen(0)
				_duel.advance(STEP)
		_check(_duel._state == State.ENDED and _count("duel_ended") == 1 and _last("duel_ended")[0] == true, "%s: se il boss muore così il duello è vinto" % names[0])


func _check_photo() -> void:
	var gate: DuelGate = DuelGate.new()
	gate.config = load("res://data/config/duel.tres")
	var monsters: Array[MonsterData] = [load("res://data/monsters/%s.tres" % FURETTO), load("res://data/monsters/%s.tres" % MEDUSA), load("res://data/monsters/%s.tres" % COLIBRI)]
	gate.on_squad_chosen(monsters)
	var two: Array = [FruitRecipe.Eaten.new(FRUITS.fruits[0], true), FruitRecipe.Eaten.new(FRUITS.fruits[5])]
	gate.on_fruits_changed([[], two, []])
	gate.on_field_changed(PackedInt32Array([1, 0]), PackedInt32Array([2]))
	var setup: DuelSetup = gate.snapshot()
	_same([setup.fighters[0].fruits, setup.fighters[0].ripe, setup.fighters[1].fruits.size()], [[FRUITS.fruits[0], FRUITS.fruits[5]], [FRUITS.fruits[0]], 0], "la fotografia porta i frutti di ognuno")
	gate.free()
	_check(FileAccess.get_file_as_string("res://scenes/main.tscn").contains("signal=\"fruits_changed\" from=\"Squad\" to=\"DuelGate\""), "e nella partita è collegata")


# Coi frutti spenti, o senza averne mangiati, il duello è quello di prima.
func _check_off_same() -> void:
	var told: Array[String] = []
	for mode: int in 3:
		seed(5)
		var names: Array = [] if mode == 0 else ["pomodorosso", "uvalanga", "boomerancia"]
		_play([_full(FURETTO, names), _full(TALPA, names)], "stratega", [], func(config: DuelConfig) -> void: config.fruits = mode == 2)
		for turn: int in 3:
			_act(0, 0)
			_act(1, 0)
			_pass_round()
		told.append(str(_events.get("boss_hp_changed"), _events.get("fighter_life_changed"), _count("boss_state_damage")))
	_same(told[1], told[0], "spenti: duello identico")
	_check(told[2] != told[0], "accesi: no")


# Quello che resta sul campo adesso, come lo sa la scena: {nome: usi}, e i posti di chi l'ha lasciato.
func _on_field() -> Dictionary:
	var told: Dictionary = {}
	for mark: DuelFruits.Mark in _last("fruits_left_changed")[0]:
		told[mark.fruit.display_name] = mark.uses
	return told


func _slots() -> Array:
	return (_last("fruits_left_changed")[0] as Array).map(func(mark: DuelFruits.Mark) -> int: return mark.slot)


func _check_told() -> void:
	_play([_full(FURETTO, ["uvalanga", "fichiodi", "susinferno"]), _plain(TALPA)], "stratega", [_plain(LEMURE)])
	_act(0, 0)
	_same(_on_field(), {"Uvalanga": 3, "Fichiodi": 1, "Susinferno": 2}, "dopo l'attacco dice cosa resta")
	var first: DuelFruits.Mark = _last("fruits_left_changed")[0][0]
	_check(first.slot == 0 and first.element == _fire and first.shot == _duel._setup.fighters[0].monster.base_shot, "di chi è, di che colore e con che colpo")
	_act(1, 0)
	_same(_on_field()["Uvalanga"], 2, "il colpo di un compagno ne toglie uno")
	_same(_count("fruit_struck"), 1, "e dice chi ha colpito")
	_same((_last("fruit_struck")[0] as DuelFruits.Mark).fruit.display_name, "Uvalanga", "l'acino")
	_pass_round()
	_same(_on_field(), {"Uvalanga": 2, "Susinferno": 1}, "il turno del boss consuma chiodi e pozza")
	_check((_events["fruit_incoming"] as Array).size() == 1 and _last("fruit_incoming")[0][0].fruit.display_name == "Susinferno", "la pozza è annunciata")
	_act(0, 0)
	_same(_on_field(), {"Uvalanga": 3, "Fichiodi": 1, "Susinferno": 2}, "rinnovare non raddoppia")
	# Chi esce lascia tutto dov'è.
	_duel._entrant = 0
	_duel.swap_fighter(0)
	_same(_slots(), [-1, -1, -1], "uscito, le sue cose non sono di nessun posto")
	# Il ritorno: annunciato, e poi arriva.
	_play([_full(FURETTO, ["boomerancia"]), _plain(TALPA)])
	_act(0, 0)
	_same(_on_field(), {"Boomerancia": 1}, "il colpo è in viaggio")
	_pass_round()
	_check(_count("fruit_incoming") == 1 and _on_field().is_empty(), "torna annunciato, e non c'è più")
	# Le spine: fino a fine giro, anche se pungono.
	_play([_full(FURETTO, ["orbitangerino", "pomodorosso"]), _plain(TALPA)])
	_one_attack()
	_act(0, 0)
	_aim_boss(0)
	_same(_count("fruit_struck"), 1, "pungono il boss")
	_check(_on_field().is_empty(), "col giro nuovo non girano più")
	_play([_full(TALPA, ["orbitangerino", "pomodorosso"]), _plain(FURETTO)])
	_act(0, 0)
	_check((_last("fruits_left_changed")[0][0] as DuelFruits.Mark).element == _fire, "chi brucia lascia cose di fuoco")


# --- I quindici del passo F3a -----------------------------------------------------

func _check_hits() -> void:
	_same(_hit_with(["ventananas"]), 14, "Ventananas: tre colpi al 45%, 13,5 che fa 14")
	_same(_last("flurry_resolved")[0], 3, "e sono tre")
	_same(_hit_with(["ventananas*"]), 18, "matura: tre al 60%")
	_same(_hit_with(["dattilografo"]), 10, "Dattilografo: cinque al 20%, lo stesso danno")
	_same(_last("flurry_resolved")[0], 5, "ma sono cinque")
	_same(_hit_with(["ventananas", "dattilografo"]), 14, "insieme si moltiplicano")
	_same(_last("flurry_resolved")[0], mini(15, _duel.config.hits_max), "tanti quanti ne permette il duello")
	for names: Array in [["pomodorosso", "dattilografo"], ["pomodorosso", "dattilografo*"]]:
		_play([_full(FURETTO, names), _plain(TALPA)])
		seed(11)
		var burned: int = 0
		for n: int in 2000:
			_duel._states.consume(S.BURN)
			_duel._fruits.struck(0, 10, true)
			burned += 1 if _duel._states.has(S.BURN) else 0
		var rolls: int = 3 if names[1].ends_with("*") else 2
		_check(absf(burned / 2000.0 - (1.0 - pow(0.75, rolls))) < 0.04, "la bruciatura si tira %d volte (%d su 2000)" % [rolls, burned])
	_check(_said(0, 0).contains("5 colpi"), "la carta lo dice: %s" % _said(0, 0))
	_play([_full(FURETTO, ["pomodorosso", "dattilografo"]), _plain(TALPA)])
	_check(_said(0, 0).contains("44% bruciatura"), "e quanto è probabile che bruci, tirando due volte: %s" % _said(0, 0))
	_play([_full(FURETTO, ["ventananas", "dattilografo"]), _plain(TALPA)])
	_check(_said(0, 0).contains("9 colpi") and _said(0, 0).count("colpi") == 1, "due frutti che moltiplicano: un numero solo, quello vero: %s" % _said(0, 0))


func _check_fourth() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["kumquattro*" if ripe else "kumquattro"]), _plain(TALPA)])
		var dealt: Array[int] = []
		for round: int in 4:
			dealt.append(_card(0, 0))
			if round < 3:
				_pass_round()
		_same(dealt, [10, 10, 10, 60 if ripe else 40], "Kumquattro%s: al quarto giro la carta lo dice già" % (" maturo" if ripe else ""))
		var before: float = _boss_lost()
		_act(0, 0)
		_same(roundi(_boss_lost() - before), dealt[3], "e lo fa")
	_play([_full(FURETTO, ["kumquattro"]), _plain(TALPA)])
	_check(_said(0, 0).contains("fra 3 giri"), "prima dice quanto manca: %s" % _said(0, 0))


func _check_mates() -> void:
	_same(_hit_with(["ciliegemelle"]), 15, "Ciliegemelle: metà dell'attacco del compagno")
	_same(_hit_with(["ciliegemelle*"]), 18, "matura: tre quarti")
	_play([_full(FURETTO, ["ciliegemelle"]), _plain(TALPA), _full(LEMURE, ["doppianana", "ciliegemelle"])])
	_same(_card(0, 0), 18, "il più forte, coi suoi frutti, ma non a sua volta con un compagno")
	_duel._fighter_down[2] = 1
	_same(_card(0, 0), 15, "chi è a terra no")
	# Concedro: il prossimo compagno.
	_play([_full(FURETTO, ["concedro"], [_strike(_fire)]), _plain(TALPA, [_strike(_fire)]), _plain(LEMURE)])
	var usual: int = _card(1, 1)
	_act(0, 0)
	_same(roundi(_boss_lost()), 10, "Concedro: lui fa il suo danno")
	_same(_card(1, 1), roundi(usual * 1.15), "la mossa del compagno farà +15%")
	_check(_said(1, 1).contains("Concedro"), "e la carta dice perché: %s" % _said(1, 1))
	_same(_card(2, 0), 12, "e l'attacco base anche (11,5)")
	_act(2, 0)
	_same(roundi(_boss_lost()), 22, "lo fa")
	_same(_card(1, 1), usual, "poi è speso")
	_play([_full(FURETTO, ["concedro"], [_strike(_fire)]), _plain(TALPA)])
	_act(0, 0)
	_pass_round()
	_same(_card(0, 0), 10, "su di sé non vale")
	_act(1, 0)
	_same(roundi(_boss_lost()), 22, "e aspetta anche il giro dopo")
	# Da soli.
	_play([_full(FURETTO, ["ciliegemelle", "concedro"])], "cacciatore")
	_same(_card(0, 0), 10, "un mostro solo: niente")
	_check(_said(0, 0).contains("nessun compagno"), "e la carta lo dice: %s" % _said(0, 0))
	_duel._bench.seats.append(null)
	_check(_said(0, 0).contains("al compagno +15%"), "ma con qualcuno in riserva Concedro lo aspetta: %s" % _said(0, 0))
	_duel._bench.seats.clear()
	_act(0, 0)
	_same(roundi(_boss_lost()), 10, "senza errori")


func _check_ghost() -> void:
	_play([_full(FURETTO, ["fantasmango"]), _plain(TALPA)])
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 10, "Fantasmango: col primo attacco niente")
	_check(_said(0, 0).contains("fantasma"), "al secondo la carta lo annuncia: %s" % _said(0, 0))
	_act(0, 0)
	_same(_on_field(), {"Fantasmango": 2}, "il fantasma è lì per due giri")
	_pass_round()
	_same(roundi(_boss_lost()), 28, "a fine giro colpisce: 8")
	_pass_round()
	_same(roundi(_boss_lost()), 36, "e ancora")
	_pass_round()
	_same(roundi(_boss_lost()), 36, "poi se ne va")


func _check_gamble() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["mirtilotto*" if ripe else "mirtilotto"]), _plain(TALPA)])
		var most: int = 55 if ripe else 40
		_check(_said(0, 0).contains("da 10 a %d" % most), "Mirtilotto: la carta dice da quanto a quanto: %s" % _said(0, 0))
		var least: int = 1000
		var top: int = 0
		for n: int in 200:
			_duel._boss_hp = _duel._boss_max_hp
			_duel._actor = 0
			_duel._base_attack(true)
			least = mini(least, roundi(_boss_lost()))
			top = maxi(top, roundi(_boss_lost()))
		_check(least >= 10 and top <= most and least < 16 and top > most - 6, "e 200 colpi stanno lì dentro (%d-%d)" % [least, top])


func _check_tired() -> void:
	_play([_full(FURETTO, ["mangostanco"], [_strike(_fire)]), _plain(TALPA, [_strike(_fire)])])
	_same(_card(0, 0), 30, "Mangostanco: +20")
	_check(_said(0, 0).contains("non difende"), "e la carta dice il prezzo: %s" % _said(0, 0))
	_act(0, 0)
	_to_attack()
	_same([_duel._help.can(0), _duel._help.can(1)], [false, true], "in quel turno non può intervenire")
	_duel.on_action_chosen(0)
	_next_round()
	_to_attack()
	_check(_duel._help.can(0), "il turno dopo sì")


func _check_streak() -> void:
	_play([_full(FURETTO, ["pompelmotore"]), _plain(TALPA)])
	var dealt: Array[int] = []
	for round: int in 7:
		dealt.append(_card(0, 0))
		_act(0, 0)
		_pass_round()
	_same(dealt, [14, 18, 22, 26, 30, 30, 30], "Pompelmotore: +4 a giro, fino a +20")
	_pass_round()
	_same(_card(0, 0), 14, "un giro senza attaccare e si ricomincia")


func _check_stores() -> void:
	var charge: Array[float] = []
	var focus: Array[float] = []
	var notches: Array[float] = []
	for names: Array in [[], ["fragolosa", "pesca_grossa", "carambolata"], ["fragolosa*", "pesca_grossa*", "carambolata*"]]:
		_play([_full(FURETTO, names), _plain(TALPA)])
		_duel._focus = 0.0
		_act(0, 0)
		charge.append(_duel._charge)
		focus.append(_duel._focus)
		notches.append(_duel._stagger + _duel._stagger_part)
	_same([charge[1] - charge[0], charge[2] - charge[0]], [10.0, 15.0], "Fragolosa: carica dell'All-Out")
	_same([focus[1] - focus[0], focus[2] - focus[0]], [5.0, 8.0], "Pesca grossa: Focus")
	_same([notches[1] - notches[0], notches[2] - notches[0]], [0.5, 0.75], "Carambolata: mezza tacca, tre quarti")
	_play([_full(FURETTO, ["pesca_grossa"]), _plain(TALPA)])
	_duel._focus = 0.0
	_duel._actor = 0
	_duel._base_attack(true)
	_same(_duel._focus, 0.0, "un attacco regalato non dà Focus")


func _check_distract() -> void:
	for ripe: bool in [false, true]:
		var closer: TechniqueData = _role(DuelMoveData.Role.CLOSE, "distratto")
		_play([_full(FURETTO, ["trottoliva*" if ripe else "trottoliva"], [closer]), _plain(TALPA, [closer])])
		_act(0, 0)
		var data: DuelMoveData = _duel._moves.version_of(closer)
		_check(_duel._moves.is_opened(1, data) and not _duel._moves.is_opened(0, data), "Trottoliva: il boss è distratto per un compagno, non per lui")
		_check((_last("preparations_changed")[0] as Array).any(func(one: DuelOpeningData) -> bool: return one == data.opening), "e si legge accanto al boss")
		_pass_round()
		_same((_last("preparations_changed")[0] as Array).has(data.opening), ripe, "accanto al boss c'è scritto finché vale")
		_same(_duel._moves.is_opened(1, data), ripe, "il giro dopo%s" % (" ancora, matura" if ripe else " no"))


func _check_ambush_fruit() -> void:
	_play([_full(FURETTO, ["ananascosto"]), _plain(TALPA)])
	_same(_card(0, 0), 10, "Ananascosto: al primo giro non vale")
	_act(0, 0)
	_pass_round()
	_same(_card(0, 0), 10, "né se ha appena agito")
	_pass_round()
	_same(_card(0, 0), 20, "dopo un giro fermo è doppio")
	_act(0, 0)
	_same(roundi(_boss_lost()), 30, "e arriva")
	_play([_full(FURETTO, ["ananascosto*"]), _plain(TALPA)])
	_pass_round()
	_same(_card(0, 0), 25, "maturo: due volte e mezzo")


func _check_guard() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["avvocado*" if ripe else "avvocado"], [_strike(_fire)]), _plain(TALPA, [_strike(_fire)])])
		_one_attack(null, 2, 20)
		_act(0, 0)
		_same(_on_field(), {"Avvocado": 1}, "Avvocado: resta davanti al domatore")
		_to_attack()
		for n: int in 4:
			if _duel._target < 0:
				break
			_duel.on_action_chosen(0)
			_next_round()
			_to_attack()
		_check(_duel._target < 0 and _duel._state == State.INTERVENING, "il boss punta il domatore")
		var full: int = _duel.hit_size(0, 1.0)
		var said: int = _duel._help.predict(DuelInterventions.Plan.new()).losses.get(0, 0)
		_same(said, roundi(full * (0.63 if ripe else 0.75)) + full, "la carta dell'intervento lo sa: il primo colpo fa meno, il secondo no")
		var before: float = _duel._tamer_hp
		_duel.on_action_chosen(0)
		_next_round()
		_same(roundi(before - _duel._tamer_hp), said, "e va così")
		_check(_on_field().is_empty(), "e poi non c'è più")


func _check_tallies() -> void:
	_play([_full(FURETTO, ["pompelmotore", "fantasmango"]), _plain(TALPA)], "stratega", [_plain(LEMURE)])
	_act(0, 0)
	_pass_round()
	_act(0, 0)
	_duel._bench.swap(0, 0)
	_same(_card(0, 0), 10, "chi entra non prende i contatori di chi è uscito")
	_duel._bench.swap(0, 0)
	_pass_round()
	_same(_card(0, 0), 22, "chi rientra ha i suoi")
	_same(_on_field(), {"Fantasmango": 1}, "e il suo fantasma è rimasto")


# --- I diciannove del passo F3b ---------------------------------------------------

# Un elemento a cui il boss di prova resiste, col fuoco del furetto.
func _tough() -> Array[TypeData]:
	for matchup: TypeMatchup in _duel.chart.matchups:
		if _duel.chart.matchup(_fire, [matchup.element] as Array[TypeData]) < 0:
			return [matchup.element]
	return []


func _check_pierce() -> void:
	_play([_plain(FURETTO), _plain(TALPA)])
	var tough: Array[TypeData] = _tough()
	_check(_hit_with([], false, tough) < 10, "chi resiste prende meno di 10")
	_same(_hit_with(["trapera"], false, tough), 10, "Trapera: contro chi resiste il danno è intero")
	_same(_hit_with(["trapera"]), 10, "contro gli altri niente di più")
	_same(_hit_with(["trapera*"]), 15, "matura: +5 sempre")
	_play([_full(FURETTO, ["trapera"]), _plain(TALPA)], "stratega", [], Callable(), tough)
	_check(_said(0, 0).contains("passa la resistenza"), "la carta lo dice: %s" % _said(0, 0))
	_same((_last("choices_offered")[5] as PackedInt32Array)[0], 0, "e non scrive più che resiste")
	_play([_full(FURETTO, ["trapera", "semelone"]), _plain(TALPA)], "stratega", [], Callable(), tough)
	_act(0, 0)
	_pass_round()
	_same(roundi(_boss_lost()), 22, "anche il suo seme passa")


func _check_every_other() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["melagranata*" if ripe else "melagranata"]), _plain(TALPA)])
		_check(_said(0, 0).contains("al prossimo"), "Melagranata: la prima volta promette: %s" % _said(0, 0))
		var dealt: Array[int] = []
		for round: int in 4:
			var said: int = _card(0, 0)
			var before: float = _boss_lost()
			_act(0, 0)
			dealt.append(roundi(_boss_lost() - before))
			_same(dealt[-1], said, "la carta dice il vero (attacco %d)" % (round + 1))
			_pass_round()
		_same(dealt, [10, 32, 10, 32] if ripe else [10, 25, 10, 25], "scoppia ogni due attacchi")
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["lamponembo*" if ripe else "lamponembo"]), _plain(TALPA)])
		_act(0, 0)
		_same(roundi(_boss_lost()), 10, "Lamponembo: il primo niente")
		_pass_round()
		_check(_said(0, 0).contains("fulmine %d" % (18 if ripe else 12)), "la carta: %s" % _said(0, 0))
		_act(0, 0)
		_same(roundi(_boss_lost()), 38 if ripe else 32, "il secondo un fulmine")
		_same(_last("boss_state_damage"), ["Lamponembo", 18 if ripe else 12], "e si vede")
	_play([_full(FURETTO, ["lamponembo"]), _plain(TALPA)])
	_act(0, 0)
	_pass_round()
	_duel._boss_hp = 11
	_act(0, 0)
	_check(_duel._state == State.ENDED and _count("duel_ended") == 1, "se il boss muore col fulmine il duello è vinto")


# Quello che colpisce dopo si legge col numero che farà davvero, anche se il mostro è forte o il boss
# è debole a lui.
func _check_later() -> void:
	for name: String in ["semelone", "lamponembo", "susinferno", "fichiodi"]:
		for tough: bool in [false, true]:
			_play([_full(FURETTO, [name]), _plain(TALPA)], "stratega", [], Callable(), _tough() if tough else ([] as Array[TypeData]))
			_duel._setup.fighters[0].power_multiplier = 1.5
			_duel._fruits._tally(0).attacks = 1
			_duel._offer()
			var told: String = _said(0, 0)
			_act(0, 0)
			if name != "lamponembo":
				_pass_round()
			var dealt: int = 0
			for event: Array in _events["boss_state_damage"]:
				dealt = event[1]
			_check(dealt > 0 and told.contains(" %d" % dealt), "%s%s: fa %d, e la carta diceva \"%s\"" % [name, " (resiste)" if tough else "", dealt, told])


func _check_downed() -> void:
	_same(_hit_with(["coccolpo"]), 10, "Coccolpo: in piedi niente")
	for ripe: bool in [false, true]:
		var dealt: Array[int] = []
		for names: Array in [[], ["coccolpo*" if ripe else "coccolpo"]]:
			_play([_full(FURETTO, names), _plain(TALPA)])
			_knock_down()
			dealt.append(_card(0, 0))
			var before: float = _boss_lost()
			_act(0, 0)
			_same(roundi(_boss_lost() - before), dealt[-1], "a terra la carta dice il danno che arriva")
		_check(absf(dealt[1] - dealt[0] * (1.75 if ripe else 1.5)) <= 1.0, "a terra fa %s di più %s" % ["il 75%" if ripe else "la metà", dealt])


func _check_seed() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["semelone*" if ripe else "semelone"]), _plain(TALPA)])
		_act(0, 0)
		_same(roundi(_boss_lost()), 10, "Semelone: il seme aspetta")
		_same(_on_field(), {"Semelone": 1}, "e si vede sul boss")
		_pass_round()
		_same(roundi(_boss_lost()), 28 if ripe else 22, "il giro dopo fiorisce")
		_check(_count("fruit_incoming") == 1 and _on_field().is_empty(), "annunciato, e una volta sola")


func _check_leech() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["succhiamora*" if ripe else "succhiamora"]), _plain(TALPA)])
		_duel._life[0] = 20.0
		_check(_said(0, 0).contains("vita +%d" % (5 if ripe else 3)), "la carta: %s" % _said(0, 0))
		_act(0, 0)
		_check(absf(_duel._life[0] - (24.5 if ripe else 23.0)) < 0.01, "Succhiamora: recupera una parte del danno (%s)" % _duel._life[0])
	_play([_full(FURETTO, ["succhiamora"]), _plain(TALPA)])
	_act(0, 0)
	_same(_duel._life[0], _duel._max_life[0], "a vita piena niente")


func _check_lengthen() -> void:
	_play([_full(FURETTO, ["dominespola"]), _plain(TALPA)])
	_check(not _said(0, 0).contains("giro"), "Dominespola: senza stati non promette niente: %s" % _said(0, 0))
	_duel._states.apply(S.WEAKENED)
	_duel._states.apply(S.CORRUPTED)
	var weak: int = _duel._states.until[S.WEAKENED]
	var rot: int = _duel._states.until[S.CORRUPTED]
	_check(_said(0, 0).contains("stato +1 giro"), "con uno stato sì: %s" % _said(0, 0))
	_act(0, 0)
	_same((_duel._states.until[S.WEAKENED] - weak) + (_duel._states.until[S.CORRUPTED] - rot), 1, "uno stato dura un giro in più")
	_duel._fruits.struck(0, 10, true)
	_same([_duel._states.until[S.WEAKENED] - weak, _duel._states.until[S.CORRUPTED] - rot], [1, 1], "la volta dopo l'altro, mai lo stesso due volte")
	_duel._fruits.struck(0, 10, true)
	_same([_duel._states.until[S.WEAKENED] - weak, _duel._states.until[S.CORRUPTED] - rot], [1, 1], "e poi basta")
	_play([_full(FURETTO, ["dominespola*"]), _plain(TALPA)])
	_duel._states.apply(S.WEAKENED)
	_duel._states.apply(S.CORRUPTED)
	weak = _duel._states.until[S.WEAKENED]
	rot = _duel._states.until[S.CORRUPTED]
	_act(0, 0)
	_same([_duel._states.until[S.WEAKENED] - weak, _duel._states.until[S.CORRUPTED] - rot], [1, 1], "matura: due stati insieme")
	_play([_full(FURETTO, ["dominespola*"]), _plain(TALPA)])
	_duel._states.apply(S.WEAKENED)
	_check(_said(0, 0).contains("1 stato +1 giro"), "se ce n'è uno solo non ne promette due: %s" % _said(0, 0))
	_play([_full(FURETTO, ["dominespola"]), _plain(TALPA)])
	while _duel._states.count(S.CHARGED) < maxi(_duel.config.charged_max, 1):
		_duel._states.apply(S.CHARGED)
	_same(_duel._states.can_extend(), 0, "un carico già al massimo non si allunga")


func _check_ready() -> void:
	for ripe: bool in [false, true]:
		_play([_full(FURETTO, ["tamarapido*" if ripe else "tamarapido"]), _plain(TALPA)], "stratega", [], func(config: DuelConfig) -> void:
			config.actions_per_round = 3
			config.acted_help_share = 0.5)
		_check(_duel.config.guard_on(), "la guardia è accesa")
		_act(0, 0)
		_act(1, 0)
		_same([_duel.help_factor(0), _duel.help_factor(1)], [1.25 if ripe else 1.0, 0.5], "Tamarapido: ha agito e interviene a forza %s" % ("più che piena" if ripe else "piena"))
		_pass_round()
		_same(_duel.help_factor(0), 1.0, "il giro dopo è come gli altri")
	_check(_said(0, 0).contains("forza piena") or _said(0, 0).contains("difesa +25%"), "la carta: %s" % _said(0, 0))


func _check_states() -> void:
	var made: Dictionary = {"languria": S.SLOW, "scivolanana": S.UNBALANCED, "fiacco_india": S.WEAKENED, "cacaos": S.CONFUSED, "albiscossa": S.CHARGED, "limalimone": S.ARMOR_BROKEN, "melamarcia": S.CORRUPTED}
	for name: String in made:
		for ripe: bool in [false, true]:
			_play([_full(FURETTO, [name + ("*" if ripe else "")]), _plain(TALPA)])
			var chance: float = _duel._fruits._numbers(0, _duel._setup.fighters[0].fruits[0]).duel_amount
			seed(11)
			var got: int = 0
			for n: int in 1000:
				_duel._states.consume(made[name])
				_duel._fruits.struck(0, 10, true)
				got += 1 if _duel._states.has(made[name]) else 0
			_check(absf(got / 1000.0 - chance) < 0.045, "%s: %d su 1000, doveva essere il %d%%" % [name, got, roundi(chance * 100.0)])
			_check(_said(0, 0).contains("%d%% %s" % [roundi(chance * 100.0), DuelStates.NAMES[made[name]]]), "e la carta dice che stato: %s" % _said(0, 0))
			_same(_last("fruit_worked")[2], DuelStates.NAMES[made[name]], "anche la scritta")


func _check_fright() -> void:
	_play([_full(FURETTO, ["ribrezzo"]), _plain(TALPA)])
	seed(11)
	var got: int = 0
	for n: int in 1000:
		_duel._moves.next_cut = 0.0
		_duel._fruits.struck(0, 10, true)
		got += 1 if _duel._moves.next_cut > 0.0 else 0
	_check(got > 205 and got < 295, "Ribrezzo: una volta su quattro (%d su 1000)" % got)
	_same(snappedf(_duel._moves.next_cut if _duel._moves.next_cut > 0.0 else 0.3, 0.001), 0.3, "il 30% in meno")
	_check(_said(0, 0).contains("25% spavento -30%"), "la carta: %s" % _said(0, 0))


# Quanti colpi dà il primo attacco del boss, e quanto fanno tutti insieme, col mostro 0 che ha mangiato names
# e ha già attaccato una volta.
func _boss_blows(names: Array, hits: int, more: Callable = Callable()) -> Array:
	_play([_full(FURETTO, names), _plain(TALPA)])
	_one_attack()
	var attack: BossAttackData = _duel.boss.attacks[0]
	attack.hit_delays = PackedFloat32Array(range(hits).map(func(n: int) -> float: return 0.3 * (n + 1)))
	_duel._fruits._tally(0).attacks = 1
	_act(0, 0)
	if more.is_valid():
		more.call()
	var life: float = _duel._life[0] + _duel._life[1] + _duel._tamer_hp
	_events.erase("hit_resolved")
	_aim_boss(0)
	return [_count("hit_resolved"), roundi(life - _duel._life[0] - _duel._life[1] - _duel._tamer_hp)]


func _check_fewer() -> void:
	var usual: Array = _boss_blows([], 3)
	_same(usual[0], 3, "il boss di prova dà tre colpi")
	_same(_boss_blows(["nocciolo_duro"], 3)[0], 2, "Nocciolo duro: due")
	_same(_boss_blows(["nocciolo_duro*"], 3)[0], 1, "maturo: uno")
	_same(_boss_blows(["nocciolo_duro*"], 2)[0], 1, "mai nessuno")
	_same(_boss_blows(["nocciolo_duro"], 3, func() -> void: _duel._moves.drop_hit = true)[0], 2, "insieme a una mossa che gliene toglie uno: vale il più forte")
	var one: Array = _boss_blows([], 1)
	var half: Array = _boss_blows(["nocciolo_duro"], 1)
	_check(half[0] == 1 and absf(half[1] - one[1] * 0.5) <= 1.0, "se ne ha uno solo fa la metà %s %s" % [one, half])
	_play([_full(FURETTO, ["nocciolo_duro"]), _plain(TALPA)])
	_check(_said(0, 0).contains("poi"), "la prima volta la carta promette: %s" % _said(0, 0))
	_act(0, 0)
	_check(not Array(_duel._moves.waiting()).any(func(line: String) -> bool: return line.contains("colpo in meno")), "e non succede niente")
	_pass_round()
	_act(0, 0)
	_check(Array(_duel._moves.waiting()).any(func(line: String) -> bool: return line.contains("colpo in meno")), "la seconda si legge sul boss")
	_pass_round()
	_check(not Array(_duel._moves.waiting()).any(func(line: String) -> bool: return line.contains("colpo in meno")), "e poi è finita")


func _check_lure() -> void:
	_play([_full(FURETTO, ["inchiodurian"]), _plain(TALPA), _plain(LEMURE)])
	_duel.config.attacks_per_turn = 3
	_duel._dealt_by[1] += 10000
	_act(0, 0)
	_same(_last("threat_changed")[0], 1, "Inchiodurian: l'occhio va su di lui")
	_same(range(3).map(func(k: int) -> int:
		_duel._attack_index = k
		return _duel._next_target(false)), [0, 0, 0], "e il boss attacca solo lui, tutto il turno")
	_duel._fighter_down[0] = 1
	_duel._attack_index = 0
	_check(_duel._next_target(false) != 0, "se va a terra sceglie come sempre")
	_duel._fighter_down[0] = 0
	_duel._round += 1
	_duel._fruits.turn_began()
	_same(_duel._fruits.lured(), -1, "il giro dopo è finita")
	var hurt: Array[int] = []
	for names: Array in [["inchiodurian"], ["inchiodurian*"]]:
		_play([_full(FURETTO, names), _plain(TALPA)])
		_one_attack()
		_act(0, 0)
		_duel._attack = _duel.boss.attacks[0]
		hurt.append(_duel.hit_size(1, 1.0))
	_check(absf(hurt[1] - hurt[0] * 0.75) <= 1.0, "maturo prende un quarto in meno %s" % [hurt])
	_play([_full(FURETTO, ["inchiodurian"]), _plain(TALPA), _plain(LEMURE)])
	_act(0, 0)
	var pounds: BossAttackData = load("res://data/bosses/attacks/pugni.tres")
	_duel.boss.body = load("res://data/bosses/bodies/last_tamer.tres") if _duel.boss.body == null else _duel.boss.body
	_duel._blows.aim(pounds, 0, false, 4)
	_same(Array(_duel._blows.drawn), [1, 1, 1, 1], "i pugni sparsi vanno tutti su di lui")


func _check_shield() -> void:
	_play([_full(FURETTO, ["corazzucca"]), _plain(TALPA), _plain(LEMURE)])
	_duel._life[1] = 15.0
	_act(0, 0)
	_same(roundi(_duel._help.soak[2]), 10, "Corazzucca: scudo di 10 a chi ha meno vita")
	_same(_last("soak_changed"), [2, 10], "e si vede")
	_duel._offer()
	_check(not _said(0, 0).contains("scudo 10"), "se ce l'ha già la carta non ne promette un altro: %s" % _said(0, 0))
	_play([_full(FURETTO, ["corazzucca*"]), _plain(TALPA)])
	_duel._tamer_hp = 5
	_act(0, 0)
	_same(roundi(_duel._help.soak[0]), 15, "anche al domatore; maturo 15")
	_play([_full(FURETTO, ["corazzucca"]), _plain(TALPA)])
	_duel._fighter_down[1] = 1
	_duel._life[1] = 0.0
	_act(0, 0)
	_same(roundi(_duel._help.soak[2]), 0, "a chi è a terra no")


# --- Gli ultimi tre (passo F3c) ---------------------------------------------------

func _check_unnoticed() -> void:
	_play([_full(FURETTO, ["melontano"]), _plain(TALPA), _plain(LEMURE)])
	_duel._attack_index = 0
	_duel._dealt_by[1] = 100.0
	_duel._dealt_by[0] = 100.0 - _card(0, 0)
	_check(_said(0, 0).contains("notato al 50%"), "Melontano: la carta lo dice: %s" % _said(0, 0))
	_act(0, 0)
	_same(roundi(_duel._dealt_by[0]), 100, "hanno fatto lo stesso danno")
	_same(_last("threat_changed")[0], 2, "e l'occhio va sull'altro")
	_same(_duel._next_target(false), 1, "che è davvero chi colpisce")
	_duel._dealt_by[0] = 210.0
	_same(_duel._next_target(true), 0, "col doppio invece tocca a lui")
	_duel._round += 1
	_duel._fruits.turn_began()
	_duel._dealt_by[0] = 110.0
	_same(_duel._next_target(true), 0, "il giro dopo lo nota come sempre")
	_play([_full(FURETTO, ["melontano*"]), _plain(TALPA)])
	_act(0, 0)
	_duel._dealt_by[1] = 100.0
	_duel._dealt_by[0] = 390.0
	_same(_duel._next_target(true), 1, "maturo un quarto")


func _check_chameleon() -> void:
	_play([_full(FURETTO, ["camamelonte"]), _plain(TALPA), _plain(LEMURE)])
	var earth: TypeData = _duel._setup.fighters[1].monster.primary_type
	_check(_said(0, 0).contains("segno suo"), "Camamelonte: per primo il segno è suo: %s" % _said(0, 0))
	_act(1, 0)
	_check(_said(0, 0).contains("segno " + earth.display_name), "poi quello di chi ha agito prima: %s" % _said(0, 0))
	_act(0, 0)
	_same(_duel._mark, earth, "e lo lascia")
	_pass_round()
	_act(0, 0)
	_same(_duel._mark, _fire, "il giro dopo si ricomincia")
	# Chi attacca al seguito di un compagno viene dopo di lui.
	var bird: DuelFighter = _full(COLIBRI, ["camamelonte"])
	bird.passive = _with(COLIBRI, PassiveData.Effect.FORMATION).passive
	_play([_plain(FURETTO), bird])
	_act(0, 0)
	_same(_duel._mark, _fire, "chi attacca al seguito lascia il segno di chi ha aperto")
	# Maturo colpisce con quello che conviene.
	for matchup: TypeMatchup in _duel.chart.matchups:
		var weak: Array[TypeData] = [matchup.element]
		if _duel.chart.matchup(earth, weak) > 0 and _duel.chart.matchup(_fire, weak) < 0:
			var damages: Array[int] = []
			for names: Array in [["camamelonte"], ["camamelonte*"]]:
				_play([_full(FURETTO, names), _plain(TALPA)], "stratega", [], Callable(), weak)
				_act(1, 0)
				var said: int = _card(0, 0)
				var before: float = _boss_lost()
				if names[0].ends_with("*"):
					_check(_said(0, 0).contains("colpisce di " + earth.display_name), "la carta lo dice: %s" % _said(0, 0))
				_act(0, 0)
				_same(roundi(_boss_lost() - before), said, "%s: la carta dice il danno vero" % names[0])
				damages.append(said)
			_check(damages[1] > damages[0] * 2, "maturo usa la debolezza migliore: %s" % [damages])
			break
	_play([_full(FURETTO, ["camamelonte*"], [_strike(_fire)])], "cacciatore")
	_check(_said(0, 0).contains("nessun compagno"), "da solo la carta lo dice: %s" % _said(0, 0))
	_act(0, 0)
	_same(_duel._mark, _fire, "e il segno è il suo")


func _check_surprise() -> void:
	var seen: Dictionary[FruitData, bool] = {}
	var wrong: PackedStringArray = PackedStringArray()
	_play([_full(FURETTO, ["macedonia"]), _plain(TALPA)], "stratega", [_full(LEMURE, ["macedonia"])])
	for n: int in 600:
		var drawn: Array[FruitData] = _duel._fruits.drawn(0)
		if drawn.size() != 1 or drawn != _duel._fruits.drawn(0) or not _duel._fruits.note(0).contains(drawn[0].display_name):
			wrong.append("%s: %s" % [drawn, _duel._fruits.note(0)])
		seen[drawn[0]] = true
		_duel._fruits.turn_began()
	_same(wrong, PackedStringArray(), "Macedonia: uno per giro, e la carta ne scrive il nome")
	_same(seen.size(), FRUITS.fruits.size() - 1, "prima o poi escono tutti")
	_check(not seen.keys().any(func(fruit: FruitData) -> bool: return fruit.duel == FruitData.Duel.SURPRISE), "mai un'altra Macedonia")
	for case: Array in [["doppianana", 15], ["lamponembo", 0], ["cacaos", 0]]:
		_play([_full(FURETTO, ["macedonia"]), _plain(TALPA)])
		_wait_for_fruit(0, case[0])
		var said: String = _said(0, 0)
		_check(not said.contains("poi") and not said.contains("al prossimo"), "%s: vale subito: %s" % [case[0], said])
		if case[1] > 0:
			_same(_card(0, 0), case[1], "%s: la carta lo conta" % case[0])
			_act(0, 0)
			_same(roundi(_boss_lost()), case[1], "e il colpo fa quello")
	# Ogni frutto pescato fa la sua parte, senza errori, e se l'ha già è maturo.
	for fruit: FruitData in FRUITS.fruits:
		if fruit.duel == FruitData.Duel.SURPRISE:
			continue
		var name: String = fruit.resource_path.get_file().get_basename()
		_play([_full(FURETTO, ["macedonia", name]), _plain(TALPA)])
		_wait_for_fruit(0, name)
		_same(_duel._fruits._numbers(0, fruit), fruit.ripe, "%s già mangiato: maturo" % name)
		_same(_duel._fruits._awake(0).count(fruit), 1, "e una volta sola")
		_act(0, 0)
		_play([_full(FURETTO, ["macedonia"]), _plain(TALPA)])
		_wait_for_fruit(0, name)
		_act(0, 0)
	_play([_full(FURETTO, ["macedonia*"]), _plain(TALPA)], "stratega", [_full(LEMURE, ["macedonia"])])
	var two: Array[FruitData] = _duel._fruits.drawn(0)
	_check(two.size() == 2 and two[0] != two[1], "matura: due diversi")
	_duel._bench.swap(0, 0)
	_check(_duel._fruits.drawn(0).size() == 1 and _said(0, 0).contains(_duel._fruits.drawn(0)[0].display_name), "chi entra dalla riserva ha già il suo: %s" % _said(0, 0))
	_duel._bench.swap(0, 0)
	_same(_duel._fruits.drawn(0), two, "e chi rientra ritrova i suoi")


# Aspetta il giro in cui a questo mostro esce questo frutto.
func _wait_for_fruit(i: int, name: String) -> void:
	var fruit: FruitData = load("res://data/fruits/%s.tres" % name)
	while not _duel._fruits.drawn(i).has(fruit):
		_duel._fruits.turn_began()

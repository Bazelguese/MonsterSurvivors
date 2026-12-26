extends "res://scripts/ui/duel_orders_test.gd"
## Prova dei cimeli nel duello (docs/PIANO_ZONE.md, sezione 3):
## scenes/tests/test_duel_relics.tscn. Sistema vero, senza scena, cogli attrezzi della
## prova degli ordini. Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const Relic = RelicData.Kind

var _with: Array[String] = []
var _setup_tweak: Callable = Callable()
var _nature: TypeData = load("res://data/types/nature.tres")
var _air: TypeData = load("res://data/types/air.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Clessidra", _check_hourglass)
	_group("Cometa", _check_comet)
	_group("Corde", _check_strings)
	_group("Mortaio e Vetro", _check_reactions)
	_group("Seme", _check_seed)
	_group("Fischietto e Campanella", _check_free)
	_group("Sedia", _check_chair)
	_group("Sella", _check_saddle)
	_group("Bastone", _check_staff)
	_group("Stivali", _check_boots)
	_group("Stendardo", _check_banner)
	_group("Corno", _check_horn)
	_group("Parafulmine", _check_rod)
	_group("Tutti", _check_all)
	_group("Vene", _check_veins)
	print("Cimeli nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _fill(setup: DuelSetup) -> void:
	for called: String in _with:
		setup.relics.append(load("res://data/zones_spike/relic_%s.tres" % called))
	if _setup_tweak.is_valid():
		_setup_tweak.call(setup)


# Un duello con questi cimeli: count mostri, ognuno coi colpi dati (uno per elemento).
func _with_relics(relics: Array[String], count: int = 3, elements: Array = [], tweak: Callable = Callable(), charge: float = 0.0) -> void:
	_with = relics
	_setup_tweak = tweak
	var kinds: Array = elements if not elements.is_empty() else [_fire, _fire, _fire, _fire]
	var squad: Array = []
	for k: int in count:
		squad.append(_fighter([LEMURE, TALPA, LUMACA, MEDUSA][k], [_strike(kinds[k]), _strike(kinds[k]), _strike(kinds[k])]))
	_new_duel(squad, "stratega", [], charge, func(config: DuelConfig) -> void: config.reaction_damage = 100.0)
	_settle()


# Se resta solo l'ordine si passa al boss, poi si incassa fino al giro dopo.
func _end_round() -> void:
	_pass()
	_next_round()


func _pass() -> void:
	if _duel._state == State.ORDERING:
		_duel.on_action_chosen(_rows().size() - 1)
		_settle()


func _cost(who: int, choice: int = 1) -> float:
	_card(who, choice)
	return (_last("choices_offered")[3] as PackedFloat32Array)[choice]


func _told(called: String) -> int:
	return (_events.get("relic_worked", []) as Array).filter(func(args: Array) -> bool: return (args[0] as RelicData).display_name == called).size()


# --- I controlli ---

# Le vene spezzate della brughiera (docs/PIANO_EVENTI.md, sezione 4): guscio, collera, sonno.
func _check_veins() -> void:
	var metal: TypeData = load("res://data/types/metal.tres")
	_with_relics([])
	_true_types()
	var shells: Array[TypeData] = _duel.chart.shell_of(_duel.boss.types)
	_same(shells, [_nature, _air, metal] as Array[TypeData], "il boss di Corruzione e Fuoco ha tre resistenze da perdere")
	_same([_duel._matchup(metal), _duel._matchup(_nature), _duel._matchup(_water)], [-1, 0, 1], "col guscio intero: Metallo, Natura, Acqua")
	_card(0)
	var whole: int = (_last("choices_offered")[4] as PackedInt32Array)[1]
	_with_relics([], 3, [metal, _nature, _fire], func(setup: DuelSetup) -> void: setup.boss_bare_to = metal)
	_true_types()
	_same([_duel._matchup(metal), _duel._matchup(_nature)], [0, 0], "guscio (Metallo): Metallo passa, Natura come prima")
	_card(0)
	_same((_last("choices_offered")[4] as PackedInt32Array)[1], whole, "e la carta di Metallo fa il danno pieno")
	_with_relics([], 3, [metal, _nature, _fire], func(setup: DuelSetup) -> void: setup.boss_bare_to = _nature)
	_true_types()
	_same([_duel._matchup(metal), _duel._matchup(_nature)], [-1, 1], "guscio (Natura): diventa una debolezza, Metallo no")
	var push: int = _duel._stagger
	_act(1, 1)
	_check(_duel._stagger > push, "e lo sbilancia")
	# La collera.
	for calm: bool in [false, true]:
		_with_relics([], 3, [], func(setup: DuelSetup) -> void: setup.boss_stays_calm = calm)
		_duel._boss_hp = roundi(_duel._boss_max_hp * 0.45)
		var from: int = _count("boss_attack_started")
		_skip_all()
		_same(_count("boss_attack_started") - from, 2 if calm else 3, "attacchi sotto metà vita, collera %s" % ("spezzata" if calm else "intera"))
		_same(_last("boss_enraged"), [2 if calm else 3], "e lo dice")
	# Il sonno: un turno solo; e se comincia a terra, quello dopo che si è rialzato.
	_with_relics([], 3, [], func(setup: DuelSetup) -> void: setup.boss_sleeps = true)
	_same(_sleeps(3), [0, 2, 2], "attacchi nei primi tre turni, sonno")
	_same(_count("boss_slept"), 1, "dorme una volta sola")
	_with_relics([], 3, [], func(setup: DuelSetup) -> void:
		setup.boss_sleeps = true
		setup.boss_starts_down = true)
	_same(_sleeps(4), [0, 0, 2, 2], "attacchi nei primi quattro turni, a terra e poi sonno")
	_with_relics([], 3, [], func(setup: DuelSetup) -> void: setup.boss_starts_down = true)
	_same(_sleeps(3), [0, 2, 2], "attacchi nei primi tre turni, solo a terra")


# Il boss di prova non ha elementi: qui prende quelli del boss vero.
func _true_types() -> void:
	_duel.boss.types = (load("res://data/bosses/rampasso.tres") as BossData).types
	_duel._offer()


# Passano tutti con l'attacco base, e il boss non perde vita: si contano solo i suoi attacchi.
func _skip_all() -> void:
	var life: int = _duel._boss_hp
	# Un mostro a terra gli toglierebbe un attacco: qui non ci va nessuno.
	for k: int in _duel._life.size():
		_duel._max_life[k] = 100000
		_duel._life[k] = 100000
	_duel._tamer_hp = _duel._tamer_max_hp
	_duel._end_player_turn()
	_next_round()
	_duel._boss_hp = life


func _sleeps(turns: int) -> Array:
	var out: Array = []
	for k: int in turns:
		var from: int = _count("boss_attack_started")
		_skip_all()
		out.append(_count("boss_attack_started") - from)
	return out


func _check_hourglass() -> void:
	_with_relics(["hourglass"])
	_same(_cost(0), 0.0, "la prima mossa del giro costa")
	_same(_boost(), "cimelio: gratis", "lo dice la carta")
	var before: float = _duel._focus
	_act(0, 1)
	_same(_duel._focus, before, "Focus dopo la prima mossa")
	_check(_cost(1) > 0.0, "la seconda si paga")
	_act(1, 0)
	_act(2, 0)
	before = _duel._focus
	_end_round()
	_same(_duel._focus, before, "a inizio giro non arriva Focus")
	_same(_cost(0), 0.0, "la prima del giro dopo costa")


func _check_comet() -> void:
	_with_relics(["comet"])
	_same(_boost_of(0), "", "la prima carta non dice niente")
	_act(0, 1)
	_act(1, 1)
	_same(_boost_of(2), "cimelio: si ripete", "la terza carta")
	var full: int = _card(2)
	var before: int = _duel._boss_hp
	_act(2, 1)
	_same(before - _duel._boss_hp, full + roundi(full * 0.5), "la terza mossa toglie il suo danno e metà")
	_same(_count("action_resolved"), 4, "colpi in tutto")
	_with_relics(["comet"], 2)
	_act(0, 1)
	before = _duel._boss_hp
	_act(1, 1)
	_check(before - _duel._boss_hp > 100, "in due mostri si ripete la seconda")
	_with_relics(["comet"], 3, [], func(setup: DuelSetup) -> void: setup.fighters[2].moves[0].duel.delayed = true)
	_act(0, 1)
	_act(1, 1)
	_same(_boost_of(2), "", "una mossa che scoppia dopo non si ripete")


func _boost_of(who: int, choice: int = 1) -> String:
	_card(who, choice)
	return _boost(choice)


func _check_strings() -> void:
	_with_relics(["strings"], 3, [_fire, _nature, _fire])
	_duel._setup.fighters[2].moves[1].type = _air
	for k: int in 2:
		_act(k, 1)
	_same(_told("Tre corde"), 0, "due elementi su tre non bastano")
	_duel._focus = 50.0
	var cost: float = _cost(2, 2)
	_act(2, 2)
	_same(_duel._focus, 50.0 - cost + 15.0, "tre elementi ridanno 15 Focus")
	_with_relics(["strings"], 2, [_fire, _nature])
	_act(0, 1)
	_act(1, 1)
	_same(_told("Tre corde"), 1, "in due mostri ne bastano due")


# Due elementi che reagiscono.
func _pair() -> ReactionData:
	return (load("res://data/types/chart.tres") as TypeChart).reactions[0]


func _check_reactions() -> void:
	var pair: ReactionData = _pair()
	var kinds: Array = [pair.element_a, pair.element_b, pair.element_a]
	_with_relics([], 3, kinds)
	_act(0, 1)
	_act(1, 1)
	_check(_duel._mark == null, "senza cimeli il segno si consuma")
	var usual: int = _last("reaction_triggered")[1]
	_with_relics(["mortar"], 3, kinds)
	_act(0, 1)
	_act(1, 1)
	_check(_duel._mark == pair.element_b, "Mortaio: resta il segno del secondo elemento")
	_act(2, 1)
	_same(_count("reaction_triggered"), 2, "e la terza mossa reagisce ancora")
	_with_relics(["glass", "mortar"], 3, kinds)
	_act(0, 1)
	_act(1, 1)
	_same(_last("reaction_triggered")[1], usual * 2, "Vetro: la prima reazione fa il doppio")
	_act(2, 1)
	_check(int(_last("reaction_triggered")[1]) < usual * 2, "la seconda del giro no")


func _check_seed() -> void:
	_with_relics(["seed"], 3, [], func(setup: DuelSetup) -> void: setup.relic_mark = _water)
	_check(_duel._mark == _water and _last("mark_changed")[0] == _water, "il boss comincia col segno scelto")
	_with_relics(["seed"])
	_check(_duel._mark == _duel._setup.fighters[0].monster.primary_type, "senza scelta vale quello del primo mostro")
	_with_relics([], 3, [], func(setup: DuelSetup) -> void: setup.relic_mark = _water)
	_check(_duel._mark == null, "senza il cimelio nessun segno")


func _check_free() -> void:
	_with_relics(["whistle"])
	_same(_cost(0), 0.0, "Fischietto: la prima mossa del duello costa")
	_act(0, 1)
	_check(_cost(1) > 0.0, "poi si paga")
	_act(1, 0)
	_act(2, 0)
	_end_round()
	_check(_cost(0) > 0.0, "e nel giro dopo anche")
	_with_relics(["bell"])
	_check(_cost(0) > 0.0, "Campanella: con tutti in piedi si paga")
	_duel._drain(2, 1000, false)
	_same(_told("Campanella"), 1, "un mostro cade")
	_same(_cost(0), 0.0, "la mossa seguente costa")
	_act(0, 1)
	_check(_cost(1) > 0.0, "quella dopo si paga")
	_with_relics(["whistle", "hourglass"])
	_act(0, 1)
	_same(_cost(1), 0.0, "con la Clessidra il Fischietto vale per la seconda")


func _check_chair() -> void:
	_with_relics(["chair"])
	var usual: int = _card(0)
	var base: int = _card(0, 0)
	_duel._drain(2, 1000, false)
	_same(_card(0), roundi(usual * 1.4), "con uno a terra la mossa fa")
	_same(_card(0, 0), roundi(base * 1.4), "e l'attacco base")


func _check_saddle() -> void:
	_with_relics([], 3)
	var usual: Array = _tamer_hits()
	_with_relics(["saddle"], 3)
	var eased: Array = _tamer_hits()
	_check(usual.size() >= 2 and eased.size() == usual.size(), "colpi sul domatore: %s e %s" % [usual, eased])
	_same(eased[0], roundi(usual[0] * 0.5), "il primo colpo del turno fa metà")
	_same(eased[1], usual[1], "il secondo no")
	_same(_told("Sella di nuvola"), 1, "e si legge una volta")


# Il danno dei colpi del primo attacco, tutti sul domatore; controlla anche la previsione.
func _tamer_hits() -> Array:
	for k: int in 3:
		_act(k, 0)
	_duel._tamer_hp = 100000
	_duel._tamer_max_hp = 100000
	var hits: Array = []
	_duel._attack = _duel.boss.attacks[0]
	_duel._target = -1
	_duel._help.begin_attack(0)
	for k: int in 2:
		_duel._hits.append(0)
		var before: int = _duel._tamer_hp
		_duel._land_hit(0, _duel.hit_size(0, 1.0))
		hits.append(before - _duel._tamer_hp)
	return hits


func _check_staff() -> void:
	_with_relics(["staff"])
	var usual: int = _card(0)
	for k: int in 3:
		_act(k, 0)
	_pass()
	var helped: bool = false
	for k: int in 5000:
		if _turn() == DuelSystem.Side.PLAYER and _duel._state in [State.CHOOSING, State.ORDERING]:
			break
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0 if helped else 1)
			helped = true
		_duel.advance(STEP)
	_check(helped, "un mostro è intervenuto")
	_same(_card(0), roundi(usual * 1.4), "la prima mossa del giro dopo fa")
	_same(_boost(), "cimelio: +40%", "lo dice la carta")
	_act(0, 0)
	_same(_card(1), roundi(usual * 1.4), "un attacco base non lo usa")
	_act(1, 1)
	_same(_card(2), usual, "dopo la mossa è finito")


func _check_boots() -> void:
	_with_relics(["boots"])
	_same(_duel._charge, _duel._charge_max() * 0.5, "l'All-Out parte a metà")
	_with_relics(["boots"], 3, [], Callable(), 80.0)
	_same(_duel._charge, 80.0, "chi ne ha di più la tiene")


func _check_banner() -> void:
	_with_relics(["banner"], 3, [], func(setup: DuelSetup) -> void: setup.relic_freed = 5)
	_same(_duel._stagger, 2, "cinque roccaforti, tacche all'inizio")
	_with_relics(["banner"], 3, [], func(setup: DuelSetup) -> void:
		setup.relic_freed = 5
		setup.boss_starts_down = true)
	_check(_duel._down, "caduto dal gigante, comincia a terra")
	for k: int in 3:
		_act(k, 0)
	_end_round()
	_check(not _duel._down, "poi si rialza")
	_same(_told("Stendardo rubato"), 1, "e ha già le sue tacche")
	# Le roccaforti liberate: anche senza cimeli, e insieme allo Stendardo.
	_with_relics([], 3, [], func(setup: DuelSetup) -> void: setup.boss_notches = 2)
	_same(_duel._stagger, 2, "quarta e quinta roccaforte: due tacche")
	_same(_count("boss_shaken"), 1, "e lo si legge")
	_with_relics([], 3, [], func(setup: DuelSetup) -> void:
		setup.boss_notches = 2
		setup.boss_starts_down = true)
	_same(_count("boss_shaken"), 0, "finché è a terra no")
	for k: int in 3:
		_act(k, 0)
	_end_round()
	_same(_count("boss_shaken"), 1, "appena si rialza sì")
	_with_relics(["banner"], 3, [], func(setup: DuelSetup) -> void:
		setup.relic_freed = 5
		setup.boss_notches = 9)
	_same(_duel._stagger, _duel._stagger_max - 1, "tutte insieme non lo fanno cadere da sole")
	_check(not _duel._down, "resta in piedi")


func _check_horn() -> void:
	_with_relics(["horn"], 3, [], func(setup: DuelSetup) -> void: setup.relic_pack = 6)
	for k: int in 3:
		_act(k, 0)
	_pass()
	_end_round()
	_same(_events["boss_state_damage"][0], ["il branco", 24], "sei creature mordono")
	_same((_events["boss_state_damage"] as Array).filter(func(args: Array) -> bool: return args[0] == "il branco").size(), 1, "una volta per giro")


func _check_rod() -> void:
	_with_relics(["rod"])
	var bolts: Callable = func() -> Array: return (_events["boss_state_damage"] as Array).filter(func(args: Array) -> bool: return args[0] == DuelRelics.BOLT)
	for k: int in 3:
		_act(k, 0)
	_pass()
	_end_round()
	_same(bolts.call().size(), 0, "Parafulmine: al primo giro niente fulmine")
	# Due mosse sole: con la terza il giro finirebbe, e il fulmine cadrebbe subito.
	for k: int in 2:
		_act(k, 0)
	_duel._mark = null
	_duel._end_player_turn()
	_end_round()
	_same(bolts.call(), [[DuelRelics.BOLT, 80]], "al secondo cade")
	_check(_duel._mark == RelicData.find(_duel._setup.relics, RelicData.Kind.ROD).element, "e il boss resta Carico")
	_with_relics(["rod"])
	_duel._round = 2
	_duel._mark = _water
	_duel._mark_until_round = 9
	_duel._fall_bolt(_duel._relics.bolt())
	_check(_duel._mark == _water, "se ha già un segno tiene il suo")


# Con tutti insieme il duello scorre, e senza cimeli non arriva nessun avviso.
func _check_all() -> void:
	var all: Array[String] = []
	for path: String in DirAccess.get_files_at("res://data/zones_spike"):
		if path.begins_with("relic_"):
			all.append(path.get_file().trim_prefix("relic_").trim_suffix(".tres"))
	_same(all.size(), 15, "cimeli")
	_with_relics(all, 3, [_fire, _water, _nature], func(setup: DuelSetup) -> void:
		setup.relic_freed = 5
		setup.relic_pack = 12
		setup.boss_starts_down = true)
	for turn: int in 3:
		for k: int in 3:
			if _duel._state == State.CHOOSING and not _duel.is_fighter_down(k):
				_act(k, 1 if _duel._usable(_duel._setup.fighters[k], 1) else 0)
		_duel._tamer_hp = 100
		_end_round()
	_check(_duel._round >= 4, "tre giri con tutti e quindici")
	_with_relics([], 3)
	for k: int in 3:
		_act(k, 1)
	_same(_count("relic_worked"), 0, "senza cimeli, avvisi")

extends Control
## Prova delle versioni da duello delle mosse (docs/MOSSE_DUELLO.md):
## scenes/tests/test_duel_moves.tscn. Sistema vero (DuelSystem coi numeri
## veri) contro un boss di prova senza debolezze e con tantissima vita, così i
## danni sono quelli delle tabelle. Gioca da sola, senza schermo.
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi il riassunto.
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Fuoco    solo i gruppi che cominciano così

const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const ALL_OUT: AllOutConfig = preload("res://data/config/all_out.tres")
const STEP: float = 0.02
const S = TypeData.ElementState
const Kind = DuelMoveEffect.Kind
const When = DuelMoveBonus.When
const FURETTO: String = "furetto_mascherato"
const MEDUSA: String = "medusa_ciclope"
const TALPA: String = "talpa_geode"
const LUMACA: String = "lumaca_felce"
const COLIBRI: String = "colibri_vortice"
const LEMURE: String = "lemure"
const TARTARUGA: String = "tartaruga_cyborg"
const TASSO: String = "tasso_occhi"

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _only: String = ""
var _duel: DuelSystem
var _boss: BossData
## Le ultime righe offerte.
var _offer_fighter: int = -1
var _names: PackedStringArray = []
var _costs: PackedFloat32Array = []
var _damages: PackedInt32Array = []
var _usable: PackedByteArray = []
var _notes: PackedStringArray = []
var _closes: PackedByteArray = []
## Segnali: nome -> elenco di argomenti.
var _events: Dictionary = {}
## Come si difende nel turno del boss: "none", "parry", "dodge".
var _defense: String = "dodge"
var _rings: Array = []  # secondi che mancano ai colpi con l'anello a schermo


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Fondamenta", _check_foundations)
	var summary: String = "Mosse nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines.slice(-50))
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _group(title: String, checks: Callable) -> void:
	if _only.is_empty() or title.begins_with(_only):
		print("--- ", title)
		checks.call()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _same(got: Variant, want: Variant, what: String) -> void:
	var ok: bool = is_equal_approx(got, want) if (got is float or want is float) else got == want
	_check(ok, "%s: %s%s" % [what, str(got), "" if ok else " (atteso %s)" % str(want)])


# --- Attrezzi ---

func _fighter(monster: String, stage: int = 1, moves: Array = []) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = load("res://data/monsters/%s.tres" % monster)
	fighter.stage = stage
	var list: Array[TechniqueData] = []
	for move: Variant in moves:
		list.append(load("res://data/moves/%s.tres" % move) if move is String else move)
	fighter.moves = list
	return fighter


# Fa partire un duello: boss senza elementi (o con quelli dati), vita enorme.
func _new_duel(fighters: Array, focus: float = 100.0, types: Array[TypeData] = [], hp: float = 100000.0, tweak: Callable = Callable()) -> void:
	if _duel != null:
		_duel.free()
	_boss = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	_boss.types = types
	_boss.max_hp = hp
	_duel = DuelSystem.new()
	_duel.config = CONFIG.duplicate() as DuelConfig
	if tweak.is_valid():
		tweak.call(_duel.config, _boss)
	# Senza reazioni: qui si misurano le mosse (le reazioni le prova test_boss_duel).
	_duel.chart = CHART.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel.boss = _boss
	_duel.all_out = ALL_OUT
	add_child(_duel)
	_duel.set_process(false)
	_defense = "dodge"
	_rings.clear()
	_events.clear()
	for info: Dictionary in (_duel.get_script() as Script).get_script_signal_list():
		_duel.connect(info["name"], _record.bind(info["name"]))
	var setup: DuelSetup = DuelSetup.new()
	var list: Array[DuelFighter] = []
	list.assign(fighters)
	setup.fighters = list
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = focus
	_duel.start(setup)


func _record(...args: Array) -> void:
	var signal_name: String = args.pop_back()
	if not _events.has(signal_name):
		_events[signal_name] = []
	(_events[signal_name] as Array).append(args.duplicate())
	match signal_name:
		"choice_marks_offered":
			_closes = args[1]
		"choices_offered":
			_offer_fighter = args[0]
			_names = args[1]
			_costs = args[3]
			_damages = args[4]
			_usable = args[6]
			_notes = args[8]
		"hit_incoming":
			_rings.append(args[1])


func _all(signal_name: String) -> Array:
	return _events.get(signal_name, [])


func _count(signal_name: String) -> int:
	return _all(signal_name).size()


func _choosing() -> bool:
	return _duel._state == DuelSystem._State.CHOOSING


# Passa al mostro who (se può ancora agire).
func _select(who: int) -> void:
	while _duel._state == DuelSystem._State.ACTING:
		_duel.advance(STEP)
	for k: int in 3:
		if _duel._actor == who:
			return
		_duel.on_fighter_selected(1)


# Il mostro who usa la voce choice e finisce la sua azione. target: su chi
# (0 = domatore, i+1 = mostro i). Dice quanta vita ha perso il boss.
func _use(who: int, choice: int, target: int = 0) -> int:
	_select(who)
	var before: int = _duel._boss_hp
	_duel.on_action_chosen(choice)
	if _duel._state == DuelSystem._State.TARGETING:
		_duel.on_support_target_chosen(target)
	var dealt: int = before - _duel._boss_hp
	# Solo l'azione: se è l'ultima del turno non si entra in quello del boss.
	var guard: int = 0
	while _duel._state == DuelSystem._State.ACTING and guard < 400 and not (_duel._action_left <= STEP and _duel._repeats == 0 and not _duel._free_attack_comes()):
		_tick()
		guard += 1
		dealt = maxi(dealt, before - _duel._boss_hp)
	return before - _duel._boss_hp


func _tick() -> void:
	for i: int in _rings.size():
		_rings[i] -= STEP
	if _defense != "none" and not _rings.is_empty() and _rings[0] <= 0.05:
		if _defense == "parry":
			_duel.on_parry_pressed()
		else:
			_duel.on_dodge_pressed()
		_rings.remove_at(0)
	_duel.advance(STEP)


# Chi non ha agito passa; il boss gioca; si arriva alla scelta del giro dopo.
# Dice quanta vita ha perso il boss nel frattempo.
func _next_round() -> int:
	var before: int = _duel._boss_hp
	var round: int = _duel._round
	_duel._acted.fill(1)
	_duel._free_attack_open = false
	_duel._repeats = 0
	_rings.clear()
	if _choosing():
		_duel._offer_or_pass()
	var guard: int = 0
	while not (_choosing() and _duel._round > round) and not _duel.is_over() and guard < 4000:
		_tick()
		guard += 1
	return before - _duel._boss_hp


# Come _next_round, ma si ferma appena finisce il turno del giocatore: solo
# creature, bruciatura e cose che restano.
func _only_ticks() -> int:
	var before: int = _duel._boss_hp
	_duel._acted.fill(1)
	_duel._free_attack_open = false
	_duel._repeats = 0
	_rings.clear()
	if _choosing():
		_duel._offer_or_pass()
	while _duel._state == DuelSystem._State.ACTING:
		_duel.advance(STEP)
	return before - _duel._boss_hp


# Porta avanti il giro cominciato con _only_ticks fino alla prossima scelta.
func _finish_round() -> int:
	var before: int = _duel._boss_hp
	var guard: int = 0
	while not _choosing() and not _duel.is_over() and guard < 4000:
		_tick()
		guard += 1
	return before - _duel._boss_hp


func _row(who: int) -> void:
	_select(who)
	if _choosing():
		_duel._offer()


func _states() -> DuelStates:
	return _duel._states


# Una mossa inventata per provare le regole comuni.
func _made_up(element: String, data: DuelMoveData, title: String = "Prova") -> TechniqueData:
	var move: TechniqueData = TechniqueData.new()
	move.display_name = title
	move.type = load("res://data/types/%s.tres" % element)
	move.duel = data
	return move


func _data(damage: float, weight: int = 0, hits: int = 1) -> DuelMoveData:
	var data: DuelMoveData = DuelMoveData.new()
	data.damage = damage
	data.weight = weight as DuelMoveData.Weight
	data.hits = hits
	return data


func _effect(kind: int, values: Dictionary = {}) -> DuelMoveEffect:
	var effect: DuelMoveEffect = DuelMoveEffect.new()
	effect.kind = kind as DuelMoveEffect.Kind
	for key: String in values:
		effect.set(key, values[key])
	return effect


# --- Fondamenta (sezioni 4 e 5) ---

func _check_foundations() -> void:
	var light: TechniqueData = _made_up("fire", _data(20.0))
	var medium: TechniqueData = _made_up("fire", _data(20.0, 1))
	var heavy: TechniqueData = _made_up("fire", _data(40.0, 2))
	# Costi e Focus.
	_new_duel([_fighter(MEDUSA, 1, [light, medium, heavy]), _fighter(TARTARUGA)], 60.0)
	_same(_costs, PackedFloat32Array([0.0, 15.0, 25.0, 40.0]), "costi: gratis, leggera, media, pesante")
	_same(_use(0, 0), 10, "attacco base: danno")
	_same(_duel._focus, 66.0, "attacco base: ridà 6 Focus")
	_next_round()
	_same(_use(0, 3), 40, "mossa pesante: danno")
	_next_round()
	_row(0)
	_check(_usable[3] == 0 and _notes[3].begins_with("riposa"), "la pesante riposa il turno dopo (%s)" % _notes[3])
	_next_round()
	_duel._focus = 100.0
	_row(0)
	_same(_usable[3], 1, "e torna al turno dopo ancora")
	# Chi agisce lo scegli tu.
	_new_duel([_fighter(MEDUSA, 1, [light]), _fighter(TARTARUGA), _fighter(FURETTO)])
	_same(_offer_fighter, 0, "si parte dal primo mostro")
	_duel.on_fighter_selected(-1)
	_same(_offer_fighter, 2, "indietro: si passa all'ultimo")
	_duel.on_action_chosen(0)
	_duel.advance(0.1)
	for k: int in 40:
		_tick()
	_same(_offer_fighter, 0, "dopo di lui tocca al primo che non ha agito")
	_duel.on_fighter_selected(1)
	_same(_offer_fighter, 1, "avanti: il secondo")
	_duel.on_fighter_selected(1)
	_same(_offer_fighter, 0, "chi ha già agito si salta")
	# Una mossa senza versione usa la famiglia.
	var plain: TechniqueData = TechniqueData.new()
	plain.display_name = "Senza versione"
	plain.type = load("res://data/types/water.tres")
	_new_duel([_fighter(MEDUSA, 1, [plain])])
	_same(_costs[1], 25.0, "senza versione: costa come prima")
	_same(_use(0, 1), 30, "senza versione: è un Colpo da 30")
	_check_growing_states()
	_check_lost_attacks()
	_check_open_bonuses()
	_check_line_rules()
	_check_free_actions()


func _check_growing_states() -> void:
	var fire: DuelMoveData = _data(10.0)
	fire.state_amount = 4
	_new_duel([_fighter(MEDUSA, 1, [_made_up("fire", fire)]), _fighter(MEDUSA, 1, [_made_up("fire", fire)])])
	_use(0, 1)
	_use(1, 1)
	_same(_states().count(S.BURN), 5, "bruciatura: al massimo 5 strati")
	_same(_only_ticks(), 30, "bruciatura: 6 per strato a inizio turno del boss")
	_finish_round()
	_same(_only_ticks(), 30, "bruciatura: anche al turno dopo")
	_finish_round()
	_same(_only_ticks(), 0, "bruciatura: poi si spegne")
	var spark: DuelMoveData = _data(5.0)
	spark.state_amount = 5
	_new_duel([_fighter(MEDUSA, 1, [_made_up("lightning", spark)]), _fighter(MEDUSA, 1, [_made_up("water", _data(5.0, 0, 2))]), _fighter(TARTARUGA)])
	_use(0, 1)
	_same(_states().count(S.CHARGED), 3, "carico: al massimo 3 cariche")
	_same(_use(1, 1), 10 + 30, "carico: due colpi, due scariche da 15")
	_same(_use(2, 0), 10 + 15, "carico: anche l'attacco base ne fa scattare una")
	_same(_states().count(S.CHARGED), 0, "carico: finito")
	# Rallentato e confuso restano segnati fino alla fine del turno dopo.
	_new_duel([_fighter(MEDUSA, 1, [_made_up("water", _data(5.0)), _made_up("air", _data(5.0))]), _fighter(MEDUSA, 1, [_made_up("air", _data(5.0))])])
	_use(0, 1)
	_use(1, 1)
	_next_round()
	_check(_states().has(S.SLOW) and _states().has(S.CONFUSED) and not _states().is_waiting(S.SLOW), "rallentato e confuso: hanno agito, ma sono ancora da incassare")
	_next_round()
	_check(not _states().has(S.SLOW) and not _states().has(S.CONFUSED), "e alla fine del turno dopo non ci sono più")
	# Un giro in più: una volta sola.
	_new_duel([_fighter(MEDUSA)])
	_states().apply(S.WEAKENED)
	_states().extend_all()
	_states().extend_all()
	_same(_states().until[S.WEAKENED], 3, "un giro in più: una volta sola per stato")
	_states().apply(DuelStates.STUNNED)
	_states().extend_all()
	_same(_states().uses[DuelStates.STUNNED], 1, "un giro in più: mai lo stordito")


func _check_lost_attacks() -> void:
	var stun: DuelMoveData = _data(0.0)
	stun.effects = [_effect(Kind.STUN)]
	var move: TechniqueData = _made_up("water", stun)
	_new_duel([_fighter(MEDUSA, 1, [move]), _fighter(MEDUSA, 1, [move]), _fighter(MEDUSA, 1, [move])])
	var per_round: PackedInt32Array = []
	for round: int in 4:
		_duel._focus = 100.0
		var before: int = _count("boss_attack_started")
		for who: int in 3:
			_use(who, 1)
		_next_round()
		per_round.append(_count("boss_attack_started") - before)
	_same(per_round, PackedInt32Array([1, 2, 1, 2]), "tre stordimenti a giro: il boss perde un attacco solo, e mai in due turni di fila")
	_new_duel([_fighter(MEDUSA, 1, [move])])
	_use(0, 1)
	_next_round()
	_row(0)
	_check(_notes[1].contains("in guardia"), "la riga dice che è in guardia (%s)" % _notes[1])
	_use(0, 1)
	_check(_states().is_waiting(S.SLOW) and not _states().is_waiting(DuelStates.STUNNED), "in guardia lo stordimento lo lascia solo rallentato")


func _check_open_bonuses() -> void:
	var move: TechniqueData = _made_up("water", _data(20.0))
	_new_duel([_fighter(MEDUSA, 1, [move])])
	_states().apply(S.ARMOR_BROKEN)
	_states().apply(S.CORRUPTED)
	_row(0)
	_same(_damages[1], 31, "bonus aperti: armatura (25%) e corrotto (30%) si sommano")
	_duel._down = true
	_duel.boost_team(0.5, 1)
	_row(0)
	_same(_damages[1], 40, "bonus aperti: insieme non passano +100%")


func _line(values: Dictionary) -> DuelLineData:
	var line: DuelLineData = DuelLineData.new()
	line.display_name = "prova"
	for key: String in values:
		line.set(key, values[key])
	return line


# Un mostro con una meccanica inventata.
func _with_line(values: Dictionary, share: float, moves: Array = []) -> DuelFighter:
	var fighter: DuelFighter = _fighter(MEDUSA, 1, moves)
	fighter.monster = fighter.monster.duplicate() as MonsterData
	fighter.monster.duel_line = _line(values)
	fighter.line_share = share
	return fighter


func _check_line_rules() -> void:
	var move: TechniqueData = _made_up("water", _data(20.0))
	_new_duel([_with_line({"gain_base_attack": 1, "fade": 1, "move_damage_per_notch": 0.06}, 0.4, [move])])
	_same(_duel._lines.value(0), 2, "linea: entra con le tacche in proporzione (40% = 2)")
	_same(_damages[1], 22, "linea: +6% di danno alle mosse per tacca")
	_use(0, 0)
	_same(_duel._lines.value(0), 3, "linea: l'attacco base la alimenta")
	_next_round()
	_same(_duel._lines.value(0), 3, "linea: alimentata, non cala")
	_next_round()
	_same(_duel._lines.value(0), 2, "linea: non alimentata, cala di 1")
	_new_duel([_with_line({"gain_base_attack": 1, "full_focus": 15.0}, 1.0)], 50.0)
	_same(_duel._lines.value(0), 4, "batteria piena a fine partita: entra con 4 tacche")
	_use(0, 0)
	_check(_duel._lines.value(0) == 0 and is_equal_approx(_duel._focus, 50.0 + 6.0 + 15.0), "a 5 si svuota da sola e dà 15 Focus (%.0f)" % _duel._focus)
	_new_duel([_with_line({"gain_per_round": 1, "full_tamer_taken": 0.25}, 0.8)])
	_same(_duel._moves.tamer_taken_multiplier(), 1.0, "fame a 4: il domatore prende il danno normale")
	_next_round()
	_same(_duel._moves.tamer_taken_multiplier(), 1.25, "fame a 5 al giro dopo: il domatore prende il 25% in più")
	_new_duel([_with_line({"tick_damage": 3.0, "gain_per_round": 1, "gain_needs_one": true}, 0.0)])
	_next_round()
	_same(_duel._lines.value(0), 0, "rovi: da zero non crescono da soli")
	_duel._lines.gain(0, 2)
	_same(_only_ticks(), 6, "rovi: 3 danni l'uno a inizio turno del boss")
	_finish_round()
	_same(_duel._lines.value(0), 3, "rovi: se ce n'è almeno uno, +1 a giro")
	_new_duel([_with_line({"dig_gain": 3, "dig_name": "Scava", "base_damage_per_notch": 0.2}, 0.0), _fighter(FURETTO)])
	_same(_names[_names.size() - 1], "Scava", "scava: è la voce in più")
	_use(0, 1)
	_check(_duel._lines.value(0) == 3 and not _duel._targetable(0), "scava: +3 e il boss non può mirarla")
	_duel._moves.taunt_by = 0
	_next_round()
	_same(_all("boss_target_changed")[0][0], -1, "sottoterra: anche se provoca, il boss guarda altrove")
	_row(0)
	_check(_usable[1] == 0, "sottoterra: non può scavare ancora (%s)" % _notes[1])
	_same(_use(0, 0), 16, "attacco base con 3 tacche: +60%")
	_check(_duel._lines.value(0) == 0 and _duel._targetable(0), "le spende, ed è di nuovo fuori")


func _check_free_actions() -> void:
	var move: TechniqueData = _made_up("water", _data(20.0))
	_new_duel([_with_line({"gain_base_attack": 1, "free_attack_from": 3}, 0.6, [move])], 50.0)
	_same(_use(0, 1), 30, "battito a 3: dopo la mossa un attacco base gratis")
	_check(is_equal_approx(_duel._focus, 35.0) and _duel._lines.value(0) == 4, "non ridà Focus (%.0f) ma alimenta la linea" % _duel._focus)
	var again: DuelMoveData = _data(0.0)
	again.effects = [_effect(Kind.REPEAT)]
	_new_duel([_fighter(MEDUSA, 1, [_made_up("lightning", again)]), _fighter(TARTARUGA, 1, [move])], 50.0)
	_use(0, 1)
	_same(_use(1, 1), 40, "doppia: la mossa dopo parte due volte")
	_same(_duel._focus, 20.0, "e si paga una volta")
	# Il boss muore per una cosa che resta: il duello finisce una volta sola.
	var stay: DuelMoveData = _data(1.0)
	stay.effects = [_effect(Kind.LINGER, {"turns": 3, "damage": 50.0}), _effect(Kind.TRAP, {"damage": 50.0})]
	_new_duel([_fighter(MEDUSA, 1, [_made_up("water", stay)])], 100.0, [], 40.0)
	_use(0, 1)
	_next_round()
	_check(_all("duel_ended") == [[true]] and _count("boss_attack_started") == 0, "il boss che cade per una cosa che resta: vittoria, una volta sola")
	_new_duel([_fighter(MEDUSA, 1, [_made_up("water", stay)])], 100.0, [], 80.0)
	_use(0, 1)
	_next_round()
	_check(_all("duel_ended") == [[true]] and _count("boss_attack_started") == 0, "e anche per una trappola")

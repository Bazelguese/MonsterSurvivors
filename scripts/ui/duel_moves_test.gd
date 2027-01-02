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
var _reactions: PackedStringArray = []
var _closes: PackedByteArray = []
## Segnali: nome -> elenco di argomenti.
var _events: Dictionary = {}
## La Potenza di una squadra vera a fine partita (la stessa di test_duel_balance).
const REFERENCE_POWER: float = 2.0
## Il nome dell'ultimo segnale arrivato.
var _last_signal: String = ""
## Come si difende nel turno del boss: "none", "parry", "dodge".
var _defense: String = "dodge"
var _rings: Array = []  # secondi che mancano ai colpi con l'anello a schermo


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# E le condizioni proprie di ogni chiusura; chi prepara per un compagno lo prova test_duel_preparations.
	(load("res://data/config/duel.tres") as DuelConfig).preparations = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Fondamenta", _check_foundations)
	_group("Tabella", _check_table)
	_group("Fuoco", _check_fire)
	_group("Acqua", _check_water)
	_group("Terra", _check_earth)
	_group("Natura", _check_nature)
	_group("Aria", _check_air)
	_group("Fulmine", _check_lightning)
	_group("Metallo", _check_metal)
	_group("Corruzione", _check_corruption)
	_group("Corpo", _check_body)
	_group("Comuni", _check_common)
	_group("Revisione", _check_review)
	_group("Scoperto, Focus e trappole", _check_leftovers)
	_group("Misura", _check_biggest)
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
	# I conti sono scritti sui suoi quattro attacchi: quelli che aggiunge il corpo li prova test_duel_blows.
	_boss.body = null
	_boss.types = types
	_boss.max_hp = hp
	# Attacchi semplici: tre colpi da 10, senza elemento.
	var attack: BossAttackData = BossAttackData.new()
	attack.display_name = "Prova"
	attack.damage_per_hit = 10.0
	attack.hit_delays = PackedFloat32Array([1.2, 0.8, 0.8])
	attack.ring_seconds = 0.8
	var attacks: Array[BossAttackData] = [attack]
	_boss.attacks = attacks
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
	_last_signal = signal_name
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
			_reactions = args[7]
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
	_check(_all("boss_states_changed").back()[0].has("carico ×3: scarica da 15"), "carico: si legge quanto farà la prossima scarica %s" % [_all("boss_states_changed").back()])
	_same(_use(1, 1), 10 + 15 + 30, "carico: due colpi, due scariche, da 15 e da 30: la seconda dello stesso giro fa il doppio")
	_check(_all("boss_states_changed").back()[0].has("carico: scarica da 45"), "carico: dopo due, la prossima fa il triplo %s" % [_all("boss_states_changed").back()])
	_same(_use(2, 0), 10 + 45, "carico: anche l'attacco base ne fa scattare una, la terza del giro")
	_same(_states().count(S.CHARGED), 0, "carico: finito")
	_next_round()
	_use(0, 1)
	_same(_use(1, 1), 10 + 15 + 30, "carico: al giro dopo si ricomincia da 15")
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
	stun.guard_note = "in guardia: lo rallenta e basta"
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


# Trovati dalla revisione finale: cosa dicono le righe quando il boss è in
# guardia, le barriere quando salta il turno, e niente dopo la fine.
func _check_review() -> void:
	# Ogni mossa che fa perdere un attacco ha la sua frase per il boss in guardia.
	for path: String in TABLE:
		var data: DuelMoveData = load("res://data/duel_moves/%s.tres" % path)
		var stops: bool = data.effects.any(func(effect: DuelMoveEffect) -> bool: return effect.kind == Kind.STUN or effect.stops)
		if stops:
			_check(data.guard_note.contains("in guardia"), "%s: ha la frase per il boss in guardia" % path)
	var guard_rows: Array[Array] = [[MEDUSA, "signatures/transfix"], [TASSO, "signatures/third_eye"], [TARTARUGA, "signatures/bear_trap"], [LUMACA, "nature/flytrap"]]
	for row: Array in guard_rows:
		_with(row[0], [row[1]], 0.0, 3)
		_row(0)
		var free: String = _notes[1]
		_duel._lost_last_turn = true
		_duel._emit_states()
		_duel._offer()
		_check(not free.contains("guardia") and (free.contains("salta") or free.contains("ferma")), "%s: di solito promette l'attacco perso (%s)" % [row[1], free])
		_check(_notes[1].contains("in guardia") and not _notes[1].contains("salta") and not _notes[1].contains("lo ferma"), "%s in guardia: non promette l'attacco perso (%s)" % [row[1], _notes[1]])
		_check((_all("boss_states_changed")[-1][0] as PackedStringArray).has("in guardia"), "e fra gli stati del boss c'è scritto")
	_with(TARTARUGA, ["metal/hedgehog"])
	_use(0, 1)
	_duel._moves.end_boss_turn(false)
	_same(_duel._moves.barrier_life(), 25, "la barriera aspetta se il boss salta il turno")
	_duel._moves.end_boss_turn(true)
	_same(_duel._moves.barrier_life(), 0, "e finisce dopo un turno in cui ha attaccato")
	# Il domatore va giù coi triboli in campo: dopo la fine non succede niente.
	_with(TARTARUGA, ["metal/caltrops"])
	_use(0, 1)
	_defense = "none"
	_duel._tamer_hp = 1
	_next_round()
	_check(_duel.is_over() and _last_event() == "duel_ended", "domatore a zero coi triboli: l'ultimo segnale è la fine (è: %s)" % _last_event())
	# Il riccio finisce il boss.
	_with(TARTARUGA, ["metal/hedgehog"])
	_use(0, 1)
	_defense = "none"
	_duel._boss_hp = 1
	_next_round()
	_check(_duel.is_over() and _count("duel_ended") == 1 and _last_event() == "duel_ended", "boss a zero per il riccio: l'ultimo segnale è la fine (è: %s)" % _last_event())
	# La scossa di una parata finisce il boss, coi triboli in campo.
	_with(TARTARUGA, ["metal/caltrops"], 0.0, 1, ["lightning/static_pulse"])
	_use(0, 1)
	_use(1, 1)
	_defense = "parry"
	_duel._boss_hp = 1
	_next_round()
	_check(_duel.is_over() and _count("duel_ended") == 1 and _last_event() == "duel_ended", "boss a zero per una scossa: l'ultimo segnale è la fine (è: %s)" % _last_event())


# I difetti piccoli rimasti dopo la revisione.
func _check_leftovers() -> void:
	# Lo scoperto non si spreca.
	_with(TASSO, ["corruption/wither"])
	_expose(1, 1)
	_use(0, 1)
	_same(_duel._moves.exposed_uses, 1, "Wither toglie una parte fissa: non consuma lo scoperto")
	_with(FURETTO, ["fire/powder_keg"])
	_use(0, 1)
	_expose(1, 1)
	_same(_next_round(), 40, "Powder Keg scoppia da sola: senza lo scoperto")
	_same(_duel._moves.exposed_uses, 1, "e lo scoperto resta da usare a chi gioca")
	_with(COLIBRI, ["air/dust_devil"])
	_expose(0, 2)
	_use(0, 1)
	_same(_duel._moves.exposed_uses, 2, "un altro scoperto non accorcia quello da due mosse")
	_with(COLIBRI, ["air/dust_devil"])
	_row(0)
	_check(not _notes[1].contains("nessun altro"), "Dust Devil con gli altri in piedi: niente avviso (%s)" % _notes[1])
	_duel._fighter_down[1] = 1
	_duel._fighter_down[2] = 1
	_duel._offer()
	_check(_notes[1].contains("nessun altro in piedi") and not _notes[1].contains("alla mossa di un altro") and _usable[1] == 1, "da solo: la riga dice che lo scoperto non serve (%s)" % _notes[1])
	_new_duel([_fighter(MEDUSA, 3, ["signatures/transfix"])])
	_check(_notes[1].contains("nessun altro in piedi"), "e anche Transfix, che lo dà allo stadio 3 (%s)" % _notes[1])
	# Senza Focus: la riga dice quanto manca, e non si accende.
	_with(FURETTO, ["signatures/fleche", "fire/flare"], 1.0, 1, [], 12.5)
	_row(0)
	_check(_usable[1] == 0 and _notes[1].begins_with("mancano 28 Focus") and not _notes[1].contains("CHIUDE!"), "Flèche con 12,5 Focus: %s" % _notes[1])
	_check(_notes[2].begins_with("mancano 3 Focus"), "Flare: %s" % _notes[2])
	_duel._focus = 14.0
	_duel._offer()
	_check(_notes[2].begins_with("manca 1 Focus"), "al singolare: %s" % _notes[2])
	_duel._focus = 100.0
	_duel._offer()
	_check(not _notes[1].contains("manca") and _notes[1].begins_with("CHIUDE!"), "col Focus: %s" % _notes[1])
	# Le trappole armate hanno un tetto.
	var limit: int = _duel.config.traps_max
	_with(TARTARUGA, ["metal/tripwire", "metal/caltrops", "metal/can_opener"])
	for k: int in limit:
		_row(0)
		_check(_usable[1] == 1, "trappola %d: si può mettere" % (k + 1))
		_duel._moves.run(0, 1, -1)
	_row(0)
	_check(_usable[1] == 0 and _usable[2] == 0 and _notes[1] == "già %d trappole in campo" % limit, "piene: né Tripwire né Caltrops (%s)" % _notes[1])
	_check(_usable[3] == 1, "le altre mosse sì")
	_duel._moves.run(0, 1, -1)
	_same(_duel._moves.traps_armed(), limit, "e una mossa doppia non passa il tetto")


# Il boss è scoperto per le prossime uses mosse, grazie al mostro by.
func _expose(by: int, uses: int) -> void:
	_duel._moves.exposed_by = by
	_duel._moves.exposed_uses = uses


# Un colpo preparato al meglio non toglie più di un terzo della vita del boss
# (docs/MOSSE_DUELLO.md, sezione 8): boss vero a terra, bonus aperti al tetto,
# ogni condizione della mossa vera, mostro allo stadio 3 con Potenza 2.
func _check_biggest() -> void:
	var real: BossData = load("res://data/bosses/rampasso.tres")
	var sizes: Dictionary = {}
	for path: String in TABLE:
		var user: String = _user_of(path)
		# Le mosse del corpo le usano tutti: si guarda il mostro che fa più male.
		var users: Array = [user] if not path.begins_with("body/") else [FURETTO, MEDUSA, TALPA, LUMACA, COLIBRI, LEMURE, TARTARUGA, TASSO]
		for who: String in users:
			var main: DuelFighter = _fighter(who, 3, [_held(path, who)])
			main.power_multiplier = REFERENCE_POWER
			main.line_share = 1.0
			_new_duel([main, _fighter(TARTARUGA)], 100.0, real.types, real.max_hp)
			_everything_true(who)
			var data: DuelMoveData = main.moves[0].duel if main.moves[0].duel != null else main.moves[0].source_file().duel
			if not data.strikes():
				continue
			_duel._boss_hp = int(real.max_hp * 0.2)
			var name_now: String = "%s (%s)" % [path, who]
			sizes[name_now] = _duel._moves.forecast(0, 1, data).damage / real.max_hp
	var names: Array = sizes.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return sizes[a] > sizes[b])
	print("I colpi più grossi, tutto al meglio (parte della vita del boss):")
	for k: int in 12:
		print("  %s: %.0f%%" % [names[k], sizes[names[k]] * 100.0])
	_check(sizes[names[0]] <= 1.0 / 3.0 + 0.005, "nessun colpo toglie più di un terzo della vita del boss (il più grosso: %s, %.1f%%)" % [names[0], sizes[names[0]] * 100.0])


# Tutte le condizioni vere insieme.
func _everything_true(who: String) -> void:
	for state: int in [S.BURN, S.SLOW, S.UNBALANCED, S.WEAKENED, S.CONFUSED, S.CHARGED, S.ARMOR_BROKEN, S.CORRUPTED, DuelStates.STUNNED]:
		_states().apply(state, 5)
	_duel._lines._values[0] = 5
	_duel._down = true
	_duel._stagger = 4
	_duel._parries = 9
	_duel._acted[1] = 0
	_duel._moves.exposed_by = 1
	_duel._moves.exposed_uses = 1
	_duel._moves.hooked_until = 99
	for k: int in 4:
		_duel._moves.placed.append(_duel._moves._place(_effect(Kind.LINGER, {"turns": 2}), 0, 1))


func _last_event() -> String:
	return _last_signal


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
	_same(_use(1, 1), 30, "doppia: la mossa dopo parte due volte, la seconda a metà")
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


# --- La tabella delle mosse: peso, ruolo e danno al lancio ---

const L: int = DuelMoveData.Weight.LIGHT
const M: int = DuelMoveData.Weight.MEDIUM
const P: int = DuelMoveData.Weight.HEAVY
const PREP: int = DuelMoveData.Role.PREPARE
const PUSH: int = DuelMoveData.Role.PUSH
const CLOSE: int = DuelMoveData.Role.CLOSE

## Mossa -> [peso, ruolo, danno al lancio su un boss neutro e senza stati].
const TABLE: Dictionary = {
	"fire/flare": [L, PUSH, 20], "fire/hot_breath": [L, PREP, 12], "fire/fan_the_flames": [L, PREP, 0],
	"fire/flame_lance": [L, PUSH, 18], "fire/blaze_trail": [M, PREP, 0], "fire/lava_flow": [M, PREP, 0],
	"fire/wildfire": [P, PREP, 0], "fire/powder_keg": [P, CLOSE, 0],
	"signatures/riposte": [L, PREP, 14], "signatures/fleche": [P, CLOSE, 40],
	"water/water_jet": [L, PUSH, 18], "water/sea_spray": [L, PREP, 0], "water/ripple": [L, PUSH, 14],
	"water/rogue_wave": [M, PUSH, 28], "water/downpour": [M, PUSH, 16], "water/bubble_guard": [L, PREP, 0],
	"water/hot_spring": [M, PREP, 0], "water/ebb_tide": [P, PUSH, 0],
	"signatures/transfix": [M, PREP, 0], "signatures/maelstrom": [M, PREP, 12],
	"earth/tremor": [L, PREP, 8], "earth/boulder_toss": [M, CLOSE, 28], "earth/ground_pound": [M, PUSH, 20],
	"earth/sinkhole": [M, PREP, 15], "earth/crystal_shower": [M, PREP, 28], "earth/upheaval": [P, PREP, 45],
	"earth/rampart": [L, PREP, 0], "signatures/fault_line": [M, CLOSE, 24], "signatures/undermine": [P, CLOSE, 40],
	"nature/spore_burst": [L, PREP, 8], "nature/fairy_ring": [L, PREP, 0], "nature/puffball": [L, PREP, 0],
	"nature/bramble_patch": [M, PREP, 10], "nature/thorn_volley": [M, PUSH, 30], "nature/flytrap": [M, PREP, 0],
	"nature/honeypot": [M, PREP, 0], "nature/sproutlings": [P, PREP, 0],
	"signatures/unfurl": [M, CLOSE, 10], "signatures/frond_fan": [M, PREP, 25],
	"air/wind_shear": [L, PUSH, 16], "air/sirocco": [L, PREP, 8], "air/slipstream": [M, PREP, 24],
	"air/headwind": [M, PUSH, 24], "air/needlestorm": [M, PUSH, 30], "air/dust_devil": [M, PREP, 10],
	"air/second_wind": [M, PREP, 0], "air/downdraft": [P, CLOSE, 50],
	# Wing Frenzy riempie il battito: segue subito l'attacco base gratis (10).
	"signatures/wing_frenzy": [L, PREP, 10], "signatures/heartpiercer": [P, CLOSE, 40],
	"lightning/skybolt": [L, PUSH, 20], "lightning/ball_lightning": [L, PREP, 5], "lightning/static_pulse": [L, PREP, 10],
	# Flash Step qui è la prima azione del turno: 26 + 50%.
	"lightning/flash_step": [M, PUSH, 39], "lightning/forked_lightning": [M, CLOSE, 20], "lightning/thunderhead": [P, PUSH, 30],
	"lightning/quick_charge": [M, PREP, 0], "lightning/overclock": [P, PREP, 0],
	"signatures/blow_a_fuse": [M, CLOSE, 12], "signatures/stormcatcher": [P, PREP, 24],
	"metal/can_opener": [L, PREP, 8], "metal/caltrops": [L, PREP, 0], "metal/bayonet_charge": [M, CLOSE, 24],
	"metal/railshot": [M, CLOSE, 26], "metal/tripwire": [M, PREP, 0], "metal/ironclad": [M, PREP, 0],
	"metal/hedgehog": [P, PREP, 0], "metal/coup_de_grace": [P, CLOSE, 45],
	"signatures/bear_trap": [M, PREP, 0], "signatures/clamp_down": [P, CLOSE, 45],
	"corruption/miasma": [L, PREP, 8], "corruption/contagion": [M, PUSH, 16], "corruption/blight": [M, PREP, 12],
	"corruption/bloodlust": [M, PREP, 0], "corruption/shadow_brood": [P, PREP, 0],
	# Wither: il 6% di 100000.
	"corruption/wither": [P, CLOSE, 6000], "corruption/grave_burst": [P, CLOSE, 48],
	"signatures/doomlight": [M, CLOSE, 0], "signatures/harbinger": [P, PREP, 0],
	"signatures/heatseeker": [M, CLOSE, 26], "signatures/fire_lily": [P, CLOSE, 36], "signatures/coil_shot": [L, PREP, 15],
	"signatures/tide_cannon": [P, CLOSE, 34], "signatures/gatekeeper": [M, PREP, 0], "signatures/khamsin": [P, PREP, 0],
	"signatures/pile_driver": [M, CLOSE, 24], "signatures/full_throttle": [L, PREP, 0], "signatures/buried_bolt": [L, PREP, 6],
	"signatures/glass_quake": [P, CLOSE, 32], "body/bodyguard": [L, PREP, 0], "signatures/peekaboo": [L, PREP, 0],
	"signatures/last_laugh": [P, PREP, 0], "signatures/make_a_wish": [M, PREP, 0], "signatures/lions_tooth": [P, CLOSE, 13],
	"signatures/third_eye": [L, PREP, 0], "signatures/ravage": [P, CLOSE, 40],
	"body/whiplash": [L, CLOSE, 16], "body/flurry": [L, PUSH, 20], "body/evil_eye": [L, PREP, 0],
	"body/wing_buffet": [L, PREP, 0], "body/tangle": [L, PREP, 0], "body/latch_on": [M, PREP, 0], "body/backlash": [M, PUSH, 0], "body/feast": [M, PUSH, 24], "body/chomp": [M, CLOSE, 26],
	"body/rend": [M, CLOSE, 22], "body/tail_sweep": [M, PUSH, 26], "body/feather_dart": [M, PUSH, 20],
	"body/eye_beam": [M, CLOSE, 18],
	# Battering Ram a vita piena: 26 + 30%.
	"body/battering_ram": [M, PUSH, 34], "body/grapple": [M, PREP, 0],
	# Le mosse a due scheletri. Bloodletting e Taproot non dipendono da stati o cose in campo.
	"fire/pass_the_torch": [L, PUSH, 15], "metal/whetstone": [M, PUSH, 14], "body/stampede": [M, PUSH, 22], "nature/taproot": [M, PUSH, 22],
	"corruption/bloodletting": [M, PUSH, 22], "lightning/live_wire": [L, PREP, 10], "water/flotsam": [M, PUSH, 22], "body/hit_and_run": [L, PUSH, 15],
	# La seconda serie.
	"fire/backdraft": [M, PREP, 0], "water/flash_flood": [M, PUSH, 15], "earth/mud_pack": [M, PREP, 0], "nature/nectar_theft": [L, PUSH, 15],
	"air/crosswind": [M, PREP, 0], "lightning/jump_start": [M, PUSH, 0], "metal/shrapnel": [M, PUSH, 22], "corruption/scapegoat": [M, PREP, 0],
	# Il terzo gruppo di mostri.
	"signatures/hothead": [M, CLOSE, 20], "signatures/hardheaded": [M, PREP, 0], "body/head_on": [L, PUSH, 15], "body/shriek": [M, PREP, 0],
	"signatures/ballast_drop": [M, CLOSE, 22], "signatures/lodestone": [M, PREP, 0],
	"signatures/talon_drop": [M, CLOSE, 24], "signatures/grim_visage": [P, PREP, 0],
	"signatures/spare_gill": [L, PREP, 9], "signatures/gill_tide": [P, PREP, 0],
	"signatures/snout_shot": [L, CLOSE, 12], "signatures/drifting_garden": [M, PREP, 0], "signatures/velvet_rub": [L, PREP, 0], "signatures/shedding_bolt": [P, CLOSE, 24],
	"signatures/hair_trigger": [L, CLOSE, 12], "signatures/updraft_glide": [M, PREP, 0], "signatures/frill_fright": [M, PREP, 0], "signatures/corona_dash": [P, PREP, 0],
	"body/hoist": [P, PREP, 0],
	"signatures/clay_cast": [L, PREP, 0], "signatures/memory_lane": [P, CLOSE, 11], "signatures/puff_up": [M, PREP, 0], "signatures/hot_air": [M, CLOSE, 8],
	"signatures/rekindle": [M, CLOSE, 8], "signatures/full_bloom": [P, PREP, 0], "signatures/follow_the_leader": [M, PREP, 0], "signatures/crunch_time": [P, CLOSE, 30],
	"body/pinpoint": [L, PUSH, 15],
	"signatures/big_mouth": [M, PREP, 0], "signatures/empty_nest": [P, CLOSE, 9], "signatures/deep_dive": [M, CLOSE, 17], "signatures/hall_of_mirrors": [P, PREP, 0],
	"signatures/pins_and_needles": [L, PREP, 5], "signatures/bolt_from_the_blue": [P, CLOSE, 9], "signatures/spotlight": [L, PREP, 0], "signatures/lights_out": [M, CLOSE, 18],
	"signatures/hot_pursuit": [M, PREP, 30], "signatures/burnout": [M, CLOSE, 8], "signatures/deep_breath": [M, PREP, 0], "signatures/eye_of_the_storm": [P, CLOSE, 18],
	"signatures/bone_to_pick": [M, CLOSE, 24], "signatures/bare_bones": [P, PREP, 0], "signatures/all_wrapped_up": [L, PREP, 0], "signatures/cutting_edge": [P, CLOSE, 8],
	"signatures/ringside": [M, PREP, 0], "signatures/face_the_music": [P, CLOSE, 14], "signatures/punch_drunk": [L, PREP, 13], "signatures/burst_your_bubble": [P, CLOSE, 8],
	"signatures/break_new_ground": [M, PREP, 0], "signatures/no_stone_unturned": [P, CLOSE, 9], "signatures/thorn_in_the_side": [L, PREP, 0], "signatures/heads_or_tails": [P, CLOSE, 36],
	"signatures/family_ties": [M, PREP, 0], "signatures/chip_off_the_old_block": [P, CLOSE, 9], "signatures/fly_by_night": [L, PREP, 6], "signatures/perfect_storm": [P, CLOSE, 10],
	"signatures/hook_line_and_sinker": [L, PREP, 6], "signatures/bigger_fish_to_fry": [P, CLOSE, 10], "signatures/scratch_the_surface": [M, PREP, 5], "signatures/get_the_ball_rolling": [P, CLOSE, 9],
	"signatures/lead_by_the_nose": [L, PREP, 10], "signatures/straight_to_the_point": [P, CLOSE, 20], "signatures/joined_at_the_hip": [L, PREP, 0], "signatures/off_with_her_head": [P, CLOSE, 72],
	"signatures/daylight_robbery": [L, PREP, 10], "signatures/cough_it_up": [P, CLOSE, 10], "signatures/in_over_your_head": [M, PREP, 0], "signatures/take_the_plunge": [P, CLOSE, 15],
	"signatures/turn_the_tide": [L, PREP, 0], "signatures/swallow_whole": [P, CLOSE, 24], "signatures/a_line_in_the_sand": [L, PREP, 0], "signatures/castles_in_the_air": [P, CLOSE, 9],
	"signatures/bite_the_dust": [L, PREP, 4], "signatures/by_leaps_and_bounds": [P, CLOSE, 19], "signatures/pearls_before_swine": [L, PREP, 0], "signatures/come_full_circle": [P, CLOSE, 9],
	"signatures/high_five": [L, PREP, 0], "signatures/opposites_attract": [P, CLOSE, 9], "signatures/with_open_arms": [M, PREP, 0], "signatures/bite_off_more_than_you_can_chew": [P, CLOSE, 21],
	"common/assalto": [L, PUSH, 18], "common/stuzzica": [L, PREP, 0], "common/incoraggia": [M, PREP, 0],
	"common/lecca_ferite": [M, PREP, 0], "common/riparo": [L, PREP, 0], "common/spallata": [L, PREP, 0], "common/buca": [M, PREP, 0],
}
## I gruppi di TABLE e il mostro che li usa.
const USERS: Dictionary = {"fire": FURETTO, "water": MEDUSA, "earth": TALPA, "nature": LUMACA, "air": COLIBRI,
	"lightning": LEMURE, "metal": TARTARUGA, "corruption": TASSO, "body": MEDUSA, "common": FURETTO}
const SIGNATURES: Dictionary = {"riposte": FURETTO, "fleche": FURETTO, "transfix": MEDUSA, "maelstrom": MEDUSA,
	"fault_line": TALPA, "undermine": TALPA, "unfurl": LUMACA, "frond_fan": LUMACA, "wing_frenzy": COLIBRI,
	"heartpiercer": COLIBRI, "blow_a_fuse": LEMURE, "stormcatcher": LEMURE, "bear_trap": TARTARUGA,
	"clamp_down": TARTARUGA, "third_eye": TASSO, "ravage": TASSO, "doomlight": "falena", "harbinger": "falena",
	"heatseeker": "scarabeo", "fire_lily": "scarabeo", "coil_shot": "barracuda", "tide_cannon": "barracuda", "gatekeeper": "sfinge", "khamsin": "sfinge",
	"pile_driver": "squalo", "full_throttle": "squalo", "buried_bolt": "lombrico", "glass_quake": "lombrico", "bodyguard": "lombrico",
	"peekaboo": "coniglio", "last_laugh": "coniglio", "make_a_wish": "leone", "lions_tooth": "leone",
	"hothead": "agnello", "hardheaded": "agnello", "head_on": "agnello",
	"ballast_drop": "scorpione", "lodestone": "scorpione",
	"talon_drop": "pipistrello", "grim_visage": "pipistrello", "spare_gill": "axolotl", "gill_tide": "axolotl",
	"snout_shot": "cavalluccio", "drifting_garden": "cavalluccio", "velvet_rub": "cervo", "shedding_bolt": "cervo",
	"hair_trigger": "scoiattolo", "updraft_glide": "scoiattolo", "frill_fright": "clamidosauro", "corona_dash": "clamidosauro",
	"clay_cast": "elefante", "memory_lane": "elefante", "puff_up": "pescepalla", "hot_air": "pescepalla",
	"rekindle": "upupa", "full_bloom": "upupa", "follow_the_leader": "formica", "crunch_time": "formica",
	"big_mouth": "cuculo", "empty_nest": "cuculo", "deep_dive": "martin", "hall_of_mirrors": "martin",
	"pins_and_needles": "istrice", "bolt_from_the_blue": "istrice", "spotlight": "lucciola", "lights_out": "lucciola",
	"hot_pursuit": "ghepardo", "burnout": "ghepardo", "deep_breath": "rana", "eye_of_the_storm": "rana",
	"bone_to_pick": "gipeto", "bare_bones": "gipeto", "all_wrapped_up": "bruco", "cutting_edge": "bruco",
	"ringside": "grillo", "face_the_music": "grillo", "punch_drunk": "canocchia", "burst_your_bubble": "canocchia",
	"break_new_ground": "casuario", "no_stone_unturned": "casuario", "thorn_in_the_side": "diavolo", "heads_or_tails": "diavolo",
	"family_ties": "cactus", "chip_off_the_old_block": "cactus", "fly_by_night": "calamaro", "perfect_storm": "calamaro",
	"hook_line_and_sinker": "rana_pescatrice", "bigger_fish_to_fry": "rana_pescatrice", "scratch_the_surface": "chitone", "get_the_ball_rolling": "chitone",
	"lead_by_the_nose": "vespa", "straight_to_the_point": "vespa", "joined_at_the_hip": "planaria", "off_with_her_head": "planaria",
	"daylight_robbery": "fregata", "cough_it_up": "fregata", "in_over_your_head": "ragno", "take_the_plunge": "ragno",
	"turn_the_tide": "megattera", "swallow_whole": "megattera", "a_line_in_the_sand": "granchio", "castles_in_the_air": "granchio",
	"bite_the_dust": "ratto_canguro", "by_leaps_and_bounds": "ratto_canguro", "pearls_before_swine": "serpente", "come_full_circle": "serpente",
	"high_five": "geco", "opposites_attract": "geco", "with_open_arms": "stella_canestro", "bite_off_more_than_you_can_chew": "stella_canestro"}


func _user_of(path: String) -> String:
	return SIGNATURES[path.get_file()] if path.begins_with("signatures/") else USERS[path.get_base_dir()]


# La mossa come la tiene il mostro nel gioco: quelle del corpo prendono il suo elemento.
func _held(path: String, user: String) -> TechniqueData:
	var move: TechniqueData = load("res://data/moves/%s.tres" % path)
	if path.begins_with("common/"):
		return move.fitted_to(load("res://data/monsters/%s.tres" % user), 0)
	if not path.begins_with("body/"):
		return move
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.origin = move
	copy.type = (load("res://data/monsters/%s.tres" % user) as MonsterData).primary_type
	return copy


func _check_table() -> void:
	_same(TABLE.size(), 213, "la tabella ha tutte le mosse")
	var on_disk: int = 0
	for folder: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption", "body", "signatures", "common"]:
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			on_disk += 1
			_check(TABLE.has(folder + "/" + file.get_basename()), "%s/%s è nella tabella" % [folder, file.get_basename()])
	_same(on_disk, 213, "e nella cartella ce ne sono altrettante")
	for path: String in TABLE:
		var want: Array = TABLE[path]
		var move: TechniqueData = _held(path, _user_of(path))
		if move.duel == null:
			_check(false, "%s: ha la versione da duello" % path)
			continue
		_new_duel([_fighter(_user_of(path), 1, [move]), _fighter(TARTARUGA), _fighter(MEDUSA)])
		# Tutti feriti, e una vita persa da riprendere: nessuna mossa è sprecata.
		_duel._tamer_hp = 50
		_duel._life_lost = PackedFloat32Array([10.0, 0.0, 0.0, 0.0])
		if path == "fire/fan_the_flames":
			_states().apply(S.BURN)
		elif path == "signatures/doomlight":
			_duel._moves.lines.gain(0, 2)
		elif path in ["signatures/full_bloom", "signatures/coil_shot", "signatures/buried_bolt", "signatures/make_a_wish"]:
			_duel._moves.lines.gain(0, 1)
		elif path == "signatures/lions_tooth":
			_duel._moves._set_flowers(1)
		_row(0)
		var ok: bool = move.duel.weight == want[0] and move.duel.role == want[1] and is_equal_approx(_costs[1], CONFIG.weight_costs[want[0]]) and _usable[1] == 1
		var note: String = _notes[1]
		var dealt: int = _use(0, 1, 2 if move.duel.effect_of(Kind.CHEER) != null or move.duel.effect_of(Kind.HONE) != null or path == "corruption/scapegoat" else 0)
		_check(ok and dealt == want[2], "%s: peso %d, ruolo %d, danno %d%s — %s" % [path, move.duel.weight, move.duel.role, dealt,
				"" if dealt == want[2] else " (atteso %d)" % want[2], note])
		_check(not move.duel.text.is_empty() and not note.is_empty() and not note.contains("{"), "%s: ha la frase per la partita e una nota nella riga" % path)
		# Lo stato del suo elemento, se colpisce subito.
		if want[2] > 0 and move.duel.strikes() and move.duel.leaves_state:
			_check(_states().has(move.type.element_state), "%s: lascia lo stato del suo elemento" % path)
		# Tre giri dopo: niente si rompe.
		for k: int in 3:
			_next_round()
		_check(_choosing(), "%s: il duello va avanti" % path)


# Il fighter in prova col suo aiutante; gli altri due posti non fanno niente.
func _with(user: String, moves: Array, share: float = 0.0, stage: int = 1, helper: Array = [], focus: float = 100.0) -> void:
	var held: Array = []
	for path: String in moves:
		held.append(_held(path, user))
	var main: DuelFighter = _fighter(user, stage, held)
	main.line_share = share
	_new_duel([main, _fighter(TARTARUGA, 1, helper), _fighter(MEDUSA)], focus)


# Un duello come quello di _with, ma il boss resiste all'elemento element.
func _resisting(element: TypeData) -> Array[TypeData]:
	for file: String in USERS:
		if file == "body":
			continue
		var type: TypeData = load("res://data/types/%s.tres" % file)
		var types: Array[TypeData] = [type]
		if CHART.matchup(element, types) < 0:
			return types
	return []


func _check_fire() -> void:
	_with(FURETTO, ["fire/flare", "fire/hot_breath", "fire/fan_the_flames", "fire/flame_lance"], 0.0, 1, ["fire/hot_breath"])
	_use(1, 1)
	_same(_states().count(S.BURN), 1, "Hot Breath: uno strato")
	var focus: float = _duel._focus
	_use(0, 1)
	_check(_states().count(S.BURN) == 1 and is_equal_approx(_duel._focus, focus - 15.0 + 5.0), "Flare su un boss che brucia: 5 Focus indietro, e nessuno strato in più")
	_with(FURETTO, ["fire/flare", "fire/flame_lance"])
	focus = _duel._focus
	_use(0, 1)
	_check(_states().count(S.BURN) == 0 and is_equal_approx(_duel._focus, focus - 15.0) and _duel._mark == load("res://data/types/fire.tres"), "Flare su un boss che non brucia: niente Focus, niente bruciatura, resta il segno")
	_with(FURETTO, ["fire/fan_the_flames", "fire/flame_lance"], 0.0, 1, ["fire/hot_breath"])
	_use(1, 1)
	_states().apply(S.BURN, 1)
	var hp: int = _duel._boss_hp
	_row(0)
	_check(_notes[1].contains("da 2 a 4"), "Fan the Flames: la riga dice da quanti a quanti (%s)" % _notes[1])
	_use(0, 1)
	_same([_states().count(S.BURN), hp - _duel._boss_hp], [4, 0], "Fan the Flames: raddoppia gli strati e non fa danno")
	_with(FURETTO, ["fire/fan_the_flames", "fire/flame_lance"])
	_row(0)
	_check(_usable[1] == 0 and _notes[1].begins_with("il boss non brucia"), "Fan the Flames: se non brucia non si può lanciare, e dice perché (%s)" % _notes[1])
	_with(FURETTO, ["fire/flame_lance"])
	_states().apply(S.ARMOR_BROKEN)
	_same(_use(0, 1), 34, "Flame Lance: con l'armatura rotta +50% (e il +25% per tutti)")
	_new_duel([_fighter(FURETTO, 1, ["fire/flame_lance", "fire/flare"])], 100.0, _resisting(load("res://data/types/fire.tres")))
	_row(0)
	_check(_damages[1] == 9 and _damages[2] == 10, "la resistenza conta anche per Flame Lance (%d, %d)" % [_damages[1], _damages[2]])
	var ticks: PackedInt32Array = []
	for case: Array in [["fire/blaze_trail", [14, 14, 0], "Blaze Trail: 14 all'inizio dei prossimi 2 turni del boss"], ["fire/lava_flow", [10, 10, 10, 0], "Lava Flow: 10 a turno per 3 turni"], ["fire/wildfire", [10, 20, 30, 0], "Wildfire: 10, 20, 30"]]:
		_with(FURETTO, [case[0]])
		_same(_use(0, 1), 0, "%s: al lancio nessun colpo" % case[0])
		_check(_states().count(S.BURN) == 0 and _duel._stagger == 0 and _duel._mark == load("res://data/types/fire.tres"), "lascia il segno, senza bruciatura né Squilibrio")
		ticks = []
		for k: int in (case[1] as Array).size():
			ticks.append(_only_ticks())
			_finish_round()
		_same(ticks, PackedInt32Array(case[1]), case[2])
	_with(FURETTO, ["fire/blaze_trail"])
	_use(0, 1)
	_same(_duel._lines.value(0), 2, "Blaze Trail: +2 ardore")
	_with(FURETTO, ["fire/lava_flow"], 0.0, 1, ["fire/hot_breath"])
	_use(1, 1)
	_use(0, 1)
	ticks = []
	for k: int in 6:
		ticks.append(_only_ticks())
		_finish_round()
	_same(ticks, PackedInt32Array([16, 16, 16, 6, 6, 0]), "Lava Flow: finché c'è, la bruciatura aspetta a spegnersi")
	# Senza colpire, una mossa che lascia il segno fa scattare la reazione che c'è.
	_with(FURETTO, ["fire/blaze_trail"], 0.0, 1, ["air/wind_shear"])
	_duel.chart.reactions = CHART.reactions
	_use(1, 1)
	_row(0)
	_check(not _reactions[1].is_empty(), "Blaze Trail sul segno dell'Aria: la riga promette la reazione (%s)" % _reactions[1])
	var before: int = _count("reaction_triggered")
	_use(0, 1)
	_same(_count("reaction_triggered"), before + 1, "e scatta")
	_check_powder_keg()
	_with(FURETTO, ["signatures/riposte"])
	_use(0, 1)
	_defense = "none"
	_same(_only_ticks(), 11, "Riposte: resta a 5 (più la bruciatura)")
	_same(_finish_round(), 20, "Riposte: il domatore è colpito più volte, il furetto risponde una volta con 20")
	_same(_duel._lines.value(0), 2, "Riposte: +2 ardore, e in quel turno non cala")
	_with(FURETTO, ["signatures/fleche"], 0.6)
	_row(0)
	_check(_damages[1] == 86 and _closes[1] == 1 and _notes[1].begins_with("CHIUDE!"), "Flèche con 3 tacche: 86, la riga si accende (%s)" % _notes[1])
	_same(_use(0, 1), 86, "Flèche: li fa davvero")
	_same(_duel._lines.value(0), 0, "Flèche: l'ardore è consumato")
	_same(_count("move_closed"), 1, "Flèche: ha chiuso")
	_same(_only_ticks(), 14, "Flèche: lascia fiamme da 8 (più la bruciatura)")


func _check_powder_keg() -> void:
	_with(FURETTO, ["fire/powder_keg"], 0.0, 1, ["fire/hot_breath"])
	_use(1, 1)
	_row(0)
	_check(_closes[1] == 1, "Powder Keg con la bruciatura: la riga si accende (%s)" % _notes[1])
	_same(_use(0, 1), 0, "Powder Keg: al lancio niente")
	_same(_next_round(), 6 + 51, "Powder Keg: la bruciatura fa 6, poi lo scoppio 40 + 11 per strato")
	_same(_states().count(S.BURN), 0, "Powder Keg: la bruciatura è consumata")
	_check(_duel.is_resting(0, 1), "Powder Keg: riposa")
	# Lo manda a terra scoppiando: ci resta per tutto il turno e salta il suo.
	_with(FURETTO, ["fire/powder_keg"])
	_use(0, 1)
	_duel._stagger = _duel._stagger_max - 1
	_states().apply(S.UNBALANCED)
	_next_round()
	_check(_duel._down, "Powder Keg che riempie lo Squilibrio: il boss è a terra nel turno del giocatore")
	var attacks: int = _count("boss_attack_started")
	_next_round()
	_check(_count("boss_attack_started") == attacks and not _duel._down, "salta il suo turno, poi si rialza")
	# Era già a terra: lo prende prima che si rialzi.
	_with(FURETTO, ["fire/powder_keg"])
	_use(0, 1)
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_same(_next_round(), 60, "Powder Keg su un boss a terra: +50% prima che si rialzi")
	_check(not _duel._down, "e poi si rialza")


func _check_water() -> void:
	_with(MEDUSA, ["water/water_jet", "water/rogue_wave"], 0.0, 1, ["water/sea_spray"])
	_use(1, 1)
	_same(_use(0, 1), 27, "Water Jet su un boss rallentato: +50%")
	_next_round()
	_check(_states().is_waiting(S.SLOW), "Sea Spray: il rallentato vale anche per il turno dopo")
	_same(_use(0, 2), 28, "Rogue Wave: danno")
	_same(_duel._stagger, 2, "Rogue Wave su un boss rallentato: la spinta vale doppio")
	_with(MEDUSA, ["water/sea_spray"])
	_same(_use(0, 1), 0, "Sea Spray: niente danno")
	_check(_duel._mark == null and _states().has(S.SLOW), "Sea Spray: rallenta e non lascia il segno")
	# Ripple: il segno vale per due reazioni, la seconda a metà.
	_with(MEDUSA, ["water/ripple", "water/downpour"], 0.0, 1, ["fire/flare", "lightning/skybolt"])
	_duel.chart.reactions = CHART.reactions
	_same(_use(0, 1), 14, "Ripple: un colpo solo")
	_check(_duel._mark_uses == 2 and _duel._mark != null and not _states().has(S.SLOW), "Ripple: segno per due reazioni, senza rallentare")
	var before: int = _count("reaction_triggered")
	_use(1, 1)
	_check(_count("reaction_triggered") == before + 1 and _duel._mark != null and _duel._mark_uses == 1 and is_equal_approx(_duel._mark_worth, 0.5), "Ripple: dopo la prima reazione il segno resta, e la prossima vale metà")
	_next_round()
	_use(1, 2)
	_check(_count("reaction_triggered") == before + 2 and _duel._mark == null, "Ripple: dopo la seconda il segno se ne va")
	_with(MEDUSA, ["water/ripple", "water/downpour"])
	_use(0, 2)
	_same(_next_round(), 16, "Downpour: altre due gocce")
	_same(_next_round(), 16, "e altre due al turno dopo")
	_same(_next_round(), 0, "poi smette")
	_with(MEDUSA, ["water/bubble_guard", "water/hot_spring"], 0.0, 1, ["water/ebb_tide"])
	_use(0, 1, 2)
	_check(_duel._fighter_shield[1] == 1, "Bubble Guard: scudo su chi si sceglie")
	_duel._tamer_hp = 50
	_duel._life[1] = 0.0
	_duel._fighter_down[1] = 1
	_next_round()
	_use(0, 2)
	_check(_duel.is_fighter_down(1), "Hot Spring: chi è a terra ci resta")
	_same(_duel._tamer_hp, 56, "Hot Spring: cura tutti del 6% adesso")
	_next_round()
	_same(_duel._tamer_hp, 62, "Hot Spring: e al turno dopo")
	_next_round()
	_same(_duel._tamer_hp, 68, "e anche a quello dopo")
	_next_round()
	_same(_duel._tamer_hp, 68, "poi basta")
	_with(MEDUSA, ["water/ebb_tide"])
	_row(0)
	_check(_usable[1] == 0, "Ebb Tide: senza vita persa non si usa (%s)" % _notes[1])
	_defense = "none"
	_duel._life[1] = 0.5
	_duel._moves.taunt_by = 1
	_next_round()
	_check(_duel._tamer_hp < 100 and _duel.is_fighter_down(1), "(prova: il domatore è ferito, la tartaruga è KO)")
	_row(0)
	_check(_usable[1] == 1 and _closes[1] == 0, "Ebb Tide: ora si può usare, e non chiude (%s)" % _notes[1])
	_use(0, 1)
	_check(_duel._tamer_hp == 100 and not _duel.is_fighter_down(1) and is_equal_approx(_duel._life[1], _duel._max_life[1] * _duel.config.revive_life_share), "Ebb Tide: tutta la vita persa torna, e chi è andato KO si rialza con un quarto della vita")
	_check(not _duel._can_act(1), "Ebb Tide: chi si è rialzato in questo giro non agisce")
	for stage: int in [1, 2, 3]:
		_with(MEDUSA, ["signatures/transfix", "signatures/maelstrom"], 0.0, stage)
		_use(0, 1)
		_check(_states().is_waiting(DuelStates.STUNNED) and _states().has(S.SLOW) == (stage >= 2) and _duel._moves.exposed_uses == (1 if stage >= 3 else 0), "Transfix allo stadio %d" % stage)
		_with(MEDUSA, ["signatures/maelstrom"], 0.0, stage)
		_row(0)
		_same(_notes[1].contains("vale per 2 mosse"), stage >= 3, "Maelstrom allo stadio %d: la riga lo dice" % stage)
		_use(0, 1)
		_same(_duel._moves.exposed_uses, 2 if stage >= 3 else 1, "Maelstrom allo stadio %d: scoperto" % stage)
	_with(MEDUSA, ["signatures/maelstrom", "water/ripple"], 0.0, 1, ["metal/can_opener"])
	_use(0, 1)
	_same(_use(1, 1), 12, "scoperto: la mossa di un altro fa +50%")
	_same(_duel._moves.exposed_uses, 0, "e lo usa")


func _check_earth() -> void:
	_with(TALPA, ["earth/tremor", "earth/boulder_toss", "earth/ground_pound"])
	_use(0, 1)
	_check(_duel._stagger == 0 and _states().count(S.UNBALANCED) == 1, "Tremor: sbilancia e basta, il passo lo fa la mossa dopo")
	_with(TALPA, ["earth/boulder_toss"])
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_same(_use(0, 1), 76, "Boulder Toss su un boss a terra: +80% (e il +50% per tutti)")
	_with(TALPA, ["earth/ground_pound"])
	_duel._stagger = 3
	_same(_use(0, 1), 44, "Ground Pound: +8 per ogni colpo nella barra")
	_same(_duel._stagger, 3, "e non la consuma")
	_with(TALPA, ["earth/sinkhole", "earth/upheaval"])
	_use(0, 1)
	_check(not _states().has(S.UNBALANCED), "Sinkhole: non sbilancia più")
	_same(_only_ticks(), 8, "Sinkhole: resta a 8")
	var usual: float = _duel.config.downed_damage_multiplier
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_check(is_equal_approx(_duel._downed_multiplier(), usual + 0.25), "Sinkhole: se cade con la buca aperta prende il 25%% in più (x%.2f)" % _duel._downed_multiplier())
	_duel._moves.placed.clear()
	_check(is_equal_approx(_duel._downed_multiplier(), usual + 0.25), "anche se la buca si chiude, finché è giù")
	_duel._rise()
	_check(is_equal_approx(_duel._pit_bonus, 0.0), "rialzato, non più")
	# Il muro si consuma prima degli scudi.
	_with(TALPA, ["earth/rampart", "earth/tremor"])
	_use(0, 1)
	_duel._shield = true
	_defense = "none"
	var hits: int = _duel._relics.cushion() as int
	_duel._land_hit(0, 15)
	_check(_duel._shield and _duel._moves.barrier_life() == 5 and hits >= 0, "un colpo che il muro ferma tutto non consuma lo scudo (muro %d)" % _duel._moves.barrier_life())
	_duel._land_hit(0, 15)
	_check(not _duel._shield and _duel._moves.barrier_life() == 0 and _duel._tamer_hp == 100, "quello che passa oltre il muro lo prende lo scudo")
	_with(TALPA, ["earth/sinkhole", "earth/upheaval"])
	_with(TALPA, ["earth/crystal_shower"])
	_use(0, 1)
	_duel._stagger = _duel._stagger_max - 1
	var before: int = _duel._boss_hp
	_duel._add_stagger()
	_same(before - _duel._boss_hp, 72, "Crystal Shower: quando va a terra 4 cristalli da 12, +50% perché è a terra")
	_with(TALPA, ["earth/upheaval"], 0.0, 1, ["metal/can_opener"])
	_use(0, 1)
	_same(_states().count(S.UNBALANCED), 3, "Upheaval: sbilanciato per tre mosse")
	_use(1, 1)
	_check(_states().count(S.UNBALANCED) == 2 and _duel._stagger == 1, "la prima lo usa e riempie la barra")
	_with(TALPA, ["earth/rampart"])
	_use(0, 1)
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 100 - 60 + 20, "Rampart: assorbe i primi 20 danni")
	_same(_duel._moves.barrier_life(), 0, "e poi non c'è più")
	_with(TALPA, ["signatures/fault_line", "earth/tremor"], 0.0, 1)
	_same(_names.size(), 3, "la talpa allo stadio 1 non scava")
	_with(TALPA, ["signatures/fault_line", "signatures/undermine", "earth/tremor"], 0.6, 2)
	_same(_names[_names.size() - 1], "Scava", "allo stadio 2 sì")
	_same(_damages[0], 16, "attacco base con 3 tacche: +20% l'una")
	_same(_use(0, 1), 48, "Fault Line: +8 per tacca")
	_same(_duel._lines.value(0), 0, "e le spende")
	_with(TALPA, ["signatures/undermine", "earth/tremor"], 1.0, 2)
	_use(0, 2)
	_same(_duel._lines.value(0), 5, "le mosse di catalogo non spendono la carica")
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_next_round()
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_duel._focus = 100.0
	_same(_use(0, 1), 124, "Undermine con 5 tacche su un boss a terra: (40 + 35) x 1,1, e il +50% per tutti")


func _check_nature() -> void:
	_with(LUMACA, ["nature/spore_burst"])
	_use(0, 1)
	_same(_duel._boss_dealt_multiplier(), 0.4, "Spore Burst: i colpi del boss fanno il 40%")
	_with(LUMACA, ["nature/fairy_ring"])
	_use(0, 1)
	_check(not _states().has(S.WEAKENED), "Fairy Ring: al lancio niente")
	var total: int = 0
	for k: int in 6:
		total += _next_round()
		if k < 4:
			_check(_states().has(S.WEAKENED), "Fairy Ring: turno %d, indebolito" % (k + 1))
	_same(total, 16, "Fairy Ring: 4 danni per 4 turni")
	_with(LUMACA, ["nature/puffball"])
	_use(0, 1)
	_same(_next_round(), 16, "Puffball: due attacchi, due funghi")
	_check(not _states().has(S.WEAKENED) and _duel._moves.placed[0].effect.weakens > 0.0, "Puffball: non indebolisce, quell'attacco è un po' più debole")
	_same(_next_round(), 8, "e il terzo")
	_with(LUMACA, ["nature/bramble_patch", "nature/spore_burst"])
	_use(0, 1)
	_same(_duel._lines.value(0), 2, "Bramble Patch: +2 rovi")
	_same(_duel._moves.placed[0].turns, 3, "resta 3 turni")
	_next_round()
	_use(0, 2)
	_same(_duel._moves.placed[0].turns, 3, "una mossa di Natura lo allunga di uno")
	_with(LUMACA, ["nature/thorn_volley"], 0.0, 1, ["nature/puffball"])
	_duel._lines.gain(0, 1)
	_use(1, 1)
	_same(_use(0, 1), 42, "Thorn Volley: cinque spine, più una per i rovi e una per i funghi")
	_with(LUMACA, ["nature/flytrap"])
	_use(0, 1)
	_same(_next_round(), 25, "Flytrap: si chiude")
	_same(_count("boss_attack_started"), 1, "e quell'attacco è perso")
	_same(_next_round(), 15, "al turno dopo ancora 15")
	_same(_count("boss_attack_started"), 3, "senza fermarlo")
	_same(_next_round(), 0, "poi basta")
	_with(LUMACA, ["nature/honeypot"])
	_duel._tamer_hp = 50
	_use(0, 1)
	_next_round()
	_same(_all("boss_target_changed")[0][0], 0, "Honeypot: l'attacco va su chi l'ha lanciata")
	_same(_duel._tamer_hp, 60, "nessun colpo a segno: cura del 10%")
	_with(LUMACA, ["nature/honeypot"])
	_defense = "none"
	_use(0, 1)
	_next_round()
	var with_honey: float = _duel._max_life[0] - _duel._life[0]
	_with(LUMACA, ["nature/honeypot"])
	_defense = "none"
	_duel._moves.taunt_by = 0
	_next_round()
	var without: float = _duel._max_life[0] - _duel._life[0]
	_check(with_honey > 0.0 and absf(with_honey - without * 0.5) <= 1.5, "Honeypot: chi provoca prende metà danno (%.0f contro %.0f)" % [with_honey, without])
	_with(LUMACA, ["nature/sproutlings"])
	_use(0, 1)
	_same(PackedInt32Array([_next_round(), _next_round(), _next_round(), _next_round()]), PackedInt32Array([18, 24, 30, 0]), "Sproutlings: 3, 4, 5 germogli da 6")
	_with(LUMACA, ["signatures/unfurl", "signatures/frond_fan"])
	_use(0, 2)
	_same(_duel._lines.value(0), 3, "Frond Fan: +3 rovi")
	_next_round()
	_same(_use(0, 1), 62, "Unfurl: +13 per rovo (ne è cresciuto uno)")
	_check(_duel._lines.value(0) == 0 and _duel._stagger == 1, "li strappa tutti, e con 3 o più fa spinta")


func _check_air() -> void:
	_with(COLIBRI, ["air/wind_shear"])
	_states().apply(S.SLOW)
	_states().apply(S.WEAKENED)
	_same(_use(0, 1), 32, "Wind Shear con due stati: colpisce due volte")
	_with(COLIBRI, ["air/sirocco"])
	_use(0, 1)
	_next_round()
	_check(_count("boss_state_damage") == 4 and not _states().is_waiting(S.CONFUSED), "Sirocco: due attacchi confusi, due colpi l'uno su di sé (%d)" % _count("boss_state_damage"))
	_with(COLIBRI, ["air/slipstream"], 0.0, 1, ["metal/railshot"])
	_use(0, 1)
	_row(1)
	_same(_costs[1], 15.0, "Slipstream: il prossimo paga 10 in meno")
	_use(1, 0)
	_same(_duel._moves.discount_now(), 0.0, "e lo sconto se ne va con la prossima azione")
	_with(COLIBRI, ["air/headwind"])
	_use(0, 1)
	_same(_duel._stagger, 1, "Headwind: spinta")
	_states().consume(S.CONFUSED)
	_next_round()
	_same(_count("hit_incoming"), 5, "Headwind: il primo attacco perde l'ultimo colpo")
	_with(COLIBRI, ["air/dust_devil"], 0.0, 1, ["metal/can_opener"])
	_use(0, 1)
	_same(_use(1, 1), 12, "Dust Devil: scoperto")
	_with(COLIBRI, ["air/second_wind"], 0.0, 1, ["metal/railshot"])
	_use(0, 1)
	_same(_count("action_resolved"), 0, "Second Wind: non vale per la mossa stessa")
	_same(_use(1, 1), 26 + 10, "Second Wind: chi agisce dopo aggiunge un attacco base")
	_next_round()
	_same(_use(1, 1), 26 + 10, "vale anche al giro dopo")
	_next_round()
	_same(_use(1, 1), 26, "poi finisce")
	_with(COLIBRI, ["air/downdraft"])
	_states().apply(S.CONFUSED)
	_same(_use(0, 1), 85, "Downdraft su un boss confuso: +70%")
	_check(not _states().has(S.CONFUSED), "e consuma il confuso")
	_with(COLIBRI, ["signatures/wing_frenzy", "signatures/heartpiercer"])
	_same(_use(0, 1), 10, "Wing Frenzy: nessun danno suo, ma il battito dà un attacco base gratis")
	_same(_duel._lines.value(0), 5, "Wing Frenzy: battito al massimo")
	_next_round()
	_duel._focus = 100.0
	_same(_duel._lines.value(0), 5, "alimentato in quel turno, non cala")
	_row(0)
	_check(_usable[1] == 0, "Wing Frenzy ripetuto col battito pieno: sprecato (%s)" % _notes[1])
	_check(_notes[2].contains("senza spenderlo"), "la riga di Heartpiercer dice che non lo spende (%s)" % _notes[2])
	_states().consume(S.CONFUSED)
	_same(_use(0, 2), 90 + 10, "Heartpiercer dopo Wing Frenzy: +10 per tacca, e il battito pieno dà ancora l'attacco base")
	_same(_duel._lines.value(0), 5, "il battito resta al massimo")
	_next_round()
	_next_round()
	_duel._lines.gain(0, 5)
	_duel._focus = 100.0
	_row(0)
	_check(_notes[2].contains("spende 5"), "il prossimo lo spende (%s)" % _notes[2])
	_states().consume(S.CONFUSED)
	_same(_use(0, 2), 90, "Heartpiercer da solo: +10 per tacca")
	_same(_duel._lines.value(0), 0, "e le spende: niente attacco base gratis")
	_with(COLIBRI, ["signatures/heartpiercer"], 0.4)
	_states().apply(DuelStates.STUNNED)
	_same(_use(0, 1), 81, "Heartpiercer su un boss stordito: (40 + 20) +35%")


func _check_lightning() -> void:
	_with(LEMURE, ["lightning/skybolt"], 0.0, 1, ["lightning/ball_lightning"])
	_use(1, 1)
	_same(_states().count(S.CHARGED), 3, "Ball Lightning: tre cariche")
	var focus: float = _duel._focus
	_same(_use(0, 1), 35, "Skybolt: 20 e una scarica da 15")
	_check(is_equal_approx(_duel._focus, focus - 15.0 + 5.0) and _states().count(S.CHARGED) == 2, "ridà 5 Focus, e non lascia altre cariche")
	_with(LEMURE, ["lightning/static_pulse"])
	_use(0, 1)
	_defense = "parry"
	_next_round()
	var shocks: Array = _all("boss_state_damage").filter(func(args: Array) -> bool: return args == ["Static Pulse", 12])
	_same(shocks.size(), 6, "Static Pulse: ogni parata una scossa da 12")
	_with(LEMURE, ["lightning/flash_step"], 0.0, 1, ["metal/railshot"])
	_use(1, 0)
	_same(_use(0, 1), 26, "Flash Step: se non è la prima azione, danno normale")
	_with(LEMURE, ["lightning/forked_lightning"])
	for state: int in [S.SLOW, S.WEAKENED, S.CONFUSED, S.BURN]:
		_states().apply(state)
	_same(_use(0, 1), 40, "Forked Lightning: un colpo per stato (4)")
	_same(_duel._lines.value(0), 2, "e +2 batteria")
	for state: int in [S.UNBALANCED, S.ARMOR_BROKEN, S.CORRUPTED]:
		_states().apply(state)
	_row(1)
	_same(_duel._moves.forecast(0, 1, _duel._setup.fighters[0].moves[0].duel).hits, 5, "al massimo 5")
	_with(LEMURE, ["lightning/thunderhead"], 0.0, 1, ["lightning/ball_lightning"])
	_use(1, 1)
	_same(_use(0, 1), 120, "Thunderhead: tre fulmini, tre scariche (15, 30 e 45)")
	_same(_next_round(), 30, "al turno dopo altri tre, senza cariche rimaste")
	_same(_next_round(), 30, "e altri tre")
	_same(_next_round(), 0, "poi basta")
	_with(LEMURE, ["lightning/quick_charge", "lightning/thunderhead"], 0.0, 1, ["metal/railshot"])
	_use(0, 2)
	_next_round()
	_duel._focus = 100.0
	_use(0, 1)
	_check(not _duel.is_resting(0, 2), "Quick Charge: chi riposa torna subito")
	_row(1)
	_same(_costs[1], 17.0, "Quick Charge: le mosse costano 8 in meno")
	_next_round()
	_row(0)
	_same(_costs[2], 32.0, "anche al giro dopo")
	_next_round()
	_row(0)
	_same(_costs[2], 40.0, "poi no")
	_with(LEMURE, ["lightning/overclock"], 0.0, 1, ["metal/railshot"])
	_use(0, 1)
	focus = _duel._focus
	_same(_use(1, 1), 26 + 13, "Overclock: Railshot due volte; la seconda vale metà")
	_same(_duel._focus, focus - 25.0, "e la seconda è gratis")
	_with(LEMURE, ["signatures/blow_a_fuse", "signatures/stormcatcher"], 0.8)
	_same(_use(0, 1), 68, "Blow a Fuse: +14 per tacca")
	_check(_duel._lines.value(0) == 0 and _states().count(S.CHARGED) == 2, "svuota la batteria e con almeno 3 tacche lascia due cariche")
	_with(LEMURE, ["signatures/stormcatcher"])
	_use(0, 1)
	_same(_duel._lines.value(0), 1, "Stormcatcher: +1 batteria al lancio")
	_same(_next_round(), 24, "due fulmini al turno dopo")
	_same(_duel._lines.value(0), 2, "e +1 batteria")
	_same(_next_round(), 24, "e altri due")


func _check_metal() -> void:
	_with(TARTARUGA, ["metal/can_opener"])
	_use(0, 1)
	_same(_duel._moves.open_bonus(), 0.5, "Can Opener: armatura rotta al +50%")
	_next_round()
	_next_round()
	_check(_states().has(S.ARMOR_BROKEN), "vale ancora due giri dopo")
	_next_round()
	_check(not _states().has(S.ARMOR_BROKEN), "poi finisce")
	_with(TARTARUGA, ["metal/caltrops"])
	_use(0, 1)
	_same(_next_round(), 36, "Caltrops: sei colpi da 5, con l'armatura rotta dal primo (6 l'uno)")
	_same(_next_round(), 0, "un turno solo")
	_with(TARTARUGA, ["metal/bayonet_charge"])
	_defense = "parry"
	_next_round()
	_same(_use(0, 1), 54, "Bayonet Charge dopo sei parate: +10 per le prime tre")
	_with(TARTARUGA, ["metal/railshot"])
	_states().apply(S.ARMOR_BROKEN)
	_same(_use(0, 1), 52, "Railshot con l'armatura rotta: +60% (e il +25% per tutti)")
	_with(TARTARUGA, ["metal/tripwire"])
	_use(0, 1)
	_same(_next_round(), 50, "Tripwire: 20 più 10 per i tre colpi, una volta")
	_with(TARTARUGA, ["metal/ironclad"])
	_use(0, 1, 0)
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 70, "Ironclad sul domatore: metà danno")
	_next_round()
	_same(_duel._tamer_hp, 40, "per due turni del boss")
	_next_round()
	_check(_duel._tamer_hp == 0 or _duel._tamer_hp <= 0, "poi danno pieno")
	_with(TARTARUGA, ["metal/hedgehog"])
	_use(0, 1)
	_defense = "none"
	_same(_next_round(), 10 * 3, "Hedgehog: tre colpi assorbiti, ognuno costa 10")
	_same(_duel._tamer_hp, 65, "e passano solo i danni oltre i 25")
	_with(TARTARUGA, ["metal/coup_de_grace"])
	_duel._boss_hp = int(_duel._boss_max_hp * 0.24)
	_same(_use(0, 1), 113, "Coup de Grâce sotto un quarto: x2,5")
	_with(TARTARUGA, ["signatures/bear_trap", "signatures/clamp_down"])
	_use(0, 1)
	_same(_next_round(), 20, "Bear Trap: 20 danni")
	_check(_count("boss_attack_started") == 1 and _states().has(S.ARMOR_BROKEN) and _duel._moves.is_hooked(), "attacco perso, armatura rotta, boss all'amo")
	_same(_all("boss_target_changed")[0][0], 0, "all'amo: il suo attacco va sulla tartaruga")
	_duel._focus = 100.0
	_same(_use(0, 2), 124, "Clamp Down all'amo: x2,2 (e il +25% per tutti)")
	_check(not _duel._moves.is_hooked(), "e si sgancia")
	_with(TARTARUGA, ["signatures/bear_trap"])
	_use(0, 1)
	_next_round()
	_use(0, 1)
	_same(_next_round(), 50, "Bear Trap su un boss già all'amo: doppio danno (e l'armatura rotta)")
	_same(_count("boss_attack_started"), 3, "ma in guardia non perde l'attacco")


func _check_corruption() -> void:
	_with(TASSO, ["corruption/miasma", "corruption/grave_burst", "signatures/ravage"])
	_use(0, 1)
	for k: int in 4:
		_next_round()
	_check(_states().is_endless(S.CORRUPTED), "Miasma: il corrotto non finisce")
	_duel._lines.spend(0)
	_duel._focus = 100.0
	_same(_use(0, 2), 106, "Grave Burst su un boss corrotto: +70% (e il +30% per tutti)")
	_check(not _states().has(S.CORRUPTED), "e lo consuma")
	_with(TASSO, ["corruption/miasma", "signatures/ravage"], 0.6)
	_states().apply(S.CORRUPTED)
	_states().make_endless(S.CORRUPTED)
	_same(_use(0, 2), 112, "Ravage con 3 tacche: (40 + 33) x 1,18, e il +30% per tutti")
	_check(_duel._lines.value(0) == 0 and _states().has(S.CORRUPTED) and not _states().is_endless(S.CORRUPTED), "la fame si azzera e il corrotto torna normale")
	_with(TASSO, ["corruption/contagion"])
	_states().apply(S.WEAKENED)
	_states().apply(S.SLOW)
	_states().apply(S.BURN)
	_same(_use(0, 1), 24, "Contagion: un colpo per stato")
	_check(_states().until[S.WEAKENED] == 3 and _states().burn_turns == 3, "e gli stati durano un giro in più")
	_with(TASSO, ["corruption/blight"])
	_use(0, 1)
	_next_round()
	_check(_all("hit_incoming")[0][1] < 0.8, "Blight: gli anelli si stringono più in fretta (%.2f s)" % _all("hit_incoming")[0][1])
	_with(TASSO, ["corruption/bloodlust"])
	_use(0, 1)
	_same(_duel._moves.open_bonus(), 0.5, "Bloodlust: squadra +50%")
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 100 - 13 * 6, "e il domatore prende il 30% in più")
	_same(_duel._moves.open_bonus(), 0.5, "vale anche al giro dopo")
	_with(TASSO, ["corruption/shadow_brood"])
	_use(0, 1)
	_same(_duel._tamer_hp, 90, "Shadow Brood: costa il 10% della vita del domatore")
	_same(PackedInt32Array([_next_round(), _next_round(), _next_round(), _next_round()]), PackedInt32Array([30, 30, 30, 0]), "tre creature da 10 per tre turni")
	_with(TASSO, ["corruption/shadow_brood"])
	_duel._tamer_hp = 5
	_use(0, 1)
	_same(_duel._tamer_hp, 1, "ma non può ucciderlo")
	_with(TASSO, ["corruption/wither"])
	_states().apply(S.CORRUPTED)
	_same(_use(0, 1), 10000, "Wither su un boss corrotto: il 10% della vita massima")
	_with(TASSO, ["signatures/third_eye"], 0.0, 1, ["corruption/miasma"])
	_use(0, 1)
	_same(_duel._lines.value(0), 2, "Third Eye: +2 fame")
	_next_round()
	_same(_count("boss_attack_started"), 1, "e il boss salta un attacco")
	_same(_duel._lines.value(0), 3, "la fame cresce da sola")
	_duel._lines.gain(0, 5)
	_same(_duel._moves.tamer_taken_multiplier(), 1.25, "a 5 il domatore prende il 25% in più")
	_with(TASSO, ["corruption/miasma"])
	_duel._stagger = 2
	_states().apply(S.UNBALANCED)
	_use(0, 1)
	_check(_duel._stagger == 2 and _states().has(S.UNBALANCED), "la Corruzione non riempie lo Squilibrio e non usa lo sbilanciato")


func _check_body() -> void:
	_with(MEDUSA, ["body/whiplash"], 0.0, 1, [])
	_same(_use(0, 1), 16, "Whiplash: da sola il danno normale")
	_check(_states().distinct() == 0, "e non lascia stati")
	_with(FURETTO, ["body/evil_eye"])
	_check(_use(0, 1) == 0 and _states().burn_turns == 3, "Evil Eye di Fuoco: niente danno, il boss brucia un giro in più")
	_with(FURETTO, ["body/evil_eye"])
	_states().apply(S.ARMOR_BROKEN)
	var until: int = _states().until[S.ARMOR_BROKEN]
	_use(0, 1)
	_same(_states().until[S.ARMOR_BROKEN], until + 1, "e anche gli stati degli altri durano un giro in più")
	_with(TARTARUGA, ["body/evil_eye"])
	_use(0, 1)
	_same(_states().until[S.ARMOR_BROKEN], 3, "Evil Eye di Metallo: un giro in più")
	_with(MEDUSA, ["body/wing_buffet", "body/tangle"])
	_use(0, 1)
	_check(_duel._stagger == 1 and _states().distinct() == 0, "Wing Buffet: una spinta, niente danno né stato")
	_with(MEDUSA, ["body/tangle"])
	_use(0, 1)
	_check(not _states().is_waiting(DuelStates.STUNNED) and _states().distinct() == 0 and _duel._moves.waiting().has("prossimo attacco: −50%"), "Tangle: indebolisce il prossimo attacco, e lo si legge fra le cose del boss")
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 100 - 3 * 5 - 3 * 10, "il primo attacco del boss fa metà, il secondo è intero")
	_check(is_zero_approx(_duel._moves.next_cut), "e poi è finito")
	_with(TASSO, ["body/latch_on", "corruption/bloodlust"])
	var able: bool = _duel._help.is_able(0)
	_same(_use(0, 1), 0, "Latch On: niente danno")
	_check(able and not _duel._help.is_able(0), "chi resta attaccato al boss non può intervenire")
	_check(_duel._moves.waiting().has("gli stanno attaccati: −25%"), "e lo si legge fra le cose del boss")
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 100 - 6 * 8, "tutti gli attacchi del turno fanno il 25% in meno (10 → 8)")
	_check(_duel._help.is_able(0) and _duel._moves.latched.is_empty(), "poi molla, e torna a difendere")
	# Backlash: quello che lo scudo ferma torna al boss dopo il suo turno.
	_with(TARTARUGA, ["body/backlash"])
	_same(_use(0, 1, 0), 0, "Backlash: al lancio niente danno")
	_same(roundi(_duel._help.soak[0]), 20, "uno scudo del 20% della vita sul domatore")
	_duel._help.absorb(0, 30)
	_same(_next_round(), 34, "lo scudo si consuma tutto: il boss prende tutti e 34")
	_check(_duel._moves.placed.is_empty() and _duel._mark == _held("body/backlash", TARTARUGA).type, "una volta sola, e lascia il segno")
	_with(TARTARUGA, ["body/backlash"])
	_use(0, 1, 2)
	_same(_next_round(), 0, "se non ferma niente non torna niente")
	_check(_duel._moves.placed.is_empty(), "e lo scudo finisce")
	_with(TARTARUGA, ["body/backlash"])
	_use(0, 1, 0)
	_duel._help.absorb(0, 10)
	_check(_duel._moves.waiting().has("Backlash: torneranno 17"), "metà scudo usato, metà colpo: si legge fra le cose del boss %s" % [_duel._moves.waiting()])
	# Feast: il boss a terra, e la vita a chi sta peggio.
	_with(TASSO, ["body/feast"])
	_duel._tamer_hp = 40
	_same(_use(0, 1), 24, "Feast col boss in piedi: un morso")
	_same(_duel._tamer_hp, 40, "e non cura")
	_with(TASSO, ["body/feast"])
	_duel._tamer_hp = 40
	_duel._down = true
	var dealt: int = _use(0, 1)
	_check(dealt > 48, "col boss a terra più del doppio (%d)" % dealt)
	_same([_duel._tamer_hp, roundi(_duel._life[0])], [52, roundi(_duel._max_life[0])], "e il domatore, che sta peggio, recupera il 12%")
	_with(TASSO, ["body/feast"])
	_duel._tamer_hp = 60
	_duel._life[0] = _duel._max_life[0] * 0.3
	_duel._down = true
	_use(0, 1)
	_same([_duel._tamer_hp, roundi(_duel._life[0] / _duel._max_life[0] * 100.0)], [60, 42], "se sta peggio lui, la vita è sua")
	_with(TASSO, ["body/chomp"], 0.4)
	_states().apply(S.CORRUPTED)
	_same(_use(0, 1), 61, "Chomp con il suo stato: +60% (fame +12%, e il +30% per tutti)")
	_same([_duel._lines.value(0), _states().has(S.CORRUPTED)], [4, false], "glielo mangia, e la fame sale di 2")
	_with(TASSO, ["body/chomp"], 0.4)
	_use(0, 1)
	_same(_duel._lines.value(0), 1, "senza stato la fame cala di 1")
	_with(FURETTO, ["body/rend", "fire/lava_flow"], 0.0, 1, ["fire/lava_flow"])
	_use(1, 1)
	_states().apply(S.BURN, 1)
	_same(_use(0, 1), 22 + 6 + 10, "Rend: bruciatura e lava fanno subito un turno")
	_check(_duel._moves.placed[0].turns == 3 and _states().burn_turns == 2, "senza accorciarsi")
	_with(MEDUSA, ["body/tail_sweep", "body/feather_dart"])
	_use(0, 1)
	_same(_duel._stagger, 0, "Tail Sweep: due colpi, nessuna spinta")
	_next_round()
	_use(0, 2)
	_same(_next_round(), 14, "Feather Dart: la piuma torna")
	_with(MEDUSA, ["body/eye_beam"])
	for state: int in [S.WEAKENED, S.CONFUSED, S.BURN]:
		_states().apply(state)
	_same(_use(0, 1), 39, "Eye Beam: +7 per stato")
	_with(MEDUSA, ["body/battering_ram"])
	_duel._life[0] = _duel._max_life[0] * 0.5
	_same(_use(0, 1), 26, "Battering Ram da ferito: senza il +30%")
	_with(MEDUSA, ["body/grapple"])
	_use(0, 1)
	_same(_duel._moves.exposed_uses, 1, "Grapple: scoperto")
	_same(_duel._stagger, 1, "e un colpo di Squilibrio, senza danno")
	_next_round()
	_same(_all("boss_target_changed")[0][0], 0, "Grapple: provoca")


# --- Le mosse comuni (docs/PIANO_NUOVO_SISTEMA.md, passo N6) ---

func _check_common() -> void:
	_with(FURETTO, ["common/assalto"])
	_use(0, 1)
	_check(not _states().has(S.BURN) and _duel._mark != null and _duel._mark.element_state == S.BURN, "Assalto del furetto: segno del Fuoco, niente bruciatura")
	_with(FURETTO, ["common/stuzzica"])
	_same(_use(0, 1), 0, "Stuzzica: nessun danno")
	_check(_states().count(S.BURN) == 2 and _duel._stagger == 0, "ma due strati di bruciatura (uno più del solito), e niente Squilibrio")
	_with(MEDUSA, ["common/stuzzica"])
	_use(0, 1)
	_check(_states().has(S.SLOW), "in mano alla medusa lo rallenta")
	# Incoraggia: la prossima mossa che colpisce del compagno, una volta sola.
	_with(FURETTO, ["common/incoraggia"], 0.0, 1, ["common/assalto", "metal/can_opener", "metal/ironclad"])
	_row(1)
	var plain: int = _damages[1]
	_row(0)
	_check(_usable[1] == 1 and not _duel._moves.target_usable(_duel._setup.fighters[0].moves[0].duel, 0) and not _duel._moves.target_usable(_duel._setup.fighters[0].moves[0].duel, 1), "Incoraggia: né il domatore né sé stesso")
	_use(0, 1, 2)
	_same(_all("cheer_changed").back(), [1, 0.4], "il compagno è incoraggiato: +40%")
	_check(not _duel._moves.target_usable(_duel._setup.fighters[0].moves[0].duel, 2), "due volte sullo stesso no")
	_row(1)
	_same(_damages[1], roundi(plain * 1.4), "la sua riga fa vedere il danno in più")
	_check(_notes[1].contains("incoraggiato: +40%"), "e dice perché: %s" % _notes[1])
	_next_round()
	_use(1, 3)
	_same(_duel._moves.cheers[1], 0.4, "una mossa che non colpisce non lo spende, e resta il giro dopo")
	_next_round()
	_duel._focus = 100.0
	_row(1)
	_same(_use(1, 1), roundi(plain * 1.4), "la mossa che colpisce fa davvero il 40% in più")
	_same(_duel._moves.cheers[1], 0.0, "e lo spende")
	# Lecca ferite: cura o rialza.
	_with(FURETTO, ["common/lecca_ferite"])
	_duel._tamer_hp = 50
	_use(0, 1, 0)
	_same(_duel._tamer_hp, 75, "Lecca ferite: cura il domatore del 25%")
	_with(FURETTO, ["common/lecca_ferite"])
	_duel._life[1] = 0.0
	_duel._fighter_down[1] = 1
	_use(0, 1, 2)
	_check(not _duel.is_fighter_down(1) and _duel._life[1] > 0.0 and _duel._life[1] < _duel._max_life[1] * 0.5, "chi è a terra si rialza con poca vita")
	# Spallata: un colpo di Squilibrio anche senza debolezza, una volta per giro.
	_with(FURETTO, ["common/spallata"], 0.0, 1, ["common/spallata"])
	_same(_use(0, 1), 0, "Spallata: nessun danno")
	_same(_duel._stagger, 1, "un colpo di Squilibrio anche se il boss non è debole")
	_use(1, 1)
	_same(_duel._stagger, 1, "la seconda nello stesso giro non ne dà")
	_next_round()
	_duel._focus = 100.0
	_use(0, 1)
	_same(_duel._stagger, 2, "il giro dopo sì")
	# Buca: l'attacco in cui scatta è più debole; una per mostro.
	_with(FURETTO, ["common/buca"], 0.0, 1, ["common/buca"])
	_use(0, 1)
	_same(_duel._moves.traps_armed(), 1, "Buca: una trappola in campo")
	_use(1, 1)
	_same(_duel._moves.traps_armed(), 2, "un altro mostro ha la sua")
	_with(FURETTO, ["common/buca"])
	_use(0, 1)
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 100 - 3 * 6 - 3 * 10, "il primo attacco, che ci cade, fa il 40% in meno (tre colpi da 6 invece che da 10); il secondo torna intero")
	_same(_all("trap_told").back(), ["Buca: attacco −40%"], "e lo dice")
	_same(_duel._moves.traps_armed(), 0, "poi non c'è più")
	_duel._tamer_hp = 100
	_next_round()
	_same(_duel._tamer_hp, 40, "il turno dopo sono interi tutti e due")
	_with(FURETTO, ["common/buca"])
	_use(0, 1)
	_duel._acted.fill(0)
	_duel._focus = 100.0
	_use(0, 1)
	_same(_duel._moves.traps_armed(), 1, "la sua seconda toglie la prima")
	# Buca e Spallata insieme.
	_with(FURETTO, ["common/buca"], 0.0, 1, ["common/spallata"])
	_use(0, 1)
	_use(1, 1)
	_same([_duel._stagger, _duel._moves.traps_armed()], [2, 0], "con Spallata ci cade subito: un colpo di Squilibrio in più")
	_defense = "none"
	_next_round()
	_same(_duel._tamer_hp, 40, "e l'attacco non è più debole")

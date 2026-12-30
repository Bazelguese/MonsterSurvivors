extends "res://scripts/ui/duel_moves_test.gd"
## Prova di "chi prepara non chiude" (docs/PIANO_CLASSI.md, sezione 2):
## scenes/tests/test_duel_preparations.tscn. Usa gli attrezzi della prova delle
## mosse: duello vero, boss senza debolezze e con tantissima vita.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Regola   solo i gruppi che cominciano così

const OPENINGS: Dictionary = {
	"spiazzato": preload("res://data/duel_openings/spiazzato.tres"),
	"distratto": preload("res://data/duel_openings/distratto.tres"),
	"logorato": preload("res://data/duel_openings/logorato.tres"),
}
const PREPARE: int = DuelMoveData.Role.PREPARE
const CLOSES: int = DuelMoveData.Role.CLOSE

var _opened: Array = []


func _ready() -> void:
	var shared: DuelConfig = load("res://data/config/duel.tres")
	shared.interventions = false
	shared.orders = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_data)
	_group("Regola", _check_rule)
	_group("Promesse", _check_promises)
	_group("Consuma", _check_spending)
	_group("Ritardo", _check_delayed)
	_group("Tutte", _check_every_closing)
	_group("Azioni", _check_with_actions)
	_group("Spento", _check_switched_off)
	print("Preparazioni nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Una mossa che prepara (senza danno) o chiude (20), di Terra e senza stato.
func _role(role: int, state: String, title: String = "Prova", damage: float = -1.0) -> TechniqueData:
	var data: DuelMoveData = _data(damage if damage >= 0.0 else (20.0 if role == CLOSES else 0.0))
	data.role = role as DuelMoveData.Role
	data.opening = OPENINGS[state] if not state.is_empty() else null
	data.leaves_state = false
	return _made_up("earth", data, title)


func _all_moves() -> Dictionary:
	var out: Dictionary = {}
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
			if move != null and move.duel != null:
				out["%s/%s" % [folder, file.get_basename()]] = move
	return out


func _check_data() -> void:
	var prepares: int = 0
	var waits: int = 0
	for path: String in _all_moves():
		var data: DuelMoveData = (_all_moves()[path] as TechniqueData).duel
		if data.role == PREPARE:
			prepares += 1
			if data.opening == null:
				_check(false, "%s prepara ma non dice come lascia il boss" % path)
		elif data.closes_with_companion():
			waits += 1
			if data.opening == null:
				_check(false, "%s chiude ma non dice come vuole il boss" % path)
		elif data.opening != null:
			_check(false, "%s non prepara e non aspetta un compagno: niente stato" % path)
	_check(prepares == 103 and waits == 53, "mosse che preparano %d, che aspettano un compagno %d" % [prepares, waits])
	for name: String in [FURETTO, MEDUSA, TALPA, LUMACA, COLIBRI, LEMURE, TARTARUGA, TASSO]:
		var monster: MonsterData = load("res://data/monsters/%s.tres" % name)
		var leaves: Dictionary = {}
		var wants: Dictionary = {}
		var list: Array[TechniqueData] = monster.signature_moves_at(2)
		for entries: Variant in [monster.start_moves, monster.level_moves, monster.goal_moves]:
			for entry: MoveEntry in entries:
				if entry.move != null:
					list.append(entry.move)
		for move: TechniqueData in list:
			if move.duel != null and move.duel.opening != null:
				(leaves if move.duel.role == PREPARE else wants)[move.duel.opening] = true
		_check(leaves.size() == 3 and not wants.is_empty(), "%s: fra le sue mosse lascia tutti e tre gli stati, e ne vuole %d" % [name, wants.size()])


func _check_rule() -> void:
	var squad: Callable = func() -> Array: return [
			_fighter(TALPA, 1, [_role(CLOSES, "spiazzato", "Chiusura"), _role(PREPARE, "spiazzato", "Mia")]),
			_fighter(LEMURE, 1, [_role(PREPARE, "spiazzato", "Giusta"), _role(PREPARE, "logorato", "Sbagliata")]),
			_fighter(COLIBRI, 1, [_role(CLOSES, "spiazzato", "Seconda"), _role(PREPARE, "distratto", "Altra")])]
	_new_duel(squad.call())
	_row(0)
	_check(_damages[1] == 20 and _closes[1] == 0 and _notes[1].contains("+60% se un compagno lo lascia spiazzato"), "da sola: danno normale, e la carta dice cosa serve — %s" % _notes[1])
	_same(_use(0, 1), 20, "da sola fa il danno normale")
	_new_duel(squad.call())
	_row(1)
	_check(_notes[1].contains("apre Chiusura") and _notes[1].contains("Seconda") and not _notes[2].contains("apre"), "chi prepara dice quali mosse dei compagni apre — %s" % _notes[1])
	_events.clear()
	_same(_use(1, 1), 0, "una mossa che non tocca il boss")
	var told: Array = _all("preparations_changed").back()[0]
	_check(told[0] == null and told[1] == OPENINGS["spiazzato"] and told[2] == null, "il duello dice chi ha preparato, e come")
	_row(0)
	_check(_damages[1] == 32 and _closes[1] == 1 and _notes[1].begins_with("CHIUDE! +60%: è spiazzato"), "aperta da un compagno: +60%% e si accende — %s" % _notes[1])
	_row(2)
	_check(not _notes[2].contains("apre"), "quello che è già aperto non si promette due volte")
	_same(_use(0, 1), 32, "la chiusura fa +60%")
	_same(_count("move_closed"), 1, "e il duello annuncia che chiude")
	_same(_use(2, 1), 32, "la preparazione non si consuma: apre anche la seconda")
	_next_round()
	_check((_all("preparations_changed").back()[0] as Array).all(func(one: Variant) -> bool: return one == null), "a fine round la preparazione finisce")
	_same(_use(0, 1), 20, "nel round dopo non vale più")
	_new_duel(squad.call())
	_use(1, 2)
	_row(0)
	_check(_damages[1] == 20 and _closes[1] == 0, "uno stato sbagliato non apre")
	# Lo stesso mostro: con Overclock o un cimelio può lanciare due volte.
	_new_duel(squad.call())
	_use(0, 2)
	_select(1)
	_duel._acted[0] = 0
	_row(0)
	_check(_damages[1] == 20 and _closes[1] == 0, "chi ha preparato non chiude da sé")
	# Fuori dal tetto dei bonus aperti a tutti.
	_new_duel(squad.call())
	_states().apply(S.ARMOR_BROKEN, 1, false, 0, 5.0)
	_use(1, 1)
	_row(0)
	_same(_damages[1], roundi(20.0 * 1.6 * (1.0 + CONFIG.open_bonus_cap)), "il +60% si moltiplica a parte dal tetto")
	# Un duello nuovo riparte da capo.
	_new_duel(squad.call())
	_use(1, 1)
	_events.clear()
	_duel.start(_duel._setup)
	_check((_all("preparations_changed").back()[0] as Array).all(func(one: Variant) -> bool: return one == null), "ricominciando non resta niente")
	# Un compagno che riposa o è a terra non viene promesso.
	_new_duel(squad.call())
	_duel._rest[Vector2i(0, 1)] = 5
	_duel._rest[Vector2i(2, 1)] = 5
	_row(1)
	_check(not _notes[1].contains("apre"), "una chiusura che riposa non si promette")


# La carta non promette quello che poi non si può fare.
func _check_promises() -> void:
	var heavy: TechniqueData = _role(CLOSES, "spiazzato", "Cara")
	heavy.duel.weight = DuelMoveData.Weight.HEAVY
	var light: TechniqueData = _role(CLOSES, "spiazzato", "Leggera")
	light.duel.weight = DuelMoveData.Weight.LIGHT
	var first: TechniqueData = _role(PREPARE, "spiazzato", "Prima")
	first.duel.weight = DuelMoveData.Weight.LIGHT
	var paid: float = CONFIG.weight_costs[DuelMoveData.Weight.LIGHT]
	var dear: float = CONFIG.weight_costs[DuelMoveData.Weight.HEAVY]
	var squad: Callable = func(closes: Array) -> Array: return [_fighter(LEMURE, 1, [first]), _fighter(TALPA, 1, closes)]
	_new_duel(squad.call([heavy]), paid + dear)
	_row(0)
	_check(_notes[1].contains("apre Cara") and not _notes[1].contains("mancano"), "il Focus basta per tutte e due: promessa semplice — %s" % _notes[1])
	_new_duel(squad.call([heavy]), paid + dear - 7.0)
	_row(0)
	_check(_notes[1].contains("apre Cara, ma poi mancano 7 Focus"), "il Focus non basta: la carta dice quanto manca — %s" % _notes[1])
	_use(0, 1)
	_row(1)
	_check(_notes[1].contains("mancano 7 Focus"), "ed è quello che manca davvero — %s" % _notes[1])
	_new_duel(squad.call([heavy, light]), paid * 2.0)
	_row(0)
	_check(_notes[1].contains("apre Leggera") and not _notes[1].contains("altre") and not _notes[1].contains("Cara"), "fra due, nomina quella che si può pagare — %s" % _notes[1])
	# Lo sconto dell'ordine o della mossa stessa conta.
	var cheap: DuelMoveEffect = DuelMoveEffect.new()
	cheap.kind = DuelMoveEffect.Kind.NEXT_DISCOUNT
	cheap.amount = 7.0
	first.duel.effects = [cheap] as Array[DuelMoveEffect]
	_new_duel(squad.call([heavy]), paid + dear - 7.0)
	_row(0)
	_check(_notes[1].contains("apre Cara") and not _notes[1].contains("mancano"), "lo sconto che dà la mossa è contato — %s" % _notes[1])
	first.duel.effects = [] as Array[DuelMoveEffect]
	# La stessa mossa su due compagni si nomina una volta.
	_new_duel([_fighter(LEMURE, 1, [first]), _fighter(TALPA, 1, [light]), _fighter(COLIBRI, 1, [light])])
	_row(0)
	_check(_notes[1].contains("apre Leggera") and not _notes[1].contains(" e "), "due compagni con la stessa mossa: un nome solo — %s" % _notes[1])
	# Nessuno può più preparare: la chiusura non lo promette.
	var none: String = "nessun compagno può più lasciarlo spiazzato"
	_new_duel(squad.call([light]))
	_row(1)
	_check(not _notes[1].contains(none), "finché un compagno può agire la carta lo chiede")
	_use(0, 0)
	_row(1)
	_check(_notes[1].contains(none) and not _notes[1].contains("se un compagno"), "il compagno ha già agito: la carta lo dice — %s" % _notes[1])
	_new_duel(squad.call([light]))
	_duel._fighter_down[0] = 1
	_row(1)
	_check(_notes[1].contains(none), "resta un mostro solo: la carta lo dice — %s" % _notes[1])


func _check_spending() -> void:
	# Senza preparazione la mossa non spende niente (Davide, 2026-12-25).
	for path: String in ["ravage", "fleche", "heartpiercer", "unfurl", "blow_a_fuse", "fault_line", "undermine"]:
		var owner: String = {"ravage": TASSO, "fleche": FURETTO, "heartpiercer": COLIBRI, "unfurl": LUMACA, "blow_a_fuse": LEMURE}.get(path, TALPA)
		for ready: bool in [false, true]:
			var state: String = (load("res://data/moves/signatures/%s.tres" % path) as TechniqueData).duel.opening.display_name
			_new_duel([_fighter(owner, 2, ["signatures/" + path]), _fighter(TARTARUGA, 1, [_role(PREPARE, state)])], 100.0)
			_duel._lines.gain(0, 3)
			var before: int = _duel._lines.value(0)
			if ready:
				_use(1, 1)
			_row(0)
			_check(before > 0 and _notes[1].contains("spende") == ready, "%s, preparata %s: la carta dice \"spende\" solo se è vero — %s" % [path, ready, _notes[1]])
			_use(0, 1)
			_check(_duel._lines.value(0) == 0 if ready else _duel._lines.value(0) >= before, "%s, preparata %s: tacche da %d a %d" % [path, ready, before, _duel._lines.value(0)])
	# La fame del tasso si azzera, ma non aggiunge più danno.
	_new_duel([_fighter(TASSO, 2, ["signatures/ravage"]), _fighter(LEMURE, 1, [_role(PREPARE, "distratto")])], 100.0)
	_duel._lines.gain(0, 3)
	var had: int = _duel._lines.value(0)
	_use(1, 1)
	_row(0)
	_check(had > 0 and _notes[1].contains("spende %d fame" % had), "la carta dice che spende la fame — %s" % _notes[1])
	var promised: int = _damages[1]
	_same(_use(0, 1), promised, "Ravage fa il danno promesso")
	_same(_duel._lines.value(0), 0, "e la fame si azzera")
	_new_duel([_fighter(COLIBRI, 2, ["air/downdraft"]), _fighter(LEMURE, 1, [_role(PREPARE, "distratto")])], 100.0)
	_states().apply(S.CONFUSED, 2)
	_row(0)
	_check(not _notes[1].contains("consuma") and _closes[1] == 0 and _damages[1] == 50, "Downdraft: il confuso non basta più — %s" % _notes[1])
	_use(0, 1)
	_check(_states().has(S.CONFUSED), "e senza preparazione resta")
	_new_duel([_fighter(COLIBRI, 2, ["air/downdraft"]), _fighter(LEMURE, 1, [_role(PREPARE, "distratto")])], 100.0)
	_states().apply(S.CONFUSED, 2)
	_use(1, 1)
	_row(0)
	_check(_notes[1].contains("consuma: confuso") and _closes[1] == 1, "Downdraft preparata: chiude, e consuma il confuso — %s" % _notes[1])
	_use(0, 1)
	_check(not _states().has(S.CONFUSED), "Downdraft preparata consuma il confuso")
	# Wither guarda ancora la sua condizione; Ebb Tide non chiude più.
	_new_duel([_fighter(TASSO, 1, ["corruption/wither"]), _fighter(MEDUSA, 1, ["water/ebb_tide"])], 100.0)
	_states().apply(S.CORRUPTED)
	_duel._life_lost = PackedFloat32Array([0.0, 12.0, 0.0])
	_row(0)
	_check(_closes[1] == 1 and _damages[1] == 10000, "Wither: chiude se è corrotto, come prima (%d)" % _damages[1])
	_row(1)
	_check(_closes[1] == 0 and _usable[1] == 1, "Ebb Tide: con vita persa si usa, ma non chiude")


func _check_delayed() -> void:
	for prepared: bool in [false, true]:
		_new_duel([_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE, 1, [_role(PREPARE, "logorato")])], 100.0)
		if prepared:
			_use(1, 1)
		_row(0)
		_check(_closes[1] == int(prepared), "Powder Keg: si accende solo se preparata (%s)" % prepared)
		_use(0, 1)
		_events.clear()
		_next_round()
		_same((_all("action_resolved")[0] as Array)[3], 64 if prepared else 40, "Powder Keg scoppia con la preparazione di quando è stata posata")
		_same(_count("move_closed"), int(prepared), "e allora dice che chiude")
	# Preparare nel round dello scoppio non cambia una carica già posata.
	_new_duel([_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE, 1, [_role(PREPARE, "logorato")])], 100.0)
	_use(0, 1)
	_use(1, 1)
	_events.clear()
	_next_round()
	_same((_all("action_resolved")[0] as Array)[3], 40, "una preparazione arrivata dopo non conta")


# Tutte le chiusure vere: quello che dice la carta è il danno, prima e dopo.
func _check_every_closing() -> void:
	var moves: Dictionary = _all_moves()
	for path: String in moves:
		var data: DuelMoveData = (moves[path] as TechniqueData).duel
		if not data.closes_with_companion() or data.delayed or data.effect_of(DuelMoveEffect.Kind.KINDLE) != null:
			continue
		var dealt: Array[int] = []
		var promised: Array[int] = []
		for prepared: bool in [false, true]:
			_new_duel([_fighter(LUMACA, 3, [path]), _fighter(LEMURE, 1, [_role(PREPARE, data.opening.display_name)])], 100.0)
			_duel._moves.flowers = 1  # Lion's Tooth ne vuole uno.
			if data.missing_hits or data.later_missing > 0.0:
				_duel._lines._values[0] = _duel._lines.maximum(0)  # Burnout e Heads or Tails: non gli manca niente
			if prepared:
				_use(1, 1)
			_row(0)
			promised.append(_damages[1])
			dealt.append(_use(0, 1))
		_check(dealt == promised and dealt[0] > 0 and absf(dealt[1] - dealt[0] * 1.6) <= 1.0 * maxi(data.hits, 1), "%s: %d da sola, %d aperta (%s)" % [path, dealt[0], dealt[1], data.opening.display_name])


# Con le tre azioni: l'ultima non promette niente a nessuno.
func _check_with_actions() -> void:
	(load("res://data/config/duel.tres") as DuelConfig).orders = true
	_new_duel([_fighter(TALPA, 1, [_role(CLOSES, "spiazzato", "Chiusura")]), _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato", "Giusta")])])
	_row(1)
	_check(_notes[1].contains("apre Chiusura"), "con due azioni o più: apre Chiusura")
	_duel._actions_left = 1
	_row(1)
	_check(not _notes[1].contains("apre"), "con l'ultima azione non c'è più chi chiude")
	(load("res://data/config/duel.tres") as DuelConfig).orders = false


func _check_switched_off() -> void:
	var off: Callable = func(config: DuelConfig, _boss_now: BossData) -> void: config.preparations = false
	_new_duel([_fighter(TASSO, 1, ["corruption/grave_burst"]), _fighter(LEMURE, 1, [_role(PREPARE, "logorato")])], 100.0, [], 100000.0, off)
	_use(1, 1)
	_row(0)
	_check(_damages[1] == 48 and _closes[1] == 0 and not _notes[1].contains("compagno"), "interruttore spento: una preparazione non apre")
	_states().apply(S.CORRUPTED)
	_row(0)
	_check(_closes[1] == 1 and _notes[1].contains("+70%"), "interruttore spento: vale la condizione di prima")

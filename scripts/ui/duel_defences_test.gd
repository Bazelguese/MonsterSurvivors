extends "res://scripts/ui/duel_reactions_test.gd"
## Prova delle difese che preparano (docs/DESIGN.md, "Difese che preparano"): scenes/tests/
## test_duel_defences.tscn. Sistema vero, senza scena. Un colpo dato in difesa fa reazione, e
## quello che dura poco vale per il turno dopo; chi è rimasto fermo, difendendo, lascia il boss
## aperto per un compagno; il danno promesso dalla carta è quello che il boss perde.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const Part = DuelInterventionPart.Kind
const Style = DuelIntervention.Style
const STYLES: Array = [[Style.DEFENDS, "distratto"], [Style.ASSISTS, "logorato"], [Style.DEFLECTS, "spiazzato"], [Style.RESCUES, ""]]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Reagisce", _check_reacts)
	_group("Turno dopo", _check_next_turn)
	_group("Apre", _check_opens)
	_group("Non apre", _check_shut)
	_group("Spente", _check_defences_off)
	_group("Promesse", _check_promises)
	print("Difese che preparano: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

# Una mossa che in difesa toglie il 20% e, se damage è più di zero, colpisce il boss.
func _guard(element: TypeData, damage: float = 10.0, style: Style = Style.ASSISTS) -> TechniqueData:
	return _strike(element, func(data: DuelMoveData) -> void:
		var help: DuelIntervention = DuelIntervention.new()
		help.style = style
		help.text = "Prova."
		var cut: DuelInterventionPart = DuelInterventionPart.new()
		cut.kind = Part.CUT
		cut.amount = 0.2
		help.parts = [cut] as Array[DuelInterventionPart]
		if damage > 0.0:
			var blow: DuelInterventionPart = DuelInterventionPart.new()
			blow.kind = Part.DAMAGE
			blow.amount = damage
			help.parts.append(blow)
		data.intervention = help)


# Il boss ha il segno del primo elemento della reazione; il mostro 0 difende col secondo.
func _defend_with(kind: Kd, attacks: int = 1, more_1: Array = []) -> void:
	_ready_for(kind, [], more_1)
	var reaction: ReactionData = _data(kind).reaction
	_duel._setup.fighters[0].moves = [_guard(reaction.element_b)] as Array[TechniqueData]
	_attacks(attacks)


func _choose(who: int, choice: int) -> DuelInterventions.Row:
	for k: int in 4:
		if _duel._helper != who:
			_duel.on_fighter_selected(1)
	var row: DuelInterventions.Row = _duel._help.rows(who)[choice]
	_duel.on_action_chosen(choice)
	return row


# who interviene con la voce choice, e si va avanti fino alla scelta dopo o al turno dopo.
func _help(who: int = 0, choice: int = 1) -> DuelInterventions.Row:
	var row: DuelInterventions.Row = _choose(who, choice)
	for k: int in 3000:
		if _duel._state in [State.INTERVENING, State.ENDED] or (_turn() == DuelSystem.Side.PLAYER and _duel._state == State.CHOOSING):
			break
		_duel.advance(STEP)
	return row


func _ways(who: int = 0) -> Array[DuelInterventions.Row]:
	return _duel._help.rows(who)


# --- Un colpo in difesa fa reazione ---

func _check_reacts() -> void:
	var wrong: PackedStringArray = []
	for data: DuelReactionData in SET.list:
		_defend_with(data.kind)
		_to_attack()
		var row: DuelInterventions.Row = _ways()[1]
		if row.reaction.size() != 3 or row.reaction[0] != data.reaction.display_name or row.reaction[1].contains("{") or row.reaction[2].contains("{") or (row.reaction[2].is_empty() == not data.price.is_empty() and not row.reaction[1].contains("Solo lo scoppio")):
			wrong.append("%s: %s" % [data.reaction.display_name, row.reaction])
		_help()
		if _count("reaction_triggered") != 1:
			wrong.append("%s non scatta" % data.reaction.display_name)
	_same(wrong, PackedStringArray(), "le 28 si leggono e scattano anche in difesa")
	# Il segno si usa, e senza segno se ne lascia uno.
	_defend_with(Kd.HIDE_TAMER)
	_to_attack()
	_help()
	_same(_duel._mark, null, "il segno è consumato")
	_defend_with(Kd.HIDE_TAMER)
	_duel._drop_mark()
	_to_attack()
	_same(_ways()[1].reaction, PackedStringArray(), "senza segno la carta non dice niente")
	_help()
	_same([_duel._mark, _count("reaction_triggered")], [_data(Kd.HIDE_TAMER).reaction.element_b, 0], "e il colpo lascia il suo")
	# Una difesa che non colpisce non tocca il segno.
	_defend_with(Kd.HIDE_TAMER)
	_duel._setup.fighters[0].moves = [_guard(_data(Kd.HIDE_TAMER).reaction.element_b, 0.0)] as Array[TechniqueData]
	_to_attack()
	_same(_ways()[1].reaction, PackedStringArray(), "una difesa che non colpisce non reagisce")
	_help()
	_same(_duel._mark, _data(Kd.HIDE_TAMER).reaction.element_a, "e il segno resta")
	# Già fatta nel tuo turno: in difesa solo lo scoppio.
	_ready_for(Kd.HIDE_TAMER, [_guard(_data(Kd.HIDE_TAMER).reaction.element_b)], [_strike(_data(Kd.HIDE_TAMER).reaction.element_a)])
	_act(0, 1)
	_duel._set_mark(_data(Kd.HIDE_TAMER).reaction.element_a, 1)
	_to_attack()
	_same(_ways()[2].reaction[1], DuelReactions.DONE, "già fatta in questo giro: la carta lo dice")
	# L'attacco dopo, nello stesso turno.
	_defend_with(Kd.HIDE_TAMER, 2)
	_duel.config.tamer_target_every = 1
	_to_attack()
	_help()
	_same(_duel._target >= 0, true, "Vapore in difesa: il secondo attacco dello stesso turno non prende il domatore")
	_defend_with(Kd.LIFT)
	_to_attack()
	var before: int = _duel._stagger
	_help()
	_same([_duel._stagger, _duel._help.pushed], [before + 1, true], "Corrente ascensionale: un passo, e conta come quello del turno")
	# Calamita: chi ha già agito colpisce subito.
	_defend_with(Kd.MAGNET, 1, [_strike(_water)])
	_act(1, 0)
	_duel._set_mark(_data(Kd.MAGNET).reaction.element_a, 1)
	_to_attack()
	_check(_ways()[1].reaction[1].contains("gratis: %d" % _duel._reactions._base_damage(_duel._setup.fighters[1])), "Calamita: dice quanto (%s)" % _ways()[1].reaction[1])
	_help()
	_same(_named("Calamita").size(), 1, "e li tira subito")


# --- Quello che dura poco vale per il turno dopo ---

func _check_next_turn() -> void:
	_defend_with(Kd.FLARE, 1, [_strike(_water), _strike(_water)])
	_to_attack()
	_check(_ways()[1].reaction[1].begins_with("Per tutto il tuo prossimo turno"), "Vampata: la carta dice quando")
	_help()
	_act(1, 1)
	_same(_duel._states.count(S.BURN), 1, "e la prima mossa del turno dopo brucia già")
	_pass_round()
	_check(not _chips().contains("vampata"), "poi è finita (%s)" % _chips())
	_defend_with(Kd.SHARPEN, 1, [_strike(_water)])
	_to_attack()
	var full: float = _cost(1)
	_help()
	_same(_cost(1), full - 8.0, "Affilatura: sconto nel turno dopo")
	_pass_round()
	_same(_cost(1), full, "e poi basta")
	# Vetrificato: due turni tuoi.
	_defend_with(Kd.GLASS)
	_to_attack()
	_help()
	_check(_chips().contains("(2)"), "Vetrificato: due turni (%s)" % _chips())
	_pass_round()
	_check(_chips().contains("(1)"), "uno (%s)" % _chips())
	_same(_loss(_knock_down), float(_share(Kd.GLASS)), "e se cade si crepa")
	# Radici: dal turno dopo, non da adesso.
	_defend_with(Kd.ROOT, 2)
	_duel.config.tamer_target_every = 1
	_to_attack()
	_help()
	_same(_duel._target, -1, "Radici: gli altri attacchi di questo turno no")
	_duel.on_action_chosen(0)
	_next_round()
	_to_attack()
	_same(_duel._target, 0, "quelli del prossimo sì")
	# Risacca: torna la mossa di chi ha difeso.
	_defend_with(Kd.TIDE)
	_to_attack()
	var hp: int = _duel._boss_hp
	_help()
	_check(_duel._boss_hp < hp and _count("action_resolved") > 0, "Risacca: a inizio turno la mossa colpisce ancora")
	# Fermo immagine.
	_defend_with(Kd.FREEZE, 2, [_strike(_water), _strike(_water)])
	_to_attack()
	_same(_ways()[1].reaction[2], "il primo colpo del tuo turno non lo ferisce", "Fermo immagine: il prezzo in difesa")
	_help()
	_check(_duel._state == State.INTERVENING, "il secondo attacco di questo turno arriva")
	_duel.on_action_chosen(0)
	_next_round()
	_same(_loss(func() -> void: _act(1, 1)), 0.0, "il primo colpo non lo ferisce")
	_check(_loss(func() -> void: _act(2, 0)) > 0.0, "il secondo sì")
	_to_attack()
	_duel.on_action_chosen(0)
	_next_round()
	_same(_count("boss_attack_skipped"), 1, "e nel turno dopo ha perso un attacco")
	# Corrente: la pozza dura due turni del boss interi.
	_defend_with(Kd.POOL)
	_to_attack()
	_help()
	_check(_chips().contains("2"), "Corrente: due giri (%s)" % _chips())
	_pass_round()
	_pass_round()
	_same(_named("Corrente").size(), 2, "e dà la scossa due volte")
	_same(_duel._reactions.things.size(), 0, "poi si asciuga")
	# Ritorno: chi ha difeso riposa.
	_defend_with(Kd.REWIND)
	_duel._states.apply(S.BURN, 1)
	_duel._states.consume(S.BURN)
	_to_attack()
	_help()
	_same([_duel._can_act(0), _duel._can_act(1)], [false, true], "Ritorno: chi ha difeso riposa il giro dopo")


# --- Chi è rimasto fermo lascia il boss aperto ---

func _open_duel(style: Style, tweak: Callable = Callable()) -> void:
	var closing: Array = [_role(DuelMoveData.Role.CLOSE, "distratto"), _role(DuelMoveData.Role.CLOSE, "logorato"), _role(DuelMoveData.Role.CLOSE, "spiazzato")]
	_play([_plain(TALPA, [_guard(_water, 10.0, style)] + closing), _plain(LEMURE, closing), _plain(FURETTO, [_guard(_water, 10.0, style)])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null
		if tweak.is_valid():
			tweak.call(config))
	_one_attack()


func _opened(who: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	for choice: int in [_duel._setup.fighters[who].moves.size() - 2, _duel._setup.fighters[who].moves.size() - 1, _duel._setup.fighters[who].moves.size()]:
		out.append(int(_duel._moves.is_opened(who, _duel._version(_duel._setup.fighters[who], choice))))
	return out


func _check_opens() -> void:
	for item: Array in STYLES:
		var said: String = item[1]
		_open_duel(item[0])
		_to_attack()
		var row: DuelInterventions.Row = _ways()[1]
		_same("" if row.opening == null else row.opening.display_name, said, "%s: la carta dice %s" % [DuelIntervention.STYLE_NAMES[item[0]], said if not said.is_empty() else "niente"])
		_same(row.opening_text.contains(" di %s (+%d%%)." % [_duel.fighter_title(1), roundi(_duel.config.closing_bonus * 100.0)]), not said.is_empty(), "e chi può chiudere (%s)" % row.opening_text)
		_help()
		var want: PackedByteArray = PackedByteArray([int(said == "distratto"), int(said == "logorato"), int(said == "spiazzato")])
		_same(_opened(1), want, "un compagno può chiudere")
		_same(_opened(0), PackedByteArray([0, 0, 0]), "chi l'ha aperto no")
		if said.is_empty():
			continue
		var told: Array = _last("preparations_changed")[0]
		_same((told[0] as DuelOpeningData).display_name, said, "si vede nella sua casella")
		_same(_duel._class.preparations(1), 1, "e conta fra le preparazioni")
		_pass_round_quietly()
		_same(_opened(1), PackedByteArray([0, 0, 0]), "dopo il tuo turno non vale più")
	# Chi l'ha aperto esce per un cambio: il boss resta aperto anche per chi entra.
	_open_duel(Style.DEFENDS)
	_to_attack()
	_help()
	_duel._moves.fighter_left(0)
	_same([_opened(1), _opened(0)], [PackedByteArray([1, 0, 0]), PackedByteArray([1, 0, 0])], "esce chi l'ha aperto: vale per tutti")
	# Chi l'ha aperto prepara anche con una mossa: valgono tutte e due.
	_open_duel(Style.DEFENDS)
	_to_attack()
	_help()
	_duel._setup.fighters[0].moves.append(_role(DuelMoveData.Role.PREPARE, "logorato"))
	_act(0, 5)
	_same(_opened(1), PackedByteArray([1, 1, 0]), "difesa e mossa: due aperture")
	_same(_duel._class.preparations(1), 1, "ma un mostro conta una volta")
	_same((_last("preparations_changed")[0] as Array).filter(func(one: DuelOpeningData) -> bool: return one != null).size(), 2, "e si vedono tutte e due")


# Passa il giro senza che nessuno difenda.
func _pass_round_quietly() -> void:
	_to_attack()
	_duel.on_action_chosen(0)
	_next_round()


func _check_shut() -> void:
	# Chi ha già agito.
	_open_duel(Style.DEFENDS)
	_act(0, 0)
	_to_attack()
	var row: DuelInterventions.Row = _ways()[1]
	_same([row.opening, not row.opening_text.is_empty()], [null, false], "chi ha già agito non apre")
	_help()
	_same(_opened(1), PackedByteArray([0, 0, 0]), "e infatti il boss è chiuso")
	# Chi è fermo di fianco a lui sì.
	_open_duel(Style.DEFENDS)
	_act(0, 0)
	_to_attack()
	_help(2)
	_same(_opened(1), PackedByteArray([1, 0, 0]), "un altro rimasto fermo sì")
	# Incassa.
	_open_duel(Style.DEFENDS)
	_pass_round_quietly()
	_same(_opened(1), PackedByteArray([0, 0, 0]), "nessuno difende: niente")
	# Chi cade difendendo.
	_open_duel(Style.DEFENDS)
	_to_attack()
	_choose(0, 1)
	_duel._life[0] = 1.0
	_duel._target = 0
	for k: int in 3000:
		if _turn() == DuelSystem.Side.PLAYER and _duel._state == State.CHOOSING:
			break
		_duel.advance(STEP)
	_same([_duel.is_fighter_down(0), _opened(1)], [true, PackedByteArray([0, 0, 0])], "chi cade difendendo non apre")


func _check_defences_off() -> void:
	_open_duel(Style.DEFENDS, func(config: DuelConfig) -> void: config.help_openings = [] as Array[DuelOpeningData])
	_to_attack()
	_same(_ways()[1].opening, null, "elenco vuoto: nessuna apertura")
	_open_duel(Style.DEFENDS, func(config: DuelConfig) -> void: config.acted_help_share = 1.0)
	_to_attack()
	_same(_ways()[1].opening, null, "senza guardia nemmeno")
	_defend_with(Kd.HIDE_TAMER)
	_duel.config.help_reacts = false
	_to_attack()
	_same(_ways()[1].reaction, PackedStringArray(), "reazioni in difesa spente: la carta tace")
	_help()
	_same([_count("reaction_triggered"), _duel._mark], [0, _data(Kd.HIDE_TAMER).reaction.element_b], "e il colpo lascia il segno come prima")


# --- Duelli a caso: quanto perde il boss è quello che dice la carta ---

func _check_promises() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 21
	var wrong: PackedStringArray = []
	var tried: int = 0
	var reacted: Dictionary[String, int] = {}
	for game: int in 110:
		seed(900 + game)
		_real(SQUADS[game % SQUADS.size()], dice, ["rampasso", "lombrico", "squalo", "sfinge", "padrone"][game % 5])
		var told: DuelInterventions.Row = null
		var before: int = 0
		var seen: int = 0
		var about: String = ""
		for k: int in 9000:
			if _duel._state == State.ENDED or _duel._round > 7:
				break
			if told != null and _duel._state == State.BOSS_GAP and not _duel._scene_busy:
				# I colpi che il boss confuso si dà da solo non sono dell'intervento, e nemmeno
				# le spine o la risposta di una protezione messa prima (Hedgehog, Riposte).
				for args: Array in (_events.get("boss_state_damage", []) as Array).slice(seen):
					before -= args[1] if args[0] in ["si colpisce", "Riposte"] or args[0] == "Hedgehog" and told.title != "Hedgehog" else 0
				if absi(before - _duel._boss_hp - told.outcome.boss_damage) > 3:
					wrong.append("%s: perde %d, detto %d, scritte %s" % [about, before - _duel._boss_hp, told.outcome.boss_damage, (_events.get("boss_state_damage", []) as Array).slice(seen)])
				tried += 1
				told = null
			if _duel._state == State.INTERVENING:
				var rows: Array[DuelInterventions.Row] = _duel._help.rows(_duel._helper)
				var choice: int = 0
				for row: int in range(1, rows.size()):
					if rows[row].usable and (choice == 0 or rows[row].reaction.size() > rows[choice].reaction.size() or dice.randf() < 0.3 and rows[row].reaction.size() == rows[choice].reaction.size()):
						choice = row
				told = rows[choice] if rows[choice].outcome.touches else null
				# Le cose del campo che scattano da sole durante l'attacco non le promette nessuno.
				before = _duel._boss_hp
				seen = (_events.get("boss_state_damage", []) as Array).size()
				var answers: bool = _duel._moves.placed.any(func(item: DuelMoves.Placed) -> bool: return item.kind == DuelMoveEffect.Kind.TAMER_RIPOSTE)
				if answers or _duel._moves.things_on_boss() > 0 or _duel._reactions._waiting.has(Kd.MUTATE) or _duel._reactions._now.has(Kd.MUTATE):
					told = null
				about = "duello %d giro %d, %s, %s %s" % [game, _duel._round, _duel._attack.display_name, rows[choice].title, rows[choice].reaction]
				if told != null and rows[choice].reaction.size() > 0:
					reacted[rows[choice].reaction[0]] = reacted.get(rows[choice].reaction[0], 0) + 1
				_duel.on_action_chosen(choice)
			elif _duel._state == State.CHOOSING:
				_duel._focus = _duel._focus_max
				if _duel._mark == null:
					_duel._set_mark(TYPES[dice.randi_range(0, TYPES.size() - 1)], 0)
				_duel.on_action_chosen(_random_choice(dice))
			elif _duel._state == State.TARGETING:
				_duel.on_support_target_chosen(dice.randi_range(0, _duel._setup.fighters.size()))
			elif _duel._state == State.ORDERING:
				_pass()
			else:
				_duel.advance(STEP)
	_same(wrong.slice(0, 12), PackedStringArray(), "%d colpi in difesa tolgono quanto promesso" % tried)
	_check(tried > 100 and reacted.size() > 8, "abbastanza (%d, %s)" % [tried, reacted])

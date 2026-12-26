extends "res://scripts/ui/duel_preparations_test.gd"
## Prova delle classi nel duello (docs/PIANO_CLASSI.md, sezione 3):
## scenes/tests/test_duel_classes.tscn. Usa gli attrezzi della prova delle
## preparazioni: duello vero, boss senza debolezze e con tantissima vita.
##   --quit-at-end      si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=Cacciatore  solo i gruppi che cominciano così

const HUNTER: ClassData = preload("res://data/classes/cacciatore.tres")
const SPECIALIST: ClassData = preload("res://data/classes/specialista.tres")
const STRATEGIST: ClassData = preload("res://data/classes/stratega.tres")

var _tamer: ClassData


func _ready() -> void:
	var shared: DuelConfig = load("res://data/config/duel.tres")
	shared.interventions = false
	shared.orders = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_class_data)
	_group("Cacciatore", _check_hunter)
	_group("Specialista", _check_specialist)
	_group("Riposo", _check_rests)
	_group("Stratega", _check_strategist)
	_group("Ritardo", _check_class_delayed)
	_group("Boss", _check_boss_turn)
	_group("Terra", _check_left_when_down)
	_group("Annuncio", _check_close_text)
	_group("Tutte", _check_every_move)
	_group("Spento", _check_class_off)
	_group("Prova", _check_practice)
	print("Classi nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Un duello con la classe tamer. Si parte due volte: la prima non sa la classe.
func _class_duel(tamer: ClassData, fighters: Array, focus: float = 100.0, tweak: Callable = Callable()) -> void:
	_new_duel(fighters, focus, [], 100000.0, tweak)
	_duel._setup.tamer_class = tamer
	_events.clear()
	_duel.start(_duel._setup)


func _hit(damage: float = 20.0, title: String = "Colpo") -> TechniqueData:
	var data: DuelMoveData = _data(damage)
	data.leaves_state = false
	return _made_up("earth", data, title)


# Il boss a terra dal turno del giocatore.
func _floor_boss(down: bool = true) -> void:
	_duel._down = down
	_duel._rises_on_own_turn = false


# Il giro finisce come nel gioco: chi non ha agito è rimasto fermo.
func _pass_round() -> void:
	var round: int = _duel._round
	_rings.clear()
	while _duel._state == DuelSystem._State.ACTING:
		_duel.advance(STEP)
	if _choosing():
		_duel._end_player_turn()
	var guard: int = 0
	while not (_choosing() and _duel._round > round) and not _duel.is_over() and guard < 6000:
		_tick()
		guard += 1


func _returning() -> Array:
	return Array(_all("returning_changed").back()[0]).map(func(value: float) -> float: return snappedf(value, 0.01))


func _check_class_data() -> void:
	_same([HUNTER.duel_downed_bonus, HUNTER.duel_return_bonus, HUNTER.duel_partner_bonus], [0.5, 0.0, 0.0], "Cacciatore: +50% a terra")
	_same([SPECIALIST.duel_downed_bonus, SPECIALIST.duel_return_bonus, SPECIALIST.duel_partner_bonus], [0.0, 0.4, 0.0], "Specialista: +40% a chi rientra")
	_same([STRATEGIST.duel_downed_bonus, STRATEGIST.duel_return_bonus, STRATEGIST.duel_partner_bonus], [0.0, 0.0, 1.2], "Stratega: +120% per ogni preparazione in più")
	for one: ClassData in [HUNTER, SPECIALIST, STRATEGIST]:
		_check(one.duel_text.begins_with("Nel duello: ") and one.bonus_text.begins_with("Nell'orda: "), "%s: una frase per l'orda e una per il duello" % one.display_name)


func _check_hunter() -> void:
	var squad: Callable = func() -> Array: return [_fighter(TALPA, 1, [_hit(), _role(CLOSES, "spiazzato")]), _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato")])]
	var common: float = 1.0 + CONFIG.downed_damage_multiplier - 1.0
	_class_duel(HUNTER, squad.call())
	_row(0)
	_check(_damages[0] == 10 and _damages[1] == 20 and not _notes[1].contains("a terra"), "boss in piedi: danno normale")
	_floor_boss()
	_row(0)
	_same([_damages[0], _damages[1]], [roundi(10.0 * common * 1.5), roundi(20.0 * common * 1.5)], "a terra: attacco base e mossa +50%, moltiplicato a parte")
	_check(_notes[0].contains("a terra: +50%") and _notes[1].contains("a terra: +50%"), "e la carta lo dice — %s / %s" % [_notes[0], _notes[1]])
	var promised: int = _damages[1]
	_same(_use(0, 1), promised, "il colpo fa quello che dice la carta")
	_class_duel(HUNTER, squad.call())
	_floor_boss()
	promised = 0
	_row(1)
	promised = _damages[0]
	_same(_use(1, 0), promised, "anche l'attacco base")
	# Fuori dal tetto comune.
	_class_duel(HUNTER, squad.call())
	_floor_boss()
	_states().apply(S.ARMOR_BROKEN, 1, false, 0, 5.0)
	_row(0)
	_same(_damages[1], roundi(20.0 * (1.0 + CONFIG.open_bonus_cap) * 1.5), "oltre il tetto dei bonus aperti")
	# L'All-Out e la bruciatura no.
	_class_duel(STRATEGIST, squad.call())
	_floor_boss()
	var all_out: int = _duel.all_out_damage()
	_class_duel(HUNTER, squad.call())
	_floor_boss()
	_same(_duel.all_out_damage(), all_out, "l'All-Out è quello di tutti")
	var burns: Array = []
	for tamer: ClassData in [STRATEGIST, HUNTER]:
		_class_duel(tamer, squad.call())
		_states().apply(S.BURN, 3)
		_floor_boss()
		_only_ticks()
		burns.append((_all("boss_state_damage")[0] as Array)[1])
	_same(burns[0], burns[1], "la bruciatura è quella di tutti")
	# Quello che la mossa lascia in campo sì, quando colpisce.
	var lasting: TechniqueData = _hit(20.0, "Resta")
	lasting.duel.effects = [_effect(DuelMoveEffect.Kind.LINGER, {"damage": 10.0, "turns": 2})] as Array[DuelMoveEffect]
	for down: bool in [false, true]:
		_class_duel(HUNTER, [_fighter(TALPA, 1, [lasting]), _fighter(LEMURE)])
		_use(0, 1)
		_floor_boss(down)
		_same(_only_ticks(), roundi(10.0 * common * 1.5) if down else 10, "una mossa che resta: a terra %s" % down)
	# Chi toglie una parte fissa di vita non ci guadagna.
	var share: TechniqueData = _hit(0.0, "Parte")
	share.duel.boss_life_share = 0.01
	_class_duel(HUNTER, [_fighter(TALPA, 1, [share])])
	_floor_boss()
	_row(0)
	_check(_damages[1] == 1000 and not _notes[1].contains("+50%"), "una parte fissa di vita resta quella — %s" % _notes[1])


func _trio() -> Array:
	return [_fighter(TALPA, 1, [_hit(), _role(PREPARE, "spiazzato", "Prepara")]), _fighter(LEMURE, 1, [_hit()]), _fighter(COLIBRI, 1, [_hit()])]


func _check_specialist() -> void:
	_class_duel(SPECIALIST, _trio())
	_row(0)
	_check(_damages[1] == 20 and _returning() == [0.0, 0.0, 0.0], "al primo giro non rientra nessuno")
	_use(0, 1)
	_pass_round()
	_same(_returning(), [0.0, 0.4, 0.4], "chi è rimasto fermo rientra")
	_row(0)
	_check(_damages[1] == 20 and not _notes[1].contains("rientra"), "chi ha agito no")
	_row(1)
	_check(_damages[0] == 14 and _damages[1] == 28 and _notes[1].contains("rientra: +40%") and _notes[0].contains("rientra: +40%"), "attacco base e mossa +40%% — %s" % _notes[1])
	_same(_use(1, 1), 28, "il colpo fa quello che dice la carta")
	_select(2)
	_same(_returning(), [0.0, 0.0, 0.0], "uno per round: l'altro lo perde")
	_row(2)
	_check(_damages[1] == 20 and not _notes[1].contains("rientra"), "e la sua carta non lo promette più")
	_same(_use(2, 1), 20, "né lo prende")
	_pass_round()
	_same(_returning(), [0.4, 0.0, 0.0], "nel round dopo rientra chi è rimasto fuori")
	# Fermi due round: vale sempre +40%.
	_pass_round()
	_pass_round()
	_same(_returning(), [0.4, 0.4, 0.4], "star fermi ancora non accumula")
	_same(_use(0, 1), 28, "il primo che agisce prende +40%")
	# Se prima agisce uno che non rientra, il premio resta.
	_pass_round()
	_use(0, 1)
	_select(1)
	_same(_returning(), [0.0, 0.4, 0.4], "l'azione di chi non rientra non lo consuma")
	# Anche un'azione senza danno.
	_class_duel(SPECIALIST, _trio())
	_pass_round()
	_row(0)
	_check(not _notes[2].contains("rientra"), "una mossa senza danno non promette niente — %s" % _notes[2])
	_use(0, 2)
	_select(1)
	_same(_returning(), [0.0, 0.0, 0.0], "ma lo consuma")
	# La mossa doppia: vale per tutta l'azione.
	_class_duel(SPECIALIST, _trio())
	_pass_round()
	_duel._moves.repeat_ready = true
	_same(_use(0, 1), 56, "una mossa doppia: +40% tutte e due le volte")
	# Quello che la mossa lascia in campo.
	var lasting: TechniqueData = _hit(20.0, "Resta")
	lasting.duel.effects = [_effect(DuelMoveEffect.Kind.LINGER, {"damage": 10.0, "turns": 2})] as Array[DuelMoveEffect]
	lasting.duel.note = "poi {a}"
	_class_duel(SPECIALIST, [_fighter(TALPA, 1, [lasting]), _fighter(LEMURE)])
	_pass_round()
	_row(0)
	_check(_notes[1].contains("poi 14"), "la carta dice quanto farà quello che resta — %s" % _notes[1])
	_use(0, 1)
	_same(_only_ticks(), 14, "e lo fa")


# Un KO non è una pausa.
func _check_rests() -> void:
	_class_duel(SPECIALIST, _trio())
	_duel._fighter_down[1] = 1
	_pass_round()
	_duel.heal_target(2, 0.5, true)
	_row(0)
	_same(_returning(), [0.4, 0.0, 0.4], "chi era a terra e si rialza non rientra")
	_class_duel(SPECIALIST, _trio())
	_duel._end_player_turn()
	_duel._life[1] = 0.0
	_duel._fall_if_empty(1)
	_duel.heal_target(2, 0.5, true)
	var guard: int = 0
	while not _choosing() and guard < 6000:
		_tick()
		guard += 1
	_same(_returning(), [0.4, 0.0, 0.4], "chi si è riposato, è caduto e si è rialzato non rientra")
	# Un duello nuovo riparte da capo.
	_duel.start(_duel._setup)
	_same(_returning(), [0.0, 0.0, 0.0], "ricominciando non rientra nessuno")
	# Rialzato in questo round e rimasto fermo: era a terra quando il round è cominciato.
	_duel._fighter_down[1] = 1
	_pass_round()
	_duel.rescue_fighter(1)
	_pass_round()
	_same(_returning(), [0.4, 0.0, 0.4], "rialzato a metà round: non è una pausa")
	_pass_round()
	_same(_returning(), [0.4, 0.4, 0.4], "il round dopo sì")


func _check_strategist() -> void:
	var squad: Callable = func() -> Array: return [
			_fighter(TALPA, 1, [_role(CLOSES, "spiazzato", "Chiusura"), _role(PREPARE, "spiazzato", "Mia")]),
			_fighter(LEMURE, 1, [_role(PREPARE, "spiazzato", "Giusta"), _role(PREPARE, "logorato", "Sbagliata")]),
			_fighter(COLIBRI, 1, [_role(PREPARE, "distratto", "Altra"), _role(CLOSES, "spiazzato", "Seconda")]),
			_fighter(MEDUSA, 1, [_role(PREPARE, "logorato", "Terza")])]
	_class_duel(STRATEGIST, squad.call())
	_use(1, 1)
	_row(0)
	_check(_damages[1] == 32 and _notes[1].begins_with("CHIUDE! +60%: è spiazzato"), "una preparazione: +60%% come per tutti — %s" % _notes[1])
	_use(2, 1)
	_row(0)
	_check(_damages[1] == 56 and _notes[1].begins_with("CHIUDE! +180%: 2 preparazioni"), "la seconda, di qualsiasi stato: +180%% — %s" % _notes[1])
	_same(_use(0, 1), 56, "il colpo fa quello che dice la carta")
	_class_duel(STRATEGIST, squad.call())
	_use(1, 2)
	_use(2, 1)
	_row(0)
	_check(_damages[1] == 20 and _closes[1] == 0, "due sbagliate non aprono")
	# L'ordine non conta: la giusta può arrivare per seconda.
	_class_duel(STRATEGIST, squad.call())
	_use(2, 1)
	_use(1, 1)
	_row(0)
	_same(_damages[1], 56, "la giusta può arrivare per seconda")
	# Senza contare le azioni ne preparano anche tre.
	_use(3, 1)
	_row(0)
	_same(_damages[1], 80, "tre preparazioni: +300%")
	# Le sue non contano, e lo stesso compagno conta una volta.
	_class_duel(STRATEGIST, squad.call())
	_use(0, 2)
	_select(1)
	_use(1, 1)
	_duel._acted[0] = 0
	_duel._acted[1] = 0
	_use(1, 2)
	_select(0)
	_row(0)
	_check(_duel._class.extra_preparations(0) == 0, "la propria preparazione e una ripetuta non contano")
	for tamer: ClassData in [HUNTER, SPECIALIST]:
		_class_duel(tamer, squad.call())
		_use(1, 1)
		_use(2, 1)
		_row(0)
		_check(_damages[1] == 32 and _notes[1].begins_with("CHIUDE! +60%: è spiazzato"), "%s: la seconda non cambia niente" % tamer.display_name)
	# Cosa promettono le carte.
	_class_duel(STRATEGIST, squad.call())
	_use(1, 1)
	_row(2)
	_check(_notes[1].contains("rinforza Chiusura"), "chi prepara per secondo dice cosa rinforza — %s" % _notes[1])
	_row(0)
	_check(_notes[1].contains("+180% se prepara un altro"), "e la chiusura dice che può crescere — %s" % _notes[1])
	_use(2, 1)
	_use(3, 0)
	_row(0)
	_check(not _notes[1].contains("se prepara un altro"), "quando non può più, no — %s" % _notes[1])


func _check_class_delayed() -> void:
	# Stratega: la carica tiene le preparazioni di quando è stata posata.
	_class_duel(STRATEGIST, [_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE, 1, [_role(PREPARE, "logorato")]), _fighter(TALPA, 1, [_role(PREPARE, "distratto")])])
	_use(1, 1)
	_use(2, 1)
	_use(0, 1)
	_events.clear()
	_pass_round()
	_same((_all("action_resolved")[0] as Array)[3], 112, "Powder Keg scoppia con le due preparazioni")
	# Specialista: tiene il rientro del lancio, e non quello di dopo.
	_class_duel(SPECIALIST, [_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE)])
	_pass_round()
	_row(0)
	_check(_notes[1].contains("rientra: +40%"), "la carta di uno scoppio in ritardo lo dice — %s" % _notes[1])
	_use(0, 1)
	_events.clear()
	_pass_round()
	_same((_all("action_resolved")[0] as Array)[3], 56, "Powder Keg lanciata da chi rientra: +40% quando scoppia")
	_class_duel(SPECIALIST, [_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE)])
	_use(0, 1)
	_duel._acted[0] = 0
	_events.clear()
	_pass_round()
	_same((_all("action_resolved")[0] as Array)[3], 40, "se il padrone rientra dopo, la carica non cambia")
	# Cacciatore: conta com'è il boss quando scoppia.
	for down: bool in [false, true]:
		_class_duel(HUNTER, [_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE)])
		_floor_boss(not down)
		_use(0, 1)
		_floor_boss(down)
		_events.clear()
		_pass_round()
		_same((_all("action_resolved")[0] as Array)[3], roundi(40.0 * CONFIG.downed_damage_multiplier * 1.5) if down else 40, "Powder Keg guarda il boss quando scoppia (a terra %s)" % down)


# Le mosse vere: la carta dice sempre il danno che farà.
# Nel turno del boss il premio di chi rientra non c'è: quello che lascia un
# intervento vale come con le altre classi, e il premio resta per dopo.
func _check_boss_turn() -> void:
	for path: String in ["body/feather_dart", "corruption/blight", "lightning/thunderhead"]:
		var powers: PackedFloat32Array = PackedFloat32Array()
		for tamer: ClassData in [HUNTER, SPECIALIST]:
			_class_duel(tamer, [_fighter(TALPA, 1, [path]), _fighter(LEMURE)])
			_duel._end_player_turn()
			var effect: DuelMoveEffect
			for part: DuelInterventionPart in (load("res://data/moves/%s.tres" % path) as TechniqueData).duel.intervention.parts:
				effect = part.effect if part.effect != null else effect
			_duel._moves.place_from(effect, 0, 1, 0, 1.0)
			powers.append((_duel._moves.placed.back() as DuelMoves.Placed).power)
		_check(is_equal_approx(powers[0], powers[1]), "%s da un intervento: senza il +40%% (%s)" % [path, powers])
	_class_duel(SPECIALIST, _trio())
	_pass_round()
	_same(_returning(), [0.4, 0.4, 0.4], "e nel round dopo il premio c'è")


# Una mossa posata col boss a terra lavora quando si è rialzato: la carta lo sa.
func _check_left_when_down() -> void:
	for kind: DuelMoveEffect.Kind in [DuelMoveEffect.Kind.TRAP, DuelMoveEffect.Kind.RETURN]:
		var left: TechniqueData = _hit(20.0, "Lascia")
		left.duel.effects = [_effect(kind, {"damage": 10.0, "turns": 2, "count": 1})] as Array[DuelMoveEffect]
		left.duel.note = "poi {a}"
		_class_duel(HUNTER, [_fighter(TALPA, 1, [left]), _fighter(LEMURE)])
		_floor_boss()
		_row(0)
		_check(_damages[1] == 45 and _notes[1].contains("poi 10"), "a terra: il colpo cresce, quello che arriva dopo no — %d, %s" % [_damages[1], _notes[1]])


# "se prepara un altro" è un consiglio della carta: a colpo dato non si dice più.
func _check_close_text() -> void:
	_class_duel(STRATEGIST, [_fighter(TALPA, 1, [_role(CLOSES, "spiazzato", "Chiusura")]), _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato")]), _fighter(COLIBRI, 1, [_role(PREPARE, "distratto")])])
	_use(1, 1)
	_row(0)
	_check(_notes[1].contains("se prepara un altro"), "la carta lo dice")
	_events.clear()
	_use(0, 1)
	var told: String = (_all("move_closed")[0] as Array)[2]
	_check(told.contains("+60%") and not told.contains("se prepara"), "l'annuncio no — %s" % told)
	# Uno scoppio in ritardo, coi mostri di nuovo pronti.
	_class_duel(STRATEGIST, [_fighter(FURETTO, 1, ["fire/powder_keg"]), _fighter(LEMURE, 1, [_role(PREPARE, "logorato")]), _fighter(TALPA, 1, [_role(PREPARE, "distratto")])])
	_use(1, 1)
	_use(0, 1)
	_events.clear()
	_pass_round()
	told = (_all("move_closed")[0] as Array)[2]
	_check(not told.contains("se prepara"), "nemmeno per uno scoppio in ritardo — %s" % told)
	# Prima la sbagliata: chi chiude sa già quanto varrà quella giusta.
	_class_duel(STRATEGIST, [_fighter(TALPA, 1, [_role(CLOSES, "spiazzato", "Chiusura")]), _fighter(LEMURE, 1, [_role(PREPARE, "spiazzato")]), _fighter(COLIBRI, 1, [_role(PREPARE, "distratto")])])
	_use(2, 1)
	_row(0)
	_check(_notes[1].contains("+180% se un compagno lo lascia spiazzato"), "prima la sbagliata: la giusta varrà +180%% — %s" % _notes[1])


func _check_every_move() -> void:
	var wrong: PackedStringArray = PackedStringArray()
	var tried: int = 0
	var moves: Dictionary = _all_moves()
	for path: String in moves:
		var data: DuelMoveData = (moves[path] as TechniqueData).duel
		if data.delayed or data.needs_target():
			continue
		for tamer: ClassData in [HUNTER, SPECIALIST, STRATEGIST]:
			var state: String = data.opening.display_name if data.opening != null else "spiazzato"
			_class_duel(tamer, [_fighter(LUMACA, 3, [path]), _fighter(LEMURE, 1, [_role(PREPARE, state)]), _fighter(TALPA, 1, [_role(PREPARE, "logorato")])])
			if tamer == SPECIALIST:
				_pass_round()
			_use(1, 1) if tamer == STRATEGIST else null
			_use(2, 1) if tamer == STRATEGIST else null
			_floor_boss(tamer == HUNTER)
			_row(0)
			if _usable[1] == 0:
				continue
			var promised: int = _damages[1]
			_events.clear()
			_use(0, 1)
			var got: int = 0
			if _count("action_resolved") > 0:
				got = (_all("action_resolved")[0] as Array)[3]
			tried += 1
			if got != promised:
				wrong.append("%s con %s: %d, promesso %d" % [path, tamer.display_name, got, promised])
	_check(wrong.is_empty() and tried > 200, "carta e colpo dicono lo stesso (%d casi)%s" % [tried, "" if wrong.is_empty() else ": " + "; ".join(wrong)])


# Il duello di prova (tasto B): il numero di mostri giusto, e squadre che si aprono.
func _check_practice() -> void:
	var played: DuelSetup = load("res://data/duel/prova_classi.tres")
	for tamer: ClassData in [HUNTER, SPECIALIST, STRATEGIST]:
		var setup: DuelSetup = played.for_class(tamer)
		_check(setup.fighters.size() == tamer.field_monsters and setup.tamer_class == tamer, "%s: %d mostri nel duello di prova" % [tamer.display_name, setup.fighters.size()])
		_new_duel(setup.fighters)
		for i: int in setup.fighters.size():
			var opens: int = 0
			for move: TechniqueData in setup.fighters[i].moves:
				_check(_owns(setup.fighters[i].monster, move), "%s conosce %s" % [setup.fighters[i].monster.display_name, move.display_name])
				opens += _duel._moves.opens(i, move.duel).size()
			_check(opens > 0, "%s: %s apre la chiusura di un compagno" % [tamer.display_name, setup.fighters[i].monster.display_name])
	_check(played.fighters.size() == 4, "e la squadra intera resta di quattro")


func _owns(monster: MonsterData, move: TechniqueData) -> bool:
	if monster.signature_moves_at(2).has(move):
		return true
	for entries: Variant in [monster.start_moves, monster.level_moves, monster.goal_moves]:
		for entry: MoveEntry in entries:
			if entry.move == move:
				return true
	return false


func _check_class_off() -> void:
	var off: Callable = func(config: DuelConfig, _boss_now: BossData) -> void: config.class_rules = false
	_class_duel(HUNTER, _trio(), 100.0, off)
	_floor_boss()
	_row(0)
	_check(_damages[1] == roundi(20.0 * CONFIG.downed_damage_multiplier) and not _notes[1].contains("a terra"), "interruttore spento: Cacciatore come tutti")
	_class_duel(SPECIALIST, _trio(), 100.0, off)
	_pass_round()
	_same(_returning(), [0.0, 0.0, 0.0], "interruttore spento: non rientra nessuno")
	_class_duel(null, _trio())
	_same(_duel._class.data, CONFIG.default_class, "senza classe vale quella di riserva")

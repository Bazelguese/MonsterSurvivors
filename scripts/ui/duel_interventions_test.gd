extends Control
## Prova degli interventi nel turno del boss (docs/PIANO_INTERVENTI.md):
## scenes/tests/test_duel_interventions.tscn. Sistema vero, senza scena. Gioca
## da sola: nel pannello Output un "[ok]" o "[NO]" per controllo.
## Opzioni dopo "--": --quit-at-end, --only=<inizio del nome di un gruppo>.

const STEP: float = 0.02
const Kind = DuelInterventionPart.Kind
const State = DuelSystem._State
const Defense = DuelSystem.Defense
const S = TypeData.ElementState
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
var _only: String = ""
var _duel: DuelSystem
var _events: Dictionary = {}
## Cosa si fa quando si apre l'anello sul domatore: "none", "press", "early".


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_data)
	_group("Conti", _check_forecasts)
	_group("Scelta", _check_choice)
	_group("Pezzi", _check_parts)
	_group("Turno", _check_turn_rules)
	_group("Bersagli", _check_targets)
	_group("Squadra", _check_squad_size)
	_group("Speciale", _check_special)
	_group("Salvezza", _check_last_stand)
	_group("Cinque mosse", _check_five_moves)
	_group("Comuni", _check_common)
	print("Interventi: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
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
	print(("[ok] " if ok else "[NO] ") + what)


func _same(got: Variant, want: Variant, what: String) -> void:
	var ok: bool = is_equal_approx(got, want) if (got is float or want is float) else got == want
	_check(ok, "%s: %s%s" % [what, str(got), "" if ok else " (atteso %s)" % str(want)])


# --- Attrezzi ---

func _fighter(monster: String, moves: Array = [], stage: int = 1) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = load("res://data/monsters/%s.tres" % monster)
	fighter.stage = stage
	fighter.max_life = 1000.0
	var list: Array[TechniqueData] = []
	for move: String in moves:
		# Le mosse riviste che non si usano più in difesa qui tengono l'intervento di prima.
		list.append(DuelHelpSamples.move(move))
	fighter.moves = list
	return fighter


# Un duello contro un boss senza elementi con tanta vita, che attacca con colpi
# senza elemento da 10 (sui mostri 50); si ferma al primo attacco.
func _new_duel(fighters: Array, hits: int = 2, tweak: Callable = Callable(), types: Array[TypeData] = []) -> void:
	if _duel != null:
		_duel.free()
	var boss: BossData = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	boss.types = types
	boss.max_hp = 100000.0
	var attack: BossAttackData = BossAttackData.new()
	attack.display_name = "Prova"
	attack.damage_per_hit = 10.0
	var delays: PackedFloat32Array = []
	delays.resize(hits)
	delays.fill(0.5)
	attack.hit_delays = delays
	attack.ring_seconds = 0.4
	var attacks: Array[BossAttackData] = [attack]
	boss.attacks = attacks
	# Solo l'attacco di prova: quelli del corpo in 3D (presa, pugni, spazzate) li ha test_duel_blows.
	if boss.body != null:
		boss.body = boss.body.duplicate() as BossBodyData
		boss.body.attacks = []
	_duel = DuelSystem.new()
	_duel.config = (load("res://data/config/duel.tres") as DuelConfig).duplicate() as DuelConfig
	_duel.config.interventions = true
	_duel.config.orders = false
	# "Più forte dopo gli interventi" è una condizione di prima (test_duel_preparations ha le nuove).
	_duel.config.preparations = false
	# Qui sempre 5 volte, per conti facili; i numeri del gioco li prova "Squadra".
	_duel.config.monster_hit_by_squad = PackedFloat32Array([5.0])
	_duel.chart = (load("res://data/types/chart.tres") as TypeChart).duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel.boss = boss
	_duel.all_out = load("res://data/config/all_out.tres")
	if tweak.is_valid():
		tweak.call(_duel.config, boss)
	add_child(_duel)
	_duel.set_process(false)
	_events.clear()
	for info: Dictionary in (_duel.get_script() as Script).get_script_signal_list():
		_duel.connect(info["name"], _record.bind(info["name"]))
	var setup: DuelSetup = DuelSetup.new()
	var list: Array[DuelFighter] = []
	list.assign(fighters)
	setup.fighters = list
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = 50.0
	_duel.start(setup)
	# Niente difese: i conti restano quelli delle tabelle.
	_duel._defense_cut.fill(0.0)
	_duel._magic_cut.fill(0.0)


func _record(...args: Array) -> void:
	var title: String = args.pop_back()
	if not _events.has(title):
		_events[title] = []
	(_events[title] as Array).append(args.duplicate())


func _all(title: String) -> Array:
	return _events.get(title, [])


func _last(title: String) -> Array:
	return _all(title)[-1] if not _all(title).is_empty() else []


func _tick() -> void:
	_duel.advance(STEP)


# Tutti passano: va avanti fino alla prossima scelta di un intervento.
func _to_attack() -> void:
	var guard: int = 0
	if _duel._state == State.INTERVENING:
		_duel.on_action_chosen(0)
	while _duel._state != State.INTERVENING and not _duel.is_over() and guard < 6000:
		_pass_turn()
		_tick()
		guard += 1


func _pass_turn() -> void:
	if _duel._state == State.CHOOSING:
		_duel._acted.fill(1)
		_duel._offer_or_pass()


# Fa puntare l'attacco che si sta scegliendo su target (0 = domatore, i+1).
func _aim(target: int) -> void:
	_duel._target = target - 1
	_duel._help.aimed = target


# who interviene con la voce choice, e l'attacco finisce.
func _help_with(who: int, choice: int) -> void:
	_choose(who, choice)
	_finish()


func _choose(who: int, choice: int) -> void:
	for k: int in 4:
		if _duel._helper == who:
			break
		_duel.on_fighter_selected(1)
	_check(_duel._helper == who, "%d può intervenire" % who) if _duel._helper != who else null
	_duel.on_action_chosen(choice)


# Fino alla fine dell'attacco, effetti compresi.
func _finish() -> void:
	var guard: int = 0
	while _duel._state in [State.WAITING, State.BOSS_ATTACK] and guard < 3000:
		_tick()
		guard += 1


func _finish_turn() -> void:
	var round: int = _duel._round
	var guard: int = 0
	while not (_duel._state == State.CHOOSING and _duel._round > round) and not _duel.is_over() and guard < 6000:
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0)
		_tick()
		guard += 1


func _life(i: int) -> int:
	return roundi(_duel._life[i])


# --- Dati ---

func _all_moves() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/duel_moves"):
		for file: String in DirAccess.get_files_at("res://data/duel_moves/" + folder):
			for root: String in ["res://data/moves/"]:
				var path: String = root + folder + "/" + file.trim_suffix(".remap")
				if ResourceLoader.exists(path):
					out.append(load(path))
	return out


# Quelle con cui si può intervenire, contando anche gli interventi tenuti da parte.
func _helping_moves() -> Array[TechniqueData]:
	return _all_moves().filter(func(move: TechniqueData) -> bool: return not DuelHelpSamples.with_help(move).duel.attack_only)


# Solo una parte dell'elenco, con --part=1/3 … 3/3: le prove lente si dividono così.
func _part_of(moves: Array[TechniqueData]) -> Array[TechniqueData]:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			var part: PackedStringArray = arg.trim_prefix("--part=").split("/")
			return moves.filter(func(move: TechniqueData) -> bool: return moves.find(move) % part[1].to_int() == part[0].to_int() - 1)
	return moves


func _check_data() -> void:
	var moves: Array[TechniqueData] = _all_moves()
	_same(moves.size(), 209, "mosse con la versione da duello")
	var bad: PackedStringArray = []
	var words: Dictionary = {}
	var attacking: PackedStringArray = []
	for move: TechniqueData in moves:
		var help: DuelIntervention = move.duel.intervention
		# Le mosse riviste che servono solo ad attaccare (passo N7) non ne hanno.
		if move.duel.attack_only:
			attacking.append(move.display_name)
			if help != null:
				bad.append("%s non si usa in difesa ma ha un intervento" % move.display_name)
			continue
		if help == null or help.parts.is_empty() or help.text.is_empty():
			bad.append(move.display_name)
			continue
		# Due mosse di elementi diversi possono avere gli stessi numeri (segno,
		# debolezza e stato cambiano); dello stesso elemento no.
		var key: String = help.text + (move.type.resource_path if move.type != null else "")
		if words.has(key):
			bad.append("%s uguale a %s" % [move.display_name, words[key]])
		words[key] = move.display_name
		# I numeri della frase sono quelli dei pezzi.
		for part: DuelInterventionPart in help.parts:
			var number: String = ""
			match part.kind:
				Kind.CUT, Kind.TAKE:
					# Le riduzioni che si sommano sono scritte già sommate.
					if part.bonus == null and help.parts.filter(func(other: DuelInterventionPart) -> bool: return other.kind == Kind.CUT).size() < 2:
						number = "−%d%%" % roundi(part.amount * 100.0)
				Kind.SHIELD:
					number = "%d%%" % roundi(part.amount * 100.0)
				Kind.DAMAGE:
					number = "%d" % roundi(part.amount) if part.amount > 0.0 else ""
			if not number.is_empty() and not help.text.contains(number):
				bad.append("%s: manca %s in \"%s\"" % [move.display_name, number, help.text])
	_check(bad.is_empty(), "ogni mossa ha il suo intervento, diverso dagli altri, coi numeri scritti giusti, o non si usa in difesa %s" % ", ".join(bad))
	_check(attacking.has("Flare") and attacking.has("Wildfire") and not attacking.has("Blaze Trail") and not attacking.has("Riparo"), "%d non si usano in difesa: del Fuoco resta Blaze Trail, delle comuni Riparo" % attacking.size())
	_check(_duel_config().default_intervention != null, "c'è l'intervento di riserva")
	_new_duel([_fighter(TALPA)])
	_same(_duel.boss.attack_list().map(func(attack: BossAttackData) -> String: return attack.display_name), ["Prova"], "il boss di questa prova ha un attacco solo, quello dei conti")


func _duel_config() -> DuelConfig:
	return load("res://data/config/duel.tres")


# --- Quello che la carta promette è quello che succede ---

func _check_forecasts() -> void:
	var wrong: PackedStringArray = []
	for move: TechniqueData in _helping_moves():
		for case: Array in [[2, 2, 1], [2, 1, 2], [0, 3, 1], [1, 2, 3]]:
			var path: String = move.resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres")
			# Chi interviene è il mostro 0; ha tacche, stati e una creatura in campo.
			_new_duel([_fighter(TALPA, [path], 3), _fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], case[1])
			_to_attack()
			_aim(case[0])
			for i: int in 3:
				_duel._life[i] = 400.0
			_duel._tamer_hp = 70
			_duel._help._lives_at_start[case[0]] = 70.0 if case[0] == 0 else 400.0
			_duel._lines._values[0] = 2 if _duel._lines.line(0) != null else 0
			_duel._states.apply(S.BURN, 2)
			_duel._help.soak[case[0]] = 7.0
			for k: int in case[2] - 1:
				_duel._help.done.append(k + 1)
			var plan: DuelInterventions.Plan = _duel._help.plan_of(0, 1)
			var said: DuelInterventions.Outcome = _duel._help.predict(plan)
			var before: PackedFloat32Array = _duel._all_life()
			var boss: int = _duel._boss_hp
			_duel._helper = 0
			_duel.on_action_chosen(1)
			_finish()
			var after: PackedFloat32Array = _duel._all_life()
			for target: int in 4:
				var change: int = roundi(after[target] - before[target])
				var promised: int = (said.heals.get(target, 0) as int) - (said.losses.get(target, 0) as int)
				if absi(change - promised) > 1:
					wrong.append("%s (bersaglio %d, %d colpi): %d invece di %d su %d" % [move.display_name, case[0], case[1], change, promised, target])
			# Bruciatura e scariche fatte pagare subito (Rend) non sono promesse.
			var extra: int = 0
			for args: Array in _all("boss_state_damage"):
				if args[0] == "bruciatura":
					extra += args[1]
			if absi(boss - _duel._boss_hp - extra - said.boss_damage) > 1:
				wrong.append("%s: al boss %d invece di %d" % [move.display_name, boss - _duel._boss_hp - extra, said.boss_damage])
	for line: String in wrong:
		print("     ", line)
	_same(wrong.size(), 0, "ogni mossa con un intervento, 4 casi: vita e danno sono quelli promessi; sbagliati")


# --- La scelta ---

func _check_choice() -> void:
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(TARTARUGA, ["body/battering_ram"]), _fighter(LEMURE, ["fire/hot_breath"])])
	_to_attack()
	_same(_duel._state, State.INTERVENING, "il boss annuncia e aspetta")
	for k: int in 2000:
		_duel.advance(STEP)
	_same(_duel._state, State.INTERVENING, "aspetta senza limite di tempo")
	var offer: Array = _last("interventions_offered")
	_same(offer[0], 0, "la prima offerta è del primo mostro")
	_same((offer[1] as Array).size(), 2, "voci: incassa e una mossa")
	_duel.on_fighter_selected(1)
	_same(_last("interventions_offered")[0], 1, "si passa al mostro dopo")
	_duel.on_fighter_selected(-1)
	_same(_duel._helper, 0, "e si torna indietro")
	var focus: float = _duel._focus
	_help_with(0, 1)
	_same(_duel._focus, focus + 6.0, "un intervento non costa e ridà 6 Focus")
	_check(not _duel.is_resting(0, 1), "e non mette a riposo la mossa")
	_same(_all("hit_incoming").size(), 0, "nessun anello da parare")
	_to_attack()
	_check(not _duel._help.can(0) and _duel._help.can(1), "chi è intervenuto non può rifarlo in questo turno")
	_same(_last("interveners_changed"), [PackedByteArray([0, 1, 1]), PackedByteArray([1, 0, 0]), 1], "e si sa chi può e chi ha già fatto")
	_help_with(1, 0)
	_check(_duel._help.can(1), "chi incassa non si consuma")
	_finish_turn()
	_to_attack()
	_check(_duel._help.can(0), "il turno dopo può di nuovo")
	# KO e sottoterra non possono; nessuno che può = si parte subito.
	_duel._under[0] = 1
	_duel._fighter_down[1] = 1
	_check(not _duel._help.can(0) and not _duel._help.can(1), "chi è KO o sottoterra non può")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)])
	var guard: int = 0
	while _all("boss_attack_started").is_empty() and guard < 3000:
		_pass_turn()
		_tick()
		guard += 1
	_check(_all("interventions_offered").is_empty() and not _all("boss_attack_started").is_empty(), "se nessuno può intervenire l'attacco parte subito")
	# L'interruttore.
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE)], 2, func(config: DuelConfig, _boss: BossData) -> void: config.interventions = false)
	guard = 0
	while _all("hit_incoming").is_empty() and guard < 3000:
		_pass_turn()
		_tick()
		guard += 1
	_check(_all("interventions_offered").is_empty() and not _all("hit_incoming").is_empty(), "interruttore spento: tornano gli anelli")


# --- I pezzi ---

# Tre mostri: il 0 interviene con move, il bersaglio è target.
func _case(move: String, target: int = 2, hits: int = 2, stage: int = 1, monster: String = TARTARUGA, tweak: Callable = Callable()) -> void:
	_new_duel([_fighter(monster, [move], stage), _fighter(LEMURE, ["fire/flare"]), _fighter(TALPA, ["fire/flare"])], hits, tweak)
	_to_attack()
	_aim(target)


func _check_parts() -> void:
	_case("fire/flare")
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(1), 900, "incassare: due colpi da 50 sul mostro")
	_case("fire/flare")
	_help_with(0, 1)
	_same(_life(1), 950, "Flare: metà danno")
	_same(_duel._states.count(S.BURN), 1, "e uno strato di bruciatura")
	_case("body/battering_ram")
	_help_with(0, 1)
	_same([_life(0), _life(1)], [934, 1000], "Battering Ram: li prende lui, −35%")
	_same(roundi(_duel._help.soak[2]), 200, "e lascia uno scudo del 20%")
	_same(_last("hits_moved"), [1], "la scena sa su chi vanno i colpi")
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(1), roundi(_duel._help.soak[2])], [1000, 100], "lo scudo assorbe l'attacco dopo, e resta quel che avanza")
	_case("body/battering_ram", 1)
	_help_with(0, 1)
	_same([_life(0), roundi(_duel._help.soak[1])], [934, 200], "per sé stesso: −35%, e lo scudo arriva dopo")
	_case("body/battering_ram", 0)
	_help_with(0, 1)
	_same([_life(0), _duel._tamer_hp], [934, 100], "al posto del domatore lo prende con la forza sui mostri")
	_case("earth/rampart")
	_help_with(0, 1)
	_same([_life(1), roundi(_duel._help.soak[2])], [1000, 150], "Rampart: lo scudo del 25% c'è già durante l'attacco")
	_case("water/hot_spring")
	_duel._life[1] = 60.0
	_help_with(0, 1)
	_same([_life(1), _duel.is_fighter_down(1)], [101, false], "Hot Spring: resta con 1, poi recupera il 10%")
	_case("water/hot_spring", 0)
	_help_with(0, 1)
	_same(_duel._tamer_hp, 96, "sul domatore vale −30%, e la cura")
	_case("water/ebb_tide")
	_duel._life[1] = 80.0
	_duel._help._lives_at_start[2] = 80.0
	_help_with(0, 1)
	_same([_life(1), _duel.is_fighter_down(1)], [48, false], "Ebb Tide: chi cade si rialza col 60% di quello che ha perso")
	_case("water/bubble_guard", 2, 3)
	_help_with(0, 1)
	_same(_life(1), 900, "Bubble Guard: il primo di tre colpi è perso")
	_check(_all("hit_resolved")[0] == [0, Defense.LOST, 0], "e si vede che è perso")
	_case("water/bubble_guard", 2, 1)
	_help_with(0, 1)
	_same(_life(1), 980, "da un colpo solo: −60%")
	_case("nature/flytrap", 2, 3)
	_help_with(0, 1)
	_check(_all("hit_resolved")[2][1] == Defense.LOST, "Flytrap: l'ultimo colpo è perso")
	_case("body/tangle")
	_help_with(0, 1)
	_same([_life(0), _life(1)], [974, 970], "Tangle: −70%, e un quarto lo prende chi interviene")
	_case("metal/hedgehog")
	var hp: int = _duel._boss_hp
	_help_with(0, 1)
	_same([_life(0), hp - _duel._boss_hp], [940, 18], "Hedgehog: ne prende 60, 18 tornano al boss")
	_case("fire/powder_keg")
	_duel._life[0] = 5.0
	_help_with(0, 1)
	_same([_life(0), _duel.is_fighter_down(0)], [1, false], "Powder Keg: chi interviene paga, ma non cade")
	_case("corruption/shadow_brood")
	_help_with(0, 1)
	_same([_life(1), _duel._tamer_hp], [984, 92], "Shadow Brood: −85%, e paga il domatore")
	_case("corruption/shadow_brood")
	_duel._tamer_hp = 8
	_duel.on_action_chosen(1)
	_same(_duel._state, State.INTERVENING, "se il domatore non può pagare non si usa")
	_check(not (_duel._help.rows(0)[1] as DuelInterventions.Row).usable, "e la riga è spenta")
	_case("metal/caltrops", 2, 3)
	hp = _duel._boss_hp
	_help_with(0, 1)
	_same(hp - _duel._boss_hp, 15, "Caltrops: 5 a ogni colpo")
	_case("fire/lava_flow", 2, 3)
	_help_with(0, 1)
	_same(_duel._states.count(S.BURN), 3, "Lava Flow: uno strato a ogni colpo")
	_case("nature/honeypot")
	_duel._life.fill(500.0)
	_duel._tamer_hp = 50
	_help_with(0, 1)
	_same([_life(0), _life(1), _life(2), _duel._tamer_hp], [430, 600, 600, 60], "Honeypot: prende lui, e gli altri recuperano il 10%")
	_case("nature/fairy_ring")
	_duel._life.fill(500.0)
	_help_with(0, 1)
	_same(_life(1), 500, "Fairy Ring: il 10% adesso (e 100 persi)")
	_finish_turn()
	_same(_life(2), 500 - 100 * int(_duel._target == 2), "gli altri no")
	_case("corruption/blight")
	_help_with(0, 1)
	_same(_duel._moves._of_kind(DuelMoveEffect.Kind.LINGER).size(), 1, "Blight: il marciume resta")
	_case("body/feather_dart")
	hp = _duel._boss_hp
	_help_with(0, 1)
	_same(hp - _duel._boss_hp, 10, "Feather Dart: 10 adesso")
	_check(_duel._mark != null, "e lascia il segno del suo elemento")
	_finish_turn()
	_same(hp - _duel._boss_hp, 18, "e 8 all'inizio del tuo turno")
	_case("signatures/bear_trap")
	_help_with(0, 1)
	_same(_duel._next_target(true), 0, "Bear Trap: il boss resta all'amo, e punta chi l'ha preso")
	_case("signatures/transfix", 2, 2, 3, MEDUSA)
	_help_with(0, 1)
	_same(_life(1), 970, "Transfix da medusa cresciuta: −70%")
	_case("body/whiplash", 2, 2)
	hp = _duel._boss_hp
	_help_with(0, 1)
	_same(hp - _duel._boss_hp, 12, "Whiplash: 12")
	_case("fire/flare")
	_same(_duel._help.of_move(TechniqueData.new()).text, _duel.config.default_intervention.text, "una mossa senza intervento usa quello di riserva")


# --- Quello che passa da un attacco all'altro ---

func _check_turn_rules() -> void:
	_new_duel([_fighter(LEMURE, ["lightning/overclock"]), _fighter(TALPA, ["earth/upheaval"]), _fighter(TARTARUGA, ["fire/flare"])])
	_to_attack()
	_aim(3)
	_help_with(0, 1)
	_same(_life(2), 920, "Overclock: −20%")
	_to_attack()
	_aim(3)
	_help_with(1, 1)
	_same(_life(2), 910, "poi Upheaval vale una volta e mezza: −90%")
	_same(_duel._help.next_factor, 1.0, "e si consuma")
	_new_duel([_fighter(COLIBRI, ["air/second_wind"]), _fighter(TARTARUGA, ["metal/ironclad"]), _fighter(LEMURE, ["fire/flare"])], 1, func(config: DuelConfig, _boss: BossData) -> void: config.attacks_per_turn = 4)
	_to_attack()
	_aim(3)
	_same(_duel._help.plan_of(0, 1).cut, 0.2, "Second Wind: −20%, anche da primo intervento")
	_help_with(1, 1)
	_to_attack()
	_aim(3)
	_same(_duel._help.plan_of(0, 1).cut, 0.2, "dopo un altro: −20%")
	_help_with(0, 1)
	_to_attack()
	_check(_duel._help.can(1) and not _duel._help.can(0), "Second Wind: chi era già intervenuto può rifarlo, lui no")
	_help_with(1, 1)
	_to_attack()
	_check(not _duel._help.can(1), "una volta sola")
	_new_duel([_fighter(TARTARUGA, ["body/grapple"]), _fighter(LEMURE), _fighter(TALPA, ["fire/flare"])])
	_to_attack()
	_aim(2)
	_help_with(0, 1)
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(0), _life(1)], [868, 1000], "Grapple: prende lui anche l'attacco dopo")
	_new_duel([_fighter(FURETTO, ["fire/wildfire"]), _fighter(LEMURE, ["water/ripple"]), _fighter(TALPA, ["fire/flare"])])
	_to_attack()
	_aim(3)
	_help_with(0, 1)
	_same(_life(2), 924, "Wildfire: −25% su questo attacco")
	_to_attack()
	_aim(3)
	_help_with(1, 1)
	_same(_life(2), 880, "e sul prossimo, sommato a Ripple: −55%")
	_finish_turn()
	_to_attack()
	_aim(3)
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(2), 810, "Ripple vale anche sull'attacco dopo, un turno più tardi: −30%")
	_new_duel([_fighter(MEDUSA, ["water/downpour"]), _fighter(TALPA, ["fire/flare"])], 1)
	_to_attack()
	var hp: int = _duel._boss_hp
	_help_with(0, 1)
	_to_attack()
	_duel.on_action_chosen(0)
	_finish()
	_same(hp - _duel._boss_hp, 16, "Downpour: 8 anche per l'attacco che resta")
	# Un colpo di Squilibrio al massimo per turno.
	_new_duel([_fighter(MEDUSA, ["water/rogue_wave"]), _fighter(COLIBRI, ["body/wing_buffet"]), _fighter(TASSO, ["corruption/grave_burst"])])
	_to_attack()
	_help_with(0, 1)
	_same(_duel._stagger, 1, "Rogue Wave: un colpo di Squilibrio")
	_to_attack()
	_help_with(1, 1)
	_same(_duel._stagger, 1, "il secondo nello stesso turno non conta")
	# Il boss cade per un intervento: niente altri attacchi.
	_new_duel([_fighter(MEDUSA, ["water/rogue_wave"]), _fighter(TALPA, ["fire/flare"])])
	_to_attack()
	_duel._stagger = _duel._stagger_max - 1
	_check(_duel._help.rows(0)[1].outcome.topples, "la carta dice che lo butta a terra")
	_help_with(0, 1)
	_check(_duel._down, "e lo butta a terra")
	var attacks: int = _all("boss_attack_started").size()
	_finish_turn()
	_same(_all("boss_attack_started").size(), attacks, "gli attacchi che restano saltano")
	# Tetto, rallentato, incalzato.
	_case("earth/upheaval")
	_duel._help.next_factor = 2.0
	_help_with(0, 1)
	_same(_life(1), 990, "le riduzioni si fermano a −90%")
	_new_duel([_fighter(TARTARUGA, ["fire/flare"]), _fighter(LEMURE)])
	_duel._states.apply(S.SLOW, 1)
	_duel._dazed = true
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(1), 914, "rallentato e frastornato insieme: −15% una volta sola")
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(1), 814, "solo il primo attacco del turno")
	_case("fire/flare")
	_duel._ring_rush = 0.8
	_duel.on_action_chosen(0)
	_finish()
	_same(_life(1), 886, "Blight in campo: +15%")
	# Dal passo N7 Slipstream non lo fa più: il pezzo si prova con l'intervento di prima.
	_case("air/slipstream_before")
	_help_with(0, 1)
	_finish_turn()
	_select(1)
	var version: DuelMoveData = _duel._version(_duel._setup.fighters[1], 1)
	_same(_duel._choice_cost(_duel._setup.fighters[1], 1), _duel.config.weight_costs[version.weight] - 10.0, "Slipstream: nel tuo turno la mossa del bersaglio costa 10 in meno")
	_case("corruption/bloodlust")
	var normal: float = _duel._help.turn_multiplier(1)
	_help_with(0, 1)
	_same(_duel._help.turn_multiplier(1), normal, "Bloodlust non conta nel turno del boss")
	_finish_turn()
	_same(_duel._help.turn_multiplier(1), 1.4, "poi il bersaglio fa il 40% in più")
	_finish_turn_all()
	_same(_duel._help.turn_multiplier(1), 1.0, "per un turno solo")


func _select(who: int) -> void:
	for k: int in 4:
		if _duel._actor == who:
			return
		_duel.on_fighter_selected(1)


# Un giro intero: tutti passano e si incassa sempre.
func _finish_turn_all() -> void:
	_pass_turn()
	_finish_turn()


# --- Bersagli ---

func _targets(turns: int) -> PackedInt32Array:
	var out: PackedInt32Array = []
	var from: int = _all("boss_target_changed").size()
	for k: int in turns:
		_finish_turn_all()
	for args: Array in _all("boss_target_changed").slice(from):
		out.append(args[0])
	return out


func _check_targets() -> void:
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"]), _fighter(TARTARUGA, ["fire/flare"])], 1)
	_duel._life[2] = 600.0
	_duel._dealt_by[1] = 50.0
	_same(_last("threat_changed"), [1], "nel mirino all'inizio: il primo, con tutti uguali")
	_duel._emit_threat()
	_same(_last("threat_changed"), [2], "poi chi gli ha fatto più danno")
	_same(_targets(4), PackedInt32Array([1, 2, 1, -1, 1, 2, 1, -1]), "il primo attacco su chi ha fatto più danno, gli altri su chi sta peggio, uno ogni quattro sul domatore")
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"]), _fighter(TARTARUGA, ["fire/flare"])], 1)
	_duel._life[2] = 300.0
	_same(_targets(1), PackedInt32Array([2, 2]), "se nessuno l'ha colpito, chi sta peggio: anche due volte")
	_duel._life[2] = 10.0
	var before: int = _all("boss_attack_started").size()
	_finish_turn_all()
	_check(_duel.is_fighter_down(2), "e se può lo finisce")
	_finish_turn_all()
	_same(_all("boss_attack_started").size() - before, 3, "con un mostro a terra fa un attacco in meno")
	_duel._fighter_down[1] = 1
	before = _all("boss_attack_started").size()
	_finish_turn_all()
	_same(_all("boss_attack_started").size() - before, 1, "con due a terra ne fa comunque uno")
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], 1)
	_duel._moves.hook(1)
	_same(_targets(1), PackedInt32Array([1, 1]), "chi lo tiene all'amo viene prima")
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], 1)
	_duel._under.fill(1)
	_same(_duel._next_target(true), -1, "nessun mostro da colpire: il domatore")
	# "Nel mirino" è quello che succede davvero.
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"]), _fighter(TARTARUGA, ["fire/flare"])], 1)
	var right: bool = true
	for k: int in 8:
		_duel._dealt_by[k % 3] += 100.0 * k
		_duel._emit_threat()
		var said: int = _last("threat_changed")[0]
		var from: int = _all("boss_target_changed").size()
		_finish_turn_all()
		right = right and (_all("boss_target_changed")[from][0] as int) + 1 == said
	_check(right, "\"nel mirino\" è sempre chi riceve il primo attacco")


# --- L'attacco speciale ---

# Più mostri entrano, più forte il boss colpisce i mostri; il domatore no. Vale
# la squadra entrata, anche se poi qualcuno cade.
func _check_squad_size() -> void:
	var game: DuelConfig = load("res://data/config/duel.tres")
	var before: int = 0
	for count: int in [2, 3, 4]:
		var fighters: Array = []
		for monster: String in [TALPA, LEMURE, MEDUSA, "tartaruga_cyborg"].slice(0, count):
			fighters.append(_fighter(monster))
		_new_duel(fighters, 1, func(config: DuelConfig, _boss: BossData) -> void: config.monster_hit_by_squad = game.monster_hit_by_squad)
		_to_attack()
		var hit: int = _duel.hit_size(1, 1.0)
		_same(hit, roundi(10.0 * game.monster_hit_by_squad[count - 1]), "%d mostri: un colpo da 10 su un mostro" % count)
		_same(_duel.hit_size(0, 1.0), 10, "%d mostri: lo stesso colpo sul domatore" % count)
		_check(hit > before, "%d mostri: più forte che con uno in meno" % count)
		before = hit
		_duel._fighter_down[count - 1] = 1
		_same(_duel.hit_size(1, 1.0), hit, "%d mostri, uno a terra: la forza resta" % count)


func _low_boss() -> void:
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["body/battering_ram"]), _fighter(TARTARUGA, ["water/bubble_guard"])], 1)
	_duel._boss_hp = 40000


func _to_special() -> void:
	var guard: int = 0
	while not _duel.is_special() and guard < 20:
		_to_attack()
		guard += 1


func _check_special() -> void:
	_low_boss()
	_finish_turn_all()
	_check(_last("special_warned")[1] == true and _duel._round == 2, "sotto metà vita: si carica, e si sa un turno prima")
	_same(_last("threat_changed"), [0], "nel mirino c'è il domatore")
	_to_attack()
	_check(_duel.is_special() and _duel._target == -1, "è il primo attacco del turno, sul domatore")
	_same(_last("special_warned")[1], false, "l'avviso finisce")
	_same(_duel._help.rows(1)[1].outcome.losses, {0: 33} as Dictionary[int, int], "Battering Ram non lo prende al suo posto, vale solo −35%")
	_check(_duel._help.rows(2)[1].outcome.losses[0] == 25, "nessun intervento toglie più della metà")
	_duel.on_action_chosen(0)
	_finish()
	_same(_duel._tamer_hp, 50, "metà della vita massima")
	_finish_turn()
	_same(_all("boss_attack_started").size(), 6, "prende il posto di uno degli attacchi (3 + 3)")
	_same(_duel._round, 3, "giro 3")
	_finish_turn_all()
	_check(not _duel._special_warned, "non torna subito")
	_finish_turn_all()
	_check(_duel._round == 5 and _duel._special_warned, "torna 3 turni dopo")
	# Premere Spazio non fa più niente (Davide, 2026-12-29).
	_low_boss()
	_finish_turn_all()
	_to_attack()
	_duel.on_action_chosen(0)
	for k: int in 6000:
		if _duel._state not in [State.WAITING, State.BOSS_ATTACK]:
			break
		_duel.on_parry_pressed()
		_duel.on_dodge_pressed()
		_tick()
	_same(_duel._tamer_hp, 50, "premere un tasto mentre arriva non cambia niente")
	# Gli occhi spezzati nella brughiera (DuelSetup.special_ease): è più debole.
	_low_boss()
	_duel._setup.special_ease = 1.35
	_finish_turn_all()
	_to_attack()
	_same(_duel._help.rows(1)[0].outcome.losses, {0: 37} as Dictionary[int, int], "occhi spezzati: la carta dice 37 invece di 50")
	_duel.on_action_chosen(0)
	_finish()
	_same(_duel._tamer_hp, 63, "occhi spezzati: e così è")
	_duel._setup.special_ease = 1.0
	# L'ultima salvezza vale anche contro di lui, una volta sola.
	_low_boss()
	_finish_turn_all()
	_to_attack()
	_duel._tamer_hp = 50
	_check(_duel._help.predict(DuelInterventions.Plan.new()).stands, "con metà vita: la carta dice ultima salvezza")
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel._tamer_hp == 1 and not _duel.is_over() and _all("tamer_stood").size() == 1, "con metà vita: resta con 1")
	_low_boss()
	_finish_turn_all()
	_to_attack()
	_duel._tamer_hp = 50
	_duel._stand_used = true
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel.is_over(), "ultima salvezza già usata: sconfitta")
	# Potenziato non passa la metà.
	_low_boss()
	_finish_turn_all()
	_duel._states.apply(S.CORRUPTED, 3)
	_duel._moves.tamer_price = 0.5
	_duel._moves.tamer_price_until = 99
	_to_attack()
	_duel.on_action_chosen(0)
	_finish()
	_same(_duel._tamer_hp, 50, "neanche potenziato toglie più di metà")
	# A terra lo perde.
	_low_boss()
	_finish_turn_all()
	_duel._stagger = _duel._stagger_max - 1
	_duel._add_stagger()
	_check(_last("special_warned")[1] == false, "va a terra: lo perde")
	_finish_turn_all()
	_finish_turn_all()
	_check(not _duel._special_warned, "e il conto riparte da lì")
	_finish_turn_all()
	_check(_duel._special_warned and _duel._round == 5, "tre turni dopo")
	# Stordito, confuso e trappole non lo fermano.
	_low_boss()
	_finish_turn_all()
	_duel.config.attacks_low_hp = 1
	_duel._states.apply(DuelStates.STUNNED)
	_duel._states.apply(S.CONFUSED)
	_to_attack()
	_check(_duel.is_special() and not _duel.hits_itself(0), "stordito e confuso non lo fermano")
	_new_duel([_fighter(TALPA, ["signatures/bear_trap"]), _fighter(LEMURE, ["fire/flare"])], 1)
	_duel._boss_hp = 40000
	_finish_turn_all()
	_duel._launch(1, -1)
	_to_attack()
	_check(_duel.is_special(), "una trappola non lo ferma")


# --- L'ultima salvezza ---

func _deadly(hits: int = 3) -> void:
	_new_duel([_fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])], hits)
	_to_attack()
	_aim(0)
	_duel._tamer_hp = 15


func _check_last_stand() -> void:
	_deadly()
	var end: DuelInterventions.Outcome = _duel._help.predict(DuelInterventions.Plan.new())
	_check(end.stands and not end.falls.has(0) and end.losses == ({0: 14} as Dictionary[int, int]), "la carta dice ultima salvezza: −14, resta con 1 %s" % end.losses)
	_duel.on_action_chosen(0)
	_finish()
	_same(_duel._tamer_hp, 1, "resta in piedi con 1, senza premere niente")
	_same(_all("hit_resolved")[-1][1], Defense.LOST, "il resto dell'attacco non gli fa niente")
	_same(_all("tamer_stood").size(), 1, "l'ultima salvezza è annunciata")
	_to_attack()
	_aim(0)
	_check(_duel._help.predict(DuelInterventions.Plan.new()).falls.has(0), "la seconda volta la carta dice che cadrebbe")
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel.is_over() and _duel._tamer_hp == 0 and _all("tamer_stood").size() == 1, "una volta per duello")
	_deadly()
	_duel.config.last_stand = false
	_check(_duel._help.predict(DuelInterventions.Plan.new()).falls.has(0), "spenta: la carta dice che cadrebbe")
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel.is_over(), "spenta: sconfitta")
	_deadly(1)
	_duel.on_action_chosen(0)
	_finish()
	_check(_duel._tamer_hp == 5 and _all("tamer_stood").is_empty(), "un colpo che non uccide non la consuma")
	# La medusa viene prima.
	_new_duel([_fighter(MEDUSA, ["fire/flare"], 3), _fighter(LEMURE, ["fire/flare"])], 3)
	_to_attack()
	_aim(0)
	_duel._tamer_hp = 5
	_check(_duel._help.predict(DuelInterventions.Plan.new()).rescuer == 0, "la carta dice che la medusa lo salva")
	_duel.on_action_chosen(0)
	_finish()
	_check(_all("fighter_saved") == [[0, true]] and _all("tamer_stood").is_empty() and _duel.can_stand(), "la medusa salva prima, e l'ultima salvezza resta")


# --- Le cinque mosse che parlavano di parate ---

func _check_five_moves() -> void:
	_case("water/sea_spray", 2, 1)
	var gift: DuelMoveEffect = DuelMoveEffect.new()
	gift.kind = DuelMoveEffect.Kind.PARRY_FOCUS
	gift.turns = 2
	gift.amount = 4.0
	_duel._moves._apply(gift, 0, 1, -1)
	var focus: float = _duel._focus
	_help_with(1, 1)
	_same(_duel._focus, focus + 10.0, "4 Focus in più a ogni intervento (nessuna mossa lo usa più, dal passo N7)")
	_case("lightning/static_pulse", 2, 1)
	_duel._moves._apply((load("res://data/duel_moves/lightning/static_pulse.tres") as DuelMoveData).effects[0], 0, 1, -1)
	_help_with(1, 1)
	_check(_all("boss_state_damage").has(["Static Pulse", 12]), "Static Pulse: una scossa da 12 a intervento")
	_new_duel([_fighter(TARTARUGA, ["metal/bayonet_charge"]), _fighter(LEMURE, ["fire/flare"])], 1)
	_to_attack()
	_help_with(0, 1)
	_to_attack()
	_help_with(1, 1)
	_finish_turn()
	_select(0)
	var hp: int = _duel._boss_hp
	_duel.on_action_chosen(1)
	_same(hp - _duel._boss_hp, 44, "Bayonet Charge dopo due interventi: 24 + 20")
	_new_duel([_fighter(LUMACA, ["nature/honeypot"]), _fighter(LEMURE, ["fire/flare"])], 1)
	_duel.on_action_chosen(1)
	_same(_duel._next_target(true), 0, "Honeypot lanciata: il boss punterà lei")
	_to_attack()
	_duel._life.fill(500.0)
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(0), _life(1)], [575, 600], "metà danno, e se resta in piedi cura tutti")
	_new_duel([_fighter(FURETTO, ["signatures/riposte"]), _fighter(LEMURE, ["fire/flare"]), _fighter(TALPA)], 2)
	_duel.on_action_chosen(1)
	_to_attack()
	_aim(3)
	_duel.on_action_chosen(0)
	_finish()
	_same(_all("boss_state_damage").filter(func(args: Array) -> bool: return args[0] == "Riposte").size(), 1, "Riposte: risponde al primo colpito, chiunque sia, una volta")


# --- Le mosse comuni (docs/PIANO_NUOVO_SISTEMA.md, passo N6) ---

func _check_common() -> void:
	# Le mosse che servono solo ad attaccare: la voce resta, spenta, col perché.
	_new_duel([_fighter(FURETTO, []), _fighter(TALPA, []), _fighter(LEMURE, ["fire/blaze_trail"])])
	for case: Array in [[0, ["fire/flare", "common/assalto"]], [1, ["fire/flare", "fire/blaze_trail"]]]:
		var real: Array[TechniqueData] = []
		for path: String in case[1]:
			real.append(load("res://data/moves/%s.tres" % path))
		_duel._setup.fighters[case[0]].moves = real
	_check(not _duel._help.is_able(0) and _duel._help.is_able(1), "chi ha solo mosse d'attacco non può intervenire, chi ne ha una da difesa sì")
	_to_attack()
	_same(_duel._helper, 1, "chi non può non viene chiamato")
	var offered: Array[DuelInterventions.Row] = _duel._help.rows(1)
	_same([offered.size(), offered[1].usable, offered[1].reason, offered[2].usable], [3, false, "non in difesa", true], "la voce c'è lo stesso, spenta, col perché")
	_duel.on_action_chosen(1)
	_same(_duel._state, State.INTERVENING, "sceglierla non fa niente")
	_case("common/riparo")
	_help_with(0, 1)
	_same([_life(1), roundi(_duel._help.soak[2])], [1000, 150], "Riparo in difesa: lo scudo del 25% c'è già durante l'attacco")
	# Backlash: quello che lo scudo ferma torna al boss a fine attacco.
	_case("body/backlash")
	var boss: int = _duel._boss_hp
	_duel._helper = 0
	var promised: DuelInterventions.Outcome = _duel._help.rows(0)[1].outcome
	_help_with(0, 1)
	_same([_life(1), roundi(_duel._help.soak[2])], [1000, 100], "Backlash in difesa: lo scudo del 20% prende tutto l'attacco (100)")
	_same([boss - _duel._boss_hp, promised.boss_damage], [17, 17], "usato a metà, torna metà del colpo, e la carta lo dice")
	_case("body/backlash", 0)
	boss = _duel._boss_hp
	_help_with(0, 1)
	_same(boss - _duel._boss_hp, 34 if _duel._tamer_hp < 100 or _duel._help.soak[0] <= 0.0 else roundi(34.0 * (20.0 - _duel._help.soak[0]) / 20.0), "e sul domatore lo stesso")
	# Lanciato nel proprio turno: dura fino alla fine del turno del boss.
	_new_duel([_fighter(TARTARUGA, ["common/riparo"]), _fighter(TALPA, ["common/riparo"]), _fighter(LEMURE, ["fire/flare"])])
	_duel.on_action_chosen(1)
	_duel.on_support_target_chosen(2)
	_same(roundi(_duel._help.soak[2]), 250, "Riparo nel proprio turno: lo scudo sul compagno")
	_check(not _duel._moves.target_usable(_duel._setup.fighters[0].moves[0].duel, 2) and _duel._moves.target_usable(_duel._setup.fighters[0].moves[0].duel, 0), "un altro uguale su di lui sarebbe sprecato, sul domatore no")
	_to_attack()
	_aim(2)
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(1), roundi(_duel._help.soak[2])], [1000, 150], "assorbe i colpi del boss")
	_finish_turn()
	_same(roundi(_duel._help.soak[2]), 0, "a fine turno del boss quello che resta sparisce")
	# La Buca vale anche per la previsione di chi interviene.
	_new_duel([_fighter(TARTARUGA, ["common/buca"]), _fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
	_duel.on_action_chosen(1)
	_to_attack()
	_aim(2)
	var said: DuelInterventions.Outcome = _duel._help.predict(DuelInterventions.Plan.new())
	_duel.on_action_chosen(0)
	_finish()
	_same([_life(1), said.losses.get(2, 0)], [940, 60], "l'attacco che cade nella Buca fa il 40% in meno, e la carta lo dice")
	# Chi interviene non spende l'incoraggiamento, e non lo usa.
	_new_duel([_fighter(TARTARUGA, ["common/incoraggia"]), _fighter(TALPA, ["fire/flare"]), _fighter(LEMURE, ["fire/flare"])])
	_duel.on_action_chosen(1)
	_duel.on_support_target_chosen(2)
	_finish_turn()
	_same(_duel._moves.cheers[1], 0.4, "Incoraggia aspetta il turno della squadra")

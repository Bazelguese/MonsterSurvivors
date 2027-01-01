extends "res://scripts/ui/duel_acts_test.gd"
## Prova del colpo dell'attacco base nel duello e di come lo cambiano i frutti
## (docs/superpowers/plans/2026-12-28-frutti-duello-il-colpo-che-cambia-aspetto.md).
## -- --only=colpo|frutti|resta --quit-at-end   (--headless --fixed-fps 60; resta anche con --part=1/4 ... 4/4)
## -- --only=tutte --part=1/8 ... 8/8: ogni coppia di frutti e venti terne su tutti e otto i mostri
## Con xvfb-run: --shots=<cartella> --takes=furetto_mascherato:doppianana+pomodorosso*,lemure  (* = maturo)
## Con --film --part=k/n e --write-movie: il giro da filmare (le righe TAGLIO dicono i fotogrammi buoni, DIDASCALIA cosa scriverci sotto).
## Con --early prima dell'impatto (il colpo che arriva per la sua strada). Con --left: quello che resta sul campo (generale, da vicino, il boss che attacca, il giro dopo).

static var LOOKS: PackedStringArray = RosterLines.eaters()
const LEAD_SLACK: float = 0.04
## Quanto possono stare lontani gli acini dalla schiena del boss, in parti della sua altezza.
const STUCK_FAR: float = 0.5

## Chi è in campo, dal primo posto; e cosa ha mangiato ("doppianana", maturo con "*").
var _crew: PackedStringArray = ["furetto_mascherato"]
var _eaten: Array[PackedStringArray] = []
var _bright: bool = false
## Di quanto erano alzati i colpi disegnati.
var _rises: Array[float] = []


func _ready() -> void:
	var played: DuelConfig = load("res://data/config/duel.tres")
	played.interventions = false
	played.orders = false
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--shots="):
			if OS.get_cmdline_user_args().has("--left"):
				await _shoot_left(option.trim_prefix("--shots="))
			else:
				await _shoot(option.trim_prefix("--shots="))
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--film"):
		played.interventions = true
		await _film_tour()
		get_tree().quit()
		return
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	if _part("colpo"):
		await _check_hit()
	if _part("frutti"):
		await _check_fruits()
		await _check_pairs()
	if _part("resta"):
		await _check_left()
	if _only == "tutte":
		await _check_all()
	OS.remove_logger(errors)
	_check("nessun errore di script", errors.count == 0, errors.told())
	print("Il colpo dell'attacco base: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_stage) and _stage.boss_figure() != null:
		var flash: Variant = _stage.boss_figure().painted(&"flash")
		_bright = _bright or (flash != null and flash as float > 0.1)


func _squad(count: int, move: TechniqueData) -> DuelSetup:
	var setup: DuelSetup = super(count, move)
	for i: int in count:
		var fighter: DuelFighter = setup.fighters[i]
		fighter.monster = load("res://data/monsters/%s.tres" % _crew[i % _crew.size()])
		# Elenchi nuovi: quelli copiati sono ancora di SQUAD.
		fighter.fruits = [] as Array[FruitData]
		fighter.ripe = [] as Array[FruitData]
		for what: String in _eaten[i] if i < _eaten.size() else PackedStringArray():
			var fruit: FruitData = load("res://data/fruits/%s.tres" % what.trim_suffix("*"))
			fighter.fruits.append(fruit)
			if what.ends_with("*"):
				fighter.ripe.append(fruit)
	return setup


# Un attacco base del primo mostro; risponde quanto è durato.
func _attack() -> float:
	_events.clear()
	_rises.clear()
	if not _stage.hits_raised.is_connected(_note_rise):
		_stage.hits_raised.connect(_note_rise)
	_bright = false
	var from: float = _clock
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	return from


func _note_rise(height: float) -> void:
	if height != 0.0:
		_rises.append(height)


func _drawn(sheet: VfxSheet) -> Array[Array]:
	return _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet)


func _when(what: String) -> float:
	for event: Array in _events:
		if event[0] == what:
			return event[1]
	return INF


# --- Il colpo, senza frutti ---

func _check_hit() -> void:
	var sheets: Array[VfxSheet] = []
	for who: String in LOOKS:
		_crew = [who]
		var shot: BaseShotData = (load("res://data/monsters/%s.tres" % who) as MonsterData).base_shot
		_check("%s: ha il suo colpo e il suo raggio" % who, shot.duel_sheet != null and shot.duel_beam != null, "nessun disegno")
		if shot.duel_sheet == null:
			continue
		_check("%s: il colpo è solo suo" % who, not sheets.has(shot.duel_sheet))
		sheets.append(shot.duel_sheet)
		await _open(1, null)
		var stars: Array = []
		_stage.hits_shown.connect(func(...args: Array) -> void: stars.append(args))
		var from: float = await _attack()
		var drawn: Array[Array] = _drawn(shot.duel_sheet)
		_check("%s: il colpo parte una volta sola" % who, drawn.size() == 1, str(drawn.size()))
		if drawn.is_empty():
			continue
		var lead: float = DuelStage.DEFAULT_CONFIG.lead_of_sheet(shot.duel_sheet)
		_check("%s: batte all'impatto" % who, lead > 0.0 and absf(_when("action_resolved") - drawn[0][1] - lead) <= LEAD_SLACK, "%.2f prima, atteso %.2f" % [_when("action_resolved") - drawn[0][1], lead])
		_check("%s: ha il suo colore" % who, drawn[0][2][4] == _duel._setup.fighters[0].monster.primary_type.color)
		await _wait_for("turn_changed")
		_check("%s: niente stellina sopra, né boss bianco" % who, stars.is_empty() and not _bright, "%d stelle, bianco %s" % [stars.size(), _bright])
		_check("%s: la scena sta in %.1f s" % [who, BASE_MAX], _clock - from <= BASE_MAX + FRAME, "%.2f" % (_clock - from))
	# Spento, tutto è come prima.
	_crew = ["furetto_mascherato"]
	DuelStage.DEFAULT_CONFIG.set(&"base_hits", false)
	await _open(1, null)
	await _attack()
	await _pause(0.1)
	_check("spento: niente disegno e il lampo di prima", _count("area_shown") == 0 and _bright)
	DuelStage.DEFAULT_CONFIG.set(&"base_hits", true)


# --- I frutti lo cambiano ---

# Un attacco base di chi ha mangiato questi frutti; i disegni che si sono visti (nell'ordine) e il boss.
func _strike(who: String, eaten: String, wounded: bool = false) -> Array[Array]:
	_crew = [who]
	_eaten = [eaten.split("+", false)]
	await _open(1, null)
	if wounded:
		var life: PackedFloat32Array = _duel._life.duplicate()
		life[0] *= 0.5
		_duel._life = life
	var from: float = await _attack()
	await _wait_for("turn_changed")
	_check("%s con %s: la scena sta in %.1f s" % [who, eaten, BASE_MAX], _clock - from <= BASE_MAX + FRAME, "%.2f" % (_clock - from))
	var shot: BaseShotData = _duel._setup.fighters[0].monster.base_shot
	return _drawn(shot.duel_sheet) + _drawn(shot.duel_beam)


func _spots(drawn: Array[Array]) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for event: Array in drawn:
		spots.append(event[2][1])
	return spots


func _check_fruits() -> void:
	var config: DuelStageConfig = DuelStage.DEFAULT_CONFIG
	var who: String = "furetto_mascherato"
	var fire: Color = (load("res://data/types/fire.tres") as TypeData).color
	var plain: Array[Array] = await _strike(who, "")
	_check("senza frutti: un colpo", plain.size() == 1)
	var size: float = plain[0][2][3]
	for case: Array in [["doppianana", 2], ["doppianana*", 4]]:
		var drawn: Array[Array] = await _strike(who, case[0])
		_check("%s: %d colpi" % case, drawn.size() == case[1], str(drawn.size()))
		var spots: Array[Vector2] = _spots(drawn)
		var across: Array = spots.map(func(at: Vector2) -> float: return Vector3(at.x, 0.0, at.y).dot(_stage.get("_basis").x))
		across.sort()
		for k: int in range(1, across.size()):
			_check("%s: affiancati a un passo" % case[0], absf(across[k] - across[k - 1] - config.fruit_copy_step * _stage.boss_figure().side) < 0.05, str(across))
	var big: Array[Array] = await _strike(who, "cocomerone")
	var sunk: float = _rises[0] if _rises.size() == 1 else 0.0
	var chest: float = config.fruit_chest * _stage.boss_figure().side
	_check("Cocomerone: cresce attorno al petto, non dai piedi", absf(sunk + (big[0][2][3] / size - 1.0) * chest) < 0.05, str(sunk))
	var ripe: Array[Array] = await _strike(who, "cocomerone*")
	var hurt: Array[Array] = await _strike(who, "cocomerone", true)
	_check("Cocomerone: enorme, maturo ancora di più, normale da ferito", big[0][2][3] > size * 1.35 and ripe[0][2][3] > big[0][2][3] * 1.1 and ripe[0][2][3] <= size * config.fruit_size_max + 0.01 and is_equal_approx(hurt[0][2][3], size), "%s" % [[size, big[0][2][3], ripe[0][2][3], hurt[0][2][3]]])
	var red: Array[Array] = await _strike("medusa_ciclope", "pomodorosso")
	_check("Pomodorosso: la medusa colpisce col fuoco", red.size() == 1 and red[0][2][4] == fire)
	var ray: Array[Array] = await _strike(who, "susinferno")
	_check("Susinferno: è il raggio", ray.size() == 1 and ray[0][2][6] == _duel._setup.fighters[0].monster.base_shot.duel_beam)
	await _strike(who, "susinferno+doppianana")
	_check("due raggi: uno sopra l'altro", _rises.size() == 2 and _rises[0] * _rises[1] < 0.0, str(_rises))
	await _strike("talpa_geode", "cocomerone+doppianana")
	_check("gli spuntoni partono sempre da terra", _rises.is_empty(), str(_rises))
	var all: Array[Array] = await _strike("medusa_ciclope", "doppianana+cocomerone+pomodorosso")
	_check("tre frutti: due colpi enormi e di fuoco", all.size() == 2 and all.all(func(event: Array) -> bool: return event[2][3] > size * 1.35 and event[2][4] == fire), str(all.size()))
	await _check_shapes()
	# Quello oltre i posti dorme.
	var over: Array[Array] = await _strike(who, "pomodorosso+uvalanga+fichiodi+doppianana")
	_check("un frutto oltre i posti non conta", over.size() == 1)
	await _check_borrowed()
	# L'attacco regalato ha i frutti, il contrattacco no.
	_eaten = [PackedStringArray(["doppianana"])]
	await _open(1, null)
	var sheet: VfxSheet = _duel._setup.fighters[0].monster.base_shot.duel_sheet
	_duel._confirm(0, _duel._base_attack.bind(true))
	await _wait_for("action_resolved")
	await _pause(0.3)
	_check("attacco base regalato: due colpi", _drawn(sheet).size() == 2)
	_events.clear()
	_duel.counter_incoming.emit(0, _duel._setup.fighters[0].monster.primary_type)
	_duel.counter_resolved.emit(0, _duel._setup.fighters[0].monster.primary_type, 5, 0)
	await _pause(0.3)
	_check("contrattacco: resta com'è", _drawn(sheet).is_empty())


# Cade dal cielo, ha la forma di un compagno, ha l'aspetto di un frutto a caso (passo F3c).
func _check_borrowed() -> void:
	var who: String = "furetto_mascherato"
	_crew = [who]
	_eaten = [PackedStringArray(["melontano"])]
	await _open(1, null)
	_events.clear()
	_duel.on_action_chosen(0)
	await _until(func() -> bool: return _view().flying() > 0 or _count("action_resolved") > 0)
	var began: float = _clock
	_check("Melontano: il colpo cade dall'alto", _view().flying() == 1 and _view().get("_flights")[0].from.y > _view().chest().y + 4.0)
	await _wait_for("action_resolved")
	_check("e arriva col numero", absf(_clock - began - DuelStage.DEFAULT_CONFIG.fruit_road_seconds) <= LEAD_SLACK, "%.2f" % (_clock - began))
	for mate: String in LOOKS:
		if mate == who:
			continue
		_crew = [who, mate]
		_eaten = [PackedStringArray(["camamelonte"])]
		await _open(2, null)
		_duel._fruits.acted(1)
		await _attack()
		await _pause(0.3)
		var shot: BaseShotData = _duel._setup.fighters[1].monster.base_shot
		var hits: Array[Array] = _drawn(shot.duel_sheet)
		_check("Camamelonte dopo %s: la sua forma e il suo colore" % mate, hits.size() == 1 and hits[0][2][4] == _duel._setup.fighters[1].monster.primary_type.color, str(hits.size()))
		_check("e batte all'impatto", hits.size() == 1 and absf(_when("action_resolved") - hits[0][1] - DuelStage.DEFAULT_CONFIG.lead_of_sheet(shot.duel_sheet)) <= LEAD_SLACK)
	_crew = [who]
	_eaten = [PackedStringArray(["macedonia"])]
	await _open(1, null)
	while not _duel._fruits.drawn(0).has(load("res://data/fruits/ventananas.tres")):
		_duel._fruits.turn_began()
	await _attack()
	await _pause(0.3)
	_check("Macedonia: se esce Ventananas sono tre", _drawn(_duel._setup.fighters[0].monster.base_shot.duel_sheet).size() == 3)


# Quanti e dove: il ventaglio, uno per lato, le coppie legate, i colpetti (passo F3a).
func _check_shapes() -> void:
	var config: DuelStageConfig = DuelStage.DEFAULT_CONFIG
	var who: String = "furetto_mascherato"
	var plain: float = (await _strike(who, ""))[0][2][3]
	for case: Array in [["ventananas", 3], ["ventananas*", 5], ["kumquattro", 4], ["kumquattro*", 8], ["ciliegemelle", 2], ["ciliegemelle+doppianana", 4]]:
		var drawn: Array[Array] = await _strike(who, case[0])
		_check("%s: %d colpi" % case, drawn.size() == case[1], str(drawn.size()))
		var seen: Dictionary[Vector2i, bool] = {}
		for k: int in drawn.size():
			seen[Vector2i((drawn[k][2][1] as Vector2) * 20.0) + Vector2i(0, roundi((_rises[k] if k < _rises.size() else 0.0) * 2000.0))] = true
		_check("%s: ognuno al suo posto" % case[0], seen.size() == case[1], str(seen.keys()))
	await _strike(who, "ciliegemelle")
	_check("Ciliegemelle: fra i due c'è il picciolo", _view().bands_seen == 1, str(_view().bands_seen))
	var many: Array[Array] = await _strike(who, "dattilografo")
	_check("Dattilografo: cinque, piccoli", many.size() == 5 and many[0][2][3] < plain * 0.85, "%d %s" % [many.size(), many[0][2][3] / plain])
	_check("Dattilografo: uno dopo l'altro", many[4][1] - many[0][1] > config.fruit_copy_delay * 3.0 and many[4][1] - many[0][1] < 0.6, str(many[4][1] - many[0][1]))
	var most: Array[Array] = await _strike(who, "kumquattro*+ventananas*+dattilografo*")
	_check("tutti insieme: tanti ma non troppi", most.size() == config.fruit_copies_most, str(most.size()))
	var counts: Dictionary[int, bool] = {}
	for n: int in 12:
		counts[(await _strike(who, "mirtilotto")).size()] = true
	_check("Mirtilotto: ogni volta quanti gli pare", counts.size() >= 3 and counts.keys().max() <= 5, str(counts.keys()))
	# Le strade: il colpo arriva dalla sua parte, insieme al disegno.
	for road: String in ["pesca_grossa", "trottoliva", "carambolata", "ananascosto"]:
		_crew = [who]
		_eaten = [PackedStringArray([road])]
		await _open(1, null)
		_events.clear()
		_duel.on_action_chosen(0)
		await _until(func() -> bool: return _view().flying() > 0 or _count("action_resolved") > 0)
		var flight: DuelFruitView.Flight = _view().get("_flights")[0] if _view().flying() > 0 else null
		var began: float = _clock
		var right: Vector3 = _stage.get("_basis").x
		var from: Vector3 = _view()._along(flight, 0.0) - _view().chest() if flight != null else Vector3.ZERO
		var line: Vector3 = _stage.numbers().line()
		var good: bool = {"pesca_grossa": absf(from.dot(right)) > 3.0, "trottoliva": from.length() > 2.0, "carambolata": from.length() > 2.0, "ananascosto": from.dot(line) > 1.0}[road]
		_check("%s: il colpo arriva dalla sua parte" % road, good, str(from))
		await _wait_for("action_resolved")
		_check("%s: e arriva col numero" % road, flight != null and absf(_clock - began - config.fruit_road_seconds) <= LEAD_SLACK, "%.2f" % (_clock - began))
		await _pause(0.3)
		_check("%s: poi non vola più niente" % road, _view().flying() == 0)


# Ogni frutto, maturo, su un colpo che vola e uno che esce da terra. Le coppie sono in --only=tutte.
func _check_pairs() -> void:
	for who: String in ["furetto_mascherato", "talpa_geode"]:
		for fruit: FruitData in (load("res://data/config/fruits.tres") as FruitConfig).fruits:
			var name: String = fruit.resource_path.get_file().get_basename()
			_check("%s con %s: si vede" % [who, name], not (await _strike(who, name + "*")).is_empty())


# --- Quello che resta sul campo ---

const Duel = FruitData.Duel


func _view() -> DuelFruitView:
	return _stage.get("_fruit_view") as DuelFruitView


# La partita coi frutti: il primo di count mostri ha mangiato questi.
func _open_with(eaten: String, count: int = 3, who: String = "furetto_mascherato") -> void:
	_crew = [who, "talpa_geode", "lemure", "tasso_occhi"]
	_eaten = [eaten.split("+", false)]
	await _open(count, null)
	for signal_name: String in ["fruits_left_changed", "fruit_incoming", "fruit_struck"]:
		_duel.connect(signal_name, func(...args: Array) -> void: _events.append([signal_name, _clock, args]))
	_events.clear()


# Agisce chi è di turno; aspetta che si possa scegliere di nuovo (o che passi al boss).
func _one_more() -> void:
	var turns: int = _count("action_resolved")
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved", turns + 1)
	await _until(func() -> bool: return _duel._state == DuelSystem._State.CHOOSING or _stage.get("_boss_turn"))


func _until(what: Callable, limit: float = 25.0) -> void:
	var from: float = _clock
	while not what.call():
		if _clock - from > limit:
			_check("succede in %.0f s" % limit, false, str(_events.slice(-4).map(func(one: Array) -> String: return one[0])))
			return
		await get_tree().process_frame


# Chi deve ancora agire attacca, poi il boss fa il suo turno fino al nostro dopo.
func _round_over() -> void:
	var before: int = _duel._round
	while _duel._round == before:
		if _duel._state == DuelSystem._State.CHOOSING and not _stage.get("_boss_turn"):
			_duel.on_action_chosen(0)
		await get_tree().process_frame
	await _until(func() -> bool: return _duel._state == DuelSystem._State.CHOOSING)


# Sullo schermo quel punto copre gli occhi del boss?
func _on_eyes(at: Vector3) -> bool:
	var boss: DuelBoss = _stage.boss_figure()
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.unproject_position(at).distance_to(camera.unproject_position(boss.eyes_point())) < camera.unproject_position(boss.eyes_point()).distance_to(camera.unproject_position(boss.eyes_point() + _stage.get("_basis").x * 0.45))


# --part=k/n ne fa una parte: insieme, in quattro, ci stanno in un minuto.
func _check_left() -> void:
	var steps: Array[Callable] = [_check_attacks, _check_all_five.bind(1), _check_all_five.bind(2), _check_all_five.bind(3), _check_all_five.bind(4), _check_return, _check_ghosts, _check_guarded, _check_who_leaves, _check_boss_moves, _check_hurried, _check_seed, _check_bursts]
	var part: PackedStringArray = _option("part", "1/1").split("/")
	for k: int in range(part[0].to_int() - 1, steps.size(), part[1].to_int()):
		await steps[k].call()


func _check_all_five(count: int) -> void:
	await _open_with("uvalanga+fichiodi+susinferno", count)
	var boss: DuelBoss = _stage.boss_figure()
	var side: float = boss.side
	await _one_more()
	await get_tree().process_frame
	var pips: PackedVector3Array = _view().places(Duel.PIPS)
	_check("con %d: tre acini sul petto, sotto gli occhi" % count, pips.size() == 3 and Array(pips).all(func(at: Vector3) -> bool: return Vector2(at.x - boss.home.x, at.z - boss.home.z).length() < side * 0.45 and at.y > side * 0.2 and not _on_eyes(at)), str(pips))
	if count > 1:
		var nails: PackedVector3Array = _view().places(Duel.TOLL)
		var line: Vector3 = _stage.numbers().line()
		_check("con %d: i chiodi sono a terra davanti al boss" % count, nails.size() == 4 and Array(nails).all(func(at: Vector3) -> bool: return at.y < 0.1 and (boss.home - at).dot(line) > 1.0), str(nails))
		_check("con %d: la pozza è sotto di lui, non più larga" % count, _view().places(Duel.POOL).size() == 1 and _stage.numbers().fruit_pool_share <= 1.0)
		await _one_more()
		_check("con %d: il colpo di un compagno ne fa scoppiare uno" % count, _view().places(Duel.PIPS).size() == 2 and _count("fruit_struck") == 1)
	# Gli scoppi hanno il loro disegno: niente lampo del regista.
	_stage.set("_lone_count", 0)
	var from: float = _clock
	await _round_over()
	_check("con %d: la pozza ribolle prima del numero" % count, _count("fruit_incoming") == 1 and absf(_when_fruit("fruit_struck", Duel.POOL) - _when_fruit("fruit_incoming", Duel.POOL) - _stage.numbers().fruit_boil_seconds) <= LEAD_SLACK, "%.2f" % (_when_fruit("fruit_struck", Duel.POOL) - _when_fruit("fruit_incoming", Duel.POOL)))
	_check("con %d: i chiodi sono finiti, la pozza dura ancora un turno" % count, _view().places(Duel.TOLL).is_empty() and _view().places(Duel.POOL).size() == 1)
	_check("con %d: nessun lampo sopra" % count, _stage.get("_lone_count") as int == 0)
	_check("con %d: il giro non si allunga più di tanto" % count, _clock - from < 25.0)


func _when_fruit(what: String, kind: Duel) -> float:
	for event: Array in _events:
		if event[0] == what:
			var mark: DuelFruits.Mark = event[2][0] if what == "fruit_struck" else event[2][0][0]
			if mark.fruit.duel == kind:
				return event[1]
	return INF


# Il fantasma sta accanto al mostro finché dura, e colpisce buttandosi sul boss.
func _check_ghosts() -> void:
	await _open_with("fantasmango", 1)
	_duel._tamer_hp = 100000  # nessuno lo difende per tre giri
	await _one_more()
	await _round_over()
	_check("Fantasmango: dopo un attacco non c'è ancora", _view().places(Duel.GHOST).is_empty())
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved", 2)
	await _pause(0.1)
	var figure: DuelFigure = _stage.figure_of(0)
	var at: PackedVector3Array = _view().places(Duel.GHOST)
	_check("dopo due sta accanto al mostro, e si vede", at.size() == 1 and at[0].distance_to(figure.home) < figure.side * 1.2 and at[0].distance_to(figure.home) > 0.3 and _view().ghosts_shown() == 1, "%s %s" % [at, figure.home])
	await _round_over()
	_check("a fine giro si butta sul boss, e il numero arriva con lui", absf(_when_fruit("fruit_struck", Duel.GHOST) - _when_fruit("fruit_incoming", Duel.GHOST) - _stage.numbers().fruit_back_seconds) <= LEAD_SLACK)
	await _pause(1.0)
	_check("e resta per un altro giro", _view().places(Duel.GHOST).size() == 1)
	_stage.on_duel_ending(true)
	await _pause(0.1)
	_check("duello finito: via anche lui", _view().ghosts_shown() == 0)


# Il frutto in guardia sta davanti al domatore finché un colpo non lo prende.
func _check_guarded() -> void:
	await _open_with("avvocado", 2)
	await _one_more()
	await _until(func() -> bool: return _stage.figure_of(DuelStage.TAMER).shown > 0.9)
	var tamer: DuelFigure = _stage.figure_of(DuelStage.TAMER)
	var at: PackedVector3Array = _view().places(Duel.GUARD_TAMER)
	_check("Avvocado: è davanti al domatore", at.size() == 1 and (at[0] - tamer.home).dot(_stage.numbers().line()) > 0.3 and at[0].distance_to(tamer.middle()) < tamer.side, str(at))
	_stage.on_overview_changed(false)
	await _pause(0.8)
	_check("da vicino a un mostro sparisce col domatore", _view().places(Duel.GUARD_TAMER).is_empty())
	_stage.on_overview_changed(true)
	await _pause(0.8)
	_duel._fruits.cushion_used()
	_check("preso il colpo scoppia e non c'è più", _view().places(Duel.GUARD_TAMER).is_empty() and _view().popping() > 0)


func _check_return() -> void:
	await _open_with("boomerancia", 1)
	var line: Vector3 = _stage.numbers().line()
	var home: Vector3 = _stage.boss_figure().home
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	var flight: DuelFruitView.Flight = _view().get("_flights")[0] if _view().flying() == 1 else null
	_check("Boomerancia: il colpo passa oltre il boss", flight != null and (flight.to - home).dot(line) > 3.0 and (flight.from - home).dot(line) < 1.0)
	await _pause(1.0)
	_check("e sparisce", _view().flying() == 0)
	await _until(func() -> bool: return _count("fruit_incoming") == 1)
	flight = _view().get("_flights")[0]
	_check("al giro dopo torna da dietro", (flight.from - home).dot(line) > 3.0)
	await _until(func() -> bool: return _count("fruit_struck") == 1)
	_check("e il numero arriva col colpo", absf(_when("fruit_struck") - _when("fruit_incoming") - _stage.numbers().fruit_back_seconds) <= LEAD_SLACK, "%.2f" % (_when("fruit_struck") - _when("fruit_incoming")))
	_check("con lo scoppio", _view().popping() > 0)
	await _pause(0.6)
	_check("poi non resta niente", _view().popping() == 0 and _view().flying() == 0)


# Le spine sono di chi le ha: con lui spariscono, e non girano attorno a chi entra al suo posto.
func _check_who_leaves() -> void:
	await _open_with("orbitangerino+uvalanga", 3)
	await _one_more()
	var figure: DuelFigure = _stage.figure_of(0)
	var thorns: PackedVector3Array = _view().places(Duel.THORNS)
	_check("Orbitangerino: girano attorno al mostro", thorns.size() == 3 and Array(thorns).all(func(at: Vector3) -> bool: return at.distance_to(figure.middle()) < figure.side), str(thorns))
	var pips: int = _view().places(Duel.PIPS).size()
	_duel.fighter_knocked_out.emit(0)
	_check("a terra non girano, gli acini restano", _view().places(Duel.THORNS).is_empty() and _view().places(Duel.PIPS).size() == pips)
	_duel.fighter_revived.emit(0)
	_check("rialzato girano ancora", _view().places(Duel.THORNS).size() == 3)
	figure.shown = 0.0
	_check("se il mostro non si vede nemmeno loro", _view().places(Duel.THORNS).is_empty())
	figure.shown = 1.0
	var left: Array[DuelFruits.Mark] = _duel._fruits._marks(_duel._fruits._left)
	for mark: DuelFruits.Mark in left:
		mark.slot = -1
	_duel.fruits_left_changed.emit(left)
	_check("uscito dal campo: via le spine, gli acini restano", _view().places(Duel.THORNS).is_empty() and _view().places(Duel.PIPS).size() == pips)
	_duel._fruits.tell()
	# Il boss lo colpisce: le spine gli saltano addosso, poi tornano a girare.
	var mine: DuelFruits.Mark = _duel._fruits._marks(_duel._fruits._left).filter(func(mark: DuelFruits.Mark) -> bool: return mark.fruit.duel == Duel.THORNS)[0]
	_duel.fruit_struck.emit(mine)
	_check("colpito: volano sul boss", _view().flying() == 3 and _view().places(Duel.THORNS).is_empty())
	await _pause(1.0)
	_check("e poi tornano attorno a lui", _view().flying() == 0 and _view().places(Duel.THORNS).size() == 3)
	# Rifatte non si sommano.
	_duel._fruits.struck(0, 10, true)
	_check("rifatte non si sommano", _view().places(Duel.THORNS).size() == 3 and _view().places(Duel.PIPS).size() == 3)


func _check_boss_moves() -> void:
	await _open_with("uvalanga+susinferno", 2)
	await _one_more()
	await _pause(0.5)
	var before: PackedVector3Array = _view().places(Duel.PIPS)
	var boss: DuelBoss = _stage.boss_figure()
	boss.go_down(true, false)
	await _pause(2.0)
	var after: PackedVector3Array = _view().places(Duel.PIPS)
	_check("il boss cade: gli acini scendono con lui", after[0].y < before[0].y - 0.5 and not _on_eyes(after[0]), "%.1f -> %.1f" % [before[0].y, after[0].y])
	_stage.on_duel_ending(true)
	_check("duello finito: non resta niente", _view().places(Duel.PIPS).is_empty() and _view().places(Duel.POOL).is_empty())


# Per tutto ogni suo attacco, corsa e balzo compresi, gli acini gli restano addosso.
func _check_attacks() -> void:
	var played: DuelConfig = load("res://data/config/duel.tres")
	played.interventions = true
	await _open_with("uvalanga+orbitangerino", 1)
	var attacks: Array[BossAttackData] = _duel.boss.attack_list()
	for attack: BossAttackData in attacks:
		await _open_with("uvalanga+orbitangerino", 1)
		_duel.boss.body = _duel.boss.body.duplicate() as BossBodyData
		_duel.boss.body.attacks = [] as Array[BossAttackData]
		_duel.boss.attacks = [attack] as Array[BossAttackData]
		_duel.interventions_offered.connect(func(_fighter: int, _rows: Array) -> void: _duel.on_action_chosen.call_deferred(0))
		await _one_more()
		await _until(func() -> bool: return _count("boss_attack_started") > 0)
		var boss: DuelBoss = _stage.boss_figure()
		var worst: float = 0.0
		while _count("boss_attack_finished") == 0 or _view().flying() > 0:
			worst = maxf(worst, _view().chest().distance_to(boss.model().joint("spine")) / boss.side)
			await get_tree().process_frame
		_check("%s: gli acini restano addosso al boss" % attack.display_name, worst < STUCK_FAR, "%.2f" % worst)
	played.interventions = false


# Il seme sta sotto il petto; quando il giro ricomincia si gonfia, e il numero arriva con lo scoppio.
func _check_seed() -> void:
	await _open_with("semelone", 2)
	await _one_more()
	await get_tree().process_frame
	var boss: DuelBoss = _stage.boss_figure()
	var at: PackedVector3Array = _view().places(Duel.SEED)
	_check("Semelone: il seme è addosso al boss, sotto gli occhi", at.size() == 1 and not _on_eyes(at[0]) and Vector2(at[0].x - boss.home.x, at[0].z - boss.home.z).length() < boss.side * 0.45 and at[0].y > boss.side * 0.15, str(at))
	await _round_over()
	_check("fiorisce, e il numero arriva quando si apre", absf(_when_fruit("fruit_struck", Duel.SEED) - _when_fruit("fruit_incoming", Duel.SEED) - _stage.numbers().fruit_swell_seconds) <= LEAD_SLACK)
	await _pause(1.0)
	_check("e non resta niente", _view().places(Duel.SEED).is_empty() and _view().popping() == 0)


# Scoppio, fulmine, vita che torna, scudo: partono col colpo.
func _check_bursts() -> void:
	await _open_with("melagranata+lamponembo", 1)
	_duel._fruits._tally(0).attacks = 1
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	await get_tree().process_frame
	var sheets: Array = (_view().get("_pops") as Array).map(func(pop: DuelFruitView.Pop) -> VfxSheet: return pop.sheet)
	_check("Melagranata e Lamponembo: lo scoppio e il fulmine sul boss", sheets.has(_stage.numbers().fruit_config.blast_sheet) and sheets.has(_stage.numbers().fruit_bolt_sheet), str(sheets.size()))
	_check("nello stesso momento del numero", absf(_when_fruit("fruit_struck", Duel.BOLT) - _when("action_resolved")) <= LEAD_SLACK)
	var played: DuelConfig = load("res://data/config/duel.tres")
	played.interventions = true
	await _open_with("succhiamora+corazzucca", 2)
	_duel._life[0] = 10.0
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	await get_tree().process_frame
	var drops: Array = (_view().get("_flights") as Array).filter(func(flight: DuelFruitView.Flight) -> bool: return flight.drop)
	var home: Vector3 = _stage.figure_of(0).middle()
	_check("Succhiamora: le gocce tornano al mostro", drops.size() == _stage.numbers().fruit_drops and drops.all(func(flight: DuelFruitView.Flight) -> bool: return flight.to.distance_to(home) < 1.5), str(drops.size()))
	_check("Corazzucca: qualcosa vola a chi riceve lo scudo", _view().flying() == drops.size() + 1, str(_view().flying()))
	await _pause(1.5)
	_check("e non resta niente per aria", _view().flying() == 0 and _view().popping() == 0)
	played.interventions = false


# Il duello che non aspetta la scena: niente resta appeso.
func _check_hurried() -> void:
	await _open_with("boomerancia+orbitangerino+susinferno", 2)
	_duel.waits_for_scene = false
	_duel.on_scene_busy_changed(false, 0.0)
	await _one_more()
	await _round_over()
	await _pause(1.5)
	_check("senza aspettare la scena: niente resta per aria", _view().flying() == 0 and _view().popping() == 0 and _view().places(Duel.THORNS).is_empty())


# --- Tutte le combinazioni ---

# Un giro intero (tre attacchi, il turno del boss, i ritorni) con tre mostri che hanno mangiato cose
# diverse: niente errori, niente appeso, nessuno sfora.
func _check_all() -> void:
	var fruits: Array = (load("res://data/config/fruits.tres") as FruitConfig).fruits.map(func(one: FruitData) -> String: return one.resource_path.get_file().get_basename())
	var meals: Array[PackedStringArray] = []
	for a: int in fruits.size():
		for b: int in range(a, fruits.size()):
			meals.append(PackedStringArray([fruits[a] + "*"] if a == b else [fruits[a], fruits[b]]))
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = 7
	for n: int in 20:
		var three: PackedStringArray = PackedStringArray()
		while three.size() < 3:
			var one: String = fruits[luck.randi() % fruits.size()]
			if not three.has(one) and not three.has(one + "*"):
				three.append(one + ("*" if luck.randf() < 0.4 else ""))
		meals.append(three)
	# Ogni portata su due mostri diversi, a tre a tre.
	var cases: Array[Array] = []
	for turn: int in 2:
		for m: int in meals.size():
			cases.append([LOOKS[(m + turn * 3) % LOOKS.size()], meals[(m + turn * 7) % meals.size()]])
	var part: PackedStringArray = _option("part", "1/1").split("/")
	for k: int in range((part[0].to_int() - 1) * 3, cases.size(), part[1].to_int() * 3):
		var three: Array[Array] = cases.slice(k, k + 3)
		_crew = PackedStringArray(three.map(func(one: Array) -> String: return one[0]))
		_eaten.assign(three.map(func(one: Array) -> PackedStringArray: return one[1]))
		await _open(three.size(), null)
		_events.clear()
		var title: String = " | ".join(PackedStringArray(three.map(func(one: Array) -> String: return "%s: %s" % [one[0], "+".join(one[1])])))
		var from: float = _clock
		await _round_over()
		_check("%s: il giro finisce" % title, _clock - from < 30.0, "%.1f s" % (_clock - from))
		await _pause(0.9)
		_check("%s: niente resta per aria" % title, _view().flying() == 0 and _view().popping() == 0, "%d in volo, %d scoppi" % [_view().flying(), _view().popping()])
		_check("%s: a schermo c'è quello che c'è nel duello" % title, _view().get("_things").size() == _duel._fruits._left.filter(func(one: DuelFruits.Left) -> bool: return not one.fruit.duel in DuelFruits.UNSEEN).size())


# --- Le foto ---

func _option(what: String, normal: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--%s=" % what):
			return option.trim_prefix("--%s=" % what)
	return normal


# Una striscia per presa: il colpo in quattro momenti. Fra una foto e l'altra non si disegna niente,
# se no ci vogliono minuti (vuole --fixed-fps).
func _shoot(folder: String) -> void:
	for take: String in _option("takes", ",".join(LOOKS)).split(","):
		var parts: PackedStringArray = take.split(":")
		_crew = [parts[0], "tartaruga_cyborg", "lumaca_felce"]
		_eaten = [parts[1].split("+") if parts.size() > 1 else PackedStringArray()]
		await _open(3, null)
		# È il suo secondo attacco, e ha preso qualche colpo: si vede anche chi vale ogni due, e chi cura.
		_duel._fruits._tally(0).attacks = 1
		if take.contains("succhiamora"):
			_duel._life[0] *= 0.6
		_stage.on_overview_changed(false)
		_camera.go(_camera.aim(), 0.0, 1.0)
		await _pause(0.1)
		var from: float = _clock
		var impact: float = _stage.numbers().numbers_of(DuelMoveData.Act.ASSAULT, true).impact()
		_play(0)
		var photos: Array[Image] = []
		for moment: float in ([-0.3, -0.2, -0.1, 0.06] if OS.get_cmdline_user_args().has("--early") else [-0.03, 0.06, 0.2, 0.42]):
			while _clock - from < impact + moment:
				RenderingServer.render_loop_enabled = _clock - from > impact + moment - 0.06
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			photos.append(get_viewport().get_texture().get_image())
		_save(photos, "%s/%s.png" % [folder, take.replace(":", "-").replace("*", "X")])


func _photo() -> Image:
	RenderingServer.render_loop_enabled = true
	for k: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	return image


# Cosa si vede dopo l'attacco: la vista generale, da vicino, il turno del boss, il giro dopo.
func _shoot_left(folder: String) -> void:
	for take: String in _option("takes", "furetto_mascherato:uvalanga+fichiodi+susinferno").split(","):
		RenderingServer.render_loop_enabled = false
		var parts: PackedStringArray = take.split(":")
		await _open_with(parts[1], _option("count", "3").to_int(), parts[0])
		_duel._dealt_by[0] += 10000
		var photos: Array[Image] = []
		await _one_more()
		if parts[1].contains("fantasmango"):
			# Il fantasma nasce al secondo attacco.
			_duel._tamer_hp = 100000
			await _round_over()
			_duel.on_action_chosen(0)
			await _wait_for("action_resolved", 2)
			await _pause(2.0)
		await _pause(1.2)
		photos.append(await _photo())
		_stage.on_overview_changed(false)
		await _pause(1.2)
		photos.append(await _photo())
		_stage.on_overview_changed(true)
		while not _stage.get("_boss_turn"):
			if _duel._state == DuelSystem._State.CHOOSING:
				_duel.on_action_chosen(0)
			await get_tree().process_frame
		await _until(func() -> bool: return _count("boss_attack_started") > 0)
		await _pause(0.5)
		photos.append(await _photo())
		if parts[1].contains("orbitangerino") or parts[1].contains("fichiodi"):
			await _until(func() -> bool: return _count("boss_attack_finished") > 0)
			await _pause(0.02)
		elif parts[1].contains("boomerancia"):
			await _until(func() -> bool: return _count("fruit_incoming") > 0 and _when_fruit("fruit_incoming", Duel.RETURN) < INF)
			await _pause(0.2)
		else:
			await _round_over()
		photos.append(await _photo())
		_save(photos, "%s/%s.png" % [folder, take.replace(":", "-").replace("*", "X")])


# Le riprese: chi, cosa ha mangiato, cosa si guarda dopo l'attacco (mate = il colpo di un compagno,
# boss = il suo attacco, next = l'inizio del giro dopo) e quanti mostri in campo.
const FILM: Array[Array] = [
	["furetto_mascherato", "", ""], ["medusa_ciclope", "", ""], ["colibri_vortice", "", ""], ["talpa_geode", "", ""],
	["lumaca_felce", "", ""], ["lemure", "", ""], ["tartaruga_cyborg", "", ""], ["tasso_occhi", "", ""],
	["furetto_mascherato", "doppianana", ""], ["medusa_ciclope", "pomodorosso", ""], ["tartaruga_cyborg", "cocomerone", ""],
	["talpa_geode", "uvalanga", "mate"], ["colibri_vortice", "fichiodi", "boss"], ["lumaca_felce", "susinferno", "next"],
	["medusa_ciclope", "orbitangerino", "boss"], ["lemure", "boomerancia", "next"],
	["furetto_mascherato", "doppianana*+cocomerone+uvalanga", "mate"], ["colibri_vortice", "pomodorosso+doppianana+boomerancia", "next"],
	["tasso_occhi", "cocomerone*+susinferno+orbitangerino", "boss"],
]


## Le riprese del passo F3a (--set=f3a). ghost = il fantasma, da quando c'è a quando si
## butta sul boss; guard = il frutto davanti al domatore.
const FILM_F3A: Array[Array] = [
	["medusa_ciclope", "kumquattro", ""], ["furetto_mascherato", "ciliegemelle", ""], ["tasso_occhi", "dattilografo", ""],
	["colibri_vortice", "pesca_grossa", ""], ["talpa_geode", "carambolata", ""], ["lumaca_felce", "avvocado", "guard"], ["furetto_mascherato", "fantasmango", "ghost"],
]

## Quelle del passo F3b (--set=f3b), tutte al secondo attacco e col mostro un po' ferito. all = il
## turno del boss, con tre mostri in campo; down = il boss è a terra.
const FILM_F3B: Array[Array] = [
	["furetto_mascherato", "melagranata", ""], ["lemure", "lamponembo", ""], ["medusa_ciclope", "languria", ""], ["tasso_occhi", "succhiamora", ""],
	["talpa_geode", "semelone", "next"], ["colibri_vortice", "nocciolo_duro", "boss"], ["lumaca_felce", "inchiodurian", "all"],
	["tartaruga_cyborg", "corazzucca", ""], ["furetto_mascherato", "coccolpo", "down"],
]
## Quelle del passo F3c (--set=f3c). second = prima attacca un compagno, poi lui; again = anche il giro
## dopo, con quello che esce.
const FILM_F3C: Array[Array] = [
	["furetto_mascherato", "melontano", ""], ["medusa_ciclope", "melontano+doppianana", ""],
	["talpa_geode", "camamelonte", "second"], ["tasso_occhi", "camamelonte", "second"], ["furetto_mascherato", "macedonia", "again"], ["tartaruga_cyborg", "macedonia*", "again"],
]
## Gli otto mostri nuovi (--set=otto): ognuno a digiuno, poi con un frutto.
const FILM_EIGHT: Array[Array] = [
	["falena", "", ""], ["falena", "kumquattro", ""], ["scarabeo", "", ""], ["scarabeo", "cocomerone", ""],
	["barracuda", "", ""], ["barracuda", "susinferno", ""], ["sfinge", "", ""], ["sfinge", "melontano", ""],
	["squalo", "", ""], ["squalo", "doppianana*", ""], ["lombrico", "", ""], ["lombrico", "susinferno", ""],
	["coniglio", "", ""], ["coniglio", "carambolata", ""], ["leone", "", ""], ["leone", "boomerancia", "next"],
]
## I quattro del terzo gruppo (--set=quattro).
const FILM_FOUR: Array[Array] = [
	["agnello", "", ""], ["agnello", "doppianana*", ""], ["scorpione", "", ""], ["scorpione", "susinferno", ""],
	["pipistrello", "", ""], ["pipistrello", "carambolata", ""], ["axolotl", "", ""], ["axolotl", "cocomerone", ""],
]
const FILMS: Dictionary[String, Array] = {"": FILM, "f3a": FILM_F3A, "f3b": FILM_F3B, "f3c": FILM_F3C, "otto": FILM_EIGHT, "quattro": FILM_FOUR}


func _film_tour() -> void:
	var set_of: String = _option("set", "")
	var takes: Array = FILMS[set_of]
	var part: PackedStringArray = _option("part", "1/1").split("/")
	for k: int in range(part[0].to_int() - 1, takes.size(), part[1].to_int()):
		var take: Array = takes[k]
		await _open_with(take[1], 3 if take[2] in ["mate", "ghost", "guard", "all"] or take[1] == "ciliegemelle" else 1, take[0])
		if take[2] == "second":
			# Attacca il furetto, poi lui.
			_crew = PackedStringArray(["furetto_mascherato", take[0]])
			_eaten.assign([PackedStringArray(), PackedStringArray([take[1]])])
			await _open(2, null)
		_duel.interventions_offered.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void: _duel.on_action_chosen.call_deferred(0))
		if set_of == "f3b":
			_duel._fruits._tally(0).attacks = 1
			_duel._life[0] *= 0.6
			_duel.fighter_life_changed.emit(0, _duel._life[0], _duel._max_life[0])
			if take[2] == "down":
				_duel._add_stagger(_duel._stagger_max)
			_duel._offer()
		var lines: PackedStringArray = [(load("res://data/monsters/%s.tres" % take[0]) as MonsterData).stages[2].display_name + (": l'attacco base" if take[1] == "" else "")]
		for fruit: String in (take[1] as String).split("+", false):
			var data: FruitData = load("res://data/fruits/%s.tres" % fruit.trim_suffix("*"))
			lines.append(data.display_name + (" maturo" if fruit.ends_with("*") else "") + ": " + data.duel_text)
		print("DIDASCALIA %02d %s" % [k, " | ".join(lines)])
		await _pause(0.6)
		var cut: int = Engine.get_frames_drawn()
		await _one_more()
		await _pause(0.7)
		_cut(k, 0, cut)
		if take[2] == "again":
			await _round_over()
			cut = Engine.get_frames_drawn()
			await _pause(0.6)
			await _one_more()
			await _pause(0.7)
			_cut(k, 1, cut)
		elif take[2] in ["mate", "second"]:
			cut = Engine.get_frames_drawn()
			await _one_more()
			await _pause(0.5)
			_cut(k, 1, cut)
		elif take[2] in ["boss", "all"]:
			# Con altri mostri in campo anche loro devono agire, prima che tocchi al boss.
			while _count("boss_attack_started") == 0:
				if _duel._state == DuelSystem._State.CHOOSING and not _stage.get("_boss_turn"):
					_duel.on_action_chosen(0)
				await get_tree().process_frame
			cut = Engine.get_frames_drawn()
			await _until(func() -> bool: return _count("boss_attack_finished") > 0)
			await _pause(1.0)
			_cut(k, 1, cut)
		elif take[2] == "next":
			var kind: Duel = Duel.RETURN
			for each: Array in [["susinferno", Duel.POOL], ["semelone", Duel.SEED]]:
				kind = each[1] if (take[1] as String).contains(each[0]) else kind
			while _when_fruit("fruit_incoming", kind) == INF:
				if _duel._state == DuelSystem._State.CHOOSING and not _stage.get("_boss_turn"):
					_duel.on_action_chosen(0)
				await get_tree().process_frame
			cut = Engine.get_frames_drawn()
			await _pause(1.9)
			_cut(k, 1, cut)
		elif take[2] == "guard":
			await _until(func() -> bool: return not _view().places(Duel.GUARD_TAMER).is_empty())
			cut = Engine.get_frames_drawn()
			await _pause(1.8)
			_cut(k, 1, cut)
		elif take[2] == "ghost":
			_duel._tamer_hp = 100000
			while _view().ghosts_shown() == 0:
				if _duel._state == DuelSystem._State.CHOOSING and not _stage.get("_boss_turn"):
					_duel.on_action_chosen(0)
				await get_tree().process_frame
			cut = Engine.get_frames_drawn()
			await _pause(1.6)
			_cut(k, 1, cut)
			await _until(func() -> bool: return _when_fruit("fruit_incoming", Duel.GHOST) < INF)
			cut = Engine.get_frames_drawn()
			await _pause(1.9)
			_cut(k, 2, cut)


func _cut(take: int, piece: int, from: int) -> void:
	print("TAGLIO %02d %d %d %d" % [take, piece, from, Engine.get_frames_drawn()])


# Le foto in fila, a metà grandezza.
func _save(photos: Array[Image], path: String) -> void:
	var size: Vector2i = photos[0].get_size() / 2
	var strip: Image = Image.create_empty(size.x * photos.size(), size.y, false, photos[0].get_format())
	for k: int in photos.size():
		if OS.get_cmdline_user_args().has("--big"):
			photos[k].save_png(path.replace(".png", "_%d.png" % k))
		photos[k].resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		strip.blit_rect(photos[k], Rect2i(Vector2i.ZERO, size), Vector2i(size.x * k, 0))
	strip.save_png(path)

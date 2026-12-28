class_name EndScreenTest
extends Node
## La fine della partita (passo F1): il racconto (RunStory), la schermata (EndScreen) e chi la riempie,
## nella brughiera, nell'arena e dopo il duello col boss. Scena: scenes/tests/test_end_screen.tscn.
## Dopo "--":
##   --quit-at-end        fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=story|look|moor|arena|duel   un gruppo solo
##   --shots=<cartella>   fotografa (serve uno schermo, anche finto; con --only=shots solo le foto)
##   --tour               una partita persa e una vinta, da filmare
## Senza niente la si guarda: 1 e 2 persa e vinta, 3 e 4 appena cominciata, 5 l'arena, 6 persa col boss.

const SCREEN: PackedScene = preload("res://scenes/end_screen.tscn")
const MOOR: PackedScene = preload("res://scenes/moor.tscn")
const ARENA: PackedScene = preload("res://scenes/main.tscn")
const DUEL: PackedScene = preload("res://scenes/boss_duel_run.tscn")
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const ART: ZonesMapArt = preload("res://data/zones_spike/map_art.tres")
const PLACES: PackedStringArray = ["stones", "oak", "springs", "tower", "ridge", "mill", "bog", "nest"]
const VIEW: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
const EXPECTED: Dictionary[String, int] = {"story": 19, "look": 14, "moor": 18, "arena": 8, "duel": 11}

var _screen: EndScreen
var _checks: int = 0
var _failed: int = 0
var _shots: String = ""
var _errors: ScriptErrors = ScriptErrors.new()
var _again: int = 0
var _change: int = 0
var _title: int = 0


func _ready() -> void:
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	var only: String = ""
	for arg: String in asked:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	OS.add_logger(_errors)
	if asked.has("--tour"):
		await _tour()
		return
	if not asked.has("--quit-at-end"):
		_open(_sample(true, 9, 4))
		return
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false
	var expected: int = 1
	for group: String in EXPECTED:
		if only.is_empty() or only == group:
			expected += EXPECTED[group]
			await call(&"_test_" + group)
	if not _shots.is_empty() and only in ["", "shots"]:
		await _photos()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and (_errors.engine == 0 or DisplayServer.get_name() != "headless"), "nessun errore in tutta la prova", _errors.told())
	var all: bool = _checks == expected
	print("FINE PARTITA: %d controlli su %d, %d sbagliati" % [_checks, expected, _failed + (0 if all else 1)])
	get_tree().quit(0 if all and _failed == 0 else 1)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or _screen == null:
		return
	var which: int = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6].find(key.keycode)
	if which >= 0:
		_open([_sample(false, 6, 4), _sample(true, 11, 4), _sample(false, 1, 3), _sample(true, 2, 3), _arena(), _lost_to_boss()][which])


# --- Il racconto ------------------------------------------------------------------------------

func _test_story() -> void:
	_check(RunStory.duration(804.7) == "13 minuti e 24" and RunStory.duration(60.0) == "1 minuto" and RunStory.duration(42.0) == "42 secondi" and RunStory.duration(1.0) == "1 secondo", "le durate si dicono in parole")
	_check(RunStory.thousands(12300) == "12.300" and RunStory.thousands(999) == "999" and RunStory.thousands(1234567) == "1.234.567" and RunStory.thousands(1000) == "1.000", "le migliaia col punto")
	var story: RunStory = RunStory.new()
	story.seconds = 804.0
	_check(story.sentence() == "Ti hanno preso, dopo 13 minuti e 24.", "persa, senza sapere dove", story.sentence())
	story.fell_at = "alla Fonte calda"
	_check(story.sentence() == "Ti hanno preso alla Fonte calda, dopo 13 minuti e 24." and story.title() == "La notte", "persa in un luogo", story.sentence())
	story.squad_down = true
	_check(story.sentence().begins_with("Hanno steso tutta la squadra alla Fonte calda"), "persa coi mostri tutti a terra", story.sentence())
	story.boss_name = "L'ultimo domatore"
	story.boss_inside = "l'ultimo domatore"
	story.duel_rounds = 5
	_check(story.sentence() == "L'ultimo domatore ti ha fermato dopo 13 minuti e 24, al giro 5 del duello.", "persa nel duello", story.sentence())
	story.won = true
	_check(story.sentence() == "Hai battuto l'ultimo domatore dopo 13 minuti e 24, in 5 giri di duello." and story.title() == "L'alba", "vinta", story.sentence())
	story.defeated = 1
	_check(story.numbers()[0][1] == "nemico battuto" and story.numbers()[1][1] == "élite battuti" and story.numbers().size() == 2, "senza roccaforti si contano gli élite, e senza colpi la riga del colpo non c'è")
	story.hit(500.4, "Mascardo")
	story.hit(200.0, "Ampero")
	story.strongholds = 5
	_check(story.numbers()[1][0] == "0 su 5" and story.numbers()[2][1] == "il colpo più grosso, di Mascardo" and story.numbers()[2][0] == "500", "roccaforti e colpo più grosso")
	var big: RunStory = _sample(true, 14, 4)
	var kept: Array[RunStory.Step] = big.shown(7)
	_check(kept.size() == 7 and kept[0].genre == RunStory.Genre.START and kept[-1].genre == RunStory.Genre.BOSS, "di tante tappe se ne vedono sette, con la partenza e il boss")
	var kinds: Array = kept.map(func(step: RunStory.Step) -> int: return step.genre)
	_check(kinds.has(RunStory.Genre.STRONGHOLD) and kinds.has(RunStory.Genre.PACT) and kinds.has(RunStory.Genre.EVOLUTION), "e fra quelle c'è un po' di tutto", str(kinds))
	var in_order: bool = true
	for k: int in range(1, kept.size()):
		in_order = in_order and kept[k].seconds >= kept[k - 1].seconds
	_check(in_order, "nell'ordine in cui sono successe")
	_check(big.steps.size() - 7 == _counted(big.left_out(7)), "le altre si contano tutte", big.left_out(7))
	_check(_sample(true, 5, 4).left_out(7).is_empty(), "se ci stanno tutte non si conta niente")
	var fresh: RunStory = RunStory.new()
	_check(fresh.kept_line() == "", "senza mostri nuovi non si dice niente")
	fresh.kept = _some(1)
	_check(fresh.kept_line() == "Scintillo è con te per sempre.", "un mostro nuovo", fresh.kept_line())
	fresh.kept = _some(3)
	_check(fresh.kept_line() == "Scintillo, Gocciolo e Ciottolo sono con te per sempre.", "tre", fresh.kept_line())
	fresh.kept = _some(7)
	_check(fresh.kept_line() == "7 mostri nuovi sono con te per sempre.", "tanti si contano", fresh.kept_line())
	_check(RunStory.new().shown(7).is_empty() and RunStory.new().left_out(7).is_empty(), "un racconto vuoto non rompe niente")


func _some(count: int) -> Array[MonsterData]:
	return ROSTER.monsters.slice(0, count)


# Quante tappe dice "E anche 2 patti e un cimelio.".
func _counted(text: String) -> int:
	var sum: int = 0
	for word: String in text.replace(".", "").replace("un'", "un ").split(" "):
		sum += word.to_int() if word.is_valid_int() else 1 if word in ["un", "una"] else 0
	return sum


# --- La schermata -----------------------------------------------------------------------------

func _test_look() -> void:
	var bad: PackedStringArray = PackedStringArray()
	var small: PackedStringArray = PackedStringArray()
	var count: int = 0
	for won: bool in [true, false]:
		for steps: int in range(1, 16):
			for squad: int in [1, 2, 3, 4, 5, 6]:
				var sample: RunStory = _sample(won, steps, squad, count)
				sample.kept = _some(count % 8)
				_open(sample)
				_screen.finish()
				await _frames(2)
				count += 1
				var told: String = _clashes()
				if not told.is_empty() and bad.size() < 6:
					bad.append("%s, %d tappe, %d mostri: %s" % ["vinta" if won else "persa", steps, squad, told])
				for one: Array in _screen.page().written():
					if one[2] < 19:
						small.append(one[0])
	_check(bad.is_empty(), "in %d finali niente si copre e niente esce" % count, " | ".join(bad))
	var longest: RunStory = _sample(true, 9, 4)
	longest.kept = [ROSTER.monsters[7], ROSTER.monsters[4], ROSTER.monsters[0], ROSTER.monsters[2]] as Array[MonsterData]
	_open(longest)
	_screen.finish()
	await _frames(2)
	_check(_page_says(_screen, longest.kept_line()) and _clashes().is_empty(), "i mostri che restano si leggono", _clashes())
	for one: Array in _screen.page().written():
		if one[2] < 19:
			small.append(one[0])
	_check(small.is_empty(), "e niente scende sotto i 19 punti", str(small.slice(0, 4)))
	for story: RunStory in [_arena(), _lost_to_boss(), RunStory.new()]:
		_open(story)
		_screen.finish()
		await _frames(2)
		_check(_clashes().is_empty(), "anche %s" % story.sentence().left(40), _clashes())
	var story: RunStory = _sample(true, 9, 4)
	_open(story)
	_again = 0
	_change = 0
	await _key(KEY_ENTER)
	_check(_again == 0, "appena aperta i tasti non contano")
	await _frames(45)
	_check(not _screen.road().is_done() and _screen.looked() == 0, "la strada si sta ancora disegnando")
	await _key(KEY_S)
	_check(_screen.looked() == 1, "S scende")
	await _key(KEY_W)
	await _key(KEY_W)
	_check(_screen.looked() == 2, "W risale, e in giro")
	await _key(KEY_W)
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	_check(_change == 1 and _again == 0, "Invio fa quello che è acceso, una volta sola", "%d %d" % [_again, _change])
	_open(story)
	await _frames(45)
	var spot: Rect2 = _screen.page().spots()[1]
	await _mouse(spot.get_center(), false)
	var hovered: bool = _screen.looked() == 1
	await _mouse(spot.get_center(), true)
	_check(hovered and _change == 2, "il mouse accende, il clic sceglie")
	_open(story)
	await _frames(45)
	await _mouse(Vector2(300.0, 300.0), true)
	await _key(KEY_R)
	_check(_again == 1 and _change == 2, "un clic altrove non fa niente; R riparte subito")
	_open(story)
	await _frames(45)
	await _key(KEY_ESCAPE)
	_check(_title == 1 and _again == 1, "Esc: al titolo", str(_title))
	_drop()


# Cosa si copre, o esce dallo schermo o dal suo posto ("" = tutto a posto).
func _clashes() -> String:
	var config: EndScreenConfig = _screen.config
	var boxes: Array[Array] = []
	for one: Array in _screen.page().written():
		var box: Rect2 = one[1]
		if not config.column.grow_individual(4.0, 4.0, 6.0, 0.0).encloses(box):
			return "\"%s\" esce dalla colonna %s" % [one[0], box]
		boxes.append([one[0], box])
	for k: int in _screen.page().spots().size() - 1:
		if _screen.page().spots()[k].intersects(_screen.page().spots()[k + 1]):
			return "le voci da cliccare si toccano"
	for stop: EndRoad.Stop in _screen.road().stops():
		if stop.text.position.x < config.texts_from - 1.0 or stop.text.end.x > config.texts_to + 1.0:
			return "\"%s\" esce dal suo posto %s" % [stop.step.text, stop.text]
		boxes.append([stop.step.text, stop.text])
		boxes.append(["la figura di " + stop.step.text, stop.picture.grow(-8.0 * stop.zoom)])
	if not _screen.road().rest_text().is_empty():
		boxes.append([_screen.road().rest_text(), _screen.road().rest_box()])
	for a: int in boxes.size():
		if not VIEW.encloses(boxes[a][1]):
			return "\"%s\" esce dallo schermo %s" % [boxes[a][0], boxes[a][1]]
		for b: int in range(a + 1, boxes.size()):
			# Due figure vicine sulla strada possono sfiorarsi: conta che le scritte si leggano.
			if (boxes[a][0] as String).begins_with("la figura") and (boxes[b][0] as String).begins_with("la figura"):
				continue
			if (boxes[a][1] as Rect2).intersects(boxes[b][1]):
				return "\"%s\" e \"%s\"" % [boxes[a][0], boxes[b][0]]
	return ""


# --- Le partite vere --------------------------------------------------------------------------

func _test_moor() -> void:
	var game: Node = await _start(MOOR, true)
	var end: EndScreen = game.get_node("EndScreen")
	var story: RunStory = (game.get_node("StoryKeeper") as StoryKeeper).story()
	var config: ZonesConfig = (game.get_node("ZonesWar") as ZonesWar).config
	_check(story.steps.size() == 1 and story.steps[0].text.begins_with("Parti con Scintillo") and story.strongholds == config.strongholds.size(), "si parte: la prima tappa e le roccaforti da liberare", story.steps[0].text if not story.steps.is_empty() else "")
	_check(story.again_text == "Riparti con Scintillo", "nella brughiera si riparte col primo mostro", story.again_text)
	(game.get_node("ZonesWar") as ZonesWar).stronghold_freed.emit(0)
	var place: StrongholdData = config.strongholds[0]
	_check(story.freed == 1 and story.steps[-1].text == "%s liberat%s" % [place.display_name, place.ending()] and story.steps[-1].picture == ART.free[place.landmark], "una roccaforte liberata è una tappa", story.steps[-1].text)
	(game.get_node("ZonesWar") as ZonesWar).stronghold_retaken.emit(0, 50)
	_check(story.freed == 0, "se la riprendono non conta più")
	var relics: ZonesRelics = game.get_node("ZonesRelics")
	var relic: RelicData = load("res://data/zones_spike/relic_bell.tres")
	relics.take(relic)
	relics.drop(relic)
	relics.take(relic)
	_check(story.steps.filter(func(step: RunStory.Step) -> bool: return step.genre == RunStory.Genre.RELIC).size() == 1 and story.steps[-1].text == relic.display_name, "un cimelio rubato e ripreso si racconta una volta", story.steps[-1].text)
	var moon: ZonesEventData = load("res://data/zones_spike/event_moon.tres")
	(game.get_node("ZonesEvents") as ZonesEvents).event_finished.emit(moon, false)
	var before: int = story.steps.size()
	(game.get_node("ZonesEvents") as ZonesEvents).event_finished.emit(moon, true)
	_check(before + 1 == story.steps.size() and story.steps[-1].text == "Luna rossa", "gli eventi si raccontano se sono riusciti")
	(game.get_node("EvolutionSystem") as EvolutionSystem).on_stage_ensured(0, 1, "prova")
	for n: int in 12:
		await _frames(30)
		if story.steps[-1].genre == RunStory.Genre.EVOLUTION:
			break
		await _key(KEY_1)
	_check(story.steps[-1].text == "Scintillo diventa Mascardo" and story.steps[-1].picture == ROSTER.monsters[0].sprite_at(1), "un'evoluzione è una tappa", story.steps[-1].text)
	_check(story.steps.all(func(step: RunStory.Step) -> bool: return step.genre != RunStory.Genre.ELITE), "qui gli élite non sono tappe")
	(game.get_node("Horde") as Horde).best_hit_changed.emit(1234.0, 0)
	_check(story.best_name == "Mascardo" and story.best_hit == 1234.0, "il colpo più grosso ha un nome", story.best_name)
	(game.get_node("StoryKeeper") as StoryKeeper).on_line_kept(ROSTER.monsters[5])
	(game.get_node("ZonesWar") as ZonesWar).stronghold_entered.emit(1)
	(game.get_node("Tamer") as Tamer).take_damage(99999.0)
	await _frames(60)
	_check(not end.is_open(), "prima si vede cadere il domatore")
	await _frames(100)
	_check(end.is_open() and end.visible, "poi arriva la fine della partita")
	_check(not (game.get_node("PlaytestLog/%SummaryPanel") as Control).visible and not (game.get_node("DebugOverlay/%KoText") as Control).visible, "e il registro coi dati tecnici non si vede più")
	_check(not story.won and story.sentence().contains(config.strongholds[1].named_at()), "con il posto dove è successo", story.sentence())
	_check(story.squad.size() == 3 and story.squad[0].stage == 1 and story.squad[0].level >= 1, "e la squadra com'era alla fine")
	await _frames(300)
	_check(end.road().is_done() and end.page().views().all(func(view: BonesView) -> bool: return view != null and view.is_running()), "i mostri della squadra hanno le ossa")
	_check(_page_says(end, "Riparti con Scintillo") and _page_says(end, "0 su 5") and _page_says(end, "Mascardo"), "tutto questo si legge")
	_check(_page_says(end, "%s è con te per sempre." % ROSTER.monsters[5].name_at(0)), "compreso chi resta, anche se in squadra non c'è")
	await _shoot("partita_persa")
	var paused: PauseMenu = game.get_node("PauseMenu")
	# Esc porta al titolo (test_start_scene): qui la scena deve restare.
	(game.get_node("SquadSelect") as SquadSelect).title_scene = ""
	await _key(KEY_ESCAPE)
	await _key(KEY_M)
	await _frames(20)
	_check(paused.page() == PauseMenu.Page.NONE, "la pausa e la mappa non si aprono sopra")
	game.queue_free()
	await _frames(3)


func _test_arena() -> void:
	var game: Node = await _start(ARENA, false)
	var keeper: StoryKeeper = game.get_node("StoryKeeper")
	var story: RunStory = keeper.story()
	_check(story.steps[0].text == "Parti con Scintillo, %s e %s" % [ROSTER.monsters[1].name_at(0), ROSTER.monsters[2].name_at(0)], "si parte coi tre scelti", story.steps[0].text)
	_check(story.again_text == "Riparti con la stessa squadra" and story.strongholds == 0, "e si riparte con la stessa squadra")
	var elite: EnemyData = _elite(game)
	(game.get_node("Horde") as Horde).elite_defeated.emit(900, Vector2.ZERO, elite, 0, 3.0)
	_check(story.elites == 1 and story.steps[-1].genre == RunStory.Genre.ELITE and story.steps[-1].text.begins_with("Élite battuto: "), "un élite battuto è una tappa", story.steps[-1].text)
	(game.get_node("PactSystem") as PactSystem).pact_accepted.emit(900, elite, null, 0)
	await _frames(3)
	_check(story.steps[-1].text == "Patto con %s" % elite.monster.name_at(0), "e il patto anche", story.steps[-1].text)
	(game.get_node("EvolutionSystem") as EvolutionSystem).evolved.emit(0, 1, "a", "Cresciuto", "prova")
	_check(story.steps[-1].text == "Patto con Cresciuto" and story.steps[-1].genre == RunStory.Genre.PACT, "chi arriva già cresciuto è una tappa sola", story.steps[-1].text)
	var horde: Horde = game.get_node("Horde")
	horde._hit_source = 1
	var told: Array = []
	horde.best_hit_changed.connect(func(amount: float, source: int) -> void: told.append([amount, source]))
	(game.get_node("RunSystem") as RunSystem).spawn_requested.emit(6, null, 0.0, 1.0, 0.0)
	await _frames(4)
	horde._apply_damage(0, 77.0, 0, false, 1.0, false)
	await _frames(4)
	_check(not told.is_empty() and told[-1][1] >= 0 and told[-1][0] >= 77.0 * 0.5, "l'orda dice il colpo più grosso e di chi", str(told))
	(game.get_node("RunSystem") as RunSystem).run_ended.emit(true, 600.0)
	await _frames(6)
	var end: EndScreen = game.get_node("EndScreen")
	_check(end.is_open() and story.won and story.sentence() == "Hai resistito 10 minuti.", "arrivati in fondo: l'alba, subito", story.sentence())
	game.queue_free()
	await _frames(3)
	StoryKeeper.pending = RunStory.new()
	var keep: StoryKeeper = StoryKeeper.new()
	add_child(keep)
	keep.on_run_ended(true, 1.0)
	_check(StoryKeeper.pending == null, "una partita finita qui non lascia niente al duello")
	keep.queue_free()


func _elite(game: Node) -> EnemyData:
	for kind: EnemyData in (game.get_node("Horde") as Horde).enemy_types:
		if kind.monster != null and kind.stage == 3:
			return kind
	return null


# --- Dopo il duello ---------------------------------------------------------------------------

func _test_duel() -> void:
	for won: bool in [true, false]:
		var story: RunStory = _sample(false, 6, 4)
		story.boss_name = ""
		story.best_hit = 10.0
		story.kept = _some(1 if won else 0)
		StoryKeeper.pending = story
		var setup: DuelSetup = (load("res://data/duel/prova_classi.tres") as DuelSetup).duplicate() as DuelSetup
		DuelGate.pending = setup
		var run: Node = DUEL.instantiate()
		add_child(run)
		await _frames(5)
		var duel: DuelSystem = run.get_node("BossDuel/DuelSystem")
		var hud: DuelHud = run.get_node("BossDuel/Ui/DuelHud")
		var end: EndScreen = run.get_node("EndScreen")
		if won:
			_check(StoryKeeper.pending == null and not hud.tells_end and not story.boss_name.is_empty(), "il duello prende il racconto della partita", story.boss_name)
			duel.action_resolved.emit(1, 1, null, 777, 0)
			_check(story.best_hit == 777.0 and story.best_name == setup.fighters[1].monster.name_at(setup.fighters[1].stage - 1), "il colpo più grosso può essere del duello", story.best_name)
		duel.on_scene_busy_changed(false, 0.0)
		duel._scene_busy = false
		duel._end(won)
		await _frames(2)
		_check(not end.is_open(), "%s: prima finisce la scena del boss" % ("vinto" if won else "perso"))
		for n: int in 900:
			if end.is_open():
				break
			await _frames(1)
		_check(end.is_open() and story.won == won and story.steps[-1].genre == RunStory.Genre.BOSS, "poi il racconto della partita, col boss in fondo alla strada", story.steps[-1].text)
		end.finish()
		await _frames(3)
		_check(_page_says(end, "L'alba" if won else "La notte") and story.sentence().containsn("ultimo domatore"), "e com'è finita", story.sentence())
		if won:
			_check(_page_says(end, "Scintillo è con te per sempre."), "e chi resta con te")
		await _shoot("duello_%s" % ("vinto" if won else "perso"))
		run.queue_free()
		await _frames(3)
	SquadSelect._ask_again = false
	SquadSelect.ask_next()
	_check(SquadSelect._ask_again, "\"Cambia squadra\" dopo il duello fa richiedere la squadra")
	StoryKeeper.pending = null
	var alone: Node = DUEL.instantiate()
	add_child(alone)
	await _frames(3)
	_check((alone.get_node("BossDuel/Ui/DuelHud") as DuelHud).tells_end, "aperto da solo, il duello scrive com'è finito come prima")
	alone.queue_free()
	await _frames(2)


# --- Racconti di prova ------------------------------------------------------------------------

func _sample(won: bool, steps: int, squad: int, turn: int = 0) -> RunStory:
	var story: RunStory = RunStory.new()
	story.won = won
	story.strongholds = 5
	story.defeated = 1846 + turn * 731
	story.fell_at = "al Mulino spezzato"
	story.again_text = "Riparti con %s" % ROSTER.monsters[turn % 8].name_at(0)
	var names: PackedStringArray = PackedStringArray()
	for k: int in mini(squad, 4):
		names.append(ROSTER.monsters[(turn + k) % 8].name_at(0))
	story.add(RunStory.Step.of(RunStory.Genre.START, 0.0, "Parti con %s" % RunStory.listed(names), ROSTER.monsters[turn % 8].sprite_at(0)))
	var middle: int = steps - (2 if won else 1)
	for k: int in maxi(middle, 0):
		var step: RunStory.Step = _middle_step(k, turn)
		step.seconds = (1080.0 if won else 790.0) * (k + 1) / (middle + 1)
		story.freed += 1 if step.genre == RunStory.Genre.STRONGHOLD else 0
		story.add(step)
	story.seconds = 804.0
	if won:
		story.seconds = 1110.0
		story.boss_name = "L'ultimo domatore"
		story.boss_inside = "l'ultimo domatore"
		story.duel_rounds = 7
		story.add(_boss_step(story, "cade"))
	for k: int in squad:
		var member: RunStory.Member = RunStory.Member.new()
		member.monster = ROSTER.monsters[(turn + k) % 8]
		member.stage = (turn + k) % 3
		member.level = 22 - k * 3
		story.squad.append(member)
	story.hit(48900.0, ROSTER.monsters[turn % 8].name_at(2))
	return story


func _middle_step(k: int, turn: int) -> RunStory.Step:
	var data: MonsterData = ROSTER.monsters[(turn + k) % 8]
	match k % 5:
		0:
			var place: StrongholdData = load("res://data/zones_spike/%s.tres" % PLACES[(turn + k) % 8])
			var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.STRONGHOLD, 0.0, "%s liberat%s" % [place.display_name, place.ending()], ART.free[place.landmark])
			step.is_place = true
			step.foot = Vector2(ART.middles[place.landmark].x, ART.middles[place.landmark].y) / step.picture.get_size()
			return step
		1:
			return RunStory.Step.of(RunStory.Genre.PACT, 0.0, "Patto con %s" % data.name_at(0), data.sprite_at(0))
		2:
			var stage: int = 1 + turn % 2
			return RunStory.Step.of(RunStory.Genre.EVOLUTION, 0.0, "%s diventa %s" % [data.name_at(stage - 1), data.name_at(stage)], data.sprite_at(stage))
		3:
			var event: ZonesEventData = load("res://data/zones_spike/event_%s.tres" % ["moon", "muster", "storm", "war"][(turn + k) % 4])
			var told: RunStory.Step = RunStory.Step.of(RunStory.Genre.EVENT, 0.0, event.display_name)
			told.event = event
			return told
	var relic: RelicData = load("res://data/zones_spike/relic_%s.tres" % ["bell", "comet", "seed", "staff"][(turn + k) % 4])
	return RunStory.Step.of(RunStory.Genre.RELIC, 0.0, relic.display_name, relic.picture)


func _boss_step(story: RunStory, what: String) -> RunStory.Step:
	var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.BOSS, story.seconds, "L'ultimo domatore %s" % what, ART.lair)
	step.is_place = true
	step.foot = Vector2(ART.lair_middle.x, ART.lair_middle.y) / ART.lair.get_size()
	return step


func _lost_to_boss() -> RunStory:
	var story: RunStory = _sample(true, 9, 4, 3)
	story.won = false
	story.steps[-1].text = "L'ultimo domatore ti ferma"
	return story


# Dieci minuti nell'arena: niente luoghi, tre élite e due patti.
func _arena() -> RunStory:
	var story: RunStory = _sample(false, 1, 3, 2)
	story.strongholds = 0
	story.elites = 3
	story.fell_at = ""
	story.squad_down = true
	story.again_text = "Riparti con la stessa squadra"
	story.seconds = 431.0
	for k: int in 3:
		var data: MonsterData = ROSTER.monsters[k * 2 + 1]
		story.add(RunStory.Step.of(RunStory.Genre.ELITE, 120.0 * (k + 1), "Élite battuto: %s" % data.name_at(2), data.sprite_at(2)))
		if k < 2:
			story.add(RunStory.Step.of(RunStory.Genre.PACT, 120.0 * (k + 1) + 6.0, "Patto con %s" % data.name_at(0), data.sprite_at(0)))
	return story


# --- Foto e filmato ---------------------------------------------------------------------------

func _photos() -> void:
	for one: Array in [["persa", _sample(false, 6, 4)], ["vinta", _sample(true, 11, 4)], ["persa_subito", _sample(false, 1, 3, 5)], ["vinta_presto", _sample(true, 3, 3, 1)],
			["arena", _arena()], ["persa_dal_boss", _lost_to_boss()], ["vinta_in_sei", _sample(true, 14, 6, 4)], ["persa_lunga", _sample(false, 13, 5, 6)]]:
		_open(one[1])
		await _frames(1)
		_screen.finish()
		await _frames(70)
		await _shoot(one[0])
	for won: bool in [true, false]:
		var kept: RunStory = _sample(won, 8, 4, 2)
		kept.kept = _some(1 if won else 3)
		_open(kept)
		await _frames(1)
		_screen.finish()
		await _frames(70)
		await _shoot("restano_%s" % ("vinta" if won else "persa"))
	_open(_sample(true, 11, 4))
	await _frames(110)
	await _shoot("vinta_a_meta")
	_drop()


func _tour() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	for story: RunStory in [_sample(false, 6, 4), _sample(true, 11, 4)]:
		_open(story)
		await _frames(270)
		await _key(KEY_S)
		await _frames(40)
	get_tree().quit()


func _shoot(named: String) -> void:
	if _shots.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	for n: int in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ---------------------------------------------------------------------------------

func _open(story: RunStory) -> void:
	_drop()
	_screen = SCREEN.instantiate()
	_screen.again_wanted.connect(func() -> void: _again += 1)
	_screen.change_wanted.connect(func() -> void: _change += 1)
	_screen.title_wanted.connect(func() -> void: _title += 1)
	add_child(_screen)
	_screen.on_story_told(story)


func _drop() -> void:
	if _screen != null:
		_screen.queue_free()
		_screen = null


# Una partita vera, coi tasti: i primi tre mostri del roster, o il primo e chi si offre.
func _start(scene: PackedScene, offered: bool) -> Node:
	SquadSelect.ask_next()
	SquadSelect._remembered = PackedInt32Array()
	var game: Node = scene.instantiate()
	if offered:
		(game.get_node("SquadSelect") as ZonesSquadSelect).offers = false
	add_child(game)
	await _frames(8)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(12)
	return game


func _page_says(end: EndScreen, text: String) -> bool:
	return end.page().written().any(func(one: Array) -> bool: return (one[0] as String).contains(text))


func _mouse(at: Vector2, click: bool) -> void:
	var event: InputEventMouse
	if click:
		var press: InputEventMouseButton = InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		event = press
	else:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.relative = Vector2(4.0, 0.0)
		event = motion
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await _frames(3)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _check(good: bool, what: String, detail: String = "") -> void:
	_checks += 1
	_failed += 0 if good else 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])

class_name BurstCameraTest
extends LinkFocusTest
## Prova della raffica da guardare (scenes/tests/test_burst_camera.tscn), nella
## partita vera (Davide, 2026-12-23: "la telecamera a volte rimane sul mostro anche
## se la mossa castata è lontana", "durante la raffica non dovrebbe arrivare il
## level up"). Controlla che ogni mossa, mirata più lontano che può, cada con la
## camera già lì e ci resti; e che carte, evoluzione e boss aspettino che Focus,
## raffica e All-Out siano finiti e la camera tornata. Opzioni, dopo "--":
##   --quit-at-end    fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=screens   solo le schermate che aspettano; --only=camera solo le mosse
##   --part=k/n       solo la parte k (da 1) di n delle mosse
##   --list           scrive una riga per mossa
## Va lanciata con --fixed-fps 60. Senza opzioni si gioca come sempre.

const MOVES_BY_CHANCE: PackedStringArray = ["lightning/thunderhead", "water/downpour", "earth/crystal_shower", "metal/crystal_shower", "signatures/stormcatcher"]
## Il pezzo di schermo dove un colpo si vede: tra le bande nere, non sul bordo.
const SEEN: Rect2 = Rect2(0.05, 0.12, 0.9, 0.78)
## Quanti secondi veri deve restare inquadrato, dopo che è caduto.
const SEEN_SECONDS: float = 0.5
## Le mosse provate con Overclock: un colpo subito e uno che salta.
const TWICE: PackedStringArray = ["lightning/skybolt", "earth/boulder_toss", "air/downdraft"]
## Due tocchi più vicini di così (secondi) sono lo stesso colpo che va avanti.
const DRAGS: float = 0.1
const TURNS: PackedFloat32Array = [0.0, 700.0, -900.0]  # quanto si gira col mouse

var _rig: CameraRig
var _real: float = 0.0
## La mossa che si guarda: move, launch (quando è partita), points (dove cade)
## e, per ognuno, t, first (sullo schermo appena caduto), seen (secondi).
var _watched: Dictionary = {}
## La mossa che si guarda parte due volte, come dopo Overclock.
var _twice: bool = false


func _ready() -> void:
	process_priority = 200
	_game = GAME.instantiate()
	_listen_to(_game.get_node("Horde"))
	turn_on(_game, CONFIG)
	add_child(_game)
	if _option("--quit-at-end") != "":
		_run.call_deferred()


func _option(named: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == named:
			return "sì"
		if arg.begins_with(named + "="):
			return arg.trim_prefix(named + "=")
	return ""


func _process(delta: float) -> void:
	super(delta)
	_real += delta
	if _watched.is_empty():
		return
	for hit: Dictionary in _watched.points + _watched.get("again", []):
		var at: Vector2 = _on_screen(hit.at)
		if hit.first == Vector2.INF:
			hit.first = at
		if SEEN.has_point(at):
			hit.seen += delta


func _on_screen(at: Vector2) -> Vector2:
	return _rig.unproject_position(TerrainData.ground(_aim.terrain, at)) / _rig.get_viewport().get_visible_rect().size


func _run() -> void:
	await _prepare(FOUR_KEYS)
	_meet()
	_rig = _game.get_node("CameraRig")
	print("La raffica da guardare")
	var only: String = _option("--only")
	var expected: int = 0
	if only != "screens":
		var saved: Array = _game.get_node("EvolutionSystem").get_incoming_connections()
		_no_evolution()
		await _check_moves()
		for link: Dictionary in saved:
			if not (link["signal"] as Signal).is_connected(link["callable"]):
				(link["signal"] as Signal).connect(link["callable"])
		expected += 5
	if only != "camera":
		await _check_screens()
		expected += 9
	_finish("La raffica da guardare", expected)


# --- La camera ---------------------------------------------------------------------

func _check_moves() -> void:
	_time.config.focus_max = 1000.0
	_time.config.focus_regen_per_second = 0.0
	_rng.seed = 5
	_horde.connect("shot_struck", func(shot: LinkShot, who: PackedInt32Array) -> void:
		if _watched.is_empty() or who.is_empty() or _squad._technique_sources[_squad._techniques.find(shot.technique)] != _watched.move:
			return
		var center: Vector2 = Vector2.ZERO
		for i: int in who:
			center += _horde._pos[i]
		_watch_point(center / who.size()))
	var moves: Array[TechniqueData] = _catalog()
	for file: String in MOVES_BY_CHANCE:
		if ResourceLoader.exists("res://data/moves/%s.tres" % file):
			moves.append(load("res://data/moves/%s.tres" % file))
	moves = moves.filter(func(move: TechniqueData) -> bool: return move != FLARE)
	var part: PackedStringArray = _option("--part").split("/")
	if part.size() == 2:
		var share: int = int(part[1])
		var mine: Array[TechniqueData] = []
		for k: int in moves.size():
			if k % share == int(part[0]) - 1:
				mine.append(moves[k])
		moves = mine
	var off: PackedStringArray = PackedStringArray()
	var short: PackedStringArray = PackedStringArray()
	var slow: PackedStringArray = PackedStringArray()
	var hits: int = 0
	for n: int in moves.size():
		var move: TechniqueData = moves[n]
		_rig.on_looked(Vector2(TURNS[n % TURNS.size()], 0.0))
		# Una volta su due è l'ultima della raffica.
		await _watch(move, n % 2 == 1)
		var title: String = move.resource_path.get_file().get_basename()
		for hit: Dictionary in _watched.points:
			hits += 1
			if not SEEN.has_point(hit.first):
				off.append("%s %s" % [title, hit.first.snapped(Vector2.ONE * 0.01)])
			elif hit.seen < SEEN_SECONDS:
				short.append("%s %.2f s" % [title, hit.seen])
			if _option("--list") != "":
				print("  %-18s schermo %s, visto per %.2f s" % [title, hit.first.snapped(Vector2.ONE * 0.01), hit.seen])
		if _watched.wait > _time.config.windup_seconds + _rig.config.travel_seconds + 0.1:
			slow.append("%s %.2f s" % [title, _watched.wait])
		_watched = {}
	_check(hits >= moves.size() / 2, "%d mosse mirate lontano, %d colpi guardati" % [moves.size(), hits])
	_check(off.is_empty(), "ogni colpo cade con la camera già lì", off)
	_check(short.is_empty(), "e resta inquadrato almeno %.1f s" % SEEN_SECONDS, short)
	_check(slow.is_empty(), "la carica si allunga solo del viaggio della camera", slow)
	await _check_second()


# Overclock: la mossa dopo parte due volte, e anche la seconda si deve vedere, prima o ultima della raffica.
func _check_second() -> void:
	var short: PackedStringArray = PackedStringArray()
	for file: String in TWICE:
		for last: bool in [false, true]:
			_rng.seed = 7
			_twice = true
			await _watch(load("res://data/moves/%s.tres" % file), last)
			var again: Array = _watched.again
			if again.size() != 1 or not SEEN.has_point(again[0].first) or again[0].seen < SEEN_SECONDS:
				short.append("%s %s: %s" % [file, "ultima" if last else "prima", again])
			_watched = {}
	_check(short.is_empty(), "con Overclock si vede anche la seconda volta", short)


func _watch_point(at: Vector2) -> void:
	# Chi trascina (Grapple) tocca a ogni fotogramma: è un colpo solo, che si sposta.
	var before: Dictionary = {} if _watched.points.is_empty() else _watched.points[-1]
	if not before.is_empty() and _real - before.touched < DRAGS:
		before.at = at
		before.touched = _real
		return
	_watched.points.append({at = at, first = Vector2.INF, seen = 0.0, touched = _real})


# Una raffica di due mosse: move, lontano, e Flare dall'altra parte.
func _watch(move: TechniqueData, last: bool) -> void:
	_give(0, [move])
	_give(1, [FLARE])
	await _open()
	await _frames(20)
	var home: Vector2 = _squad._world_positions[0]
	var away: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
	var live: TechniqueData = _live(move)
	var target: Vector2 = home + away * maxf(live.attack_range - 0.3, 0.0)
	_enemies(_ring(target, 5, 0.6) + _ring(home + away * maxf(live.attack_range * 0.8, 1.5), 3, 0.4))
	_watched = {move = move, points = [], again = [], wait = 0.0}
	var started: Callable = func(active: bool) -> void:
		if active:
			_watched.up = _real
	_time.windup_changed.connect(started)
	var order: Array = [FLARE, move] if last else [move, FLARE]
	for queued: TechniqueData in order:
		var slot: int = _slot(queued)
		var a: Vector2 = target if queued == move else home - away * 3.0
		var b: Vector2 = a
		match queued.shape:
			TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
				a = home
				b = home + away * live.attack_range
			TechniqueData.Shape.NO_AIM:
				a = home
				b = home
		_aim.technique_confirmed.emit(slot, a, b)
	var charged: Callable = func(slot: int, _t: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
		if _twice and _squad._technique_sources[slot] == move:
			_squad._overclock_charges = 1
			_squad._overclock_left = 5.0
			_squad._overclock_share = 0.5
	_squad.next_shot_aimed.connect(charged)
	var repeated: Callable = func(_slot: int, _t: TechniqueData, _o: Vector2, at: Vector2, _b: Vector2, _share: float) -> void:
		if _twice:
			_watched.again.append({at = at, first = Vector2.INF, seen = 0.0})
	_squad.technique_repeated.connect(repeated)
	_time._set_focus_active(false)
	_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 2)
	# Fino a quando la camera torna: conta anche quanto si guarda l'ultimo.
	await _until(func() -> bool: return _rig.mode() == CameraRig.Mode.CLASSIC)
	_time.windup_changed.disconnect(started)
	_squad.next_shot_aimed.disconnect(charged)
	_squad.technique_repeated.disconnect(repeated)
	_twice = false


func _on_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	super(slot, technique, origin, a, b)
	if not _watched.is_empty() and _squad._technique_sources[slot] == _watched.move:
		_watched.wait = _real - _watched.get("up", _real)


# --- Le schermate che aspettano -------------------------------------------------------

func _check_screens() -> void:
	var progression: ProgressionSystem = _game.get_node("ProgressionSystem")
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var run: RunSystem = _game.get_node("RunSystem")
	var opened: Array[String] = []
	progression.level_up_changed.connect(func(active: bool) -> void:
		if active:
			opened.append("carte"))
	evolution.evolution_changed.connect(func(active: bool) -> void:
		if active:
			opened.append("evoluzione"))
	run.boss_requested.connect(func(_elapsed: float) -> void: opened.append("boss"))
	var level_up: Callable = func() -> void: progression._gain(progression._needed())
	var moves: MovesSystem = _game.get_node("MovesSystem")
	# Sceglie quello che c'è da scegliere, comprese le mosse proposte dopo le carte.
	var close: Callable = func() -> void:
		await _frames(5)
		if progression._choosing:
			progression.on_card_picked(0)
		await _frames(5)
		if evolution._current >= 0:
			evolution.on_confirmed()
		await _frames(5)
		while _time._learning:
			moves.on_refuse_chosen()
			await _frames(5)
		opened.clear()
		await _frames(60)
	_give(0, [FLARE])
	_give(1, [POWDER_KEG])
	_enemies(_ring(_at(6.0), 4))
	# Fuori dal Focus si aprono subito, come sempre.
	level_up.call()
	_check(opened == ["carte"], "fuori dal Focus le carte si aprono subito", opened)
	await close.call()
	# Nel Focus, e chiuso senza niente in coda.
	_time._set_focus_active(true)
	level_up.call()
	await _frames(40)
	var early: Array = opened.duplicate()
	_time._set_focus_active(false)
	var came: bool = await _until(func() -> bool: return not opened.is_empty())
	_check(early.is_empty() and came, "nel Focus aspettano, e arrivano quando si chiude", early)
	await close.call()
	# In ogni momento della raffica: presentazione, carica, primo colpo, miccia
	# dell'ultimo, e quando l'ultimo è caduto.
	for moment: String in ["presentazione", "carica", "colpo", "miccia", "finale"]:
		var landed: Array[int] = [0]
		var count: Callable = func(_s: int, _t: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void: landed[0] += 1
		_time.shot_landed.connect(count)
		await _queue_two()
		var ready: Callable = {
			presentazione = func() -> bool: return _time._cut_in_left > 0.0,
			carica = func() -> bool: return _time._windup_left > 0.0,
			colpo = func() -> bool: return landed[0] == 1,
			miccia = func() -> bool: return _launches.size() == 2 and landed[0] == 1,
			finale = func() -> bool: return landed[0] == 2,
		}[moment]
		var arrived: bool = await _until(ready)
		level_up.call()
		if moment == "finale":
			evolution._pending.append([0, "prova"])
		var state: Array = []
		var seen: bool = await _until(func() -> bool:
			if opened.is_empty():
				state = [landed[0], _rig.mode() == CameraRig.Mode.CLASSIC, _time._burst_lock]
			return not opened.is_empty())
		state = [landed[0], _rig.mode() == CameraRig.Mode.CLASSIC, _time._burst_lock]
		_check(arrived and seen and state == [2, true, false] and opened[0] == "carte", "level-up durante la raffica (%s): le carte arrivano a raffica finita" % moment, [state, opened])
		_time.shot_landed.disconnect(count)
		await close.call()
	# L'All-Out: carte dopo il colpo.
	var hit: Array[bool] = [false]
	_all_out.all_out_hit.connect(func() -> void: hit[0] = true)
	_all_out.charge = _all_out.config.charge_max
	_all_out._launch()
	level_up.call()
	came = await _until(func() -> bool: return not opened.is_empty())
	_check(came and hit[0], "nell'All-Out le carte aspettano che abbia colpito", opened)
	await close.call()
	# Il tempo scade in mezzo alla raffica: il boss aspetta (per ultimo: chiude tutto).
	run.process_mode = Node.PROCESS_MODE_INHERIT
	await _queue_two()
	run._elapsed = run._duration
	var away: Array[bool] = [false]
	came = await _until(func() -> bool:
		if opened.is_empty() and _rig.mode() == CameraRig.Mode.BURST:
			away[0] = true
		return opened.has("boss"))
	_check(came and away[0] and _launches.size() == 2 and _rig.mode() == CameraRig.Mode.CLASSIC, "il tempo scade durante la raffica: il boss arriva dopo", opened)


# Flare e poi Powder Keg (la miccia dura un secondo), con la presentazione vera.
func _queue_two() -> void:
	await _open()
	await _frames(10)
	for move: TechniqueData in [FLARE, POWDER_KEG]:
		_aim.technique_confirmed.emit(_slot(move), _at(6.0), _at(6.0))
	_time._set_focus_active(false)

extends Node
## Prova della scena dell'evoluzione (scenes/tests/test_evolution_scene.tscn; progetto in
## docs/superpowers/specs/2026-12-28-scena-evoluzione-design.md): la partita vera, col furetto al primo posto.
## Dopo --: --quit-at-end; --in=arena|moor|canyon dove (di norma l'arena); --only=<gruppi separati da virgola>
## fra tempi, luce, salto, tenuto, fila, casi, avanzi, mossa, sella (solo moor), coperto, interrotta, uguale, vista;
## con lo schermo finto --shots=<cartella> fotografa ogni momento dei due stadi (--stage=1|2 uno solo,
## --line=furetto|talpa|lumaca|tartaruga|medusa|colibri|lemure|tasso chi evolve (di norma il furetto), --few solo sei momenti, --mounted in sella, --hour=2 di notte) e --tour gira il filmato (con --write-movie).

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/main.tscn", "moor": "res://scenes/moor.tscn", "canyon": "res://scenes/tests/test_canyon_game.tscn"}
## Le linee che hanno la scena. Una nuova va aggiunta qui.
const LINES: Dictionary[String, String] = {"furetto": "furetto_mascherato", "talpa": "talpa_geode", "lumaca": "lumaca_felce", "tartaruga": "tartaruga_cyborg", "medusa": "medusa_ciclope", "colibri": "colibri_vortice", "lemure": "lemure", "tasso": "tasso_occhi", "falena": "falena", "scarabeo": "scarabeo", "barracuda": "barracuda", "sfinge": "sfinge", "squalo": "squalo", "lombrico": "lombrico", "coniglio": "coniglio", "leone": "leone", "agnello": "agnello", "scorpione": "scorpione", "pipistrello": "pipistrello", "axolotl": "axolotl", "cavalluccio": "cavalluccio", "cervo": "cervo", "scoiattolo": "scoiattolo", "clamidosauro": "clamidosauro", "elefante": "elefante", "pescepalla": "pescepalla", "upupa": "upupa", "formica": "formica", "cuculo": "cuculo", "martin": "martin", "istrice": "istrice", "lucciola": "lucciola", "ghepardo": "ghepardo", "rana": "rana", "gipeto": "gipeto", "bruco": "bruco", "grillo": "grillo", "canocchia": "canocchia", "casuario": "casuario", "diavolo": "diavolo", "cactus": "cactus", "calamaro": "calamaro", "rana_pescatrice": "rana_pescatrice", "chitone": "chitone", "vespa": "vespa", "planaria": "planaria", "fregata": "fregata", "ragno": "ragno", "megattera": "megattera", "granchio": "granchio", "ratto_canguro": "ratto_canguro", "serpente": "serpente", "geco": "geco", "stella_canestro": "stella_canestro"}
const STEP: float = 1.0 / 60.0
const WHO: int = 0

var _main: Node
var _where: String = "arena"
var _line: String = "furetto"
var _only: PackedStringArray = PackedStringArray()
var _shots: String = ""
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()

var _tamer: Tamer
var _squad: Squad
var _time: Node
var _horde: Horde
var _camera: CameraRig
var _health: MonsterHealth
var _evolution: EvolutionSystem
var _scene: EvolutionScene
var _view: EvolutionView
var _screen: EvolutionScreen

var _offers: int = 0
var _plain: int = 0
var _picked: int = 0


func _ready() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			_where = arg.get_slice("=", 1)
		elif arg.begins_with("--line="):
			_line = arg.get_slice("=", 1)
		elif arg.begins_with("--only="):
			_only = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--shots="):
			_shots = arg.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	await _open()
	if _has("--tour"):
		await _film()
	elif not _shots.is_empty():
		await _shoot()
	else:
		for group: Array in [["tempi", _timing_checks], ["luce", _glow_checks], ["salto", _skip_checks], ["tenuto", _held_checks], ["fila", _row_checks], ["casi", _case_checks], ["avanzi", _light_checks],
				["sella", _saddle_checks], ["coperto", _cover_checks], ["uguale", _same_checks], ["vista", _view_checks], ["mossa", _learn_checks], ["interrotta", _broken_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("SCENA DELL'EVOLUZIONE (%s): %d controlli, %d sbagliati" % [_where, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- La partita ---

func _open() -> void:
	seed(7)
	_main = (load(SCENES[_where]) as PackedScene).instantiate()
	if _where == "moor":
		(_main.get_node(^"SquadSelect") as ZonesSquadSelect).offers = false
		var draw: ZonesDraw = _main.get_node(^"ZonesDraw") as ZonesDraw
		draw.code = "PROVA2"
		draw.with_events = false
		draw.with_storm = false
		draw.with_quarter = false
	add_child(_main)
	_tamer = _main.get_node(^"Tamer") as Tamer
	_squad = _main.get_node(^"Squad") as Squad
	_time = _main.get_node(^"TimeSystem")
	_horde = _main.get_node(^"Horde") as Horde
	_camera = _main.get_node(^"CameraRig") as CameraRig
	_health = _main.get_node(^"MonsterHealth") as MonsterHealth
	_evolution = _main.get_node(^"EvolutionSystem") as EvolutionSystem
	_scene = _main.get_node(^"EvolutionScene") as EvolutionScene
	_view = _main.get_node(^"EvolutionView") as EvolutionView
	_screen = _main.get_node(^"EvolutionScreen") as EvolutionScreen
	_scene.evolution_passed.connect(func(_m: int, _d: MonsterData, _f: int, _t: int, _h: String) -> void: _offers += 1)
	_scene.offered_plain.connect(func(_m: int, _d: MonsterData, _f: int, _t: int, _h: String) -> void: _plain += 1)
	_screen.path_picked.connect(func(_index: int) -> void: _picked += 1)
	# Si disegna solo quello che serve; vuole --fixed-fps (e niente particelle del motore).
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(code)
	await _frames(20)
	var star: MonsterData = _monster(_line)
	var there: int = _squad.monsters.find(star)
	if there > 0:
		_squad.replace_monster(there, load("res://data/monsters/lemure.tres") as MonsterData, 1, null)
	if there != WHO:
		_squad.replace_monster(WHO, star, 1, null)
	for i: int in _squad.monsters.size():
		_squad._arrive(i, Vector2.INF)
	if _shots.is_empty() and not _has("--tour"):
		_empty()
	await _frames(30)


func _monster(line: String) -> MonsterData:
	return load("res://data/monsters/%s.tres" % LINES[line]) as MonsterData


# Niente nemici: se no un livello salito ferma il gioco a metà di un controllo.
func _empty() -> void:
	if _where == "moor":
		(_main.get_node(^"ZonesWar") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_horde._count = 0
	_horde.process_mode = Node.PROCESS_MODE_DISABLED


# Il mostro torna allo stadio chiesto, per rifare un'evoluzione.
func _back_to(stage: int, who: int = WHO) -> void:
	_squad.set_stage(who, stage)
	_evolution._stage[who] = stage
	_evolution._pending.clear()


# Fa evolvere il mostro who e aspetta che la scena, o la schermata, cominci.
func _evolve(who: int = WHO) -> void:
	_evolution.on_stage_gifted(who)
	var left: int = 240
	while _evolution._current < 0 and left > 0:
		left -= 1
		await get_tree().process_frame
	if _scene._waits:
		await _frames(4)
		await _refuse_moves()


# Chi evolvendo impara anche una mossa (talpa, tartaruga) la rifiuta, se no la scena dopo aspetterebbe quella.
func _refuse_moves() -> void:
	var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	var tries: int = 0
	while learn.shown_page() != "" and not _scene.is_playing() and tries < 8:
		tries += 1
		await _key(KEY_3)
		await _frames(30)


# Aspetta la schermata (o la fine del tempo).
func _until_screen(seconds: float = 9.0) -> float:
	var passed: float = 0.0
	while _screen.shown_page() == "" and passed < seconds:
		passed += STEP
		await get_tree().process_frame
	return passed


# Sceglie la prima strada (e, se la firma non entra, "Tieni queste").
func _confirm() -> void:
	await _frames(30)
	var tries: int = 0
	while _evolution._current >= 0 and not _scene.is_playing() and tries < 6:
		tries += 1
		await _key(KEY_1)
		await _frames(30)
	await _frames(6)
	await _refuse_moves()


# --- Controlli ---

func _timing_checks() -> void:
	for to_stage: int in [1, 2] as Array[int]:
		_back_to(to_stage - 1)
		var phases: PackedInt32Array = PackedInt32Array()
		var tell: Callable = func(phase: EvolutionTiming.Phase, _at: float, _delta: float) -> void:
			if phases.is_empty() or phases[-1] != phase:
				phases.append(phase)
		_scene.scene_moved.connect(tell)
		var wanted: float = _scene.config.timing_for(to_stage).total()
		await _evolve()
		_check("verso lo stadio %d parte la scena, a gioco fermo, senza schermata" % (to_stage + 1), _scene.is_playing() and _time.sim_speed == 0.0 and _screen.shown_page() == "")
		_check("al posto del mostro c'è la controfigura", _view.has_actor() and _view.shows_old() and not _squad._views[WHO].visible)
		var passed: float = await _until_screen()
		_scene.scene_moved.disconnect(tell)
		_check("dura quanto deve (%.1f s)" % wanted, absf(passed - wanted) < 0.12, "%.2f" % passed)
		_check("passa da tutti e sei i momenti, in ordine", phases == PackedInt32Array([0, 1, 2, 3, 4, 5]), str(phases))
		_check("poi si apre la scelta della strada, e il corpo nuovo resta in piedi", _screen.shown_page() in ["strada", "continua"] and _view.shows_new() and not _scene.is_playing())
		_check("il mostro non è ancora cambiato", _squad._stage[WHO] == to_stage - 1)
		await _confirm()
		_check("confermato, torna il mostro vero allo stadio nuovo, e la controfigura non c'è più", _squad._stage[WHO] == to_stage and _squad._views[WHO].visible and not _view.has_actor() and _time.sim_speed > 0.0)


# Diventa tutto luce, la sagoma cambia davvero, alla fine il corpo nuovo è nei suoi colori e della sua misura,
# non resta niente, e non pesa.
func _glow_checks() -> void:
	for to_stage: int in [1, 2] as Array[int]:
		_back_to(to_stage - 1)
		await _frames(20)
		# Solo Scavino si sposta sotto terra.
		var ground: bool = _line == "talpa" and to_stage == 2
		if ground:
			_squad._set_underground(WHO, true, _squad._world_positions[WHO])
		await _evolve()
		if ground:
			_check("era sotto terra: affiora e la scena si gioca", _scene.is_playing() and _squad._underground[WHO] == 0)
		var light: EvolutionLight = _view._light
		var timing: EvolutionTiming = _scene._cast.timing
		var body: RigBody = _view._new
		var size: Vector3 = body.scale
		var seen: Array[bool] = []
		var dull: int = 0
		var costs: Array[float] = []
		var heard: Array[SoundData] = []
		var hear: Callable = func(sound: SoundData) -> void: heard.append(sound)
		_scene.sound_wanted.connect(hear)
		while _scene.is_playing():
			var phase: int = _scene._phase
			var began: int = Time.get_ticks_usec()
			light.step(phase, _scene._clock - _scene._begins[phase], (_scene._clock - _scene._begins[phase]) / timing.lengths()[phase], 0.0)
			costs.append((Time.get_ticks_usec() - began) / 1000.0)
			if phase == EvolutionTiming.Phase.CHANGE:
				if seen.is_empty() or seen[-1] != light.shows_new():
					seen.append(light.shows_new())
				if light._old_skin.get_shader_parameter(&"lit") != 1.0 or light._new_skin.get_shader_parameter(&"lit") != 1.0:
					dull += 1
			await get_tree().process_frame
		_scene.sound_wanted.disconnect(hear)
		_check("stadio %d: nel cambio è solo luce, e le sagome si danno il cambio fino a quella nuova" % (to_stage + 1), dull == 0 and seen.size() == timing.beats.size() + 1 and seen[-1], "%s, %d" % [seen, dull])
		var notes: PackedInt32Array = PackedInt32Array()
		for sound: SoundData in heard:
			if _scene.config.notes.has(sound):
				notes.append(_scene.config.notes.find(sound))
		var rising: bool = notes.size() == timing.beats.size()
		for k: int in range(1, notes.size()):
			rising = rising and notes[k] > notes[k - 1]
		_check("stadio %d: una nota a ogni cambio, sempre più alte" % (to_stage + 1), rising, str(notes))
		_check("stadio %d: finita, si vede solo il corpo nuovo, nei suoi colori e della sua misura" % (to_stage + 1), not light.visible and not _view.shows_old() and _view.shows_new() and body.scale.is_equal_approx(size) and body.position == Vector3.ZERO and light._new_skin.get_shader_parameter(&"lit") == 0.0)
		# Il terzo più lento: con la macchina carica un passo ogni tanto aspetta 4 millesimi il suo turno.
		costs.sort()
		var dearest: float = costs[-3] if costs.size() > 2 else INF
		_check("stadio %d: un passo costa meno di 2 millesimi" % (to_stage + 1), dearest < 2.0, "%.2f ms" % dearest)
		await _confirm()


func _skip_checks() -> void:
	for click: bool in [false, true] as Array[bool]:
		_back_to(0)
		var picked: int = _picked
		await _evolve()
		await _frames(6)
		await _press(click)
		_check("%s nel primo terzo di secondo non la salta" % ("il clic" if click else "Invio"), _scene.is_playing())
		await _frames(24)
		await _press(click)
		_check("poi sì, e si apre la schermata", not _scene.is_playing() and _screen.shown_page() in ["strada", "continua"], _screen.shown_page())
		await _frames(40)
		_check("quel tasto non ha scelto niente", _picked == picked and _evolution._current == WHO)
		await _confirm()
	_back_to(0)
	await _evolve()
	await _frames(40)
	for code: Key in [KEY_W, KEY_1, KEY_SPACE, KEY_ESCAPE, KEY_R] as Array[Key]:
		if not InputMap.event_is_action(_event(code), &"ui_accept"):
			await _key(code)
	_check("gli altri tasti non la saltano e non arrivano al gioco", _scene.is_playing() and _evolution._current == WHO)
	await _press(false)
	await _confirm()


func _held_checks() -> void:
	_back_to(0)
	var picked: int = _picked
	await _evolve()
	# Invio premuto da prima: arrivano solo le ripetizioni.
	for n: int in 90:
		var again: InputEventKey = _event(KEY_ENTER)
		again.echo = true
		Input.parse_input_event(again)
		await get_tree().process_frame
	_check("Invio tenuto premuto non la salta", _scene.is_playing())
	await _until_screen()
	for n: int in 60:
		var again: InputEventKey = _event(KEY_ENTER)
		again.echo = true
		Input.parse_input_event(again)
		await get_tree().process_frame
	_check("e non sceglie la strada", _picked == picked and _evolution._current == WHO)
	await _confirm()


func _row_checks() -> void:
	_back_to(0)
	_evolution._pending.append([WHO, "prova"])
	await _evolve()
	await _until_screen()
	_evolution._pending.append([WHO, "prova"])
	await _confirm()
	var waited: int = 0
	while not _scene.is_playing() and waited < 200:
		waited += 1
		await get_tree().process_frame
	_check("due evoluzioni di fila: dopo la prima scelta comincia la seconda scena", _scene.is_playing() and _scene._cast.to_stage == 2, "stadio %d" % _squad._stage[WHO])
	_check("e comincia pulita, col corpo di prima", _view.shows_old() and not _view.shows_new() and _view.shown_name() == "")
	await _until_screen()
	await _confirm()
	_check("alla fine è allo stadio 3 e si gioca", _squad._stage[WHO] == 2 and _time.sim_speed > 0.0 and not _view.has_actor())


func _case_checks() -> void:
	# Spenta.
	_back_to(0)
	_scene.plays = false
	await _evolve()
	await _frames(2)
	_check("spenta, si apre subito la schermata", _screen.shown_page() != "" and not _view.has_actor())
	_scene.plays = true
	await _confirm()
	# A terra.
	_back_to(0)
	_health.on_monster_hit(WHO, 99999.0, null) if _health.has_method(&"on_monster_hit") else _squad.on_monster_knocked_out(WHO)
	if not _squad._is_down(WHO):
		_squad.on_monster_knocked_out(WHO)
	await _frames(4)
	await _evolve()
	await _frames(2)
	_check("a terra: solo la schermata", _squad._is_down(WHO) and _screen.shown_page() != "" and not _view.has_actor())
	await _confirm()
	_squad.on_monster_revived(WHO, false)
	await _frames(60)
	# In riserva.
	_back_to(0)
	var team: PackedInt32Array = _squad._team.duplicate()
	var away: PackedInt32Array = PackedInt32Array()
	for i: int in range(1, _squad.monsters.size()):
		away.append(i)
	_squad._team = away
	_evolution._field = PackedInt32Array()
	await _evolve()
	await _frames(2)
	_check("in riserva: solo la schermata", _screen.shown_page() != "" and not _view.has_actor())
	await _confirm()
	_squad._team = team
	await _frames(10)
	# Due stadi in una volta.
	_back_to(0)
	_evolution.on_stage_ensured(WHO, 2, "patto")
	while _evolution._current < 0:
		await get_tree().process_frame
	_check("due stadi insieme: una scena sola, quella dello stadio 3", _scene.is_playing() and _scene._cast.to_stage == 2 and _scene._cast.from_stage == 0)
	var passed: float = await _until_screen()
	_check("coi suoi tempi", absf(passed - _scene.config.third.total()) < 0.12, "%.2f" % passed)
	await _confirm()
	_check("e poi si gioca", _squad._stage[WHO] == 2 and _time.sim_speed > 0.0)


# Al livello 5 il furetto evolve e impara anche una mossa: prima quella, poi la scena.
func _learn_checks() -> void:
	_back_to(0)
	var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	var both: int = 0
	for n: int in 12:
		if _evolution._current >= 0:
			break
		await _level_key()
		await _frames(4)
	await _frames(4)
	_check("al livello 5 si apre la mossa da imparare, e la scena aspetta", learn.shown_page() != "" and _evolution._current >= 0 and not _scene.is_playing() and not _view.has_actor() and _screen.shown_page() == "")
	var tries: int = 0
	while learn.shown_page() != "" and tries < 20:
		tries += 1
		if _scene.is_playing():
			both += 1
		# Rifiuta: coi posti pieni "Impara" è spento.
		await _key(KEY_3)
		await _frames(30)
	_check("chiusa quella, comincia la scena", both == 0 and _scene.is_playing() and learn.shown_page() == "", "%d tasti, %s, %s" % [tries, learn.shown_page(), learn.shown_title()])
	await _until_screen()
	_check("poi la scelta della strada", _screen.shown_page() in ["strada", "continua"])
	await _confirm()


# Maiusc+L, il livello di prova a tutti i mostri.
func _level_key() -> void:
	var event: InputEventKey = _event(KEY_L)
	event.shift_pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame


# Una luce della partita rimasta accesa, e il boss che chiama a metà scena.
func _light_checks() -> void:
	_back_to(0)
	var volumes: VolumeEffects = _main.get_node(^"VolumeEffects") as VolumeEffects
	volumes._g_age[0] = 0.0
	volumes._g_seconds[0] = 5.0
	volumes._g_strength[0] = 1.0
	await _frames(2)
	var told: Array[int] = [0]
	var tell: Callable = func(_spots: PackedVector3Array, glows: PackedVector3Array) -> void: told[0] += 1 if glows[0] != Vector3.ZERO else 0
	await _evolve()
	volumes.lights_changed.connect(tell)
	await _frames(60)
	volumes.lights_changed.disconnect(tell)
	_check("una luce rimasta accesa non copre quella della scena", told[0] == 0, "%d volte" % told[0])
	_scene.on_boss_requested(0.0)
	_check("il boss chiama: la scena finisce, e si passa alla schermata", not _scene.is_playing())
	await _confirm()
	_back_to(0)
	await _evolve()
	await _frames(2)
	_check("e dopo non ne partono altre", _screen.shown_page() != "" and not _view.has_actor())
	_scene._boss_called = false
	await _confirm()


func _saddle_checks() -> void:
	if _where != "moor":
		return
	_back_to(0)
	var ride: ZonesRide = _main.get_node(^"ZonesRide") as ZonesRide
	await _mount(ride)
	_check("il domatore è in sella al furetto", _squad._ridden == WHO and _tamer._model.is_seated())
	var spot: Vector3 = _tamer.global_position
	var momentum: float = ride._momentum
	await _evolve()
	await _frames(10)
	_check("nella scena è in piedi lì accanto, fuori dalla luce", not _tamer._model.is_seated() and Vector2(_tamer._model.position.x, _tamer._model.position.z).length() > 0.8, str(_tamer._model.position))
	_check("ma il suo posto non cambia", _tamer.global_position.is_equal_approx(spot))
	await _until_screen()
	_check("lo slancio non è perso", absf(ride._momentum - momentum) < 0.02, "%.2f e %.2f" % [momentum, ride._momentum])
	await _confirm()
	_check("alla fine è di nuovo in sella, al suo posto", _squad._ridden == WHO and _tamer._model.is_seated() and _tamer._model.position.length() < 1.2 and _tamer.global_position.distance_to(spot) < 0.6, "%s, %s" % [_tamer._model.position, _tamer.global_position - spot])


func _cover_checks() -> void:
	# Un muro finto fra la telecamera e il mostro: gira dalla parte libera.
	_back_to(0)
	await _evolve()
	var straight: float = _scene._turn
	await _press_after(false)
	await _confirm()
	_back_to(0)
	# Dalla parte da cui l'aveva guardato: chi sta accanto al domatore si guarda già da un lato.
	var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, straight)
	var before: PackedVector3Array = _scene._solids
	var wall: Vector2 = _squad._world_positions[WHO] + toward * 2.4
	_scene.on_solids_built(PackedVector3Array([Vector3(wall.x, wall.y, 1.2)]))
	await _evolve()
	var turned: float = absf(rad_to_deg(angle_difference(deg_to_rad(straight), deg_to_rad(_scene._turn))))
	_check("con una costruzione davanti la telecamera gira", turned > 10.0, "%.0f gradi" % turned)
	var eye: Vector3 = _scene._middle() + Basis(Vector3.UP, deg_to_rad(_scene._turn)) * CameraConfig.eye_offset_for(_scene._cast.timing.tilts.x, _scene._distance_for(_scene._cast.timing.shares.x))
	_check("e da lì si vede", SightLine.hidden(eye, _scene._middle(), null, null, _scene._solids) == SightLine.hidden(eye, _scene._middle(), null, null, PackedVector3Array()))
	_scene.on_solids_built(before)
	await _until_screen()
	await _confirm()
	if _where != "canyon":
		return
	# Contro la pietra: dove si può stare accanto a una roccia, l'occhio non ci entra mai.
	var shape: MapShape = _scene.map_shape
	var lowest: float = INF
	var covered: float = 0.0
	for obstacle: MapObstacle in shape.obstacles.slice(0, 40):
		var points: PackedVector2Array = obstacle.get(&"points") if obstacle.get(&"points") != null else PackedVector2Array()
		if points.is_empty():
			continue
		var at: Vector2 = shape.nearest_free(points[0], false)
		_tamer.global_position = Vector3(at.x, _tamer.global_position.y, at.y)
		_tamer.position_changed.emit(_tamer.global_position)
		_squad._offsets[WHO] = Vector2(0.6, 0.0)
		await _frames(3)
		_back_to(0)
		await _evolve()
		if not _scene.is_playing():
			await _confirm()
			continue
		for n: int in 60:
			_scene.advance(0.05)
			if not _scene.is_playing():
				break
			var here: Vector3 = _camera.global_position
			lowest = minf(lowest, here.y - shape.roof_at(Vector2(here.x, here.z)))
		covered = maxf(covered, SightLine.hidden(_camera.global_position, _scene._middle(), _scene.terrain, shape, PackedVector3Array()) if _scene.is_playing() else 0.0)
		if _scene.is_playing():
			await _press_after(false)
		await _until_screen()
		await _confirm()
	_check("nel canyon l'occhio non entra mai nella pietra", lowest > 0.0, "al meno %.2f sopra" % lowest)


func _same_checks() -> void:
	var seen: Array = []
	for skips: bool in [false, true] as Array[bool]:
		_back_to(0)
		await _frames(60)
		var before: Array = _state()
		await _evolve()
		# I posti: da quando comincia a quando il mostro vero torna (poi il gioco riparte e chi gira, gira).
		before[1] = _state()[1]
		var back: Array = []
		var tell: Callable = func() -> void: back.append(_state()[1])
		_scene.actor_released.connect(tell)
		if skips:
			await _press_after(false)
		await _until_screen()
		await _confirm()
		_scene.actor_released.disconnect(tell)
		var after: Array = _state()
		after[1] = back[0]
		_check("%s: posti, vita, tempo e musica come prima" % ("saltata" if skips else "guardata"), _alike(before, after), "%s / %s" % [before, after])
		await _frames(150)
		var camera: Camera3D = get_viewport().get_camera_3d()
		seen.append([camera.fov, camera.rotation_degrees, _camera._distance])
	_check("la telecamera torna uguale nei due modi, con la sua lente", absf(seen[0][0] - seen[1][0]) < 0.05 and (seen[0][1] as Vector3).distance_to(seen[1][1]) < 0.2 and absf(seen[0][2] - seen[1][2]) < 0.1 and absf(seen[0][0] - _camera.config.fov_degrees) < 0.05, str(seen))
	var hidden: PackedStringArray = PackedStringArray()
	for named: String in ["MonsterBars", "TargetMarks", "AttackEffects", "VolumeEffects", "Projectiles", "HitEffects", "Pickups", "BrambleView", "BarrierView", "Summons", "LinkView"]:
		var node: Node = _main.get_node(NodePath(named))
		if node.get(&"visible") == false:
			hidden.append(named)
	_check("tutto quello che si era nascosto è tornato", hidden.is_empty(), ", ".join(hidden))


func _view_checks() -> void:
	var view: Rect2 = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for to_stage: int in [1, 2] as Array[int]:
		_back_to(to_stage - 1)
		await _evolve()
		var worst: float = 0.0
		var when: String = ""
		var smallest: float = INF
		var named: String = ""
		while _scene.is_playing():
			var box: Rect2 = _view.figure_on_screen()
			if _scene._clock > _scene._cast.timing.descend:
				var out: float = maxf(maxf(view.position.x - box.position.x, box.end.x - view.end.x), maxf(view.position.y - box.position.y, box.end.y - view.end.y))
				if out > worst:
					worst = out
					when = "%.2f s" % _scene._clock
				smallest = minf(smallest, box.size.y)
			if _view.shown_name() != "":
				named = _view.shown_name()
			await get_tree().process_frame
		_check("stadio %d: il mostro sta sempre tutto nello schermo" % (to_stage + 1), worst <= 0.0, "%.0f pixel fuori a %s" % [worst, when])
		_check("e si vede bene (alto almeno 150 pixel)", smallest > 150.0, "%.0f" % smallest)
		_check("si legge il nome nuovo", named == _squad.monsters[WHO].name_at(to_stage), named)
		await _confirm()


func _broken_checks() -> void:
	_back_to(0)
	await _evolve()
	await _frames(50)
	_main.queue_free()
	await _frames(3)
	await _open()
	_check("la partita ricomincia a metà della scena: niente resta nascosto, il cursore torna", _squad._views[WHO].visible and not _view.has_actor() and not _scene.is_playing() and _time.sim_speed > 0.0)


# Quello che non deve cambiare.
func _state() -> Array:
	var places: PackedVector2Array = PackedVector2Array()
	for i: int in _squad.monsters.size():
		places.append(_squad._world_positions[i])
	return [Vector2(_tamer.global_position.x, _tamer.global_position.z), places, _tamer.hp, _time.sim_speed, (_main.get_node(^"Sounds") as SoundSystem)._hush_target]


func _alike(a: Array, b: Array) -> bool:
	var same: bool = (a[0] as Vector2).distance_to(b[0]) < 0.05 and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
	for i: int in (a[1] as PackedVector2Array).size():
		same = same and (a[1][i] as Vector2).distance_to(b[1][i]) < 0.05
	return same


func _mount(ride: ZonesRide) -> void:
	Input.action_press(&"move_right")
	await _key(KEY_1)
	var left: int = 300
	while (_squad._ridden != WHO or ride._momentum < ride.config.full_momentum) and left > 0:
		left -= 1
		await get_tree().process_frame
	Input.action_release(&"move_right")
	await get_tree().process_frame


# --- Foto e filmato ---

func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	for to_stage: int in _stages():
		_back_to(to_stage - 1)
		await _frames(20)
		if _has("--mounted"):
			await _mount(_main.get_node(^"ZonesRide") as ZonesRide)
		await _evolve()
		var timing: EvolutionTiming = _scene.config.timing_for(to_stage)
		var marks: Array = []
		for phase: int in EvolutionTiming.Phase.size():
			for share: float in ([0.5, 0.98] if phase in [0, 5] else [0.3, 0.65, 0.95]) as Array[float]:
				marks.append([timing.begins(phase) + timing.lengths()[phase] * share, "%d_%s_%02d" % [phase, ["scende", "luce", "cambio", "si_apre", "eccolo", "nome"][phase], share * 100]])
		if _has("--few"):
			marks = [marks[1], marks[3], marks[6], marks[8], marks[11], marks[13]]
		for mark: Array in marks:
			while _scene.is_playing() and _scene._clock < mark[0]:
				await get_tree().process_frame
			await _shot("%s_%d_%s" % [_where, to_stage + 1, mark[1]])
		await _until_screen()
		await _frames(30)
		await _shot("%s_%d_6_schermata" % [_where, to_stage + 1])
		await _confirm()
		await _shot("%s_%d_7_dopo" % [_where, to_stage + 1])


func _shot(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])
	RenderingServer.render_loop_enabled = false


# Le righe TAGLIO dicono da che fotogramma a che fotogramma tenere.
func _film() -> void:
	for to_stage: int in _stages():
		_back_to(to_stage - 1)
		await _frames(20)
		if _has("--mounted"):
			await _mount(_main.get_node(^"ZonesRide") as ZonesRide)
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		if _has("--mounted"):
			Input.action_press(&"move_right")
		await _frames(24)
		await _evolve()
		Input.action_release(&"move_right")
		await _until_screen()
		await _frames(45)
		await _confirm()
		await _frames(24)
		print("TAGLIO %d %d" % [from, Engine.get_process_frames()])
		RenderingServer.render_loop_enabled = false


# --stage=1|2: da che stadio; di norma tutti e due. --hour=1|2: con la luce di quell'ora.
func _stages() -> PackedInt32Array:
	var stages: PackedInt32Array = PackedInt32Array([1, 2])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			stages = PackedInt32Array([int(arg.get_slice("=", 1))])
		elif arg.begins_with("--hour="):
			var day: ZonesDay = _main.get_node(^"ZonesDay") as ZonesDay
			day._ahead = day.config.hours[int(arg.get_slice("=", 1))].from + day.config.hour_seconds
	return stages


# --- Attrezzi ---

func _press(click: bool) -> void:
	if not click:
		await _key(KEY_ENTER)
		return
	for down: bool in [true, false] as Array[bool]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = get_viewport().get_visible_rect().size * 0.5
		Input.parse_input_event(event)
		await get_tree().process_frame


func _press_after(click: bool) -> void:
	await _frames(28)
	await _press(click)


func _event(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _key(code: Key) -> void:
	for down: bool in [true, false] as Array[bool]:
		var event: InputEventKey = _event(code)
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _has(option: String) -> bool:
	return OS.get_cmdline_user_args().has(option)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["[ok]" if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])

extends "res://scripts/ui/duel_help_test.gd"
## Prova dell'allarme (docs/PIANO_ALLARME.md): quando si sceglie chi interviene il
## boss scatta e il tempo rallenta, si avvicina senza arrivare mai, alla conferma
## colpisce e poi torna al suo posto; il duello non dura di più.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_alarm.tscn -- --quit-at-end
## --only=rush|hit|turn|skin|stuck|prey|ready|sound|special|off|time|end|whole: solo quel gruppo. --boss=lombrico|squalo|sfinge.
## --film=<cartella>: i fotogrammi di un attacco intero (serve lo schermo: xvfb-run;
## --count=1|2|3|4 quanti mostri, --on=N il bersaglio, -1 = il domatore, --second il
## secondo attacco del turno, --frames=N quanti fotogrammi, --special lo speciale).
## Con --film= vuoto si gioca e basta: per il filmato con l'audio (--write-movie).

const Phase = DuelAlarm.Phase

var _config: DuelStageConfig


func _ready() -> void:
	CONFIG.set(&"orders", false)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--film="):
			await _film(arg.trim_prefix("--film="))
			get_tree().quit()
			return
	var groups: Dictionary[String, Callable] = {"rush": _check_rush, "hit": _check_hit, "turn": _check_turn, "skin": _check_skin, "stuck": _check_stuck, "prey": _check_prey, "ready": _check_ready, "sound": _check_sound, "special": _check_special, "off": _check_off, "time": _check_time, "end": _check_end, "whole": _check_whole_duel}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	print("Allarme: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _boss() -> DuelFigure:
	return _stage.boss_figure()


# Quanto si è fatto avanti il boss, sul terreno.
func _ahead() -> float:
	return Vector2(_boss().rush.x, _boss().rush.z).length()


# Quanto è arrivata avanti la sua testa, dal suo posto: c'è chi si fa sotto allungando il collo.
func _head_ahead() -> float:
	var gap: Vector3 = _stage.eyes_point() - _boss().home
	return Vector2(gap.x, gap.z).length()


# Quanto è lontano da chi della squadra gli è più vicino.
func _nearest() -> float:
	var least: float = INF
	for who: int in _stage.standing():
		var gap: Vector3 = _stage.place_of(who) - _boss().home - _boss().rush
		least = minf(least, Vector2(gap.x, gap.z).length())
	return least


# Fino al fotogramma in cui si può scegliere chi interviene, col boss che punta on.
func _reach(count: int, on: int) -> void:
	await _open(_squad(count))
	_duel.boss_target_changed.connect(func(target: int) -> void:
		var blows: DuelBlows = _duel.get("_blows")
		if blows.spread == DuelBlows.Spread.ALL:
			return
		if blows.spread == DuelBlows.Spread.SCATTERED:
			# Due pugni a chi si vuole, gli altri a due diversi.
			for hit: int in blows.drawn.size():
				blows.drawn[hit] = [on + 1, posmod(on + 2, count + 1), on + 1, posmod(on + 3, count + 1)][hit % 4]
		if target != on:
			_duel.set("_target", on)
			_duel.get("_help").call("begin_attack", on + 1)
			_stage.on_boss_target_changed(on)
			_hud.on_boss_target_changed(on), CONNECT_ONE_SHOT)
	while not _hud.state.helping:
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1")
		await get_tree().process_frame


# --- Lo scatto e il tempo lento ---

func _check_rush() -> void:
	for count: int in [1, 2, 3, 4]:
		for on: int in range(-1, count):
			await _rush_at(count, on)


func _rush_at(count: int, on: int) -> void:
	var called: String = "%d mostri, su %d" % [count, on]
	await _reach(count, on)
	var alarm: DuelAlarm = _stage.alarm()
	_check("%s: il boss parte subito" % called, alarm.phase() == Phase.SURGE)
	_check("%s: e si può già scegliere" % called, _hud.state.helping and _stage.busy_for() <= 0.0 and _rows.size() > 1)
	await _settle(ceili(_config.alarm_seconds * 60.0) + 2)
	_check("%s: poi il tempo rallenta" % called, alarm.phase() == Phase.CREEP and _boss().drag == _config.alarm_pace)
	_check("%s: ma non per camera e dissolvenze" % called, _stage.camera().speed == 1.0 and _boss().speed == 1.0)
	var first: float = _ahead()
	# Chi ci arriva allungando il collo sposta poco il corpo.
	var stretches: bool = first > 0.05 and _head_ahead() > 3.0
	_check("%s: si è fatto avanti" % called, first > 1.8 or stretches, "%.2f, la testa %.2f" % [first, _head_ahead()])
	# Se il colpo prende tutti punta in mezzo alla squadra, dritto verso il domatore.
	var toward: Vector3 = _stage.place_of(-1 if _stage.takes_everyone() else on) - _boss().home
	_check("%s: verso chi ha puntato" % called, Vector2(toward.x, toward.z).normalized().dot(Vector2(_boss().rush.x, _boss().rush.z).normalized()) > 0.999)
	# Due minuti a pensare: sempre più vicino, mai addosso.
	var last: float = first
	var closer: bool = true
	var least: float = INF
	for k: int in 120 * 30:
		alarm.advance(1.0 / 30.0)
		closer = closer and _ahead() >= last - 0.0001
		last = _ahead()
		least = minf(least, _nearest())
	_check("%s: continua ad avvicinarsi" % called, closer and last > first + (0.02 if stretches else 0.2), "%.2f %.2f" % [first, last])
	_check("%s: e non arriva mai, nemmeno dopo due minuti" % called, least > _config.alarm_room - 0.05 and alarm.phase() == Phase.CREEP and _hud.state.helping, "%.2f" % least)
	# Da vicino a ognuno, col boss più avanti che può.
	for k: int in count:
		_boss().pose()
		await _settle(30)
		var who: String = "%s, si guarda %d" % [called, _helper]
		var eyes: Array[Rect2] = _eyes_now()
		_check("%s: gli occhi del boss sono nello schermo" % who, eyes.all(func(eye: Rect2) -> bool: return SCREEN.encloses(eye)), str(eyes))
		var parts: Dictionary = _hud.part_rects()
		for part: String in parts:
			var rect: Rect2 = parts[part]
			# L'occhio "nel mirino" segue il bersaglio, e il ventaglio lo guarda test_duel_help.
			if rect.has_area() and part != "eye":
				_check("%s: niente sugli occhi del boss (%s)" % [who, part], not eyes.any(func(eye: Rect2) -> bool: return rect.intersects(eye)), "%s su %s" % [rect, eyes])
		var body: Rect2 = _head_of(_helper)
		_check("%s: e il mostro si vede" % who, SCREEN.intersection(body).get_area() > body.get_area() * 0.9, str(body))
		var before: float = _ahead()
		_press(&"move_right")
		_check("%s: cambiando mostro il boss resta lì" % who, absf(_ahead() - before) < 0.01)
	for who: int in range(-1, count):
		_check("%s: %d è al suo posto" % [called, who], _stage.figure_of(who).home == _stage.own_place(who))


# La metà alta di un mostro sullo schermo.
func _head_of(who: int) -> Rect2:
	var figure: DuelFigure = _stage.figure_of(who)
	var half: float = figure.side * 0.38
	var a: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(-half, half, 0.0))
	var b: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(half, 0.0, 0.0))
	return Rect2(a, b - a).abs()


# --- La conferma, il colpo, il ritorno ---

func _check_hit() -> void:
	for count: int in [1, 2, 3, 4]:
		for pick: StringName in [&"pick_1", &"pick_2"] as Array[StringName]:
			for wait: int in [2, 60]:
				await _hit_once(count, pick, wait)


func _hit_once(count: int, pick: StringName, wait: int) -> void:
	var called: String = "%d mostri, %s dopo %d fotogrammi" % [count, "incassa" if pick == &"pick_1" else "interviene", wait]
	await _reach(count, 0)
	await _settle(wait)
	var hits: Array[int] = [0]
	var over: Array[bool] = [false]
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: hits[0] += 1)
	_duel.boss_attack_finished.connect(func() -> void: over[0] = true)
	_press(pick)
	_check("%s: il tempo riparte subito" % called, _boss().drag == 1.0 and _stage.alarm().pace() == 1.0)
	var frames: int = 0
	while not over[0] and frames < 600:
		frames += 1
		await get_tree().process_frame
	_check("%s: i colpi arrivano" % called, over[0] and hits[0] > 0)
	while _stage.alarm().phase() != Phase.NONE and frames < 700:
		frames += 1
		await get_tree().process_frame
	_check("%s: poi il boss torna al suo posto prima dell'attacco dopo" % called, _boss().rush == Vector3.ZERO and _stage.alarm().phase() == Phase.NONE and not _hud.state.helping)
	await _settle(40)
	_check("%s: coi piedi dov'erano" % called, _boss().home == _config.boss_at and _boss().rush == Vector3.ZERO or _hud.state.helping)


# --- Nel turno del giocatore non resta niente ---

func _check_turn() -> void:
	await _open(_squad(3))
	var alarms: int = 0
	var was: Phase = Phase.NONE
	var clean: bool = true
	var turns: int = 0
	var mine: bool = true
	for k: int in 6000:
		await get_tree().process_frame
		var now: Phase = _stage.alarm().phase()
		if now == Phase.SURGE and was != Phase.SURGE:
			alarms += 1
		was = now
		if _hud.state.side == DuelSystem.Side.PLAYER:
			if not mine:
				turns += 1
			mine = true
			clean = clean and _boss().drag == 1.0 and not _hud.state.alarm and (not _hud.state.is_choosing() or _is_plain()) and (not _hud.state.is_choosing() or _boss().rush == Vector3.ZERO)
			if _hud.state.picks_who():
				_press(&"focus_accept")
			elif _hud.state.is_choosing():
				_press(&"pick_1")
		else:
			mine = false
			if _hud.state.helping:
				_press(&"pick_2")
		if turns >= 2 or _hud.state.ended:
			break
	_check("ogni attacco ha il suo allarme", alarms >= 3, str(alarms))
	_check("nel turno del giocatore il boss è al suo posto e il tempo è normale", clean and turns >= 2, str(turns))
	# Un duello nuovo mentre il tempo è lento.
	await _reach(3, 0)
	await _settle(40)
	_duel.start(_squad(3))
	await _settle(2)
	_check("un duello nuovo comincia pulito", _stage.alarm().phase() == Phase.NONE and _boss().rush == Vector3.ZERO and _boss().drag == 1.0)


# --- La schermata che cambia pelle ---

func _part(title: String) -> DuelHudPart:
	return (_hud.get("_parts") as Dictionary)[title] as DuelHudPart


func _teeth() -> float:
	return (_part("teeth") as DuelAlarmTeeth).height()


func _veil() -> float:
	return (_part("veil") as DuelAlarmVeil).amount()


# Non resta niente dell'allarme.
func _is_plain() -> bool:
	return _teeth() == 0.0 and _veil() == 0.0 and _hud.state.jolt == Vector2.ZERO and _part("fan").position == Vector2.ZERO and _hud.shown_texts("call").is_empty() and _part("prey").modulate.a == 0.0 and range(-1, _duel._setup.fighters.size()).all(func(who: int) -> bool: return _stage.figure_of(who).poised < 0.05) and not _seen("ATTACCA!")


func _check_skin() -> void:
	var numbers: DuelHudConfig = _hud_config()
	for count: int in [1, 2, 3, 4]:
		await _open(_squad(count))
		var who: String = "%d mostri" % count
		_check("%s: prima dell'attacco la schermata è quella di sempre" % who, _is_plain())
		var flashes: Array[Color] = []
		_stage.screen_flashed.connect(func(color: Color) -> void: flashes.append(color))
		await _to_help()
		flashes = flashes.filter(func(color: Color) -> bool: return color == _config.alarm_flash)
		_check("%s: un lampo rosso solo" % who, flashes.size() == 1, str(flashes))
		_check("%s: denti e colore" % who, _teeth() > numbers.teeth_height * 0.9 and is_equal_approx(_veil(), numbers.alarm_veil))
		var fan: DuelFan = _part("fan") as DuelFan
		_check("%s: il menu è rosso" % who, fan._tint(_hud.state.cursor) == DuelHudState.ALARM_COLOR and fan.tails()[-1][2] == DuelHudState.ALARM_COLOR)
		_check("%s: col bordo del suo elemento" % who, fan._edge() == numbers.edge_of(_hud.state.fighter_type(_helper)))
		var big: float = _size_of("ATTACCA!")
		# Il cuore: batte, e poi si calma.
		var most: float = 0.0
		var least: float = 1.0
		var far: float = 0.0
		var title: float = 0.0
		for k: int in 150:
			await get_tree().process_frame
			most = maxf(most, _hud.state.pulse)
			least = minf(least, _hud.state.pulse)
			far = maxf(far, fan.position.length())
			title = maxf(title, _part("banner").position.length())
		_check("%s: batte, e fra un battito e l'altro sta ferma" % who, most > 0.8 and least < 0.05, "%.2f %.2f" % [most, least])
		_check("%s: il menu si muove appena, il titolo di più" % who, far > 0.0 and far <= numbers.alarm_menu_shake + 1.0 and title > far, "%.1f %.1f" % [far, title])
		# Scelto: si chiude e sparisce.
		_press(&"pick_2")
		_check("%s: scelto, l'allarme è finito" % who, not _hud.state.alarm)
		var bite: float = 0.0
		for k: int in 20:
			await get_tree().process_frame
			bite = maxf(bite, _teeth())
		_check("%s: i denti si chiudono di scatto e spariscono" % who, bite > numbers.teeth_height * 2.0 and _is_plain(), "%.0f %.0f" % [bite, _teeth()])
		if await _to_help():
			_check("%s: al secondo attacco il titolo è più piccolo" % who, _size_of("ATTACCA!") < big * 0.6)
			_check("%s: ma denti, colore e menu ci sono" % who, _teeth() > numbers.teeth_height * 0.9 and is_equal_approx(_veil(), numbers.alarm_veil) and fan._tint(_hud.state.cursor) == DuelHudState.ALARM_COLOR)
			_check("%s: e nessun altro lampo rosso" % who, flashes.size() == 1)
	# Per chi non sopporta il tremolio: rosso, ma fermo.
	numbers.alarm_force = 0.0
	await _open(_squad(3))
	await _to_help()
	var still: bool = true
	for k: int in 90:
		await get_tree().process_frame
		still = still and _part("fan").position == Vector2.ZERO and _part("banner").position == Vector2.ZERO and is_equal_approx(_teeth(), numbers.teeth_height)
	_check("tremolio a zero: rosso ma fermo", still and is_equal_approx(_veil(), numbers.alarm_veil))
	numbers.alarm_force = 1.0


func _hud_config() -> DuelHudConfig:
	return load("res://data/config/duel_hud.tres") as DuelHudConfig


func _size_of(text: String) -> float:
	for line: Dictionary in _hud.shown_texts("banner"):
		if line["text"] == text:
			return line["size"]
	return 0.0


# Il riquadro di chi è nel mirino: il numero segue la voce, e lui si calma se non
# gli succede niente.
func _check_prey() -> void:
	var numbers: DuelHudConfig = _hud_config()
	var prey: DuelAlarmPrey
	for count: int in [1, 2, 3, 4]:
		for on: int in range(-1, count):
			await _reach(count, on)
			await _settle(30)
			prey = _part("prey") as DuelAlarmPrey
			var who: String = "%d mostri, su %d" % [count, on]
			_check("%s: nel riquadro c'è solo lui" % who, _hud.state.prey.size() == 1 and _hud.state.prey[0]["who"] == on + 1 and _hud.state.prey[0]["face"] != null)
			var seen: Dictionary[int, bool] = {}
			for step: int in _rows.size():
				_press(&"move_down")
				await _settle(14)
				var loss: int = _rows[_hud.state.cursor].outcome.losses.get(on + 1, 0)
				seen[loss] = true
				_check("%s: il numero è quello della voce %d" % [who, _hud.state.cursor], _seen("−%d" % loss if loss > 0 else "0", "prey"))
				_check("%s: trema solo se gli fa male" % who, (prey.shiver(0) != Vector2.ZERO) == (loss > 0))
			# Se lo manda a terra comunque, perde sempre tutta la vita che ha.
			var falls: bool = on >= 0 and seen.keys() == [roundi(_duel._life[on])]
			_check("%s: e cambia con la voce" % who, seen.size() > 1 or falls, str(seen.keys()))
			numbers.alarm_force = 0.0
			_check("%s: tremolio a zero, resta fermo" % who, prey.shiver(0) == Vector2.ZERO)
			numbers.alarm_force = 1.0
			_press(&"pick_1")
			await _settle(20)
			_check("%s: scelto, il riquadro sparisce" % who, prey.modulate.a == 0.0)
	# Un colpo mortale lo dice.
	await _reach(3, 0)
	_duel._life[0] = 5.0
	_duel._offer_help()
	while _hud.state.cursor != 0:
		_press(&"move_up")
	await _settle(20)
	_check("un colpo mortale lo dice", _seen("ANDREBBE KO", "prey"))
	# L'attacco che prende tutti.
	await _open(_squad(4))
	_duel._rule.sweeping = true
	_stage.set(&"_sweeping", true)
	_check("se il colpo prende tutti ci sono tutti i mostri", (_stage.call("_prey") as Array).size() >= 4)


# Chi può intervenire è teso; gli altri no.
func _check_ready() -> void:
	for count: int in [1, 2, 3, 4]:
		await _reach(count, 0)
		for k: int in count:
			await _settle(40)
			var who: String = "%d mostri, tocca al %d" % [count, _helper]
			var figure: DuelFigure = _stage.figure_of(_helper)
			_check("%s: è teso" % who, figure.poised > 0.95, "%.2f" % figure.poised)
			_check("%s: e gli altri no" % who, range(-1, count).all(func(other: int) -> bool: return other == _helper or _stage.figure_of(other).poised < 0.05))
			_check("%s: non ha lasciato il suo posto" % who, figure.home.distance_to(_stage.own_place(_helper)) < 0.02 and figure.feet.distance_to(figure.home) < 0.02, "%s %s %s" % [figure.home, _stage.own_place(_helper), figure.feet])
			_press(&"move_right")
		_press(&"pick_2")
		await _settle(60)
		_check("%d mostri: scelto, nessuno resta teso" % count, range(-1, count).all(func(other: int) -> bool: return _stage.figure_of(other).poised < 0.02))
	_config.ready_strength = 0.0
	await _reach(3, 0)
	await _settle(40)
	_check("a zero resta com'era", _stage.figure_of(_helper).poised == 0.0)
	_config.ready_strength = 1.0


# Il boss che la sua regola tiene piantato: l'allarme c'è, lui non si muove.
func _check_stuck() -> void:
	await _open(_squad(3))
	_stage.on_boss_rule_worked(DuelBossRule.Event.STUCK, "", null)
	await _to_help()
	await _settle(60)
	_check("piantato: resta dov'è, ma il tempo rallenta e la schermata lo dice", _boss().rush == Vector3.ZERO and _boss().drag == _config.alarm_pace and _hud.state.alarm)
	_press(&"pick_2")
	await _settle(200)
	_check("piantato: e dopo tutto torna normale", _boss().rush == Vector3.ZERO and not _hud.state.alarm or _hud.state.helping)


# --- Il suono ---

func _sounds() -> SoundSystem:
	return find_children("*", "SoundSystem", true, false)[0] as SoundSystem


func _check_sound() -> void:
	await _reach(3, 0)
	var sounds: SoundSystem = _sounds()
	var numbers: DuelHudConfig = _hud_config()
	var heard: Array[SoundData] = []
	var slow: Array[bool] = []
	var beats: Array[bool] = []
	sounds.sound_played.connect(func(sound: SoundData, _pitch: float) -> void: heard.append(sound))
	_stage.time_slowed.connect(func(on: bool) -> void: slow.append(on))
	_hud.heart_beat.connect(func(second: bool) -> void: beats.append(second))
	await _settle(2)
	_check("appena il boss parte: né botta né battito", _stage.alarm().phase() == Phase.SURGE and slow.is_empty() and beats.is_empty() and sounds.muffle_amount() == 0.0)
	await _settle(ceili(_config.alarm_seconds * 60.0) + 1)
	_check("il tempo rallenta: la botta, una", slow == [true] and heard.count(sounds.config.duel_alarm) == 1, str(slow))
	await _settle(ceili(sounds.config.muffle_seconds * 60.0) + 2)
	_check("e i suoni della scena si ovattano", is_equal_approx(sounds.muffle_amount(), 1.0), "%.2f" % sounds.muffle_amount())
	# Il cuore si sente quando la schermata trema.
	beats.clear()
	var together: bool = true
	for k: int in ceili(numbers.alarm_beat_seconds * 180.0):
		var before: int = beats.size()
		await get_tree().process_frame
		if beats.size() > before:
			together = together and _hud.state.pulse > 0.55
	_check("tre battiti, due colpi ognuno, insieme al tremolio", absi(beats.size() - 6) <= 1 and together, str(beats))
	_check("e si sentono", heard.has(sounds.config.duel_heart))
	_press(&"pick_2")
	_check("scelto: i suoni tornano di colpo", slow == [true, false] and sounds.muffle_amount() == 0.0, str(slow))
	beats.clear()
	for k: int in 600:
		await get_tree().process_frame
		if _hud.state.helping:
			break
	_check("e il cuore tace", beats.is_empty(), str(beats))
	# Scegliere prima che il tempo rallenti: niente botta.
	await _reach(3, 0)
	slow.clear()
	_stage.time_slowed.connect(func(on: bool) -> void: slow.append(on))
	await _settle(2)
	_press(&"pick_2")
	await _settle(30)
	_check("chi sceglie subito non sente niente", slow.is_empty() and _sounds().muffle_amount() == 0.0, str(slow))
	# Un duello nuovo a metà: niente resta ovattato.
	await _reach(3, 0)
	await _settle(60)
	_duel.start(_squad(3))
	await _settle(2)
	_check("un duello nuovo comincia coi suoni limpidi", _sounds().muffle_amount() == 0.0 and _sounds()._muffle_target == 0.0)


# --- L'attacco speciale: sul nero, col suo nome per titolo ---

func _check_special() -> void:
	var numbers: DuelHudConfig = _hud_config()
	for count: int in [1, 2, 3, 4]:
		await _open(_squad(count))
		await _force_special()
		await _settle(30)
		var who: String = "speciale, %d mostri" % count
		_check("%s: l'allarme c'è, sul nero" % who, _hud.state.alarm and _hud.state.alarm_black() and is_equal_approx(_veil(), numbers.alarm_black_veil))
		var title: String = " ".join(_hud.shown_texts("banner").map(func(line: Dictionary) -> String: return line["text"]))
		_check("%s: il titolo è il nome dell'attacco" % who, title.begins_with(_duel.boss.special.display_name.to_upper()) and not title.contains("ATTACCA!"), title)
		_check_places(who)
		_press(&"pick_1")
		await _duel.hit_launched
		await _settle(3)
		var still: bool = true
		var seen: int = 0
		while _duel.get("_state") == DuelSystem._State.BOSS_ATTACK and seen < 600:
			seen += 1
			still = still and _is_plain()
			await get_tree().process_frame
		_check("%s: mentre il colpo arriva niente trema e niente resta" % who, still and seen > 10, str(seen))
		# Dopo lo speciale, un attacco normale torna rosso.
		while not _hud.state.helping and not _hud.state.ended:
			if _hud.state.picks_who():
				_press(&"focus_accept")
			elif _hud.state.is_choosing():
				_press(&"pick_1")
			await get_tree().process_frame
		await _settle(30)
		_check("%s: l'attacco dopo è di nuovo rosso" % who, not _hud.state.alarm_black() and _seen("ATTACCA!") and is_equal_approx(_veil(), numbers.alarm_veil))


# --- Un duello intero, guardato a ogni fotogramma ---

func _check_whole_duel() -> void:
	var counts: Array[int] = [1, 2, 3, 4]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			counts = [int(arg.trim_prefix("--count="))]
	for count: int in counts:
		await _open(_squad(count))
		var sounds: SoundSystem = _sounds()
		var slow: Array[bool] = []
		_stage.time_slowed.connect(func(on: bool) -> void: slow.append(on))
		var alarms: Array[int] = [0, 0]
		_stage.alarm_changed.connect(func(on: bool, _strong: bool) -> void:
			alarms[0] += 1 if on else 0
			alarms[1] += 1 if on and _duel.is_special() else 0)
		var stray: Dictionary[String, int] = {}
		var frames: int = 0
		var pick: int = 0
		while not _hud.state.ended and frames < 24000:
			frames += 1
			await get_tree().process_frame
			var state: DuelHudState = _hud.state
			if state.alarm != state.helping:
				stray["allarme senza scelta, o scelta senza allarme"] = frames
			if not state.alarm and (sounds.muffle_amount() > 0.0 or state.jolt != Vector2.ZERO):
				stray["suoni o tremolio rimasti"] = frames
			if state.side == DuelSystem.Side.PLAYER and state.is_choosing() and not _is_plain():
				stray["resti dell'allarme nel turno del giocatore"] = frames
			if frames % 40 != 0:
				continue
			if state.picks_who():
				_press(&"focus_accept")
			elif state.targeting:
				# "Su chi?": il primo a cui serve (l'ultima voce è Indietro).
				_press(StringName("pick_%d" % (state.affordable.find(1) + 1)))
			elif state.is_choosing():
				pick += 1
				_press([&"pick_2", &"pick_3", &"pick_1", &"pick_4"][pick % 4])
		var who: String = "%s, duello intero con %d mostri" % [_duel.boss.title(), count]
		print("%s: %d allarmi, %d speciali, %.0f secondi, giro %d, boss a %d" % [who, alarms[0], alarms[1], frames / 60.0, _hud.state.round, roundi(_duel._boss_hp)])
		if not _hud.state.ended:
			var stuck: DuelHudState = _hud.state
			print("  fermo: lato %d, sceglie %s (chi %s, su chi %s, aiuto %s), tocca a %d, voci %s, usabili %s, cursore %d, può agire %s, azioni %d, scena occupata %.2f, stato %s" % [stuck.side, stuck.is_choosing(), stuck.picks_who(), stuck.targeting, stuck.helping, stuck.fighter, stuck.names, stuck.affordable, stuck.cursor, stuck.can_act, stuck.actions_left, _stage.busy_for(), _duel._state])
		_check("%s: arriva alla fine" % who, _hud.state.ended, str(frames))
		_check("%s: l'allarme c'è solo quando si sceglie chi interviene" % who, stray.is_empty(), str(stray))
		_check("%s: ha avuto i suoi allarmi" % who, alarms[0] >= 3, str(alarms))
		var paired: bool = slow.size() % 2 == 0
		for k: int in slow.size():
			paired = paired and slow[k] == (k % 2 == 0)
		_check("%s: ogni volta che il tempo rallenta poi riparte" % who, paired, str(slow.size()))
		await _settle(150)
		_check("%s: alla fine non resta niente" % who, _is_plain() and sounds.muffle_amount() == 0.0)


# --- Spento, e quando nessuno può intervenire ---

func _check_off() -> void:
	_config.alarm = false
	await _reach(3, 0)
	await _settle(60)
	_check("spento: il boss aspetta al suo posto", _boss().rush == Vector3.ZERO and _boss().drag == 1.0 and _stage.camera().aim().origin() == _config.choice_shot)
	_check("spento: la schermata è quella di sempre", not _hud.state.alarm and _is_plain())
	_config.alarm = true
	var setup: DuelSetup = _squad(3)
	for fighter: DuelFighter in setup.fighters:
		fighter.moves = [] as Array[TechniqueData]
	await _open(setup)
	var rushed: bool = false
	var hits: Array[int] = [0]
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: hits[0] += 1)
	for k: int in 1500:
		await get_tree().process_frame
		rushed = rushed or _stage.alarm().phase() != Phase.NONE
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1")
		if hits[0] > 0:
			break
	_check("nessuno può intervenire: niente allarme, e il colpo arriva", not rushed and hits[0] > 0, str(hits))


# --- Il duello non si allunga ---

func _check_time() -> void:
	var frames: Array[int] = []
	for on: bool in [true, false]:
		_config.alarm = on
		await _open(_squad(3))
		var done: Array[int] = [0]
		_duel.boss_attack_finished.connect(func() -> void: done[0] += 1)
		var count: int = 0
		while done[0] < 6 and count < 6000 and not _hud.state.ended:
			count += 1
			if _hud.state.picks_who():
				_press(&"focus_accept")
			elif _hud.state.helping:
				_press(&"pick_2")
			elif _hud.state.is_choosing():
				_press(&"pick_1")
			await get_tree().process_frame
		frames.append(count)
	_config.alarm = true
	# Chi è andato addosso a passi deve tornare a passi: al più quello, per ogni attacco.
	var walks: float = _stage.get("_boss").body().back_seconds
	_check("il duello non dura di più (se non per tornare indietro a piedi)", frames[0] == frames[1] or frames[0] - frames[1] <= 6.0 * walks * 60.0 + 24.0, "%s, %.1f" % [frames, walks])


# --- La fine ---

func _check_end() -> void:
	var setup: DuelSetup = _squad(2)
	for fighter: DuelFighter in setup.fighters:
		fighter.life = 1.0
	setup.tamer_hp = 1
	await _open(setup)
	var frames: int = 0
	while not _hud.state.ended and frames < 6000:
		frames += 1
		await get_tree().process_frame
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing() or _hud.state.helping:
			_press(&"pick_1")
	await _settle(120)
	_check("se il duello finisce su un colpo il boss torna al suo posto", _hud.state.ended and _boss().rush == Vector3.ZERO and _boss().drag == 1.0, str(frames))


# --- Da guardare ---

func _film(folder: String) -> void:
	var count: int = 3
	var on: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			count = int(arg.trim_prefix("--count="))
		if arg.begins_with("--on="):
			on = int(arg.trim_prefix("--on="))
	# Senza cartella si gioca e basta, dall'inizio: lo registra --write-movie.
	RenderingServer.render_loop_enabled = folder.is_empty()
	if OS.get_cmdline_user_args().has("--special"):
		await _open(_squad(count))
		await _force_special()
	else:
		await _reach(count, on)
	# Il secondo attacco del turno: l'allarme corto.
	if OS.get_cmdline_user_args().has("--second"):
		await _settle(4)
		_press(&"pick_1")
		while not _hud.state.helping:
			await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var shot: int = 0
	var many: int = 260
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):
			many = int(arg.trim_prefix("--frames="))
	for k: int in many:
		# Scorre due voci, poi passa agli altri mostri: il riquadro cambia numero.
		if k in [50, 75]:
			_press(&"move_down")
		if k in [100, 140]:
			_press(&"move_right")
		if k == 200:
			_press(&"pick_2")
		if k % 2 == 0 and not folder.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [folder, shot])
			shot += 1
		await get_tree().process_frame

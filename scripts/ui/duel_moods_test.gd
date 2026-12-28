extends "res://scripts/ui/duel_help_test.gd"
## Prova della scena viva (docs/PIANO_INTERVENTI.md, passo N5): il boss minaccia
## solo mentre si sceglie, i mostri esultano, si ritraggono e si stancano, e
## nessuno lascia il suo posto né fa durare di più il duello.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_moods.tscn -- --quit-at-end
## --only=threat|eyes|help|joy|wary|tired|off|time: solo quel gruppo.
## --film=<cartella>: i fotogrammi di ogni gesto (serve lo schermo: xvfb-run;
## --count=1|2|3|4 quanti mostri; --names=lean,joy... solo quelli). Con --movie,
## insieme a --write-movie, gioca le stesse cose per un video.

const NEAR: float = 0.02

var _config: DuelStageConfig
var _growls: int = 0
var _stomps: int = 0


func _ready() -> void:
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--film=") or arg == "--movie":
			await _film(arg.trim_prefix("--film=") if arg != "--movie" else "")
			get_tree().quit()
			return
	var groups: Dictionary[String, Callable] = {"threat": _check_threat, "eyes": _check_eyes, "help": _check_threat_in_help, "joy": _check_joy, "wary": _check_wary, "tired": _check_tired, "off": _check_off, "time": _check_time}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	print("Scena viva: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _begin(count: int) -> void:
	_growls = 0
	_stomps = 0
	await _open(_squad(count))
	_stage.boss_growled.connect(func() -> void: _growls += 1)
	_stage.boss_stomped.connect(func() -> void: _stomps += 1)


func _boss() -> DuelFigure:
	return _stage.boss_figure()


# Quanto è lontana dal suo posto una figura, senza il salto.
func _strays(who: int) -> float:
	var figure: DuelFigure = _stage.figure_of(who)
	return figure.home.distance_to(_stage.own_place(who)) + figure.feet.distance_to(figure.home)


func _all_home(count: int) -> bool:
	for who: int in range(-1, count):
		if _strays(who) > NEAR:
			return false
	return true


func _glow() -> float:
	return (_boss().material_override as ShaderMaterial).get_shader_parameter(&"eye_glow")


# Aspetta che il boss minacci. Restituisce i fotogrammi passati (-1 = mai).
func _wait_threat(most: int) -> int:
	for k: int in most:
		if _stage.moods().threat() != null:
			return k
		await get_tree().process_frame
	return -1


# --- Il boss minaccia ---

func _check_threat() -> void:
	for count: int in [1, 2, 3, 4]:
		await _begin(count)
		var who: String = "%d mostri" % count
		_check("%s: all'inizio non minaccia" % who, _stage.moods().threat() == null)
		var base: float = _stage.corruption.eye_glow
		var seen: Array[DuelGesture] = []
		var least: float = INF
		var stays: bool = true
		var idle: bool = true
		var returns: bool = true
		var gaps: Array[int] = []
		for k: int in 5:
			gaps.append(await _wait_threat(600))
			var gesture: DuelGesture = _stage.moods().threat()
			if gesture == null:
				break
			if not seen.is_empty() and seen.back() == gesture:
				_check("%s: mai lo stesso gesto due volte di fila" % who, false)
			seen.append(gesture)
			while _stage.moods().threat() != null:
				least = minf(least, _glow())
				stays = stays and _all_home(count) and _boss().feet == _boss().home
				idle = idle and _stage.busy_for() == 0.0
				await get_tree().process_frame
			await _settle(20)
			returns = returns and _boss().gesture() == null and absf(_glow() - base) < 0.01
			# Anche da vicino.
			if k == 1:
				_press(&"focus_accept")
		var bounds: Vector2 = _config.threat_every * 60.0
		_check("%s: minaccia ogni pochi secondi" % who, seen.size() == 5 and gaps.min() >= int(minf(bounds.x, _config.threat_first * 60.0)) - 75 and gaps.max() <= bounds.y + 2, str(gaps))
		_check("%s: usa tutti i suoi gesti" % who, seen.has(_config.threats[0]) and seen.has(_config.threats[1]) and seen.has(_config.threats[2]))
		_check("%s: gli occhi non si spengono mai" % who, least >= base - 0.01, "%s su %s" % [least, base])
		_check("%s: tutti restano ai loro posti" % who, stays)
		_check("%s: non occupa la scena" % who, idle)
		_check("%s: poi torna com'era" % who, returns)
		_check("%s: ringhia e sbatte la zampa" % who, _growls > 0 and _stomps > 0, "%d e %d" % [_growls, _stomps])
		# Scelta a metà di un gesto: si gioca subito, e il gesto finisce.
		await _wait_threat(600)
		await _settle(12)
		_check("%s: si sceglie anche mentre minaccia" % who, _stage.moods().threat() != null and _hud.state.is_choosing())
		_press(&"pick_1")
		await _settle(2)
		_check("%s: scelta la mossa smette" % who, _stage.moods().threat() == null and _boss().gesture() == null)
		var quiet: bool = true
		while not _hud.state.picks_who() and _hud.state.side == DuelSystem.Side.PLAYER:
			quiet = quiet and _stage.moods().threat() == null
			await get_tree().process_frame
		_check("%s: durante la mossa non minaccia" % who, quiet)
		# Da solo, fatta la sua mossa il turno è passato: niente da minacciare.
		if count > 1:
			# A terra non minaccia.
			_stage.on_boss_downed(true)
			_stage.call("_frame_choice")
			await _settle(400)
			_check("%s: a terra non minaccia" % who, _stage.moods().threat() == null)
			_stage.on_boss_downed(false)
			_check("%s: rialzato ricomincia" % who, await _wait_threat(400) > 0)


# --- Sporgendosi, gli occhi del boss non finiscono dietro a niente ---

func _check_eyes() -> void:
	var others: PackedStringArray = ["talpa_geode", "lumaca_felce", "colibri_vortice", "tasso_occhi"]
	for round: int in 2:
		var setup: DuelSetup = _squad(4)
		for i: int in 4:
			setup.fighters[i].stage = 3
			if round == 1:
				setup.fighters[i].monster = load("res://data/monsters/%s.tres" % others[i]) as MonsterData
		await _open(setup)
		_config.threat_first = 999.0
		for who: int in 4:
			while _hud.state.fighter != who:
				_press(&"move_right")
				await get_tree().process_frame
			var title: String = setup.fighters[who].monster.name_at(2)
			for near: bool in [false, true]:
				if near:
					_press(&"focus_accept")
				await _settle(40)
				for gesture: DuelGesture in _config.threats:
					_stage.moods().start_threat(gesture)
					var hidden: String = ""
					while _stage.moods().threat() != null:
						await get_tree().process_frame
						if hidden.is_empty():
							hidden = _over_eyes()
					_check("%s, %s, gesto %d: occhi del boss liberi" % [title, "da vicino" if near else "generale", _config.threats.find(gesture) + 1], hidden.is_empty(), hidden)
				if near:
					_press(&"ui_cancel")
					await _settle(20)
		_config.threat_first = 2.5


# Cosa copre gli occhi del boss adesso ("" = niente).
func _over_eyes() -> String:
	var camera: DuelCamera = _stage.camera()
	var at: Vector2 = camera.unproject_position(_stage.eyes_point())
	var reach: float = at.distance_to(camera.unproject_position(_stage.eyes_point() + camera.global_basis.x * _boss().side * 0.1))
	var eyes: Rect2 = Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	if not SCREEN.encloses(eyes):
		return "fuori dallo schermo: %s" % eyes
	for line: Dictionary in _hud.shown_texts():
		if (line["rect"] as Rect2).intersects(eyes):
			return "la scritta %s: %s su %s" % [line["text"], line.get("rect", ""), eyes]
	for who: int in range(-1, _stage.get("_fighters").size()):
		if not _stage.is_seen(who):
			continue
		var figure: DuelFigure = _stage.figure_of(who)
		var wide: float = figure.side * (0.21 if who < 0 else 0.42)
		var body: Rect2 = Rect2(camera.unproject_position(figure.position), Vector2.ZERO)
		for corner: Vector2 in [Vector2(-wide, -figure.side * 0.5), Vector2(wide, figure.side * 0.42)]:
			body = body.expand(camera.unproject_position(figure.position + figure.basis.x.normalized() * corner.x + figure.basis.y.normalized() * corner.y))
		if body.intersects(eyes):
			return "il mostro %d: %s su %s" % [who + 1, body, eyes]
	return ""


# --- Mentre si sceglie chi interviene; mai coi colpi in arrivo ---

func _check_threat_in_help() -> void:
	for count: int in [2, 4]:
		await _begin(count)
		var who: String = "%d mostri, interventi" % count
		if not await _to_help():
			_check("%s: il boss chiede chi interviene" % who, false)
			continue
		# Con l'allarme (docs/PIANO_ALLARME.md) sta già attaccando: ringhia e basta.
		_growls = 0
		_check("%s: qui non minaccia, sta già attaccando" % who, await _wait_threat(600) < 0)
		_check("%s: ma ringhia ogni tanto" % who, _growls in [1, 2], str(_growls))
		_check("%s: guarda chi ha nel mirino" % who, _stage.aimed_at() == _stage.get("_target"))
		await _settle(10)
		_press(&"pick_1")
		var clean: bool = true
		var glow: float = INF
		var fights: bool = false
		var straight: Array[float] = []
		_duel.hit_launched.connect(func(_hit: int, _seconds: float, _color: Color) -> void: straight.append(_stage.figure_of(_stage.get("_target")).wary))
		for k: int in 900:
			await get_tree().process_frame
			if _hud.state.helping or _hud.state.side == DuelSystem.Side.PLAYER:
				break
			clean = clean and _stage.moods().threat() == null
			if _stage.camera().is_held():
				fights = true
				glow = minf(glow, _glow())
				for i: int in range(-1, count):
					clean = clean and _stage.figure_of(i).gesture() == null and _stage.figure_of(i).get("_wary_wanted") == 0.0
		_check("%s: coi colpi in arrivo nessun gesto" % who, clean and fights)
		_check("%s: quando partono i colpi è già dritto" % who, not straight.is_empty() and straight.max() < 0.05, str(straight))
		_check("%s: gli occhi restano accesi per l'attacco" % who, glow > _stage.corruption.eye_glow * 1.5, str(glow))


# --- La gioia ---

func _check_joy() -> void:
	# Qui si guardano i salti: il boss sta buono.
	_config.threat_strength = 0.0
	for count: int in [1, 2, 3, 4]:
		await _begin(count)
		var who: String = "%d mostri" % count
		if count > 2:
			_stage.on_fighter_knocked_out(count - 1)
		await _settle(120)
		var standing: int = count - (1 if count > 2 else 0)
		# Chi se l'è meritato: il secondo, o l'unico che c'è.
		var star: int = mini(1, count - 1)
		_stage.moods().please(star, true)
		_check("%s: la gioia aspetta la vista d'insieme" % who, _stage.figure_of(star).gesture() == null)
		_stage.moods().gather()
		var highest: Array[float] = []
		var first: Array[int] = []
		var rest: Array[float] = []
		for i: int in range(-1, count):
			highest.append(0.0)
			first.append(-1)
			rest.append(_stage.figure_of(i).position.y)
		var stays: bool = true
		for k: int in 120:
			await get_tree().process_frame
			stays = stays and _all_home(count)
			for i: int in range(-1, count):
				var figure: DuelFigure = _stage.figure_of(i)
				highest[i + 1] = maxf(highest[i + 1], figure.position.y - rest[i + 1])
				if figure.gesture() != null and first[i + 1] < 0:
					first[i + 1] = k
		for i: int in standing:
			_check("%s: il %d salta" % [who, i + 1], highest[i + 1] > _stage.figure_of(i).side * 0.12, str(highest))
		_check("%s: comincia chi se l'è meritato" % who, first[star + 1] >= 0 and (count == 1 or first[1] > first[2]), str(first))
		_check("%s: il domatore no" % who, first[0] < 0)
		if count > 2:
			_check("%s: chi è a terra no" % who, first[count] < 0)
		_check("%s: tutti al loro posto" % who, stays and _all_home(count))
		for i: int in standing:
			_check("%s: il %d è tornato giù" % [who, i + 1], absf(_stage.figure_of(i).position.y - rest[i + 1]) < 0.06)
		_stage.moods().gather()
		await _settle(40)
		_check("%s: una volta sola" % who, _stage.figure_of(1).gesture() == null)
	# Con una mossa vera sulla debolezza, fino al ritorno alla generale.
	await _begin(3)
	var weak: Array[int] = []
	_duel.action_resolved.connect(func(fighter: int, _choice: int, _element: TypeData, _damage: int, matchup: int) -> void:
		if matchup > 0:
			weak.append(fighter))
	var joyful: bool = false
	for k: int in 6000:
		await get_tree().process_frame
		if not weak.is_empty() and _stage.figure_of(weak[0]).gesture() == _config.joy or _stage.figure_of(0).gesture() == _config.great_joy:
			joyful = true
			break
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1" if weak.is_empty() else &"ui_cancel")
	_check("nel duello vero: dopo una debolezza si salta", joyful or weak.is_empty(), str(weak))
	_check("nel duello vero: una debolezza c'è stata", not weak.is_empty() or DuelGate.practice_boss != null)
	_config.threat_strength = 1.0


# --- Si ritraggono ---

func _check_wary() -> void:
	await _begin(3)
	if not await _to_help():
		_check("il boss chiede chi interviene", false)
		return
	var target: int = _stage.get("_target")
	var figure: DuelFigure = _stage.figure_of(target)
	_check("chi è puntato si è ritratto", figure.wary > 0.9, str(figure.wary))
	_check("ma il suo posto è quello", _strays(target) < NEAR)
	for i: int in range(-1, 3):
		if i != target:
			_check("gli altri no (%d)" % i, _stage.figure_of(i).wary < 0.01)
	_press(&"pick_1")
	await _settle(40)
	_check("quando qualcuno interviene si raddrizza", figure.wary < 0.1, str(figure.wary))
	# Il mirino che si sposta mentre si gioca.
	await _begin(3)
	_stage.on_threat_changed(2)
	await _settle(2)
	_check("il mirino si sposta: sussulta", _stage.figure_of(1).gesture() == _config.flinch)
	await _settle(60)
	_check("poi basta", _stage.figure_of(1).gesture() == null and _strays(1) < NEAR)
	_stage.on_fighter_knocked_out(1)
	await _settle(60)
	_stage.moods().flinch(1)
	_check("chi è a terra non sussulta", _stage.figure_of(1).gesture() == null)


# --- Stanchi ---

func _check_tired() -> void:
	await _begin(4)
	for i: int in range(-1, 4):
		_check("a vita piena sta dritto (%d)" % i, not _stage.figure_of(i).is_tired())
	_duel.fighter_life_changed.emit(0, 30.0, 100.0)
	_duel.fighter_life_changed.emit(1, 34.0, 100.0)
	_duel.fighter_life_changed.emit(2, 0.0, 100.0)
	_duel.tamer_hp_changed.emit(20, 100)
	await _settle(60)
	_check("sotto un terzo sta curvo", _stage.figure_of(0).tired == 1.0)
	_check("sopra un terzo no", _stage.figure_of(1).tired == 0.0)
	_check("chi è KO è steso e basta", _stage.figure_of(2).tired == 0.0)
	_check("anche il domatore", _stage.figure_of(-1).tired == 1.0)
	_check("curvo ma al suo posto", _all_home(4))
	var tall: Vector2 = Vector2(INF, 0.0)
	for k: int in 160:
		await get_tree().process_frame
		var height: float = _stage.figure_of(0).basis.y.length()
		tall = Vector2(minf(tall.x, height), maxf(tall.y, height))
	_check("ansima", tall.y - tall.x > 0.05 and tall.y < 1.0, str(tall))
	_duel.fighter_life_changed.emit(0, 60.0, 100.0)
	await _settle(60)
	_check("curato si raddrizza", _stage.figure_of(0).tired == 0.0)
	# L'occhio nel mirino batte più forte su chi rischia.
	var eye: DuelThreatEye = _hud.get("_parts")["eye"] as DuelThreatEye
	var beats: Array[float] = []
	for life: float in [90.0, 20.0]:
		_duel.fighter_life_changed.emit(1, life, 100.0)
		_duel.threat_changed.emit(2)
		await _settle(20)
		var from: float = eye.get("_beat")
		await _settle(30)
		beats.append((eye.get("_beat") as float) - from)
	_check("l'occhio batte più forte su chi rischia", beats[0] > 0.0 and beats[1] > beats[0] * 1.3, str(beats))


# --- Tutto a zero ---

func _check_off() -> void:
	var before: Dictionary[StringName, float] = {}
	for title: StringName in [&"threat_strength", &"joy_strength", &"wary_strength", &"tired_strength"]:
		before[title] = _config.get(title)
		_config.set(title, 0.0)
	await _begin(3)
	_duel.fighter_life_changed.emit(0, 10.0, 100.0)
	_stage.moods().please(1, true)
	_stage.moods().gather()
	_stage.moods().shrink(1)
	var moved: bool = false
	for k: int in 900:
		await get_tree().process_frame
		for figure: DuelFigure in [_boss(), _stage.figure_of(-1), _stage.figure_of(0), _stage.figure_of(1), _stage.figure_of(2)]:
			moved = moved or figure.gesture() != null or figure.tired > 0.0 or figure.wary > 0.0
	_check("con le forze a zero nessuno si muove", not moved)
	for title: StringName in before:
		_config.set(title, before[title])


# --- Il duello dura uguale ---

func _check_time() -> void:
	var frames: Array[int] = []
	for strength: float in [1.0, 0.0]:
		_config.threat_strength = strength
		_config.joy_strength = strength
		_config.wary_strength = strength
		seed(11)
		await _begin(3)
		frames.append(await _play(1500))
	_config.threat_strength = 1.0
	_config.joy_strength = 1.0
	_config.wary_strength = 1.0
	_check("la scena viva non cambia i tempi del duello", frames[0] == frames[1], str(frames))


# Gioca a comando fisso, e dice quante scelte sono state offerte in quei fotogrammi.
func _play(most: int) -> int:
	var offers: Array[int] = [0]
	var last: Array[int] = [0]
	var clock: Array[int] = [0]
	_duel.action_confirmed.connect(func(_a: int, _b: int, _c: TypeData, _d: bool) -> void:
		offers[0] += 1
		last[0] = clock[0])
	for k: int in most:
		clock[0] = k
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing() or _hud.state.helping:
			_press(&"pick_1")
		await get_tree().process_frame
	return offers[0] * 10000 + last[0]


# --- Da guardare ---

func _film(folder: String) -> void:
	var count: int = 3
	var names: PackedStringArray = PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			count = int(arg.trim_prefix("--count="))
		if arg.begins_with("--names="):
			names = arg.trim_prefix("--names=").split(",")
	RenderingServer.render_loop_enabled = false
	await _begin(count)
	# Niente minacce da sole mentre si filma.
	_config.threat_first = 999.0
	_config.threat_every = Vector2(999.0, 999.0)
	RenderingServer.render_loop_enabled = true
	print("TAGLIO %d" % Engine.get_process_frames())
	var steps: Array = [["lean", 54], ["stomp", 44], ["growl", 50], ["joy", 40], ["great", 54], ["tired", 60], ["near", 20], ["nlean", 50], ["nstomp", 44], ["ngrowl", 50], ["help", 30], ["hlean", 50], ["hgrowl", 50]]
	# Non si va oltre l'ultimo gesto chiesto.
	while not names.is_empty() and not names.has(steps.back()[0]):
		steps.pop_back()
	for step: Array in steps:
		var title: String = step[0]
		var shoot: bool = names.is_empty() or names.has(title)
		if not shoot and title not in ["near", "help"]:
			continue
		match title.trim_prefix("n").trim_prefix("h"):
			"lean":
				_stage.moods().start_threat(_config.threats[0])
			"stomp":
				_stage.moods().start_threat(_config.threats[1])
			"growl":
				_stage.moods().start_threat(_config.threats[2])
			"joy", "great":
				_stage.moods().please(0, title == "great")
				_stage.moods().gather()
			"tired":
				_duel.fighter_life_changed.emit(0, 20.0, 100.0)
				_duel.fighter_life_changed.emit(1, 20.0, 100.0)
				_duel.tamer_hp_changed.emit(20, 100)
			"ear":
				_press(&"focus_accept")
			"elp":
				RenderingServer.render_loop_enabled = false
				await _to_help()
				RenderingServer.render_loop_enabled = true
		for k: int in step[1]:
			await RenderingServer.frame_post_draw
			if not folder.is_empty() and shoot and k % 4 == 0:
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [folder, title, k])
			await get_tree().process_frame
	print("FINE %d" % Engine.get_process_frames())
